extends RefCounted
## Four metres of wall. It runs along X from -2 to +2, its outer side looks along -Z (the thick ones look the same from
## both sides, 3, 4 and 7 do not). Lay a piece every 4 m, or stretch its X: each goes on a little beyond its ends and
## narrows there, so that pieces turned up to 20 degrees against each other still close. Gate gaps get a round end.
##   0 rows of sharpened posts        3 grey brick (Hoa Lu, Dai La: 10th-11th century)   6 bamboo fence of a village
##   1 bank of earth under grass      4 red brick (Thang Long, 15th century)             7 beaten earth with loopholes (1909)
##   2 bank with posts on it          5 low blocks of stone, 0.7 m: everybody walks over it (Tay Do, 1407)
## Sure: banks of earth with stakes (Co Loa, Dai La, Nhu Nguyet, Luy Thay), brick of Dai La and Thang Long, dressed stone
## of Tay Do, loopholes and firing steps of Phon Xuong. Inferred: the cut of the posts, the parapet. Invented: the sizes,
## which are those of the 2D rules (docs/research/3d-trung-dai.md, 3d-co-dai.md, 3d-can-hien-dai.md).
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(4.0, 4.0, 4.0)   # a middling one, longer along X than deep; the real size of each is in SIZES
const SIZES := [Vector3(4, 4.2, 0.8), Vector3(4, 4.2, 5.1), Vector3(4, 5.6, 5.1), Vector3(4, 5.4, 4.6), Vector3(4, 5.4, 4.6), Vector3(4, 0.75, 2.6), Vector3(4, 2.6, 0.5), Vector3(4, 3.5, 2.4)]
const TRIS := 170
const VARIANTS := 8
const STEP := 4.0


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	match variant:
		0: _posts(k, b)
		1: _earth(k, b)
		2: _earth_posts(k, b)
		3: _brick(k, b, Color("8d8a80"), Color("6a675f"), Color("a9a598"))
		4: _brick(k, b, Color("b0553a"), Color("843722"), Color("d08a5c"))
		5: _stone(k, b)
		6: _bamboo(k, b)
		_: _loopholes(k, b)
	b.flush()


static func _posts(k: MeshKit, b: Kit) -> void:
	var tall := [3.7, 4.15, 3.55, 4.0, 3.75, 4.2]
	for i in 6:
		k.tone = [Color("8a5c34"), Color("a07042"), Color("74502e")][i % 3]
		var at := Vector3(-1.667 + 0.6667 * i, -0.3, 0)
		var lean := Vector3(0.05 * (i % 3 - 1), 0, 0.04 * (i % 2))
		var h: float = tall[i] + 0.3
		b.post(at, h, 0.58, 0.8, lean, 0.25 * (i % 3 - 1))
		for s: float in [-1.0, 1.0]:   # the fresh cut is pale
			b.quad(Color("d8b074"), at + lean * 0.9 + Vector3(-0.2, h - 0.78, 0.2 * s), at + lean * 0.9 + Vector3(0.2, h - 0.78, 0.2 * s), at + lean + Vector3(0.02, h - 0.05, 0.02 * s), at + lean + Vector3(-0.02, h - 0.05, 0.02 * s), Vector3(0, 0.3, s), 0.07)
	k.tone = Kit.WOOD_DARK
	for y: float in [1.05, 2.5]:
		k.box(Vector3(4.3, 0.26, 0.74), Vector3(0, y, 0.02))
	for i in 3:   # rope round rail and post
		b.plate(Color("cdb27a"), Vector3(-1.0 + 1.3333 * i, 2.5, 0.39), 0.26, 0.42, Vector3(0, 0, 1), 0.04)
		b.plate(Color("cdb27a"), Vector3(-1.0 + 1.3333 * i, 1.05, 0.39), 0.26, 0.42, Vector3(0, 0, 1), 0.04)


