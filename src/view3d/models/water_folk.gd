extends RefCounted
## The water folk of Thuy Tinh, each on its wave. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(3, 2.8, 6)
const TRIS := 400
const VARIANTS := 3   # 0 carp, 1 turtle, 2 crocodile
const ROUGH := [[Vector3(2.4, 2.8, 3), "4f8f9a"], [Vector3(2.8, 2.6, 3.2), "56633f"], [Vector3(3, 2.6, 6), "56633f"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
