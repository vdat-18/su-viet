extends RefCounted
## Sea-going ship of the Yuan fleet, 1288 (docs/research/3d-trung-dai.md, ep17).
## Inferred from the wrecks of Takashima (1281): a keel and bulkheads, 20 m and more; raked bow, high stern, two masts.
## Inferred: sails of matting on battens, mat screens along the sides. Invented: the blue-green (1f7a6d, this battle's).
## Not here on purpose: battlements, dragon head, painted eyes, guns. O Ma Nhi (general.gd) stands on BOSS_AT of variant 1.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(5.2, 12.0, 16.4)
const SIZES := [Vector3(5.2, 12.0, 16.4), Vector3(7.0, 15.5, 22.2)]
const TRIS := 2400    # with its crew
const VARIANTS := 2   # 0 = war junk, 1 = the commander's
const BOSS_AT := Vector3(0.0, 5.55, 6.9)
const ST := [[-8.0, 1.15, 3.5, 0.55, 1.9], [-6.3, 1.95, 2.7, 0.95, 0.0], [-3.2, 2.4, 2.0, 1.3, -0.9], [0.0, 2.55, 1.75, 1.45, -1.05],
	[3.2, 2.5, 2.0, 1.4, -0.9], [6.0, 2.3, 2.9, 1.2, -0.2], [8.0, 1.95, 4.0, 1.0, 1.3]]
const TEAL := Color("1f7a6d")
const WOOD := Color("94683a")
const DARK := Color("3b2416")
const TAR := Color("57361f")
const MAT := Color("c7963f")
const LOOK := {"skin": Color("d9a873"), "coat": Color("2f6591"), "legs": Color("2c2a2a"), "hem": 0.38, "sash": Color("c9892f"), "hat": "fur", "hat_tone": Color("7d5232"), "held": "spear"}


static func build(k: MeshKit, variant := 0) -> void:
	var f := variant == 1
	var was := k.xf
	if f:
		k.xf = was * Transform3D(Basis.from_scale(Vector3(1.32, 1.22, 1.35)), Vector3.ZERO)
	var s := Ship.new(k, ST, 0.5)
	_hull(k, s, f)
	_stern(k, s, f)
	var head := Nature.mast(k, Vector3(0, 1.3, -4.3), 8.9, 0.2, [Vector3(0, 3.5, -7.7), Vector3(-2.2, 2.3, -3.2), Vector3(2.2, 2.3, -3.2)])
	Nature.battened(k, head, 1.95, 4.9, 0.4, Color("dcb872"), Color("6b4524"), 4)
	head = Nature.mast(k, Vector3(0, 1.3, 0.9), 11.3, 0.27, [Vector3(-2.4, 2.1, 2.6), Vector3(2.4, 2.1, 2.6)])
	Nature.battened(k, head, 2.75, 7.0, 0.45, Color("e6c98a"), Color("6b4524"), 4)
	k.part(MeshKit.P_FLAG, head)
	k.tone = Color("c8922a") if f else TEAL
	k.cloth(head + Vector3(0.05, 0.25, 0), Vector3(0.5, -0.1, 2.0), Vector3(0, -0.5, 0), 3, 1)
	k.part(MeshKit.P_BODY)
	k.xf = was
	var q := Vector3(1.32, 1.22, 1.35) if f else Vector3.ONE
	var bow := LOOK.duplicate()
	bow["held"] = "bow"
	var men := [[-0.7, 2.1, -6.0, 1, LOOK], [0.8, 1.95, -5.6, 7, bow], [-1.6, 1.4, -2.0, 1, bow], [1.6, 1.4, -2.0, 7, LOOK]]
	if not f:
		men.append([0.0, 3.95, 6.6, 0, bow])
	for m: Array in men:
		m[0] *= q.x
		m[1] *= q.y
		m[2] *= q.z
	k.soft = 0.8
	Nature.crew(k, men)
	k.soft = 0.0