static func _earth(k: MeshKit, b: Kit) -> void:
	k.made = MeshKit.M_CLAY
	k.tone = Color("b08e5c")
	var from := b.mark()
	b.bank(PackedVector2Array([Vector2(-2.55, -0.3), Vector2(2.55, -0.3), Vector2(1.9, 2.3), Vector2(1.0, 4.1), Vector2(-1.0, 4.1), Vector2(-1.9, 2.3)]), 2.0, 1.0, 0.8)
	b.faces(from, func(p: Vector3, n: Vector3) -> Color:
		return Color("94a052") if n.y > 0.6 else (Color("a39a54") if p.y > 2.6 else Color(0, 0, 0, 0)))
	k.made = MeshKit.M_PLAIN
	_tufts(b, 2.45, 1.86, 2.3, 2.55)


## Grass that hangs over the edge of a bank: pointed tongues of three lengths along X, at height y and half depth z (`z0`
## at the foot).
static func _tufts(b: Kit, y: float, z: float, top: float, z0: float) -> void:
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var x := -1.75 + 0.7 * i + 0.1 * (i % 2)
			var fall := [0.75, 1.15, 0.55, 0.95, 0.65, 1.3][(i + int(s)) % 6 if s > 0.0 else i] as float
			var out := (z0 - z) * fall / top
			b.quad(Color("8a9c4a") if i % 2 == 0 else Color("9fae58"), Vector3(x - 0.42, y, z * s), Vector3(x + 0.42, y, z * s), Vector3(x + 0.1, y - fall, (z + out) * s), Vector3(x - 0.05, y - fall, (z + out) * s), Vector3(0, 0.3, s), 0.06 + 0.02 * (i % 2))


static func _earth_posts(k: MeshKit, b: Kit) -> void:
	k.made = MeshKit.M_CLAY
	k.tone = Color("b08e5c")
	var from := b.mark()
	b.bank(Kit.slope(2.55, 1.05, 3.1), 2.0, 1.0, 0.8)
	b.tops(from, Color("94a052"))
	k.made = MeshKit.M_PLAIN
	_tufts(b, 3.05, 1.07, 3.3, 2.55)
	for i in 5:
		k.tone = [Color("8a5c34"), Color("a07042"), Color("74502e")][i % 3]
		b.post(Vector3(-1.6 + 0.8 * i, 2.8, -0.45), 2.4 + 0.3 * (i % 2) + 0.15 * (i % 3), 0.52, 0.7, Vector3(0, 0, -0.25), 0.2 * (i % 3 - 1))
	k.tone = Kit.WOOD_DARK
	k.box(Vector3(4.3, 0.26, 0.74), Vector3(0, 4.1, -0.57))


static func _brick(k: MeshKit, b: Kit, tone: Color, dark: Color, pale: Color) -> void:
	k.made = MeshKit.M_BRICK
	k.tone = tone
	var from := b.mark()
	b.bank(Kit.slope(2.3, 1.95, 4.0), 2.0, 0.9, 0.82, 0.96)
	b.tops(from, pale)
	k.tone = tone   # parapet with low square teeth, on the outer side only
	k.box(Vector3(4.7, 0.6, 0.5), Vector3(0, 4.3, -1.72))
	k.made = MeshKit.M_PLAIN
	for x: float in [-1.333, 0.0, 1.333]:
		k.tone = tone
		k.box(Vector3(0.86, 0.7, 0.5), Vector3(x, 4.92, -1.72))
		b.floor_patch(pale, Vector3(x, 5.27, -1.72), 0.86, 0.5)
	for s: float in [-1.0, 1.0]:   # a course of pale headers, the line under it in its shadow, moss at the foot
		var at := func(y: float) -> float: return s * (2.3 - 0.35 * (y + 0.3) / 4.3)
		for q: Array in [[3.45, 3.75, pale], [3.28, 3.45, dark]]:
			b.quad(q[2], Vector3(-2, q[0], at.call(q[0])), Vector3(2, q[0], at.call(q[0])), Vector3(2, q[1], at.call(q[1])), Vector3(-2, q[1], at.call(q[1])), Vector3(0, 0, s))
		for q: Array in [[-1.1, 1.5, 0.7], [0.9, 0.9, 1.1]]:
			b.quad(tone.lerp(Color("5f7040"), 0.6), Vector3((q[0] - q[1] * 0.5) * s, 0.0, at.call(0.0)), Vector3((q[0] + q[1] * 0.5) * s, 0.0, at.call(0.0)), Vector3((q[0] + q[1] * 0.2) * s, q[2], at.call(q[2])), Vector3((q[0] - q[1] * 0.3) * s, q[2] * 0.7, at.call(q[2] * 0.7)), Vector3(0, 0, s), 0.04)


