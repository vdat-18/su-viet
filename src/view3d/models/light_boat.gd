extends RefCounted
## The light boat of Ngô Quyền's men (docs/research/938-3d.md, B4): a long bamboo leaf low on the water, a dugout with one
## plank sewn on, both ends lifted. No wall, no roof, no sail. The hero (hero.gd) is drawn on HERO_AT by the view.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const Soldier := preload("res://src/view3d/models/soldier_viet.gd")
const SIZE := Vector3(2.3, 2.2, 8.6)
const TRIS := 2200   # with its crew
const VARIANTS := 10    # 0 = the hero's boat (free deck in the middle), 1 = an ally's boat (an archer stands there); then the
                        # same pair for 2-3 Lạc (a bird's head at the bow, as on the bronze drums), 4-5 leather caps (981, 1077),
                        # 6-7 Trần (the stern spread like two wings: an envoy of 1293), 8-9 Tây Sơn (reeds stuck along the side).
                        # Sure: bird bows on drums, the envoy's words. Inferred: everything else about these eight.
const HERO_AT := Vector3(0.0, 0.42, -0.9)   # where the hero's feet are
const CREW := 1.45      # people are drawn larger than life on small boats
const ST := [[-4.5, 0.12, 1.5, 0.06, 1.05], [-3.6, 0.5, 0.98, 0.22, 0.1], [-2.0, 0.92, 0.7, 0.45, -0.32], [0.0, 1.08, 0.62, 0.6, -0.42],
	[2.0, 0.95, 0.68, 0.48, -0.34], [3.5, 0.52, 0.95, 0.24, 0.1], [4.35, 0.14, 1.4, 0.06, 0.95]]
const CORD := Color("e6d2a5")
const RED := Color("b8321f")
## hull, log, mended board, cord, band at the bow, shields, flag; a rower; who stands there: file, variant
const ERAS := [[Color("c08a4a"), Color("7a5836"), Color("9a7044"), Color("e6d2a5"), Color("2b3a67"), Color("2b3a67"), Color("b8321f")],
	[Color("a9743a"), Color("6b4524"), Color("8a5a30"), Color("d7b25a"), Color("a4472f"), Color("a4472f"), Color("a4472f"),
		{"skin": Color("cf9460"), "sash": Color("a4472f"), "hat": "band", "hat_tone": Color("e6d2a5")}, "soldier_lac", 1],
	[Color("b98a52"), Color("6a4a32"), Color("94683c"), Color("e6d2a5"), Color("b8321f"), Color("7a3a24"), Color("b8321f"),
		{"coat": Color("7d4f30"), "sash": Color("ead9ac"), "hat": "four", "hat_tone": Color("5e3d22")}, "soldier_dai", 1],
	[Color("b07f48"), Color("4a3626"), Color("8a6238"), Color("e6d2a5"), Color("b8321f"), Color("3a302e"), Color("b8321f"),
		{"coat": Color("3a302e"), "sash": Color("b8321f"), "hat": "band", "hat_tone": Color("c8402a")}, "soldier_dai", 2],
	[Color("9a6a34"), Color("5e3d17"), Color("7d5630"), Color("d7b25a"), Color("c8351f"), Color("7a4a26"), Color("c8351f"),
		{"coat": Color("8a5f3c"), "sash": Color("ead9ac"), "hat": "band", "hat_tone": Color("d8321e")}, "soldier_dai", 10]]


