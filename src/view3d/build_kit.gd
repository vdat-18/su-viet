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
const STRAW := Color("cfa85c")
const STRAW_DARK := Color("9c7433")
const STRAW_PALE := Color("ead08a")
const EARTH := Color("a98a5a")
const EARTH_DARK := Color("8a6a43")
const GRASS := Color("8a9a4a")
const PLASTER := Color("e2c48e")
const HOLE := Color("2a1a12")

var k: MeshKit
var _p := {}   # [colour, what it is made of] -> [points, triangles]


func _init(kit: MeshKit) -> void:
	k = kit


# ---------------------------------------------------------------- patches

## Four corners of a flat patch, seen from the side `out`; collected, drawn by flush().
func quad(tone: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, lift := 0.05) -> void:
	var key := [tone, k.made]
	if not _p.has(key):
		_p[key] = [PackedVector3Array(), PackedInt32Array()]
	var n := (c - a).cross(b - a).normalized()
	var turn := n.dot(out) < 0.0
	if turn:
		n = -n
	n *= lift
	var pts: PackedVector3Array = _p[key][0]
	var i := pts.size()
	pts.append_array([a + n, b + n, c + n, d + n])
	var t: PackedInt32Array = _p[key][1]
	t.append_array([i, i + 2, i + 1, i, i + 3, i + 2] if turn else [i, i + 1, i + 2, i, i + 2, i + 3])
	_p[key] = [pts, t]


## A patch on an upright wall that looks along `out` (x or z axis): middle, width, height.
func plate(tone: Color, mid: Vector3, w: float, h: float, out: Vector3, lift := 0.05) -> void:
	var s := Vector3(absf(out.z), 0, absf(out.x)).normalized() * w * 0.5
	var u := Vector3(0, h * 0.5, 0)
	quad(tone, mid - s - u, mid + s - u, mid + s + u, mid - s + u, out, lift)


## A patch lying on the ground or on a deck.
func floor_patch(tone: Color, mid: Vector3, w: float, d: float, lift := 0.03) -> void:
	quad(tone, mid + Vector3(-w, 0, -d) * 0.5, mid + Vector3(w, 0, -d) * 0.5, mid + Vector3(w, 0, d) * 0.5, mid + Vector3(-w, 0, d) * 0.5, Vector3.UP, lift)


func flush() -> void:
	var was := [k.line, k.tone, k.made]
	k.line = 0.0
	for key: Array in _p:
		k.tone = key[0]
		k.made = key[1]
		k.solid(_p[key][0], _p[key][1])
	_p.clear()
	k.line = was[0]
	k.tone = was[1]
	k.made = was[2]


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
## corners turn up: the eaves run level in the middle and sweep up and out at the corners. 108 triangles.
func hip(wide: float, deep: float, ridge: float, low: float, high: float, thick := 0.3, curl := 0.0, mid_y := 0.38) -> void:
	var ring := func(w: float, d: float, y: float, up: float, out: float) -> PackedVector3Array:
		var o := PackedVector3Array()
		var at := func(u: float, v: float) -> void:   # u, v = -1..1 along the two sides
			var c := pow(absf(u) * absf(v), 3.0)
			o.append(Vector3(w * u * (1.0 + out * c), y + up * c, d * v * (1.0 + out * c)))
		for q: Array in [[-1.0, -1.0], [-1.0, -0.6], [-1.0, 0.6], [-1.0, 1.0], [-0.72, 1.0], [0.0, 1.0], [0.72, 1.0], [1.0, 1.0], [1.0, 0.6], [1.0, -0.6], [1.0, -1.0], [0.72, -1.0], [0.0, -1.0], [-0.72, -1.0]]:
			at.call(q[0], q[1])
		return o
	k.loft([ring.call(wide * 0.95, deep * 0.94, low - thick, curl, 0.03), ring.call(wide, deep, low, curl, 0.04),
		ring.call(lerpf(wide, ridge, 0.5), deep * 0.5, lerpf(low, high, mid_y), curl * 0.16, 0.0), ring.call(ridge, 0.12, high, 0.0, 0.0)])


