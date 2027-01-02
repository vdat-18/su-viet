extends RefCounted
## Siamese fleet at Rach Gam, January 1785 (docs/research/3d-can-hien-dai.md, ep20).
## Sure for Ayutthaya in general: slender paddled boats with a tail like a fish, and boats with a junk's stern; guns in the
## bow are known from later royal boats. Inferred: all of it for 1785, and the 24 m of the flagship. Invented: clothes.
## Not here: temple roofs, a naga or any royal figurehead, elephants, flags of today. The commander Chieu Tang
## (general.gd) stands on BOSS_AT of variant 3; beaten, his boat turns and gets away.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(2.0, 3.0, 10.0)
const SIZES := [Vector3(1.8, 3.0, 10.0), Vector3(2.1, 3.0, 10.4), Vector3(4.2, 9.5, 15.6), Vector3(4.8, 11.5, 24.0)]
const TRIS := 2000    # with the crew
const VARIANTS := 4   # 0 = slender, paddled, 1 = with a gun in the bow, 2 = large, junk's stern and a sail, 3 = the commander's
const BOSS_AT := Vector3(0.0, 3.35, 6.6)
const HULL := Color("5a2f1c")
const RED := Color("a8281c")
const GOLD := Color("d9a12b")
const COAT := Color("6a3a2a")
const CLOTH := Color("3b3226")
const ROWER := {"skin": Color("cf9464"), "coat": COAT, "legs": Color("b87a4a"), "sash": CLOTH, "hat": "bare"}


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0: _slender(k, false)
		1: _slender(k, true)
		2: _large(k)
		3: _flagship(k)


static func _with(held: String, more := {}) -> Dictionary:
	var d := ROWER.duplicate()
	d["held"] = held
	d.merge(more, true)
	return d


static func _slender(k: MeshKit, gun: bool) -> void:
	var w := 1.18 if gun else 1.0
	var s := Ship.new(k, [[-4.9, 0.12 * w, 1.75, 0.05, 1.15], [-3.7, 0.5 * w, 1.0, 0.22, 0.05], [-1.8, 0.82 * w, 0.72, 0.42, -0.28], [0.0, 0.9 * w, 0.66, 0.5, -0.36], [2.0, 0.82 * w, 0.74, 0.42, -0.28], [3.7, 0.5 * w, 1.15, 0.2, 0.1], [4.7, 0.16 * w, 2.0, 0.06, 1.2]], 0.34)
	_paint(s, -4.7, 4.5)
	s.planks(-3.6, -0.05, 0.6, Color("8a5a34"), Color("a8713f"))
	s.planks(0.05, 3.5, 0.6, Color("8a5a34"), Color("a8713f"))
	s.flush()
	_tail(k, Vector3(0, 1.75, 4.6), 1.0)
	if gun:
		_cannon(k, Vector3(0, 1.0, -3.0), 1.0)
		k.soft = 0.8
		Nature.rowers(k, s, [0.2, 1.7, 3.0], ROWER, 0.32, 1.9)
		k.soft = 0.0
		k.soft = 0.8
		Nature.crew(k, [[0.0, 0.4, -1.5, 0, _with("none", {"coat": RED, "hat": "band", "hat_tone": RED})]])
		k.soft = 0.0
	else:
		k.tone = GOLD   # the lifted bow, bound with cord
		k.box(Vector3(0.34, 0.3, 0.14), Vector3(0, 1.45, -4.55))
		k.soft = 0.8
		Nature.rowers(k, s, [-1.6, -0.1, 1.4, 2.8], ROWER, 0.32, 1.9)
		k.soft = 0.0
		k.soft = 0.8
		Nature.crew(k, [[0.0, 0.5, -3.1, 0, _with("spear", {"coat": RED, "hat": "band", "hat_tone": RED})]])
		k.soft = 0.0
	k.tone = Color("3b2416")
	Nature.pennant(k, Vector3(0.0, 1.1, 3.9), 2.9, GOLD if gun else RED, 1.5, 0.6)


## Dark hull, red band, gold line: the same on all four.
static func _paint(s: Ship, z0: float, z1: float) -> void:
	s.hull(HULL, Color("c08a4a"))
	s.strake(Color("2b1710"), 0.0, 0.42, z0, z1)
	s.strake(RED, 0.7, 0.99, z0, z1)
	s.strake(GOLD, 0.6, 0.69, z0, z1)


## Two lobes, one up and one back: what the boats are known by.
static func _tail(k: MeshKit, at: Vector3, size: float) -> void:
	k.tone = RED
	Nature.fin(k, at - Vector3(0, 0.5, 0.3) * size, at + Vector3(0, 1.75, 0.85) * size, 0.95 * size)
	k.tone = GOLD
	Nature.fin(k, at - Vector3(0, 0.35, 0.3) * size, at + Vector3(0, 0.3, 1.5) * size, -0.8 * size, 0.18)


