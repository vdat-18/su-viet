extends RefCounted
## Our soldiers of Champa (ep04b) and of the port of Óc Eo, Phù Nam (ep04c); docs/research/3d-co-dai.md.
## SURE (Chinese books): men and women of Champa wrap a width of cotton round the hips, small rings in the ears, bare feet;
## guards have crossbows, spears and armour of rattan (Lương thư 54, Cựu Đường thư 197). People of Phù Nam wrap the hips (Nam Tề thư 58).
## INFERRED: weave and cut of the armour, the round rattan shield, borders and colours. INVENTED: the rest.
## Not taken from the reliefs of Bayon (12th-13th century). They are our side: as fine and as bright as any other soldier.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Own := preload("res://src/view3d/own_kit.gd")
const SIZE := Vector3(0.9, 1.9, 1.3)
const TRIS := 450
const VARIANTS := 4   # Champa, rattan armour: 0 spear and shield, 1 crossbow; people of Óc Eo: 2 spear, 3 bow

const SKIN := Color("dba26c")
const TAN := Color("cf9460")
const COTTON := Color("f4e6c8")
const RED := Color("b8321f")
const BLUE := Color("2e6f8e")
const TEAL := Color("2f7480")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			k.stance = 2
			_body(k, SKIN, COTTON, RED, true)
			Own.hair(k)
			_rings(k)
			Own.spear(k, Color("8a5a2e"), Own.IRON)
			Own.round_shield(k, Own.RATTAN, Color("8a5a2e"))
		1:
			k.stance = 3
			_body(k, TAN, COTTON, BLUE, true)
			Own.hair(k)
			Own.headband(k, BLUE, false)
			_rings(k)
			Troop.crossbow(k, Color("9a6a38"), Color("3b2416"), COTTON)
		2:
			k.stance = 2
			_body(k, SKIN, TEAL, COTTON)
			Own.sash(k, COTTON)
			Own.hair(k, false)
			Own.headband(k, COTTON, false)
			_rings(k)
			Own.spear(k, Own.BAMBOO, Own.IRON)
		3:
			k.stance = 1
			_body(k, TAN, COTTON, TEAL)
			Own.sash(k, TEAL)
			Own.hair(k)
			Own.headband(k, TEAL, false)
			Troop.bow(k, Color("d9a24e"), COTTON, RED)
	k.part(MeshKit.P_BODY)


static func _body(k: MeshKit, skin: Color, cloth: Color, edge: Color, armour := false) -> void:
	Troop.legs(k, skin, skin, null)
	if armour:
		Own.rattan_armour(k)
	else:
		Troop.chest(k, skin, PackedVector2Array([Vector2(0.27, 0.95), Vector2(0.35, 1.3), Vector2(0.17, 1.5)]))
	Own.wrap(k, cloth, edge)
	Troop.arms(k, skin, skin, skin)
	Troop.head(k, skin)


## Small gold rings in the ears.
static func _rings(k: MeshKit) -> void:
	Own.head(k)
	k.line = 0.0
	k.tone = Color("f0b62f")
	for s: float in [-1.0, 1.0]:
		Troop.chip(k, Vector3(0.3 * s, 1.56, -0.09), 0.13, 0.15)
	k.line = 1.0
