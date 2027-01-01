extends RefCounted
## Watch posts on four legs, the ladder on +Z. 0 bamboo and straw, the lookout of a village or a river mouth (18th-19th
## century). 1 squared timber with a plank roof and a plain flag (10th-17th century). No cannon, no writing.
## Inferred: both shapes, from folk buildings; the size (2.5 x 2.5 x 7 m in 2D) is widened for the big men of the game.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(4.7, 10.3, 5.0)
const TRIS := 250
const VARIANTS := 2
const STAND_AT := Vector3(0.0, 5.2, 0.0)   # the floor, for a lookout


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	var t := variant == 1
	var leg := Kit.WOOD if t else Color("a8954a")
	k.tone = leg
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.beam(Vector3(1.9 * x, -0.3, 1.9 * z), Vector3(1.35 * x, 8.0, 1.35 * z), 0.42 if t else 0.28, 0.42 if t else 0.28, Vector3.FORWARD)
	k.tone = Kit.WOOD_DARK if t else Color("7f7036")   # braces: one on each side, going round
	var turn := [Vector3(-1, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]
	for i in 4:
		if t and i >= 2:
			continue   # only the front and one side
		var a: Vector3 = turn[i]
		var c: Vector3 = turn[(i + 1) % 4]
		k.beam(a * 1.85 + Vector3(0, 0.6, 0), c * 1.6 + Vector3(0, 4.5, 0), 0.24 if t else 0.17, 0.2)
	k.tone = Color("94683a")
	k.box(Vector3(4.0, 0.3, 4.0), Vector3(0, 5.05, 0))
	# the breast wall: planks, or split bamboo
	k.tone = Color("a9793f") if t else Color("cdb965")
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(3.5, 1.15, 0.16), Vector3(0, 5.8, 1.6 * s))
		k.box(Vector3(0.16, 1.15, 3.1), Vector3(1.6 * s, 5.8, 0))
		b.plate(Kit.WOOD_DARK if t else Color("94863a"), Vector3(0.0, 5.8, 1.68 * s), 0.1, 1.1, Vector3(0, 0, s))
	if t:
		k.tone = Kit.WOOD_DARK
		b.gable(2.6, 2.5, 7.9, 9.2, 0.28, 0.0)
		for s: float in [-1.0, 1.0]:
			for i in 2:
				b.quad(Color("94683a"), Vector3(-2.1 + 2.4 * i, 9.2, 0.05 * s), Vector3(-0.4 + 2.4 * i, 9.2, 0.05 * s), Vector3(-0.4 + 2.4 * i, 7.95, 2.45 * s), Vector3(-2.1 + 2.4 * i, 7.95, 2.45 * s), Vector3.UP, 0.05)
		b.flag(Vector3(1.9, 7.6, -1.6), 4.6, Color("c98a34"), 2.3, 1.3, 0.16)
	else:
		k.tone = Kit.STRAW_DARK
		k.lathe(PackedVector2Array([Vector2(3.3, 7.3), Vector2(3.35, 7.65), Vector2(0.1, 9.4)]), 4)
		k.tone = Kit.STRAW
		k.lathe(PackedVector2Array([Vector2(2.6, 7.9), Vector2(2.65, 8.25), Vector2(0.35, 9.9), Vector2(0.05, 10.3)]), 4)
		for x: float in [-1.0, 0.0, 1.0]:
			b.quad(Kit.STRAW_DARK, Vector3(x * 0.3 - 0.07, 9.62, 0.55), Vector3(x * 0.3 + 0.07, 9.62, 0.55), Vector3(x + 0.07, 8.45, 1.7), Vector3(x - 0.07, 8.45, 1.7), Vector3(0, 1, 0.6), 0.06)
	k.tone = Color("94683a") if t else Color("cdb965")   # ladder
	for x: float in [-0.45, 0.45]:
		k.beam(Vector3(x, -0.2, 3.3), Vector3(x, 5.5, 1.9), 0.14, 0.14)
	for i in 3:
		var y := 1.1 + 1.5 * i
		var z := lerpf(3.3, 1.9, (y + 0.2) / 5.7)
		b.plate(Color("94683a") if t else Color("94863a"), Vector3(0, y, z), 1.0, 0.16, Vector3(0, 0, 1), 0.03)
	b.flush()
