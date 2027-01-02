extends RefCounted
## The great war ship of the Southern Han (docs/research/938-3d.md, B1): flat-bottomed, square at both ends, a red wall with
## battlements, upright board shields, a raised fighting deck, one mast with a sail of matting, a long steering oar. No round
## shields along the side and no striped sail: together they make a Viking ship of it. Variant 1 is the
## flagship (B2): longer, two storeys at the stern with the commander on top, a great drum and standing banners.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Soldier := preload("res://src/view3d/models/soldier_han.gd")
const Officer := preload("res://src/view3d/models/officer_han.gd")
const Boat := preload("res://src/view3d/models/light_boat.gd")
const Drum := preload("res://src/view3d/models/drum_flag.gd")
const SIZE := Vector3(5.2, 11.5, 15.5)
const SIZE_FLAG := Vector3(7.0, 15.0, 22.0)
const TRIS := 9000   # with its crew
const VARIANTS := 6     # 0 = war ship, 1 = flagship; the same pair for 2-3 Liang (ep06), 4-5 Song (ep13): their colours and men.
                        # Inferred: the hull, four centuries early for Liang; no picture of theirs was found.
const CREW := 1.45
const BOSS_AT := Vector3(0.0, 5.0, 4.9)   # flagship: where the commander (boss.gd) stands
const ST := [[-7.6, 1.95, 2.6, 1.6, 0.9], [-6.0, 2.3, 2.15, 1.85, -0.3], [-3.0, 2.4, 1.85, 2.0, -0.8], [0.0, 2.45, 1.8, 2.05, -0.9],
	[3.2, 2.4, 1.9, 2.0, -0.8], [6.0, 2.3, 2.3, 1.85, -0.3], [7.5, 2.0, 2.85, 1.65, 0.9]]

const WOOD := Color("8a5a32")
const DARK := Color("3b2416")
const TAR := Color("57361f")
const PALE := Color("a9743a")
static var RED := Color("8e1f17")
static var GOLD := Color("d9a12b")
static var BRIGHT := Color("b8321f")
const STRAW := Color("e6d2a5")
const WEAVE := Color("d9bf89")      # close to STRAW: a weave, not a chessboard
const OCHRE := Color("d69b45")      # the flagship's matting, with a border of cloth above and below
const ROPE := Color("c9ae7c")
static var TRIM := Color("c8922a")     # thin gold lines
static var TRIM_DARK := Color("a8761a")
static var ROOM := Color("a3281a")
## What build() puts into the six above: 938, Liang (indigo and bronze), Song (bare wood, brick red, cream).
const ERAS := [[Color("8e1f17"), Color("d9a12b"), Color("b8321f"), Color("c8922a"), Color("a8761a"), Color("a3281a")],
	[Color("3d5573"), Color("c0904a"), Color("2d5aa0"), Color("b98a52"), Color("8a6238"), Color("5b7389")],
	[Color("8a5430"), Color("e6d2a5"), Color("b83a2e"), Color("dcc08a"), Color("b98a52"), Color("9a5a34")]]


static func build(k: MeshKit, kind := 0) -> void:
	_dye(ERAS[kind / 2])
	_ship(k, kind % 2 == 1, kind / 2)
	_dye(ERAS[0])


static func _dye(c: Array) -> void:
	RED = c[0]
	GOLD = c[1]
	BRIGHT = c[2]
	TRIM = c[3]
	TRIM_DARK = c[4]
	ROOM = c[5]


## The crew's places, filled with the soldiers of that army.
static func _man(era: int, which: int) -> Callable:
	match era:
		1: return (load("res://src/view3d/models/soldier_north.gd") as GDScript).build.bind([9, 9, 10, 11][which])
		2: return (load("res://src/view3d/models/soldier_song.gd") as GDScript).build.bind([0, 0, 1, 2][which])
	return Soldier.build.bind(which)


