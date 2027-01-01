extends RefCounted
## Flags: white cloth, to be tinted. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(5.2, 10.5, 5)
const TRIS := 400
const VARIANTS := 6   # 0 swallowtail, 1 small square, 2 white flag, 3 furled, 4 camp flag on a wooden base, 5 red flag, star of 1945
const ROUGH := [[Vector3(3, 7, 0.4), "ffffff"], [Vector3(1.7, 4.6, 0.3), "ffffff"], [Vector3(2.2, 4.6, 0.3), "ffffff"], [Vector3(0.5, 7, 0.5), "ffffff"], [Vector3(5, 10.5, 5), "ffffff"], [Vector3(5.2, 8.6, 0.4), "c8281e"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
