extends RefCounted
## Light in the dark: 0 paper lantern on a post, 1 camp fire on a ring of stones (ep23b: for warmth and for learning to read,
## never a house on fire), 2 the table of the night class with its oil lamp, books and benches (ep23; the lamp is far too big,
## because it is what one guards). Flames breathe by themselves. The scene adds the glow on the ground. No electric light.
## Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(6.4, 5.4, 5.6)
const TRIS := 400
const VARIANTS := 3
const FIRE := Color("f08a2c")
const LIGHT := Color("fbe08a")
const WOOD := Color("a9743a")
const DARK := Color("5e3d17")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: _lantern(k, h)
		1: _fire(k, h)
		_: _table(k, h)
	h.still()


## A tongue that bends as it rises; `lick` = which way its tip goes.
static func _flame(k: MeshKit, at: Vector3, r: float, high: float, tone: Color, sides := 6, lick := 0.3) -> void:
	var rings := []
	for q: Array in [[0.5, 0.0, 0.0], [1.0, 0.22, -0.25], [0.66, 0.55, -0.35], [0.03, 1.0, 1.0]]:
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU * i / sides
			ring.append(at + Vector3(cos(a) * r * q[0] + lick * r * q[2] * 1.6, high * q[1], sin(a) * r * q[0]))
		rings.append(ring)
	k.tone = tone
	k._rings(rings, true)


static func _lantern(k: MeshKit, h: Hazard) -> void:
	k.tone = DARK
	k.beam(Vector3(-0.55, 0, 0), Vector3(-0.55, 4.0, 0), 0.2, 0.2, Vector3.BACK)
	k.beam(Vector3(-0.75, 3.85, 0), Vector3(0.75, 3.95, 0), 0.16, 0.16)
	k.beam(Vector3(-0.55, 3.2, 0), Vector3(0.0, 3.85, 0), 0.12, 0.12)
	for i in 3:
		var a := TAU * i / 3.0
		h.rock(Vector3(-0.55 + cos(a) * 0.3, 0.1, sin(a) * 0.3), Vector3(0.26, 0.2, 0.24), Color("8d8577"), 70 + i, 5, 3)
	h.drift(0.06, 0.2)
	k.tone = Color("3b2416")
	k.beam(Vector3(0.5, 3.9, 0), Vector3(0.5, 3.4, 0), 0.05, 0.05, Vector3.BACK)
	k.tone = Color("d8452a")   # the paper, red above and below, bright in the middle
	k.lathe(PackedVector2Array([Vector2(0.28, 2.0), Vector2(0.56, 2.25), Vector2(0.56, 3.15), Vector2(0.28, 3.4)]), 8, Vector3(0.5, 0, 0))
	k.tone = LIGHT
	k.lathe(PackedVector2Array([Vector2(0.56, 2.3), Vector2(0.67, 2.5), Vector2(0.67, 2.9), Vector2(0.56, 3.1)]), 8, Vector3(0.5, 0, 0))
	k.tone = Color("e0a92e")
	k.box(Vector3(0.44, 0.12, 0.44), Vector3(0.5, 3.42, 0))
	k.box(Vector3(0.44, 0.12, 0.44), Vector3(0.5, 1.98, 0))
	k.tube(PackedVector3Array([Vector3(0.5, 1.95, 0), Vector3(0.5, 1.35, 0)]), 0.05, 0.13, 4)


