extends RefCounted
## The water folk that Thuy Tinh leads in the legend, each on a wave of its own: 0 carp (light), 1 turtle that spits water
## (shoots), 2 crocodile (heavy). The chronicle tells that he brought the creatures of the water and that they fled from the
## arrows; which creatures and how they look is invented here, after folk prints of carp and turtle. No real monster is meant.
## Water line at y = 0, metres of the scene. Golden eyes, as the sheet of ep01 asks.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(3.4, 3.4, 6)
const TRIS := 400
const VARIANTS := 3
const GOLD := Color("f2c14e")
const SEA := Color("2f6f8f")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: h.larger(_carp, 1.3)
		1: _turtle(k, h)
		_: _crocodile(k, h)
	h.still()


## Leaping off the crest, bent like the carp of the New Year prints.
static func _carp(k: MeshKit, h: Hazard) -> void:
	h.drift(0.1, 0.0)
	h.breaker(Vector3(0, -0.15, 0.75), Vector3(3.0, 1.35, 2.1), SEA, 4, 3, 0)
	h.drift(0.1, 0.25)
	var back := [[Vector3(0, 2.35, 1.5), 0.1, 0.26], [Vector3(0, 1.75, 1.0), 0.24, 0.34], [Vector3(0, 1.6, 0.25), 0.44, 0.6], [Vector3(0, 1.8, -0.55), 0.46, 0.62], [Vector3(0, 2.25, -1.15), 0.34, 0.42], [Vector3(0, 2.5, -1.45), 0.16, 0.18]]
	h.body(back, Color("3f8f86"), 6)
	var low := []
	for b: Array in back:
		low.append([b[0] + Vector3(0, -0.13, -0.04), b[1] * 0.93, b[2] * 0.93])
	h.body(low, Color("f1dfae"), 6)
	var fin := Color("d9682e")
	h.cut(PackedVector2Array([Vector2(0, 0.15), Vector2(0.95, 0.75), Vector2(0.5, 0.0), Vector2(0.85, -0.75), Vector2(0, -0.15)]), Vector3(0, 2.3, 1.4), Vector3(0, 0.75, 0.66), Vector3(0.45, 0.6, -0.66), 0.1, fin)
	h.cut(PackedVector2Array([Vector2(-0.75, 0), Vector2(-0.35, 0.55), Vector2(0.55, 0.28), Vector2(0.75, -0.1)]), Vector3(0, 2.2, 0.0), Vector3(0, -0.06, 1), Vector3(0, 1, 0.1), 0.1, fin)
	for s: float in [-1.0, 1.0]:
		h.leaf(Vector3(0.72 * s, 1.55, -0.55), Vector3(0.42 * s, -0.28, 0.1), Vector3(0, -0.1, 0.26), fin)
		h.eye(Vector3(0.27 * s, 2.34, -1.1), Vector3(s, 0.45, -0.3), 0.16, GOLD)
		for i in 2:   # scales, as strokes
			var at := Vector3(0.43 * s, 1.95 - 0.1 * i, -0.6 + 0.42 * i)
			h.stroke(PackedVector3Array([at + Vector3(-0.1 * s, 0.24, 0.02), at + Vector3(0.03 * s, 0, 0.14), at + Vector3(-0.05 * s, -0.25, 0.02)]), PackedVector3Array([Vector3(s, 0.3, 0)]), 0.08, 0.08, Color("f1dfae"), 0.05)


