extends RefCounted
## An iron-tipped stake. y = 0 is the water at which the tip just shows, so most of it is below: the view moves only the
## water. It leans a little towards the sea.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(1.2, 4.4, 1.2)
const TRIS := 120
const VARIANTS := 2   # 0 = plain, 1 = with fire at the tip
const TIP := 0.25     # height of the point above y = 0


static func build(k: MeshKit, variant := 0) -> void:
	k.tone = Color("6e4523")
	k.tube(PackedVector3Array([Vector3(0.25, -4.0, 0.15), Vector3(0.05, -0.9, 0.03)]), 0.46, 0.38, 6)
	k.tone = Color("4a5160")
	k.tube(PackedVector3Array([Vector3(0.06, -1.0, 0.04), Vector3(-0.02, TIP, 0.0)]), 0.42, 0.02, 6)
	if variant == 1:
		k.tone = Color("f0902a")
		k.cone(0.3, 0.9, Vector3(0, TIP - 0.3, 0), 5)
