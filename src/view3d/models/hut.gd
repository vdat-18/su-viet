extends RefCounted
## Small houses, door on +Z (towards the player), ridge along X. Footprint about 7.6 m: the circle of a "hut" in the rules.
##   0 village house on the ground: clay walls, thick straw (10th-20th century, the delta)
##   1 Dong Son house on stilts: saddle roof with raised gables and bird heads
##   2 Oc Eo house on stilts: heavy palm-leaf roof, screens in the gables, a boat under the floor
##   3 low house with a tiled roof, wooden front     4 post station of the 19th century, open porch, bronze bell
##   5 forest shelter: leaves, no walls               6 house on stilts at a canal: y = 0 is the water
## Sure: stilts and raised gables on Dong Son drums; houses on posts with leaf roofs and wooden fences in the Chinese notes
## on Funan; tiles and timber at Dai La; clay and straw villages. Inferred: the sag of the roof, all colours. Invented:
## the jar, the plank, the size. The plaque of the station is blank on purpose: no writing in the models.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(8.0, 7.5, 7.0)
const SIZES := [Vector3(8, 6.9, 6.6), Vector3(9.5, 8.6, 6), Vector3(8, 8.8, 6.6), Vector3(8.6, 6.6, 6.6), Vector3(9.4, 6.6, 6.2), Vector3(6.6, 4.4, 5), Vector3(8, 6.6, 7.6)]
const TRIS := 850
const VARIANTS := 7


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	match variant:
		0: _clay(k, b)
		1: _dong_son(k, b)
		2: _oc_eo(k, b)
		3: _tiled(k, b)
		4: _station(k, b)
		5: _shelter(k, b)
		_: _canal(k, b)
	b.flush()


static func _jar(k: MeshKit, at: Vector3, s := 1.0) -> void:
	var was := k.soft
	k.soft = 0.5
	k.tone = Color("8a4a2c")
	k.lathe(PackedVector2Array([Vector2(0.3, 0), Vector2(0.54, 0.45), Vector2(0.48, 0.75), Vector2(0.26, 0.98), Vector2(0.36, 1.1)]), 7, at, Basis.from_scale(Vector3.ONE * s))
	k.tone = Color("3c5a60")   # rain water in it
	k.line = 0.0
	k.cylinder(0.25 * s, 0.03, at + Vector3(0, 1.1 * s, 0), 6)
	k.line = 1.0
	k.soft = was


## A flat basket for drying, leaning or lying: a pale disc with a darker rim.
static func _tray(k: MeshKit, at: Vector3, r: float, lean := Basis(), grain := Color("e6c26a")) -> void:
	k.tone = Color("9a7434")
	k.line = 0.6
	k.lathe(PackedVector2Array([Vector2(r * 0.86, 0), Vector2(r, 0.16)]), 9, at, lean)
	k.tone = grain
	k.line = 0.0
	k.lathe(PackedVector2Array([Vector2(r * 0.84, 0.14), Vector2(r * 0.8, 0.19)]), 9, at, lean)
	k.line = 1.0


