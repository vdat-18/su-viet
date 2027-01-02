extends RefCounted
## A soldier of one of the twelve warlords, about 965 (ep12; docs/research/3d-trung-dai.md, A3 and ep12). He is Vietnamese like
## the other side, so he is no foreign invader: bare feet, the earth-brown cloth of one troop, collar closing to the left.
## Sure: the leather cap, four-sided, flat and narrow on top (the rule of 974). Inferred: that warlords' men had it already.
## Invented: one colour for the troop, leather armour and wooden shield of the heavy one.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(0.9, 2.2, 1.2)
const TRIS := 450
const VARIANTS := 3   # 0 light (spear), 1 bow, 2 heavy

const EARTH := Color("7a3a1a")
const DARK := Color("3f2415")
const HIDE := Color("6e4729")
const SKIN := Color("dba26e")


static func build(k: MeshKit, variant := 0) -> void:
	var heavy := variant == 2
	Era.man(k, {"stance": ["spear", "bow", "sword"][variant], "skin": SKIN, "coat": EARTH, "hem": 0.62, "flare": 0.4, "belt": DARK if not heavy else null, "lapel": Color("b06a38") if not heavy else null, "left": true,
		"cuff": SKIN, "thigh": DARK, "shin": SKIN, "girth": 1.12 if heavy else 1.0, "chest": 0.32 if heavy else 0.36})
	match variant:
		0:
			Era.square_cap(k, HIDE, DARK)
			Troop.spear(k, Color("6b4524"), Color("b06a38"), 1.35)
		1:
			Era.square_cap(k, HIDE, DARK)
			Troop.quiver(k, DARK, Color("e6d2a5"))
			Troop.bow(k, Color("8a5a30"), Color("e6d2a5"), Color("b06a38"))
		2:
			Era.lamellar(k, Color("6a4528"), 2, 0.78, 1.36, 0.38, 0.33, 7, 1.12, 0.3)
			Era.square_cap(k, HIDE, Color("c9892f"))
			Era.broad_sword(k, 1.1, 0.11, false)
			Era.tall_shield(k, Color("8a5a30"), 0.36, -0.58, 0.56, 0.0, DARK, true)
	k.part(MeshKit.P_BODY)
