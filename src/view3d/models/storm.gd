extends RefCounted
## The storm as a boss: cloud, whirlwind, typhoon. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(24, 24, 20)
const TRIS := 900
const VARIANTS := 4   # 0 night squall, 1 rainstorm, 2 whirlwind, 3 typhoon
const ROUGH := [[Vector3(20, 24, 12), "737f99"], [Vector3(20, 24, 12), "5f7388"], [Vector3(16, 24, 16), "7d8c9e"], [Vector3(24, 24, 20), "4a5a72"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