static func _clay(k: MeshKit, b: Kit) -> void:
	var wall := Color("dcbb86")
	k.made = MeshKit.M_CLAY
	k.tone = Color("b08a5c")
	b.block(Vector3(7.6, 0.7, 5.6), Vector3(0, -0.3, 0.1), Vector2(0.97, 0.96))
	k.tone = wall
	k.box(Vector3(6.2, 3.0, 4.1), Vector3(0, 1.8, 0))
	b.under_eaves(wall, 3.1, 2.05, 0.0, 3.1, 0.95)
	for s: float in [-1.0, 1.0]:   # the clay is darker where the rain splashes
		b.plate(Color("b58a58"), Vector3(0, 0.62, 2.05 * s), 6.1, 0.5, Vector3(0, 0, s))
		b.plate(Color("b58a58"), Vector3(3.1 * s, 0.62, 0), 4.0, 0.5, Vector3(s, 0, 0))
	k.made = MeshKit.M_PLAIN
	b.plate(Kit.HOLE, Vector3(-0.3, 1.45, 2.05), 1.7, 2.2, Vector3(0, 0, 1), 0.08)
	b.plate(Kit.HOLE, Vector3(2.0, 1.85, 2.05), 1.2, 0.95, Vector3(0, 0, 1), 0.08)
	# the clay has fallen off at a corner: the lattice of bamboo shows
	b.plate(Color("7a5a34"), Vector3(3.1, 1.25, -1.05), 0.95, 0.8, Vector3(1, 0, 0), 0.06)
	for i in 3:
		b.plate(Kit.BAMBOO, Vector3(3.1, 1.25, -1.35 + 0.3 * i), 0.09, 0.8, Vector3(1, 0, 0), 0.09)
	b.plate(Kit.BAMBOO, Vector3(3.1, 1.25, -1.05), 0.95, 0.09, Vector3(1, 0, 0), 0.11)
	k.tone = Kit.WOOD_DARK   # the frame of the door
	k.line = 0.5
	for x: float in [-1.22, 0.62]:
		k.beam(Vector3(x, 0.3, 2.14), Vector3(x, 2.6, 2.14), 0.16, 0.16, Vector3.FORWARD)
	k.line = 1.0
	k.made = MeshKit.M_WEAVE   # the shutter of woven bamboo stands out on a stick
	k.tone = Color("d2b45e")
	k.beam(Vector3(2.0, 2.45, 2.12), Vector3(2.0, 1.75, 3.05), 1.5, 0.1, Vector3(0, 1, 1))
	k.made = MeshKit.M_PLAIN
	k.tone = Kit.WOOD   # posts of the porch
	for x: float in [-3.1, -1.5, 0.95, 3.1]:
		k.beam(Vector3(x, 0.2, 2.72), Vector3(x, 2.9, 2.72), 0.24, 0.24, Vector3.FORWARD)
	b.thatch_hip(4.0, 3.3, 2.95, 5.85, 2.35, Kit.STRAW, Kit.STRAW_DARK, 3)
	_jar(k, Vector3(3.35, 0.35, 1.5), 1.1)
	_tray(k, Vector3(-2.35, 0.42, 3.15), 0.72)
	# a broom and a carrying pole against the wall
	k.line = 0.5
	k.tone = Kit.BAMBOO
	k.beam(Vector3(-2.7, 0.35, 2.75), Vector3(-2.2, 2.6, 2.15), 0.1, 0.1, Vector3.FORWARD)
	k.line = 1.0


