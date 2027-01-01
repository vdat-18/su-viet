extends RefCounted
## Pests of the rice (ep26b), large and funny, never disgusting: 0 brown planthopper (light, it hops), 1 winged bug that spits
## (shoots), 2 fat worm (heavy, it crawls), 3 the great swarm: one big hopper and some forty small ones that wheel round it.
## Sure: the brown planthopper is a real pest of rice, with outbreaks around 1978 (sheet of ep26b). Invented: the size, the
## colours and the faces. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(17, 17, 15)
const TRIS := 1200
const LIMITS := [250, 250, 250, 1200]
const VARIANTS := 4
const FACES := [3]         # view3d.gd keeps the swarm turned to us
const BROWN := Color("a06a2c")
const WING := Color("e8cf9a")
const WHITE := Color("fbf3d6")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: h.larger(_hopper, 1.4)
		1: h.larger(_bug, 1.25)
		2: _worm(k, h)
		_: _swarm(k, h)
	h.still()


## Wedge of a body under two roofed wings, big eyes, long hind legs folded for the jump.
static func _hopper(k: MeshKit, h: Hazard) -> void:
	h.body([[Vector3(0, 0.95, 1.5), 0.1, 0.12], [Vector3(0, 1.0, 0.7), 0.44, 0.42], [Vector3(0, 1.25, -0.4), 0.58, 0.55], [Vector3(0, 1.35, -1.0), 0.5, 0.48], [Vector3(0, 1.2, -1.35), 0.26, 0.26]], BROWN, 6)
	for s: float in [-1.0, 1.0]:
		h.cut(PackedVector2Array([Vector2(-0.75, 0.05), Vector2(-0.45, 0.4), Vector2(0.5, 0.36), Vector2(1.75, 0.0), Vector2(1.3, -0.3), Vector2(-0.4, -0.3)]), Vector3(0.36 * s, 1.5, 0.1), Vector3(0, -0.05, 1), Vector3(-0.72 * s, 0.7, 0.03), 0.1, WING)
		h.eye(Vector3(0.44 * s, 1.72, -1.0), Vector3(0.75 * s, 0.35, -0.7), 0.3, WHITE)
		k.tone = Color("6b4524")
		k.tube(PackedVector3Array([Vector3(0.42 * s, 0.95, 0.5), Vector3(1.0 * s, 1.55, 1.0), Vector3(1.05 * s, 0.05, 0.75)]), 0.16, 0.07, 3)
		k.tube(PackedVector3Array([Vector3(0.4 * s, 0.95, -0.6), Vector3(0.85 * s, 0.05, -1.0)]), 0.11, 0.06, 3)
		k.tube(PackedVector3Array([Vector3(0.16 * s, 1.6, -1.2), Vector3(0.4 * s, 2.25, -1.7)]), 0.06, 0.04, 3)


## Standing tall in the air on four wings, a green shield of a body, and it blows drops.
static func _bug(k: MeshKit, h: Hazard) -> void:
	var c := Color("5d8a42")
	h.body([[Vector3(0, 1.35, 1.0), 0.14, 0.14], [Vector3(0, 1.75, 0.55), 0.48, 0.42], [Vector3(0, 2.3, -0.1), 0.62, 0.5], [Vector3(0, 2.75, -0.5), 0.42, 0.38]], c, 6)
	h.blob(Vector3(0, 3.1, -0.9), Vector3(0.44, 0.38, 0.42), c.lightened(0.15), 5, 4)
	h.stroke(PackedVector3Array([Vector3(-0.5, 2.75, 0.15), Vector3(0, 2.4, 0.5), Vector3(0.5, 2.75, 0.15)]), PackedVector3Array([Vector3(0, 0.7, 0.7)]), 0.14, 0.14, WHITE, 0.14)
	for s: float in [-1.0, 1.0]:
		h.eye(Vector3(0.33 * s, 3.25, -1.15), Vector3(0.6 * s, 0.35, -0.8), 0.23, WHITE)
		k.tone = Color("3b2416")
		k.tube(PackedVector3Array([Vector3(0.15 * s, 3.4, -1.0), Vector3(0.5 * s, 4.0, -1.35)]), 0.06, 0.04, 3)
		for j in 2:
			h.drift(0.13, 0.5 * j + (0.25 if s > 0.0 else 0.0))
			h.cut(PackedVector2Array([Vector2(0, 0), Vector2(0.7, 0.42), Vector2(1.9 - 0.5 * j, 0.3), Vector2(2.1 - 0.6 * j, -0.1), Vector2(0.9, -0.32)]), Vector3(0.35 * s, 2.7 - 0.35 * j, 0.0 + 0.35 * j), Vector3(s, 0.28 - 0.4 * j, 0.2), Vector3(0, 0.55, -0.8), 0.07, WING if j == 0 else Color("cfe0b0"))
			h.still()
		k.tone = Color("3b2416")
		k.tube(PackedVector3Array([Vector3(0.35 * s, 2.0, -0.3), Vector3(0.75 * s, 1.4, -0.7), Vector3(0.6 * s, 0.9, -0.4)]), 0.08, 0.05, 3)
	for i in 3:
		h.drop(Vector3([0.0, 0.25, -0.22][i], 2.95 - 0.1 * i, -1.5 - 0.35 * i), Vector3(0, -0.08, -0.45), 0.13, Color("d9e05a"))