static func _hull(k: MeshKit, s: Ship, f: bool) -> void:
	s.hull(WOOD if not f else Color("84582f"))
	s.strake(TAR, 0.0, 0.42, -7.6, 7.7)
	s.strake(Color("b98a52"), 0.6, 0.68, -7.8, 7.8)
	s.strake(TEAL if not f else Color("c8922a"), 0.82, 0.97, -7.8, 7.8)
	s.ribs([-6.6, -4.8, -2.4, 0.1, 2.4, 4.8, 6.6], Color("4a2f1c"), 0.45, 0.8)
	s.planks(-7.3, -0.05, 0.6, Color("9c6f3e"), Color("b98a52"))
	s.planks(0.05, 4.4, 0.6, Color("9c6f3e"), Color("b98a52"))
	# the flat raked bow
	for i in 3:
		var y := 2.1 + 0.5 * i
		var w := 0.62 + 0.19 * i
		s.patch(DARK if i == 0 else (TEAL if i == 2 else Color("b98a52")), Vector3(-w, y, -8.0), Vector3(w, y, -8.0), Vector3(w + 0.15, y + 0.3, -8.0), Vector3(-w - 0.15, y + 0.3, -8.0), Vector3.FORWARD, 0.05)
	s.flush()
	k.tone = DARK
	s.rail(-7.9, 7.9, 0.2, 0.2, 0.05)
	for z: float in [-3.6, -2.2, -0.8, 0.8, 2.2, 3.6]:   # screens of matting between posts, lower than a man
		for d: float in [-1.0, 1.0]:
			var c := s.gun(z, d, 0.55, 0.0)
			k.tone = MAT
			k.box(Vector3(0.12, 0.85, 1.2), c, 0.0, s.turn(z, d))
			s.patch(Color("8f6a2e"), c + Vector3(0.06 * d, -0.12, -0.55), c + Vector3(0.06 * d, -0.12, 0.55), c + Vector3(0.06 * d, 0.12, 0.55), c + Vector3(0.06 * d, 0.12, -0.55), Vector3(d, 0, 0), 0.04)
	s.flush()
	k.tone = DARK   # the rudder in its trunk, and two wooden anchors at the bow
	k.box(Vector3(0.18, 3.0, 1.1), Vector3(0, 0.7, 8.4))
	for d: float in [-1.0, 1.0]:
		k.beam(s.gun(-6.8, d, 0.1, -0.15), s.gun(-6.4, d, -1.5, -0.3), 0.18, 0.18)


## The raised stern: a cabin of planks with its deck above, a rail round it; the commander's has a second room behind him.
static func _stern(k: MeshKit, s: Ship, f: bool) -> void:
	k.tone = Color("8f6238")
	k.box(Vector3(4.1, 1.7, 3.3), Vector3(0, 3.0, 6.2))
	for i in 5:
		s.patch(Color("c99a5b") if i % 2 == 0 else Color("a9784a"), Vector3(-2.0, 3.86, 4.6 + 0.64 * i), Vector3(2.0, 3.86, 4.6 + 0.64 * i), Vector3(2.0, 3.86, 5.16 + 0.64 * i), Vector3(-2.0, 3.86, 5.16 + 0.64 * i), Vector3.UP, 0.02)
	for x: float in [-1.15, 0.35]:
		s.patch(Color("2b1d14"), Vector3(x, 2.3, 4.55), Vector3(x + 0.8, 2.3, 4.55), Vector3(x + 0.8, 3.5, 4.55), Vector3(x, 3.5, 4.55), Vector3.FORWARD, 0.03)
	for d: float in [-1.0, 1.0]:
		for z: float in [5.2, 6.5]:
			s.patch(Color("2b1d14"), Vector3(2.05 * d, 3.05, z), Vector3(2.05 * d, 3.05, z + 0.7), Vector3(2.05 * d, 3.55, z + 0.7), Vector3(2.05 * d, 3.55, z), Vector3(d, 0, 0), 0.03)
	s.flush()
	k.tone = TEAL
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(0.14, 0.5, 3.2), Vector3(2.0 * d, 4.1, 6.2))
	k.box(Vector3(4.1, 0.5, 0.14), Vector3(0, 4.1, 7.8))
	if f:
		k.tone = TEAL
		k.box(Vector3(4.1, 0.5, 0.14), Vector3(0, 4.1, 4.6))
		k.tone = Color("c8922a")
		k.box(Vector3(4.3, 0.12, 0.24), Vector3(0, 4.4, 4.6))
		for d: float in [-1.0, 1.0]:
			Nature.pennant(k, Vector3(2.0 * d, 3.9, 7.8), 4.2, Color("c8922a"), 1.7, 0.8, 0.2 + 0.2 * d)
			for z: float in [4.7, 7.6]:
				k.tone = Color("c8922a")
				k.box(Vector3(0.2, 0.9, 0.2), Vector3(2.02 * d, 4.25, z))
	else:
		Nature.pennant(k, Vector3(1.9, 3.9, 7.7), 3.4, TEAL, 1.6, 0.7)
