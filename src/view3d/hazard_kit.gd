extends RefCounted
## What the hazards and objects of group M5 share (storm, gust, slide, flood, water_folk, pest, goods, cart...): round
## clouds, folk-print scrolls, curling waves, rocks, leaves, rain. All of it goes into one MeshKit, one draw call.
##   var h := Hazard.new(k)
##   h.drift(0.3, 0.2)      # what follows swims round on a circle of 0.3 m, its beat shifted by 0.2
##   h.blob(...); h.scroll(...)
##   h.still()              # must end it
## SCALE: everything of this group is built in metres of the SCENE (a light soldier of a land battle stands 5 m tall there),
## not life size: a scene that multiplies by the size of a unit has to undo that.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const INK := Color("3b2416")
const FOAM := Color("f4f0e0")
const GOLD := Color("e0a92e")

var k: MeshKit
var _from := 0
var _sway := 0.0


## Everything drawn by `draw` (a Callable(kit, hazard)) `size` times as large, standing on the same ground.
func larger(draw: Callable, size: float) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
	draw.call(k, self)
	still()
	k.xf = was


func _init(kit: MeshKit) -> void:
	k = kit


## The solids up to still() belong together and swim round in a small circle (the shader's P_SAIL; its pivot stays on the
## ground, because above 4 m the shader takes it for a ship's sail).
func drift(amount: float, phase := 0.0) -> void:
	still()
	_from = k._v.size()
	_sway = amount
	k.part(MeshKit.P_SAIL, Vector3.ZERO, fposmod(phase, 1.0))


func still() -> void:
	if _sway > 0.0:
		var uv := k._uv
		for i in range(_from, uv.size()):
			uv[i] = Vector2(_sway, 0.0)
		k._uv = uv
	_sway = 0.0
	k.part(MeshKit.P_BODY)


## An egg of `r` (half width, half height, half length): 2 x sides x (bands - 1) triangles. `low` = flatter below, as clouds are.
func blob(at: Vector3, r: Vector3, tone: Color, sides := 7, bands := 4, low := 1.0, lean := Basis()) -> void:
	var p := PackedVector3Array([at + lean * Vector3(0, -r.y * low, 0)])
	var t := PackedInt32Array()
	for j in range(1, bands):
		var a := -PI * 0.5 + PI * j / bands
		for i in sides:
			var b := TAU * (i + 0.5 * (j % 2)) / sides
			p.append(at + lean * Vector3(cos(b) * cos(a) * r.x, sin(a) * r.y * (low if a < 0.0 else 1.0), sin(b) * cos(a) * r.z))
	p.append(at + lean * Vector3(0, r.y, 0))
	var top := p.size() - 1
	for i in sides:
		var n := (i + 1) % sides
		t.append_array([0, 1 + i, 1 + n])
		for j in bands - 2:
			var a := 1 + j * sides
			if j % 2 == 0:   # the next ring is turned back by half a step
				t.append_array([a + i, a + sides + n, a + n, a + i, a + sides + i, a + sides + n])
			else:
				t.append_array([a + i, a + sides + i, a + n, a + n, a + sides + i, a + sides + n])
		t.append_array([top, top - sides + n, top - sides + i])
	MeshKit._outward(p, t)
	k.tone = tone
	k.solid(p, t)


