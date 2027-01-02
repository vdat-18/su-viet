extends RefCounted
## The small horse of the country and of the steppe riders: big head, short legs, thick neck, upright or falling mane.
## Sure: both local and Mongol horses are ponies, about 1.3 m at the shoulder; four of them stood at a relay station.
## Inferred: harness. The rider (1) belongs to no army by name: iron cap, dark coat, lance. He is part of the horse (beast_kit
## LOAD) and moves with it.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Beast := preload("res://src/view3d/beast_kit.gd")
const Modern := preload("res://src/view3d/modern_kit.gd")
const SIZE := Vector3(0.7, 1.9, 2.3)   # without the rider
const TRIS := 700
const VARIANTS := 3   # 0 saddled, no rider, 1 with rider and lance, 2 pack horse

const IVORY := Color("f3e7c4")


static func build(k: MeshKit, variant := 0) -> void:
	var coat: Color = [Color("a9602f"), Color("c9b08a"), Color("7c4a2c")][variant]
	var mane := Color("2f1d16") if variant != 1 else Color("f3e7c4")
	Beast.start(k, 0.86)
	Beast.legs(k, [Vector3(0.17, 0.86, -0.46), Vector3(0.17, 0.86, 0.54)], [0.14, 0.085, 0.06, 0.09], coat, coat.darkened(0.3) if variant != 1 else coat.lightened(0.3), Beast.INK, 0.06, 0.0, 4 if variant == 1 else 5)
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
	k.ball(0.11, Vector3(0, 1.32, -1.55), 6, 2, 0.95)
	k.tone = IVORY   # a blaze down the face
	Modern.mark(k, Vector3(0, 1.8, -1.06), Vector3(0, 1.48, -1.46), 0.09, Vector3(0, 0.8, -0.6), 0.05)
	for s: float in [-1.0, 1.0]:
		k.tone = coat
		Modern.leaf(k, Vector3(0.08 * s, 1.8, -0.96), Vector3(0.12 * s, 2.05, -0.98), 0.14, Vector3(0, 0, 1))
		k.tone = Beast.INK
		Modern.mark(k, Vector3(0.12 * s, 1.6, -1.27), Vector3(0.14 * s, 1.67, -1.12), 0.08, Vector3(s, 0, -0.2).normalized(), 0.05)
	if variant != 1:
		k.tone = Color("b8321f")   # bridle
		k.line = 0.0
		k.loft([_across(Vector3(0, 1.47, -1.36), 0.13, 0.16), _across(Vector3(0, 1.5, -1.31), 0.135, 0.17)])
		k.line = 1.0
	k.part(Beast.TAIL, Vector3(0, 1.22, 0.72))
	k.tone = mane
	k.tube(PackedVector3Array([Vector3(0, 1.22, 0.7), Vector3(0.02, 1.1, 0.92), Vector3(0.05, 0.55, 1.0)]), 0.07, 0.12, 4 if variant != 1 else 3)
	k.soft = 0.5
	k.part(Beast.LOAD, Vector3(0, 1.3, 0))
	if variant == 2:
		_load(k)
	elif variant == 0:
		_saddle(k)
	else:
		_rider(k)
	k.soft = 0.0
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
		k.lathe(PackedVector2Array([Vector2(0.24, 0.76), Vector2(0.34, 1.3)]), 6, Vector3(0.5 * s, 0, 0.04))
	k.tone = Color("efe2bd")
	for s: float in [-1.0, 1.0]:
		k.lathe(PackedVector2Array([Vector2(0.28, 1.26), Vector2(0.1, 1.46)]), 6, Vector3(0.5 * s, 0, 0.04))
	k.tone = Color("a9743a")
	k.beam(Vector3(-0.66, 1.42, 0.04), Vector3(0.66, 1.42, 0.04), 0.09, 0.09)
	k.tone = Color("c8964a")
	k.tube(PackedVector3Array([Vector3(0, 1.52, -0.3), Vector3(0, 1.52, 0.42)]), 0.15, -1.0, 6)


static func _rider(k: MeshKit) -> void:
	var coat := Color("5a4636")
	var skin := Color("d2a070")
	k.tone = Color("b8321f")   # saddle cloth
	k.loft([_arch(-0.3, 0.325, 0.9), _arch(0.38, 0.33, 0.9)])
	for s: float in [-1.0, 1.0]:
		k.tone = Color("3a2a22")
		k.beam(Vector3(0.12 * s, 1.48, 0.06), Vector3(0.38 * s, 1.16, -0.2), 0.2, 0.22, Vector3.FORWARD)
		k.beam(Vector3(0.38 * s, 1.2, -0.2), Vector3(0.38 * s, 0.66, -0.08), 0.17, 0.24, Vector3.FORWARD)
		k.tone = coat.lightened(0.1)
		var hand := Vector3(0.4, 1.74, -0.34) if s > 0.0 else Vector3(-0.2, 1.66, -0.46)
		k.beam(Vector3(0.33 * s, 2.12, 0.06), hand, 0.2, 0.2, Vector3.UP)
	k.tone = coat
	k.lathe(PackedVector2Array([Vector2(0.4, 1.38), Vector2(0.29, 1.62), Vector2(0.37, 2.02), Vector2(0.17, 2.24)]), 6, Vector3(0, 0, 0.06), Basis.from_scale(Vector3(1.1, 1, 0.85)))
	k.tone = skin
	k.lathe(PackedVector2Array([Vector2(0.2, 2.14), Vector2(0.29, 2.54)]), 6, Vector3(0, 0, 0.04))
	k.tone = Color("aaa598")
	k.lathe(PackedVector2Array([Vector2(0.38, 2.46), Vector2(0.31, 2.68), Vector2(0.05, 2.94)]), 5, Vector3(0, 0, 0.04))
	k.tone = Color("a9743a")
	k.beam(Vector3(0.4, 1.0, -0.1), Vector3(0.4, 3.3, -0.62), 0.08, 0.08, Vector3.FORWARD)
	k.tone = Color("dcdacb")
	k.cone(0.13, 0.5, Vector3(0.4, 3.24, -0.62), 4)
	k.tone = Color("c8321f")   # horsehair under the point
	k.lathe(PackedVector2Array([Vector2(0.13, -0.26), Vector2(0.05, 0.0)]), 5, Vector3(0.4, 3.24, -0.6))