static func _dong_son(k: MeshKit, b: Kit) -> void:
	k.tone = Kit.WOOD_DARK
	for x: float in [-2.7, 0.0, 2.7]:
		for z: float in [-1.6, 1.6]:
			k.beam(Vector3(x, -0.4, z), Vector3(x, 2.1, z), 0.38, 0.38, Vector3.FORWARD)
	k.made = MeshKit.M_WOOD
	k.tone = Color("94683a")
	k.box(Vector3(6.9, 0.3, 4.6), Vector3(0, 2.15, 0))
	# the walls lean outwards like the sides of a boat
	k.tone = Color("c08e50")
	k.loft([PackedVector3Array([Vector3(-2.6, 2.3, -1.45), Vector3(-2.6, 2.3, 1.45), Vector3(2.6, 2.3, 1.45), Vector3(2.6, 2.3, -1.45)]),
		PackedVector3Array([Vector3(-3.2, 4.1, -1.8), Vector3(-3.2, 4.1, 1.8), Vector3(3.2, 4.1, 1.8), Vector3(3.2, 4.1, -1.8)])])
	k.made = MeshKit.M_PLAIN
	b.quad(Kit.HOLE, Vector3(-0.7, 2.35, 1.46), Vector3(0.7, 2.35, 1.46), Vector3(0.7, 3.9, 1.76), Vector3(-0.7, 3.9, 1.76), Vector3(0, 0, 1), 0.07)
	for x: float in [-2.2, -1.4, 1.4, 2.2]:
		for s: float in [-1.0, 1.0]:
			b.quad(Color("94683a"), Vector3(x - 0.07, 2.35, 1.46 * s), Vector3(x + 0.07, 2.35, 1.46 * s), Vector3(x * 1.1 + 0.07, 4.0, 1.78 * s), Vector3(x * 1.1 - 0.07, 4.0, 1.78 * s), Vector3(0, 0, s))
	k.made = MeshKit.M_WEAVE
	k.tone = Color("a87a3a")   # gable screens lean out with the ridge
	k.loft([PackedVector3Array([Vector3(-3.2, 3.9, -1.7), Vector3(-3.2, 3.9, 1.7), Vector3(-4.1, 7.0, 0)]), PackedVector3Array([Vector3(3.2, 3.9, -1.7), Vector3(3.2, 3.9, 1.7), Vector3(4.1, 7.0, 0)])])
	k.made = MeshKit.M_PLAIN
	b.saddle(3.55, 2.75, 3.95, 6.35, 1.75, 1.2, Kit.STRAW, Kit.STRAW_DARK)
	b.birds(4.75, 8.25)
	k.tone = Color("94683a")   # ladder
	k.beam(Vector3(0, -0.2, 4.0), Vector3(0, 2.2, 2.3), 1.3, 0.16)
	for i in 4:
		var t := 0.15 + 0.23 * i
		b.quad(Kit.WOOD_DARK, Vector3(-0.6, lerpf(-0.2, 2.2, t), lerpf(4.0, 2.3, t)), Vector3(0.6, lerpf(-0.2, 2.2, t), lerpf(4.0, 2.3, t)), Vector3(0.6, lerpf(-0.2, 2.2, t + 0.07), lerpf(4.0, 2.3, t + 0.07)), Vector3(-0.6, lerpf(-0.2, 2.2, t + 0.07), lerpf(4.0, 2.3, t + 0.07)), Vector3(0, 1, 1), 0.12)
	_jar(k, Vector3(2.9, 2.3, 1.95), 0.8)


static func _oc_eo(k: MeshKit, b: Kit) -> void:
	k.tone = Color("5e4127")
	for x: float in [-2.9, 0.0, 2.9]:
		for z: float in [-2.0, 2.0]:
			k.beam(Vector3(x, -0.6, z), Vector3(x, 2.4, z), 0.34, 0.34, Vector3.FORWARD)
	k.made = MeshKit.M_WOOD
	k.tone = Color("a87844")
	k.box(Vector3(7.4, 0.28, 6.0), Vector3(0, 2.35, 0.5))
	k.tone = Color("c0905a")
	k.box(Vector3(6.0, 1.9, 3.9), Vector3(0, 3.4, -0.3))
	b.under_eaves(Color("c0905a"), 3.0, 1.95, -0.3, 4.3, 0.7)
	k.made = MeshKit.M_PLAIN
	b.plate(Kit.HOLE, Vector3(0.9, 3.35, 1.65), 1.4, 1.7, Vector3(0, 0, 1), 0.07)
	k.made = MeshKit.M_WEAVE   # woven screens in the gables
	k.tone = Color("a8883e")
	b.gables(3.3, 2.5, 4.1, 7.2)
	k.made = MeshKit.M_PLAIN
	b.thatch(4.0, 3.3, 4.2, 7.75, Color("c2934e"), Color("7a5a32"), 4)
	k.tone = Color("94683a")   # rail of the porch, steps
	for x: float in [-3.5, -1.2, 3.5]:
		k.beam(Vector3(x, 2.4, 3.35), Vector3(x, 3.6, 3.35), 0.18, 0.18, Vector3.FORWARD)
	k.beam(Vector3(-3.6, 3.4, 3.35), Vector3(-1.1, 3.4, 3.35), 0.16, 0.16)
	k.beam(Vector3(1.0, -0.2, 5.0), Vector3(1.0, 2.45, 3.5), 1.3, 0.16)
	k.tone = Color("6b4524")   # the boat under the floor
	k.hull([[-2.5, 0.12, 0.95, 0.06, 0.55], [-1.2, 0.5, 0.75, 0.25, 0.1], [1.2, 0.5, 0.75, 0.25, 0.1], [2.5, 0.12, 0.95, 0.06, 0.55]], 0.2)