## A brush stroke laid on something: `path` with the way out of the surface at each point; no ink. Two triangles a step.
func stroke(path: PackedVector3Array, out: PackedVector3Array, w0: float, w1: float, tone: Color, lift := 0.06) -> void:
	var p := PackedVector3Array()
	var t := PackedInt32Array()
	var last := path.size() - 1
	for i in last + 1:
		var d := path[mini(i + 1, last)] - path[maxi(i - 1, 0)]
		var n := out[mini(i, out.size() - 1)].normalized()
		var side := d.cross(n).normalized() * lerpf(w0, w1, float(i) / last) * 0.5
		p.append_array([path[i] + n * lift - side, path[i] + n * lift + side])
	for i in last:
		var a := i * 2
		var turn := (p[a + 2] - p[a]).cross(p[a + 1] - p[a]).dot(out[mini(i, out.size() - 1)]) < 0.0
		t.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3] if turn else [a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var was := k.line
	k.line = 0.0
	k.tone = tone
	k.solid(p, t)
	k.line = was


## The curl of the folk prints on a blob: a spiral round `dir`, `size` = how much of the blob it covers (0.5 = half a radius).
func scroll(at: Vector3, r: Vector3, dir: Vector3, size: float, tone: Color, w := 0.3, turns := 1.6, hand := 1.0, steps := 11, tail := 0.0) -> void:
	var d := dir.normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := u.cross(d)
	var path := PackedVector3Array()
	var out := PackedVector3Array()
	for i in steps + 1:
		var q := float(i) / steps
		var a := hand * q * turns * TAU - PI * 0.5
		var far := size * lerpf(1.0, 0.12, q)
		var s := (d + u * cos(a) * far + v * sin(a) * far - u * hand * tail * size * pow(1.0 - q, 4.0)).normalized()
		path.append(at + s * r * 1.03)
		out.append((s / r).normalized())
	stroke(path, out, w, w * 0.4, tone)


## A flat outline cut out of a board: `p` in the plane of `x` and `y` at `at`, `thick` deep. Lightning, leaves, stars, fins.
## `sway`: how far the cloth may move at q.x = 1, for what is drawn inside part(P_FLAG).
func cut(p: PackedVector2Array, at: Vector3, x: Vector3, y: Vector3, thick: float, tone: Color, sway := 0.0) -> void:
	var n := x.cross(y).normalized() * thick * 0.5
	var pts := PackedVector3Array()
	var far := PackedFloat32Array()
	for s: float in [1.0, -1.0]:
		for q in p:
			pts.append(at + x * q.x + y * q.y + n * s)
			far.append(maxf(q.x, 0.0) * sway)
	var t := PackedInt32Array()
	var c := Geometry2D.triangulate_polygon(p)
	var m := p.size()
	var turn := not Geometry2D.is_polygon_clockwise(p)
	for i in range(0, c.size(), 3):
		var ccw := (p[c[i + 1]] - p[c[i]]).cross(p[c[i + 2]] - p[c[i]]) > 0.0
		t.append_array([c[i], c[i + 2], c[i + 1], m + c[i], m + c[i + 1], m + c[i + 2]] if ccw else [c[i], c[i + 1], c[i + 2], m + c[i], m + c[i + 2], m + c[i + 1]])
	for i in m:
		var j := (i + 1) % m
		t.append_array([i, j, m + j, i, m + j, m + i] if turn else [i, m + j, j, i, m + i, m + j])
	MeshKit._outward(pts, t)
	k.tone = tone
	k.solid(pts, t, far if sway > 0.0 else PackedFloat32Array())


## Lightning from `a` down to `b`, thinner and thinner.
func bolt(a: Vector3, b: Vector3, w: float, tone := GOLD) -> void:
	var y := a - b
	cut(PackedVector2Array([Vector2(-0.3, 1.0), Vector2(0.62, 1.0), Vector2(0.18, 0.66), Vector2(0.72, 0.66), Vector2(0.1, 0.34), Vector2(0.5, 0.34), Vector2(-0.35, 0.0),
		Vector2(-0.1, 0.28), Vector2(-0.55, 0.28), Vector2(-0.1, 0.6), Vector2(-0.75, 0.6)]), b, Vector3(w, 0, 0), y, w * 0.28, tone)


## One falling drop or streak of rain, `d` long: six triangles.
func drop(at: Vector3, d: Vector3, w: float, tone: Color) -> void:
	var u := d.cross(Vector3.BACK).normalized() * w
	var v := d.cross(u).normalized() * w
	var p := PackedVector3Array([at, at + d * 0.72 + u, at + d * 0.72 - u * 0.5 + v * 0.87, at + d * 0.72 - u * 0.5 - v * 0.87, at + d])
	var t := PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 1, 4, 2, 1, 4, 3, 2, 4, 1, 3])
	MeshKit._outward(p, t)
	k.tone = tone
	k.solid(p, t)


