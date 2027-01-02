extends RefCounted
## Ngô Quyền, the hero of the battle, as in his portrait of the game: hair in a knot, red band with long ends, red cape,
## indigo coat, a little gold on chest and shoulders; no helmet, no crown (he became king in 939). Invented: nobody knows
## how he looked (docs/research/938-3d.md, B5). One variant for each weapon of the game; his sword is always at his hip.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(1.0, 2.3, 1.3)
const TRIS := 700
const VARIANTS := 3   # 0 bow (cung), 1 spear (giao), 2 oar (chèo)
const RED := Color("cf3a22")
const INDIGO := Color("2f4377")
const GOLD := Color("e0a92e")


static func build(k: MeshKit, variant := 0) -> void:
	Figure.person(k, {"coat": INDIGO, "hem": 0.5, "trim": Color("f0dfb4"), "belt": Color("3b2416"), "legs": Color("2a2438"), "shoes": Color("3b2416"),
		"skin": Color("e5b280"), "sleeve": INDIGO, "cuff": Color("3b2416"),
		"pads": GOLD, "face": true, "beard": true, "hat_kind": "none", "cape": RED, "cape_end": 0.34,
		"held": ["bow", "spear", "oar"][variant]})
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = RED   # the cape goes round his neck, held by a gold clasp
	k.lathe(PackedVector2Array([Vector2(0.33, 1.36), Vector2(0.17, 1.55)]), 6, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.beam(Vector3(0.0, 1.38, -0.3), Vector3(0.12, 1.02, -0.31), 0.16, 0.05, Vector3.BACK)   # one end hangs on his chest
	k.tone = GOLD
	k.box(Vector3(0.17, 0.15, 0.08), Vector3(0, 1.41, -0.32))
	k.tone = Color("6b2a1c")   # the sheathed sword
	k.beam(Vector3(-0.34, 1.02, -0.45), Vector3(-0.44, 0.6, 0.6), 0.1, 0.07)
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.tone = Figure.INK
	k.lathe(PackedVector2Array([Vector2(0.305, 1.7), Vector2(0.3, 1.92), Vector2(0.12, 2.06)]), 8, Vector3(0, 0, 0.03))
	k.lathe(PackedVector2Array([Vector2(0.07, 2.02), Vector2(0.18, 2.18), Vector2(0.07, 2.35)]), 5, Vector3(0, 0, 0.07))
	k.tone = RED
	k.lathe(PackedVector2Array([Vector2(0.365, 1.77), Vector2(0.285, 1.96)]), 8)   # sloping, so that it shows from above
	k.tone = GOLD
	k.box(Vector3(0.17, 0.2, 0.08), Vector3(0, 1.89, -0.32))
	k.tone = RED
	Figure.ribbon(k, PackedVector3Array([Vector3(0.03, 1.86, 0.3), Vector3(0.22, 1.9, 0.62), Vector3(0.3, 1.74, 1.0)]), 0.1, 0.24)
	Figure.ribbon(k, PackedVector3Array([Vector3(-0.03, 1.84, 0.3), Vector3(-0.05, 1.5, 0.92)]), 0.1, 0.24)
	k.part(MeshKit.P_BODY)
