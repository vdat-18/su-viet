extends RefCounted
## Things that bar the road, and a sign post. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(6, 3, 3.6)
const TRIS := 150
const VARIANTS := 3   # 0 three logs, 1 heap of stones, 2 sign post
const ROUGH := [[Vector3(6, 2, 2.6), "8a5a30"], [Vector3(5, 2.4, 3.6), "8a8a84"], [Vector3(2.4, 3, 0.4), "a9743a"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
