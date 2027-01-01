extends RefCounted
## What carries the rice: 0 an ox cart with two big spoked wheels, no springs and no box body (all ages before the
## railway; the ox walks with action 1), 1 a bamboo raft with sacks, water line at y = 0, 2 the pack bicycle of the porters
## of 1954: sure are the bamboo that lengthens the handlebar, the upright behind the saddle and the loads hung on both sides;
## nobody is drawn with it. Goes towards -Z. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(4, 3.4, 7.6)
const TRIS := 400
const VARIANTS := 3
const WOOD := Color("8a5a30")
const DARK := Color("4a2f1c")
const PALE := Color("d0a15c")
const SACK := Color("ead8ab")
const BAMBOO := Color("b5ab4e")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: _ox_cart(k, h)
		1: _raft(k, h)
		_: _bicycle(k, h)


static func _ox_cart(k: MeshKit, h: Hazard) -> void:
	h.ox(Vector3(0, 0, -2.0), Color("c08a52"))
	for s: float in [-1.0, 1.0]:
		h.wheel(Vector3(1.5 * s, 1.15, 1.9), 1.15, 0.2, DARK, PALE, 2, 8)
		k.tone = WOOD
		k.beam(Vector3(0.72 * s, 1.35, 3.7), Vector3(0.72 * s, 1.6, -2.6), 0.17, 0.2)
		k.beam(Vector3(1.08 * s, 1.95, 0.25), Vector3(1.08 * s, 1.95, 3.65), 0.12, 0.75)
	k.tone = WOOD
	k.box(Vector3(2.3, 0.18, 3.5), Vector3(0, 1.5, 1.95))
	k.tone = DARK   # the yoke
	k.beam(Vector3(-0.95, 2.55, -2.6), Vector3(0.95, 2.55, -2.6), 0.22, 0.22)
	var i := 0
	for p: Array in [[-0.5, 1.95, 1.05], [0.5, 1.95, 1.15], [-0.45, 1.95, 2.75], [0.5, 2.0, 2.7]]:
		h.sack(Vector3(p[0], p[1], p[2]), Vector3(0.58, 0.48, 0.86), SACK if i % 2 == 0 else Color("d9bf85"), 0.2 * (i - 2))
		i += 1


static func _raft(k: MeshKit, h: Hazard) -> void:
	for i in 7:
		k.tone = BAMBOO if i % 2 == 0 else Color("9c9140")
		var x := -1.65 + 0.55 * i
		k.tube(PackedVector3Array([Vector3(x, 0.14, 2.9 - 0.25 * (i % 2)), Vector3(x, 0.14, -2.5), Vector3(x, 0.42, -3.2 + 0.2 * (i % 3))]), 0.28, 0.22, 5)
	k.tone = DARK
	for z: float in [-1.9, 0.2, 2.1]:
		k.beam(Vector3(-1.95, 0.46, z), Vector3(1.95, 0.46, z), 0.18, 0.14)
	var i := 0
	for p: Array in [[-0.75, 0.9, -1.2], [0.7, 0.9, -1.1], [-0.7, 0.9, 0.45], [0.75, 0.9, 0.55], [0.0, 1.55, -0.35]]:
		h.sack(Vector3(p[0], p[1], p[2]), Vector3(0.72, 0.5, 0.85), SACK if i % 2 == 0 else Color("d9bf85"), 0.25 * (i - 2))
		i += 1
	k.tone = Color("a4472f")   # a jar
	k.lathe(PackedVector2Array([Vector2(0.3, 0.5), Vector2(0.5, 0.95), Vector2(0.28, 1.35), Vector2(0.36, 1.5)]), 7, Vector3(0.9, 0, 1.85))
	k.tone = BAMBOO
	k.tube(PackedVector3Array([Vector3(-1.5, 0.1, 2.9), Vector3(-1.35, 3.4, 1.6)]), 0.09, 0.06, 4)   # the pole, stuck in the rear


static func _bicycle(k: MeshKit, h: Hazard) -> void:
	for z: float in [-1.15, 1.15]:
		k.tone = Color("2b2422")   # tyre, and the pale disc of light between the spokes
		k.lathe(PackedVector2Array([Vector2(0.78, -0.07), Vector2(0.78, 0.07)]), 10, Vector3(0, 0.78, z), Basis(Vector3.BACK, PI * 0.5))
		for s: float in [-1.0, 1.0]:
			k.line = 0.0
			k.tone = Color("cfc6ae")
			k.lathe(PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.62, 0.02)]), 8, Vector3(0.09 * s, 0.78, z), Basis(Vector3.BACK, -PI * 0.5 * s))
			for i in 2:
				var a := PI * i / 2.0 + 0.5
				var d := Vector3(0, sin(a), cos(a)) * 0.62
				h.stroke(PackedVector3Array([Vector3(0.11 * s, 0.78, z) - d, Vector3(0.11 * s, 0.78, z) + d]), PackedVector3Array([Vector3(s, 0, 0)]), 0.06, 0.06, Color("5a5048"), 0.02)
			k.line = 1.0
	k.tone = Color("3f5a49")
	for q: Array in [[Vector3(0, 0.78, 1.15), Vector3(0, 1.55, 0.55)], [Vector3(0, 0.78, 1.15), Vector3(0, 0.62, 0.1)], [Vector3(0, 0.62, 0.1), Vector3(0, 1.6, 0.6)], [Vector3(0, 0.62, 0.1), Vector3(0, 1.45, -0.75)], [Vector3(0, 1.5, 0.5), Vector3(0, 1.5, -0.75)], [Vector3(0, 0.78, -1.15), Vector3(0, 1.85, -0.72)]]:
		k.beam(q[0], q[1], 0.09, 0.09, Vector3.RIGHT)
	k.tone = BAMBOO   # the bar made longer, the upright behind the saddle
	k.beam(Vector3(-1.25, 1.9, -0.5), Vector3(0.4, 1.9, -0.75), 0.1, 0.1)
	k.beam(Vector3(0, 0.8, 1.0), Vector3(-0.1, 2.9, 0.95), 0.12, 0.12, Vector3.BACK)
	for s: float in [-1.0, 1.0]:   # the load, tied across the frame on both sides
		h.sack(Vector3(0.48 * s, 1.1, 0.45), Vector3(0.38, 0.62, 0.95), Color("c8a560"))
		h.sack(Vector3(0.42 * s, 1.75, 0.5), Vector3(0.36, 0.42, 0.8), SACK, 0.1 * s)
	h.sack(Vector3(0, 2.25, 0.35), Vector3(0.5, 0.36, 0.85), Color("8f9a5a"))
