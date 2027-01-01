extends RefCounted
## Lamp, fire, and the lamp of the class. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(6, 5, 5)
const TRIS := 400
const VARIANTS := 3   # 0 lantern on a post, 1 camp fire, 2 class table with the lamp
const ROUGH := [[Vector3(1.2, 4, 0.8), "f2c14e"], [Vector3(4, 4, 4), "f08a2c"], [Vector3(6, 5, 5), "a9743a"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
