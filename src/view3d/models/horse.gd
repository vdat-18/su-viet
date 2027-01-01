extends RefCounted
## The small horse of the country and of the steppe riders: big head, short legs, thick neck, upright or falling mane.
## Sure: both local and Mongol horses are ponies, about 1.3 m at the shoulder; four of them stood at a relay station.
## Inferred: harness. The rider (1) belongs to no army by name: iron cap, dark coat, lance; an officer can sit at RIDER_AT.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Beast := preload("res://src/view3d/beast_kit.gd")
const Modern := preload("res://src/view3d/modern_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(0.7, 1.9, 2.3)   # without the rider
const TRIS := 600
const VARIANTS := 3   # 0 saddled, no rider, 1 with rider and lance, 2 pack horse
const RIDER_AT := Vector3(0, 0.84, 0.06)   # feet of a figure put in the saddle with stance "none" (he sits)

const IVORY := Color("f3e7c4")


static func build(k: MeshKit, variant := 0) -> void:
	var coat: Color = [Color("a9602f"), Color("c9b08a"), Color("7c4a2c")][variant]
	var mane := Color("2f1d16") if variant != 1 else Color("f3e7c4")
	Beast.start(k, 0.86)
	Beast.legs(k, [Vector3(0.17, 0.86, -0.46), Vector3(0.17, 0.86, 0.54)], [0.14, 0.085, 0.06, 0.09], coat, coat.darkened(0.3) if variant != 1 else coat.lightened(0.3), Beast.INK, 0.08)
	Beast.body(k, 0.86)
	k.tone = coat
	Beast.trunk(k, [[-0.72, 1.14, 0.17, 0.25], [-0.5, 1.07, 0.27, 0.31], [0.0, 1.03, 0.29, 0.29], [0.48, 1.07, 0.29, 0.3], [0.74, 1.12, 0.15, 0.2]])
	# the neck goes up and forward: sections across it
	k.loft([_across(Vector3(0, 1.66, -1.02), 0.1, 0.2), _across(Vector3(0, 1.4, -0.82), 0.14, 0.24), _across(Vector3(0, 1.1, -0.56), 0.2, 0.33)])
	k.tone = mane
	k.loft([_across(Vector3(0, 1.84, -0.95), 0.05, 0.12), _across(Vector3(0, 1.62, -0.66), 0.06, 0.13), _across(Vector3(0, 1.34, -0.4), 0.04, 0.1)])
	Beast.head(k, Vector3(0, 1.66, -0.98))
	k.tone = coat
	Beast.trunk(k, [[-1.56, 1.34, 0.09, 0.09], [-1.4, 1.42, 0.1, 0.13], [-1.14, 1.6, 0.14, 0.19], [-0.92, 1.68, 0.11, 0.16]], 7)
	k.tone = coat.darkened(0.35)
	k.ball(0.1, Vector3(0, 1.32, -1.56), 6, 3, 0.9)
	k.tone = IVORY   # a blaze down the face
	Modern.mark(k, Vector3(0, 1.8, -1.06), Vector3(0, 1.48, -1.46), 0.09, Vector3(0, 0.8, -0.6), 0.05)
	for s: float in [-1.0, 1.0]:
		k.tone = coat
		Modern.leaf(k, Vector3(0.08 * s, 1.8, -0.96), Vector3(0.12 * s, 2.05, -0.98), 0.14, Vector3(0, 0, 1))
		Beast.eye(k, Vector3(0.125 * s, 1.62, -1.2), 0.035, Vector3(s, 0, 0))
	k.tone = Color("b8321f")   # bridle
	k.line = 0.0
	k.loft([_across(Vector3(0, 1.47, -1.36), 0.13, 0.16), _across(Vector3(0, 1.5, -1.31), 0.135, 0.17)])
	k.line = 1.0
	Beast.loose(k, Vector3(0, 1.22, 0.72))
	k.tone = mane
	k.tube(PackedVector3Array([Vector3(0, 1.22, 0.7), Vector3(0.02, 1.1, 0.92), Vector3(0.05, 0.55, 1.0)]), 0.06, 0.11, 5)
	Beast.body(k, 0.86)
	if variant == 2:
		_load(k)
	else:
		_saddle(k)
	if variant == 1:
		_rider(k)
	k.part(MeshKit.P_BODY)


## A cut across a neck that leans forward by about 45 degrees.
static func _across(c: Vector3, half: float, deep: float) -> PackedVector3Array:
	var d := Vector3(0, 0.55, 0.83) * deep
	return PackedVector3Array([c - d, c + Vector3(half, 0, 0) - d * 0.3, c + Vector3(half * 0.8, 0, 0) + d * 0.6, c + d, c + Vector3(-half * 0.8, 0, 0) + d * 0.6, c + Vector3(-half, 0, 0) - d * 0.3])


static func _saddle(k: MeshKit) -> void:
	k.tone = Color("b8321f")   # the cloth
	k.loft([_arch(-0.3, 0.325, 0.86), _arch(0.36, 0.33, 0.86)])
	k.tone = Color("5e3a22")
	k.loft([_arch(-0.16, 0.26, 1.2, 0.07), _arch(0.24, 0.26, 1.2, 0.07)])
	k.box(Vector3(0.28, 0.16, 0.08), Vector3(0, 1.46, -0.17))
	k.box(Vector3(0.34, 0.14, 0.08), Vector3(0, 1.45, 0.25))


## Something lying over his back at z, down to `low` on both sides.
static func _arch(z: float, half: float, low: float, up := 0.0) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-half, low, z), Vector3(-half * 0.93, 1.22 + up, z), Vector3(-0.1, 1.35 + up, z), Vector3(0.1, 1.35 + up, z), Vector3(half * 0.93, 1.22 + up, z), Vector3(half, low, z)])


