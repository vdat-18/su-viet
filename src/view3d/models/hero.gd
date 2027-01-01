extends RefCounted
## Ngô Quyền, the hero of the battle. One variant for each weapon of the game.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(1.0, 2.2, 1.0)
const TRIS := 700
const VARIANTS := 3   # 0 bow (cung), 1 spear (giao), 2 oar (chèo)


static func build(k: MeshKit, variant := 0) -> void:
	Figure.person(k, {"coat": Color("d9a12b"), "belt": Color("b8321f"), "legs": Color("6b2a1c"),
		"hat": Color("b8321f"), "hat_kind": "scarf", "held": ["bow", "spear", "oar"][variant], "cape": Color("b8321f")})
