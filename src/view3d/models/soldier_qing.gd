extends RefCounted
## A soldier of the Qing, winter 1788-89 (ep21; docs/research/3d-can-hien-dai.md, ep21): long coat, short wide jacket over it,
## hat with an upturned brim and red fringe. Sure: hat, jacket, bows still carried, round shields of rattan. Inferred: the
## colours of common soldiers, the padded coat of the heavy one. The long plait is left out on purpose: at this size it would
## only be a joke. No badge with writing on the chest, which the real jackets had.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(1.0, 2.3, 1.2)
const TRIS := 850      # light and crossbow stay under 650
const VARIANTS := 3    # 0 sabre, 1 bow, 2 rattan shield

const COAT := Color("2b3a67")
const JACKET := Color("56633f")
const PALE := Color("e6d2a5")
const BLACK := Color("1f1a1c")


static func build(k: MeshKit, variant := 0) -> void:
	var heavy := variant == 2
	Era.man(k, {"stance": ["sword", "bow", "sword"][variant], "coat": COAT, "hem": 0.36, "flare": 0.45, "sleeve": JACKET if not heavy else COAT, "cuff": COAT,
		"thigh": BLACK, "shin": BLACK, "shoe": BLACK, "girth": 1.12 if heavy else 1.0, "chest": 0.32})
	_jacket(k, JACKET if not heavy else Color("8a3a2a"), heavy, variant != 1)
	Era.qing_hat(k)
	match variant:
		0: Era.sabre(k, 1.1, Color("8a5a30"))
		1: Troop.bow(k, Color("5a3020"), PALE, Era.RED)
		2:
			Era.sabre(k, 1.1, Color("8a5a30"))
			Era.round_shield(k, 0.56, [Color("a8743c"), Color("d9ab5c"), Color("a8743c")], 9)
	k.part(MeshKit.P_BODY)


## The short wide jacket, open to the hips, with a pale edge.
static func _jacket(k: MeshKit, tone: Color, heavy: bool, edge: bool) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	var g := 1.1 if heavy else 1.0
	if edge:
		k.tone = PALE
		Era.turned(k, PackedVector2Array([Vector2(0.43, 0.8), Vector2(0.405, 0.9)]), 7, Vector3.ZERO, Era.wide(g))
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.415, 0.87), Vector2(0.385, 1.3), Vector2(0.17, 1.53)]), 7, Vector3.ZERO, Era.wide(g))
	var was := k.line
	k.line = 0.0
	k.tone = PALE
	k.beam(Vector3(0, 1.42, -0.27 * g), Vector3(0, 0.86, -0.36 * g), 0.07, 0.06, Vector3.BACK)
	k.line = was
