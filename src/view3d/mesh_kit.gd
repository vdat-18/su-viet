extends RefCounted
## Builds one low-poly mesh in code: flat colours, hard edges, an ink line round every solid. One kit = one model = one
## mesh with one surface = one draw call, however many shapes, colours and moving parts it has. Deterministic: no random
## numbers unless you seed your own. How to use it: docs/ui/18-ban-3d.md. Axes: metres, +Y up, a model looks along -Z,
## its left is -X; y = 0 is the ground, or the water line of a boat.
##
##   var k := MeshKit.new()
##   k.tone = Color("8a5a2e")                    # colour of what follows
##   k.box(Vector3(1, 0.2, 2), Vector3(0, 0.1, 0))
##   k.part(MeshKit.P_FLAG); k.cloth(...); k.part(MeshKit.P_BODY)
##   var mesh := k.commit()
##
## Solids only: every shape is closed, because the ink line is a second, slightly larger copy seen from inside.

const TOON := preload("res://src/view3d/shaders/toon.gdshader")
const Paint := preload("res://src/view3d/paint.gd")
const Poses := preload("res://src/view3d/troop_poses.gd")

## Parts the shader moves (toon.gdshader). 1-7 make one figure; figure() says where it stands, how big and which way.
enum { P_BODY, P_TORSO, P_HEAD, P_ARM_L, P_ARM_R, P_LEG_L, P_LEG_R, P_HELD, P_OAR_L, P_OAR_R, P_FLAG, P_SAIL,
	P_CAPE }   # cloth on a figure (cape, ribbons, plume): goes with him, sways with the distance from its pivot

## What a shape is made of: toon.gdshader paints over it (dabs of leaves, layers and moss, combed straw; grass pale at the tips).
## The ones below M_BLADE and M_STRAW lie in the plane of each face, in metres of the model: layers of thatch, rows of scale
## tiles, courses of brick, clay or beaten earth, planks (upright on a wall), woven bamboo. Only for P_BODY: they need UV.
enum { M_PLAIN, M_LEAF, M_STONE, M_STRAW, M_BLADE, M_TILE, M_BRICK, M_CLAY, M_WOOD, M_WEAVE }
const M_HULL := 10   # the planking of a boat, along it, in metres of the model

var tone := Color.WHITE
var made := M_PLAIN
var soft := 0.0          # 0 = every face its own light (cut wood), 1 = round (a crown of leaves, a worn stone)
var line := 1.0          # width of the ink line, times the usual 2 px; 0 = none (small things on top of others)
var xf := Transform3D()  # every shape goes through this (place a part, mirror it, tilt it)
var tris := 0            # triangles without the ink hull

var _part := 0
var _pivot := Vector3.ZERO
var _phase := 0.0
var _feet := Vector3.ZERO
var _size := 1.0
var _eighth := 0
var stance := 0          # how a figure holds his arms, figure_kit.gd STANCE; place() puts it back

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _c0 := PackedFloat32Array()
var _c1 := PackedFloat32Array()
var _idx := PackedInt32Array()
var _tmp := PackedVector3Array()   # smooth normals of the shape in hand

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = TOON
		_mat.set_shader_parameter("brush", Paint.sheet())
		_mat.set_shader_parameter("pose", PackedVector4Array(Poses.POSE))
	return _mat


# ---------------------------------------------------------------- state

## What follows belongs to this moving part, which turns about `pivot` (shoulder, hip, oarlock). `phase` 0..1 shifts its
## beat, so that rowers or flags do not all move as one.
func part(id: int, pivot := Vector3.ZERO, phase := 0.0) -> void:
	_part = id
	_pivot = xf * pivot
	_phase = clampf(phase, 0.0, 0.99)


## The next parts 1-7 are one figure with its feet at `feet`, `size` times life size, facing `eighth` eighths of a turn
## (0 = ahead, 2 = left, 4 = back, 6 = right). place() does this together with `xf`.
func figure(feet := Vector3.ZERO, size := 1.0, eighth := 0) -> void:
	_feet = feet
	_size = size
	_eighth = posmod(eighth, 8)


