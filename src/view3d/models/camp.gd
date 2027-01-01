extends RefCounted
## The little camp of one of the lords of 965-968 (ep12), open to the south: a fence one steps over, a lean-to of straw, a fire
## in a ring of stones with a pot over it, a rack of spears. y = 0 is the ground. Inferred: everything; only that there were
## twelve lords and that many of them gave in without a fight is sure. Low on purpose: the rules let people walk through it.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(13.0, 4.6, 9.6)
const TRIS := 420
const VARIANTS := 1


static func build(k: MeshKit, _variant := 0) -> void:
	var b := Kit.new(k)
	b.floor_patch(Color("b08a58"), Vector3(0, 0.0, 0.2), 12.0, 8.6, 0.03)
	b.floor_patch(Color("8d6a44"), Vector3(0, 0.02, 0.2), 4.4, 3.6, 0.04)
	var hw := 6.2
	var hd := 4.4
	# the fence: short posts, one rail, left open to the south
	k.tone = Kit.WOOD_DARK
	for i in 7:
		b.post(Vector3(-hw + hw * i / 3.0, 0, -hd), 1.15, 0.34, 0.25)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			b.post(Vector3(hw * s, 0, -hd + 2.2 * (i + 1)), 1.15, 0.34, 0.25)
	k.tone = Color("9a6b3c")
	k.beam(Vector3(-hw - 0.3, 0.72, -hd - 0.1), Vector3(hw + 0.3, 0.72, -hd - 0.1), 0.2, 0.26)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3((hw + 0.1) * s, 0.72, -hd), Vector3((hw + 0.1) * s, 0.72, hd + 0.2), 0.2, 0.26)
	# the lean-to, its back to the north
	k.tone = Color("8a5a33")
	for x: float in [2.0, 5.2]:
		k.beam(Vector3(x, 0, -1.3), Vector3(x, 2.9, -1.3), 0.26, 0.26, Vector3.FORWARD)
	k.tone = Color("d7b25a")
	k.beam(Vector3(3.6, 0.55, -4.2), Vector3(3.6, 3.15, -0.9), 4.4, 0.32)
	for i in 3:
		b.quad(Color("a47a36"), Vector3(1.5, 1.1 + 0.75 * i, -3.2 + 0.95 * i), Vector3(5.7, 1.1 + 0.75 * i, -3.2 + 0.95 * i), Vector3(5.7, 1.22 + 0.75 * i, -3.05 + 0.95 * i), Vector3(1.5, 1.22 + 0.75 * i, -3.05 + 0.95 * i), Vector3(0, 1, -0.5), 0.26)
	# the fire
	k.tone = Color("8d8577")
	for i in 6:
		var a := TAU * i / 6.0
		b.block(Vector3(0.62, 0.42, 0.5), Vector3(cos(a) * 1.15, 0, 0.2 + sin(a) * 1.0), Vector2(0.7, 0.7), a)
	k.tone = Color("3b2416")
	k.beam(Vector3(-0.7, 0.2, 0.0), Vector3(0.7, 0.3, 0.4), 0.22, 0.22)
	k.beam(Vector3(-0.5, 0.25, 0.6), Vector3(0.6, 0.2, -0.3), 0.22, 0.22)
	k.beam(Vector3(-1.5, 0, 0.2), Vector3(-1.3, 2.0, 0.2), 0.13, 0.13, Vector3.FORWARD)
	k.beam(Vector3(1.5, 0, 0.2), Vector3(1.3, 2.0, 0.2), 0.13, 0.13, Vector3.FORWARD)
	k.beam(Vector3(-1.6, 1.95, 0.2), Vector3(1.6, 1.95, 0.2), 0.13, 0.13)
	k.tone = Color("3a3a3a")
	k.lathe(PackedVector2Array([Vector2(0.3, 1.0), Vector2(0.55, 1.2), Vector2(0.5, 1.6)]), 7, Vector3(0, 0, 0.2))
	# spears on a rack, water jar
	k.tone = Kit.WOOD_DARK
	k.beam(Vector3(-5.2, 1.6, -3.4), Vector3(-2.4, 1.6, -3.4), 0.16, 0.16)
	for i in 4:
		k.tone = Color("c8a05a")
		k.beam(Vector3(-5.0 + 0.8 * i, 0, -2.9), Vector3(-4.8 + 0.8 * i, 3.9, -3.7), 0.13, 0.13, Vector3.FORWARD)
		k.tone = Color("dcdacb")
		k.cone(0.2, 0.7, Vector3(-4.8 + 0.8 * i, 3.85, -3.7), 4)
	k.tone = Color("7a4a2e")
	k.lathe(PackedVector2Array([Vector2(0.3, 0), Vector2(0.62, 0.5), Vector2(0.34, 1.05)]), 7, Vector3(-5.0, 0, 2.6))
	b.flush()
