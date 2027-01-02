extends RefCounted
## What buildings, walls and posts share (group M4 of docs/ui/19-3d-moi-tran.md, 11.1): sharpened posts, banks with round
## ends, roofs, arched gate blocks, flat patches of colour (two triangles, no ink), and repainting of single faces.
## How they stand: a piece of wall, a gate and a bridge run along X; the outer side of a wall looks along -Z. A house
## has its door on +Z, like house.gd: unturned, it looks at the player. Sizes are those of the stage, where a soldier is
## about 5 m tall.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")

const INK := Color("2b1d14")
const WOOD := Color("7a5230")
const WOOD_DARK := Color("4f3320")
const WOOD_PALE := Color("a9793f")
const BAMBOO := Color("b9a24e")
const STRAW := Color("d3a84f")
const STRAW_DARK := Color("9c7433")
const STRAW_PALE := Color("ead08a")
const EARTH := Color("a98a5a")
const EARTH_DARK := Color("8a6a43")
const GRASS := Color("8a9a4a")
const PLASTER := Color("e2c48e")
const HOLE := Color("2a1a12")

var k: MeshKit
var _p := {}   # colour -> [points, triangles]


func _init(kit: MeshKit) -> void:
	k = kit


# ---------------------------------------------------------------- patches

## Four corners of a flat patch, seen from the side `out`; collected, drawn by flush().
func quad(tone: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, lift := 0.05) -> void:
	if not _p.has(tone):
		_p[tone] = [PackedVector3Array(), PackedInt32Array()]
	var n := (c - a).cross(b - a).normalized()
	var turn := n.dot(out) < 0.0
	if turn:
		n = -n
	n *= lift
	var pts: PackedVector3Array = _p[tone][0]
	var i := pts.size()
	pts.append_array([a + n, b + n, c + n, d + n])
	var t: PackedInt32Array = _p[tone][1]
	t.append_array([i, i + 2, i + 1, i, i + 3, i + 2] if turn else [i, i + 1, i + 2, i, i + 2, i + 3])
	_p[tone] = [pts, t]


## A patch on an upright wall that looks along `out` (x or z axis): middle, width, height.
func plate(tone: Color, mid: Vector3, w: float, h: float, out: Vector3, lift := 0.05) -> void:
	var s := Vector3(absf(out.z), 0, absf(out.x)).normalized() * w * 0.5
	var u := Vector3(0, h * 0.5, 0)
	quad(tone, mid - s - u, mid + s - u, mid + s + u, mid - s + u, out, lift)


## A patch lying on the ground or on a deck.
func floor_patch(tone: Color, mid: Vector3, w: float, d: float, lift := 0.03) -> void:
	quad(tone, mid + Vector3(-w, 0, -d) * 0.5, mid + Vector3(w, 0, -d) * 0.5, mid + Vector3(w, 0, d) * 0.5, mid + Vector3(-w, 0, d) * 0.5, Vector3.UP, lift)


func flush() -> void:
	var was := [k.line, k.tone]
	k.line = 0.0
	for tone: Color in _p:
		k.tone = tone
		k.solid(_p[tone][0], _p[tone][1])
	_p.clear()
	k.line = was[0]
	k.tone = was[1]


# ---------------------------------------------------------------- repainting

func mark() -> int:
	return k._v.size()


## Faces built since `from` that look up at least `steep` (1 = level) get another colour: the grass on a bank, the top
## of a wall. Costs no triangle.
func tops(from: int, tone: Color, steep := 0.6) -> void:
	faces(from, func(_p3: Vector3, n: Vector3) -> Color: return tone if n.y >= steep else Color(0, 0, 0, 0))


## The same by any rule: `pick`(middle of the face, its normal) -> colour, or alpha 0 to leave it.
func faces(from: int, pick: Callable) -> void:
	var i := from
	var n := k._v.size()
	while i < n:
		if k._c0[i * 4 + 3] > 50.0:   # the ink hull has one vertex a corner
			i += 1
			continue
		var c: Color = pick.call((k._v[i] + k._v[i + 1] + k._v[i + 2]) / 3.0, k._n[i])
		if c.a > 0.0:
			k._c[i] = c
			k._c[i + 1] = c
			k._c[i + 2] = c
		i += 3


# ---------------------------------------------------------------- solids

