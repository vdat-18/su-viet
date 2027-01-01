extends RefCounted
## The gates in the rampart of the village (ep19b), one leaf at a time, so that it can swing: hinge at the origin, the leaf runs
## along +X, 6.6 m; 0 whole, 1 cracked and patched, 2 only the stump on its hinge; 3 the planks of a broken gate on the ground.
## All invented, as the village is; split bamboo and planks on hard-wood posts, no iron, no gun.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(7.0, 4.4, 1.0)
const SIZES := [Vector3(7, 4.4, 1), Vector3(7, 4.4, 1), Vector3(2.4, 4.4, 1), Vector3(5, 0.9, 8)]
const TRIS := 250
const VARIANTS := 4
const PLANK := [Color("9c6f3e"), Color("85592f"), Color("a87d48"), Color("8f6238")]
const DARK := Color("4a2f1c")


static func build(k: MeshKit, variant := 0) -> void:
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
		k.tone = PLANK[i % 4]
		k.box(Vector3(1.0, high, 0.24), Vector3(0.85 + 1.04 * i, 0.25 + high * 0.5, 0), 0.0)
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
