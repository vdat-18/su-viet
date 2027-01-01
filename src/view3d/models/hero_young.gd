extends RefCounted
## The player in every battle but Bạch Đằng 938: the nameless young volunteer of the 2D game (assets/art/spr_hero_land.png): hair in a
## knot, red band with flying ends, red jacket edged with gold, gold sash, green cape, cream trousers, indigo boots, a short
## straight sword on the back. INVENTED, and the same through all centuries: a storyteller, nobody of history. Never a gun,
## never a uniform. A child's proportions: big head, wide eyes, no beard.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Own := preload("res://src/view3d/own_kit.gd")
const SIZE := Vector3(1.0, 2.3, 1.4)
const TRIS := 700
const VARIANTS := 3   # 0 bow (cung), 1 spear (giáo), 2 oar (chèo): the same order as hero.gd
const RED := Color("cf3a22")
const GOLD := Color("eab436")
const GREEN := Color("3f7a42")
const SKIN := Color("efbe88")


static func build(k: MeshKit, variant := 0) -> void:
	Figure.person(k, {"coat": RED, "hem": 0.6, "trim": GOLD, "belt": GOLD, "legs": Color("f0e0b8"), "shoes": Color("2f4377"),
		"skin": SKIN, "sleeve": RED, "cuff": SKIN, "hat_kind": "none", "cape": GREEN, "cape_end": 0.42,
		"held": ["bow", "spear", "oar"][variant]})
	Own.collar(k, GOLD, 0.02)
	k.tone = GOLD   # the sash is knotted in front, two ends hang
	k.box(Vector3(0.17, 0.15, 0.09), Vector3(0, 0.9, -0.3))
	k.beam(Vector3(0.03, 0.86, -0.32), Vector3(0.1, 0.46, -0.37), 0.13, 0.04, Vector3.BACK)
	k.tone = GREEN   # the cape goes over both shoulders
	k.lathe(PackedVector2Array([Vector2(0.37, 1.34), Vector2(0.17, 1.55)]), 7, Vector3(0, 0, 0.03), Own.wide())
	_hem(k)
	# a big head: everything on it grows about the neck
	var was := k.xf
	k.xf = was * Transform3D(Basis.from_scale(Vector3.ONE * 1.14), Vector3(0, -0.2, 0))
	Own.head(k)
	k.tone = SKIN
	k.lathe(PackedVector2Array([Vector2(0.16, 1.43), Vector2(0.28, 1.55), Vector2(0.3, 1.86)]), 8)
	k.tone = Own.INK
	k.lathe(PackedVector2Array([Vector2(0.315, 1.66), Vector2(0.325, 1.9), Vector2(0.15, 2.07)]), 7, Vector3(0, 0, 0.05))
	k.ball(0.16, Vector3(0, 2.19, 0.09), 6, 3, 0.95)
	k.line = 0.0
	for s: float in [-1.0, 1.0]:   # wide eyes
		k.box(Vector3(0.08, 0.13, 0.05), Vector3(0.11 * s, 1.67, -0.262))
	k.line = 1.0
	k.tone = RED
	k.lathe(PackedVector2Array([Vector2(0.385, 1.8), Vector2(0.35, 1.96)]), 8, Vector3(0, 0, 0.035))
	Figure.ribbon(k, PackedVector3Array([Vector3(0.05, 1.88, 0.3), Vector3(0.3, 1.96, 0.6), Vector3(0.42, 1.78, 0.98)]), 0.1, 0.26)
	Figure.ribbon(k, PackedVector3Array([Vector3(0.0, 1.86, 0.3), Vector3(0.05, 1.6, 0.9)]), 0.1, 0.24)
	k.xf = was
	k.part(MeshKit.P_BODY)


## A golden border along the hem of the cape (its folds are those of Figure.cape), so that the green does not sink into the grass.
static func _hem(k: MeshKit) -> void:
	k.part(MeshKit.P_CAPE, Vector3(0, 1.42, 0.2))
	k.line = 0.0
	k.tone = GOLD
	var ribs := []
	for i in 5:
		var u := (i - 2) / 2.0
		var p := Vector3(0.53 * u, 0.41, 0.52 + 0.096 * (1.0 - u * u) + (0.07 if i % 2 == 0 else -0.07))
		ribs.append(PackedVector3Array([p, p + Vector3(-0.02 * u, 0.13, -0.035), p + Vector3(0, 0.05, -0.1)]))
	k.loft(ribs)
	k.line = 1.0
