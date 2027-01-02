extends RefCounted
## A soldier of Ngô Quyền's army (docs/research/938-3d.md, B6): bare feet, bare legs, sleeveless or no shirt, hair in a knot
## or a wound scarf, and no two alike: brown, indigo and straw. Light and open where the enemy is dark and closed.
## Only one rower wears a hat, woven, wide and flat: nobody knows that the pointed cone is that old.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(0.9, 1.9, 1.2)   # metres, width x height x length
const TRIS := 450                      # most triangles, without the ink line
const VARIANTS := 7   # 0 rower, 1 spear and wooden shield, 2 bow, 3 drummer, 4 rower in a woven hat, 5 rower, hair in a knot, 6 javelins

const SKIN := Color("dfa671")
const TAN := Color("cf9460")
const BROWN := Color("84502c")
const INDIGO := Color("34497f")
const STRAW := Color("ead9ac")
const RED := Color("c8402a")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			_body(k, SKIN, null, INDIGO)
			_scarf(k, INDIGO)
			k.stance = Figure.STANCE["none"]
		1:
			k.stance = Figure.STANCE["spear"]
			_body(k, SKIN, STRAW, INDIGO)
			_scarf(k, INDIGO)
			Troop.spear(k, Color("dcb468"))
			var c := Troop.shield(k, Color("dfbd7c"), PackedVector2Array([Vector2(-0.33, -0.55), Vector2(-0.33, 0.55), Vector2(0.33, 0.55), Vector2(0.33, -0.55)]))
			k.tone = Color("7a4a26")
			for y: float in [-0.3, 0.3]:
				k.box(Vector3(0.7, 0.11, 0.06), c + Vector3(0, y, -0.06))
		2:
			k.stance = Figure.STANCE["bow"]
			_body(k, TAN, INDIGO, STRAW)
			_hair(k, RED)
			Troop.quiver(k, Color("d8b56a"), STRAW)
			Troop.bow(k, Color("e8bf63"), STRAW, RED)
		3:
			k.stance = Troop.DRUM
			_body(k, SKIN, STRAW, BROWN)
			_hair(k, RED)
			Troop.drum(k, Color("b8321f"), Color("fbf0d2"))
		4:
			_body(k, TAN, STRAW, BROWN)
			k.tone = Color("e6c67c")
			k.lathe(PackedVector2Array([Vector2(0.57, 1.8), Vector2(0.53, 1.87), Vector2(0.24, 2.05), Vector2(0.17, 2.06)]), 9)
		5:
			_body(k, TAN, null, STRAW)
			_hair(k, STRAW)
		6:
			k.stance = Figure.STANCE["spear"]
			_body(k, SKIN, Color("5e3d22"), RED)
			_scarf(k, STRAW)
			Troop.javelins(k, Color("dcb468"))
	k.part(MeshKit.P_BODY)


## `shirt` = a sleeveless jacket, null = bare chest; `cloth` = the loincloth and its flap. Ends on the head, for the hat.
static func _body(k: MeshKit, skin: Color, shirt: Variant, cloth: Color) -> void:
	if k.stance == 0:
		k.stance = Figure.STANCE["none"]
	Troop.legs(k, skin, skin, null)
	if shirt is Color:
		Troop.chest(k, shirt, PackedVector2Array([Vector2(0.33, 0.66), Vector2(0.28, 0.94), Vector2(0.35, 1.3), Vector2(0.17, 1.5)]))
		k.tone = cloth   # the sash
		k.lathe(PackedVector2Array([Vector2(0.31, 0.86), Vector2(0.315, 0.98)]), 6, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	else:
		Troop.chest(k, skin, PackedVector2Array([Vector2(0.27, 0.86), Vector2(0.28, 1.0), Vector2(0.36, 1.3), Vector2(0.17, 1.5)]))
		k.tone = cloth
		k.lathe(PackedVector2Array([Vector2(0.27, 0.7), Vector2(0.315, 0.96)]), 8, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.tone = cloth
	k.box(Vector3(0.22, 0.42, 0.06), Vector3(0, 0.68, -0.27))
	Troop.arms(k, skin, skin, skin)
	Troop.head(k, skin)


## Cloth wound round the head, his knot of hair above it, one end hanging behind.
static func _scarf(k: MeshKit, tone: Color) -> void:
	k.tone = Troop.INK
	k.lathe(PackedVector2Array([Vector2(0.3, 1.84), Vector2(0.16, 2.02), Vector2(0.13, 2.2)]), 6)
	k.tone = tone
	k.lathe(PackedVector2Array([Vector2(0.325, 1.77), Vector2(0.345, 1.86), Vector2(0.3, 1.95)]), 8)
	k.box(Vector3(0.13, 0.3, 0.07), Vector3(0.08, 1.72, 0.33))


## His own hair, a knot on top and a band across the brow.
static func _hair(k: MeshKit, band: Color) -> void:
	k.tone = Troop.INK
	k.lathe(PackedVector2Array([Vector2(0.315, 1.62), Vector2(0.315, 1.84), Vector2(0.2, 2.02)]), 6, Vector3(0, 0, 0.05))
	k.ball(0.14, Vector3(0, 2.12, 0.08), 5, 3, 0.95)
	k.tone = band
	k.lathe(PackedVector2Array([Vector2(0.365, 1.77), Vector2(0.365, 1.88)]), 7, Vector3(0, 0, 0.01))
