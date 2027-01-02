extends RefCounted
## Ngô Quyền, the hero of the battle, as in his portrait of the game: hair in a knot, red band with long ends, red cape,
## indigo coat, a little gold on chest and shoulders; no helmet, no crown (he became king in 939). Invented: nobody knows
## how he looked (docs/research/938-3d.md, B5). One variant for each weapon of the game; his sword is always at his hip.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(1.2, 2.4, 1.7)
const TRIS := 1400
const VARIANTS := 3   # 0 bow (cung), 1 spear (giao), 2 oar (chèo)
const RED := Color("d83c24")
const INDIGO := Color("2f4f96")
const GOLD := Color("e4a83a")
const SKIN := Color("e8ab80")
const HAIR := Color("2e2026")


static func build(k: MeshKit, variant := 0) -> void:
	var leather := Color("5a3826")
	Figure.person(k, {"coat": INDIGO, "hem": 0.46, "trim": Color("f6e6bc"), "belt": leather, "legs": Color("3a3354"), "shoes": leather,
		"skin": SKIN, "big": 1.12, "sleeve": INDIGO, "cuff": leather,
		"pads": GOLD, "face": true, "beard": true, "hat_kind": "none", "cape": RED, "cape_end": 0.28, "cape_trim": GOLD,
		"held": ["bow", "spear", "oar"][variant]})
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.soft = 0.6
	k.tone = RED   # the cape goes round his neck, held by a gold clasp
	k.lathe(PackedVector2Array([Vector2(0.37, 1.31), Vector2(0.32, 1.42), Vector2(0.15, 1.52)]), 8, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.beam(Vector3(0.0, 1.38, -0.31), Vector3(0.14, 0.98, -0.33), 0.17, 0.05, Vector3.BACK)   # one end hangs on his chest
	k.tone = GOLD
	k.lathe(PackedVector2Array([Vector2(0.11, 0.0), Vector2(0.05, 0.07)]), 6, Vector3(0, 1.40, -0.31), Basis(Vector3.RIGHT, -PI * 0.5))
	k.box(Vector3(0.2, 0.17, 0.08), Vector3(0, 0.9, -0.29))   # the buckle
	k.tone = Color("8a2f1c")   # the sheathed sword
	k.beam(Vector3(-0.34, 1.02, -0.45), Vector3(-0.46, 0.56, 0.68), 0.1, 0.08)
	k.tone = GOLD
	k.beam(Vector3(-0.33, 1.06, -0.55), Vector3(-0.338, 1.03, -0.47), 0.2, 0.09)
	for s: float in [-1.0, 1.0]:   # a red edge under the gold shoulder, a gold ring at the elbow
		var at := Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, at)
		k.line = 0.5
		k.tone = RED
		k.lathe(PackedVector2Array([Vector2(0.265, -0.20), Vector2(0.235, -0.12)]), 7, at + Vector3(0.02 * s, 0.03, 0), Basis(Vector3.BACK, 0.35 * -s))
		k.tone = GOLD
		Figure.pipe(k, PackedVector3Array([at + Figure.ELBOW + Vector3(0, 0.03, 0), at + Figure.ELBOW + Vector3(0, -0.04, -0.01)]), [0.14, 0.14])
		k.line = 1.0
	# a head a little larger than life
	var was := k.xf
	k.xf = was * Transform3D(Basis.from_scale(Vector3.ONE * 1.12), Vector3(0, -0.174, 0))
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.soft = 0.75
	k.tone = HAIR
	k.lathe(PackedVector2Array([Vector2(0.28, 1.58), Vector2(0.33, 1.72), Vector2(0.325, 1.92), Vector2(0.14, 2.06)]), 8, Vector3(0, 0, 0.065))
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.295 * s, 1.84, -0.12), Vector3(0.29 * s, 1.6, -0.1), 0.06, 0.1, Vector3.BACK)
	k.lathe(PackedVector2Array([Vector2(0.08, 2.02), Vector2(0.17, 2.14), Vector2(0.15, 2.26), Vector2(0.05, 2.36)]), 7, Vector3(0, 0, 0.07))
	k.tone = GOLD
	k.lathe(PackedVector2Array([Vector2(0.135, 2.02), Vector2(0.12, 2.1)]), 7, Vector3(0, 0, 0.07))
	k.tone = RED
	k.lathe(PackedVector2Array([Vector2(0.352, 1.79), Vector2(0.362, 1.86), Vector2(0.335, 1.94)]), 9, Vector3(0, 0, 0.03))
	k.tone = GOLD
	k.soft = 0.0
	k.lathe(PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.105, 0.1), Vector2(0.005, 0.26)]), 4, Vector3(0, 1.78, -0.325), Basis.from_scale(Vector3(1.0, 1.0, 0.5)))
	k.soft = 0.6
	k.tone = RED
	k.box(Vector3(0.15, 0.14, 0.12), Vector3(0, 1.87, 0.40))
	Figure.ribbon(k, PackedVector3Array([Vector3(0.03, 1.88, 0.38), Vector3(0.2, 1.78, 0.66), Vector3(0.34, 1.54, 0.9), Vector3(0.42, 1.26, 1.0)]), 0.1, 0.25)
	Figure.ribbon(k, PackedVector3Array([Vector3(-0.03, 1.84, 0.38), Vector3(-0.1, 1.64, 0.62), Vector3(-0.14, 1.32, 0.76)]), 0.1, 0.24)
	k.soft = 0.0
	k.xf = was
	k.part(MeshKit.P_BODY)
