extends RefCounted
## A soldier of the Ming, 1407 and 1427 (ep17b, ep18; docs/research/3d-trung-dai.md, A3): quilted red coat to the knee with
## narrow sleeves, iron hat drawn up to a point with a red tassel. Sure: the red coat (rules of the first Ming reign), armour
## of laced plates at this time. Inferred: the shape of the iron hat. Invented: the green edge, the tall shield.
## No studded coats: their rules are of 1496.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(0.9, 2.5, 1.2)
const TRIS := 850      # light and crossbow stay under 650
const VARIANTS := 3    # 0 spear, 1 bow, 2 laced armour and shield

const COAT := Color("a8362a")
const GREEN := Color("3f6a58")
const BLACK := Color("2a1c1c")


static func build(k: MeshKit, variant := 0) -> void:
	var heavy := variant == 2
	Era.man(k, {"stance": ["spear", "bow", "sword"][variant], "coat": COAT, "hem": 0.48, "flare": 0.46, "trim": GREEN, "belt": GREEN if not heavy else null,
		"cuff": COAT.darkened(0.25), "thigh": BLACK, "shin": Color("cdb98a"), "shoe": BLACK, "moustache": variant == 0, "girth": 1.1 if heavy else 1.0, "chest": 0.31 if heavy else 0.36})
	match variant:
		0:
			_hat(k)
			Troop.spear(k, Color("5e3d17"), Era.RED, 1.45)
		1:
			_hat(k)
			Troop.bow(k, Color("3b2416"), Color("e6d2a5"), GREEN)
		2:
			Era.lamellar(k, Color("9a9384"), 3, 0.62, 1.42, 0.45, 0.31, 7, 1.1)
			Era.bowl(k, "cone", Era.STEEL.darkened(0.12), GREEN, 7)
			Era.curtain(k, COAT.darkened(0.2))
			Era.tassel(k, Era.RED, 2.52, 0.21, 0.28, 7)
			Troop.blade(k, 1.1)
			Era.tall_shield(k, GREEN.darkened(0.15), 0.38, -0.7, 0.62, 0.0, Color("d9a12b"), true)
	k.part(MeshKit.P_BODY)


## The iron hat: a brim that slopes down, a point, a tassel round it.
static func _hat(k: MeshKit) -> void:
	Era.head(k)
	k.tone = Era.IRON.lightened(0.12)
	Era.turned(k, PackedVector2Array([Vector2(0.46, 1.76), Vector2(0.33, 1.9), Vector2(0.03, 2.38)]), 7)
	Era.tassel(k, Era.RED, 2.46, 0.17, 0.24, 5)
