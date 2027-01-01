extends RefCounted
## Great weapons that stand on the ground and aim along -Z; turn the whole model to aim. 0 the great crossbow of Co Loa on its
## round platform (ep02): bronze triggers and three-edged bronze heads were found, that so big a bow existed is legend and
## game. 1 the bronze gun of the Ho on a wooden rest with a pivot (ep17b): short ringed barrel, no wheels; the rest is
## inferred, its size enlarged. 2 an iron gun of a shore battery, 18th-19th century, on a low wooden carriage (ep20, ep22);
## the carriage is inferred. 3 the stone thrower that men pull with ropes (ep15), on the Song bank; no counterweight, no
## gunpowder. Nobody is drawn with them. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(9.4, 9, 9.6)
const TRIS := 500
const VARIANTS := 4
const WOOD := Color("8a5a30")
const DARK := Color("4a2f1c")
const PALE := Color("b5803f")
const BRONZE := Color("b0793a")
const IRON := Color("4b4d52")
const ROPE := Color("d9c08a")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: _crossbow(k, h)
		1: h.larger(_bronze, 1.35)
		2: h.larger(_shore, 1.45)
		_: _thrower(k, h)


static func _crossbow(k: MeshKit, h: Hazard) -> void:
	k.tone = WOOD   # the platform and its boards
	k.lathe(PackedVector2Array([Vector2(4.1, 0), Vector2(4.1, 1.0), Vector2(3.95, 1.12)]), 10)
	for i in 5:
		var x := -2.6 + 1.3 * i
		var z := sqrt(3.8 * 3.8 - x * x)
		h.stroke(PackedVector3Array([Vector3(x, 1.12, -z), Vector3(x, 1.12, z)]), PackedVector3Array([Vector3.UP]), 0.14, 0.14, DARK, 0.03)
	k.tone = DARK   # the pivot
	k.lathe(PackedVector2Array([Vector2(1.1, 1.1), Vector2(0.6, 1.7), Vector2(0.6, 2.5)]), 8)
	var aim := func(x: float, up: float, z: float) -> Vector3: return Vector3(x, 2.75 + up - z * 0.13, z)
	k.tone = PALE
	k.beam(aim.call(0, 0, 4.2), aim.call(0, 0, -4.6), 0.85, 0.6)
	k.tone = DARK
	for z: float in [2.9, -2.9]:
		k.beam(aim.call(-0.55, 0, z), aim.call(0.55, 0, z), 0.3, 0.8)
	for s: float in [-1.0, 1.0]:   # the bow, two layers deep in the middle
		k.tone = Color("7a3f22")
		k.tube(PackedVector3Array([aim.call(0, 0.1, -3.9), aim.call(1.9 * s, 0.1, -3.9), aim.call(3.5 * s, 0.1, -3.0), aim.call(4.5 * s, 0.1, -1.5)]), 0.34, 0.13, 5)
		k.tone = BRONZE
		k.box(Vector3(0.35, 0.62, 0.62), aim.call(1.1 * s, 0.1, -3.9))
		k.box(Vector3(0.3, 0.34, 0.34), aim.call(4.45 * s, 0.1, -1.55))
		k.line = 0.4
		k.tone = ROPE
		k.beam(aim.call(4.45 * s, 0.1, -1.5), aim.call(0, 0.42, 1.8), 0.09, 0.09)
		k.line = 1.0
	k.tone = BRONZE   # the lock with its trigger
	k.box(Vector3(0.95, 0.7, 0.9), aim.call(0, 0.2, 2.2))
	k.beam(aim.call(0, -0.2, 2.3), aim.call(0, -1.0, 2.6), 0.2, 0.3, Vector3.BACK)
	for i in 3:   # three arrows lie ready
		var x := (i - 1) * 0.26
		k.tone = ROPE
		k.beam(aim.call(x, 0.4, 1.7), aim.call(x, 0.4, -4.6), 0.1, 0.1)
		k.tone = BRONZE
		k.tube(PackedVector3Array([aim.call(x, 0.4, -4.5), aim.call(x, 0.4, -5.3)]), 0.17, 0.01, 3)
	k.tone = WOOD   # winch at the back
	k.beam(aim.call(-1.1, 0.0, 3.8), aim.call(1.1, 0.0, 3.8), 0.26, 0.26)