## Another model's shapes at `at`, turned and scaled: a soldier built for himself becomes one of the crew.
## `draw` is a Callable(kit); `phase` shifts his beat.
func place(draw: Callable, at: Vector3, size := 1.0, eighth := 0, phase := 0.0) -> void:
	var was := [xf, _feet, _size, _eighth, _part, _pivot, _phase, tone, line, stance]
	stance = 0
	xf = xf * Transform3D(Basis(Vector3.UP, TAU * eighth / 8.0).scaled(Vector3.ONE * size), at)
	figure(xf.origin, size, eighth)
	_shift = phase
	draw.call(self)
	_shift = 0.0
	xf = was[0]
	_feet = was[1]
	_size = was[2]
	_eighth = was[3]
	_part = was[4]
	_pivot = was[5]
	_phase = was[6]
	tone = was[7]
	line = was[8]
	stance = was[9]

var _shift := 0.0


# ---------------------------------------------------------------- shapes

## A box of `size` centred on `at`; `bevel` cuts its upright edges and its rim.
func box(size: Vector3, at := Vector3.ZERO, bevel := 0.0, turn := 0.0) -> void:
	var b := Transform3D(Basis(Vector3.UP, turn), at)
	var h := size * 0.5
	if bevel <= 0.0:
		_rings([_quad(h.x, h.z, -h.y, b), _quad(h.x, h.z, h.y, b)], true)
		return
	var e := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.95)
	_rings([_oct(h.x - e, h.z - e, e, -h.y, b), _oct(h.x, h.z, e, -h.y + e, b), _oct(h.x, h.z, e, h.y - e, b), _oct(h.x - e, h.z - e, e, h.y, b)], true)


## A plank or pole from `a` to `b`, `w` wide and `t` thick (`up` says which way it lies flat).
func beam(a: Vector3, b: Vector3, w: float, t: float, up := Vector3.UP) -> void:
	var d := (b - a).normalized()
	var side := d.cross(up)
	if side.length_squared() < 0.0001:
		side = d.cross(Vector3.RIGHT)
	side = side.normalized() * w * 0.5
	var top := side.cross(d).normalized() * t * 0.5
	var r := func(p: Vector3) -> PackedVector3Array: return PackedVector3Array([p - side - top, p + side - top, p + side + top, p - side + top])
	_rings([r.call(a), r.call(b)], true)


## Turned on a lathe: `profile` = (radius, height) from the bottom up. Closed by itself at both ends.
func lathe(profile: PackedVector2Array, sides := 8, at := Vector3.ZERO, lean := Basis()) -> void:
	var rings := []
	for q in profile:
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * (i + 0.5) / sides
			ring.append(at + lean * Vector3(cos(a) * q.x, q.y, sin(a) * q.x))
		rings.append(ring)
	_rings(rings, true)


func cylinder(r: float, h: float, at := Vector3.ZERO, sides := 8, top := -1.0) -> void:
	lathe(PackedVector2Array([Vector2(r, 0), Vector2(r if top < 0.0 else top, h)]), sides, at)


func cone(r: float, h: float, at := Vector3.ZERO, sides := 8) -> void:
	lathe(PackedVector2Array([Vector2(r, 0), Vector2(0.001, h)]), sides, at)


## A ball with flat faces, `squash` times as high as wide.
func ball(r: float, at := Vector3.ZERO, sides := 7, bands := 4, squash := 1.0) -> void:
	var p := PackedVector2Array()
	for i in bands + 1:
		var a := -PI * 0.5 + PI * i / bands
		p.append(Vector2(maxf(cos(a) * r, 0.001), sin(a) * r * squash))
	lathe(p, sides, at)


## A pipe along `path`, from radius `r0` to `r1`: limbs, ropes, masts, bent trees.
func tube(path: PackedVector3Array, r0: float, r1 := -1.0, sides := 6) -> void:
	if r1 < 0.0:
		r1 = r0
	var rings := []
	var d0 := (path[1] - path[0]).normalized()
	var u := d0.cross(Vector3.RIGHT if absf(d0.x) < 0.8 else Vector3.UP).normalized()
	for i in path.size():
		var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		u = (u - d * u.dot(d)).normalized()
		var w := d.cross(u)
		var r := lerpf(r0, r1, float(i) / (path.size() - 1))
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			ring.append(path[i] + (u * cos(a) + w * sin(a)) * r)
		rings.append(ring)
	_rings(rings, true)


