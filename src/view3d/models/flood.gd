extends RefCounted
## The flood as a boss. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(16, 14, 10)
const TRIS := 1000
const VARIANTS := 2   # 0 Thuy Tinh in his wave, 1 forest flood with logs
const ROUGH := [[Vector3(13, 14, 9), "2f6f8f"], [Vector3(16, 12, 10), "8c6638"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
