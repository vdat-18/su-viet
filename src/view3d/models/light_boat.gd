extends RefCounted
## The slim wooden boat of Ngô Quyền's men, low in the water. The hero (hero.gd) is drawn on HERO_AT by the view.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Soldier := preload("res://src/view3d/models/soldier_viet.gd")
const SIZE := Vector3(2.3, 2.2, 8.6)
const TRIS := 2200   # with its crew
const VARIANTS := 2     # 0 = the hero's boat (free deck in the middle), 1 = an ally's boat (an archer stands there)
const HERO_AT := Vector3(0.0, 0.42, -0.9)   # where the hero's feet are
const CREW := 1.45      # people are drawn larger than life on small boats


static func build(k: MeshKit, variant := 0) -> void:
	k.tone = Color("8f5a2b")
	k.hull([[-4.3, 0.22, 1.25, 0.1, 0.75], [-3.1, 0.75, 0.78, 0.35, -0.15], [-1.0, 1.08, 0.62, 0.6, -0.4], [1.4, 1.08, 0.62, 0.6, -0.4],
		[3.3, 0.72, 0.78, 0.35, -0.15], [4.2, 0.3, 1.1, 0.12, 0.6]], 0.3)
	k.tone = Color("c8452c") if variant == 0 else Color("d9a12b")
	k.box(Vector3(0.2, 0.55, 0.3), Vector3(0, 1.3, -4.2), 0.05)
	k.tone = Color("6b4426")
	for z: float in [-2.3, 0.6, 2.2]:
		k.box(Vector3(1.7, 0.1, 0.3), Vector3(0, 0.5, z))
	for i in 2:
		k.place(Soldier.build.bind(0), Vector3(0.0, 0.3, 1.3 + 1.5 * i), CREW, 0, 0.1 * i)
		for s: float in [-1.0, 1.0]:
			oar(k, Vector3(0.95 * s, 0.66, 0.7 + 1.5 * i), s, 2.3, 0.1 * i)
	if variant == 1:
		k.place(Soldier.build.bind(2), HERO_AT, CREW)


## One oar out of the side of a boat: `s` -1 = left, 1 = right.
static func oar(k: MeshKit, lock: Vector3, s: float, length: float, phase := 0.0) -> void:
	k.part(MeshKit.P_OAR_L if s < 0.0 else MeshKit.P_OAR_R, lock, phase)
	k.tone = Color("b98a4e")
	var out := Vector3(s * 0.93, -0.36, 0.0)
	k.beam(lock - out * 0.5, lock + out * length, 0.09, 0.09)
	k.beam(lock + out * (length - 0.6), lock + out * (length + 0.3), 0.34, 0.07)
	k.part(MeshKit.P_BODY)
