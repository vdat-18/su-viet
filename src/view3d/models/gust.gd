extends RefCounted
## The small weather that walks before the storm: 0 is the light enemy (low, quick), 1 the one that shoots (tall, thin),
## 2 the heavy one (big, slow); on the water 3 is the light one and 4 the heavy one. Invented by the game: wind and rain in the
## manner of the folk prints, never soldiers. 1 and 2 have eyes towards -Z. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(7, 7, 6)
const TRIS := 300
const VARIANTS := 5   # 0 whirl of leaves, 1 patch of rain, 2 low cloud, 3 short wave, 4 flood wave that carries a tree
const FACES := [1, 2]      # view3d.gd keeps these turned to us
const TURNS := {0: -3.0}   # ... and lets this spin
const PALE := Color("eef1ee")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: _leaves(k, h)
		1: _shower(k, h)
		2: _cloud(h)
		3: _short(h)
		_: _flood(h)
	h.still()


## A small whirl: one band of wind that climbs and widens, as the prints curl it, and the dry leaves in it. It may be spun.
static func _leaves(k: MeshKit, h: Hazard) -> void:
	var rings := []
	for i in 19:
		var q := i / 18.0
		var a := -q * TAU * 2.35
		var o := Vector3(cos(a), 0, sin(a))
		var at := o * lerpf(0.3, 1.75, q) + Vector3(0, 0.1 + 3.3 * q, 0)
		var high := 0.46 * sin(PI * clampf(q * 1.08 + 0.06, 0.0, 0.97)) + 0.06
		rings.append(PackedVector3Array([at - Vector3(0, high, 0), at + o * 0.16 - Vector3(0, high * 0.4, 0), at + o * 0.2 + Vector3(0, high, 0), at - o * 0.06 + Vector3(0, high * 0.6, 0)]))
	h.drift(0.12, 0.0)
	k.tone = Color("a9b6c6")
	k._rings(rings, true)
	for i in 12:
		var a := i * 2.399
		var up := 0.3 + 0.32 * i
		var r := 0.8 + 0.12 * i
		h.drift(0.5, i * 0.37)
		h.leaf(Vector3(cos(a) * r, up, sin(a) * r), Vector3(cos(a), 0.5, sin(a)) * 0.5, Vector3(-sin(a), 0.4, cos(a)) * 0.3, [Color("c7963f"), Color("b8562f"), Color("6f8f3f")][i % 3])


## A tall thin cloud that spits drops: one long streak ahead of it shows where it aims.
static func _shower(k: MeshKit, h: Hazard) -> void:
	var c := Color("7c8cab")
	var at := Vector3(0, 4.5, 0)
	var r := Vector3(1.75, 1.2, 1.35)
	h.drift(0.15, 0.0)
	h.blob(Vector3(0.5, 5.4, 0.4), Vector3(1.2, 0.95, 1.0), c.lightened(0.16), 6, 4, 0.7)
	h.drift(0.12, 0.3)
	h.blob(at, r, c, 7, 4, 0.7)
	h.scowl(at, r, 0.8, Color("fbf3d6"), 0.3)
	h.still()
	for i in 10:
		var a := i * 2.399
		var q := sqrt((i + 0.5) / 10.0)
		h.drop(Vector3(cos(a) * q * 1.5 + 0.3, 3.6 - fposmod(i * 0.618, 1.0) * 1.9, sin(a) * q * 1.1), Vector3(-0.4, -1.55, 0), 0.12, Color("7fb6d2") if i % 2 == 0 else Color("c9e2ec"))


static func _cloud(h: Hazard) -> void:
	var c := Color("66738f")
	h.drift(0.25, 0.0)
	h.blob(Vector3(-2.1, 3.3, 0.4), Vector3(1.9, 1.5, 1.8), c.darkened(0.1), 6, 4, 0.8)
	h.scroll(Vector3(-2.1, 3.3, 0.4), Vector3(1.9, 1.5, 1.8), Vector3(-0.4, 0.6, -1), 0.55, PALE, 0.3, 1.3, 1.0, 7, 0.6)
	h.drift(0.25, 0.5)
	h.blob(Vector3(2.1, 3.5, 0.3), Vector3(2.0, 1.6, 1.8), c.darkened(0.1), 6, 4, 0.8)
	h.scroll(Vector3(2.1, 3.5, 0.3), Vector3(2.0, 1.6, 1.8), Vector3(0.4, 0.6, -1), 0.55, PALE, 0.3, 1.3, -1.0, 7, 0.6)
	h.drift(0.2, 0.75)
	h.blob(Vector3(0.3, 5.2, 0.7), Vector3(2.1, 1.7, 1.8), c.lightened(0.14), 6, 4, 0.7)
	h.drift(0.12, 0.25)
	var at := Vector3(0, 3.5, -0.6)
	var r := Vector3(2.7, 2.1, 2.1)
	h.blob(at, r, c, 7, 4, 0.9)
	h.scowl(at, r, 0.8, Color("fbf3d6"), 0.4)
	h.drift(0.35, 0.6)   # its skirt drags over the ground
	h.blob(Vector3(0.2, 0.75, 0.2), Vector3(2.7, 0.85, 1.6), c.lightened(0.3), 7, 3, 0.8)
	for s: float in [-1.0, 1.0]:
		h.scroll(Vector3(0.2, 0.75, 0.2), Vector3(2.7, 0.85, 1.6), Vector3(0.62 * s, 0.5, -0.75), 0.42, PALE, 0.22, 1.2, s, 6, 0.9)


static func _short(h: Hazard) -> void:
	h.drift(0.2, 0.0)
	h.breaker(Vector3(0, -0.15, 0), Vector3(4.6, 2.5, 3.0), Color("3f7f96"), 5, 4, 4)


static func _flood(h: Hazard) -> void:
	h.drift(0.25, 0.3)
	h.breaker(Vector3(0, -0.2, 0.4), Vector3(7.0, 4.8, 4.6), Color("8f7347"), 5, 4, 3, Color("f1e6c8"), 0.0, 0.45)
	h.still()
	h.drift(0.3, 0.6)   # a small tree torn out, thrown over the crest
	h.trunk(Vector3(-3.1, 3.3, 0.4), Vector3(1.9, 4.6, -2.0), 0.5, 0.26, Color("5e3d17"), Color("d8b070"), 5)
	h.blob(Vector3(2.5, 4.8, -2.3), Vector3(1.25, 0.95, 1.1), Color("4f7a35"), 5, 3)
