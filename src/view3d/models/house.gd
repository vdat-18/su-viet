extends RefCounted
## A thatched house on stilts, and the open shelter of an army camp: bamboo, palm leaf and straw, no tiles, no nails.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(6.8, 5.8, 5.4)
const TRIS := 250
const VARIANTS := 2   # 0 = stilt house (its door looks towards +Z), 1 = camp shelter


static func build(k: MeshKit, variant := 0) -> void:
	var post := Color("5a3d22")
	var straw := Color("cfa95c")
	if variant == 1:
		k.tone = post
		for x: float in [-2.0, 2.0]:
			k.beam(Vector3(x, -0.3, 1.5), Vector3(x, 2.0, 1.5), 0.17, 0.17, Vector3.FORWARD)
			k.beam(Vector3(x, -0.3, -1.5), Vector3(x, 2.0, -1.5), 0.17, 0.17, Vector3.FORWARD)
		k.tone = straw
		_roof(k, 2.5, 2.3, 1.75, 3.3, 0.3)
		k.tone = Color("a8763e")   # mats, jars
		k.box(Vector3(3.0, 0.25, 1.9), Vector3(0, 0.15, 0.1))
		k.tone = Color("8a4a2c")
		k.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.42, 0.35), Vector2(0.2, 0.75)]), 6, Vector3(1.1, 0.2, 1.3))
		return
	k.tone = post
	for x: float in [-2.3, 0.0, 2.3]:
		for z: float in [-1.5, 1.6]:
			if x != 0.0 or z > 0.0:
				k.beam(Vector3(x, -0.6, z), Vector3(x, 1.5, z), 0.24, 0.24, Vector3.FORWARD)
	k.tone = Color("8a6236")   # the floor sticks out in front as a veranda
	k.box(Vector3(5.6, 0.22, 4.6), Vector3(0, 1.4, 0.35))
	k.tone = Color("bd8d4e")
	k.box(Vector3(4.7, 1.7, 3.1), Vector3(0, 2.3, -0.2))
	k.line = 0.0
	k.tone = Color("2f1d12")
	k.box(Vector3(1.0, 1.35, 0.1), Vector3(0.5, 2.2, 1.36))
	k.box(Vector3(0.8, 0.55, 0.1), Vector3(-1.4, 2.5, 1.36))
	k.line = 1.0
	k.tone = Color("8a6236")
	k.beam(Vector3(0.5, -0.1, 4.0), Vector3(0.5, 1.5, 2.6), 0.9, 0.14)   # steps
	k.tone = Color("a87c3a")   # two courses of straw: the lower one peeps out, darker
	_roof(k, 3.25, 2.6, 2.75, 4.95, 0.28)
	k.tone = straw
	_roof(k, 3.0, 2.1, 3.25, 5.55, 0.3)
	k.tone = Color("8a6236")   # the gable wall under it
	k.loft([PackedVector3Array([Vector3(-2.35, 3.1, -1.6), Vector3(-2.35, 3.1, 1.4), Vector3(-2.35, 4.9, -0.05)]), PackedVector3Array([Vector3(2.35, 3.1, -1.6), Vector3(2.35, 3.1, 1.4), Vector3(2.35, 4.9, -0.05)])])
	k.tone = Color("8f6830")   # the ridge, tied down
	k.beam(Vector3(-3.1, 5.55, 0), Vector3(3.1, 5.55, 0), 0.66, 0.34)
	k.line = 0.0
	for x: float in [-1.5, -0.3, 1.1]:
		k.beam(Vector3(x - 0.05, 5.0, 0.55), Vector3(x - 0.3, 3.75, 1.65), 0.12, 0.12)
	k.line = 1.0


## A saddle roof as one thick skin that sags a little between ridge and eaves: half width, half depth, heights of the eaves
## and the ridge, thickness.
static func _roof(k: MeshKit, wide: float, deep: float, low: float, high: float, thick: float) -> void:
	var ribs := []
	for q: Array in [[-deep, 0.97, 0.0], [-deep * 0.5, 0.97, 0.42], [0.0, 1.0, 1.0], [deep * 0.5, 0.97, 0.42], [deep, 0.97, 0.0]]:
		var y := lerpf(low, high, q[2])
		var w: float = wide * q[1]
		ribs.append(PackedVector3Array([Vector3(-w, y - thick, q[0]), Vector3(w, y - thick, q[0]), Vector3(w, y, q[0]), Vector3(-w, y, q[0])]))
	k.loft(ribs)