static func _ship(k: MeshKit, f: bool, era: int) -> void:
	var was := k.xf
	if f:
		k.xf = was * Transform3D(Basis.from_scale(Vector3(1.3, 1.2, 1.42)), Vector3.ZERO)
	var s := Ship.new(k, ST, 0.55)
	_hull(k, s, f)
	_wall(k, s, f)
	if not f:
		_castle(k, s)
	_rig(k, s, f)
	for i in 5:
		for d: float in [-1.0, 1.0]:
			var z: float = [-4.5, -2.7, -0.9, 0.9, 2.7][i]
			Boat.oar(k, s.side(z, 0.72, d), d, 3.0, 0.07 * i)
	k.xf = was
	if f:
		_tower(k)
	var up := 1.2 if f else 1.0
	var far := 1.42 if f else 1.0
	for p: Array in [[-1.0, 1.35, -5.4, 2, 0], [1.1, 1.35, -5.0, 2, 7], [-1.45, 1.3, -3.2, 1, 1], [1.45, 1.3, -3.2, 3, 6]]:
		k.place(_man(era, int(p[3])), Vector3(p[0] * (1.3 if f else 1.0), p[1] * up, p[2] * far), CREW, int(p[4]), 0.13 * int(p[4]))
	if f:
		k.place(Drum.build.bind(0), Vector3(0, 2.6, -9.2), 1.25)
		for d: float in [-1.0, 1.0]:
			k.place(_man(era, 1), Vector3(2.2 * d, 1.6, 1.2), CREW, 2 if d < 0.0 else 6, 0.3)
	else:
		k.place(_man(era, 2), Vector3(-0.75, 3.02, 1.0), CREW, 1, 0.5)
		k.place(Officer.build.bind(0) if era == 0 else _man(era, 3), Vector3(0.7, 3.02, 2.1), CREW)


static func _hull(k: MeshKit, s: Ship, f: bool) -> void:
	s.hull(Color("7d4e2c") if f else WOOD)
	s.strake(TAR, 0.0, 0.45, -7.5, 7.4)            # tar up to the water line and a little over it
	s.strake(Color("b07a42"), 0.62, 0.72, -7.2, 7.1)   # one lighter strake
	s.strake(PALE, 0.5, 0.6, -5.2, -3.6, 1.0)       # boards that were mended
	s.strake(PALE, 0.5, 0.6, 1.0, 2.4, -1.0)
	s.strake(Color("7d5630"), 0.74, 0.86, 3.6, 5.6)
	s.strake(Color("4a2f1c"), 0.74, 0.86, -6.0, -4.2)
	s.ribs([-6.6, -5.4, -3.6, -1.8, 0.1, 1.8, 3.6, 4.8, 6.0], Color("4a2f1c"))
	s.planks(-7.3, -0.05, 0.55, Color("8a6238"), Color("a67c4a"))
	s.planks(0.05, 7.2, 0.55, Color("8a6238"), Color("a67c4a"))
	k.tone = DARK   # a heavy wale just under the wall
	s.rail(-7.4, 7.3, 0.22, 0.24, -0.12, -0.06)
	for z: float in [-4.5, -2.7, -0.9, 0.9, 2.7]:   # oar ports
		for d: float in [-1.0, 1.0]:
			s.patch(Color("1f130d"), s.side(z - 0.28, 0.64, d), s.side(z + 0.28, 0.64, d), s.side(z + 0.28, 0.84, d), s.side(z - 0.28, 0.84, d), Vector3(d, 0, 0), 0.06)
	# the square ends: cross planks, a gold beam
	for e: Array in [[-7.6, -1.0, 1.95, 2.6, 1.6, 0.9], [7.5, 1.0, 2.0, 2.85, 1.65, 0.9]]:
		var z: float = e[0]
		var n: float = e[1]
		k.tone = RED if not f else BRIGHT
		k.box(Vector3(e[2] * 2.0 + 0.25, 1.15, 0.24), Vector3(0, e[3] + 0.1, z + 0.05 * n))
		k.tone = GOLD if f else TRIM_DARK
		k.box(Vector3(e[2] * 2.0 + 0.5, 0.2, 0.34), Vector3(0, e[3] + 0.75, z + 0.05 * n))
		for i in 2:
			var y: float = lerpf(e[5], e[3], 0.22 + 0.3 * i)
			var w: float = lerpf(e[4], e[2], 0.3 + 0.25 * i)
			s.patch(DARK if i == 0 else Color("8a5c30"), Vector3(-w, y - 0.15, z), Vector3(w, y - 0.15, z), Vector3(w, y + 0.12, z), Vector3(-w, y + 0.12, z), Vector3(0, 0, n), 0.04)
	s.flush()