## Skin over ribs, for hulls and roofs: each rib is a closed outline (same number of points, seen from the front (-Z side)
## going round anticlockwise), ribs run from stern (+Z) to bow (-Z). Both ends are closed.
func loft(ribs: Array) -> void:
	var r := []
	for i in range(ribs.size() - 1, -1, -1):
		r.append(ribs[i])
	_rings(r, true)


## A boat's hull from its lines: for each station from bow to stern z, half width at the gunwale, height of the gunwale,
## half width at the bottom, height of the keel. The deck closes it at `deck` below the gunwale.
func hull(stations: Array, deck := 0.0) -> void:
	var ribs := []
	for s: Array in stations:
		var z: float = s[0]
		var w: float = s[1]
		var top: float = s[2]
		var b: float = s[3]
		var keel: float = s[4]
		var mid := lerpf(keel, top, 0.55)
		var wall := minf(w * 0.3, 0.12)
		var rib := PackedVector3Array([Vector3(b, keel, z), Vector3(lerpf(b, w, 0.72), mid, z), Vector3(w, top, z)])
		if deck > 0.0:
			rib.append(Vector3(w - wall, top, z))
			rib.append(Vector3(w - wall, top - deck, z))
			rib.append(Vector3(-w + wall, top - deck, z))
			rib.append(Vector3(-w + wall, top, z))
		rib.append(Vector3(-w, top, z))
		rib.append(Vector3(-lerpf(b, w, 0.72), mid, z))
		rib.append(Vector3(-b, keel, z))
		ribs.append(rib)
	ribs.reverse()
	_rings(ribs, true)


## Cloth from `origin`, `along` wide and `down` high, `nx` x `ny` cells, a thin slab. `bulge` (x, y 0..1) -> metres out of
## its plane; for P_FLAG the sway grows along `along`, for P_SAIL it is `sway` in the middle and none at the edge.
func cloth(origin: Vector3, along: Vector3, down: Vector3, nx := 3, ny := 2, bulge := Callable(), sway := 1.0) -> void:
	var out := along.cross(down).normalized()
	var thick := 0.03
	var pts := PackedVector3Array()
	var far := PackedFloat32Array()
	for side in 2:
		for j in ny + 1:
			for i in nx + 1:
				var u := float(i) / nx
				var v := float(j) / ny
				var b: float = bulge.call(u, v) if bulge.is_valid() else 0.0
				pts.append(origin + along * u + down * v + out * (b + (thick if side == 0 else -thick)))
				far.append(u * sway if _part == P_FLAG else sin(u * PI) * sin(v * PI) * sway)
	var w := nx + 1
	var n := w * (ny + 1)
	var t := PackedInt32Array()
	for j in ny:
		for i in nx:
			var a := j * w + i
			t.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w])
			t.append_array([n + a, n + a + w + 1, n + a + 1, n + a, n + a + w, n + a + w + 1])
	for i in nx:
		var a := i
		var b := ny * w + i
		t.append_array([a + 1, a, n + a, a + 1, n + a, n + a + 1, b, b + 1, n + b + 1, b, n + b + 1, n + b])
	for j in ny:
		var a := j * w
		var b := j * w + nx
		t.append_array([a, a + w, n + a + w, a, n + a + w, n + a, b + w, b, n + b, b + w, n + b, n + b + w])
	_outward(pts, t)
	solid(pts, t, far)