## A square post with a cut point, 14 triangles; `lean` moves its top.
func post(at: Vector3, h: float, w := 0.45, point := 0.5, lean := Vector3.ZERO, turn := 0.0) -> void:
	var pts := PackedVector3Array()
	for y: float in [0.0, h - point]:
		for i in 4:
			var a := turn + PI * 0.25 + PI * 0.5 * i
			pts.append(at + Vector3(cos(a), 0, sin(a)) * w * 0.7071 + Vector3(0, y, 0) + lean * (y / h))
	pts.append(at + Vector3(0, h, 0) + lean)
	var t := PackedInt32Array([0, 1, 2, 0, 2, 3])
	for i in 4:
		var b := (i + 1) % 4
		t.append_array([i, i + 4, b + 4, i, b + 4, b, i + 4, 8, b + 4])
	MeshKit._outward(pts, t)
	k.solid(pts, t)


## A block whose top is `top` times as large as its foot; stands on `at`. 12 triangles.
func block(size: Vector3, at: Vector3, top := Vector2.ONE, turn := 0.0) -> void:
	var b := Basis(Vector3.UP, turn)
	var ribs := []
	for q: Array in [[0.0, 1.0, 1.0], [size.y, top.x, top.y]]:
		var x: float = size.x * 0.5 * q[1]
		var z: float = size.z * 0.5 * q[2]
		ribs.append(PackedVector3Array([at + b * Vector3(-x, q[0], -z), at + b * Vector3(-x, q[0], z), at + b * Vector3(x, q[0], z), at + b * Vector3(x, q[0], -z)]))
	k.loft(ribs)


## A piece of bank or wall along X, `half` metres to each side, whose section is `shape` = [z, y] points round the outline.
## Beyond its ends it goes on `nose` metres and narrows to `pinch`, so that the next piece, turned a little, closes the
## gap in a curve, and an end that stands free is rounded. 7 x points - 4 triangles... 28 for a four-sided section.
func bank(shape: PackedVector2Array, half := 2.0, nose := 1.0, pinch := 0.8, drop := 0.93) -> void:
	var ribs := []
	for q: Array in [[-half - nose, pinch, drop], [-half, 1.0, 1.0], [half, 1.0, 1.0], [half + nose, pinch, drop]]:
		var rib := PackedVector3Array()
		for p in shape:
			rib.append(Vector3(q[0], p.y * q[2] if p.y > 0.0 else p.y, p.x * q[1]))
		ribs.append(rib)
	k.loft(ribs)


## Section of a bank: half width at the foot and at the top, height.
static func slope(foot: float, top: float, h: float, down := -0.3) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-foot, down), Vector2(foot, down), Vector2(top, h), Vector2(-top, h)])


## Everything under a front outline (x, y), pushed through from z0 to z1: gate blocks with their arches, gable walls.
func slab(outline: PackedVector2Array, z0: float, z1: float) -> void:
	var ribs := []
	for z: float in [z0, z1]:
		var rib := PackedVector3Array()
		for p in outline:
			rib.append(Vector3(p.x, p.y, z))
		ribs.append(rib)
	k.loft(ribs)


## Outline of a gate block: foot and top half width, height, and openings [middle x, half width, height where the arch
## springs, rise of the arch] from left to right. rise 0 = a flat head, narrower above (timber lined).
static func arched(foot: float, top: float, h: float, holes: Array, down := -0.3) -> PackedVector2Array:
	var o := PackedVector2Array([Vector2(-foot, down)])
	for q: Array in holes:
		for p in arch(q, down):
			o.append(p)
	o.append_array([Vector2(foot, down), Vector2(top, h), Vector2(-top, h)])
	return o


static func arch(q: Array, down := -0.3) -> PackedVector2Array:
	var x: float = q[0]
	var w: float = q[1]
	var y: float = q[2]
	var r: float = q[3]
	if r <= 0.0:
		return PackedVector2Array([Vector2(x - w, down), Vector2(x - w * 0.78, y), Vector2(x + w * 0.78, y), Vector2(x + w, down)])
	var o := PackedVector2Array([Vector2(x - w, down)])
	for i in 6:   # five stretches, so that the crown is level and not a point
		var a := PI - PI * i / 5.0
		o.append(Vector2(x + cos(a) * w, y + sin(a) * r / 0.951))
	o.append(Vector2(x + w, down))
	return o


