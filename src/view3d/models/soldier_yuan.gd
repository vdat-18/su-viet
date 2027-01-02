extends RefCounted
## A soldier of the Yuan, 1285 and 1288 (ep16, ep17; docs/research/3d-trung-dai.md, A3): long blue coat closed at his right
## side and gathered at the waist, boots, round hat with a brim of fur, strongly bent bow, slightly curved sabre.
## Sure for the Mongols themselves: coat, laced armour, sabre, bow. Inferred: most foot soldiers here were from China and the
## south, and wore much the same. Invented: the blue. Ordinary faces, no grimaces.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(0.9, 2.3, 1.2)
const TRIS := 850      # light and crossbow stay under 650
const VARIANTS := 3    # 0 spear, 1 bow, 2 laced armour

const COAT := Color("2f6591")
const NIGHT := Color("20364f")
const FUR := Color("7d5232")
const BLACK := Color("2a1c1c")


static func build(k: MeshKit, variant := 0) -> void:
	var heavy := variant == 2
	Era.man(k, {"stance": ["spear", "bow", "sword"][variant], "coat": COAT, "hem": 0.36, "flare": 0.5, "belt": Color("c9892f") if not heavy else null, "lapel": Color("d9c79a") if not heavy else null,
		"cuff": NIGHT, "thigh": BLACK, "shin": BLACK, "shoe": Color("5a3a22"), "moustache": variant == 0, "girth": 1.1 if heavy else 1.0, "chest": 0.31 if heavy else 0.36, "half": variant == 1})
	match variant:
		0:
			_hat(k)
			Troop.spear(k, Color("5e3d17"), BLACK, 1.45)
		1:
			_hat(k)
			_bow(k)
		2:
			Era.lamellar(k, Color("8c6a46"), 3, 0.54, 1.42, 0.46, 0.31, 8, 1.1)
			Era.shoulders(k, Color("8c6a46").darkened(0.15), 0.3, 0.26)
			Era.bowl(k, "cone", Era.IRON.lightened(0.2), FUR, 7)
			Era.curtain(k, NIGHT)
			Era.tuft(k, Color("efe0bd"), 2.36, 0.12, 0.36, 4)
			Era.sabre(k, 1.25)
	k.part(MeshKit.P_BODY)


## Fur round the edge, a low felt crown, one tail of fur behind.
static func _hat(k: MeshKit) -> void:
	Era.head(k)
	k.tone = FUR
	Era.turned(k, PackedVector2Array([Vector2(0.35, 1.74), Vector2(0.45, 1.84), Vector2(0.34, 1.96)]), 7)
	k.tone = NIGHT
	Era.turned(k, PackedVector2Array([Vector2(0.32, 1.93), Vector2(0.05, 2.22)]), 7)
	k.tone = Era.RED
	Era.turned(k, PackedVector2Array([Vector2(0.07, 2.18), Vector2(0.02, 2.34)]), 4)


## Short and strongly bent, its ends curling forward.
static func _bow(k: MeshKit) -> void:
	Troop.bow(k, Color("3b2416"), Color("e6d2a5"), Era.RED)
