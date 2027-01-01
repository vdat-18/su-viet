extends RefCounted
## An officer of the Southern Han army: red coat, gold belt, short cape, sword.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(1.0, 2.3, 1.0)
const TRIS := 600
const VARIANTS := 1


static func build(k: MeshKit, _variant := 0) -> void:
	Figure.person(k, {"coat": Color("a3281a"), "belt": Color("d9a12b"), "legs": Color("2a2f45"), "skin": Color("dcae80"),
		"hat": Color("4a4f5c"), "hat_kind": "helmet", "held": "sword", "cape": Color("2b3a67")})