static func _tiled(k: MeshKit, b: Kit) -> void:
	var tile := Color("b4583a")
	var dark := Color("78402a")
	var white := Color("e2d2ac")
	k.made = MeshKit.M_BRICK
	k.tone = Color("a8826a")
	k.box(Vector3(8.2, 0.75, 6.2), Vector3(0, 0.05, 0.1))
	k.tone = Color("b9ab92")   # steps
	k.box(Vector3(2.2, 0.35, 0.7), Vector3(0, 0.0, 3.5))
	k.made = MeshKit.M_WOOD
	k.tone = Color("9a6434")
	k.box(Vector3(7.0, 2.8, 4.0), Vector3(0, 1.8, -0.3))
	k.made = MeshKit.M_CLAY
	k.tone = white   # gable walls of plastered brick
	for s: float in [-1.0, 1.0]:
		k.loft([PackedVector3Array([Vector3(3.55 * s - 0.2, 0.3, -2.5), Vector3(3.55 * s - 0.2, 0.3, 1.9), Vector3(3.55 * s - 0.2, 3.1, 2.2), Vector3(3.55 * s - 0.2, 5.1, -0.1), Vector3(3.55 * s - 0.2, 3.1, -2.5)]),
			PackedVector3Array([Vector3(3.55 * s + 0.2, 0.3, -2.5), Vector3(3.55 * s + 0.2, 0.3, 1.9), Vector3(3.55 * s + 0.2, 3.1, 2.2), Vector3(3.55 * s + 0.2, 5.1, -0.1), Vector3(3.55 * s + 0.2, 3.1, -2.5)])])
		k.made = MeshKit.M_BRICK   # the plaster has come off at the foot
		b.quad(Color("a8583c"), Vector3(3.75 * s, 0.42, -2.3), Vector3(3.75 * s, 0.42, 0.6), Vector3(3.75 * s, 0.8, 0.1), Vector3(3.75 * s, 1.5, -1.7), Vector3(s, 0, 0), 0.04)
		k.made = MeshKit.M_CLAY
	k.made = MeshKit.M_PLAIN
	for i in 5:   # a front of folding doors, one pair open
		var x := -2.52 + 1.26 * i
		b.plate(Kit.HOLE if i == 2 else (Color("6b3d22") if i % 2 == 0 else Color("7d4a29")), Vector3(x, 1.65, 1.7), 1.12, 2.15, Vector3(0, 0, 1), 0.07)
		if i != 2:   # slats in the upper half
			for j in 3:
				b.plate(Color("c48a4e"), Vector3(x - 0.3 + 0.3 * j, 1.95, 1.7), 0.1, 1.2, Vector3(0, 0, 1), 0.1)
	k.tone = Color("5e3520")
	for x: float in [-3.3, -1.15, 1.15, 3.3]:
		k.beam(Vector3(x, 0.55, 2.75), Vector3(x, 3.0, 2.75), 0.28, 0.28, Vector3.FORWARD)
		k.tone = Color("b9ab92")
		b.block(Vector3(0.5, 0.25, 0.5), Vector3(x, 0.42, 2.75), Vector2(0.8, 0.8))
		k.tone = Color("5e3520")
	k.beam(Vector3(-3.7, 2.95, 2.75), Vector3(3.7, 2.95, 2.75), 0.24, 0.3)
	b.tiles(4.2, 3.45, 3.1, 5.5, tile, dark, white)
	_jar(k, Vector3(-3.5, 0.42, 3.0), 0.75)
	k.tone = Color("8a4a2c")   # a plant in a pot by the steps
	k.lathe(PackedVector2Array([Vector2(0.26, 0), Vector2(0.4, 0.5)]), 6, Vector3(1.9, 0.42, 3.05))
	_bush(k, Vector3(1.9, 1.2, 3.05), 0.55)


