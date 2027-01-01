extends RefCounted
## Mangrove of the river mouth: a low crown on arched roots, standing in the shallow water.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(4.0, 4.2, 4.0)
const TRIS := 350
const VARIANTS := 2   # 0 = clump, 1 = reeds (they hide boats: no outline inside, so the hero stays visible)


static func build(k: MeshKit, variant := 0) -> void:
	if variant == 1:
		for i in 14:
			var a := i * 2.4
			var foot := Vector3(cos(a), 0, sin(a)) * sqrt(i + 0.5) * 0.45
			k.tone = Color("8a9a4a") if i % 3 else Color("b0a050")
			k.cone(0.13, 2.2 + 0.5 * sin(i * 1.7), foot, 4)
		return
	k.tone = Color("6a4a34")
	for i in 6:
		var d := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		k.tube(PackedVector3Array([d * 1.4 + Vector3(0, -0.8, 0), d * 0.9 + Vector3(0, 0.7, 0), Vector3(0, 1.4, 0)]), 0.1, 0.14, 4)
	for b: Array in [[Vector3(0, 2.6, 0), 1.6, "3f6b3a"], [Vector3(1.0, 2.1, 0.6), 1.1, "4f7a3a"], [Vector3(-1.0, 2.2, -0.3), 1.15, "375f38"]]:
		k.tone = Color(b[2])
		k.ball(b[1], b[0], 7, 4, 0.72)
