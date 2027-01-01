extends RefCounted
## Soldiers of four northern courts (docs/research/3d-co-dai.md, 1d), three of each: light, crossbow, heavy.
##   0-2 Nam Việt (ep02, ep03), 3-5 Eastern Han (ep04), 6-8 Wu (ep05), 9-11 Liang (ep06).
## Sure: a vest of laced iron plates from the king's tomb of Nam Việt; crossbows, straight swords with a ring, the ji; the two
## boards of the 4th-6th century. Inferred: the hair of Nam Việt tied to one side, wide trousers tied under the knee for Liang.
## Invented: every colour. No winged hats, no long curved pole blades, no studs: all later.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(0.9, 2.2, 1.2)
const TRIS := 550      # light and crossbow stay under 450
const VARIANTS := 12

const TAN := Color("8a5a2b")      # Nam Việt
const PLUM := Color("6b4a8a")
const HAN := Color("8e1f17")
const WU := Color("2e5a4f")
const LIANG := Color("7a2e2e")
const INDIGO := Color("2b3a67")
const STRAW := Color("e6d2a5")
const BLACK := Color("2a1c1c")


static func build(k: MeshKit, variant := 0) -> void:
	var heavy := variant % 3 == 2
	match variant / 3:
		0: _nam_viet(k, variant % 3, heavy)
		1: _han(k, variant % 3, heavy)
		2: _wu(k, variant % 3, heavy)
		_: _liang(k, variant % 3, heavy)
	k.part(MeshKit.P_BODY)


static func _bow(k: MeshKit) -> void:
	Troop.crossbow(k, Color("a9743a"), BLACK, Era.RED)


static func _nam_viet(k: MeshKit, job: int, heavy: bool) -> void:
	Era.man(k, {"stance": ["spear", "crossbow", "sword"][job], "coat": TAN, "hem": 0.5, "lapel": PLUM, "belt": PLUM if not heavy else null,
		"trim": PLUM, "cuff": Era.SKIN, "thigh": Color("4a3626"), "shin": Color("4a3626"), "shoe": BLACK, "moustache": job == 1, "girth": 1.1 if heavy else 1.0})
	if heavy:
		Era.lamellar(k, Era.DARK_IRON.lightened(0.12), 3, 0.84, 1.4, 0.36, 0.32, 8, 1.1)
		_leather_cap(k, Color("5a3a22"))
		Troop.blade(k, 1.15)
		Era.tall_shield(k, Color("5a3a22"), 0.34, -0.58, 0.55, 0.0, Color("c9892f"), true)
	elif job == 1:
		_leather_cap(k, Color("5a3a22"))
		_bow(k)
	else:
		Era.hair(k, 0.16, PLUM)
		Era.ji(k, Color("5e3d17"), Era.BRONZE)


## A close cap of leather with flaps over the ears.
static func _leather_cap(k: MeshKit, tone: Color) -> void:
	Era.head(k)
	k.tone = tone
	k.lathe(PackedVector2Array([Vector2(0.35, 1.76), Vector2(0.33, 1.95), Vector2(0.17, 2.1)]), 7)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.07, 0.26, 0.26), Vector3(0.315 * s, 1.68, 0.04))


