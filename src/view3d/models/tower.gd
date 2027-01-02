extends RefCounted
## Watch posts on four legs, the ladder on +Z. 0 bamboo and straw, the lookout of a village or a river mouth (18th-19th
## century). 1 squared timber with a plank roof and a plain flag (10th-17th century). No cannon, no writing.
## Inferred: both shapes, from folk buildings; the size (2.5 x 2.5 x 7 m in 2D) is widened for the big men of the game.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(4.7, 10.3, 5.0)
const TRIS := 620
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
	k.made = MeshKit.M_WOOD
	k.tone = Color("a87844")
	k.box(Vector3(4.0, 0.3, 4.0), Vector3(0, 5.05, 0))
	# the breast wall: planks, or split bamboo
	k.tone = Color("b5834a") if t else Color("cdb965")
	k.made = MeshKit.M_WOOD if t else MeshKit.M_WEAVE
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(3.5, 1.15, 0.16), Vector3(0, 5.8, 1.6 * s))
		k.box(Vector3(0.16, 1.15, 3.1), Vector3(1.6 * s, 5.8, 0))
	k.made = MeshKit.M_PLAIN
	k.tone = Kit.WOOD_DARK if t else Color("94863a")   # the top rail
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(3.7, 0.18, 0.26), Vector3(0, 6.42, 1.62 * s))
		k.box(Vector3(0.26, 0.18, 3.3), Vector3(1.62 * s, 6.42, 0))
	if t:
		k.made = MeshKit.M_WOOD   # two layers of boards, a log on the ridge
		k.tone = Color("7a5230")
		b.gable(2.55, 2.55, 7.75, 8.95, 0.22, 0.0)
		k.tone = Color("a06c3c")
		b.gable(2.7, 1.7, 8.4, 9.25, 0.2, 0.0)
		k.made = MeshKit.M_PLAIN
		k.tone = Kit.WOOD_DARK
		k.tube(PackedVector3Array([Vector3(-2.9, 9.35, 0), Vector3(2.9, 9.35, 0)]), 0.2, 0.2, 5)
		b.flag(Vector3(1.9, 7.6, -1.6), 4.6, Color("c98a34"), 2.3, 1.3, 0.16)
	else:
		b.thatch_hip(2.45, 2.45, 7.95, 9.7, 0.45, Kit.STRAW, Kit.STRAW_DARK, 1)
	k.tone = Color("94683a") if t else Color("cdb965")   # ladder
	for x: float in [-0.45, 0.45]:
		k.beam(Vector3(x, -0.2, 3.3), Vector3(x, 5.5, 1.9), 0.14, 0.14)
	for i in 3:
		var y := 1.1 + 1.5 * i
		var z := lerpf(3.3, 1.9, (y + 0.2) / 5.7)
		b.plate(Color("94683a") if t else Color("94863a"), Vector3(0, y, z), 1.0, 0.16, Vector3(0, 0, 1), 0.03)
	b.flush()
