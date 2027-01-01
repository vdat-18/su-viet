extends RefCounted
## Two big buildings that only stand there. 0 the communal house of a village (1931-1989 battles), front on +Z: a great
## tiled roof with turned-up corners on wooden posts, a brick terrace. No real dinh is copied, no sign, no writing.
## 1 a Cham temple tower far off on its hill (7th-10th century): square brick body, three smaller storeys, the door to the
## east (+X). Whole and clean, never a ruin, and nobody fights near it: Po Nagar is still a place of worship.
## Sure: brick, storeys, east door. Inferred: the proportions. Invented: none of it stands for one named building.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(17.0, 9.5, 10.5)
const SIZES := [Vector3(17, 9.5, 10.5), Vector3(10.5, 21, 9)]
const TRIS := 700
const VARIANTS := 2


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	if variant == 1:
		_tower(k, b)
	else:
		_dinh(k, b)
	b.flush()


static func _dinh(k: MeshKit, b: Kit) -> void:
	var tile := Color("a4553a")
	var dark := Color("6b3324")
	k.tone = Color("b9735a")
	k.box(Vector3(16.0, 1.2, 9.0), Vector3(0, 0.3, 0))
	k.tone = Color("c9bfa8")   # stone steps
	k.box(Vector3(4.4, 0.6, 0.9), Vector3(0, 0.3, 4.9))
	k.box(Vector3(5.0, 0.3, 0.9), Vector3(0, 0.1, 5.6))
	k.tone = Color("8a4f2e")
	k.box(Vector3(12.6, 2.9, 5.6), Vector3(0, 2.3, -0.3))
	for i in 7:   # doors of slats, the middle bays open
		var x := -5.34 + 1.78 * i
		b.plate(Kit.HOLE if i == 3 else (Color("6b3a22") if i % 2 == 0 else Color("7a4427")), Vector3(x, 2.15, 2.5), 1.5, 2.4, Vector3(0, 0, 1), 0.06)
		if i != 3:
			for j in 2:
				b.plate(Color("b5713f"), Vector3(x - 0.3 + 0.6 * j, 2.5, 2.5), 0.12, 1.4, Vector3(0, 0, 1), 0.1)
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.0, -0.3, 1.4]:
			b.plate(Color("6b3a22"), Vector3(6.3 * s, 2.2, z), 1.2, 2.0, Vector3(s, 0, 0), 0.06)
	k.tone = Color("5c2f1e")
	for i in 6:
		k.cylinder(0.27, 3.1, Vector3(-6.9 + 2.76 * i, 0.9, 3.7), 6)
	for s: float in [-1.0, 1.0]:
		k.cylinder(0.27, 3.1, Vector3(6.9 * s, 0.9, -3.4), 5)
	k.box(Vector3(14.6, 0.4, 0.36), Vector3(0, 3.75, 3.7))
	# the roof is two thirds of the house
	k.tone = dark
	b.hip(8.6, 5.3, 5.0, 3.75, 8.3, 0.4, 0.95, 0.4)
	k.tone = tile
	b.hip(8.25, 5.0, 5.0, 4.2, 8.6, 0.3, 1.0, 0.4)
	for s: float in [-1.0, 1.0]:
		for i in 11:
			var x := lerpf(-4.7, 4.7, i / 10.0)
			var f := 1.34
			b.quad(dark, Vector3(x - 0.07, 8.5, 0.2 * s), Vector3(x + 0.07, 8.5, 0.2 * s), Vector3(x * f + 0.07, 5.96, 2.5 * s), Vector3(x * f - 0.07, 5.96, 2.5 * s), Vector3.UP, 0.08)
			if absf(x) < 4.0:
				b.quad(dark, Vector3(x * f - 0.07, 5.96, 2.5 * s), Vector3(x * f + 0.07, 5.96, 2.5 * s), Vector3(x * 1.6 + 0.07, 4.28, 4.9 * s), Vector3(x * 1.6 - 0.07, 4.28, 4.9 * s), Vector3.UP, 0.2)
	k.tone = dark   # hips and ridge
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.tube(PackedVector3Array([Vector3(5.0 * x, 8.6, 0), Vector3(6.62 * x, 6.15, 2.5 * z), Vector3(8.35 * x, 5.3, 5.1 * z), Vector3(8.7 * x, 6.0, 5.4 * z)]), 0.2, 0.1, 4)
	k.box(Vector3(10.6, 0.5, 0.45), Vector3(0, 8.75, 0))
	for s: float in [-1.0, 1.0]:
		k.tone = Color("c97a4a")
		k.tube(PackedVector3Array([Vector3(4.9 * s, 8.8, 0), Vector3(5.5 * s, 9.3, 0), Vector3(5.2 * s, 9.9, 0)]), 0.26, 0.08, 4)


