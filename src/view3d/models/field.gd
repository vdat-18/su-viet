extends RefCounted
## A plot of rice, 10 x 7 m. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(10, 1.4, 7)
const TRIS := 200
const VARIANTS := 4   # 0 waste, 1 dry, 2 green, 3 ripe
const ROUGH := [[Vector3(10, 1, 7), "8c7a4a"], [Vector3(10, 0.9, 7), "b59a52"], [Vector3(10, 1.3, 7), "5fa83e"], [Vector3(10, 1.4, 7), "d9b04a"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
