extends RefCounted
## Strong points of 1950 and 1954: a low hill, a bunker with two loopholes, sandbags, posts. The men inside are never
## seen. No flag and no sign of any state: the bare pole stands at FLAG_AT, the scene hangs flag.gd (plain grey) there and
## takes it down when the post falls silent.
##   0 Dong Khe: timber and earth, a stockade, a lookout     1 hill A1: a concrete bunker, trenches round it, bare trees
##   2 a knoll of burnt trees
## The hill is a skirt under 0.5 m out to SIZE, where people walk, and only rises inside CORE, where the post blocks them.
## Sure: loopholes, sandbags, trenches, bare hill. Inferred: shapes and sizes (28 x 22 m, the 2D drawing); no plan of Dong
## Khe was found.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(28.0, 11.0, 22.0)
const SIZES := [Vector3(28, 11, 22), Vector3(28, 9.5, 22), Vector3(13, 7.5, 11)]
const TRIS := 900
const VARIANTS := 3
const CORE := 7.5    # metres from the middle: beyond it the ground is lower than 0.5 m
const FLAG_AT := Vector3(-4.2, 11.0, -2.4)   # top of the pole of 0 and 1

const SOIL := Color("a8703f")
const SOIL_DARK := Color("7f5230")
const SOIL_PALE := Color("c08a54")
const BAG := Color("dcc08a")
const BAG_DARK := Color("b8965e")
const CONCRETE := Color("a39c8c")
const CONCRETE_DARK := Color("78715f")


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	match variant:
		0: _dong_khe(k, b)
		1: _a1(k, b)
		_: _knoll(k, b)
	b.flush()


## Rings of an uneven hill: [half x, half z, height].
static func _hill(k: MeshKit, rings: Array, seed_: int, sides := 11) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var wob := PackedFloat32Array()
	for i in sides:
		wob.append(r.randf_range(0.93, 1.05))
	var ribs := []
	for q: Array in rings:
		var rib := PackedVector3Array()
		for i in sides:
			var a := -TAU * i / sides
			rib.append(Vector3(cos(a) * q[0] * wob[i], q[2], sin(a) * q[1] * wob[i]))
		ribs.append(rib)
	k.soft = 0.4
	k.loft(ribs)
	k.soft = 0.0


static func _bag(k: MeshKit, b: Kit, at: Vector3, turn: float, i: int, s := 1.0) -> void:
	k.tone = BAG if i % 3 != 1 else BAG_DARK
	k.soft = 0.45
	b.block(Vector3(1.35, 0.62, 0.85) * s, at, Vector2(0.78, 0.68), turn)
	k.soft = 0.0


## A curved row of sandbags about `mid`.
static func _bags(k: MeshKit, b: Kit, mid: Vector3, r: Vector2, a0: float, a1: float, n: int, rows := 1) -> void:
	for row in rows:
		for i in n - row:
			var a := deg_to_rad(lerpf(a0, a1, (i + 0.5 * row) / maxf(n - 1, 1)))
			_bag(k, b, mid + Vector3(cos(a) * r.x, 0.56 * row, sin(a) * r.y), -a + PI * 0.5, i + row)


static func _stump(k: MeshKit, at: Vector3, h: float, lean: Vector3) -> void:
	k.tone = Color("4a3a2c")
	k.tube(PackedVector3Array([at, at + Vector3(0, h * 0.6, 0) + lean * 0.5, at + Vector3(0, h, 0) + lean]), 0.3, 0.1, 4)
	k.beam(at + Vector3(0, h * 0.55, 0) + lean * 0.5, at + Vector3(0, h * 0.8, 0) + Vector3(-lean.z - 0.9, 0.3, lean.x + 0.3), 0.14, 0.14)


static func _pole(k: MeshKit) -> void:
	k.tone = Color("6b5238")
	k.beam(Vector3(FLAG_AT.x, 1.5, FLAG_AT.z), FLAG_AT, 0.2, 0.2, Vector3.FORWARD)