static func _fire(k: MeshKit, h: Hazard) -> void:
	for i in 6:
		var a := TAU * i / 6.0
		h.rock(Vector3(cos(a) * 1.65, 0.22, sin(a) * 1.65), Vector3(0.62, 0.38, 0.5), Color("8d8577") if i % 2 == 0 else Color("a49c8c"), 80 + i, 5, 3)
	k.line = 0.0
	k.tone = Color("e0602a")   # embers
	k.lathe(PackedVector2Array([Vector2(1.35, 0.02), Vector2(0.9, 0.24)]), 8)
	k.line = 1.0
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		k.tone = DARK if i % 2 == 0 else Color("6b4524")
		k.beam(Vector3(cos(a) * 1.35, 0.18, sin(a) * 1.35), Vector3(-cos(a) * 0.22, 1.45, -sin(a) * 0.22), 0.28, 0.28)
	h.drift(0.1, 0.0)
	_flame(k, Vector3(0, 0.35, 0), 1.1, 3.7, Color("e5562a"), 6, 0.35)
	h.drift(0.14, 0.4)
	_flame(k, Vector3(0.75, 0.35, 0.1), 0.66, 2.5, FIRE, 5, 0.5)
	h.drift(0.14, 0.7)
	_flame(k, Vector3(-0.75, 0.35, -0.1), 0.66, 2.9, FIRE, 5, -0.45)
	h.drift(0.08, 0.2)
	_flame(k, Vector3(0.02, 0.35, -0.85), 0.55, 1.8, LIGHT, 5, 0.35)
	h.drift(0.08, 0.55)
	_flame(k, Vector3(0.05, 0.35, 0.85), 0.55, 1.8, LIGHT, 5, -0.35)


static func _table(k: MeshKit, h: Hazard) -> void:
	k.tone = WOOD
	k.box(Vector3(6.0, 0.24, 2.8), Vector3(0, 1.6, 0))
	for x: float in [-1.5, 0.0, 1.5]:
		h.stroke(PackedVector3Array([Vector3(x, 1.72, -1.35), Vector3(x, 1.72, 1.35)]), PackedVector3Array([Vector3.UP]), 0.06, 0.06, DARK, 0.02)
	k.tone = DARK
	for x: float in [-2.6, 2.6]:
		for z: float in [-1.05, 1.05]:
			k.beam(Vector3(x, 0, z), Vector3(x, 1.5, z), 0.26, 0.26, Vector3.BACK)
	for z: float in [-2.3, 2.3]:   # benches
		k.tone = Color("8a5a30")
		k.box(Vector3(5.2, 0.2, 0.75), Vector3(0, 0.85, z))
		k.tone = DARK
		for x: float in [-2.0, 2.0]:
			k.box(Vector3(0.24, 0.78, 0.6), Vector3(x, 0.39, z))
	# the oil lamp: bronze foot, glass, flame inside made bright enough to be the brightest thing of the scene
	k.tone = Color("c08a3a")
	k.lathe(PackedVector2Array([Vector2(0.62, 1.72), Vector2(0.3, 1.95), Vector2(0.55, 2.3), Vector2(0.62, 2.6), Vector2(0.36, 2.85)]), 8)
	h.drift(0.02, 0.3)
	k.tone = LIGHT
	k.lathe(PackedVector2Array([Vector2(0.34, 2.85), Vector2(0.72, 3.35), Vector2(0.6, 3.95), Vector2(0.3, 4.4), Vector2(0.28, 5.2)]), 7)
	h.drift(0.05, 0.6)
	k.line = 0.5
	_flame(k, Vector3(0, 2.95, -0.62), 0.24, 0.95, FIRE, 5)
	_flame(k, Vector3(0, 2.95, 0.62), 0.24, 0.95, FIRE, 5)
	h.still()
	k.line = 1.0
	var i := 0
	for p: Array in [[-1.9, 1.84, 0.2, 0.15, "b8321f"], [-1.85, 2.06, 0.15, -0.2, "3b5a8c"], [1.9, 1.84, 0.35, -0.3, "3f6b3a"]]:   # books
		k.tone = Color(p[4])
		k.box(Vector3(1.05, 0.2, 0.78), Vector3(p[0], p[1], p[2]), 0.0, p[3])
		i += 1
	for p: Array in [[1.5, -0.75, 0.2], [-0.95, -0.85, -0.15], [0.9, 0.9, 0.1]]:   # open sheets, no writing
		var x := Vector3(cos(p[2]), 0, sin(p[2])) * 0.42
		h.stroke(PackedVector3Array([Vector3(p[0], 1.74, p[1]) - x, Vector3(p[0], 1.74, p[1]) + x]), PackedVector3Array([Vector3.UP]), 0.62, 0.62, Color("fbf3d6"), 0.02)
