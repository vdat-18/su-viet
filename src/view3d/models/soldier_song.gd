extends RefCounted
## A soldier of the Song, 981 and 1077 (ep13, ep15; docs/research/3d-trung-dai.md, A3): long brick-red coat, felt hat with a
## narrow brim and a red tuft; the heavy one in rows of laced iron from neck to shin, as the army book of 1044 shows it.
## Inferred: that armour for these campaigns, the crossbow as the common arm. Invented: the colour of the coats.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(0.9, 2.3, 1.2)
const TRIS := 850      # light and crossbow stay under 650
const VARIANTS := 3    # 0 spear, 1 crossbow, 2 laced armour and shield

const COAT := Color("a8402c")
const BLACK := Color("2a1c1c")
const FELT := Color("dccb9f")


static func build(k: MeshKit, variant := 0) -> void:
	var heavy := variant == 2
	Era.man(k, {"stance": ["spear", "crossbow", "sword"][variant], "coat": COAT, "hem": 0.42, "flare": 0.48, "belt": BLACK if not heavy else null, "lapel": FELT if not heavy else null,
		"cuff": COAT.darkened(0.25), "thigh": BLACK, "shin": FELT.darkened(0.18), "shoe": BLACK, "moustache": variant == 1, "girth": 1.1 if heavy else 1.0, "chest": 0.31 if heavy else 0.36})
	match variant:
		0:
			_hat(k)
			Troop.spear(k, Color("5e3d17"), Era.RED, 1.45)
		1:
			_hat(k)
			Troop.crossbow(k, Color("a9743a"), BLACK, Era.RED)
		2:
			Era.lamellar(k, Color("aaa595"), 4, 0.4, 1.42, 0.5, 0.31, 8, 1.1)
			Era.bowl(k, "round", Era.IRON.lightened(0.2), null, 7)
			Era.curtain(k, Color("aaa595").darkened(0.15), 1.38, 1.86, 0.45, 0.34, 0.85)
			Era.tuft(k, Era.RED, 2.12, 0.13, 0.36, 4)
			Troop.blade(k, 1.1)
			Era.tall_shield(k, COAT.darkened(0.25), 0.34, -0.72, 0.62, 0.18, FELT)
	k.part(MeshKit.P_BODY)


static func _hat(k: MeshKit) -> void:
	Era.head(k)
	k.tone = FELT
	Era.turned(k, PackedVector2Array([Vector2(0.53, 1.80), Vector2(0.5, 1.87), Vector2(0.3, 1.93)]), 10)
	k.tone = Color("c9a66a")
	Era.turned(k, PackedVector2Array([Vector2(0.325, 1.9), Vector2(0.29, 2.08), Vector2(0.16, 2.17)]), 8)
	k.tone = BLACK
	k.line = 0.0
	Era.turned(k, PackedVector2Array([Vector2(0.335, 1.91), Vector2(0.325, 1.99)]), 8)
	k.line = 1.0
	Era.tuft(k, Era.RED, 2.14, 0.13, 0.3, 6)
