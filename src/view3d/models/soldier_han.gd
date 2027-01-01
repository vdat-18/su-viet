extends RefCounted
## A soldier of the Southern Han army: dark red coat, iron helmet with a red tuft.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(0.9, 2.2, 0.9)
const TRIS := 450
const VARIANTS := 4   # 0 rower, 1 spear, 2 bow, 3 sword and shield


static func build(k: MeshKit, variant := 0) -> void:
	Figure.person(k, {"coat": Color("8e1f17"), "belt": Color("d9a12b"), "legs": Color("3b2416"), "skin": Color("dcae80"),
		"hat": Color("59606e"), "hat_kind": "helmet" if variant > 0 else "scarf", "held": ["none", "spear", "bow", "sword"][variant], "shield": variant == 3})
