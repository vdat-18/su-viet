extends RefCounted
## A thatched house on stilts, and the open shelter of an army camp: bamboo, palm leaf and straw, no tiles, no nails.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(6.8, 5.8, 5.4)
const TRIS := 560
const VARIANTS := 2   # 0 = stilt house (its door looks towards +Z), 1 = camp shelter


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	var post := Color("5a3d22")
	var straw := Color("cfa95c")
	if variant == 1:
		k.tone = post
		for x: float in [-2.0, 2.0]:
			k.beam(Vector3(x, -0.3, 1.5), Vector3(x, 2.0, 1.5), 0.17, 0.17, Vector3.FORWARD)
			k.beam(Vector3(x, -0.3, -1.5), Vector3(x, 2.0, -1.5), 0.17, 0.17, Vector3.FORWARD)
		b.thatch(2.5, 2.2, 2.05, 3.3, straw, Color("9a7236"), 2)
		k.tone = Color("a8763e")   # mats, jars
		k.box(Vector3(3.0, 0.25, 1.9), Vector3(0, 0.15, 0.1))
		k.tone = Color("8a4a2c")
		k.lathe(PackedVector2Array([Vector2(0.24, 0), Vector2(0.42, 0.35), Vector2(0.2, 0.75)]), 6, Vector3(1.1, 0.2, 1.3))
		b.flush()
		return
	k.tone = post
	for x: float in [-2.3, 0.0, 2.3]:
		for z: float in [-1.5, 1.6]:
			if x != 0.0 or z > 0.0:
				k.beam(Vector3(x, -0.6, z), Vector3(x, 1.5, z), 0.24, 0.24, Vector3.FORWARD)
	k.made = MeshKit.M_WOOD
	k.tone = Color("a07442")   # the floor sticks out in front as a veranda
	k.box(Vector3(5.6, 0.22, 4.6), Vector3(0, 1.4, 0.35))
	k.made = MeshKit.M_WEAVE
	k.tone = Color("c99a58")
	k.box(Vector3(4.7, 1.9, 3.1), Vector3(0, 2.4, -0.2))
	b.under_eaves(Color("c99a58"), 2.35, 1.55, -0.2, 3.3, 0.7)
	k.tone = Color("a87c44")   # the gable wall under the roof
	b.gables(2.4, 1.5, 3.1, 4.9)
	k.made = MeshKit.M_PLAIN
	b.plate(Kit.HOLE, Vector3(0.5, 2.2, 1.35), 1.0, 1.35, Vector3(0, 0, 1), 0.06)
	b.plate(Kit.HOLE, Vector3(-1.4, 2.5, 1.35), 0.8, 0.55, Vector3(0, 0, 1), 0.06)
	k.tone = Color("8a6236")
	k.beam(Vector3(0.5, -0.1, 4.0), Vector3(0.5, 1.5, 2.6), 0.9, 0.14)   # steps
	b.thatch(3.2, 2.5, 3.15, 5.35, straw, Color("9a7236"), 3)
	b.flush()
