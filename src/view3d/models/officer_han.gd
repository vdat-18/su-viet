extends RefCounted
## An officer of the Southern Han army: black flat-topped cap (the fashion of that court), iron plates laced with red, short
## red cape, gold belt, straight sword. A head taller than his men.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(1.0, 2.3, 1.0)
const TRIS := 900
const VARIANTS := 1


static func build(k: MeshKit, _variant := 0) -> void:
	Figure.person(k, {"coat": Color("8e1f17"), "hem": 0.5, "belt": Color("e0a92e"), "legs": Color("3b2416"), "shoes": Color("1f1a1c"),
		"skin": Color("dcae80"), "sleeve": Color("8e1f17"), "cuff": Color("6f6a5e"), "armor": Color("9a9384"), "cord": Color("c8351f"), "rows": 2,
		"pads": Color("b8862a"), "face": true, "beard": true, "hat": Color("231a1c"), "hat_kind": "flat", "tuft": Color("e0a92e"),
		"held": "sword", "cape": Color("9e2f1e"), "cape_end": 0.62})