## Any closed solid: points and triangles (clockwise seen from outside, as Godot wants). Everything above ends up here.
func solid(pts: PackedVector3Array, t: PackedInt32Array, sway := PackedFloat32Array()) -> void:
	var p := xf * pts if xf != Transform3D() else pts
	var count := t.size()
	var flip := xf.basis.determinant() < 0.0
	var at := _v.size()
	_tmp.resize(p.size())
	_tmp.fill(Vector3.ZERO)
	# the body: three vertices of its own for each face, so that edges stay hard
	_grow(count, float(_part))
	for i in range(0, count, 3):
		var a := t[i]
		var b := t[i + 1]
		var c := t[i + 2]
		if flip:
			var s := b
			b = c
			c = s
		var pa := p[a]
		var pb := p[b]
		var pc := p[c]
		var n := (pc - pa).cross(pb - pa)
		_tmp[a] += n
		_tmp[b] += n
		_tmp[c] += n
		n = n.normalized()
		_v[at] = pa
		_v[at + 1] = pb
		_v[at + 2] = pc
		_n[at] = n
		_n[at + 1] = n
		_n[at + 2] = n
		_idx.append(at)
		_idx.append(at + 1)
		_idx.append(at + 2)
		if not sway.is_empty():
			_uv[at].x = sway[a]
			_uv[at + 1].x = sway[b]
			_uv[at + 2].x = sway[c]
		at += 3
	if _part == P_BODY and made >= M_STRAW and made < M_HULL and made != M_BLADE:   # where on the face a point lies: across, up
		for i in range(at - count, at, 3):
			var n := _n[i]
			for j in range(i, i + 3):
				var q := _v[j]
				_uv[j] = Vector2(q.x if absf(n.y) > 0.93 or absf(n.z) >= absf(n.x) else q.z, q.z if absf(n.y) > 0.93 else q.y)
	if soft > 0.0 or made != M_PLAIN:
		for i in count:
			var j := at - count + i
			if soft > 0.0:
				var q := _tmp[t[i - i % 3 + [0, 2, 1][i % 3]] if flip else t[i]].normalized()
				_n[j] = _n[j].lerp(q, soft).normalized()
			_c0[j * 4] = made
	tris += count / 3
	if line <= 0.0:
		return
	# the ink line: the same solid with shared corners, turned inside out; the shader pushes it outwards
	var np := p.size()
	_grow(np, _part + 100.0)
	var ink := Color(tone, clampf(line, 0.0, 1.0))
	for i in np:
		var n := _tmp[i].normalized()
		_v[at + i] = p[i]
		_n[at + i] = n
		_c[at + i] = ink
		_c0[(at + i) * 4] = n.x
		_c0[(at + i) * 4 + 1] = n.y
		_c0[(at + i) * 4 + 2] = n.z
		if not sway.is_empty():
			_uv[at + i].x = sway[i]
	for i in range(0, count, 3):
		_idx.append(at + t[i])
		_idx.append(at + (t[i + 1] if flip else t[i + 2]))
		_idx.append(at + (t[i + 2] if flip else t[i + 1]))


## The finished mesh, with the toon material on it.
func commit() -> ArrayMesh:
	var m := ArrayMesh.new()
	if _v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_TEX_UV2] = _uv2
	a[Mesh.ARRAY_CUSTOM0] = _c0
	a[Mesh.ARRAY_CUSTOM1] = _c1
	a[Mesh.ARRAY_INDEX] = _idx
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	m.surface_set_material(0, material())
	return m


func bounds() -> AABB:
	if _v.is_empty():
		return AABB()
	var b := AABB(_v[0], Vector3.ZERO)
	for p in _v:
		b = b.expand(p)
	return b


# ---------------------------------------------------------------- inside

## Room for `n` more vertices, filled with what is the same for all of them.
func _grow(n: int, id: float) -> void:
	var v := PackedVector3Array()
	v.resize(n)
	_v.append_array(v)
	_n.append_array(v)
	var c := PackedColorArray()
	c.resize(n)
	c.fill(Color(tone, 1.0))
	_c.append_array(c)
	var fig := _part >= P_TORSO and _part <= P_HELD or _part == P_CAPE
	var u := PackedVector2Array()
	u.resize(n)
	u.fill(Vector2(_size, _feet.y) if fig else Vector2.ZERO)
	_uv.append_array(u)
	u.fill(Vector2(_feet.x, _feet.z) if fig else Vector2.ZERO)
	_uv2.append_array(u)
	var at := _c0.size()
	_c0.resize(at + n * 4)
	_c1.resize(at + n * 4)
	var beat := fposmod(_phase + _shift, 0.99) + (_eighth + 8 * stance if fig else 0)
	for i in range(at, at + n * 4, 4):
		_c0[i + 3] = id
		_c1[i] = _pivot.x
		_c1[i + 1] = _pivot.y
		_c1[i + 2] = _pivot.z
		_c1[i + 3] = beat


