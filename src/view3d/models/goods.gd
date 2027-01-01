extends RefCounted
## Goods on the ground. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(3.2, 3.3, 2.6)
const TRIS := 150
const VARIANTS := 5   # 0 rice sacks, 1 jars and baskets, 2 wood and tusks, 3 market stall, 4 sand bags
const ROUGH := [[Vector3(2.4, 1.5, 1.9), "e6d2a5"], [Vector3(2.4, 1.6, 1.8), "a4472f"], [Vector3(2.2, 1.2, 2.6), "6b4524"], [Vector3(3.2, 3.3, 2.4), "b8321f"], [Vector3(3, 1.5, 1.4), "b08a55"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