## Two baskets and a roll of matting.
static func _load(k: MeshKit) -> void:
	k.tone = Color("d8b56a")
	for s: float in [-1.0, 1.0]:
		k.lathe(PackedVector2Array([Vector2(0.24, 0.76), Vector2(0.33, 1.3)]), 8, Vector3(0.5 * s, 0, 0.04))
	k.tone = Color("efe2bd")
	for s: float in [-1.0, 1.0]:
		k.ball(0.28, Vector3(0.5 * s, 1.32, 0.04), 7, 3, 0.55)
	k.tone = Color("a9743a")
	k.beam(Vector3(-0.66, 1.42, 0.04), Vector3(0.66, 1.42, 0.04), 0.09, 0.09)
	k.tone = Color("c8964a")
	k.tube(PackedVector3Array([Vector3(0, 1.52, -0.3), Vector3(0, 1.52, 0.42)]), 0.15, -1.0, 7)


static func _rider(k: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:   # his legs hug the horse: part of the horse, not of his figure
		k.tone = Color("4a3a2c")
		k.beam(Vector3(0.12 * s, 1.46, 0.02), Vector3(0.36 * s, 1.16, -0.2), 0.2, 0.2, Vector3.FORWARD)
		k.tone = Color("2a1c1c")
		k.beam(Vector3(0.36 * s, 1.2, -0.2), Vector3(0.36 * s, 0.74, -0.06), 0.17, 0.18, Vector3.FORWARD)
		k.box(Vector3(0.18, 0.13, 0.34), Vector3(0.36 * s, 0.7, -0.14))
	var wide := Basis.from_scale(Figure.WIDE)
	k.place(func(m: MeshKit) -> void:
		m.stance = Figure.STANCE["none"]
		var coat := Color("5a4636")
		Troop.chest(m, coat, PackedVector2Array([Vector2(0.36, 0.82), Vector2(0.29, 1.0), Vector2(0.35, 1.3), Vector2(0.17, 1.52)]), 7)
		m.tone = Color("d9a12b")
		m.lathe(PackedVector2Array([Vector2(0.32, 0.94), Vector2(0.32, 1.03)]), 6, Vector3.ZERO, wide)
		Troop.arms(m, coat, coat.darkened(0.2), Color("d2a070"), 0.2)
		Troop.head(m, Color("d2a070"))
		m.tone = Color("a29d90")
		m.lathe(PackedVector2Array([Vector2(0.36, 1.76), Vector2(0.31, 1.95), Vector2(0.05, 2.2)]), 7)
		m.part(MeshKit.P_HELD, Figure.SHOULDER_R)
		m.tone = Color("8a5a2e")
		m.beam(Figure.HAND_R + Vector3(0, -0.5, 0), Figure.HAND_R + Vector3(0, 1.5, 0), 0.07, 0.07, Vector3.FORWARD)
		m.tone = Troop.IRON
		m.lathe(PackedVector2Array([Vector2(0.04, 1.45), Vector2(0.11, 1.62), Vector2(0.005, 2.0)]), 4, Figure.HAND_R)
	, RIDER_AT)