static func _tower(k: MeshKit, b: Kit) -> void:
	var tone := Color("b0603a")
	var dark := Color("7d3b24")
	var pale := Color("cf8a5a")
	k.tone = Color("9a8468")
	b.block(Vector3(10.0, 1.3, 9.0), Vector3(0, -0.3, 0), Vector2(0.94, 0.94))
	# three storeys, each a smaller copy of the one below
	var y := 1.0
	for q: Array in [[7.0, 7.2], [5.3, 3.6], [3.8, 2.8], [2.5, 2.0]]:
		var w: float = q[0]
		var h: float = q[1]
		k.tone = tone
		b.block(Vector3(w, h, w), Vector3(0, y, 0), Vector2(0.94, 0.94))
		k.tone = pale   # cornice: two steps outwards
		k.box(Vector3(w * 1.02, h * 0.07, w * 1.02), Vector3(0, y + h * 0.9, 0))
		k.box(Vector3(w * 1.13, h * 0.08, w * 1.13), Vector3(0, y + h * 0.98, 0))
		for n: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var side := Vector3(absf(n.z), 0, absf(n.x))
			for s: float in [-0.4, -0.19, 0.19, 0.4]:   # pilasters
				b.quad(dark, n * w * 0.5 + side * (w * (s - 0.045)) + Vector3(0, y + h * 0.08, 0), n * w * 0.5 + side * (w * (s + 0.045)) + Vector3(0, y + h * 0.08, 0),
					n * w * 0.474 + side * (w * (s + 0.043)) + Vector3(0, y + h * 0.85, 0), n * w * 0.474 + side * (w * (s - 0.043)) + Vector3(0, y + h * 0.85, 0), n, 0.06)
			if w < 6.0 or n.x < 0.5:   # blind doors
				k.tone = pale
				k.box(Vector3(0.35 if n.x != 0.0 else w * 0.24, h * 0.55, 0.35 if n.z != 0.0 else w * 0.24), n * w * 0.5 + Vector3(0, y + h * 0.33, 0))
		if w < 7.0 and w > 2.6:   # little corner towers on the storey below
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					k.tone = pale
					b.post(Vector3(w * 0.6 * x, y, w * 0.6 * z), h * 0.72, w * 0.16, h * 0.4)
		y += h
	k.tone = Color("c9b99a")   # the stone on top
	k.lathe(PackedVector2Array([Vector2(1.0, y), Vector2(1.15, y + 0.5), Vector2(0.7, y + 1.5), Vector2(0.02, y + 2.6)]), 7)
	# porch of the east door, with its pointed arch
	k.tone = tone
	k.loft([PackedVector3Array([Vector3(3.2, 0.9, -1.35), Vector3(3.2, 0.9, 1.35), Vector3(3.2, 4.4, 1.35), Vector3(3.2, 6.4, 0), Vector3(3.2, 4.4, -1.35)]),
		PackedVector3Array([Vector3(4.9, 0.9, -1.2), Vector3(4.9, 0.9, 1.2), Vector3(4.9, 4.1, 1.2), Vector3(4.9, 5.9, 0), Vector3(4.9, 4.1, -1.2)])])
	b.plate(Kit.HOLE, Vector3(4.9, 2.4, 0), 1.3, 2.9, Vector3(1, 0, 0), 0.08)
	b.quad(pale, Vector3(4.9, 4.1, -0.9), Vector3(4.9, 4.1, 0.9), Vector3(4.9, 5.3, 0.1), Vector3(4.9, 5.3, -0.1), Vector3(1, 0, 0), 0.08)
	k.tone = Color("9a8468")
	k.box(Vector3(1.4, 0.7, 3.0), Vector3(5.4, 0.2, 0))
