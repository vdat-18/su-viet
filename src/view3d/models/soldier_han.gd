extends RefCounted
## A soldier of the Southern Han (docs/research/938-3d.md, B7): dark red coat to the knee, slit at the sides, black boots,
## round iron cap with a neck guard and a red tuft, or a soft black cap; half of them in rows of small iron plates. All of
## one cut, closed and dark, so that a boat of them reads as one block.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(0.9, 2.2, 1.2)
const TRIS := 600
const VARIANTS := 6   # 0 rower, 1 spear, 2 crossbow, 3 sword and tall shield, 4 drummer, 5 crossbow, in armour

const SKIN := Color("dcae80")
const COAT := Color("8e1f17")
const COAT_DARK := Color("6f1a18")
const IRON := Color("8f8a7d")
const BLACK := Color("2a1c1c")
const GOLD := Color("d9a12b")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			k.stance = Figure.STANCE["none"]
			_body(k, false, 0.66)
			_cap(k)
		1:
			k.stance = Figure.STANCE["spear"]
			_body(k, true)
			_helmet(k)
			Troop.spear(k, Color("5e3d17"), Color("d8452c"), 1.5)
		2:
			k.stance = Figure.STANCE["crossbow"]
			_body(k, false)
			_cap(k)
			Troop.crossbow(k, Color("a9743a"), BLACK, Color("e0482c"))
		3:
			_body(k, false)
			_helmet(k)
			Troop.blade(k)
			var c := Troop.shield(k, COAT_DARK, PackedVector2Array([Vector2(-0.34, -0.62), Vector2(-0.34, 0.5), Vector2(0.0, 0.74), Vector2(0.34, 0.5), Vector2(0.34, -0.62)]))
			k.tone = GOLD
			Era.turned(k, PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.06, 0.1)]), 6, c + Vector3(0, 0.1, -0.04), Basis(Vector3.RIGHT, -PI * 0.5))
		4:
			k.stance = Troop.DRUM
			_body(k, false)
			_cap(k)
			Troop.drum(k, Color("3b2416"), Color("e6d2a5"))
		5:
			k.stance = Figure.STANCE["crossbow"]
			_body(k, true)
			_helmet(k)
			Troop.crossbow(k, Color("a9743a"), BLACK, Color("e0482c"))
	k.part(MeshKit.P_BODY)


static func _body(k: MeshKit, armor: bool, hem := 0.48) -> void:
	Troop.legs(k, BLACK.lightened(0.12), BLACK.lightened(0.12), BLACK, 0.2)
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = COAT
	Era.gown(k, PackedVector2Array([Vector2(0.49 if hem < 0.6 else 0.42, hem), Vector2(0.3, 0.92), Vector2(0.36, 1.3), Vector2(0.18, 1.52)]))
	if armor:   # rows of plates: one over the chest, one over the hips, the dark coat between them
		for i in 2:
			k.tone = IRON.lightened(0.1) if i == 1 else IRON.darkened(0.2)
			Era.turned(k, PackedVector2Array([Vector2(0.42 - 0.04 * i, 0.64 + 0.36 * i), Vector2(0.355 + 0.035 * i, 0.82 + 0.45 * i)]), 7, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.tone = BLACK if not armor else GOLD
	Era.turned(k, PackedVector2Array([Vector2(0.325, 0.83), Vector2(0.325, 0.94)]), 6, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	Troop.arms(k, COAT if not armor else IRON.darkened(0.1), COAT_DARK, SKIN, 0.22)
	Troop.head(k, SKIN, not armor)


## The soft black cap with its two short ties behind.
static func _cap(k: MeshKit) -> void:
	k.tone = BLACK
	Era.turned(k, PackedVector2Array([Vector2(0.325, 1.76), Vector2(0.33, 1.95), Vector2(0.22, 2.06)]), 8)
	k.box(Vector3(0.34, 0.24, 0.2), Vector3(0, 2.06, 0.1))


static func _helmet(k: MeshKit) -> void:
	k.tone = Color("a29d90")
	Era.turned(k, PackedVector2Array([Vector2(0.37, 1.76), Vector2(0.33, 1.95), Vector2(0.08, 2.16)]), 7)
	k.tone = Color("6a6763")
	k.box(Vector3(0.56, 0.3, 0.14), Vector3(0, 1.64, 0.27))
	k.tone = Color("d8452c")
	Era.turned(k, PackedVector2Array([Vector2(0.03, 2.12), Vector2(0.13, 2.25), Vector2(0.01, 2.44)]), 4)
