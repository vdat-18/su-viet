extends RefCounted
## The small war boat of the Southern Han: flat, square at both ends, a shield rail, one short mast with a pennant.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Soldier := preload("res://src/view3d/models/soldier_han.gd")
const Boat := preload("res://src/view3d/models/light_boat.gd")
const SIZE := Vector3(2.6, 4.2, 7.6)
const TRIS := 2600   # with its crew
const VARIANTS := 2   # 0 = rammer (spears), 1 = archers' boat (bows, a yellow pennant)
const CREW := 1.45


static func build(k: MeshKit, variant := 0) -> void:
	k.tone = Color("5d4031")
	k.hull([[-3.8, 0.55, 1.15, 0.4, 0.45], [-2.6, 1.0, 0.9, 0.6, -0.2], [0.0, 1.2, 0.8, 0.8, -0.45], [2.6, 1.1, 0.95, 0.7, -0.2], [3.7, 0.75, 1.25, 0.5, 0.4]], 0.35)
	k.tone = Color("35477f") if variant == 0 else Color("8a7a3a")
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(1.12 * s, 0.98, -2.3), Vector3(1.24 * s, 0.94, 2.4), 0.14, 0.34)
	k.tone = Color("b8321f")
	k.box(Vector3(1.2, 0.3, 0.22), Vector3(0, 1.1, -3.75), 0.05)
	k.tone = Color("6b4426")
	k.cylinder(0.08, 3.4, Vector3(0, 0.4, 2.9), 5, 0.05)
	k.part(MeshKit.P_FLAG)
	k.tone = Color("2b3a67") if variant == 0 else Color("d9a12b")
	k.cloth(Vector3(0, 3.75, 2.95), Vector3(0, -0.1, 1.5), Vector3(0, -0.8, 0), 3, 1)
	k.part(MeshKit.P_BODY)
	for i in 2:
		for s: float in [-1.0, 1.0]:
			Boat.oar(k, Vector3(1.1 * s, 0.85, -0.2 + 1.7 * i), s, 1.9, 0.12 * i)
	k.place(Soldier.build.bind(0), Vector3(0, 0.45, 1.6), CREW)
	k.place(Soldier.build.bind(1 if variant == 0 else 2), Vector3(0, 0.45, -1.7), CREW)
	if variant == 1:
		k.place(Soldier.build.bind(2), Vector3(0, 0.45, 0.1), CREW, 0, 0.3)
