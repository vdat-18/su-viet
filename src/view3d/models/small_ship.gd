extends RefCounted
## The small war boat of the Southern Han (docs/research/938-3d.md, B3): narrow, flat, square at both ends, a low red wall
## with shields, one red banner, no sail. The most numerous model of the battle, so every triangle counts twice here.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Soldier := preload("res://src/view3d/models/soldier_han.gd")
const Boat := preload("res://src/view3d/models/light_boat.gd")
const SIZE := Vector3(2.6, 4.2, 7.6)
const TRIS := 2600   # with its crew
const VARIANTS := 8   # 0 = rammer (spears), 1 = archers' boat (bows, a hide shelter, a yellow banner); the same pair for
                      # 2-3 Liang (ep06), 4-5 Song (ep13), 6-7 Yuan (ep17): no red walls, plain flags, their own men.
                      # Inferred: the hull. No picture of a Liang or Song river boat was found; it stays as in 938.
## Wall, shields, shield 2, hide, flag, flag 2, strake; the soldiers' file and which of his variants: spear, bolder one, bow.
const ERAS := [[Color("8e1f17"), Color("d9a12b"), Color("e6d2a5"), Color("a4472f"), Color("b8321f"), Color("d9a12b"), Color("96683a"), "", 0, 0, 0],
	[Color("5b7389"), Color("27406e"), Color("dccba0"), Color("7d5630"), Color("2d5aa0"), Color("2d5aa0"), Color("a9743a"), "soldier_north", 9, 11, 10],
	[Color("8a5a30"), Color("a8402c"), Color("efe0bd"), Color("6a4a32"), Color("b83a2e"), Color("efe0bd"), Color("b98a52"), "soldier_song", 0, 2, 1],
	[Color("b58a42"), Color("1f7a6d"), Color("2f6591"), Color("55606a"), Color("1f7a6d"), Color("c8922a"), Color("a9743a"), "soldier_yuan", 0, 2, 1]]
const CREW := 1.45
const ST := [[-3.8, 0.8, 1.3, 0.6, 0.45], [-2.6, 1.1, 0.95, 0.8, -0.25], [0.0, 1.25, 0.8, 0.95, -0.45], [2.6, 1.15, 0.95, 0.8, -0.25], [3.7, 0.9, 1.35, 0.7, 0.45]]
const DARK := Color("3b2416")
const TAR := Color("57361f")


static func build(k: MeshKit, kind := 0) -> void:
	var variant := kind % 2
	var era: Array = ERAS[kind / 2]
	var s := Ship.new(k, ST, 0.35)
	s.hull(Color("8a5a32"))
	s.strake(TAR, 0.1, 0.5, -3.7, 3.6)
	s.strake(era[6], 0.62, 0.76, -3.5, 3.4)
	s.ribs([-2.7, -1.4, 0.08, 1.4, 2.7], Color("4a2f1c"))
	s.planks(-3.5, -0.05, 0.43, Color("8a6238"), Color("a67c4a"))
	s.planks(0.05, 3.45, 0.43, Color("8a6238"), Color("a67c4a"))
	var wall: Color = era[0]
	k.tone = wall
	s.rail(-3.6, 3.5, 0.15, 0.5, 0.22)
	for e: Array in [[-3.78, -1.0, 0.8, 1.35], [3.68, 1.0, 0.9, 1.4]]:   # the square ends
		k.tone = wall
		k.box(Vector3(e[2] * 2.0 + 0.2, 0.6, 0.18), Vector3(0, e[3], e[0]))
		s.patch(era[1], Vector3(-e[2] - 0.1, e[3] + 0.3, e[0] - 0.09), Vector3(e[2] + 0.1, e[3] + 0.3, e[0] - 0.09), Vector3(e[2] + 0.1, e[3] + 0.3, e[0] + 0.09), Vector3(-e[2] - 0.1, e[3] + 0.3, e[0] + 0.09), Vector3.UP, 0.02)
	for z: float in [-2.1, -0.75, 0.75, 2.1]:   # shields over the wall make the battlements
		for d: float in [-1.0, 1.0]:
			k.tone = era[1] if (absf(z) > 1.0) == (variant == 0) else era[2]
			var c := s.gun(z, d, 0.42, -0.06)
			k.box(Vector3(0.12, 0.74, 0.62), c, 0.0, s.turn(z, d))
			s.patch(wall, c + Vector3(0.06 * d, -0.2, -0.16), c + Vector3(0.06 * d, -0.2, 0.16), c + Vector3(0.06 * d, 0.2, 0.16), c + Vector3(0.06 * d, 0.2, -0.16), Vector3(d, 0, 0), 0.02)
	if variant == 1:   # a low arch of hide over the stern
		k.tone = era[3]
		k.loft([_arch(0.9), _arch(2.9)])
		for z: float in [1.15, 2.3]:
			var a := _arch(z)
			var b := _arch(z + 0.3)
			for i in range(1, 5):
				s.patch(Color("6a4a32") if kind < 4 else (era[3] as Color).lightened(0.16), a[i], a[i + 1], b[i + 1], b[i], Vector3((a[i].x + a[i + 1].x) * 0.5, 0.3, 0), 0.03)
	s.flush()
	k.tone = DARK
	k.cylinder(0.08, 4.0, Vector3(0.55, 0.5, 3.35), 4, 0.05)
	k.part(MeshKit.P_FLAG)
	k.tone = era[4 + variant]
	k.cloth(Vector3(0.55, 4.4, 3.4), Vector3(0.25, -0.05, 1.05), Vector3(0, -1.75, 0), 2, 2)
	k.part(MeshKit.P_BODY)
	for i in 3:
		for d: float in [-1.0, 1.0]:
			Boat.oar(k, s.side(-1.4 + 1.4 * i + (0.1 if i == 1 else 0.0), 0.86, d), d, 2.0, 0.1 * i)
	if kind > 1:
		_crew(k, load("res://src/view3d/models/%s.gd" % era[7]), era, variant)
		return
	k.place(Soldier.build.bind(1 if variant == 0 else 2), Vector3(0, 0.5, -2.0), CREW)
	if variant == 0:
		k.place(Soldier.build.bind(3), Vector3(0.1, 0.45, -0.4), CREW, 0, 0.3)
		k.place(Soldier.build.bind(0), Vector3(0, 0.5, 1.7), CREW)
	else:
		k.place(Soldier.build.bind(2), Vector3(0, 0.45, -0.3), CREW, 0, 0.3)


static func _crew(k: MeshKit, men: GDScript, era: Array, variant: int) -> void:
	k.place(men.build.bind(int(era[8 if variant == 0 else 10])), Vector3(0, 0.5, -2.0), CREW)
	if variant == 0:
		k.place(men.build.bind(int(era[9])), Vector3(0.1, 0.45, -0.4), CREW, 0, 0.3)
		k.place(men.build.bind(int(era[8])), Vector3(0, 0.5, 1.7), CREW)
	else:
		k.place(men.build.bind(int(era[10])), Vector3(0, 0.45, -0.3), CREW, 0, 0.3)


static func _arch(z: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-1.0, 0.8, z), Vector3(1.0, 0.8, z), Vector3(1.0, 1.55, z), Vector3(0.55, 2.1, z), Vector3(-0.55, 2.1, z), Vector3(-1.0, 1.55, z)])