static func _bronze(k: MeshKit, h: Hazard) -> void:
	k.tone = WOOD
	for s: float in [-1.0, 1.0]:   # the rest: two trestles and a rail each side
		k.beam(Vector3(0.95 * s, 0, -0.95), Vector3(0.38 * s, 1.55, -0.55), 0.24, 0.24, Vector3.BACK)
		k.beam(Vector3(0.95 * s, 0, 1.25), Vector3(0.38 * s, 1.15, 0.85), 0.24, 0.24, Vector3.BACK)
		k.beam(Vector3(0.8 * s, 0.42, -1.15), Vector3(0.8 * s, 0.42, 1.5), 0.16, 0.2)
	k.tone = DARK
	k.beam(Vector3(0, 1.42, -0.95), Vector3(0, 1.05, 1.25), 0.72, 0.26)
	k.tone = Color("2b2d30")   # the pin it turns on
	k.cylinder(0.14, 0.5, Vector3(0, 1.3, -0.3), 5)
	var lean := Basis(Vector3.RIGHT, -PI * 0.5 + 0.13)
	var at := Vector3(0, 1.62, 1.5)
	k.tone = Color("a87a3a")
	k.lathe(PackedVector2Array([Vector2(0.2, -0.12), Vector2(0.4, 0.08), Vector2(0.44, 0.9), Vector2(0.33, 1.05), Vector2(0.29, 2.9), Vector2(0.4, 3.1), Vector2(0.38, 3.35)]), 8, at, lean)
	k.tone = Color("d2a24e")   # raised rings
	for y: float in [0.32, 1.15, 1.9, 2.65]:
		k.lathe(PackedVector2Array([Vector2(0.49 if y < 1.0 else 0.39, y), Vector2(0.49 if y < 1.0 else 0.39, y + 0.16)]), 8, at, lean)
	_mouth(k, at + lean * Vector3(0, 3.36, 0), lean, 0.22)
	for p: Array in [[-1.15, 1.55], [-0.75, 1.75], [-0.95, 1.95], [-0.93, 1.72]]:   # balls of stone
		h.blob(Vector3(p[0], 0.2 if p[1] != 1.72 else 0.5, p[1]), Vector3.ONE * 0.23, Color("b9b3a3"), 5, 3)


static func _mouth(k: MeshKit, at: Vector3, lean: Basis, r: float) -> void:
	k.line = 0.0
	k.tone = Color("1b1512")
	k.lathe(PackedVector2Array([Vector2(r, 0.0), Vector2(r, 0.03)]), 8, at, lean)
	k.line = 1.0


static func _shore(k: MeshKit, h: Hazard) -> void:
	k.tone = Color("8e3b24")   # the cheeks of the carriage, red earth paint
	for s: float in [-1.0, 1.0]:
		var side := [Vector3(0.42 * s, 0.35, -1.1), Vector3(0.42 * s, 0.35, 1.5)]
		k.beam(side[0], side[1], 0.24, 0.36)
		k.beam(Vector3(0.42 * s, 0.72, -1.1), Vector3(0.42 * s, 0.72, 0.5), 0.24, 0.5)
		k.beam(Vector3(0.42 * s, 0.56, 0.5), Vector3(0.42 * s, 0.56, 1.1), 0.24, 0.3)
		for z: float in [-0.75, 1.1]:
			k.tone = PALE
			k.lathe(PackedVector2Array([Vector2(0.34, -0.13), Vector2(0.34, 0.13)]), 7, Vector3(0.72 * s, 0.34, z), Basis(Vector3.BACK, PI * 0.5))
	k.tone = DARK
	k.beam(Vector3(-0.5, 0.5, -0.9), Vector3(0.5, 0.5, -0.9), 0.3, 0.3)
	k.beam(Vector3(-0.5, 0.45, 1.25), Vector3(0.5, 0.45, 1.25), 0.3, 0.3)
	var lean := Basis(Vector3.RIGHT, -PI * 0.5 + 0.07)
	var at := Vector3(0, 1.16, 1.25)
	k.tone = IRON
	k.lathe(PackedVector2Array([Vector2(0.14, -0.42), Vector2(0.17, -0.2), Vector2(0.44, -0.05), Vector2(0.43, 1.0), Vector2(0.31, 2.75), Vector2(0.4, 2.95), Vector2(0.38, 3.15)]), 9, at, lean)
	k.tone = Color("6c6f76")
	for y: float in [0.1, 1.05]:
		k.lathe(PackedVector2Array([Vector2(0.49, y), Vector2(0.48, y + 0.14)]), 9, at, lean)
	k.beam(Vector3(-0.62, 1.16, -0.1), Vector3(0.62, 1.16, -0.1), 0.18, 0.18)   # trunnions
	_mouth(k, at + lean * Vector3(0, 3.16, 0), lean, 0.22)
	for p: Array in [[1.35, 0.22, 1.1], [1.75, 0.22, 1.3], [1.4, 0.22, 1.5], [1.5, 0.58, 1.3]]:
		h.blob(Vector3(p[0], p[1], p[2]), Vector3.ONE * 0.23, IRON, 5, 3)


