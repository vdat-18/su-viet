extends RefCounted
## August 1945, ep24 only. 0 the wooden platform of Ba Dinh, 2 September: EMPTY on purpose (what was said there is told in
## words; no leader is a figure of the game); 1 the flag one brings there, on a foot of timber and stones; 2 a bare pole; 3 the
## flag alone, its upper corner at 0, 0, 0: the rule pulls it up the pole; 4 a small paper flag on a stick, held in a hand at 0, 0, 0;
## 5 a bamboo pole with a small flag, as the streets were hung with that week (how many and where: the game).
## Sure: it was put up in a few days of wood and cloth, in the middle of the flower garden; the star before 1955 has fat arms
## (models/flag.gd). Inferred: all measures and how the cloth hung. No mausoleum, no tower, nothing later. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const Flag := preload("res://src/view3d/models/flag.gd")
const SIZE := Vector3(9.4, 10.0, 8.4)
const TRIS := 600
const VARIANTS := 6
const WOOD := Color("a9743a")
const DARK := Color("6b4524")
const RED := Color("c8281e")
const GOLD := Color("f2c81e")
const POLE := 9.0     # metres to where the flag of 3 hangs on the pole of 2


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: _stage(k, h)
		1:
			_foot(k, h)
			k.tone = WOOD
			k.cylinder(0.2, 9.6, Vector3(0, 0.5, 0), 6, 0.12)
			_cloth(k, Vector3(0.1, 9.9, 0), 1.18)
			h.blob(Vector3(0, 10.25, 0), Vector3(0.26, 0.36, 0.26), GOLD, 6, 3)
		2:
			for i in 5:
				var a := TAU * i / 5.0
				h.rock(Vector3(cos(a) * 0.62, 0.14, sin(a) * 0.62), Vector3(0.36, 0.26, 0.32), Color("a49c8c") if i % 2 else Color("8d8577"), 20 + i, 5, 3)
			k.tone = WOOD
			k.cylinder(0.16, POLE + 0.3, Vector3.ZERO, 6, 0.1)
			h.blob(Vector3(0, POLE + 0.45, 0), Vector3(0.22, 0.3, 0.22), GOLD, 6, 3)
		3: _cloth(k, Vector3.ZERO, 1.0)
		5:
			k.tone = Color("b9a04e")
			k.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0.12, 3.0, 0), Vector3(0.0, 5.6, 0)]), 0.13, 0.07, 5)
			_cloth(k, Vector3(0.02, 5.4, 0), 0.62)
		_:
			k.tone = WOOD
			k.beam(Vector3(0, -0.5, 0), Vector3(0, 2.3, 0), 0.13, 0.13, Vector3.BACK)
			_cloth(k, Vector3(0.04, 2.3, 0), 0.42)
	h.still()


## The cloth and its star, as in flag.gd 5, with the upper corner at the pole at `at`.
static func _cloth(k: MeshKit, at: Vector3, size: float) -> void:
	var was := k.xf
	k.xf = was * Transform3D(Basis.from_scale(Vector3.ONE * size), at - Vector3(0.1, 8.1, 0) * size)
	Flag.star_cloth(k)
	k.xf = was


static func _foot(k: MeshKit, h: Hazard) -> void:
	k.tone = Color("7d5630")
	k.lathe(PackedVector2Array([Vector2(2.1, 0), Vector2(2.1, 0.5), Vector2(1.95, 0.6)]), 8)
	k.tone = WOOD
	k.lathe(PackedVector2Array([Vector2(1.3, 0.6), Vector2(1.3, 1.05), Vector2(1.2, 1.12)]), 8)
	k.tone = DARK
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		k.beam(Vector3(cos(a) * 1.5, 0.6, sin(a) * 1.5), Vector3(cos(a) * 0.12, 2.9, sin(a) * 0.12), 0.2, 0.2)
	for i in 6:   # flowers of the children at its foot, and stones
		var a := TAU * i / 6.0 + 0.3
		h.rock(Vector3(cos(a) * 2.15, 0.2, sin(a) * 2.15), Vector3(0.42, 0.3, 0.4), Color("5d8a3a") if i % 2 else Color("9a9488"), 60 + i, 5, 3)
		if i % 2:
			h.blob(Vector3(cos(a) * 2.2, 0.55, sin(a) * 2.2), Vector3(0.24, 0.2, 0.24), Color("f2c81e") if i != 3 else Color("e8735a"), 5, 3)


