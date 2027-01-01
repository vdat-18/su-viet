extends RefCounted
## Pests of the rice field, funny and large. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(18, 16, 14)
const TRIS := 1200
const VARIANTS := 4   # 0 planthopper, 1 winged bug, 2 fat worm, 3 the great swarm (boss)
const ROUGH := [[Vector3(1.6, 1.6, 2.4), "9a7b2e"], [Vector3(2.6, 2, 2.4), "3f6b3a"], [Vector3(2, 2.2, 4), "7fa83e"], [Vector3(18, 16, 14), "6b4a1e"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
