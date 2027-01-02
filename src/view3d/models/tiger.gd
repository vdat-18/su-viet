extends RefCounted
## The tiger of the forest edge (00, 19c), in the manner of the Hàng Trống prints: big head, round eyes, white cheeks, tail in
## a curve over the back. Sure: orange coat, black stripes, pale belly, round ears, an Indochinese male is about 2.8 m long.
## Invented: its part in the battle. It runs away at the end; no blood, no writing on its brow.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Beast := preload("res://src/view3d/beast_kit.gd")
const Modern := preload("res://src/view3d/modern_kit.gd")
const SIZE := Vector3(0.9, 1.5, 3.0)   # life size; the battle makes it a boss
const TRIS := 800
const VARIANTS := 1

const FUR := Color("ee8a24")
const PALE := Color("fbeecb")
const BLACK := Color("21140d")
# z, height of the middle, half width, half height, narrowing below
const BODY := [[-0.86, 0.93, 0.2, 0.25, 0.3], [-0.6, 0.92, 0.3, 0.35, 0.3], [-0.1, 0.86, 0.29, 0.29, 0.3], [0.38, 0.88, 0.29, 0.29, 0.35], [0.72, 0.9, 0.25, 0.27, 0.3], [0.95, 0.93, 0.1, 0.13, 0.2]]
const SKULL := [[-1.42, 1.1, 0.2, 0.16, 0.0], [-1.26, 1.15, 0.33, 0.27, 0.1], [-1.0, 1.17, 0.35, 0.3, 0.1], [-0.78, 1.1, 0.24, 0.24, 0.1]]


static func build(k: MeshKit, _variant := 0) -> void:
	Beast.start(k, 0.82)
	Beast.legs(k, [Vector3(0.2, 0.82, -0.6), Vector3(0.2, 0.82, 0.62)], [0.17, 0.12, 0.1, 0.13], FUR, FUR, PALE, 0.07, 0.34)
	for i in 4:   # rings on the legs
		var s := -1.0 if i % 2 == 0 else 1.0
		var hip := Vector3(0.2 * s, 0.82, -0.6 if i < 2 else 0.62)
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, hip, 0.5 if i >= 2 else 0.0)
		k.tone = BLACK
		k.line = 0.0
		k.tube(PackedVector3Array([hip + Vector3(0, -0.36, 0.0 if i < 2 else -0.045), hip + Vector3(0, -0.44, 0.0 if i < 2 else -0.06)]), 0.147, 0.14, 5)
		k.line = 1.0
	Beast.body(k, 0.82)
	k.tone = FUR
	Beast.trunk(k, BODY)
	k.tone = PALE   # the belly, a plate under him
	k.line = 0.0
	Beast.trunk(k, [[-0.72, 0.68, 0.13, 0.07], [-0.1, 0.63, 0.2, 0.09], [0.6, 0.7, 0.14, 0.07]], 6)
	k.line = 1.0
	k.tone = BLACK
	for i in 7:
		var z := -0.62 + 0.235 * i
		Beast.stripe(k, BODY, z, 0, 0.95, 0.1, 0.0)
		if i < 6:
			for c: int in [2, 6]:
				Beast.stripe(k, BODY, z + 0.1, c, 0.85, 0.09, 0.05 if c == 2 else -0.05)
	# ---- head: larger than life, as in the prints
	var was := k.xf
	k.xf = k.xf * Transform3D(Basis.from_scale(Vector3.ONE * 1.2), Vector3(0, -0.2, 0.2))
	Beast.head(k, Vector3(0, 1.05, -0.8))
	k.tone = FUR
	Beast.trunk(k, SKULL)
	k.tone = PALE
	for s: float in [-1.0, 1.0]:   # cheeks in points, like a ruff
		k.loft([PackedVector3Array([Vector3(0.14 * s, 1.02, -1.36), Vector3(0.3 * s, 1.2, -1.28), Vector3(0.3 * s, 0.9, -1.24)]),
			PackedVector3Array([Vector3(0.2 * s, 1.0, -1.1), Vector3(0.48 * s, 1.16, -1.02), Vector3(0.43 * s, 0.82, -1.02)])])
		k.ball(0.12, Vector3(0.09 * s, 1.03, -1.46), 6, 2, 0.9)
	k.box(Vector3(0.2, 0.1, 0.2), Vector3(0, 0.9, -1.36))
	k.tone = Color("c8402a")
	k.line = 0.0
	k.box(Vector3(0.17, 0.06, 0.06), Vector3(0, 0.955, -1.48))
	k.tone = Color("fffbe8")   # two teeth
	for s: float in [-1.0, 1.0]:
		k.lathe(PackedVector2Array([Vector2(0.004, -0.11), Vector2(0.03, 0.0)]), 3, Vector3(0.075 * s, 0.98, -1.54))
	k.line = 1.0
	k.tone = BLACK
	k.loft([PackedVector3Array([Vector3(-0.07, 1.14, -1.56), Vector3(0.07, 1.14, -1.56), Vector3(0, 1.07, -1.56)]), PackedVector3Array([Vector3(-0.07, 1.16, -1.42), Vector3(0.07, 1.16, -1.42), Vector3(0, 1.07, -1.42)])])
	for s: float in [-1.0, 1.0]:
		k.line = 0.6
		k.tone = Color("ffd83a")
		k.lathe(PackedVector2Array([Vector2(0.095, 0.0), Vector2(0.07, 0.06)]), 7, Vector3(0.15 * s, 1.28, -1.32), Basis(Vector3.UP, -0.45 * s) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.25))
		k.line = 0.0
		k.tone = BLACK
		Beast._dot(k, Vector3(0.16 * s, 1.285, -1.385), 0.055, Vector3(0.3 * s, 0.1, -1).normalized())
		Modern.mark(k, Vector3(0.05 * s, 1.35, -1.36), Vector3(0.27 * s, 1.45, -1.2), 0.07, Vector3(0, 0.6, -0.8), 0.025)
		k.line = 1.0
		k.tone = FUR
		k.lathe(PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.12, 0.08)]), 7, Vector3(0.25 * s, 1.47, -0.98), Basis(Vector3.RIGHT, -PI * 0.5))
		k.line = 0.0
		k.tone = BLACK
		Beast._dot(k, Vector3(0.25 * s, 1.47, -1.07), 0.085, Vector3(0, 0.2, -1).normalized())
		k.line = 1.0
	k.tone = BLACK
	for z: float in [-1.2, -1.06, -0.92]:
		Beast.stripe(k, SKULL, z, 0, 0.9, 0.075)
	for c: int in [2, 6]:
		Beast.stripe(k, SKULL, -0.98, c, 0.8, 0.07)
	k.xf = was
	# ---- tail: up and over in the S of the prints
	k.part(Beast.TAIL, Vector3(0, 0.95, 0.9))
	var path := [Vector3(0, 0.95, 0.88), Vector3(0, 0.9, 1.18), Vector3(0.03, 1.08, 1.42), Vector3(0.05, 1.38, 1.42), Vector3(0.03, 1.58, 1.24), Vector3(0, 1.62, 1.02)]
	for i in 5:
		k.tone = FUR if i % 2 == 0 and i < 4 else BLACK
		k.tube(PackedVector3Array([path[i], path[i + 1]]), 0.08, 0.077, 4)
	k.soft = 0.0
	k.part(MeshKit.P_BODY)