## The ring of stones round an arch on the face that looks along `out_z`; seven patches.
func ring(tone: Color, q: Array, z: float, out_z: float, wide := 0.6) -> void:
	var a := arch(q, 0.0)
	var mid := Vector2(q[0], q[2])
	for i in a.size() - 1:
		var p := [a[i], a[i + 1]]
		var far := []
		for c: Vector2 in p:
			var d := (c - mid).normalized() if c.y >= mid.y else Vector2(signf(c.x - mid.x), 0)
			far.append(c + d * wide)
		quad(tone, Vector3(p[0].x, p[0].y, z), Vector3(p[1].x, p[1].y, z), Vector3(far[1].x, far[1].y, z), Vector3(far[0].x, far[0].y, z), Vector3(0, 0, out_z))


# ---------------------------------------------------------------- roofs

## Saddle roof, one thick skin that sags a little between ridge and eaves: half width (along the ridge, X), half depth,
## heights of eaves and ridge, thickness; `horn` lifts and lengthens the two ends of the ridge. 36 or 68 triangles.
func gable(wide: float, deep: float, low: float, high: float, thick := 0.3, sag := 0.08, horn := 0.0, out := 0.0) -> void:
	if horn == 0.0 and out == 0.0:
		var ribs := []
		for q: Array in [[-1.0, 0.0], [-0.5, 0.5 - sag], [0.0, 1.0], [0.5, 0.5 - sag], [1.0, 0.0]]:
			var y := lerpf(low, high, q[1])
			ribs.append(PackedVector3Array([Vector3(-wide, y - thick, deep * q[0]), Vector3(wide, y - thick, deep * q[0]), Vector3(wide, y, deep * q[0]), Vector3(-wide, y, deep * q[0])]))
		k.loft(ribs)
		return
	# a saddle: ribs along the ridge, each a chevron
	var along := []
	for q: Array in [[-1.0, 1.0], [-0.55, 0.22], [0.0, 0.0], [0.55, 0.22], [1.0, 1.0]]:
		var s: float = q[0]
		var up: float = horn * q[1]
		var xr: float = (wide + out * q[1]) * s
		var xe: float = wide * s
		along.append(PackedVector3Array([Vector3(xe, low - thick + up * 0.25, -deep), Vector3(xr, high - thick + up, 0), Vector3(xe, low - thick + up * 0.25, deep),
			Vector3(xe, low + up * 0.25, deep), Vector3(xr, high + up, 0), Vector3(xe, low + up * 0.25, -deep)]))
	k.loft(along)


## Hipped roof with four slopes: half width and depth at the eaves, half length of the ridge, heights, and how much the
## corners turn up. 62 triangles.
func hip(wide: float, deep: float, ridge: float, low: float, high: float, thick := 0.3, curl := 0.0, mid_y := 0.38) -> void:
	var ring8 := func(w: float, d: float, y: float, up: float) -> PackedVector3Array:
		return PackedVector3Array([Vector3(-w, y + up, -d), Vector3(-w, y, 0), Vector3(-w, y + up, d), Vector3(0, y, d),
			Vector3(w, y + up, d), Vector3(w, y, 0), Vector3(w, y + up, -d), Vector3(0, y, -d)])
	k.loft([ring8.call(wide * 0.96, deep * 0.96, low - thick, curl), ring8.call(wide, deep, low, curl),
		ring8.call(lerpf(wide, ridge, 0.5), deep * 0.5, lerpf(low, high, mid_y), curl * 0.12), ring8.call(ridge, 0.12, high, 0.0)])


## Rows of tiles on the two long slopes of the hip() with the same numbers, which lie on its skin. 4 triangles a row and side.
func hip_rows(tone: Color, n: int, wide: float, deep: float, ridge: float, low: float, high: float, curl := 0.0, mid_y := 0.38, w := 0.16, reach := 0.86) -> void:
	var at := func(u: float, row: int, s: float) -> Vector3:
		match row:
			0: return Vector3(wide * u, low + curl * absf(u), deep * s)
			1: return Vector3(lerpf(wide, ridge, 0.5) * u, lerpf(low, high, mid_y) + curl * 0.12 * absf(u), deep * 0.5 * s)
		return Vector3(ridge * u, high, 0.12 * s)
	for i in n:
		var u := lerpf(-reach, reach, float(i) / (n - 1))
		var d := Vector3(w * 0.5, 0, 0)
		for s: float in [-1.0, 1.0]:
			for row in 2:
				var a: Vector3 = at.call(u, row, s)
				var b: Vector3 = at.call(u, row + 1, s)
				quad(tone, a - d, a + d, b + d, b - d, Vector3(0, 1, 0.3 * s), 0.14)