static func _han(k: MeshKit, job: int, heavy: bool) -> void:
	Era.man(k, {"stance": ["sword", "crossbow", "spear"][job], "coat": HAN, "hem": 0.46, "lapel": STRAW, "belt": BLACK if not heavy else null, "cuff": HAN.darkened(0.25),
		"thigh": Color("3b2a20"), "shin": Color("cdb98a"), "shoe": BLACK, "moustache": not heavy, "girth": 1.1 if heavy else 1.0})
	if heavy:
		Era.lamellar(k, Era.IRON, 4, 0.66, 1.42, 0.44, 0.31, 8, 1.1)
		Era.bowl(k, "round", Era.IRON.lightened(0.15), null, 7)
		Era.curtain(k, Era.DARK_IRON)
		Era.tuft(k, Era.RED, 2.12, 0.1, 0.24, 4)
		Era.ji(k, Color("5e3d17"), Era.STEEL)
		return
	# the red-brown head-cloth of the Han: flat in front, two corners standing up behind
	Era.head(k)
	k.tone = Color("6f2a1a")
	k.lathe(PackedVector2Array([Vector2(0.335, 1.76), Vector2(0.325, 1.96)]), 8)
	k.solid(PackedVector3Array([Vector3(-0.3, 1.9, 0.02), Vector3(0.3, 1.9, 0.02), Vector3(0.3, 1.9, 0.32), Vector3(-0.3, 1.9, 0.32), Vector3(0, 1.98, 0.1), Vector3(0.27, 2.2, 0.3), Vector3(0, 2.0, 0.3), Vector3(-0.27, 2.2, 0.3)]),
		PackedInt32Array([0, 4, 1, 1, 5, 2, 1, 4, 5, 4, 6, 5, 4, 7, 6, 0, 7, 4, 0, 3, 7, 3, 6, 7, 3, 2, 6, 2, 5, 6, 0, 1, 2, 0, 2, 3]))
	if job == 1:
		_bow(k)
	else:
		Era.ring_sword(k)
		Era.tall_shield(k, BLACK.lightened(0.06), 0.28, -0.42, 0.42, 0.14, Era.RED, true)


static func _wu(k: MeshKit, job: int, heavy: bool) -> void:
	Era.man(k, {"stance": ["spear", "crossbow", "sword"][job], "coat": WU, "hem": 0.6, "flare": 0.43, "trim": Color("d8b15a") if not heavy else null, "lapel": Color("d8b15a") if not heavy else null, "belt": Color("8a4a2a") if not heavy else null,
		"cuff": WU.darkened(0.25), "thigh": Color("5a4632"), "shin": Color("bfa77a"), "shoe": BLACK, "moustache": job == 0, "girth": 1.1 if heavy else 1.0})
	if heavy:
		Era.lamellar(k, Color("7f7a6a"), 3, 0.72, 1.4, 0.43, 0.32, 8, 1.1)
		Era.bowl(k, "cone", Era.IRON.lightened(0.1), Color("8a4a2a"), 7)
		Era.curtain(k, Era.DARK_IRON)
		Era.ring_sword(k, 1.15)
		Era.tall_shield(k, WU.darkened(0.2), 0.32, -0.66, 0.6, 0.16, Color("d8b15a"))
	elif job == 1:
		Era.wrap(k, Color("8a4a2a"), 0.0)
		_bow(k)
	else:
		Era.bowl(k, "low", Era.IRON, Color("8a4a2a"), 7)
		Troop.spear(k, Color("5e3d17"), Color("d8b15a"), 1.4)


static func _liang(k: MeshKit, job: int, heavy: bool) -> void:
	Era.man(k, {"stance": ["spear", "crossbow", "sword"][job], "coat": LIANG, "hem": 0.64, "flare": 0.41, "lapel": STRAW if not heavy else null, "belt": INDIGO, "cuff": LIANG.darkened(0.2),
		"thigh": STRAW.darkened(0.08), "shin": STRAW.darkened(0.3), "shoe": BLACK, "thick": 0.29, "moustache": job == 1, "girth": 1.1 if heavy else 1.0})
	if heavy:
		Era.two_boards(k, Color("a9a392"), INDIGO, Color("6a675f"))
		Era.bowl(k, "round", Era.IRON.lightened(0.12), INDIGO, 7)
		Era.curtain(k, Era.DARK_IRON)
		Troop.blade(k, 1.15)
		Era.oval_shield(k, INDIGO, 0.37, 0.72, Color("d9a12b"))
		return
	# a small cap close to the head, a low ridge on it
	Era.head(k)
	k.tone = INDIGO
	k.lathe(PackedVector2Array([Vector2(0.335, 1.77), Vector2(0.31, 1.95), Vector2(0.15, 2.05)]), 7)
	k.box(Vector3(0.16, 0.2, 0.3), Vector3(0, 2.1, 0.08))
	if job == 1:
		_bow(k)
	else:
		Troop.spear(k, Color("5e3d17"), null, 1.4)
		Era.oval_shield(k, INDIGO.lightened(0.1), 0.3, 0.46)
