extends RefCounted
## The player in every battle but Bạch Đằng 938: the nameless young volunteer of the 2D game (assets/art/spr_hero_land.png): hair in a
## knot, red band with flying ends, red jacket edged with gold, gold sash, green cape, cream trousers, indigo boots, a short
## straight sword on the back. INVENTED, and the same through all centuries: a storyteller, nobody of history. Never a gun,
## never a uniform. A child's proportions: big head, wide eyes, no beard.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Own := preload("res://src/view3d/own_kit.gd")
const SIZE := Vector3(1.2, 2.5, 1.7)
const TRIS := 1300
const VARIANTS := 3   # 0 bow (cung), 1 spear (giáo), 2 oar (chèo): the same order as hero.gd
const RED := Color("d83c24")
const GOLD := Color("e8ae3e")
const GREEN := Color("2f8a5a")
const SKIN := Color("eeb488")
const INDIGO := Color("34539a")
const HAIR := Color("2e2026")


static func build(k: MeshKit, variant := 0) -> void:
	Figure.person(k, {"coat": RED, "hem": 0.58, "trim": GOLD, "belt": GOLD, "legs": Color("f6e8c4"), "shoes": INDIGO,
		"skin": SKIN, "big": 1.2, "face": true, "mild": true, "sleeve": RED, "cuff": SKIN, "hat_kind": "none", "cape": GREEN, "cape_end": 0.36, "cape_trim": GOLD,
		"held": ["bow", "spear", "oar"][variant]})
	Own.collar(k, GOLD, 0.012, 0.075)
	k.soft = 0.6
	k.tone = GOLD   # the sash is knotted in front, two ends hang
	k.box(Vector3(0.18, 0.15, 0.1), Vector3(0, 0.9, -0.3))
	k.beam(Vector3(0.03, 0.88, -0.31), Vector3(0.1, 0.5, -0.41), 0.1, 0.04, Vector3.BACK)
	k.tone = GREEN   # the cape goes over both shoulders
	k.lathe(PackedVector2Array([Vector2(0.40, 1.28), Vector2(0.34, 1.41), Vector2(0.15, 1.5)]), 8, Vector3(0, 0, 0.03), Own.wide())
	for s: float in [-1.0, 1.0]:   # a gold edge at the wrist, and round the top of each boot
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R)
		var at := Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R
		k.tone = GOLD
		k.line = 0.5
		Figure.pipe(k, PackedVector3Array([at + Figure.ELBOW + Vector3(0, 0.03, 0), at + Figure.ELBOW + Vector3(0, -0.05, -0.01)]), [0.14, 0.145])
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.15 * s, 0.85, 0.0))
		Figure.pipe(k, PackedVector3Array([Vector3(0.155 * s, 0.44, 0.0), Vector3(0.156 * s, 0.36, 0.0)]), [0.155, 0.15])
		k.line = 1.0
	# a big head: everything on it grows about the neck
	var was := k.xf
	k.xf = was * Transform3D(Basis.from_scale(Vector3.ONE * 1.2), Vector3(0, -0.29, 0))
	Own.head(k)
	k.tone = Color("b8502e")   # a small smile
	Figure.mark(k, Vector3(0, 1.535, -0.283), 0.1, 0.035, 0.0, 0.0, 4)
	k.soft = 0.75
	k.tone = HAIR
	k.lathe(PackedVector2Array([Vector2(0.30, 1.56), Vector2(0.335, 1.72), Vector2(0.325, 1.92), Vector2(0.16, 2.06)]), 8, Vector3(0, 0, 0.065))
	for s: float in [-1.0, 1.0]:   # a lock before each ear
		k.beam(Vector3(0.29 * s, 1.84, -0.14), Vector3(0.275 * s, 1.56, -0.13), 0.07, 0.11, Vector3.BACK)
	k.ball(0.17, Vector3(0, 2.2, 0.08), 7, 4, 0.95)
	k.tone = GOLD   # the knot is tied with a gold cord
	k.lathe(PackedVector2Array([Vector2(0.13, 2.03), Vector2(0.12, 2.1)]), 7, Vector3(0, 0, 0.075))
	k.tone = RED
	k.lathe(PackedVector2Array([Vector2(0.352, 1.80), Vector2(0.362, 1.86), Vector2(0.34, 1.93)]), 9, Vector3(0, 0, 0.035))
	k.box(Vector3(0.15, 0.14, 0.12), Vector3(0, 1.87, 0.40))
	Figure.ribbon(k, PackedVector3Array([Vector3(0.05, 1.88, 0.38), Vector3(0.24, 1.78, 0.66), Vector3(0.42, 1.52, 0.9), Vector3(0.52, 1.22, 1.0)]), 0.1, 0.27)
	Figure.ribbon(k, PackedVector3Array([Vector3(-0.03, 1.86, 0.38), Vector3(-0.1, 1.64, 0.62), Vector3(-0.14, 1.3, 0.76)]), 0.1, 0.24)
	k.soft = 0.0
	k.xf = was
	k.part(MeshKit.P_BODY)