## What lies on the edges of that hip() (the same numbers): four ribs that end in an upturned tip, and the ridge, a little
## higher at its two ends. `w` = how thick. 100 triangles.
func hip_ribs(wide: float, deep: float, ridge: float, low: float, high: float, curl := 0.0, mid_y := 0.38, w := 0.3) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.tube(PackedVector3Array([Vector3(ridge * x, high, 0), Vector3(lerpf(wide, ridge, 0.5) * x, lerpf(low, high, mid_y) + curl * 0.16 + w * 0.3, deep * 0.5 * z),
				Vector3(wide * 1.03 * x, low + curl + w * 0.3, deep * 1.03 * z), Vector3(wide * 1.03 * x + 0.3 * x, low + curl * 1.35 + 0.35, deep * 1.03 * z + 0.25 * z)]), w * 0.62, w * 0.3, 3)
	k.tube(PackedVector3Array([Vector3(-ridge - 0.25, high + 0.5, 0), Vector3(-ridge * 0.72, high + 0.12, 0), Vector3(ridge * 0.72, high + 0.12, 0), Vector3(ridge + 0.25, high + 0.5, 0)]), w, w, 4)


## Thatch on a house with two gables: one thick soft skin, its eaves cut unevenly, darker straw below it, a roll of straw along
## the ridge held by pairs of bamboo pins (`seams` of them). About 230 triangles. `low`, `high`: eaves and ridge.
func thatch(wide: float, deep: float, low: float, high: float, tone: Color, dark: Color, seams := 4) -> void:
	_straw(wide, deep, low, high, wide * 0.97, 0.0, tone, dark, seams)


## The same with four slopes, as most houses of the delta have it: the straw comes down over the gables too.
func thatch_hip(wide: float, deep: float, low: float, high: float, ridge: float, tone: Color, dark: Color, seams := 3) -> void:
	_straw(wide, deep, low, high, ridge, 1.0, tone, dark, seams)


func _straw(wide: float, deep: float, low: float, high: float, ridge: float, hips: float, tone: Color, dark: Color, seams: int) -> void:
	var was := [k.made, k.soft]
	k.made = MeshKit.M_STRAW
	k.soft = 0.45
	# round the eaves: where (-1..1 along x and z), from the left back corner on
	var round_: Array[Vector2] = []
	for i in 2:
		round_.append(Vector2(-1.0, -0.9 + 1.2 * i))
	for i in 7:
		round_.append(Vector2(-0.95 + 1.9 * i / 6.0, 1.0))
	for i in 2:
		round_.append(Vector2(1.0, 0.9 - 1.2 * i))
	for i in 7:
		round_.append(Vector2(0.95 - 1.9 * i / 6.0, -1.0))
	var ring := func(w: float, d: float, y: float, torn: float, sag: float) -> PackedVector3Array:
		var o := PackedVector3Array()
		for i in round_.size():
			var u := round_[i]
			var t := torn * [0.1, 0.8, 0.3, 1.0, 0.0, 0.65, 0.35][(i * 3 + i / 7) % 7] as float   # cut by hand
			o.append(Vector3(w * u.x * (1.0 + 0.05 * t), y - t - sag * (1.0 - u.x * u.x), d * u.y * (1.0 + 0.10 * t)))
		return o
	var h := high - low
	var half := lerpf(wide * 0.985, lerpf(wide, ridge, 0.42), hips)
	var near := lerpf(wide * 0.97, lerpf(wide, ridge, 0.78), hips)
	k.tone = dark
	k.loft([ring.call(wide * 0.93, deep * 0.94, low - 0.62, 0.28, 0.0), ring.call(wide * 0.95, deep * 0.97, low - 0.2, 0.0, 0.0), ring.call(half * 0.9, deep * 0.55, low + h * 0.3, 0.0, 0.0)])
	k.tone = tone
	k.loft([ring.call(wide * 0.99, deep * 0.985, low - 0.3, 0.3, 0.0), ring.call(wide, deep, low + 0.1, 0.0, 0.0), ring.call(half, deep * 0.60, low + h * 0.50, 0.0, 0.03 * h),
		ring.call(near, deep * 0.24, low + h * 0.87, 0.0, 0.05 * h), ring.call(ridge * 0.985, 0.14, high, 0.0, 0.05 * h)])
	# the ridge: a roll that hangs a little in the middle
	var along := PackedVector3Array()
	for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		along.append(Vector3((ridge + 0.18) * u, high + 0.12 - 0.05 * h * (1.0 - u * u), 0))
	k.made = MeshKit.M_WOOD   # upright stripes: bundles bound side by side
	k.tone = dark.lerp(tone, 0.45)
	k.soft = 0.7
	k.tube(along, 0.42, 0.42, 6)
	k.made = MeshKit.M_PLAIN
	k.soft = 0.0
	var line := k.line
	k.line = 0.6
	for i in seams:   # pins: two sticks that cross over the ridge
		var x := lerpf(-ridge, ridge, (i + 0.5) / seams) + 0.12 * (i % 2)
		for s: float in [-1.0, 1.0]:
			k.tone = BAMBOO if s > 0.0 else dark.darkened(0.25)
			k.tube(PackedVector3Array([Vector3(x + 0.34 * s, high + 0.82, -0.35 * s), Vector3(x + 0.06 * s, high + 0.5, 0.2 * s), Vector3(x - 0.36 * s, high - h * 0.2, deep * 0.27 * s + 0.1)]), 0.09, 0.07, 3)
	k.line = line
	k.made = was[0]
	k.soft = was[1]