static func _dong_khe(k: MeshKit, b: Kit) -> void:
	var from := b.mark()
	k.tone = Color("8f8a4e")
	_hill(k, [[10.8, 8.8, -0.1], [9.6, 7.8, 0.3], [7.7, 6.3, 0.45], [6.3, 5.0, 2.2], [5.6, 4.4, 2.5]], 24, 13)
	b.faces(from, func(p: Vector3, n: Vector3) -> Color: return SOIL_PALE if p.y > 2.3 and n.y > 0.5 else (SOIL if p.y > 0.6 else Color(0, 0, 0, 0)))
	# the blockhouse: logs and earth, a low roof of earth on beams
	k.tone = Color("94683a")
	k.box(Vector3(7.4, 2.9, 4.8), Vector3(0.6, 3.8, -0.2), 0.0)
	for s: float in [-1.0, 1.0]:
		for y: float in [3.0, 3.75, 4.5]:   # the logs
			b.plate(Color("5e3d22"), Vector3(0.6, y, -0.2 + 2.4 * s), 7.3, 0.13, Vector3(0, 0, s))
			b.plate(Color("5e3d22"), Vector3(0.6 + 3.7 * s, y, -0.2), 4.7, 0.13, Vector3(s, 0, 0))
		b.plate(Kit.HOLE, Vector3(0.6 + 3.7 * s, 4.15, -0.2), 2.0, 0.6, Vector3(s, 0, 0), 0.1)
		for x: float in [-1.3, 2.5]:
			b.plate(Kit.HOLE, Vector3(x, 4.15, -0.2 + 2.4 * s), 1.7, 0.62, Vector3(0, 0, s), 0.1)
	k.tone = Color("5e3d22")
	k.box(Vector3(8.4, 0.35, 5.8), Vector3(0.6, 5.4, -0.2))
	from = b.mark()
	k.made = MeshKit.M_CLAY
	k.tone = SOIL
	b.block(Vector3(8.0, 0.95, 5.4), Vector3(0.6, 5.55, -0.2), Vector2(0.84, 0.76))
	b.tops(from, Color("8f8a4e"))
	k.made = MeshKit.M_PLAIN
	# lookout on the corner
	k.tone = Color("6b4526")
	for x: float in [-5.3, -3.1]:
		for z: float in [-3.5, -1.3]:
			k.beam(Vector3(x, 1.6, z), Vector3(x, 7.0, z), 0.24, 0.24, Vector3.FORWARD)
	k.tone = Color("94683a")
	k.made = MeshKit.M_WOOD
	k.box(Vector3(2.9, 1.1, 2.9), Vector3(-4.2, 6.9, -2.4))
	k.made = MeshKit.M_PLAIN
	k.tone = Color("6a6a4a")
	k.lathe(PackedVector2Array([Vector2(2.3, 8.3), Vector2(2.35, 8.5), Vector2(0.1, 9.6)]), 4, Vector3(-4.2, 0, -2.4))
	k.tone = Color("6b4526")
	k.beam(Vector3(-4.2, 7.0, -2.4), Vector3(-4.2, 11.0, -2.4), 0.2, 0.2, Vector3.FORWARD)
	for q: Array in [[-1.6, 0.9], [1.2, -0.7], [3.0, 1.0]]:   # bald places in the grass of the roof
		b.quad(SOIL_PALE, Vector3(q[0] - 0.9, 6.5, q[1] - 0.1), Vector3(q[0] + 0.2, 6.5, q[1] - 0.5), Vector3(q[0] + 0.95, 6.5, q[1] + 0.15), Vector3(q[0] - 0.3, 6.5, q[1] + 0.5), Vector3.UP, 0.03)
	_bags(k, b, Vector3(0.6, 2.45, 0.4), Vector2(4.9, 3.6), 25, 155, 7, 2)
	# the stockade at the edge of the walking ground is only low posts and a wire-like rail, with a gap in front
	for i in 18:
		var a := deg_to_rad(lerpf(112.0, 428.0, i / 17.0))
		k.tone = Kit.WOOD if i % 2 == 0 else Color("8f6238")
		b.post(Vector3(cos(a) * 7.0, 0.2, sin(a) * 5.7), 2.0 + 0.3 * (i % 3), 0.42, 0.45)