static func _stage(k: MeshKit, h: Hazard) -> void:
	k.tone = DARK   # timbers
	for x: float in [-3.8, 3.8]:
		for z: float in [-3.3, 3.3]:
			k.beam(Vector3(x, 0, z), Vector3(x, 4.3, z), 0.36, 0.36, Vector3.BACK)
	k.tone = WOOD
	k.box(Vector3(8.4, 0.4, 7.4), Vector3(0, 2.7, 0))
	for i in 6:
		h.stroke(PackedVector3Array([Vector3(-3.5 + 1.4 * i, 2.92, -3.4), Vector3(-3.5 + 1.4 * i, 2.92, 3.4)]), PackedVector3Array([Vector3.UP]), 0.08, 0.08, DARK, 0.02)
	k.tone = Color("b8321f")   # cloth wound round the lower part, in front with a gold hem
	k.box(Vector3(7.6, 2.5, 6.6), Vector3(0, 1.25, 0))
	k.tone = GOLD
	k.box(Vector3(8.0, 0.24, 7.0), Vector3(0, 0.3, 0))
	k.line = 0.0
	for i in 8:   # folds
		h.stroke(PackedVector3Array([Vector3(-3.3 + 0.94 * i, 2.4, 3.3), Vector3(-3.35 + 0.94 * i, 0.5, 3.3)]), PackedVector3Array([Vector3(0, 0, 1)]), 0.1, 0.26, Color("8e2318"), 0.06)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			h.stroke(PackedVector3Array([Vector3(3.8 * s, 2.4, -2.6 + 1.05 * i), Vector3(3.8 * s, 0.5, -2.65 + 1.05 * i)]), PackedVector3Array([Vector3(s, 0, 0)]), 0.1, 0.24, Color("8e2318"), 0.06)
	k.line = 1.0
	for s: float in [-1.0, 1.0]:   # rails
		k.tone = DARK
		k.beam(Vector3(3.8 * s, 4.1, -3.3), Vector3(3.8 * s, 4.1, 3.3), 0.24, 0.24)
		k.tone = Color("b8321f")
		k.box(Vector3(0.12, 0.9, 6.3), Vector3(3.8 * s, 3.45, 0))
	k.tone = DARK
	k.beam(Vector3(-3.8, 4.1, 3.3), Vector3(3.8, 4.1, 3.3), 0.24, 0.24)
	k.tone = Color("d8402a")
	k.box(Vector3(7.3, 0.95, 0.12), Vector3(0, 3.45, 3.3))
	for i in 5:   # swags of gold cloth along the front rail
		var x := -2.96 + 1.48 * i
		h.stroke(PackedVector3Array([Vector3(x - 0.7, 3.9, 3.38), Vector3(x - 0.3, 3.52, 3.38), Vector3(x + 0.3, 3.52, 3.38), Vector3(x + 0.7, 3.9, 3.38)]), PackedVector3Array([Vector3(0, 0, 1)]), 0.2, 0.2, GOLD, 0.05)
	k.tone = WOOD   # a stand for a sheet of paper, nobody at it
	k.beam(Vector3(0, 2.9, 1.9), Vector3(0, 4.2, 1.9), 0.3, 0.3, Vector3.BACK)
	k.tone = Color("fbf3dd")
	k.beam(Vector3(-0.5, 4.3, 1.9), Vector3(0.5, 4.3, 1.9), 0.7, 0.1, Vector3(0, 1, -0.5).normalized())
	k.tone = DARK   # steps at the back
	for i in 4:
		k.box(Vector3(2.4, 0.3, 0.7), Vector3(0, 0.5 + 0.62 * i, -5.3 + 0.55 * i))