## A leaf or a sheet of paper in the wind: a bent diamond, eight triangles.
func leaf(at: Vector3, x: Vector3, z: Vector3, tone: Color) -> void:
	var n := x.cross(z).normalized() * minf(x.length(), z.length()) * 0.3
	var p := PackedVector3Array([at - z, at + x, at + z, at - x, at + n, at + n * 0.45])
	var t := PackedInt32Array([4, 0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 5, 1, 0, 5, 2, 1, 5, 3, 2, 5, 0, 3])
	MeshKit._outward(p, t)
	k.tone = tone
	k.solid(p, t)


## A wave that breaks towards -Z. `side` = its cut: points (z, y) going round, the same for every rib; `ribs` = [x, scale
## of the height, scale of the length, shift in z]. The ink line follows the crest.
func wave(side: PackedVector2Array, ribs: Array, tone: Color) -> void:
	var out := []
	for r: Array in ribs:
		var ring := PackedVector3Array()
		for q in side:
			ring.append(Vector3(r[0], q.y * r[1], q.x * r[2] + r[3]))
		out.append(ring)
	k.tone = tone
	k._rings(out, true)


## The same point of the wave as wave() builds: number `i` of the cut, at `u` ribs from the first.
static func on_wave(side: PackedVector2Array, ribs: Array, i: float, u: float) -> Vector3:
	var a: Array = ribs[clampi(int(u), 0, ribs.size() - 1)]
	var b: Array = ribs[clampi(int(u) + 1, 0, ribs.size() - 1)]
	var f := u - int(u)
	var q := side[int(i) % side.size()].lerp(side[(int(i) + 1) % side.size()], i - int(i))
	return Vector3(a[0], q.y * a[1], q.x * a[2] + a[3]).lerp(Vector3(b[0], q.y * b[1], q.x * b[2] + b[3]), f)


## A boulder: a blob whose corners are pushed in and out, always the same for the same `seed`.
func rock(at: Vector3, r: Vector3, tone: Color, seed_ := 1, sides := 6, bands := 3, rough := 0.22) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var p := PackedVector3Array([at + Vector3(0, -r.y, 0)])
	var t := PackedInt32Array()
	for j in range(1, bands):
		var a := -PI * 0.5 + PI * j / bands
		for i in sides:
			var b := TAU * (i + rng.randf_range(-0.2, 0.2) + 0.5 * (j % 2)) / sides
			var f := rng.randf_range(1.0 - rough, 1.0 + rough)
			p.append(at + Vector3(cos(b) * cos(a) * r.x * f, sin(a) * r.y * rng.randf_range(1.0 - rough, 1.0 + rough), sin(b) * cos(a) * r.z * f))
	p.append(at + Vector3(r.x * rng.randf_range(-rough, rough), r.y, r.z * rng.randf_range(-rough, rough)))
	var top := p.size() - 1
	for i in sides:
		var n := (i + 1) % sides
		t.append_array([0, 1 + i, 1 + n])
		for j in bands - 2:
			var a := 1 + j * sides
			if j % 2 == 0:
				t.append_array([a + i, a + sides + n, a + n, a + i, a + sides + i, a + sides + n])
			else:
				t.append_array([a + i, a + sides + i, a + n, a + n, a + sides + i, a + sides + n])
		t.append_array([top, top - sides + n, top - sides + i])
	MeshKit._outward(p, t)
	k.tone = tone
	k.solid(p, t)


