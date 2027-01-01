extends RefCounted
## What floats on the water (or lies on the ground) to be picked up. Seen from above and turning, so each one is told by its
## upper side: the pale skin of a drum with its two sticks, a white ball of rice on a green leaf, an open scroll.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(1.9, 1.6, 1.9)
const TRIS := 400
const VARIANTS := 3   # 0 = drum (special attack), 1 = rice ball (health), 2 = scroll (a fact)

const RED := Color("c8351f")
const GOLD := Color("e8b43a")
const PAPER := Color("fbf0d2")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0: _drum(k)
		1: _rice(k)
		2: _scroll(k)


static func _drum(k: MeshKit) -> void:
	k.tone = RED
	k.lathe(PackedVector2Array([Vector2(0.72, 0.0), Vector2(1.0, 0.36), Vector2(1.0, 0.72), Vector2(0.86, 1.06)]), 10)
	k.tone = GOLD
	k.lathe(PackedVector2Array([Vector2(0.94, 0.98), Vector2(0.92, 1.12)]), 10)
	k.tone = PAPER
	k.lathe(PackedVector2Array([Vector2(0.84, 1.08), Vector2(0.82, 1.18)]), 10)
	k.line = 0.0
	k.tone = RED
	k.lathe(PackedVector2Array([Vector2(0.26, 1.16), Vector2(0.25, 1.205)]), 8)
	k.line = 1.0
	k.line = 0.6
	for s: float in [-1.0, 1.0]:   # the sticks, side by side, out over the rim
		k.tone = Color("8a5a2e")
		k.beam(Vector3(0.3 * s, 1.25, 0.95), Vector3(0.3 * s + 0.22, 1.25, -0.2), 0.1, 0.1)
		k.tone = RED
		k.ball(0.15, Vector3(0.3 * s + 0.24, 1.27, -0.28), 5, 3)
	k.line = 1.0


static func _rice(k: MeshKit) -> void:
	k.tone = Color("4f8a3e")
	# a square of banana leaf, its corners folded up
	k.lathe(PackedVector2Array([Vector2(0.45, 0.0), Vector2(0.8, 0.14)]), 8)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		var e := Vector3(-sin(a), 0, cos(a)) * 0.5
		k.tone = Color("5f9a48") if i % 2 == 0 else Color("437a36")
		var p := [d * 0.55 - e + Vector3(0, 0.1, 0), d * 0.55 + e + Vector3(0, 0.1, 0), d * 1.22 + Vector3(0, 0.44, 0)]
		k.solid(PackedVector3Array([p[0], p[1], p[2], p[0] + Vector3(0, 0.1, 0), p[1] + Vector3(0, 0.1, 0), p[2] + Vector3(0, 0.1, 0)]),
			PackedInt32Array([0, 1, 2, 3, 5, 4, 0, 4, 1, 0, 3, 4, 1, 5, 2, 1, 4, 5, 2, 3, 0, 2, 5, 3]))
	k.tone = Color("fffaf0")
	k.ball(0.66, Vector3(0, 0.72, 0), 8, 4, 0.92)
	k.line = 0.0
	k.tone = Color("3b2416")   # sesame
	for q: Vector3 in [Vector3(0.18, 0.56, 0.2), Vector3(-0.22, 0.56, 0.12), Vector3(0.02, 0.6, -0.2), Vector3(0.34, 0.42, -0.14), Vector3(-0.3, 0.42, -0.24), Vector3(-0.08, 0.46, 0.38)]:
		k.box(Vector3(0.09, 0.05, 0.06), Vector3(0, 0.72, 0) + q)
	k.line = 1.0


static func _scroll(k: MeshKit) -> void:
	k.tone = PAPER
	var ribs := []
	for i in 5:   # it will not lie flat
		var x := lerpf(0.68, -0.68, i / 4.0)
		var y := 0.5 + 0.1 * cos(x * 4.2)
		ribs.append(PackedVector3Array([Vector3(x, y, -0.56), Vector3(x, y, 0.56), Vector3(x, y + 0.07, 0.56), Vector3(x, y + 0.07, -0.56)]))
	k.loft(ribs)
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	for s: float in [-1.0, 1.0]:
		k.tone = Color("ecd59c")
		k.lathe(PackedVector2Array([Vector2(0.24, -0.58), Vector2(0.24, 0.58)]), 8, Vector3(0.78 * s, 0.56, 0), flat)
		k.tone = RED
		for e: float in [-1.0, 1.0]:
			k.lathe(PackedVector2Array([Vector2(0.15, -0.13), Vector2(0.15, 0.13)]), 6, Vector3(0.78 * s, 0.56, 0.7 * e), flat)
	k.line = 0.0   # a painting: a hill, its water, a red seal; no writing
	k.tone = Color("3f6b6b")
	k.solid(PackedVector3Array([Vector3(-0.42, 0.66, -0.02), Vector3(0.16, 0.66, -0.02), Vector3(-0.1, 0.66, -0.42), Vector3(-0.1, 0.71, -0.1)]), PackedInt32Array([0, 1, 2, 0, 3, 1, 1, 3, 2, 2, 3, 0]))
	k.box(Vector3(0.86, 0.04, 0.06), Vector3(0, 0.66, 0.14))
	k.box(Vector3(0.6, 0.04, 0.06), Vector3(0.1, 0.66, 0.28))
	k.tone = RED
	k.box(Vector3(0.2, 0.05, 0.2), Vector3(0.36, 0.66, -0.28))
	k.line = 1.0