## Four fat rings that hump over the ground, a round face on top, two little horns.
static func _worm(k: MeshKit, h: Hazard) -> void:
	var tone := Color("8fb53f")
	var i := 0
	for p: Array in [[Vector3(0, 0.62, 2.0), 0.72], [Vector3(0, 1.15, 1.1), 0.98], [Vector3(0, 1.45, 0.0), 1.12], [Vector3(0, 1.1, -1.05), 1.0]]:
		h.drift(0.07, 0.25 * i)
		h.blob(p[0], Vector3(1.1, 1.0, 0.85) * float(p[1]), tone if i % 2 == 0 else Color("b9cf5a"), 6, 4, 0.8)
		i += 1
	h.drift(0.05, 0.9)
	var at := Vector3(0, 1.75, -1.95)
	h.blob(at, Vector3(0.95, 0.85, 0.8), Color("d9823a"), 7, 4)
	for s: float in [-1.0, 1.0]:
		h.eye(at + Vector3(0.4 * s, 0.3, -0.6), Vector3(0.3 * s, 0.35, -1), 0.25, WHITE)
		k.tone = Color("3b2416")
		k.tube(PackedVector3Array([at + Vector3(0.35 * s, 0.6, 0), at + Vector3(0.6 * s, 1.25, -0.1)]), 0.1, 0.04, 3)
	h.stroke(PackedVector3Array([at + Vector3(-0.3, -0.18, -0.72), at + Vector3(0, -0.3, -0.78), at + Vector3(0.3, -0.18, -0.72)]), PackedVector3Array([Vector3(0, -0.1, -1)]), 0.1, 0.1, Color("3b2416"), 0.05)


static func _swarm(k: MeshKit, h: Hazard) -> void:
	var was := k.xf
	# the great one rides in the middle, looking down at the field
	k.xf = was * Transform3D(Basis(Vector3.RIGHT, -0.18).scaled(Vector3.ONE * 3.1), Vector3(0, 4.2, 0.3))
	_hopper(k, h)
	for s: float in [-1.0, 1.0]:   # it is angry
		h.stroke(PackedVector3Array([Vector3(0.08 * s, 1.8, -1.36), Vector3(0.3 * s, 2.02, -1.3), Vector3(0.62 * s, 2.14, -1.05)]), PackedVector3Array([Vector3(0.2 * s, 0.75, -0.7)]), 0.16, 0.08, Color("3b2416"), 0.03)
	k.xf = was
	for i in 46:   # two belts of small ones, tipped against each other
		var a := i * 2.399
		var up := i % 2 == 0
		var r := 6.2 + 2.0 * fposmod(i * 0.618, 1.0)
		var o := Vector3(cos(a), 0, sin(a))
		var at := o * r + Vector3(0, 8.0 + (2.4 if up else -2.2) + 2.6 * fposmod(i * 0.37, 1.0) + (1.9 if up else -1.5) * sin(a), 0)
		if o.z < -0.45:   # not before the face of the great one
			at.y += 2.6 if up else -1.9
		if i % 3 == 0:
			h.drift(0.9, i * 0.217)
		var go := Vector3(-o.z, 0.15, o.x) * (1.0 if up else -1.0)
		var side := go.cross(Vector3.UP).normalized()
		k.line = 0.8
		h.drop(at - go * 0.95, go * 2.1, 0.42, BROWN if i % 3 != 0 else Color("6b4a1e"))
		h.leaf(at + Vector3(0, 0.3, 0) - go * 0.15, side * 0.62 + Vector3(0, 0.12, 0), go * 0.62, WING if i % 2 == 0 else Color("c9a24a"))
	h.still()
	k.line = 1.0
