extends RefCounted
## Flags. The cloth of 0-4 is WHITE, for the scene to tint (the tint falls on the dark pole too, which hardly shows).
## No letters, no dynasty, no emblem: plain flags are signs of the game. 0 swallowtail, 1 small square of an officer, 2 white
## flag, 3 furled, 4 the camp flag on its wooden base (what one guards), 5 red with the yellow star of 1945: sure are the
## colours, 2:3 and the star in the middle; its fat arms with bulging edges are the pattern before 1955, how fat is inferred
## (inner corner at half the radius; a straight star has 0.38). 5 is for ep24 only. Cloth flies to +X: seen from the south it
## lies flat to the eye. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(5.4, 10.6, 4.4)
const TRIS := 400
const LIMITS := [80, 80, 80, 80, 400, 80]
const VARIANTS := 6
const WOOD := Color("5e3d17")
const TAIL := [Vector2(0, 0), Vector2(0.36, -0.01), Vector2(0.7, -0.05), Vector2(1, -0.1), Vector2(0.72, -0.5), Vector2(1, -0.95), Vector2(0.68, -0.97), Vector2(0.34, -0.99), Vector2(0, -1)]


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0:
			_pole(k, h, 7.0, 0.11)
			_tail(k, h, Vector3(0.06, 6.7, 0), 3.3, 1.8)
		1:
			_pole(k, h, 4.8, 0.08)
			k.part(MeshKit.P_FLAG)
			k.tone = Color.WHITE
			k.cloth(Vector3(0.05, 4.55, 0), Vector3(1.7, 0, 0), Vector3(0, -1.55, 0), 2, 1, Callable(), 0.6)
			k.tone = Color(0.72, 0.72, 0.72)
			k.cloth(Vector3(1.7, 4.55, 0), Vector3(0.22, -0.05, 0), Vector3(0, -1.5, 0), 1, 1, Callable(), 0.6)
			k.part(MeshKit.P_BODY)
		2:
			k.tone = Color("a8a04a")   # cut bamboo, a little bent
			k.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(-0.1, 2.6, 0), Vector3(0.15, 4.9, 0)]), 0.09, 0.05, 4)
			k.part(MeshKit.P_FLAG)
			h.cut(PackedVector2Array([Vector2(0, 0), Vector2(0.5, -0.06), Vector2(0.95, -0.02), Vector2(1.0, -0.4), Vector2(0.9, -0.62), Vector2(1.04, -0.96), Vector2(0.72, -0.88), Vector2(0.5, -1.02), Vector2(0, -0.92)]), Vector3(0.1, 4.7, 0), Vector3(2.3, -0.1, 0), Vector3(0, 1.5, 0), 0.06, Color.WHITE, 0.8)
			k.part(MeshKit.P_BODY)
		3:
			_pole(k, h, 7.0, 0.11)
			k.tone = Color.WHITE
			k.lathe(PackedVector2Array([Vector2(0.1, 3.6), Vector2(0.36, 4.0), Vector2(0.24, 5.0), Vector2(0.3, 5.9), Vector2(0.12, 6.6)]), 4, Vector3(0.1, 0, 0))
			k.tone = Color("c7963f")   # tied with straw
			k.box(Vector3(0.62, 0.14, 0.62), Vector3(0.1, 5.0, 0))
		4: _camp(k, h)
		_: _star(k, h)
	h.still()


static func _pole(k: MeshKit, h: Hazard, high: float, r: float) -> void:
	k.tone = WOOD
	k.beam(Vector3.ZERO, Vector3(0, high, 0), r * 2.0, r * 2.0, Vector3.BACK)
	h.blob(Vector3(0, high + 0.12, 0), Vector3(r * 1.9, r * 3.0, r * 1.9), Color("d9a12b"), 4, 3)


static func _tail(k: MeshKit, h: Hazard, at: Vector3, long: float, high: float, band := true) -> void:
	k.part(MeshKit.P_FLAG)
	h.cut(PackedVector2Array(TAIL), at, Vector3(long, 0, 0), Vector3(0, high, 0), 0.07, Color.WHITE, 1.0)
	if band:   # a darker strip along the pole
		for s: float in [-1.0, 1.0]:
			h.stroke(PackedVector3Array([at + Vector3(0.16, 0, 0.035 * s), at + Vector3(0.16, -high, 0.035 * s)]), PackedVector3Array([Vector3(0, 0, s)]), 0.3, 0.3, Color(0.66, 0.66, 0.66), 0.03)
	k.part(MeshKit.P_BODY)