## A log or trunk with its pale cut ends, `cut_` = tone of the wood inside.
func trunk(a: Vector3, b: Vector3, r0: float, r1: float, bark: Color, cut_: Color, sides := 6) -> void:
	k.tone = bark
	k.tube(PackedVector3Array([a, b]), r0, r1, sides)
	var d := (b - a).normalized()
	var u := d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
	var w := d.cross(u)
	var p := PackedVector3Array()
	var t := PackedInt32Array()
	for e in 2:
		var c := (a if e == 0 else b) + d * (0.04 if e == 1 else -0.04)
		var r := (r0 if e == 0 else r1) * 0.72
		var at := p.size()
		for s in sides:
			p.append(c + (u * cos(TAU * s / sides) + w * sin(TAU * s / sides)) * r)
		for s in range(1, sides - 1):
			t.append_array([at, at + s, at + s + 1] if (p[at + 2] - p[at]).cross(p[at + 1] - p[at]).dot(d) * (1.0 if e == 1 else -1.0) > 0.0 else [at, at + s + 1, at + s])
	var was := k.line
	k.line = 0.0
	k.tone = cut_
	k.solid(p, t)
	k.line = was


## Angry brows and eyes, the storm as the folk prints show it: on a blob, seen from `-Z` and above. `tilt` = how far up it looks.
func scowl(at: Vector3, r: Vector3, size: float, eye: Color, tilt := 0.35) -> void:
	for s: float in [-1.0, 1.0]:
		var put := func(x: float, y: float) -> Vector3: return Vector3(x * size * s, tilt + y * size, -1.0).normalized()
		var path := PackedVector3Array()
		var out := PackedVector3Array()
		for q: Array in [[0.06, 0.02], [0.3, 0.16], [0.62, 0.34], [0.9, 0.3]]:   # brow
			var d: Vector3 = put.call(q[0], q[1])
			path.append(at + d * r * 1.05)
			out.append((d / r).normalized())
		stroke(path, out, size * r.x * 0.24, size * r.x * 0.1, INK, 0.16)
		for e: Array in [[0.15, FOAM if eye == GOLD else eye, 0.07], [0.07, INK, 0.16]]:   # the white, the pupil
			var d: Vector3 = put.call(0.36 - (0.03 if e[0] < 0.1 else 0.0), -0.03)
			var n := (d / r).normalized()
			var u := n.cross(Vector3.UP).normalized()
			var v := u.cross(n)
			var c := at + d * r * 1.04 + n * float(e[2])
			var p := PackedVector3Array()
			for i in 6:
				var a := TAU * i / 6.0
				p.append(c + (u * cos(a) * 1.25 + v * sin(a)) * float(e[0]) * size * r.x)
			var t := PackedInt32Array()
			for i in range(1, 5):
				t.append_array([0, i, i + 1] if (p[2] - p[0]).cross(p[1] - p[0]).dot(n) > 0.0 else [0, i + 1, i])
			var was := k.line
			k.line = 0.0
			k.tone = e[1]
			k.solid(p, t)
			k.line = was


# ---------------------------------------------------------------- water

## The cut of a breaking wave as the prints draw it, (z, y) for a wave 1 m high: up its back, over, down its hollow front.
const CUT := [Vector2(0.9, 0.0), Vector2(0.54, 0.36), Vector2(0.32, 0.74), Vector2(0.12, 0.98), Vector2(-0.12, 1.05), Vector2(-0.36, 0.98),
	Vector2(-0.34, 0.84), Vector2(-0.12, 0.7), Vector2(-0.03, 0.42), Vector2(-0.2, 0.14), Vector2(-0.52, 0.0)]
const LIP := [Vector2(-0.24, 1.07), Vector2(-0.4, 1.02), Vector2(-0.45, 0.88), Vector2(-0.3, 0.93)]


