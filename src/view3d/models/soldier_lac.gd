extends RefCounted
## Our soldiers of the ancient battles ep00-06 (docs/research/3d-co-dai.md, 1c): people of Đông Sơn, then those of Giao Chỉ.
## SURE: loincloths and daggers on Đông Sơn bronzes; broad bronze spearheads, bronze triggers of crossbows; "hair knotted at
## the nape, bare feet, a cloth put on over the head" (Hậu Hán thư, 86); dugouts pushed with poles (Dạ Trạch).
## INFERRED: that soldiers dressed like that, colours, the wooden shield. INVENTED: who wears which.
## No feather crowns (those of the drums are dancers), no tattoos, no black teeth, no hats but the boatman's flat one.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Own := preload("res://src/view3d/own_kit.gd")
const SIZE := Vector3(0.9, 1.9, 1.3)
const TRIS := 450
const VARIANTS := 5   # loincloth: 0 spear and shield, 1 crossbow; pullover cloth: 2 spear, 3 crossbow, 4 boat pole

const SKIN := Color("cf9257")
const TAN := Color("b87a44")
const INDIGO := Color("34497f")
const BROWN := Color("8f6236")
const STRAW := Color("ead9ac")
const BRICK := Color("b04a2e")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			k.stance = 2
			_body(k, SKIN)
			Own.loincloth(k, SKIN, BRICK)
			Own.hair(k)
			Own.headband(k, STRAW, false)
			Own.spear(k, Own.BAMBOO, Own.BRONZE)
			Own.long_shield(k, Color("c98f4c"), Color("6b2f1c"))
		1:
			k.stance = 3
			_body(k, TAN)
			Own.loincloth(k, TAN, INDIGO)
			Own.hair(k, false)
			Own.headband(k, BRICK)
			Troop.crossbow(k, Color("9a6a38"), Color("3b2416"), Own.BRONZE)
		2:
			k.stance = 2
			_body(k, SKIN)
			Own.pullover(k, STRAW, BRICK, INDIGO, SKIN)
			Own.hair(k, false)
			Own.headband(k, BRICK, false)
			Own.spear(k, Own.BAMBOO, Own.BRONZE, BRICK)
		3:
			k.stance = 3
			_body(k, TAN)
			Own.pullover(k, INDIGO, STRAW, BRICK, TAN)
			Own.hair(k, false)
			Own.headband(k, STRAW, false)
			Troop.crossbow(k, Color("9a6a38"), Color("3b2416"), Own.BRONZE)
		4:
			k.stance = 2
			_body(k, SKIN)
			Own.pullover(k, BROWN, STRAW, INDIGO, SKIN)
			Own.flat_hat(k)
			Own.pole(k, Own.BAMBOO, 2.1, 1.2)
			Own.joints(k, Color("9a6a30"), [-0.7, 0.55, 1.2, 1.8])
	k.part(MeshKit.P_BODY)


static func _body(k: MeshKit, skin: Color) -> void:
	Troop.legs(k, skin, skin, null)
	Troop.arms(k, skin, skin, skin)
	Troop.head(k, skin)
