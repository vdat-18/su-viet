extends RefCounted
## The small weather: what walks before the storm. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(7, 7, 6)
const TRIS := 300
const VARIANTS := 5   # 0 whirl of leaves, 1 patch of rain, 2 low cloud, 3 short wave, 4 flood wave with a tree
const ROUGH := [[Vector3(3.4, 4, 3.4), "a9b4c0"], [Vector3(3.6, 5.5, 2.8), "8a94a8"], [Vector3(7, 7, 5), "737f99"], [Vector3(4.5, 2.6, 3.5), "4f8f9a"], [Vector3(7, 5, 6), "b08a55"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