## The chest-high wall with battlements: every other tooth carries a shield, and there is a slit between for the crossbows.
static func _wall(k: MeshKit, s: Ship, f: bool) -> void:
	k.tone = BRIGHT if f else RED
	s.rail(-6.6, 6.5, 0.2, 0.72, 0.36)
	k.tone = GOLD if f else TRIM_DARK
	var i := 0
	for z: float in [-5.8, -4.1, -2.4, -0.8, 0.8, 2.4, 4.1, 5.7]:
		for d: float in [-1.0, 1.0]:
			k.tone = BRIGHT if f else RED
			k.box(Vector3(0.24, 0.72, 0.95), s.gun(z, d, 1.06), 0.0, s.turn(z, d))
			# the cap of the tooth
			var a := s.gun(z - 0.5, d, 1.43)
			var b := s.gun(z + 0.5, d, 1.43)
			var w := Vector3(0.18, 0, 0)
			s.patch(GOLD if f else TRIM, a - w, a + w, b + w, b - w, Vector3.UP, 0.02)
			if i % 2 == 1:
				k.tone = GOLD if (i % 4 == 1) != f else STRAW
				var b2 := s.gun(z, d, 0.6, -0.08)
				k.box(Vector3(0.13, 1.16, 0.78), b2, 0.0, s.turn(z, d))
				s.patch(RED, b2 + Vector3(0.065 * d, -0.4, -0.23), b2 + Vector3(0.065 * d, -0.4, 0.23), b2 + Vector3(0.065 * d, 0.4, 0.23), b2 + Vector3(0.065 * d, 0.4, -0.23), Vector3(d, 0, 0), 0.02)
			else:
				var c := s.gun(z, d, 0.5, -0.05)
				s.patch(Color("1f130d"), c + Vector3(0, -0.25, -0.1), c + Vector3(0, -0.25, 0.1), c + Vector3(0, 0.22, 0.1), c + Vector3(0, 0.22, -0.1), Vector3(d, 0, 0), 0.03)
		i += 1
	# a pale line along the foot of the wall
	for a: Array in s.pieces(-6.6, 6.5):
		for d: float in [-1.0, 1.0]:
			s.patch(GOLD if f else TRIM, s.gun(a[0], d, 0.02, -0.055), s.gun(a[1], d, 0.02, -0.055), s.gun(a[1], d, 0.13, -0.055), s.gun(a[0], d, 0.13, -0.055), Vector3(d, 0, 0), 0.02)
	s.flush()