## A bronze gun on a block, its mouth over the bow.
static func _cannon(k: MeshKit, at: Vector3, size: float) -> void:
	k.tone = Color("7a4a26")
	k.box(Vector3(0.6, 0.4, 1.1) * size, at + Vector3(0, -0.25, 0.25) * size)
	k.tone = Color("c8902f")
	k.tube(PackedVector3Array([at + Vector3(0, 0.1, 0.9) * size, at + Vector3(0, 0.22, -0.9) * size]), 0.3 * size, 0.2 * size, 7)
	k.tube(PackedVector3Array([at + Vector3(0, 0.2, -0.8) * size, at + Vector3(0, 0.235, -1.05) * size]), 0.28 * size, 0.28 * size, 7)
	k.line = 0.0
	k.tone = Color("2b1710")
	k.tube(PackedVector3Array([at + Vector3(0, 0.235, -1.0) * size, at + Vector3(0, 0.24, -1.09) * size]), 0.16 * size, -1.0, 6)
	k.line = 1.0


static func _large(k: MeshKit) -> void:
	var s := Ship.new(k, [[-7.6, 0.55, 2.9, 0.25, 1.7], [-5.8, 1.45, 2.1, 0.7, 0.0], [-2.8, 1.95, 1.6, 1.05, -0.7], [0.0, 2.05, 1.45, 1.15, -0.85], [3.0, 2.0, 1.75, 1.05, -0.7], [5.8, 1.75, 2.7, 0.9, 0.0], [7.5, 1.45, 3.7, 0.75, 1.4]], 0.5)
	_paint(s, -7.4, 7.3)
	s.ribs([-4.4, -2.0, 0.1, 2.0, 4.4], Color("2b1710"), 0.42, 0.6)
	s.planks(-6.6, -0.05, 0.6, Color("8a5a34"), Color("a8713f"))
	s.planks(0.05, 4.0, 0.6, Color("8a5a34"), Color("a8713f"))
	_junk_stern(k, s, 1.55, 4.3, 7.2, 2.2, 1.25, 7.5, 1.45, 3.7)
	_cannon(k, Vector3(0, 2.6, -5.6), 1.15)
	_sail(k, s, Vector3(0, 1.0, -1.5), 9.2, 2.5, 5.0)
	Nature.pennant(k, Vector3(-1.3, 3.4, 7.0), 3.4, RED, 1.9, 0.8)
	k.soft = 0.8
	Nature.rowers(k, s, [-3.0, 2.6], ROWER, 0.95, 2.4, 1.05)
	k.soft = 0.0
	k.soft = 0.8
	Nature.crew(k, [[-1.1, 1.6, -4.3, 1, _with("spear", {"coat": RED, "hat": "band", "hat_tone": RED})], [0.0, 3.5, 5.7, 0, _with("spear", {"coat": RED, "hat": "band", "hat_tone": RED})]])
	k.soft = 0.0


## The square painted stern of a junk, and a cabin before it with a flat deck for a roof.
static func _junk_stern(k: MeshKit, s: Ship, half: float, z0: float, z1: float, y: float, h: float, zs: float, w: float, top: float) -> void:
	k.tone = Color("7a4630")
	k.box(Vector3(half * 2.0, h, z1 - z0), Vector3(0, y + h * 0.5, (z0 + z1) * 0.5))
	k.tone = RED
	for d: float in [-1.0, 1.0]:
		k.box(Vector3(0.12, 0.45, z1 - z0), Vector3(half * d, y + h + 0.2, (z0 + z1) * 0.5))
	k.tone = RED
	k.box(Vector3(w * 2.0 + 0.5, 1.5, 0.22), Vector3(0, top - 0.35, zs + 0.06))
	k.tone = GOLD
	k.box(Vector3(w * 2.0 + 0.8, 0.2, 0.32), Vector3(0, top + 0.45, zs + 0.06))
	for d: float in [-1.0, 0.0, 1.0]:
		s.patch(GOLD, Vector3(d * w * 0.66 - 0.2, top - 0.35, zs + 0.17), Vector3(d * w * 0.66, top - 0.75, zs + 0.17), Vector3(d * w * 0.66 + 0.2, top - 0.35, zs + 0.17), Vector3(d * w * 0.66, top + 0.05, zs + 0.17), Vector3.BACK, 0.03)
	for i in 4:
		var step := (z1 - z0) / 4.0
		s.patch(Color("b98a52") if i % 2 == 0 else Color("9c6f3e"), Vector3(-half + 0.08, y + h, z0 + step * i + 0.04), Vector3(half - 0.08, y + h, z0 + step * i + 0.04), Vector3(half - 0.08, y + h, z0 + step * (i + 1) - 0.04), Vector3(-half + 0.08, y + h, z0 + step * (i + 1) - 0.04), Vector3.UP, 0.03)
	for d: float in [-1.0, 1.0]:
		for z: float in [0.2, 0.6]:
			var a := lerpf(z0, z1, z)
			s.patch(Color("1f130d"), Vector3(half * d, y + h * 0.35, a), Vector3(half * d, y + h * 0.35, a + 0.6), Vector3(half * d, y + h * 0.8, a + 0.6), Vector3(half * d, y + h * 0.8, a), Vector3(d, 0, 0), 0.03)
	s.patch(Color("1f130d"), Vector3(-0.45, y + 0.05, z0), Vector3(0.45, y + 0.05, z0), Vector3(0.45, y + h * 0.9, z0), Vector3(-0.45, y + h * 0.9, z0), Vector3.FORWARD, 0.03)
	s.flush()
	k.tone = Color("3b2416")   # the rudder
	k.box(Vector3(0.16, 2.6, 0.9), Vector3(0, 0.6, zs + 0.5))


