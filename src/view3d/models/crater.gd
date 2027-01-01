extends RefCounted
## What breaks the southern road (ep25b): 0 a crater, a rim of thrown-up earth round a dark hole, clods about it; 1 the flood of a
## forest stream across the road: brown water, two trunks stuck in it, foam at its head. Nobody lies there and nothing says
## who did it. Flat enough to walk over (the hole is a dark floor, the ground is flat): rim 0.9 m, trunks 0.8 m.
## Radius about 4 m (0) and 5.4 m (1), as the rules draw them. Invented: the shapes. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(11, 1.7, 10.5)
const TRIS := 420
const VARIANTS := 2
const EARTH := Color("9a6238")
const PALE := Color("c08a54")
const DARK := Color("3a2618")
const DEEP := Color("241710")
const WATER := Color("94703f")
const SHINE := Color("dcc79a")
const WOOD := Color("7a5230")


static func build(k: MeshKit, variant := 0) -> void:
	if variant == 0:
		_crater(k)
	else:
		_washout(k)


static func _round(r: float, y: float, n: int, salt: float, deep := 0.86) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a := -TAU * i / n
		var w := 1.0 + 0.09 * sin(i * 2.4 + salt) + 0.05 * sin(i * 5.1 + salt)
		out.append(Vector3(cos(a) * r * w, y, sin(a) * r * w * deep))
	return out


static func _crater(k: MeshKit) -> void:
	k.line = 0.0
	k.tone = DARK
	k.loft([_round(2.9, 0.0, 12, 1.0), _round(2.7, 0.10, 12, 1.0)])
	k.tone = DEEP
	k.loft([_round(1.7, 0.08, 10, 2.0), _round(1.5, 0.16, 10, 2.0)])
	k.line = 1.0
	for i in 9:          # the rim, in lumps: highest where the earth was thrown
		var a := TAU * i / 9.0 + 0.2
		var h := 0.62 + 0.3 * sin(i * 1.9)
		k.tone = PALE if i % 3 == 0 else EARTH
		var at := Vector3(cos(a) * 3.35, 0, sin(a) * 2.9)
		var along := Vector3(-sin(a), 0, cos(a)) * 1.45
		var out := Vector3(cos(a), 0, sin(a))
		k.loft([PackedVector3Array([at - along - out * 0.55 + Vector3(0, -0.1, 0), at - along * 0.9 + Vector3(0, h * 0.55, 0), at - along + out * 0.9 + Vector3(0, -0.1, 0)]),
			PackedVector3Array([at - out * 0.75 + Vector3(0, -0.1, 0), at + Vector3(0, h, 0), at + out * 1.35 + Vector3(0, -0.1, 0)]),
			PackedVector3Array([at + along - out * 0.55 + Vector3(0, -0.1, 0), at + along * 0.9 + Vector3(0, h * 0.5, 0), at + along + out * 0.9 + Vector3(0, -0.1, 0)])])
	for q: Array in [[4.9, 1.2, 0.34], [-4.6, -1.7, 0.42], [1.3, 4.3, 0.3], [-2.9, 3.6, 0.38], [3.4, -3.6, 0.32]]:
		k.tone = EARTH.darkened(0.12)
		k.ball(q[2], Vector3(q[0], q[2] * 0.5, q[1]), 5, 3, 0.8)


static func _washout(k: MeshKit) -> void:
	k.line = 0.7
	k.tone = EARTH.darkened(0.25)
	k.loft([_round(5.5, -0.05, 16, 0.4, 0.8), _round(5.2, 0.12, 16, 0.4, 0.8)])
	k.line = 0.0
	k.tone = WATER
	k.loft([_round(4.9, 0.1, 16, 0.4, 0.8), _round(4.75, 0.2, 16, 0.4, 0.8)])
	k.tone = WATER.darkened(0.28)
	k.loft([_round(2.6, 0.18, 10, 3.0, 0.6), _round(2.5, 0.26, 10, 3.0, 0.6)])
	k.tone = SHINE
	for q: Array in [[-2.6, -1.9, 1.5], [1.4, -2.5, 1.2], [2.9, 0.6, 1.3], [-3.2, 1.0, 1.1], [0.2, 2.6, 1.6], [-0.6, 0.2, 1.3]]:   # carved waves
		k.beam(Vector3(q[0] - q[2] * 0.5, 0.29, q[1] + 0.14), Vector3(q[0], 0.31, q[1]), 0.16, 0.06)
		k.beam(Vector3(q[0], 0.31, q[1]), Vector3(q[0] + q[2] * 0.5, 0.29, q[1] + 0.14), 0.16, 0.06)
	k.line = 1.0
	for q: Array in [[Vector3(-3.3, 0.35, 1.9), Vector3(2.6, 0.5, -0.9), 0.36], [Vector3(-0.8, 0.3, -2.9), Vector3(3.9, 0.45, 1.5), 0.28]]:
		k.tone = WOOD
		k.tube(PackedVector3Array([q[0], (q[0] + q[1]) * 0.5 + Vector3(0, 0.12, 0), q[1]]), q[2], q[2] * 0.75, 6)
	k.tone = Color("5d7a3a")      # a branch still green
	k.ball(0.75, Vector3(3.5, 0.75, -1.2), 6, 3, 0.7)
