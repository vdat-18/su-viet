extends RefCounted
## The gates in the rampart of the village (ep19b), one leaf at a time, so that it can swing: hinge at the origin, the leaf runs
## along +X, 6.6 m; 0 whole, 1 cracked and patched, 2 only the stump on its hinge; 3 the planks of a broken gate on the ground.
## 4 four metres of the bank itself, along X, its outer side with the stakes to -Z: earth beaten in steps, a path on top. The
## steps, the stakes outside and that one could walk on it are in the books on Luy Thay; the size is the game's.
## The gates are invented, as the village is; split bamboo and planks on hard-wood posts, no iron, no gun.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(7.0, 4.4, 1.0)
const SIZES := [Vector3(7, 4.4, 1), Vector3(7, 4.4, 1), Vector3(2.4, 4.4, 1), Vector3(5, 0.9, 8), Vector3(4, 2.3, 7)]
const TRIS := 250
const VARIANTS := 5
const PLANK := [Color("9c6f3e"), Color("85592f"), Color("a87d48"), Color("8f6238")]
const DARK := Color("4a2f1c")


static func build(k: MeshKit, variant := 0) -> void:
	if variant == 4:
		_bank(k)
		return
	if variant == 3:
		for q: Array in [[-1.2, -2.6, 0.5], [0.9, -1.2, -0.4], [-0.5, 0.4, 1.2], [1.4, 1.9, 0.2], [-1.0, 3.0, -0.7]]:
			k.tone = PLANK[int(q[1] + 4.0) % 4]
			var d := Vector3(cos(q[2]), 0.06, sin(q[2])) * 1.5
			k.beam(Vector3(q[0], 0.18, q[1]) - d, Vector3(q[0], 0.2, q[1]) + d, 0.8, 0.2)
		return
	k.tone = DARK
	k.cylinder(0.36, 4.5, Vector3(0, -0.3, 0), 6, 0.3)
	var n := [6, 6, 1][variant] as int
	for i in n:
		var high: float = 3.3 + 0.16 * (i % 2)
		if variant == 1 and i in [2, 4]:
			high = 1.7 if i == 2 else 2.4
		if variant == 2:
			high = 1.5
		k.made = MeshKit.M_WOOD
		k.tone = PLANK[i % 4]
		k.box(Vector3(1.0, high, 0.24), Vector3(0.85 + 1.04 * i, 0.25 + high * 0.5, 0), 0.0)
	k.made = MeshKit.M_PLAIN
	if variant == 2:
		return
	k.tone = DARK
	for y: float in [0.9, 2.8]:
		k.box(Vector3(6.3, 0.3, 0.44), Vector3(3.3, y, 0))
	k.beam(Vector3(0.5, 0.95, 0), Vector3(6.2, 2.75, 0), 0.28, 0.42, Vector3.FORWARD)
	if variant == 1:      # bamboo lashed over the holes
		k.tone = Color("c9b25a")
		for y: float in [1.9, 2.25]:
			k.beam(Vector3(1.9, y, 0.2), Vector3(5.9, y + 0.25, 0.2), 0.16, 0.16)


static func _bank(k: MeshKit) -> void:
	for q: Array in [[2.75, -0.2, 0.62, Color("7d6038")], [2.05, 0.62, 1.42, Color("92713f")], [1.35, 1.42, 2.2, Color("a98a5a")]]:
		k.made = MeshKit.M_CLAY
		k.tone = q[3]
		k.box(Vector3(4.04, q[2] - q[1], q[0] * 2.0), Vector3(0, (q[1] + q[2]) * 0.5, 0))
	k.made = MeshKit.M_PLAIN
	k.line = 0.0
	k.tone = Color("d2b276")          # where feet go
	k.box(Vector3(4.04, 0.05, 1.1), Vector3(0, 2.21, 0.05))
	k.tone = Color("8aa04c")          # grass on the steps
	for p: Array in [[-1.3, 0.66, 2.4, 0.9], [0.6, 0.66, 2.45, 1.3], [1.4, 1.46, 1.7, 0.8], [-0.6, 1.46, 1.72, 1.1], [0.9, 1.46, -1.7, 1.2]]:
		k.box(Vector3(p[3], 0.1, 0.42), Vector3(p[0], p[1], p[2]))
	k.line = 1.0
	for i in 5:
		k.tone = Color("6b4526") if i % 2 == 0 else Color("7f5430")
		var x := -1.6 + 0.8 * i
		k.beam(Vector3(x, 0.0, -2.5), Vector3(x + 0.05, 1.75 + 0.2 * (i % 2), -3.25), 0.3, 0.3, Vector3.RIGHT)
