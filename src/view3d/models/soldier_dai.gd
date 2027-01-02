extends RefCounted
## Our soldiers from 931 to 1913, one pair for each time (docs/research/3d-trung-dai.md A3-A4, 3d-can-hien-dai.md).
## SURE: the leather cap with four corners and a flat top (order of 974); Trần: shaved heads, black clothes, bare feet, poisoned
## crossbows and javelins (Trần Phu, 1293); red lacquered hats of guards (bans of 1469-70); red scarves of Tây Sơn (Qing reports);
## Nguyễn: red coats, small lacquered hats, bare feet, mostly spears, rattan shields.
## INFERRED: the cap still worn until 1427, shapes of the lacquered hats, clothes of Lam Sơn and Yên Thế.
## INVENTED: colours of sashes, the red band of the Trần men (to know our side), twigs in the scarves. No letters on anybody.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Own := preload("res://src/view3d/own_kit.gd")
const SIZE := Vector3(0.9, 2.1, 1.4)
const TRIS := 520
const VARIANTS := 15   # leather cap 0 spear, 1 bow; Trần 2 javelins, 3 crossbow; Lam Sơn 4 spear, 5 bow, 6 crouching in a bush;
# lacquered hat (1460-97) 7 spear, 8 bow; Tây Sơn 9 spear, 10 bow; Nguyễn 11 spear and shield, 12 bow; Yên Thế 13 spear, 14 gun

const SKIN := Color("e0a278")
const TAN := Color("cf8c60")
const LEATHER := Color("8a5430")
const INDIGO := Color("3a5692")
const STRAW := Color("f2e2b6")
const RED := Color("cf452e")
const BLACK := Color("463c52")
const LEAF := Color("638c50")
const EARTH := Color("b8803f")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0, 1:
			k.stance = 2 if variant == 0 else 1
			var coat := STRAW if variant == 0 else INDIGO
			_body(k, SKIN if variant == 0 else TAN, coat, LEATHER if variant == 0 else STRAW, RED)
			Own.leather_cap(k, LEATHER, RED)   # red cloth under it: how our men know each other (ep12: both sides are Viet)
			if variant == 0:
				Troop.spear(k, Own.BAMBOO, RED)
			else:
				Troop.quiver(k, Color("d8b56a"), STRAW)
				Troop.bow(k, Color("e8bf63"), STRAW, RED)
		2, 3:
			k.stance = 2 if variant == 2 else 3
			_tran(k, SKIN if variant == 2 else TAN, variant == 2)
			if variant == 2:
				Troop.javelins(k, Own.BAMBOO)
			else:
				Troop.crossbow(k, Color("a8763e"), Color("3b2416"), RED)
		4, 5:
			k.stance = 2 if variant == 4 else 1
			_body(k, SKIN if variant == 4 else TAN, Color("a05c40") if variant == 4 else LEAF, STRAW, Color("d9b25a") if variant == 4 else RED)
			Own.turban(k, LEAF if variant == 4 else EARTH)
			Own.sprigs(k)
			if variant == 4:
				Troop.spear(k, Own.BAMBOO)
			else:
				Troop.bow(k, Color("e8bf63"), STRAW, RED)
		6:
			_ambush(k)
		7, 8:
			k.stance = 2 if variant == 7 else 1
			_body(k, SKIN, Color("a4563c") if variant == 7 else STRAW, STRAW if variant == 7 else RED, INDIGO, 0.64, Color("e6d2a5"))
			Own.lacquer_hat(k, Color("d2301c"), Color("f0b62f"))
			if variant == 7:
				Troop.spear(k, Color("a8432c"), STRAW)
			else:
				Troop.bow(k, Color("e8bf63"), STRAW, RED)
		9, 10:
			k.stance = 2 if variant == 9 else 1
			_body(k, SKIN if variant == 9 else TAN, Color("ad7848") if variant == 9 else INDIGO, STRAW, RED, 0.64, Color("e6d2a5"))
			Own.headscarf(k, Color("d8321e"))
			if variant == 9:
				Troop.spear(k, Own.BAMBOO, RED)
			else:
				Troop.bow(k, Color("e8bf63"), STRAW, RED)
		11, 12:
			k.stance = 2 if variant == 11 else 1
			_body(k, SKIN, Color("c44c34"), Color("f0dfb4"), INDIGO, 0.5)
			Own.lacquer_hat(k, Color("d9a84a"), Color("f6d36b"), 0.44, 0.3, 0.5, variant == 12)
			if variant == 11:
				Troop.spear(k, Own.BAMBOO)
				Own.round_shield(k, Own.RATTAN, Color("7a3a22"), 0.44)
			else:
				Troop.bow(k, Color("8a5a2e"), STRAW, RED)
		13, 14:
			k.stance = 2 if variant == 13 else 3
			_body(k, SKIN if variant == 13 else TAN, Color("94623e") if variant == 13 else INDIGO, STRAW, Color("c9a15a") if variant == 13 else Color("c9a15a"), 0.62, Color("e0cfa0") if variant == 14 else Color("5a5078"))
			Own.turban(k, Color("a8783e") if variant == 13 else Color("e0cfa0"))
			if variant == 13:
				Troop.spear(k, Own.BAMBOO)
			else:
				Own.sash(k, Color("c9a15a"))
				Own.rifle(k, Color("8a5a2e"), Color("c9c4b4"))
	if variant != 6:
		Figure.grow_head(k, 1.1)
	k.part(MeshKit.P_BODY)