static func _stone(k: MeshKit, b: Kit) -> void:
	k.made = MeshKit.M_CLAY
	k.tone = Color("8d8577")   # the joint: runs through under the blocks
	k.box(Vector3(4.5, 0.75, 2.1), Vector3(0, 0.1, 0))
	var i := 0
	for q: Array in [[-1.36, -0.62, 1.34, 1.3, 0.72], [0.14, -0.62, 1.5, 1.3, 0.62], [1.45, -0.62, 1.0, 1.3, 0.75], [-1.5, 0.64, 1.0, 1.26, 0.64], [-0.13, 0.64, 1.56, 1.26, 0.76], [1.37, 0.64, 1.3, 1.26, 0.66]]:
		k.tone = [Color("c6bfac"), Color("b2ac9a"), Color("d2ccb8")][i % 3]
		b.block(Vector3(q[2], q[4] + 0.25, q[3]), Vector3(q[0], -0.25, q[1]), Vector2(0.92, 0.9), 0.03 * (i % 3 - 1))
		i += 1
	k.made = MeshKit.M_PLAIN


static func _bamboo(k: MeshKit, b: Kit) -> void:
	for i in 4:
		k.tone = Kit.BAMBOO if i % 2 == 0 else Color("94863a")
		k.beam(Vector3(-1.5 + i, -0.3, 0), Vector3(-1.5 + i + 0.06 * (i % 2), 2.5 + 0.25 * (i % 3), 0), 0.24, 0.24, Vector3.FORWARD)
	k.tone = Color("8a7a34")
	for y: float in [0.75, 1.9]:
		k.beam(Vector3(-2.12, y, 0.05), Vector3(2.12, y, 0.05), 0.17, 0.3)
	k.tone = Color("cdb965")   # split bamboo, crossed
	for i in 4:
		var x := -2.0 + i
		k.beam(Vector3(x, 0.15, -0.06), Vector3(x + 1.0, 2.35, -0.06), 0.15, 0.1, Vector3.FORWARD)


static func _loopholes(k: MeshKit, b: Kit) -> void:
	k.made = MeshKit.M_CLAY
	k.tone = Color("bd7a46")
	var from := b.mark()
	b.bank(Kit.slope(1.2, 0.62, 3.4), 2.0, 0.5, 0.8, 0.95)
	b.tops(from, Color("d09a5e"))
	k.tone = Color("9a5c33")   # the steps inside, where a man stands to shoot
	b.block(Vector3(4.3, 1.35, 1.5), Vector3(0, -0.3, 1.3))
	k.made = MeshKit.M_PLAIN
	for x: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var at := func(y: float) -> float: return s * (1.2 - 0.58 * (y + 0.3) / 3.7)
			b.quad(Color("d9a870"), Vector3(x - 0.5, 1.75, at.call(1.75)), Vector3(x + 0.5, 1.75, at.call(1.75)), Vector3(x + 0.36, 2.7, at.call(2.7)), Vector3(x - 0.36, 2.7, at.call(2.7)), Vector3(0, 0, s))
			b.quad(Kit.HOLE, Vector3(x - 0.3, 1.9, at.call(1.9)), Vector3(x + 0.3, 1.9, at.call(1.9)), Vector3(x + 0.2, 2.5, at.call(2.5)), Vector3(x - 0.2, 2.5, at.call(2.5)), Vector3(0, 0, s), 0.09)