## A stack of rice straw round its pole, `r` at its widest: a mushroom, eaten away below, the newest straw on top. 160 triangles.
func haystack(r: float, h: float, tone := STRAW, dark := STRAW_DARK) -> void:
	var was := [k.made, k.soft]
	k.tone = WOOD
	k.beam(Vector3(0.04 * r, h * 0.9, 0), Vector3(0.1 * r, h * 1.2, 0), 0.2, 0.2, Vector3.FORWARD)
	k.made = MeshKit.M_STRAW
	k.soft = 0.55
	k.tone = dark
	k.lathe(PackedVector2Array([Vector2(r * 0.76, -0.1), Vector2(r * 0.72, h * 0.12), Vector2(r * 0.86, h * 0.42)]), 10)
	k.tone = tone
	var ribs := []
	for q: Array in [[0.90, 0.24, 1.0], [1.0, 0.36, 0.5], [0.93, 0.55, 0.0], [0.66, 0.78, 0.0], [0.30, 0.94, 0.0], [0.06, 1.0, 0.0]]:
		var ring := PackedVector3Array()
		for i in 12:
			var a := TAU * i / 12.0
			var torn := [0.0, 0.07, 0.02, 0.10, 0.04][i * 3 % 5] as float
			ring.append(Vector3(cos(a) * r * q[0] * (1.0 - torn * 0.5), h * (float(q[1]) - torn * float(q[2])), sin(a) * r * q[0] * (1.0 - torn * 0.5)))
		ribs.append(ring)
	k.loft(ribs)
	k.made = MeshKit.M_PLAIN   # a rope of straw round its shoulder
	k.tone = dark.darkened(0.2)
	k.line = 0.5
	k.lathe(PackedVector2Array([Vector2(r * 0.64, h * 0.795), Vector2(r * 0.66, h * 0.83)]), 10)
	k.line = 1.0
	k.made = was[0]
	k.soft = was[1]


## The thatched saddle roof of the houses on the bronze drums: the ridge rises by `horn` and reaches out by `out` at both ends,
## the eaves follow a little. Half width and depth at the eaves. About 170 triangles.
func saddle(wide: float, deep: float, low: float, high: float, horn: float, out: float, tone: Color, dark: Color) -> void:
	var was := [k.made, k.soft]
	k.made = MeshKit.M_STRAW
	k.soft = 0.35
	var crest := PackedVector3Array()
	for lay in 2:   # the darker under layer, then the skin
		var ribs := []
		for i in 9:
			var u := -1.0 + 0.25 * i
			var up := horn * u * u * (0.6 + 0.4 * absf(u))
			var xr := (wide + out * u * u) * u * (1.0 if lay == 1 else 0.96)
			var xe := (wide + out * 0.25 * u * u) * u * (1.0 if lay == 1 else 0.97)
			var d := deep * (1.0 - 0.10 * u * u) * (0.94 if lay == 0 else 1.0)
			var e := low + up * 0.32 - (0.42 if lay == 0 else 0.0) - 0.14 * (i * 5 % 3)
			var m := lerpf(low + up * 0.4, high + up, 0.52) - 0.05
			var r := high + up - (0.3 if lay == 0 else 0.0)
			ribs.append(PackedVector3Array([Vector3(xe, e - 0.2, -d * 0.97), Vector3(xr, r - 0.45, 0), Vector3(xe, e - 0.2, d * 0.97), Vector3(xe, e + 0.15, d), Vector3((xe + xr) * 0.5, m, d * 0.55), Vector3(xr, r, 0.12),
				Vector3(xr, r, -0.12), Vector3((xe + xr) * 0.5, m, -d * 0.55), Vector3(xe, e + 0.15, -d)]))
			if lay == 1:
				crest.append(Vector3(xr * 1.01, r + 0.08, 0))
		k.tone = dark if lay == 0 else tone
		k.loft(ribs)
	k.made = MeshKit.M_WOOD
	k.tone = dark.lerp(tone, 0.4)
	k.tube(crest, 0.3, 0.3, 5)
	k.made = was[0]
	k.soft = was[1]


