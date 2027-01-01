extends RefCounted
## The mountain that comes down, and what rolls before it. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(24, 20, 16)
const TRIS := 900
const VARIANTS := 4   # 0 landslide (boss), 1 rolling rock, 2 stones thrown, 3 lump of earth
const ROUGH := [[Vector3(24, 20, 16), "7a5230"], [Vector3(2.2, 2.2, 2.2), "8a8a84"], [Vector3(2.6, 3, 2.2), "9a9488"], [Vector3(5, 4.4, 5), "7a5230"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