## The fighting deck set back from the walls, with a wall of its own, and the low cabin behind it.
static func _castle(k: MeshKit, s: Ship) -> void:
	k.tone = Color("7a5230")
	k.box(Vector3(3.1, 1.6, 3.3), Vector3(0, 2.15, 1.75))
	for i in 5:   # boards
		var z := 0.2 + 0.66 * i
		s.patch(Color("b98a52") if i % 2 == 0 else Color("9c6f3e"), Vector3(-1.5, 2.95, z), Vector3(1.5, 2.95, z), Vector3(1.5, 2.95, z + 0.6), Vector3(-1.5, 2.95, z + 0.6), Vector3.UP, 0.03)
	for d: float in [-1.0, 1.0]:
		k.tone = RED
		k.box(Vector3(0.16, 0.5, 3.3), Vector3(1.5 * d, 3.2, 1.75))
		for i in 3:
			k.box(Vector3(0.18, 0.36, 0.55), Vector3(1.5 * d, 3.6, 0.45 + 1.25 * i))
			s.patch(TRIM, Vector3(1.5 * d - 0.09, 3.78, 0.17 + 1.25 * i), Vector3(1.5 * d + 0.09, 3.78, 0.17 + 1.25 * i), Vector3(1.5 * d + 0.09, 3.78, 0.73 + 1.25 * i), Vector3(1.5 * d - 0.09, 3.78, 0.73 + 1.25 * i), Vector3.UP, 0.02)
	for d: float in [-1.0, 1.0]:   # doors and posts under the deck
		for i in 3:
			s.patch(Color("2b1d14"), Vector3(1.55 * d, 1.4, 0.35 + 1.05 * i), Vector3(1.55 * d, 1.4, 1.0 + 1.05 * i), Vector3(1.55 * d, 2.6, 1.0 + 1.05 * i), Vector3(1.55 * d, 2.6, 0.35 + 1.05 * i), Vector3(d, 0, 0))
	# cabin: plank walls, a hide roof with a shallow slope
	k.tone = Color("7a5230")
	k.box(Vector3(3.0, 1.9, 2.5), Vector3(0, 2.7, 5.2))
	for d: float in [-1.0, 1.0]:
		s.patch(Color("1f130d"), Vector3(1.5 * d, 2.7, 4.7), Vector3(1.5 * d, 2.7, 5.7), Vector3(1.5 * d, 3.25, 5.7), Vector3(1.5 * d, 3.25, 4.7), Vector3(d, 0, 0))
	k.tone = Color("4a2f1c")
	k.loft([_roof(3.7, 1.95, 3.6, 0.6), _roof(6.75, 1.95, 3.6, 0.6)])
	for i in 3:
		var z := 4.1 + 0.95 * i
		for d: float in [-1.0, 1.0]:
			s.patch(Color("7d5630"), Vector3(0, 4.39, z), Vector3(0, 4.39, z + 0.5), Vector3(1.75 * d, 3.83, z + 0.5), Vector3(1.75 * d, 3.83, z), Vector3.UP, 0.02)
	s.flush()
	k.tone = BRIGHT   # ridge and eaves
	k.beam(Vector3(0, 4.42, 3.62), Vector3(0, 4.42, 6.83), 0.26, 0.16)
	for d: float in [-1.0, 1.0]:
		s.patch(TRIM, Vector3(1.96 * d, 3.6, 3.7), Vector3(1.96 * d, 3.6, 6.75), Vector3(1.9 * d, 3.8, 6.75), Vector3(1.9 * d, 3.8, 3.7), Vector3(d, 0.3, 0))
	s.flush()
	_pennon(k, Vector3(-1.6, 3.2, 7.2), 4.2, BRIGHT, GOLD, 0.0)
	_pennon(k, Vector3(1.6, 3.2, 7.2), 4.2, BRIGHT, GOLD, 0.4)