static func _a1(k: MeshKit, b: Kit) -> void:
	var from := b.mark()
	k.tone = SOIL
	_hill(k, [[13.2, 10.4, -0.1], [11.6, 9.0, 0.3], [7.6, 6.3, 0.45], [6.0, 4.9, 2.4], [5.2, 4.0, 2.7]], 54, 15)
	b.faces(from, func(p: Vector3, n: Vector3) -> Color: return SOIL_PALE if p.y > 2.5 and n.y > 0.5 else (Color("93592f") if p.y > 0.6 and n.x + n.z < 0.0 else Color(0, 0, 0, 0)))
	# a concrete bunker sunk into the top, 9.2 m wide as in 2D
	k.made = MeshKit.M_CLAY
	k.tone = CONCRETE
	k.loft([PackedVector3Array([Vector3(-4.7, 2.3, -2.7), Vector3(-4.7, 2.3, 2.7), Vector3(4.7, 2.3, 2.7), Vector3(4.7, 2.3, -2.7)]),
		PackedVector3Array([Vector3(-4.3, 5.1, -2.35), Vector3(-4.3, 5.1, 2.35), Vector3(4.3, 5.1, 2.35), Vector3(4.3, 5.1, -2.35)])])
	k.tone = Color("b9b2a0")   # the slab of the roof, thick, rounded at the rim
	k.box(Vector3(9.8, 0.95, 5.8), Vector3(0, 5.5, 0), 0.3)
	from = b.mark()   # earth thrown over the back of it against shells, bags along its edge
	k.tone = SOIL
	k.loft([PackedVector3Array([Vector3(-4.3, 5.9, -2.6), Vector3(-4.0, 5.9, 0.2), Vector3(-0.5, 5.9, 0.9), Vector3(3.2, 5.9, 0.1), Vector3(4.4, 5.9, -2.6)]),
		PackedVector3Array([Vector3(-3.5, 6.75, -2.3), Vector3(-3.1, 6.75, -0.6), Vector3(-0.5, 6.95, -0.2), Vector3(2.5, 6.75, -0.7), Vector3(3.6, 6.75, -2.3)])])
	b.tops(from, SOIL_PALE)
	k.made = MeshKit.M_PLAIN
	for i in 4:
		_bag(k, b, Vector3(-3.6 + 1.5 * i, 5.95, 2.0), 0.08 * (i % 3 - 1), i)
	for q: Array in [[3.0, 1.9, 0.9, 0.5], [3.9, 0.9, 0.7, 0.8], [-3.9, 0.9, 0.5, 0.9]]:   # soot and chips on the slab
		b.floor_patch(Color("958e7c"), Vector3(q[0], 5.975, q[1]), q[2], q[3], 0.03)
	for s: float in [-1.0, 1.0]:
		for x: float in [-2.2, 2.2]:   # two loopholes in front, stepped
			b.quad(CONCRETE_DARK, Vector3(x - 1.35, 3.35, 2.57 * s), Vector3(x + 1.35, 3.35, 2.57 * s), Vector3(x + 1.25, 4.55, 2.42 * s), Vector3(x - 1.25, 4.55, 2.42 * s), Vector3(0, 0, s), 0.06)
			b.quad(Kit.HOLE, Vector3(x - 0.95, 3.65, 2.53 * s), Vector3(x + 0.95, 3.65, 2.53 * s), Vector3(x + 0.9, 4.25, 2.46 * s), Vector3(x - 0.9, 4.25, 2.46 * s), Vector3(0, 0, s), 0.11)
		b.quad(Kit.HOLE, Vector3(4.51 * s, 3.65, -0.9), Vector3(4.51 * s, 3.65, 0.9), Vector3(4.42 * s, 4.25, 0.85), Vector3(4.42 * s, 4.25, -0.85), Vector3(s, 0, 0), 0.08)
		for q: Array in [[-0.4, 2.9, 0.9], [3.9, 3.0, 0.5], [-3.9, 4.6, 0.6]]:   # stains and chips
			b.quad(Color("8a8271"), Vector3(q[0] - q[2], q[1], 2.64 * s), Vector3(q[0] + q[2] * 0.6, q[1] + 0.1, 2.64 * s), Vector3(q[0] + q[2], q[1] + 0.35, 2.6 * s), Vector3(q[0] - q[2] * 0.4, q[1] + 0.5, 2.58 * s), Vector3(0, 0, s), 0.05)
	_bags(k, b, Vector3(0, 2.55, 0.3), Vector2(5.5, 3.7), 20, 160, 8, 2)
	_bags(k, b, Vector3(-4.2, 2.3, -2.4), Vector2(1.6, 1.5), 130, 330, 4, 1)
	# a trench round the foot: a dark strip and its bank, both low enough to walk over
	for i in 9:
		var a0 := deg_to_rad(18.0 + 36.0 * i)
		var a1 := a0 + deg_to_rad(36.0)
		if i == 2:
			continue   # the way in
		var at := func(a: float, r: float) -> Vector3: return Vector3(cos(a) * r, 0.44 - 0.03 * (r - 8.0), sin(a) * r * 0.81)
		b.quad(Color("3a2416"), at.call(a0, 8.3), at.call(a1, 8.3), at.call(a1, 9.5), at.call(a0, 9.5), Vector3.UP, 0.12)
		b.quad(SOIL_PALE, at.call(a0, 9.5), at.call(a1, 9.5), at.call(a1, 10.2), at.call(a0, 10.2), Vector3.UP, 0.14)
	_stump(k, Vector3(-7.0, 0.3, -2.2), 5.2, Vector3(-0.6, 0, 0.2))
	_stump(k, Vector3(6.6, 0.3, -3.2), 4.4, Vector3(0.7, 0, -0.1))
	for i in 7:   # stakes with a strand or two between, bent
		var a := deg_to_rad(185.0 + 28.0 * i)
		k.tone = Color("5e4630")
		b.post(Vector3(cos(a) * 7.1, 0.3, sin(a) * 5.9), 1.7, 0.2, 0.2, Vector3(0.25 * (i % 2), 0, 0.2))
	_pole(k)