## A whole breaker, `size` = width, height, length: water, a foam lip, pale brush strokes that run up its back and over the
## crest, and `beads` claws of foam on the lip. Breaks towards -Z. With n ribs: 22 (n - 1) + 18 triangles, lip 8 (n - 1) + 4,
## 14 a stroke, 20 a bead.
func breaker(at: Vector3, size: Vector3, tone: Color, n := 5, strokes := 4, beads := 4, foam := FOAM, yaw := 0.0, ends := 0.3) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis(Vector3.UP, yaw), at)
	var ribs := []
	for i in n:
		var u := 2.0 * i / (n - 1) - 1.0
		ribs.append([u * size.x * 0.5, size.y * lerpf(ends, 1.0, sqrt(maxf(0.0, 1.0 - u * u))) * (1.0 if i % 2 == 0 else 0.92), size.z * lerpf(0.6, 1.0, 1.0 - u * u), size.z * 0.34 * u * u])
	var side := PackedVector2Array(CUT)
	var lip := PackedVector2Array(LIP)
	wave(side, ribs, tone)
	wave(lip, ribs, foam)
	for i in strokes:
		var u := (n - 1) * (i + 0.5) / strokes
		var wide := size.x / strokes * 0.26
		run(side, ribs, [0.5, 1.0, 2.0, 3.0, 3.9], u, wide, foam if i % 2 == 0 else tone.lightened(0.35))
		run(side, ribs, [10.0, 9.0, 8.0, 7.2], clampf(u + 0.1, 0.0, n - 1.001), wide, foam if i % 2 == 0 else tone.lightened(0.35))
	for i in beads:
		var u := (n - 1) * (i + 0.5) / beads
		var r := size.y * (0.1 if i % 2 == 0 else 0.075)
		blob(on_wave(lip, ribs, 1.9, u), Vector3(r * 1.1, r * 1.6, r), foam, 5, 3)
	k.xf = was


## A brush stroke along the cut of a wave or a slope, through its points `at`, at `u` ribs from the first.
func run(side: PackedVector2Array, ribs: Array, at: Array, u: float, w: float, tone: Color, w1 := -1.0) -> void:
	var path := PackedVector3Array()
	var out := PackedVector3Array()
	var n := float(side.size())
	for i: float in at:
		path.append(on_wave(side, ribs, i, u))
		var d := on_wave(side, ribs, fposmod(i + 0.3, n), u) - on_wave(side, ribs, fposmod(i - 0.3, n), u)
		out.append(Vector3(0, -d.z, d.y))
	stroke(path, out, w, w * 0.4 if w1 < 0.0 else w1, tone, 0.07)


# ---------------------------------------------------------------- creatures

## A body along `path`: [middle, half width, half height] from tail to head, lying in the YZ plane. 2 x sides a piece.
func body(path: Array, tone: Color, sides := 6) -> void:
	var rings := []
	for i in path.size():
		var d: Vector3 = (path[mini(i + 1, path.size() - 1)][0] - path[maxi(i - 1, 0)][0]).normalized()
		var up := Vector3.RIGHT.cross(d).normalized()
		if up.y < 0.0:
			up = -up
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * (s + 0.5) / sides
			ring.append(path[i][0] + Vector3.RIGHT * cos(a) * float(path[i][1]) + up * sin(a) * float(path[i][2]))
		rings.append(ring)
	k.tone = tone
	k._rings(rings, true)


## A round eye that looks out at the side: pale ball, dark pupil. 20 + 4 triangles.
func eye(at: Vector3, out: Vector3, r: float, tone: Color, pupil := INK) -> void:
	blob(at, Vector3.ONE * r, tone, 5, 3)
	var n := out.normalized()
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized() * r * 0.62
	var v := u.cross(n)
	var c := at + n * r * 1.02
	var p := PackedVector3Array([c - u, c - v, c + u, c + v])
	var t := PackedInt32Array([0, 1, 2, 0, 2, 3])
	if (p[2] - p[0]).cross(p[1] - p[0]).dot(n) < 0.0:
		t = PackedInt32Array([0, 2, 1, 0, 3, 2])
	var was := k.line
	k.line = 0.0
	k.tone = pupil
	k.solid(p, t)
	k.line = was


# ---------------------------------------------------------------- things of wood, straw and cloth

