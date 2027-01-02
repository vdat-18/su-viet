extends RefCounted
## Three ships that carry no war. 0: a trader of the southern seas at a Cham port (ep04b). 1: the fish-ended boat of Funan
## (ep04c). 2: the royal boat of the move to Thang Long, 1010 (ep14): empty deck under the parasol, nobody plays the king.
## Inferred: 0 from the lashed-plank boats of the region and the ships carved at Borobudur (masts of several legs, a canted
## sail, two side rudders; the outrigger is left out). 1 from a Chinese report: 8-9 fathoms long, 6-7 feet wide, "bow and
## stern like a fish", paddled and poled. 2 is invented within the sheet: wood, a shingled roof, yellow parasol, book chests.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(4.0, 10.0, 15.0)
const SIZES := [Vector3(4.0, 10.0, 13.6), Vector3(2.0, 2.6, 16.6), Vector3(3.2, 6.0, 14.4)]
const TRIS := 1500
const VARIANTS := 3   # 0 = southern trader, 1 = Funan boat, 2 = royal boat
const CORD := Color("e6d2a5")
const DARK := Color("3b2416")
const TAR := Color("57361f")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0: _trader(k)
		1: _funan(k)
		2: _royal(k)


static func _trader(k: MeshKit) -> void:
	var s := Ship.new(k, [[-6.8, 0.2, 3.3, 0.08, 1.9], [-5.2, 1.1, 2.3, 0.45, 0.1], [-2.8, 1.75, 1.7, 0.8, -0.75], [0.0, 1.95, 1.5, 0.95, -0.95], [2.8, 1.8, 1.75, 0.8, -0.75], [5.2, 1.2, 2.4, 0.5, 0.1], [6.6, 0.35, 3.4, 0.1, 1.9]], 0.5)
	s.hull(Color("8a5a30"))
	s.strake(TAR, 0.05, 0.42, -6.3, 6.2)
	s.strake(Color("b07a42"), 0.56, 0.74, -6.6, 6.4)
	for i in 13:   # cord through the edges of the planks
		var z := -5.55 + 0.95 * i
		for d: float in [-1.0, 1.0]:
			s.patch(CORD, s.side(z - 0.09, 0.66, d), s.side(z + 0.09, 0.66, d), s.side(z + 0.09, 0.9, d), s.side(z - 0.09, 0.9, d), Vector3(d, 0, 0), 0.05)
	s.planks(-5.4, -0.05, 0.6, Color("b98a52"), Color("d2a468"))
	s.planks(0.05, 5.4, 0.6, Color("b98a52"), Color("d2a468"))
	for a: Array in [[1.5, 4.6]]:
		Nature.mat_roof(k, s, a[0], a[1], 1.35, 1.75, 1.55, Color("b08a50"), Color("8a6a38"), 2)
	s.patch(Color("2b1d14"), Vector3(-1.1, 1.8, 1.5), Vector3(1.1, 1.8, 1.5), Vector3(0.65, 3.1, 1.5), Vector3(-0.65, 3.1, 1.5), Vector3.FORWARD, 0.04)
	s.flush()
	k.tone = Color("a9743a")
	s.rail(-6.2, 6.1, 0.2, 0.18, 0.05)
	# the cargo in the open hold: jars, bundles of eaglewood, tusks
	for p: Array in [[-0.8, -3.6], [0.1, -3.9], [0.8, -3.3]]:
		k.tone = Color("9a4f2e")
		k.lathe(PackedVector2Array([Vector2(0.22, 0.0), Vector2(0.42, 0.45), Vector2(0.2, 0.85)]), 6, Vector3(p[0], 1.3, p[1]))
	k.tone = Color("6b4a22")
	for i in 3:
		k.beam(Vector3(-0.9 + 0.5 * i, 1.45, -2.6), Vector3(-0.8 + 0.5 * i, 1.5, -0.9), 0.36, 0.36)
	k.tone = Color("f1e4bc")
	for d: float in [0.0, 0.45]:
		k.tube(PackedVector3Array([Vector3(0.9 + d * 0.5, 1.4, -2.5), Vector3(1.15 + d * 0.5, 1.6, -1.8), Vector3(0.9 + d * 0.5, 2.1, -1.2)]), 0.15, 0.03, 4)
	# three legs to the mast, a long canted sail
	var head := Vector3(0, 8.6, -0.9)
	k.part(MeshKit.P_FLAG, head)
	k.tone = Color("7a5230")
	for foot: Vector3 in [Vector3(-1.1, 1.3, -0.4), Vector3(1.1, 1.3, -0.4), Vector3(0, 1.3, -2.9)]:
		k.beam(foot, head, 0.2, 0.2)
	k.line = 0.45
	k.tone = CORD
	for to: Vector3 in [Vector3(0, 3.3, -6.4), Vector3(0, 3.5, 6.3)]:
		k.tube(PackedVector3Array([head, to]), 0.045, -1.0, 3)
	k.line = 1.0
	k.part(MeshKit.P_SAIL, head)
	var was := k.xf
	k.xf = was * Transform3D(Basis(Vector3.BACK, 0.42), head + Vector3(0, -0.2, -0.35))
	s.mat(Vector3(0.6, 0.9, 0), Vector3(3.1, 0, 0), 4.3, 0.8, Color("e6d2a5"), Color("cfae72"), Color("b8562f"), 0.12, 4, 5, [0])
	k.tone = Color("7a5230")
	k.beam(Vector3(-2.8, 1.0, 0), Vector3(4.0, 1.0, 0), 0.2, 0.2)
	k.beam(Vector3(-2.9, -3.4, 0), Vector3(4.1, -3.4, 0), 0.18, 0.18)
	k.xf = was
	k.part(MeshKit.P_BODY)
	for d: float in [-1.0, 1.0]:   # a steering oar on each quarter
		k.tone = Color("7a5230")
		k.beam(Vector3(1.0 * d, 3.5, 5.0), Vector3(1.75 * d, 0.2, 5.9), 0.14, 0.14)
		k.beam(Vector3(1.62 * d, 0.9, 5.75), Vector3(1.9 * d, -0.7, 6.15), 0.5, 0.12, Vector3.RIGHT)
	var hand := {"skin": Color("cf9460"), "coat": Color("b87a44"), "legs": Color("f0e2bd"), "sash": Color("b8562f"), "hat": "band", "hat_tone": Color("f0e2bd")}
	var two := hand.duplicate()
	two.merge({"coat": Color("3f6b78"), "hat_tone": Color("b8562f"), "held": "pole"}, true)
	k.soft = 0.8
	Nature.crew(k, [[0.0, 1.5, 5.4, 0, hand], [0.3, 1.45, -4.9, 1, two]], 1.35)
	k.soft = 0.0