static func _thrower(k: MeshKit, h: Hazard) -> void:
	var top := Vector3(0, 5.0, 0)
	k.tone = WOOD
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.beam(Vector3(2.2 * s, 0, 2.3 * z), Vector3(0.95 * s, 5.0, 0.2 * z), 0.32, 0.32, Vector3.BACK)
		k.beam(Vector3(2.15 * s, 0.35, -2.5), Vector3(2.15 * s, 0.35, 2.5), 0.3, 0.3)
		k.beam(Vector3(1.6 * s, 2.4, -1.35), Vector3(1.6 * s, 2.4, 1.35), 0.2, 0.2)
	for z: float in [-2.1, 2.1]:
		k.beam(Vector3(-2.3, 0.4, z), Vector3(2.3, 0.4, z), 0.3, 0.3)
	k.tone = DARK
	k.beam(top - Vector3(1.4, 0, 0), top + Vector3(1.4, 0, 0), 0.4, 0.4)
	var d := Vector3(0, -0.42, 0.91)   # the arm: long end down behind, short end up before
	k.tone = PALE
	k.tube(PackedVector3Array([top + Vector3(0, 0.3, 0) - d * 3.4, top + Vector3(0, 0.3, 0), top + Vector3(0, 0.3, 0) + d * 6.3]), 0.3, 0.14, 6)
	k.tone = ROPE
	for i in 3:
		k.box(Vector3(0.66, 0.66, 0.2), top + Vector3(0, 0.3, 0) + d * (-0.9 + 1.5 * i))
	k.tone = DARK
	var front := top + Vector3(0, 0.3, 0) - d * 3.3
	k.beam(front - Vector3(1.2, 0, 0), front + Vector3(1.2, 0, 0), 0.24, 0.24)
	k.line = 0.5
	k.tone = ROPE
	for i in 6:   # the ropes men pull
		var x := -1.1 + 0.44 * i
		k.tube(PackedVector3Array([front + Vector3(x, 0, 0), Vector3(x * 1.7, 1.2 + 0.25 * (i % 2), front.z - 0.9)]), 0.07, -1.0, 3)
	var tip := top + Vector3(0, 0.3, 0) + d * 6.2
	for s: float in [-1.0, 1.0]:
		k.tube(PackedVector3Array([tip, Vector3(0.28 * s, 0.75, 3.6)]), 0.06, -1.0, 3)
	k.line = 1.0
	h.rock(Vector3(0, 0.6, 3.5), Vector3(0.62, 0.52, 0.55), Color("a39a8a"), 7, 6, 3, 0.12)   # the stone in its sling
	h.rock(Vector3(2.6, 0.45, 3.6), Vector3(0.6, 0.5, 0.55), Color("8d8577"), 8, 5, 3)
	h.rock(Vector3(3.3, 0.4, 3.0), Vector3(0.5, 0.45, 0.5), Color("a39a8a"), 9, 5, 3)