## Two storeys: a red hall with gold posts, its roof is the commander's deck; behind him a small upper room and a canopy.
static func _tower(k: MeshKit) -> void:
	var s := Ship.new(k, ST, 0.0)
	k.tone = BRIGHT
	k.box(Vector3(4.6, 2.9, 6.6), Vector3(0, 3.2, 6.1))
	k.tone = GOLD
	for d: float in [-1.0, 1.0]:
		for i in 4:
			k.box(Vector3(0.28, 2.7, 0.28), Vector3(2.35 * d, 3.3, 3.0 + 2.07 * i))
		for i in 3:
			var z := 4.03 + 2.07 * i
			s.patch(Color("2b1d14"), Vector3(2.3 * d, 3.5, z - 0.6), Vector3(2.3 * d, 3.5, z + 0.6), Vector3(2.3 * d, 4.25, z + 0.6), Vector3(2.3 * d, 4.25, z - 0.6), Vector3(d, 0, 0), 0.03)
			s.patch(GOLD, Vector3(2.3 * d, 3.5, z - 0.07), Vector3(2.3 * d, 3.5, z + 0.07), Vector3(2.3 * d, 4.25, z + 0.07), Vector3(2.3 * d, 4.25, z - 0.07), Vector3(d, 0, 0), 0.05)
	k.tone = DARK   # the eave, and the deck on it
	k.box(Vector3(5.6, 0.3, 7.5), Vector3(0, 4.8, 6.1))
	for i in 6:
		var z := 2.6 + 1.15 * i
		s.patch(Color("b98a52") if i % 2 == 0 else Color("9c6f3e"), Vector3(-2.4, 4.95, z), Vector3(2.4, 4.95, z), Vector3(2.4, 4.95, z + 1.05), Vector3(-2.4, 4.95, z + 1.05), Vector3.UP, 0.03)
	for d: float in [-1.0, 1.0]:   # a low rail of its own
		k.tone = BRIGHT
		k.box(Vector3(0.18, 0.55, 4.6), Vector3(2.6 * d, 5.2, 4.8))
		k.tone = GOLD
		for i in 4:
			k.box(Vector3(0.24, 0.4, 0.7), Vector3(2.6 * d, 5.65, 2.9 + 1.3 * i))
	k.tone = ROOM   # the upper room
	k.box(Vector3(3.6, 2.1, 2.4), Vector3(0, 6.0, 8.3))
	for d: float in [-1.0, 1.0]:
		s.patch(Color("2b1d14"), Vector3(1.8 * d, 5.9, 7.7), Vector3(1.8 * d, 5.9, 8.9), Vector3(1.8 * d, 6.6, 8.9), Vector3(1.8 * d, 6.6, 7.7), Vector3(d, 0, 0), 0.03)
	s.patch(Color("2b1d14"), Vector3(-0.6, 5.0, 7.1), Vector3(0.6, 5.0, 7.1), Vector3(0.6, 6.6, 7.1), Vector3(-0.6, 6.6, 7.1), Vector3.FORWARD, 0.03)
	k.tone = DARK
	k.loft([_roof(6.6, 2.4, 7.05, 0.75), _roof(10.0, 2.4, 7.05, 0.75)])
	k.tone = GOLD
	k.beam(Vector3(0, 7.98, 6.5), Vector3(0, 7.98, 10.1), 0.24, 0.2)
	for i in 3:
		for d: float in [-1.0, 1.0]:
			var z := 7.0 + 1.0 * i
			s.patch(Color("6a4a32"), Vector3(0, 7.99, z), Vector3(0, 7.99, z + 0.5), Vector3(2.16 * d, 7.3, z + 0.5), Vector3(2.16 * d, 7.3, z), Vector3.UP, 0.02)
	s.flush()
	_pennon(k, Vector3(-2.5, 4.9, 9.3), 6.6, BRIGHT, GOLD, 0.0, 1.5)
	_pennon(k, Vector3(2.5, 4.9, 9.3), 6.6, BRIGHT, GOLD, 0.4, 1.5)
	_pennon(k, Vector3(-2.5, 3.0, -7.4), 4.6, GOLD, RED, 0.2, 1.2)
	_pennon(k, Vector3(2.5, 3.0, -7.4), 4.6, GOLD, RED, 0.6, 1.2)