## The two birds at the ends of such a ridge, as on the drums: x and height of the end.
func birds(x: float, y: float) -> void:
	for s: float in [-1.0, 1.0]:
		k.tone = WOOD
		k.tube(PackedVector3Array([Vector3((x - 0.45) * s, y - 0.35, 0), Vector3((x + 0.05) * s, y + 0.3, 0), Vector3((x + 0.45) * s, y + 0.42, 0)]), 0.17, 0.25, 5)
		k.tone = Color("e6d2a5")
		k.beam(Vector3((x + 0.4) * s, y + 0.42, 0), Vector3((x + 1.15) * s, y + 0.12, 0), 0.18, 0.18)


## Straw hanging over an edge at (z = +-deep, y): `n` teeth on each side, `run` further out and `fall` (negative) lower.
func fringe(tone: Color, wide: float, deep: float, y: float, run: float, fall: float, n: int) -> void:
	var w := wide * 2.0 / n
	for s: float in [-1.0, 1.0]:
		for i in n:
			var x := -wide + w * i
			var long := [1.0, 0.72, 0.9, 0.6, 1.05][(i * 2 + int(s)) % 5] as float
			quad(tone, Vector3(x, y, deep * s), Vector3(x + w, y, deep * s), Vector3(x + w * 0.72, y + fall * long, (deep + run * long) * s), Vector3(x + w * 0.3, y + fall * long, (deep + run * long) * s), Vector3(0, 1, 0.5 * s), 0.1)


## A tiled roof with two gables: the dark edge of the lower tiles, the skin of scale tiles, a plastered ridge that rises at its
## ends. 110 triangles.
func tiles(wide: float, deep: float, low: float, high: float, tone: Color, dark: Color, ridge: Color, sag := 0.07) -> void:
	var was := k.made
	k.tone = dark
	gable(wide, deep, low - 0.2, high - 0.15, 0.3, sag)
	k.made = MeshKit.M_TILE
	k.tone = tone
	gable(wide * 0.97, deep * 0.96, low + 0.05, high, 0.26, sag)
	k.made = MeshKit.M_PLAIN
	k.tone = ridge
	k.tube(PackedVector3Array([Vector3(-wide, high + 0.62, 0), Vector3(-wide * 0.8, high + 0.16, 0), Vector3(wide * 0.8, high + 0.16, 0), Vector3(wide, high + 0.62, 0)]), 0.34, 0.34, 4)
	for s: float in [-1.0, 1.0]:   # the edge along each gable
		for z: float in [-1.0, 1.0]:
			k.beam(Vector3(wide * 0.95 * s, high + 0.12, 0), Vector3(wide * 0.95 * s, low + 0.2, deep * 0.93 * z), 0.3, 0.2)
	k.made = was


## The shadow an overhanging roof throws on the walls of a box (half width, half depth, middle z), `deep` down from `top`.
## Wall tone in, one step darker and cooler out; 8 triangles.
func under_eaves(tone: Color, w: float, d: float, mid_z: float, top: float, deep := 0.8) -> void:
	var dark := tone * Color(0.52, 0.50, 0.62)
	for s: float in [-1.0, 1.0]:
		plate(dark, Vector3(0, top - deep * 0.5, mid_z + d * s), w * 2.0, deep, Vector3(0, 0, s), 0.03)
		plate(dark, Vector3(w * s, top - deep * 0.35, mid_z), d * 2.0, deep * 0.7, Vector3(s, 0, 0), 0.03)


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