static func build(k: MeshKit, kind := 0) -> void:
	var variant := kind % 2
	var era: Array = ERAS[kind / 2]
	var s := Ship.new(k, ST, 0.3)
	s.hull(era[0])
	s.strake(era[1], 0.05, 0.52, -4.3, 4.2)        # the dugout, darker than the plank above it
	s.strake(era[2], 0.3, 0.52, -2.4, -0.4, 1.0)
	s.strake(era[2], 0.3, 0.52, 0.5, 2.6, -1.0)
	for z: float in [-3.3, -2.5, -1.7, -0.9, 0.4, 1.2, 2.0, 2.8]:   # the cord that sews the plank on
		for d: float in [-1.0, 1.0]:
			s.patch(era[3], s.side(z - 0.07, 0.56, d), s.side(z + 0.07, 0.56, d), s.side(z + 0.07, 0.8, d), s.side(z - 0.07, 0.8, d), Vector3(d, 0, 0), 0.05)
	s.planks(-3.3, -0.05, 0.6, Color("a87742"), Color("cfa066"))
	s.planks(0.05, 3.3, 0.6, Color("a87742"), Color("cfa066"))
	s.flush()
	k.tone = Color("6a4a32")
	for z: float in [-2.6, 0.45, 1.95, 3.05]:   # thwarts
		k.box(Vector3(s.rib(z)[1] * 2.0 + 0.1, 0.1, 0.28), Vector3(0, s.rib(z)[2] - 0.02, z))
	k.tone = era[3] if variant == 0 else era[4]   # cord wound round the stem, red cloth at the stern
	for i in 2:
		k.box(Vector3(0.44 + 0.2 * i, 0.5, 0.1), Vector3(0, 1.12 - 0.12 * i, -4.1 + 0.28 * i))
	k.tone = Color("6a4a32")
	k.cylinder(0.06, 1.7, Vector3(0, 1.1, 4.15), 4)
	k.part(MeshKit.P_FLAG)
	k.tone = era[6]
	k.cloth(Vector3(0, 2.75, 4.18), Vector3(0.15, -0.15, 1.2), Vector3(0, -0.42, 0), 3, 1)
	k.part(MeshKit.P_BODY)
	# a bundle of spears and a wooden shield against the side
	k.tone = Color("d8b56a")
	for i in 2:
		k.beam(Vector3(-0.5 + 0.14 * i, 0.5, 0.1), Vector3(-0.42 + 0.14 * i, 0.72, 3.6), 0.08, 0.08)
	k.tone = era[5]
	k.box(Vector3(0.12, 0.62, 0.95), s.gun(-2.0, 1.0, 0.1, -0.08), 0.0, s.turn(-2.0, 1.0))
	k.box(Vector3(0.12, 0.62, 0.95), s.gun(-2.0, -1.0, 0.1, -0.08), 0.0, s.turn(-2.0, -1.0))
	for i in 2:
		if kind < 2:
			k.place(Soldier.build.bind([0, 4][i]), Vector3(0.0, 0.34, 1.2 + 1.5 * i), CREW, 0, 0.1 * i)
		else:
			k.soft = 0.8
			k.place(Nature.man.bind(era[7]), Vector3(0.0, 0.34, 1.2 + 1.5 * i), CREW, 0, 0.1 * i)
			k.soft = 0.0
		for d: float in [-1.0, 1.0]:
			oar(k, s.gun(0.6 + 1.5 * i, d, 0.04), d, 2.0, 0.1 * i)
	if kind == 1:
		k.place(Soldier.build.bind(2), HERO_AT, CREW)
	elif variant == 1:
		k.place((load("res://src/view3d/models/%s.gd" % era[8]) as GDScript).build.bind(int(era[9])), HERO_AT, CREW)
	match kind / 2:
		1: _bird(k)
		3: _wings(k)
		4: _cover(k, s)


## The head of a water bird at the bow, its feathers at the stern.
static func _bird(k: MeshKit) -> void:
	k.tone = Color("c08a4a")
	Nature.fin(k, Vector3(0, 1.0, -4.0), Vector3(0, 2.25, -4.95), 0.75, 0.3)
	k.tone = Color("a4472f")
	Nature.spindle(k, Vector3(0, 2.3, -4.6), Vector3(0, 1.8, -5.65), 0.42, 0.0, 0.2)
	k.tone = Color("f4ead0")
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(0.06, 0.2, 0.2), Vector3(0.17 * d, 2.1, -4.72))
	for i in 3:
		k.tone = [Color("a4472f"), Color("e6d2a5"), Color("a4472f")][i]
		Nature.fin(k, Vector3(0, 1.0, 4.0), Vector3(0, 2.5 - 0.55 * i, 4.5 + 0.35 * i), 0.5, 0.12)


## "The stern is like the wings of a mandarin duck, lifted on both sides."
static func _wings(k: MeshKit) -> void:
	for d: float in [-1.0, 1.0]:
		for i in 2:
			k.tone = Color("b8321f") if i == 0 else Color("d9a12b")
			# one broad vane a side, its upper edge a second colour: thin ones looked like a bundle of sticks
			var a := Vector3(0.3 * d, 0.85 + 0.5 * i, 3.2 + 0.1 * i)
			var b := Vector3(1.15 * d, 1.75 + 0.72 * i, 5.0 - 0.1 * i)
			k.beam(a, b, 0.95 - 0.5 * i, 0.12, Vector3(-d, 0.45, 0.0))


## Cut reeds stuck along both sides, for an ambush.
static func _cover(k: MeshKit, s: Ship) -> void:
	k.line = 0.6
	for i in 9:
		for d: float in [-1.0, 1.0]:
			var z := -3.1 + 0.78 * i + (0.32 if i == 4 else 0.0)
			if d > 0.0 and z > 0.2 and z < 2.6:   # clear of the oars we see
				continue
			k.tone = [Color("a39a4a"), Color("7f8a3c"), Color("b8ae5c")][i % 3]
			var g := s.gun(z, d, -0.35, -0.04)
			Nature.blade(k, g, g + Vector3(0.38 * d, 1.25 + 0.25 * sin(i * 1.7), 0.35 * sin(i * 2.0)), 0.46, 0.0)
	k.line = 1.0


## One oar out of the side of a boat: `s` -1 = left, 1 = right.
static func oar(k: MeshKit, lock: Vector3, s: float, length: float, phase := 0.0) -> void:
	k.part(MeshKit.P_OAR_L if s < 0.0 else MeshKit.P_OAR_R, lock, phase)
	k.tone = Color("b98a4e")
	var out := Vector3(s * 0.93, -0.36, 0.0)
	k.beam(lock - out * 0.5, lock + out * length, 0.09, 0.09)
	k.tone = Color("d9b273")
	k.beam(lock + out * (length - 0.6), lock + out * (length + 0.3), 0.36, 0.07)
	k.part(MeshKit.P_BODY)