static func _funan(k: MeshKit) -> void:
	var s := Ship.new(k, [[-7.0, 0.3, 1.5, 0.12, 0.55], [-5.0, 0.72, 0.85, 0.4, -0.1], [-2.2, 0.92, 0.62, 0.55, -0.3], [2.2, 0.92, 0.62, 0.55, -0.3], [5.0, 0.72, 0.85, 0.4, -0.1], [7.0, 0.3, 1.5, 0.12, 0.55]], 0.32)
	s.hull(Color("9a5f34"))
	s.strake(Color("5e3217"), 0.05, 0.45, -6.8, 6.8)
	s.strake(Color("d9a84a"), 0.62, 0.8, -6.8, 6.8)
	for i in 12:   # scales along the side
		var z := -5.4 + 0.98 * i
		for d: float in [-1.0, 1.0]:
			s.patch(Color("8e2f1c"), s.side(z, 0.62, d), s.side(z + 0.45, 0.62, d), s.side(z + 0.3, 0.95, d), s.side(z + 0.15, 0.95, d), Vector3(d, 0, 0), 0.055)
	s.planks(-5.2, -0.05, 0.6, Color("b98a52"), Color("d2a468"))
	s.planks(0.05, 5.2, 0.6, Color("b98a52"), Color("d2a468"))
	# the head of a fish, mouth a little open
	k.tone = Color("9a5f34")
	k.loft([_oval(-6.5, 0.46, 1.1, 0.6), _oval(-7.6, 0.66, 1.75, 0.8), _oval(-9.0, 0.24, 2.6, 0.24)])
	k.tone = Color("d9a84a")
	k.beam(Vector3(0, 1.0, -7.3), Vector3(0, 1.75, -8.9), 0.44, 0.2)
	for d: float in [-1.0, 1.0]:
		k.tone = Color("f4ead0")
		k.ball(0.28, Vector3(0.52 * d, 2.1, -7.8), 6, 3)
		s.patch(Color("2b1d14"), Vector3(0.74 * d, 1.97, -7.93), Vector3(0.74 * d, 1.97, -7.67), Vector3(0.74 * d, 2.23, -7.67), Vector3(0.74 * d, 2.23, -7.93), Vector3(d, 0, 0), 0.07)
	s.flush()
	k.tone = Color("c0552c")   # the fins are what says fish from above
	Nature.fin(k, Vector3(0, 2.1, -8.0), Vector3(0, 3.3, -6.3), 1.0, 0.16)
	for d: float in [-1.0, 1.0]:
		k.beam(Vector3(0.5 * d, 1.5, -7.1), Vector3(1.75 * d, 1.75, -6.1), 0.85, 0.1)
	# its tail, two lobes standing up behind
	k.tone = Color("9a5f34")
	k.loft([_oval(6.7, 0.36, 1.2, 0.5), _oval(7.5, 0.22, 1.8, 0.4)])
	for e: Array in [[Vector3(0, 3.9, 8.5), Color("c0552c"), 1.25], [Vector3(0, 1.5, 9.1), Color("d9a84a"), -1.1]]:
		k.tone = e[1]
		Nature.fin(k, Vector3(0, 1.6, 7.0), e[0], e[2], 0.2)
	var paddler := {"skin": Color("cf9460"), "legs": Color("b87a44"), "sash": Color("f0e2bd"), "hat": "bare"}
	k.soft = 0.8
	Nature.rowers(k, s, [-3.4, -0.6, 2.4], paddler, 0.35, 1.5)
	k.soft = 0.0
	paddler["held"] = "pole"
	k.soft = 0.8
	Nature.crew(k, [[0, 0.5, 5.3, 0, paddler]], 1.35)
	k.soft = 0.0


