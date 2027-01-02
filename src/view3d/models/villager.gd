extends RefCounted
## Country people from the beginnings to the 17th century (docs/research/3d-co-dai.md 1c, 3d-trung-dai.md A3): those to be rescued,
## porters, and the villagers who fight themselves in ep19b and ep19c.
## SURE: bare feet, long hair in a knot, brown and dark cloth, women's skirts, goods on a shoulder pole. INFERRED: cuts and colours;
## the child's shaved head with tufts. INVENTED: who looks how. One flat woven hat only (the porter); the pointed cone is younger.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Own := preload("res://src/view3d/own_kit.gd")
const SIZE := Vector3(0.9, 1.9, 2.3)   # the porter with his baskets; the others are 1.2 long
const TRIS := 350
const VARIANTS := 7   # 0 man, 1 woman, 2 child, 3 porter with two baskets, 4 man with a staff, 5 man with a bow, 6 student

const SKIN := Color("dfa671")
const TAN := Color("cf9460")
const FAIR := Color("dba36c")
const BROWN := Color("8a5f3c")
const DARK := Color("4a3a34")
const INDIGO := Color("3d5488")
const STRAW := Color("ead9ac")
const RED := Color("c8402a")
const COTTON := Color("ecdcb4")   # undyed: those who fight stand out from the dark bandits, also in grey


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			_man(k, TAN, BROWN, STRAW)
			Own.turban(k, STRAW)
		1:
			_woman(k)
		2:
			_child(k)
		3:
			_man(k, SKIN, INDIGO, STRAW, false)
			Own.flat_hat(k)
			Own.baskets(k, Color("f0d98a"))
		4:
			k.stance = 2
			_man(k, TAN, COTTON, INDIGO, true, Color("b08a5c"))
			Own.turban(k, INDIGO)
			Own.pole(k, Own.BAMBOO, 1.25)
		5:
			k.stance = 1
			_man(k, SKIN, COTTON, INDIGO, true, Color("5f78ab"))
			Own.hair(k, false)
			Troop.bow(k, Color("d9a24e"), STRAW, RED)
		6:
			_student(k)
	k.part(MeshKit.P_BODY)


## Short jacket, trousers rolled above the knee.
static func _man(k: MeshKit, skin: Color, coat: Color, edge: Color, collar := true, trousers := DARK) -> void:
	Troop.legs(k, trousers, skin, null)
	Troop.chest(k, coat, PackedVector2Array([Vector2(0.37, 0.64), Vector2(0.3, 0.92), Vector2(0.36, 1.3), Vector2(0.17, 1.5)]), 6)
	if collar:
		Own.collar(k, edge, 0.025)
	Troop.arms(k, coat, skin, skin)
	Troop.head(k, skin)


static func _woman(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.15 * s, 0.85, 0.0))
		k.tone = FAIR
		k.beam(Vector3(0.14 * s, 0.08, 0.02), Vector3(0.14 * s, 0.5, 0.0), 0.16, 0.17, Vector3.FORWARD)
		k.box(Vector3(0.17, 0.12, 0.32), Vector3(0.15 * s, 0.06, -0.06))
	Own.torso(k)
	k.tone = DARK
	k.lathe(PackedVector2Array([Vector2(0.4, 0.28), Vector2(0.315, 0.99)]), 8, Vector3.ZERO, Own.wide())
	Troop.chest(k, Color("a8523a"), PackedVector2Array([Vector2(0.28, 0.9), Vector2(0.29, 1.0), Vector2(0.35, 1.3), Vector2(0.16, 1.5)]), 7)
	Own.collar(k, STRAW, 0.025)
	Troop.arms(k, Color("a8523a"), FAIR, FAIR, 0.19)
	Troop.head(k, FAIR)
	Own.hair(k, false)
	k.tone = STRAW
	k.lathe(PackedVector2Array([Vector2(0.375, 1.81), Vector2(0.34, 1.94)]), 7, Vector3(0, 0, 0.035))


## Small, with a big head: shaved but for two tufts and a lock, a red bib.
static func _child(k: MeshKit) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis.from_scale(Vector3.ONE * 0.68), Vector3.ZERO)
	k.figure(k.xf.origin, 0.68)
	Troop.legs(k, DARK, FAIR, null)
	Troop.chest(k, FAIR, PackedVector2Array([Vector2(0.28, 0.86), Vector2(0.33, 1.28), Vector2(0.16, 1.5)]), 7)
	k.tone = RED
	var bib := []   # the bib (yếm): a square standing on its corner, tied at the neck
	for z: float in [-0.37, -0.25]:
		bib.append(PackedVector3Array([Vector3(0, 0.72, z), Vector3(0.33, 1.1, z + 0.06), Vector3(0.09, 1.46, z + 0.1), Vector3(-0.09, 1.46, z + 0.1), Vector3(-0.33, 1.1, z + 0.06)]))
	k.loft(bib)
	Own.band(k, DARK, 0.33, 0.74, 0.92)
	Troop.arms(k, FAIR, FAIR, FAIR)
	var body := k.xf
	k.xf = body * Transform3D(Basis.from_scale(Vector3.ONE * 1.22), Vector3(0, -0.319, 0))   # grows about the neck (1.45)
	Troop.head(k, FAIR)
	k.tone = FAIR
	k.lathe(PackedVector2Array([Vector2(0.3, 1.85), Vector2(0.12, 2.0)]), 6)
	k.tone = Own.INK
	for s: float in [-1.0, 1.0]:
		k.ball(0.11, Vector3(0.2 * s, 1.98, 0.02), 4, 2)
	k.xf = was
	k.figure()


## Blue scholar's coat, black scarf, his books under the arm.
static func _student(k: MeshKit) -> void:
	Troop.legs(k, Color("3f6494"), STRAW, Color("3b2416"))
	Own.jacket(k, Color("4a74a8"), STRAW, Color("2b3a67"), 0.34)
	Troop.arms(k, Color("4a74a8"), Color("4a74a8"), FAIR)
	Troop.head(k, FAIR)
	k.tone = Color("2a2422")
	k.lathe(PackedVector2Array([Vector2(0.37, 1.76), Vector2(0.24, 2.02)]), 8)
	k.part(MeshKit.P_HELD, Vector3(-0.34, 1.36, 0.0))
	k.tone = STRAW
	k.box(Vector3(0.14, 0.36, 0.28), Vector3(-0.28, 0.82, -0.12))
