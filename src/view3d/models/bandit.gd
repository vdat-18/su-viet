extends RefCounted
## Bandits (ep04b 04c 08 14 19 19b 19c 21b; docs/research/3d-co-dai.md, 1e). All invented, and of no people and no court: a
## red-brown cloth tied askew, patched dark jacket, hide vest, rolled trousers, bare feet. No flag, no badge, no jewels that
## would point at anybody; skin no darker than our side. Dark and heavy where our men are light. Swords are straight.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(1.1, 2.3, 1.3)
const TRIS := 900      # 0-2 stay under 450
const VARIANTS := 4    # 0 light, 1 bow, 2 heavy, 3 chief

const SKIN := Color("dfab7a")
const BROWN := Color("4f3422")
const HIDE := Color("7d5430")
const CLOTH := Color("a33a22")
const GREY := Color("5c5648")
const PATCH := Color("b08a50")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			_man(k, BROWN, GREY, "sword")
			_vest(k, HIDE, 1.0)
			Era.wrap(k, CLOTH, 0.32)
			_patch(k)
			Era.broad_sword(k, 1.15, 0.15)
		1:
			_man(k, GREY, BROWN, "bow")
			_patch(k)
			Era.wrap(k, CLOTH, -0.32)
			Troop.quiver(k, HIDE, Color("e6d2a5"))
			Troop.bow(k, Color("a8a04a"), Color("e6d2a5"), CLOTH)
		2:
			_man(k, BROWN, GREY, "sword", 1.25)
			_vest(k, HIDE, 1.25)
			Era.wrap(k, CLOTH, 0.3, false)
			Era.club(k, Color("6b4524"))
			Era.round_shield(k, 0.5, [Color("4a2f1c"), Color("94683a")], 8)
		3:
			_chief(k)
	k.part(MeshKit.P_BODY)


static func _man(k: MeshKit, coat: Color, pants: Color, stance: String, girth := 1.0) -> void:
	Era.man(k, {"stance": stance, "skin": SKIN, "coat": coat, "hem": 0.66, "flare": 0.38, "belt": CLOTH, "cuff": SKIN, "thigh": pants, "shin": SKIN, "thick": 0.25, "moustache": true, "girth": girth})


static func _vest(k: MeshKit, tone: Color, g: float) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.36, 1.0), Vector2(0.39, 1.32), Vector2(0.24, 1.5)]), 7, Vector3.ZERO, Era.wide(g))


static func _patch(k: MeshKit) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	var was := k.line
	k.line = 0.0
	k.tone = PATCH
	k.box(Vector3(0.18, 0.18, 0.05), Vector3(-0.15, 1.12, -0.29))
	k.line = was


static func _chief(k: MeshKit) -> void:
	Era.lord(k, {"skin": SKIN, "coat": BROWN, "hem": 0.56, "flare": 0.43, "girth": 1.16, "legs": GREY, "boots": BROWN.darkened(0.3), "thick": 0.27, "cuff": SKIN,
		"beard": Era.INK, "cape": Color("56633f"), "cape_end": 0.32, "knot": HIDE.darkened(0.25)})
	# hide over his shoulders, its edge ragged; a broad belt; a strap across
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = HIDE
	Era.turned(k, PackedVector2Array([Vector2(0.4, 1.02), Vector2(0.42, 1.28), Vector2(0.24, 1.5)]), 7, Vector3.ZERO, Era.wide(1.1))
	Era.girdle(k, CLOTH, Color("b98a45"), 1.16)
	k.tone = PATCH
	k.box(Vector3(0.24, 0.2, 0.06), Vector3(0.2, 0.7, -0.4))
	Era.shoulders(k, Color("6a4526"), 0.14, 0.3, 6)
	Era.hair(k, 0.0)
	Era.wrap(k, CLOTH, 0.2)
	Era.broad_sword(k, 1.35, 0.17)