## One mast with the sail of matting on a yard, braced round so that it is seen from the side too; ropes; the steering oar.
static func _rig(k: MeshKit, _s: Ship, f: bool) -> void:
	var mast := Vector3(0, 1.3, -1.7)
	var head := Vector3(0, 9.9, -1.7)
	var across := Vector3(2.75, 0, 0)   # square across; the shader braces it round
	var top := Vector3(0, 9.3, -2.0)
	k.part(MeshKit.P_FLAG, head)   # stiff, but it falls when the ship breaks
	k.tone = Color("7a5230")
	k.cylinder(0.24, 8.6, mast, 6, 0.13)
	k.line = 0.45
	k.tone = ROPE
	for to: Vector3 in [Vector3(0, 3.2, -7.4), Vector3(-2.3, 2.5, 1.0), Vector3(2.3, 2.5, 1.0), Vector3(0, 4.3, 6.6)]:
		k.tube(PackedVector3Array([head - Vector3(0, 0.4, 0), to]), 0.045, -1.0, 3)
	k.line = 1.0
	k.tone = BRIGHT   # a streamer at the masthead
	k.cloth(head + Vector3(0.05, 0.1, 0), Vector3(0.7, -0.1, 2.3) * (1.0 if not f else 1.35), Vector3(0, -0.45, 0), 3, 1)
	k.part(MeshKit.P_SAIL, head)
	var mat := Ship.new(k, ST, 0.0)
	mat.mat(top, across, 5.7, 0.95, OCHRE if f else STRAW, OCHRE.lightened(0.07) if f else WEAVE, BRIGHT, 0.12, 6, 9, [0, 8] if f else [])
	k.tone = Color("7a5230")
	var y := across.normalized() * 0.25
	k.beam(top - across - y, top + across + y, 0.17, 0.17)
	k.beam(top - across * 1.06 - y + Vector3.DOWN * 5.7, top + across * 1.06 + y + Vector3.DOWN * 5.7, 0.15, 0.15)
	k.line = 0.6
	for v: float in [0.333, 0.667]:   # two battens of split bamboo, bent with the sheet
		for b: float in [0.0, 0.5]:
			k.beam(Ship.on_mat(top, across, 5.7, 1.1, b, v), Ship.on_mat(top, across, 5.7, 1.1, b + 0.5, v), 0.1, 0.1)
	k.line = 1.0
	k.part(MeshKit.P_BODY)
	k.tone = Color("7a5230")   # the steering oar over the stern
	k.beam(Vector3(0.9, 4.0, 5.9) if not f else Vector3(0.9, 3.1, 7.2), Vector3(1.3, -0.2, 9.0), 0.16, 0.16)
	k.tone = PALE
	k.beam(Vector3(1.2, 0.9, 8.25), Vector3(1.34, -0.6, 9.3), 0.12, 0.5, Vector3.UP)


## A tall narrow banner on its own pole: cloth, a gold edge, no writing.
static func _pennon(k: MeshKit, at: Vector3, h: float, tone: Color, edge: Color, phase: float, wide := 1.0) -> void:
	k.tone = DARK
	k.cylinder(0.08, h, at, 4, 0.05)
	k.part(MeshKit.P_FLAG, Vector3.ZERO, phase)
	k.tone = tone
	var w := Vector3(0.25, 0, 0.95) * wide
	k.cloth(at + Vector3(0.04, h - 0.15, 0.04), w, Vector3(0, -h * 0.56, 0), 2, 2)
	k.line = 0.0
	k.tone = edge
	k.cloth(at + Vector3(0.04, h - 0.15, 0.04) + w * 1.0, w * 0.16, Vector3(0, -h * 0.56, 0), 1, 1, Callable(), 1.0)
	k.line = 1.0
	k.part(MeshKit.P_BODY)


static func _roof(z: float, w: float, y: float, rise := 0.95) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-w, y, z), Vector3(w, y, z), Vector3(w * 0.96, y + 0.18, z), Vector3(0, y + 0.18 + rise, z), Vector3(-w * 0.96, y + 0.18, z)])
