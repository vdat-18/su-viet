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
const TRIS := 120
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
		k.tone = [Kit.WOOD, Color("8f6238"), Color("6b4526")][i % 3]
		b.post(Vector3(-1.667 + 0.6667 * i, -0.3, 0), tall[i] + 0.3, 0.56, 0.75, Vector3(0.05 * (i % 3 - 1), 0, 0.04 * (i % 2)))
	k.tone = Kit.WOOD_DARK
	for y: float in [1.05, 2.5]:
		k.box(Vector3(4.3, 0.3, 0.78), Vector3(0, y, 0.02))


static func _earth(k: MeshKit, b: Kit) -> void:
	k.tone = Kit.EARTH
	var from := b.mark()
	b.bank(PackedVector2Array([Vector2(-2.55, -0.3), Vector2(2.55, -0.3), Vector2(1.9, 2.3), Vector2(1.0, 4.1), Vector2(-1.0, 4.1), Vector2(-1.9, 2.3)]), 2.0, 1.0, 0.8)
	b.faces(from, func(p: Vector3, n: Vector3) -> Color:
		return Kit.GRASS if n.y > 0.6 else (Color("9aa552") if p.y > 2.6 else Color(0, 0, 0, 0)))
	# layers of beaten earth, tufts hanging over the edge
	for s: float in [-1.0, 1.0]:
		b.quad(Kit.EARTH_DARK, Vector3(-2, 0.75, 2.35 * s), Vector3(2, 0.75, 2.35 * s), Vector3(2, 0.95, 2.29 * s), Vector3(-2, 0.95, 2.29 * s), Vector3(0, 0.3, s))
		b.quad(Kit.EARTH_DARK, Vector3(-2, 1.6, 2.1 * s), Vector3(2, 1.6, 2.1 * s), Vector3(2, 1.78, 2.05 * s), Vector3(-2, 1.78, 2.05 * s), Vector3(0, 0.3, s))
		for x: float in [-1.5, -0.1, 1.2]:
			b.quad(Color("9aa552"), Vector3(x - 0.5, 2.35, 1.89 * s), Vector3(x + 0.5, 2.35, 1.89 * s), Vector3(x + 0.1, 1.5, 2.13 * s), Vector3(x - 0.1, 1.5, 2.13 * s), Vector3(0, 0.3, s))


static func _earth_posts(k: MeshKit, b: Kit) -> void:
	k.tone = Kit.EARTH
	var from := b.mark()
	b.bank(Kit.slope(2.55, 1.05, 3.1), 2.0, 1.0, 0.8)
	b.tops(from, Kit.GRASS)
	for s: float in [-1.0, 1.0]:
		b.quad(Kit.EARTH_DARK, Vector3(-2, 1.1, 2.05 * s), Vector3(2, 1.1, 2.05 * s), Vector3(2, 1.32, 1.95 * s), Vector3(-2, 1.32, 1.95 * s), Vector3(0, 0.5, s))
	for i in 5:
		k.tone = Kit.WOOD if i % 2 == 0 else Color("8f6238")
		b.post(Vector3(-1.6 + 0.8 * i, 2.8, -0.45), 2.4 + 0.3 * (i % 2) + 0.15 * (i % 3), 0.5, 0.7, Vector3(0, 0, -0.25))
	k.tone = Kit.WOOD_DARK
	k.box(Vector3(4.3, 0.26, 0.74), Vector3(0, 4.1, -0.57))


static func _brick(k: MeshKit, b: Kit, tone: Color, dark: Color, pale: Color) -> void:
	k.tone = tone
	var from := b.mark()
	b.bank(Kit.slope(2.3, 1.95, 4.0), 2.0, 0.9, 0.82, 0.96)
	b.tops(from, pale)
	k.tone = tone   # parapet with low square teeth, on the outer side only
	k.box(Vector3(4.7, 0.6, 0.5), Vector3(0, 4.3, -1.72))
	for x: float in [-1.333, 0.0, 1.333]:
		k.box(Vector3(0.86, 0.75, 0.5), Vector3(x, 4.95, -1.72))
	for s: float in [-1.0, 1.0]:   # a course of headers, bricks that show here and there
		var at := func(y: float) -> float: return s * (2.3 - 0.35 * y / 4.0)
		b.quad(pale, Vector3(-2, 3.45, at.call(3.45)), Vector3(2, 3.45, at.call(3.45)), Vector3(2, 3.7, at.call(3.7)), Vector3(-2, 3.7, at.call(3.7)), Vector3(0, 0, s))
		for q: Array in [[-1.5, 0.6, dark], [0.5, 1.2, dark], [-0.5, 2.1, pale], [1.45, 2.6, dark], [1.2, 0.5, pale]]:
			var x: float = q[0] * s
			var y: float = q[1]
			b.quad(q[2], Vector3(x - 0.42, y, at.call(y)), Vector3(x + 0.42, y, at.call(y)), Vector3(x + 0.42, y + 0.34, at.call(y + 0.34)), Vector3(x - 0.42, y + 0.34, at.call(y + 0.34)), Vector3(0, 0, s))


static func _stone(k: MeshKit, b: Kit) -> void:
	k.tone = Color("8d8577")   # the joint: runs through under the blocks
	k.box(Vector3(4.5, 0.75, 2.1), Vector3(0, 0.1, 0))
	var i := 0
	for q: Array in [[-1.36, -0.62, 1.34, 1.3, 0.72], [0.14, -0.62, 1.5, 1.3, 0.62], [1.45, -0.62, 1.0, 1.3, 0.75], [-1.5, 0.64, 1.0, 1.26, 0.64], [-0.13, 0.64, 1.56, 1.26, 0.76], [1.37, 0.64, 1.3, 1.26, 0.66]]:
		k.tone = [Color("b9b3a3"), Color("aaa595"), Color("c6c0ae")][i % 3]
		b.block(Vector3(q[2], q[4] + 0.25, q[3]), Vector3(q[0], -0.25, q[1]), Vector2(0.92, 0.9), 0.03 * (i % 3 - 1))
		i += 1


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
	k.tone = Color("b5713f")
	var from := b.mark()
	b.bank(Kit.slope(1.2, 0.62, 3.4), 2.0, 0.5, 0.8, 0.95)
	b.tops(from, Color("d09a5e"))
	k.tone = Color("9a5c33")   # the steps inside, where a man stands to shoot
	b.block(Vector3(4.3, 1.35, 1.5), Vector3(0, -0.3, 1.3))
	for x: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			var at := func(y: float) -> float: return s * (1.2 - 0.58 * (y + 0.3) / 3.7)
			b.quad(Color("d9a870"), Vector3(x - 0.5, 1.75, at.call(1.75)), Vector3(x + 0.5, 1.75, at.call(1.75)), Vector3(x + 0.36, 2.7, at.call(2.7)), Vector3(x - 0.36, 2.7, at.call(2.7)), Vector3(0, 0, s))
			b.quad(Kit.HOLE, Vector3(x - 0.3, 1.9, at.call(1.9)), Vector3(x + 0.3, 1.9, at.call(1.9)), Vector3(x + 0.2, 2.5, at.call(2.5)), Vector3(x - 0.2, 2.5, at.call(2.5)), Vector3(0, 0, s), 0.09)
	for y: float in [0.5, 1.2]:   # courses of beaten earth
		var z := -(1.2 - 0.58 * (y + 0.3) / 3.7)
		b.quad(Color("9a5c33"), Vector3(-2, y, z), Vector3(2, y, z), Vector3(2, y + 0.14, z + 0.02), Vector3(-2, y + 0.14, z + 0.02), Vector3(0, 0, -1))