static func _oval(z: float, w: float, y: float, h: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-w * 0.6, y - h * 0.8, z), Vector3(w * 0.6, y - h * 0.8, z), Vector3(w, y, z), Vector3(w * 0.5, y + h, z), Vector3(-w * 0.5, y + h, z), Vector3(-w, y, z)])


static func _royal(k: MeshKit) -> void:
	var s := Ship.new(k, [[-7.1, 0.45, 2.3, 0.2, 1.2], [-5.4, 1.15, 1.5, 0.6, -0.1], [-2.8, 1.55, 1.1, 0.95, -0.5], [0.0, 1.65, 1.0, 1.05, -0.6], [2.8, 1.55, 1.15, 0.95, -0.5], [5.4, 1.2, 1.7, 0.65, -0.1], [7.0, 0.65, 2.7, 0.3, 1.2]], 0.4)
	s.hull(Color("8e2f1c"))
	s.strake(TAR, 0.0, 0.42, -6.8, 6.8)
	s.strake(Color("d9a12b"), 0.8, 0.96, -6.9, 6.8)
	s.strake(Color("c99a5b"), 0.5, 0.56, -6.8, 6.7)
	s.planks(-6.0, -0.05, 0.6, Color("b98a52"), Color("d2a468"))
	s.planks(0.05, 6.2, 0.6, Color("b98a52"), Color("d2a468"))
	# a low pavilion aft of the middle: posts, a wide shingled roof with its corners barely lifted
	k.tone = Color("a4472f")
	for d: float in [-1.0, 1.0]:
		for z: float in [0.7, 2.3, 3.9]:
			k.box(Vector3(0.18, 2.1, 0.18), Vector3(1.15 * d, 1.75, z))
	k.box(Vector3(2.5, 0.6, 3.5), Vector3(0, 1.0, 2.3))
	k.tone = Color("6b4a34")
	k.loft([_roof(0.15, 0.06), _roof(0.9, 0.0), _roof(3.7, 0.0), _roof(4.45, 0.06)])
	for i in 4:
		var z := 0.55 + 0.98 * i
		for d: float in [-1.0, 1.0]:
			s.patch(Color("8f6a48"), Vector3(0.1 * d, 3.78, z), Vector3(0.1 * d, 3.78, z + 0.5), Vector3(1.85 * d, 2.98, z + 0.5), Vector3(1.85 * d, 2.98, z), Vector3.UP, 0.03)
	s.flush()
	k.tone = Color("d9a12b")
	k.beam(Vector3(0, 3.85, 0.1), Vector3(0, 3.85, 4.5), 0.26, 0.2)
	Nature.parasol(k, Vector3(0, 1.0, -1.6), 4.0, 1.35, Color("e0b040"), Color("b8321f"), 2)
	# chests of books on the foredeck
	for p: Array in [[-0.55, 0.95, -3.4], [0.6, 0.95, -3.2], [0.0, 0.95, -4.3]]:
		k.tone = Color("7a3a20")
		k.box(Vector3(0.95, 0.6, 0.7), Vector3(p[0], 1.05, p[2]))
		s.patch(Color("d9a12b"), Vector3(p[0] - 0.48, 1.36, p[2] - 0.1), Vector3(p[0] + 0.48, 1.36, p[2] - 0.1), Vector3(p[0] + 0.48, 1.36, p[2] + 0.1), Vector3(p[0] - 0.48, 1.36, p[2] + 0.1), Vector3.UP, 0.02)
	s.flush()
	Nature.pennant(k, Vector3(0.0, 2.2, 6.6), 3.6, Color("d9a12b"), 1.8, 0.7)
	var hand := {"skin": Color("dfa671"), "coat": Color("84502c"), "legs": Color("4a3626"), "hat": "band", "hat_tone": Color("b8321f")}
	k.soft = 0.8
	Nature.rowers(k, s, [-2.4, -0.6], hand, 0.55, 2.0, 0.85)
	k.soft = 0.0
	hand["held"] = "pole"
	k.soft = 0.8
	Nature.crew(k, [[0, 1.3, 5.7, 0, hand]], 1.3)
	k.soft = 0.0


static func _roof(z: float, lift: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-2.0, 2.75 + lift * 3.0, z), Vector3(2.0, 2.75 + lift * 3.0, z), Vector3(1.95, 2.95 + lift * 3.0, z), Vector3(0, 3.8, z), Vector3(-1.95, 2.95 + lift * 3.0, z)])
