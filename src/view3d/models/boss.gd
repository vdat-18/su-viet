extends RefCounted
## Lưu Hoằng Tháo, who commands the Southern Han fleet; he stands on the stern of the flagship.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(1.2, 2.3, 1.1)
const TRIS := 800
const VARIANTS := 1


static func build(k: MeshKit, _variant := 0) -> void:
	Figure.person(k, {"coat": Color("6b1f4a"), "belt": Color("d9a12b"), "legs": Color("2a2f45"), "skin": Color("e2b98d"),
		"hat": Color("1c1412"), "hat_kind": "crown", "held": "sword", "cape": Color("a3281a")})