## Jacket to the hip, bare forearms and shins; `thigh` = short trousers, null = bare legs under a loincloth.
static func _body(k: MeshKit, skin: Color, coat: Color, edge: Color, sash: Color, hem := 0.62, thigh: Variant = null) -> void:
	Troop.legs(k, thigh if thigh is Color else skin, skin, null)
	Own.jacket(k, coat, edge, sash, hem)
	Troop.arms(k, coat, skin, skin)
	Troop.head(k, skin)


## A man of the Trần: shaved head, red band, black jacket open on the chest (or none), loincloth, a faint blue tattoo.
static func _tran(k: MeshKit, skin: Color, coat: bool) -> void:
	Troop.legs(k, skin, skin, null)
	Own.loincloth(k, skin, BLACK, 0.4)
	if coat:
		for s: float in [-1.0, 1.0]:
			k.tone = BLACK
			k.loft([_side(s, 0.64, 0.40), _side(s, 1.3, 0.39), _side(s, 1.49, 0.2)])
	else:
		k.line = 0.0
		k.tone = Color("6d7f96")
		for s: float in [-1.0, 1.0]:
			Troop.chip(k, Vector3(0.14 * s, 1.3, -0.29), 0.14, 0.2)
		k.line = 1.0
	Troop.arms(k, BLACK if coat else skin, skin, skin)
	Troop.head(k, skin)
	k.tone = skin.darkened(0.14)
	k.lathe(PackedVector2Array([Vector2(0.3, 1.84), Vector2(0.15, 2.03)]), 7)
	Own.headband(k, RED, not coat)


## One half of an open jacket at height y, from the chest round to the spine.
static func _side(s: float, y: float, r: float) -> PackedVector3Array:
	var x := r * 1.14
	var z := r * 0.9
	return PackedVector3Array([Vector3(0.14 * s, y, -z), Vector3(x * 0.8 * s, y, -z * 0.72), Vector3(x * s, y, 0), Vector3(x * 0.7 * s, y, z * 0.85), Vector3(0, y, z), Vector3(0.06 * s, y, 0)])


## Down on his heels behind a bush; when the trap closes the scene shows variant 4 in his place. Legs and leaves stand still.
static func _ambush(k: MeshKit) -> void:
	k.tone = TAN
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.15 * s, 0.42, 0.1), Vector3(0.24 * s, 0.5, -0.36), 0.24, 0.25)
		k.beam(Vector3(0.24 * s, 0.52, -0.34), Vector3(0.2 * s, 0.05, -0.16), 0.18, 0.2, Vector3.FORWARD)
	var was := k.xf
	var low := Vector3(0, -0.42, 0)
	k.xf = was * Transform3D(Basis(), low)
	k.figure(was * low)
	k.stance = 2
	Own.jacket(k, Color("a05c40"), STRAW, LEAF)
	Troop.arms(k, Color("a05c40"), TAN, TAN)
	Troop.head(k, TAN)
	Own.turban(k, LEAF)
	Own.sprigs(k)
	k.xf = was
	k.figure()
	k.part(MeshKit.P_BODY)
	for i in 15:
		var a := i * 2.4 + 0.2   # the golden angle: no two rows
		k.tone = [Color("5d7a3a"), Color("7f9a45"), Color("48703a")][i % 3]
		var r := 0.4 + 0.02 * i
		var at := Vector3(sin(a) * r, 0.0, cos(a) * r - 0.1)
		Own.leaf(k, at, at + Vector3(sin(a) * 0.3, 0.55 + 0.17 * (i % 4), cos(a) * 0.3), 0.46, Vector3(cos(a), 0, -sin(a)))
