extends RefCounted
## Two trunks driven into the bed, sharpened and shod with iron; the big one is the one that holds a ship. y = 0 is the
## water of run.STAKE_LINE, so most of it is below: the view moves only the water. They lean towards -X: the view turns
## that up the river, against the ebb, so that the ships of the falling tide run onto the points.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(3.0, 5.0, 1.9)
const TRIS := 120
const VARIANTS := 4   # 0 = plain, 1 = with fire at the tip, 2 = no iron, hidden under cut grass (ep17), 3 = low bamboo spikes on dry ground (y = 0 is the ground)
const TIP := 1.05     # height of the point above y = 0
const BARK := Color("704a28")
const HEWN := Color("b5803f")
const IRON := Color("565d68")


static func build(k: MeshKit, variant := 0) -> void:
	if variant == 3:
		_spikes(k)
		return
	_trunk(k, Vector3(1.45, -3.9, 0.0), Vector3(-0.2, TIP, 0.0), 0.33, 7, variant != 2)   # 1288: sources disagree on iron, so none
	_trunk(k, Vector3(1.1, -3.9, 1.5), Vector3(0.95, TIP - 0.65, 0.75), 0.22, 4, variant != 2)
	if variant == 1:
		k.tone = Color("f0902a")
		k.cone(0.34, 1.0, Vector3(-0.2, TIP - 0.35, 0), 4)
	elif variant == 2:   # "thick grass laid on top": a sheaf over each point
		for q: Array in [[Vector3(-0.2, TIP, 0), 1.0], [Vector3(0.95, TIP - 0.65, 0.75), 0.75]]:
			for i in (7 if q[1] == 1.0 else 5):   # blades thrown over the point, hanging all round it, ragged
				var turn := i * 2.4 + 0.4
				var drop := 1.0 + 0.3 * sin(i * 2.3)
				k.tone = [Color("7f9a45"), Color("b0a557"), Color("5f7a3c")][i % 3]
				var top: Vector3 = q[0] + Vector3(0, 0.3 - 0.04 * i, 0) * q[1]
				Nature.blade(k, top, top + Vector3(cos(turn) * 0.95, -drop, sin(turn) * 0.72) * q[1], 0.62 * q[1], 0.0)


## From the mud up: bark, the fresh cut of the axe, the iron shoe with its rim.
static func _trunk(k: MeshKit, foot: Vector3, tip: Vector3, r: float, sides: int, iron := true) -> void:
	var at := func(down: float) -> Vector3: return tip + (foot - tip) * (down / (tip.y - foot.y))
	k.tone = BARK
	k.tube(PackedVector3Array([foot, at.call(1.2)]), r * 1.15, r * 1.08, sides)
	k.tone = HEWN
	k.tube(PackedVector3Array([at.call(1.3), at.call(0.7 if iron else 0.0)]), r, r * 0.78 if iron else 0.03, sides)
	if not iron:
		return
	k.tone = IRON
	k.tube(PackedVector3Array([at.call(0.85), at.call(0.0)]), r * 1.12, 0.02, sides)


## Split bamboo cut slantwise, in a patch 3 m wide, leaning towards -X like the trunks; no higher than a man's hip.
static func _spikes(k: MeshKit) -> void:
	for i in 7:
		var a := i * 2.4
		var r := 1.35 * sqrt((i + 0.3) / 8.0)
		var foot := Vector3(cos(a) * r, -0.15, sin(a) * r * 0.62)
		var tip := foot + Vector3(-0.42, 0.95 + 0.25 * sin(i * 1.9), 0.08 * sin(i * 2.7))
		k.tone = Color("a8a04a") if i % 2 == 0 else Color("c7a050")
		k.tube(PackedVector3Array([foot, foot.lerp(tip, 0.62)]), 0.12, 0.11, 3)
		k.tone = Color("efe0b0")
		k.tube(PackedVector3Array([foot.lerp(tip, 0.6), tip + (tip - foot) * 0.12]), 0.14, 0.01, 3)
