extends RefCounted
## Two trunks driven into the bed, sharpened and shod with iron; the big one is the one that holds a ship. y = 0 is the
## water of run.STAKE_LINE, so most of it is below: the view moves only the water. They lean towards -X: the view turns
## that up the river, against the ebb, so that the ships of the falling tide run onto the points.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(3.0, 5.0, 1.8)
const TRIS := 120
const VARIANTS := 2   # 0 = plain, 1 = with fire at the tip
const TIP := 1.05     # height of the point above y = 0
const BARK := Color("704a28")
const HEWN := Color("b5803f")
const IRON := Color("565d68")


static func build(k: MeshKit, variant := 0) -> void:
	_trunk(k, Vector3(1.45, -3.9, 0.0), Vector3(-0.2, TIP, 0.0), 0.33, 7)
	_trunk(k, Vector3(1.1, -3.9, 1.5), Vector3(0.95, TIP - 0.65, 0.75), 0.22, 4)
	if variant == 1:
		k.tone = Color("f0902a")
		k.cone(0.34, 1.0, Vector3(-0.2, TIP - 0.35, 0), 4)


## From the mud up: bark, the fresh cut of the axe, the iron shoe with its rim.
static func _trunk(k: MeshKit, foot: Vector3, tip: Vector3, r: float, sides: int) -> void:
	var at := func(down: float) -> Vector3: return tip + (foot - tip) * (down / (tip.y - foot.y))
	k.tone = BARK
	k.tube(PackedVector3Array([foot, at.call(1.2)]), r * 1.15, r * 1.08, sides)
	k.tone = HEWN
	k.tube(PackedVector3Array([at.call(1.3), at.call(0.7)]), r, r * 0.78, sides)
	k.tone = IRON
	k.tube(PackedVector3Array([at.call(0.85), at.call(0.0)]), r * 1.12, 0.02, sides)