static func _turtle(k: MeshKit, h: Hazard) -> void:
	h.drift(0.1, 0.0)
	h.breaker(Vector3(0, -0.3, 0.55), Vector3(3.4, 1.35, 2.6), SEA, 4, 3, 0)
	h.drift(0.1, 0.25)
	var c := Vector3(0, 1.25, 0.3)
	var r := Vector3(1.3, 0.85, 1.45)
	var lean := Basis(Vector3.RIGHT, 0.2)
	k.tone = Color("e6c88a")   # rim of the shell
	k.lathe(PackedVector2Array([Vector2(1.3, -0.2), Vector2(1.42, -0.02), Vector2(1.2, 0.14)]), 8, c, lean * Basis.from_scale(Vector3(1, 1, 1.1)))
	h.blob(c, r, Color("5c7036"), 8, 4, 0.3, lean)
	var ring := PackedVector3Array()
	var out := PackedVector3Array()
	for i in 7:   # the plates: a six-sided one in the middle, lines out of its corners
		var a := TAU * i / 6.0
		var d := Vector3(cos(a) * 0.52, 0.86, sin(a) * 0.52)
		ring.append(c + lean * (d * r * 1.02))
		out.append(lean * d)
		if i < 6:
			var e := Vector3(cos(a) * 0.93, 0.34, sin(a) * 0.93)
			h.stroke(PackedVector3Array([c + lean * (d * r * 1.02), c + lean * (e * r * 1.0)]), PackedVector3Array([lean * (d + e)]), 0.09, 0.09, Color("2f3d1e"), 0.06)
	h.stroke(ring, out, 0.1, 0.1, Color("2f3d1e"), 0.07)
	var skin := Color("a3a84e")
	h.body([[Vector3(0, 1.25, -0.9), 0.26, 0.26], [Vector3(0, 1.75, -1.5), 0.24, 0.22], [Vector3(0, 2.15, -1.75), 0.34, 0.3], [Vector3(0, 2.25, -2.25), 0.18, 0.14]], skin, 6)
	for s: float in [-1.0, 1.0]:
		h.eye(Vector3(0.24 * s, 2.34, -1.9), Vector3(s, 0.5, -0.5), 0.15, GOLD)
		h.leaf(Vector3(1.35 * s, 1.0, -0.65), Vector3(0.75 * s, -0.25, -0.3), Vector3(0.1, 0, 0.36), skin)
	for i in 3:   # the jet it spits
		h.drop(Vector3(0, 2.3 + 0.28 * i, -2.5 - 0.5 * i), Vector3(0, 0.25 - 0.14 * i, -0.5), 0.11, Color("bfe0ea"))


static func _crocodile(k: MeshKit, h: Hazard) -> void:
	h.drift(0.12, 0.0)
	h.breaker(Vector3(0, -0.35, 0.3), Vector3(3.9, 1.5, 3.4), SEA, 4, 1, 0)
	h.drift(0.1, 0.25)
	var skin := Color("56703a")
	h.body([[Vector3(0, 1.9, 3.2), 0.05, 0.1], [Vector3(0, 1.15, 2.5), 0.2, 0.34], [Vector3(0, 0.95, 1.4), 0.5, 0.48], [Vector3(0, 1.15, 0.1), 0.85, 0.62], [Vector3(0, 1.3, -1.0), 0.6, 0.5], [Vector3(0, 1.4, -1.5), 0.55, 0.42]], skin, 6)
	# jaws: the upper one thrown up, the lower one pale inside
	h.body([[Vector3(0, 1.5, -1.3), 0.52, 0.3], [Vector3(0, 1.85, -2.2), 0.36, 0.17], [Vector3(0, 2.15, -2.95), 0.3, 0.15], [Vector3(0, 2.25, -3.1), 0.15, 0.1]], skin.lightened(0.08), 6)
	h.body([[Vector3(0, 1.15, -1.3), 0.5, 0.2], [Vector3(0, 1.15, -2.9), 0.26, 0.1]], Color("e8cf9a"), 6)
	k.line = 0.0
	h.blob(Vector3(0, 1.4, -1.75), Vector3(0.36, 0.16, 0.7), Color("b8442f"), 5, 3)
	k.line = 1.0
	for s: float in [-1.0, 1.0]:
		h.eye(Vector3(0.34 * s, 1.95, -1.45), Vector3(s, 0.5, -0.7), 0.2, GOLD)
		for i in 2:
			h.drop(Vector3(0.27 * s, 1.9 + 0.14 * i, -2.3 - 0.42 * i), Vector3(0, -0.28, -0.03), 0.07, Color("fbf3d6"))
		h.leaf(Vector3(0.95 * s, 0.95, -0.7), Vector3(0.45 * s, -0.4, -0.35), Vector3(0, 0, 0.3), skin)
	for i in 4:   # the saw of its back
		var z := -0.7 + 0.72 * i
		var y := [1.75, 1.78, 1.55, 1.3, 1.3][i] as float
		h.leaf(Vector3(0, y + 0.1, z), Vector3(0, 0.36, 0.12), Vector3(0, -0.1, 0.34), Color("c9b04a") if i % 2 == 0 else Color("7d9a45"))
