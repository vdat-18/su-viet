extends RefCounted
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(1.2, 2.8, 1.4)
const TRIS := 1000
const VARIANTS := 16
static func build(k: MeshKit, variant := 0) -> void:
	Figure.person(k, {"coat": Color.from_hsv(variant / 16.0, 0.6, 0.5), "hem": 0.46, "armor": Color("9a9384"), "hat_kind": "helmet", "cape": Color("9c2118"), "held": "sword", "blade": 1.4, "face": true, "beard": true})
