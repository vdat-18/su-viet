extends RefCounted
## Lưu Hoằng Tháo, the young prince who commands the Southern Han fleet; he stands on the stern of the flagship. As in his
## portrait of the game: indigo helmet rimmed with gold, long red plume, armour of gold plates, round indigo shoulders,
## green sleeves, red cape. The most gold on the screen. No beard: he is young. Invented, see docs/research/938-3d.md, B9.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(1.2, 2.8, 1.4)
const TRIS := 1100
const VARIANTS := 1
const GOLD := Color("f0b62f")
const RED := Color("c22f1c")
const INDIGO := Color("2b3a67")


static func build(k: MeshKit, _variant := 0) -> void:
	Figure.person(k, {"coat": RED, "hem": 0.46, "belt": INDIGO, "legs": Color("3b2416"), "shoes": Color("1f1a1c"), "skin": Color("f0c79a"),
		"sleeve": Color("3f6b3a"), "cuff": GOLD, "armor": GOLD, "cord": Color(0, 0, 0, 0), "rows": 2, "face": true,
		"hat_kind": "none", "cape": Color("9c2118"), "cape_end": 0.2, "held": "sword", "blade": 1.45})
	# ---- body: gold plates over both hips, round indigo shoulders, the knot of the cape
	k.part(MeshKit.P_TORSO, Figure.HIP)
	for s: float in [-1.0, 1.0]:
		k.tone = GOLD
		k.loft([_flap(s, 0.92, 0.33, 0.17), _flap(s, 0.48, 0.5, 0.25)])
	k.tone = RED
	k.lathe(PackedVector2Array([Vector2(0.34, 1.36), Vector2(0.17, 1.55)]), 8, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.box(Vector3(0.2, 0.17, 0.1), Vector3(0, 1.4, -0.3))
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_ARM_L if s < 0.0 else MeshKit.P_ARM_R, Figure.SHOULDER_L if s < 0.0 else Figure.SHOULDER_R)
		var at := Vector3(0.38 * s, 1.37, 0.0)
		var tilt := Basis(Vector3.BACK, -0.35 * s)
		k.tone = GOLD
		k.lathe(PackedVector2Array([Vector2(0.345, -0.2), Vector2(0.27, -0.05)]), 7, at, tilt)
		k.tone = INDIGO
		k.lathe(PackedVector2Array([Vector2(0.28, -0.09), Vector2(0.22, 0.1), Vector2(0.06, 0.2)]), 7, at, tilt)
	# ---- helmet: indigo bowl, gold rim and cheek guards, a knob, and the long plume
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.tone = INDIGO
	k.lathe(PackedVector2Array([Vector2(0.34, 1.84), Vector2(0.3, 2.03), Vector2(0.1, 2.2)]), 8)
	k.tone = GOLD
	k.lathe(PackedVector2Array([Vector2(0.395, 1.76), Vector2(0.31, 1.94)]), 8)   # sloping, so that it shows from above
	k.box(Vector3(0.16, 0.26, 0.09), Vector3(0, 1.94, -0.34))
	k.cone(0.1, 0.3, Vector3(0, 2.16, 0), 5)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0.07, 0.34, 0.24), Vector3(0.32 * s, 1.66, -0.02))
	k.tone = RED   # cloth under the helmet, over the neck
	k.box(Vector3(0.56, 0.4, 0.16), Vector3(0, 1.64, 0.24))
	k.part(MeshKit.P_CAPE, Vector3(0, 2.3, 0.02))
	k.tone = Color("dc3a20")
	k.loft(_plume())
	k.part(MeshKit.P_BODY)


## One edge of a hip plate at height y: `out` from the middle, half as long as `half`.
static func _flap(s: float, y: float, out: float, half: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(out * s, y, -half), Vector3((out + 0.07) * s, y, -half * 0.6), Vector3((out + 0.07) * s, y, half * 0.6), Vector3(out * s, y, half)])


## The plume: up, over and down the back, widest in the middle.
static func _plume() -> Array:
	var out := []
	for p: Array in [[0.0, 2.3, 0.05], [0.28, 2.62, 0.15], [0.68, 2.6, 0.2], [0.98, 2.28, 0.17], [1.16, 1.86, 0.02]]:
		var c := Vector3(0, p[1], p[0])
		var r: float = p[2]
		out.append(PackedVector3Array([c + Vector3(-r, 0, 0), c + Vector3(0, r * 0.8, r * 0.5), c + Vector3(r, 0, 0), c + Vector3(0, -r * 0.8, -r * 0.5)]))
	return out