static func _bush(k: MeshKit, at: Vector3, r: float) -> void:
	k.made = MeshKit.M_LEAF
	k.soft = 1.0
	k.line = 0.0
	k.tone = Color("6f8f46")
	k.ball(r, at, 6, 4, 0.9)
	k.made = MeshKit.M_PLAIN
	k.soft = 0.0
	k.line = 1.0


static func _station(k: MeshKit, b: Kit) -> void:
	k.made = MeshKit.M_CLAY
	k.tone = Color("b08a5c")
	k.box(Vector3(9.0, 0.6, 5.6), Vector3(0, 0.0, 0.2))
	k.made = MeshKit.M_WOOD
	k.tone = Color("b07c44")
	k.box(Vector3(5.4, 2.9, 3.4), Vector3(-1.5, 1.7, -0.6))
	k.made = MeshKit.M_WEAVE
	b.gables(3.9, 2.2, 3.0, 5.0)
	k.made = MeshKit.M_PLAIN
	k.tone = Kit.WOOD_DARK
	for x: float in [-4.0, -1.4, 1.2, 4.0]:
		k.beam(Vector3(x, 0.2, 2.5), Vector3(x, 3.0, 2.5), 0.28, 0.28, Vector3.FORWARD)
	k.beam(Vector3(4.0, 0.2, -2.0), Vector3(4.0, 3.0, -2.0), 0.28, 0.28, Vector3.FORWARD)
	b.plate(Kit.HOLE, Vector3(-1.5, 1.45, 1.1), 1.7, 2.2, Vector3(0, 0, 1), 0.07)
	for x: float in [-3.4, 0.4]:
		b.plate(Color("6b4526"), Vector3(x, 1.8, 1.1), 1.0, 1.2, Vector3(0, 0, 1), 0.07)
		for i in 2:
			b.plate(Color("c99a5b"), Vector3(x - 0.2 + 0.4 * i, 1.8, 1.1), 0.1, 1.2, Vector3(0, 0, 1), 0.1)
	b.thatch(4.6, 3.1, 3.05, 5.7, Color("b07c3e"), Color("6a4522"), 4)
	k.tone = Color("c99a5b")   # a blank plaque over the door
	k.box(Vector3(2.0, 0.6, 0.14), Vector3(-1.5, 2.15, 2.72))
	k.tone = Color("b0793a")   # the bronze bell in the open bay, where the runners start
	k.lathe(PackedVector2Array([Vector2(0.55, 0), Vector2(0.48, 0.3), Vector2(0.38, 0.85), Vector2(0.12, 1.05)]), 7, Vector3(2.6, 1.3, 1.4))
	k.tone = Kit.WOOD_DARK
	k.beam(Vector3(1.9, 2.5, 1.4), Vector3(4.0, 2.5, 1.4), 0.2, 0.2)
	k.beam(Vector3(2.6, 2.3, 1.4), Vector3(2.6, 2.5, 1.4), 0.1, 0.1, Vector3.FORWARD)
	k.tone = Color("94683a")   # bench and mail tubes
	k.box(Vector3(2.0, 0.55, 0.7), Vector3(2.7, 0.55, -0.9))
	for i in 3:
		k.tone = Kit.BAMBOO if i != 1 else Color("b8321f")
		k.beam(Vector3(2.1 + 0.5 * i, 0.95, -1.25), Vector3(2.1 + 0.5 * i, 0.95, -0.45), 0.24, 0.24)