## Two courses of straw and a ridge tied down: what makes a roof of thatch. 84 triangles and 8 for each seam.
func thatch(wide: float, deep: float, low: float, high: float, tone: Color, dark: Color, seams := 4) -> void:
	var was := k.made
	k.made = MeshKit.M_STRAW
	k.tone = dark
	gable(wide, deep, low, high - 0.35, 0.4)
	k.tone = tone
	gable(wide * 0.95, deep * 0.76, lerpf(low, high, 0.26), high + 0.1, 0.36)
	k.tone = dark
	k.beam(Vector3(-wide * 0.97, high + 0.15, 0), Vector3(wide * 0.97, high + 0.15, 0), 0.85, 0.36)
	var xs := []
	for i in seams:
		xs.append(lerpf(-wide * 0.8, wide * 0.8, (i + 0.5) / seams) + 0.25 * (i % 2))
	strips(dark, xs, deep * 0.76, lerpf(low, high, 0.26), high + 0.1, 0.16, 0.2, 0.84)
	fringe(tone, wide * 0.93, deep * 0.76, lerpf(low, high, 0.26), deep * 0.2, lerpf(low, high, 0.26) * 0.25 + low * 0.75 - lerpf(low, high, 0.26), 7)
	k.made = was


## Straw hanging over an edge at (z = +-deep, y): `n` teeth on each side, `run` further out and `fall` (negative) lower.
func fringe(tone: Color, wide: float, deep: float, y: float, run: float, fall: float, n: int) -> void:
	var w := wide * 2.0 / n
	for s: float in [-1.0, 1.0]:
		for i in n:
			var x := -wide + w * i
			var long := [1.0, 0.72, 0.9, 0.6, 1.05][(i * 2 + int(s)) % 5] as float
			quad(tone, Vector3(x, y, deep * s), Vector3(x + w, y, deep * s), Vector3(x + w * 0.72, y + fall * long, (deep + run * long) * s), Vector3(x + w * 0.3, y + fall * long, (deep + run * long) * s), Vector3(0, 1, 0.5 * s), 0.1)


## The gable wall that fills the triangle under a saddle roof.
func gables(w: float, d: float, low: float, high: float) -> void:
	k.loft([PackedVector3Array([Vector3(-w, low, -d), Vector3(-w, low, d), Vector3(-w, high, 0)]), PackedVector3Array([Vector3(w, low, -d), Vector3(w, low, d), Vector3(w, high, 0)])])


## Rows of tiles or bundles of straw: thin strips down both slopes of a saddle roof.
func strips(tone: Color, xs: Array, deep: float, low: float, high: float, w := 0.14, from := 0.08, to := 0.95, sag := 0.08) -> void:
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			for part: Array in [[from, 0.5], [0.5, to]]:
				var at := func(v: float) -> Vector3:
					var h := lerpf(1.0, 0.5 - sag, v / 0.5) if v <= 0.5 else lerpf(0.5 - sag, 0.0, (v - 0.5) / 0.5)
					return Vector3(x, lerpf(low, high, h), s * deep * v)
				var a: Vector3 = at.call(part[0])
				var b: Vector3 = at.call(part[1])
				var d := Vector3(w * 0.5, 0, 0)
				quad(tone, a - d, a + d, b + d, b - d, Vector3.UP, 0.04)


## A pennant or a small square flag on a pole, seen from both sides.
func flag(foot: Vector3, h: float, tone: Color, w := 1.6, down := 1.0, pole := 0.16) -> void:
	k.tone = WOOD_DARK
	k.beam(foot, foot + Vector3(0, h, 0), pole, pole, Vector3.FORWARD)
	k.part(MeshKit.P_FLAG, foot + Vector3(0, h, 0))
	k.tone = tone
	k.cloth(foot + Vector3(pole * 0.4, h - 0.1, 0), Vector3(w, 0, 0), Vector3(0, -down, 0), 3, 1)
	k.part(MeshKit.P_BODY)
