extends RefCounted
## A soldier of Ngô Quyền's army: brown cloth, head scarf or cone hat, bare feet.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(0.9, 1.9, 0.9)   # metres, width x height x length
const TRIS := 450                      # most triangles, without the ink line
const VARIANTS := 3                    # 0 rower (empty hands), 1 spear, 2 bow


static func build(k: MeshKit, variant := 0) -> void:
	Figure.person(k, {"coat": Color("9a5f2c"), "belt": Color("b8321f"), "legs": Color("5a3d22"),
		"hat": Color("3b2416") if variant != 1 else Color("d8b56a"), "hat_kind": "scarf" if variant != 1 else "cone",
		"held": ["none", "spear", "bow"][variant]})