## Rings of equal size (each anticlockwise seen from above / from the far end), joined and closed at both ends.
func _rings(rings: Array, caps: bool) -> void:
	var n: int = (rings[0] as PackedVector3Array).size()
	var pts := PackedVector3Array()
	for r: PackedVector3Array in rings:
		pts.append_array(r)
	var t := PackedInt32Array()
	for j in rings.size() - 1:
		for i in n:
			var a := j * n + i
			var b := j * n + (i + 1) % n
			t.append_array([a, b, b + n, a, b + n, a + n])
	if caps:
		_cap(t, rings[0], 0, false)
		_cap(t, rings[-1], (rings.size() - 1) * n, true)
	_outward(pts, t)
	solid(pts, t)


## Turns the whole solid the right way out: the winding of its sides depends on which way the rings or the cloth run.
static func _outward(pts: PackedVector3Array, t: PackedInt32Array) -> void:
	if _volume(pts, t) < 0.0:
		for i in range(0, t.size(), 3):
			var s := t[i + 1]
			t[i + 1] = t[i + 2]
			t[i + 2] = s


## Closes one end; the outline may be hollow (a hull with a sunken deck), so it is cut into triangles properly.
func _cap(t: PackedInt32Array, ring: PackedVector3Array, from: int, last: bool) -> void:
	var n := Vector3.ZERO
	for i in ring.size():
		n += ring[i].cross(ring[(i + 1) % ring.size()])
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.8 else Vector3.UP).normalized()
	var v := n.cross(u)
	var flat := PackedVector2Array()
	for p in ring:
		flat.append(Vector2(p.dot(u), p.dot(v)))
	var cut := PackedInt32Array()
	if ring.size() > 4:
		cut = Geometry2D.triangulate_polygon(flat)
	if cut.is_empty():
		for i in range(1, ring.size() - 1):
			cut.append_array([0, i, i + 1])
	var turn := 0.0
	for i in range(0, cut.size(), 3):
		turn += (flat[cut[i + 1]] - flat[cut[i]]).cross(flat[cut[i + 2]] - flat[cut[i]])
	# a cap runs the other way round than the sides at the first ring, the same way at the last
	var back := (turn > 0.0) != last
	for i in range(0, cut.size(), 3):
		t.append(from + cut[i])
		t.append(from + (cut[i + 2] if back else cut[i + 1]))
		t.append(from + (cut[i + 1] if back else cut[i + 2]))


## Signed volume, positive when the triangles are clockwise seen from outside.
static func _volume(p: PackedVector3Array, t: PackedInt32Array) -> float:
	var v := 0.0
	var o := p[0]
	for i in range(0, t.size(), 3):
		v -= (p[t[i]] - o).dot((p[t[i + 1]] - o).cross(p[t[i + 2]] - o))
	return v


func _quad(hx: float, hz: float, y: float, b: Transform3D) -> PackedVector3Array:
	return PackedVector3Array([b * Vector3(-hx, y, -hz), b * Vector3(-hx, y, hz), b * Vector3(hx, y, hz), b * Vector3(hx, y, -hz)])


func _oct(hx: float, hz: float, e: float, y: float, b: Transform3D) -> PackedVector3Array:
	return PackedVector3Array([b * Vector3(-hx, y, -hz + e), b * Vector3(-hx, y, hz - e), b * Vector3(-hx + e, y, hz), b * Vector3(hx - e, y, hz),
		b * Vector3(hx, y, hz - e), b * Vector3(hx, y, -hz + e), b * Vector3(hx - e, y, -hz), b * Vector3(-hx + e, y, -hz)])