static func _sail(k: MeshKit, s: Ship, foot: Vector3, top: float, half: float, down: float) -> void:
	var head := Nature.mast(k, foot, top, 0.22, [Vector3(0, 3.0, foot.z - 5.6), Vector3(-1.9, 1.9, foot.z + 2.2), Vector3(1.9, 1.9, foot.z + 2.2)])
	k.part(MeshKit.P_SAIL, head)
	var mid := head + Vector3(0, -0.5, -0.3)
	s.mat(mid, Vector3(half, 0, 0), down, 0.8, Color("dcc08a"), Color("c09a5a"), RED, 0.1, 4, 5, [4])
	k.tone = Color("6b4524")
	k.beam(mid - Vector3(half + 0.25, 0, 0), mid + Vector3(half + 0.25, 0, 0), 0.17, 0.17)
	k.beam(mid - Vector3(half * 1.05 + 0.25, down, 0), mid + Vector3(half * 1.05 + 0.25, -down, 0), 0.15, 0.15)
	k.part(MeshKit.P_FLAG, head)
	k.tone = GOLD
	k.cloth(head + Vector3(0.05, 0.1, 0), Vector3(0.4, -0.1, 1.9), Vector3(0, -0.45, 0), 3, 1)
	k.part(MeshKit.P_BODY)


## Long as a royal barge but built for war: a flat red awning amidships aft, a parasol of rank, a gun, twenty oars' length.
static func _flagship(k: MeshKit) -> void:
	var s := Ship.new(k, [[-11.8, 0.3, 4.0, 0.12, 2.9], [-9.4, 1.15, 2.5, 0.5, 0.5], [-5.5, 1.95, 1.75, 1.0, -0.7], [0.0, 2.3, 1.5, 1.25, -0.95], [5.0, 2.2, 1.85, 1.1, -0.75], [8.8, 1.9, 2.9, 0.9, 0.2], [11.4, 1.55, 4.3, 0.75, 2.0]], 0.5)
	_paint(s, -11.5, 11.2)
	s.planks(-9.8, -0.05, 0.85, Color("8a5a34"), Color("a8713f"))
	s.planks(0.05, 4.6, 0.85, Color("8a5a34"), Color("a8713f"))
	_junk_stern(k, s, 1.9, 4.9, 11.0, 2.0, 1.3, 11.4, 1.55, 4.3)
	_tail(k, Vector3(0, 4.6, 11.5), 1.25)
	k.tone = GOLD
	k.box(Vector3(0.5, 0.5, 0.2), Vector3(0, 3.35, -11.2))
	_cannon(k, Vector3(0, 2.9, -8.6), 1.35)
	_sail(k, s, Vector3(0, 1.0, -3.2), 11.0, 2.9, 5.6)
	# the awning behind him: four posts and a flat cloth with a fringe
	k.tone = GOLD
	for d: float in [-1.0, 1.0]:
		for z: float in [8.3, 10.7]:
			k.box(Vector3(0.16, 2.6, 0.16), Vector3(1.6 * d, 4.5, z))
	k.tone = RED
	k.box(Vector3(3.9, 0.22, 3.1), Vector3(0, 5.9, 9.5))
	k.tone = GOLD
	k.box(Vector3(4.0, 0.22, 3.2), Vector3(0, 5.72, 9.5))
	Nature.parasol(k, Vector3(1.45, 3.3, 7.6), 4.2, 1.15, GOLD, RED, 2)
	Nature.pennant(k, Vector3(-1.6, 3.3, 11.0), 5.4, GOLD, 2.4, 0.9)
	Nature.pennant(k, Vector3(1.0, 2.4, -8.9), 3.6, RED, 1.9, 0.8, 0.5)
	for i in 6:   # more oars than men: the crew sits under the deck beams
		var z := -6.0 + 1.9 * i
		for d: float in [-1.0, 1.0]:
			Nature.oar(k, s.side(z - 0.5 + (0.1 if i == 3 else 0.0), 0.95, d), d, 2.7, 0.08 * i)
	k.soft = 0.8
	Nature.crew(k, [[-1.0, 1.0, -5.3, 1, ROWER], [1.1, 1.0, -4.9, 7, _with("spear")], [-1.1, 1.0, 1.7, 2, _with("spear")]])
	k.soft = 0.0