## A cart wheel that stands along Z: rim, pale face with spokes, hub. 28 + 12 + 2 x 2 x `spokes` triangles.
func wheel(at: Vector3, r: float, wide: float, rim: Color, face: Color, spokes := 4, sides := 8) -> void:
	var lean := Basis(Vector3.BACK, PI * 0.5)
	k.tone = rim
	k.lathe(PackedVector2Array([Vector2(r, -wide * 0.5), Vector2(r, wide * 0.5)]), sides, at, lean)
	k.tone = face
	k.box(Vector3(wide * 2.0, r * 0.36, r * 0.36), at)
	for s: float in [-1.0, 1.0]:
		for i in spokes:
			var a := PI * i / spokes
			var d := Vector3(0, sin(a), cos(a)) * r * 0.86
			var c := at + Vector3(s * wide * 0.5, 0, 0)
			stroke(PackedVector3Array([c - d, c + d]), PackedVector3Array([Vector3(s, 0, 0)]), r * 0.2, r * 0.2, face, 0.05 + 0.006 * i)


## A full sack lying down, pinched at both ends like a pillow; 28 triangles.
func sack(at: Vector3, r: Vector3, tone: Color, turn := 0.0) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis(Vector3.UP, turn), at)
	var soft := k.soft
	k.soft = 0.5   # full and heavy, not cut from wood
	var q := 1.3   # four corners on a circle: this makes the flat sides reach r
	body([[Vector3(0, 0, r.z), r.x * 1.15, r.y * 0.14], [Vector3(0, 0, r.z * 0.55), r.x * q, r.y * q], [Vector3(0, 0, -r.z * 0.55), r.x * q, r.y * q], [Vector3(0, 0, -r.z), r.x * 1.15, r.y * 0.14]], tone, 4)
	k.soft = soft
	k.xf = was


## A sack that stands, tied at the neck with a cord: `s` = 1 is 1.25 m tall. 76 triangles.
func bag(at: Vector3, s: float, tone: Color, lean := 0.0) -> void:
	var soft := k.soft
	k.soft = 0.6
	var b := Basis(Vector3.BACK, lean).scaled(Vector3.ONE * s)
	k.tone = tone
	k.lathe(PackedVector2Array([Vector2(0.44, 0), Vector2(0.60, 0.24), Vector2(0.55, 0.62), Vector2(0.15, 0.95), Vector2(0.27, 1.22)]), 7, at, b)
	k.soft = soft
	var line := k.line
	k.line = 0.0
	k.tone = Color("7a4a26")
	k.lathe(PackedVector2Array([Vector2(0.21, 0.90), Vector2(0.21, 0.99)]), 5, at, b)
	k.line = line


## An ox that pulls: body, head with horns, four legs that walk with action 1. `at` = the ground under it, 2.9 m long.
func ox(at: Vector3, tone: Color) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis(), at)
	var soft := k.soft
	k.soft = 0.5
	body([[Vector3(0, 1.72, 1.45), 0.4, 0.42], [Vector3(0, 1.6, 0.9), 0.66, 0.72], [Vector3(0, 1.6, -0.3), 0.7, 0.76], [Vector3(0, 1.9, -0.9), 0.5, 0.72], [Vector3(0, 1.85, -1.4), 0.3, 0.42]], tone, 6)
	body([[Vector3(0, 2.1, -1.25), 0.26, 0.3], [Vector3(0, 2.05, -1.65), 0.36, 0.34], [Vector3(0, 1.72, -2.2), 0.24, 0.22]], tone.lightened(0.08), 5)
	k.soft = soft
	k.tone = Color("efe2c0")
	for s: float in [-1.0, 1.0]:
		k.tube(PackedVector3Array([Vector3(0.15 * s, 2.25, -1.55), Vector3(0.8 * s, 2.75, -1.75)]), 0.15, 0.03, 3)
	k.figure(k.xf.origin, 1.9)
	for z: float in [-0.75, 1.05]:
		for s: float in [-1.0, 1.0]:
			k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.34 * s, 1.55, z), 0.0 if z < 0.0 else 0.5)
			k.tone = tone.darkened(0.14)
			k.beam(Vector3(0.34 * s, 1.5, z), Vector3(0.34 * s, 0.0, z), 0.32, 0.36, Vector3.FORWARD)
	k.figure()
	k.part(MeshKit.P_BODY)
	k.xf = was
