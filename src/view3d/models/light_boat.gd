extends RefCounted
## The light boat of Ngô Quyền's men (docs/research/938-3d.md, B4): a long bamboo leaf low on the water, a dugout with one
## plank sewn on, both ends lifted. No wall, no roof, no sail. The hero (hero.gd) is drawn on HERO_AT by the view.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Soldier := preload("res://src/view3d/models/soldier_viet.gd")
const SIZE := Vector3(2.3, 2.2, 8.6)
const TRIS := 2200   # with its crew
const VARIANTS := 2     # 0 = the hero's boat (free deck in the middle), 1 = an ally's boat (an archer stands there)
const HERO_AT := Vector3(0.0, 0.42, -0.9)   # where the hero's feet are
const CREW := 1.45      # people are drawn larger than life on small boats
const ST := [[-4.5, 0.12, 1.5, 0.06, 1.05], [-3.6, 0.5, 0.98, 0.22, 0.1], [-2.0, 0.92, 0.7, 0.45, -0.32], [0.0, 1.08, 0.62, 0.6, -0.42],
	[2.0, 0.95, 0.68, 0.48, -0.34], [3.5, 0.52, 0.95, 0.24, 0.1], [4.35, 0.14, 1.4, 0.06, 0.95]]
const CORD := Color("e6d2a5")
const RED := Color("b8321f")


static func build(k: MeshKit, variant := 0) -> void:
	var s := Ship.new(k, ST, 0.3)
	s.hull(Color("c08a4a"))
	s.strake(Color("7a5836"), 0.05, 0.52, -4.3, 4.2)        # the dugout, darker than the plank above it
	s.strake(Color("9a7044"), 0.3, 0.52, -2.4, -0.4, 1.0)
	s.strake(Color("9a7044"), 0.3, 0.52, 0.5, 2.6, -1.0)
	for z: float in [-3.3, -2.5, -1.7, -0.9, 0.4, 1.2, 2.0, 2.8]:   # the cord that sews the plank on
		for d: float in [-1.0, 1.0]:
			s.patch(CORD, s.side(z - 0.07, 0.56, d), s.side(z + 0.07, 0.56, d), s.side(z + 0.07, 0.8, d), s.side(z - 0.07, 0.8, d), Vector3(d, 0, 0), 0.05)
	s.planks(-3.3, -0.05, 0.6, Color("a87742"), Color("cfa066"))
	s.planks(0.05, 3.3, 0.6, Color("a87742"), Color("cfa066"))
	s.flush()
	k.tone = Color("6a4a32")
	for z: float in [-2.6, 0.45, 1.95, 3.05]:   # thwarts
		k.box(Vector3(s.rib(z)[1] * 2.0 + 0.1, 0.1, 0.28), Vector3(0, s.rib(z)[2] - 0.02, z))
	k.tone = CORD if variant == 0 else Color("2b3a67")   # cord wound round the stem, red cloth at the stern
	for i in 2:
		k.box(Vector3(0.44 + 0.2 * i, 0.5, 0.1), Vector3(0, 1.12 - 0.12 * i, -4.1 + 0.28 * i))
	k.tone = Color("6a4a32")
	k.cylinder(0.06, 1.7, Vector3(0, 1.1, 4.15), 4)
	k.part(MeshKit.P_FLAG)
	k.tone = RED
	k.cloth(Vector3(0, 2.75, 4.18), Vector3(0.15, -0.15, 1.2), Vector3(0, -0.42, 0), 3, 1)
	k.part(MeshKit.P_BODY)
	# a bundle of spears and a wooden shield against the side
	k.tone = Color("d8b56a")
	for i in 2:
		k.beam(Vector3(-0.5 + 0.14 * i, 0.5, 0.1), Vector3(-0.42 + 0.14 * i, 0.72, 3.6), 0.08, 0.08)
	k.tone = Color("2b3a67")
	k.box(Vector3(0.12, 0.62, 0.95), s.gun(-2.0, 1.0, 0.1, -0.08), 0.0, s.turn(-2.0, 1.0))
	k.box(Vector3(0.12, 0.62, 0.95), s.gun(-2.0, -1.0, 0.1, -0.08), 0.0, s.turn(-2.0, -1.0))
	for i in 2:
		k.place(Soldier.build.bind([0, 4][i]), Vector3(0.0, 0.34, 1.2 + 1.5 * i), CREW, 0, 0.1 * i)
		for d: float in [-1.0, 1.0]:
			oar(k, s.gun(0.6 + 1.5 * i, d, 0.04), d, 2.0, 0.1 * i)
	if variant == 1:
		k.place(Soldier.build.bind(2), HERO_AT, CREW)


## One oar out of the side of a boat: `s` -1 = left, 1 = right.
static func oar(k: MeshKit, lock: Vector3, s: float, length: float, phase := 0.0) -> void:
	k.part(MeshKit.P_OAR_L if s < 0.0 else MeshKit.P_OAR_R, lock, phase)
	k.tone = Color("b98a4e")
	var out := Vector3(s * 0.93, -0.36, 0.0)
	k.beam(lock - out * 0.5, lock + out * length, 0.09, 0.09)
	k.tone = Color("d9b273")
	k.beam(lock + out * (length - 0.6), lock + out * (length + 0.3), 0.36, 0.07)
	k.part(MeshKit.P_BODY)