static func _knoll(k: MeshKit, b: Kit) -> void:
	var from := b.mark()
	k.tone = SOIL
	_hill(k, [[6.3, 5.3, -0.1], [5.2, 4.3, 0.7], [3.2, 2.7, 1.7], [1.2, 1.0, 2.2]], 7, 9)
	b.faces(from, func(p: Vector3, n: Vector3) -> Color: return Color("8f8a4e") if p.y < 0.7 and n.y > 0.3 else (SOIL_PALE if p.y > 1.7 else Color(0, 0, 0, 0)))
	_stump(k, Vector3(-0.8, 1.9, -0.4), 5.4, Vector3(-0.7, 0, 0.2))
	_stump(k, Vector3(2.0, 1.2, 0.8), 4.0, Vector3(0.7, 0, 0.3))
	_stump(k, Vector3(-3.0, 0.9, 1.5), 2.6, Vector3(-0.3, 0, -0.4))
	k.tone = Color("8d8577")
	b.block(Vector3(1.7, 1.0, 1.3), Vector3(3.6, 0.1, -1.6), Vector2(0.6, 0.6), 0.5)
	for q: Array in [[1.0, 1.95, 1.9], [-2.0, 1.55, 2.4]]:   # a hole made by a shell, long cold
		b.quad(SOIL_DARK, Vector3(q[0] - 0.7, q[1], q[2] - 0.5), Vector3(q[0] + 0.7, q[1], q[2] - 0.5), Vector3(q[0] + 0.5, q[1] - 0.45, q[2] + 0.35), Vector3(q[0] - 0.5, q[1] - 0.45, q[2] + 0.35), Vector3(0, 1, 0.4), 0.25)