## The flag one guards: two steps of timber, four props, stones, the cloth big enough to be seen from the far side.
static func _camp(k: MeshKit, h: Hazard) -> void:
	k.tone = Color("7d5630")
	k.lathe(PackedVector2Array([Vector2(2.1, 0), Vector2(2.1, 0.55), Vector2(1.95, 0.62)]), 10)
	k.tone = Color("a9743a")
	k.lathe(PackedVector2Array([Vector2(1.35, 0.6), Vector2(1.35, 1.1), Vector2(1.22, 1.18)]), 8)
	for i in 5:   # joints of the boards
		var x := -1.4 + 0.7 * i
		var z := sqrt(maxf(0.0, 1.9 * 1.9 - x * x))
		h.stroke(PackedVector3Array([Vector3(x, 0.62, -z), Vector3(x, 0.62, z)]), PackedVector3Array([Vector3.UP]), 0.09, 0.09, Color("4a2f1c"), 0.03)
	k.tone = WOOD
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		k.beam(Vector3(cos(a) * 1.6, 0.6, sin(a) * 1.6), Vector3(cos(a) * 0.12, 3.0, sin(a) * 0.12), 0.2, 0.2)
	k.cylinder(0.19, 10.0, Vector3(0, 0.5, 0), 6, 0.11)
	h.blob(Vector3(0, 10.55, 0), Vector3(0.28, 0.42, 0.28), Color("d9a12b"), 6, 3)
	k.tone = Color("d9a12b")
	k.box(Vector3(0.52, 0.18, 0.52), Vector3(0, 3.0, 0))
	for i in 5:
		var a := TAU * i / 5.0 + 0.4
		h.rock(Vector3(cos(a) * 2.15, 0.25, sin(a) * 2.15), Vector3(0.48, 0.34, 0.42), Color("9a9488"), 60 + i, 5, 3)
	k.part(MeshKit.P_FLAG)
	h.cut(PackedVector2Array(TAIL), Vector3(0.12, 10.1, 0), Vector3(5.0, 0, 0), Vector3(0, 2.9, 0), 0.09, Color.WHITE, 1.2)
	for s: float in [-1.0, 1.0]:
		h.stroke(PackedVector3Array([Vector3(0.36, 10.1, 0.045 * s), Vector3(0.36, 7.2, 0.045 * s)]), PackedVector3Array([Vector3(0, 0, s)]), 0.45, 0.45, Color(0.66, 0.66, 0.66), 0.03)
		for y: float in [0.3, 0.5, 0.7]:   # two seams
			h.stroke(PackedVector3Array([Vector3(0.7, 10.1 - 2.9 * y, 0.045 * s), Vector3(3.5, 10.0 - 2.9 * y, 0.045 * s)]), PackedVector3Array([Vector3(0, 0, s)]), 0.07, 0.07, Color(0.8, 0.8, 0.8), 0.02)
	k.part(MeshKit.P_BODY)


static func _star(k: MeshKit, h: Hazard) -> void:
	k.tone = Color("a9743a")
	k.beam(Vector3.ZERO, Vector3(0, 8.3, 0), 0.24, 0.24, Vector3.BACK)
	k.tone = Color("f2c81e")
	k.box(Vector3(0.34, 0.34, 0.34), Vector3(0, 8.42, 0))
	k.part(MeshKit.P_FLAG)
	k.tone = Color("c8281e")
	k.cloth(Vector3(0.1, 8.1, 0), Vector3(4.8, 0, 0), Vector3(0, -3.2, 0), 2, 1, Callable(), 0.55)
	var c := Vector3(2.5, 6.5, 0)
	var r := 1.06
	var p := PackedVector2Array()
	for i in 10:
		var a := PI * 0.5 - TAU * i / 10.0
		var b := a - TAU / 20.0
		var tip := Vector2(cos(a), sin(a)) * (1.0 if i % 2 == 0 else 0.5) * r
		var next := Vector2(cos(a - TAU / 10.0), sin(a - TAU / 10.0)) * (0.5 if i % 2 == 0 else 1.0) * r
		p.append(tip)
		p.append((tip + next) * 0.5 + Vector2(cos(b), sin(b)) * 0.05 * r)   # the edge bulges
	var t := Geometry2D.triangulate_polygon(p)
	k.line = 0.0
	k.tone = Color("f7cf26")
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var far := PackedFloat32Array()
		for q in p:
			pts.append(c + Vector3(q.x, q.y, 0.05 * s))
			far.append((c.x + q.x - 0.1) / 4.8 * 0.55)
		var f := PackedInt32Array()
		for i in range(0, t.size(), 3):
			var ccw := (p[t[i + 1]] - p[t[i]]).cross(p[t[i + 2]] - p[t[i]]) > 0.0
			f.append_array([t[i], t[i + 1], t[i + 2]] if ccw != (s > 0.0) else [t[i], t[i + 2], t[i + 1]])
		k.solid(pts, f, far)
	k.line = 1.0
	k.part(MeshKit.P_BODY)