static func _shelter(k: MeshKit, b: Kit) -> void:
	k.tone = Color("6b4e2a")
	for x: float in [-2.6, 2.6]:
		for z: float in [-1.7, 1.9]:
			k.beam(Vector3(x, -0.3, z), Vector3(x, 2.9, z), 0.22, 0.22, Vector3.FORWARD)
		k.beam(Vector3(x, -0.3, 0.0), Vector3(x, 4.5, 0.0), 0.24, 0.24, Vector3.FORWARD)
	# palm leaves in two courses, the older ones brown, tips hanging over
	b.thatch(3.3, 2.75, 2.75, 4.7, Color("94954c"), Color("6d6430"), 3)
	k.tone = Kit.BAMBOO   # a sleeping platform, a basket
	k.box(Vector3(4.6, 0.2, 1.9), Vector3(-0.4, 0.75, -0.3))
	for x: float in [-2.4, 1.6]:
		k.box(Vector3(0.2, 0.9, 1.7), Vector3(x, 0.3, -0.3))
	for i in 4:
		b.floor_patch(Color("94863a"), Vector3(-2.2 + 1.2 * i, 0.85, -0.3), 0.12, 1.85)
	k.tone = Color("a9793f")
	k.lathe(PackedVector2Array([Vector2(0.38, 0), Vector2(0.58, 0.85)]), 6, Vector3(2.5, 0.0, 0.9))


static func _canal(k: MeshKit, b: Kit) -> void:
	k.tone = Color("5e4127")
	for x: float in [-3.0, 0.0, 3.0]:
		for z: float in [-2.3, 0.6, 3.3]:
			k.beam(Vector3(x, -2.0, z), Vector3(x, 1.5, z), 0.28, 0.28, Vector3.FORWARD)
	k.made = MeshKit.M_WOOD
	k.tone = Color("b5854a")
	k.box(Vector3(7.4, 0.24, 7.0), Vector3(0, 1.55, 0.3))
	k.tone = Color("c8985a")
	k.box(Vector3(6.2, 2.5, 4.2), Vector3(0, 2.9, -0.7))
	b.under_eaves(Color("c8985a"), 3.1, 2.1, -0.7, 4.1, 0.9)
	k.made = MeshKit.M_PLAIN
	b.plate(Kit.HOLE, Vector3(0.9, 2.7, 1.4), 1.5, 2.0, Vector3(0, 0, 1), 0.07)
	b.plate(Color("4f7f86"), Vector3(-1.7, 2.9, 1.4), 1.6, 1.2, Vector3(0, 0, 1), 0.07)   # a painted shutter
	b.plate(Color("3a6168"), Vector3(-1.7, 2.9, 1.4), 0.12, 1.2, Vector3(0, 0, 1), 0.1)
	b.thatch_hip(3.95, 3.3, 3.95, 6.55, 2.5, Color("c69a52"), Color("7a5a32"), 3)
	k.tone = Color("7d5630")   # two posts hold the eaves over the landing, steps down to the water
	for x: float in [-3.3, 3.3]:
		k.beam(Vector3(x, 1.6, 2.4), Vector3(x, 3.9, 2.4), 0.2, 0.2, Vector3.FORWARD)
	k.beam(Vector3(1.6, -0.6, 5.2), Vector3(1.6, 1.6, 3.7), 1.4, 0.16)
	_jar(k, Vector3(-3.0, 1.67, 2.9), 1.05)
	_jar(k, Vector3(-2.0, 1.67, 3.1), 0.8)
	k.line = 0.5   # washing on a line
	k.tone = Kit.BAMBOO
	k.beam(Vector3(0.0, 3.0, 3.35), Vector3(3.3, 3.1, 3.35), 0.09, 0.09)
	for q: Array in [[0.75, "4f6f8c"], [1.7, "d9cfae"], [2.5, "8c4a34"]]:
		k.tone = Color(str(q[1]))
		k.box(Vector3(0.72, 0.85, 0.06), Vector3(q[0], 2.6, 3.36))
	k.line = 1.0
