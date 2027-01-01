extends RefCounted
## Small houses, door on +Z (towards the player), ridge along X. Footprint about 7.6 m: the circle of a "hut" in the rules.
##   0 village house on the ground: clay walls, thick straw (10th-20th century, the delta)
##   1 Dong Son house on stilts: saddle roof with raised gables and bird heads
##   2 Oc Eo house on stilts: heavy palm-leaf roof, screens in the gables, a boat under the floor
##   3 low house with a tiled roof, wooden front     4 post station of the 19th century, open porch, bronze bell
##   5 forest shelter: one slope of leaves           6 house on stilts at a canal: y = 0 is the water
## Sure: stilts and raised gables on Dong Son drums; houses on posts with leaf roofs and wooden fences in the Chinese notes
## on Funan; tiles and timber at Dai La; clay and straw villages. Inferred: the sag of the roof, all colours. Invented:
## the jar, the plank, the size. The plaque of the station is blank on purpose: no writing in the models.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(8.0, 7.5, 7.0)
const SIZES := [Vector3(8, 6, 6.6), Vector3(9.5, 8.2, 6), Vector3(8, 8.2, 6.6), Vector3(8.6, 6.2, 6.6), Vector3(9.4, 6, 6.2), Vector3(6.6, 4.4, 5), Vector3(8, 6.6, 7.6)]
const TRIS := 500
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


## Two courses of straw and a ridge tied down: what makes a roof of thatch.
static func thatch(k: MeshKit, b: Kit, wide: float, deep: float, low: float, high: float, tone: Color, dark: Color, seams := 4) -> void:
	k.tone = dark
	b.gable(wide, deep, low, high - 0.35, 0.4)
	k.tone = tone
	b.gable(wide * 0.95, deep * 0.76, lerpf(low, high, 0.26), high + 0.1, 0.36)
	k.tone = dark
	k.beam(Vector3(-wide * 0.97, high + 0.15, 0), Vector3(wide * 0.97, high + 0.15, 0), 0.85, 0.36)
	var xs := []
	for i in seams:
		xs.append(lerpf(-wide * 0.8, wide * 0.8, (i + 0.5) / seams) + 0.25 * (i % 2))
	b.strips(dark, xs, deep * 0.76, lerpf(low, high, 0.26), high + 0.1, 0.16, 0.2, 0.96)


## The gable wall that fills the triangle under a saddle roof.
static func gables(k: MeshKit, w: float, d: float, low: float, high: float) -> void:
	k.loft([PackedVector3Array([Vector3(-w, low, -d), Vector3(-w, low, d), Vector3(-w, high, 0)]), PackedVector3Array([Vector3(w, low, -d), Vector3(w, low, d), Vector3(w, high, 0)])])


static func _jar(k: MeshKit, at: Vector3, s := 1.0) -> void:
	k.tone = Color("8a4a2c")
	k.lathe(PackedVector2Array([Vector2(0.3, 0), Vector2(0.52, 0.5), Vector2(0.28, 0.95), Vector2(0.36, 1.05)]), 6, at, Basis.from_scale(Vector3.ONE * s))


static func _clay(k: MeshKit, b: Kit) -> void:
	k.tone = Color("b08a5c")
	b.block(Vector3(7.6, 0.65, 5.6), Vector3(0, -0.3, 0.1), Vector2(0.97, 0.96))
	k.tone = Kit.PLASTER
	k.box(Vector3(6.4, 2.6, 4.2), Vector3(0, 1.6, 0))
	gables(k, 3.0, 2.1, 2.8, 5.0)
	for s: float in [-1.0, 1.0]:   # the clay is darker where the rain splashes; bamboo shows at one corner
		b.plate(Color("c79f68"), Vector3(0, 0.62, 2.1 * s), 6.3, 0.55, Vector3(0, 0, s))
		b.plate(Color("c79f68"), Vector3(3.2 * s, 0.62, 0), 4.1, 0.55, Vector3(s, 0, 0))
	b.plate(Kit.HOLE, Vector3(-0.3, 1.45, 2.1), 1.7, 2.2, Vector3(0, 0, 1), 0.08)
	b.plate(Kit.HOLE, Vector3(2.1, 1.9, 2.1), 1.2, 0.95, Vector3(0, 0, 1), 0.08)
	k.tone = Kit.BAMBOO   # the shutter stands out on a stick
	k.beam(Vector3(2.1, 2.5, 2.16), Vector3(2.1, 1.75, 3.0), 1.5, 0.1, Vector3(0, 1, 1))
	k.tone = Kit.WOOD   # posts of the porch
	for x: float in [-3.1, -1.35, 0.75, 3.1]:
		k.beam(Vector3(x, 0.2, 2.72), Vector3(x, 2.9, 2.72), 0.22, 0.22, Vector3.FORWARD)
	thatch(k, b, 3.95, 3.35, 2.55, 5.6, Kit.STRAW, Kit.STRAW_DARK, 5)
	_jar(k, Vector3(3.3, 0.3, 1.6), 1.1)


static func _dong_son(k: MeshKit, b: Kit) -> void:
	k.tone = Kit.WOOD_DARK
	for x: float in [-2.7, 0.0, 2.7]:
		for z: float in [-1.6, 1.6]:
			k.beam(Vector3(x, -0.4, z), Vector3(x, 2.1, z), 0.38, 0.38, Vector3.FORWARD)
	k.tone = Color("94683a")
	k.box(Vector3(6.9, 0.3, 4.6), Vector3(0, 2.15, 0))
	# the walls lean outwards like the sides of a boat
	k.tone = Color("c08e50")
	k.loft([PackedVector3Array([Vector3(-2.6, 2.3, -1.45), Vector3(-2.6, 2.3, 1.45), Vector3(2.6, 2.3, 1.45), Vector3(2.6, 2.3, -1.45)]),
		PackedVector3Array([Vector3(-3.2, 4.1, -1.8), Vector3(-3.2, 4.1, 1.8), Vector3(3.2, 4.1, 1.8), Vector3(3.2, 4.1, -1.8)])])
	b.quad(Kit.HOLE, Vector3(-0.7, 2.35, 1.46), Vector3(0.7, 2.35, 1.46), Vector3(0.7, 3.9, 1.76), Vector3(-0.7, 3.9, 1.76), Vector3(0, 0, 1), 0.07)
	for x: float in [-2.2, -1.4, 1.4, 2.2]:
		for s: float in [-1.0, 1.0]:
			b.quad(Color("94683a"), Vector3(x - 0.07, 2.35, 1.46 * s), Vector3(x + 0.07, 2.35, 1.46 * s), Vector3(x * 1.1 + 0.07, 4.0, 1.78 * s), Vector3(x * 1.1 - 0.07, 4.0, 1.78 * s), Vector3(0, 0, s))
	k.tone = Color("8f6830")   # gable screens lean out with the ridge
	k.loft([PackedVector3Array([Vector3(-3.2, 3.9, -1.7), Vector3(-3.2, 3.9, 1.7), Vector3(-4.1, 7.0, 0)]), PackedVector3Array([Vector3(3.2, 3.9, -1.7), Vector3(3.2, 3.9, 1.7), Vector3(4.1, 7.0, 0)])])
	k.tone = Kit.STRAW_DARK
	b.gable(3.7, 2.9, 3.6, 5.9, 0.34, 0.0, 1.3, 1.1)
	k.tone = Color("c7963f")
	b.gable(3.5, 2.3, 4.25, 6.4, 0.34, 0.0, 1.45, 1.1)
	# bird heads on both ends of the ridge, looking outwards
	for s: float in [-1.0, 1.0]:
		k.tone = Kit.WOOD
		k.tube(PackedVector3Array([Vector3(4.3 * s, 7.6, 0), Vector3(4.75 * s, 8.5, 0), Vector3(5.1 * s, 8.65, 0)]), 0.2, 0.17, 4)
		k.tone = Color("e6d2a5")
		k.beam(Vector3(5.05 * s, 8.65, 0), Vector3(5.8 * s, 8.4, 0), 0.16, 0.14)
	k.tone = Color("94683a")   # ladder
	k.beam(Vector3(0, -0.2, 4.0), Vector3(0, 2.2, 2.3), 1.3, 0.16)
	for i in 4:
		var t := 0.15 + 0.23 * i
		b.quad(Kit.WOOD_DARK, Vector3(-0.6, lerpf(-0.2, 2.2, t), lerpf(4.0, 2.3, t)), Vector3(0.6, lerpf(-0.2, 2.2, t), lerpf(4.0, 2.3, t)), Vector3(0.6, lerpf(-0.2, 2.2, t + 0.07), lerpf(4.0, 2.3, t + 0.07)), Vector3(-0.6, lerpf(-0.2, 2.2, t + 0.07), lerpf(4.0, 2.3, t + 0.07)), Vector3(0, 1, 1), 0.12)


static func _oc_eo(k: MeshKit, b: Kit) -> void:
	k.tone = Color("5e4127")
	for x: float in [-2.9, 0.0, 2.9]:
		for z: float in [-2.0, 2.0]:
			k.beam(Vector3(x, -0.6, z), Vector3(x, 2.4, z), 0.34, 0.34, Vector3.FORWARD)
	k.tone = Color("94683a")
	k.box(Vector3(7.4, 0.28, 6.0), Vector3(0, 2.35, 0.5))
	k.tone = Color("b98a52")
	k.box(Vector3(6.0, 1.9, 3.9), Vector3(0, 3.4, -0.3))
	b.plate(Kit.HOLE, Vector3(0.9, 3.35, 1.65), 1.4, 1.7, Vector3(0, 0, 1), 0.07)
	for x: float in [-2.6, -1.9, -1.2, -0.5, 2.3]:
		b.plate(Color("8f6434"), Vector3(x, 3.4, 1.65), 0.14, 1.8, Vector3(0, 0, 1))
	k.tone = Color("8a7434")   # woven screens in the gables
	gables(k, 3.2, 2.5, 4.1, 7.2)
	k.tone = Color("7a5a32")
	b.gable(4.0, 3.4, 3.85, 7.4, 0.45)
	k.tone = Color("b08a50")
	b.gable(3.8, 2.75, 4.75, 7.9, 0.42)
	b.strips(Color("7a5a32"), [-2.9, -1.6, -0.2, 1.1, 2.6], 2.75, 4.75, 7.9, 0.16, 0.15, 0.96)
	k.tone = Color("7a5a32")
	k.beam(Vector3(-3.9, 7.95, 0), Vector3(3.9, 7.95, 0), 0.8, 0.34)
	k.tone = Color("94683a")   # rail of the porch, steps
	for x: float in [-3.5, -1.2, 3.5]:
		k.beam(Vector3(x, 2.4, 3.35), Vector3(x, 3.6, 3.35), 0.18, 0.18, Vector3.FORWARD)
	k.beam(Vector3(-3.6, 3.4, 3.35), Vector3(-1.1, 3.4, 3.35), 0.16, 0.16)
	k.beam(Vector3(1.0, -0.2, 5.0), Vector3(1.0, 2.45, 3.5), 1.3, 0.16)
	k.tone = Color("6b4524")   # the boat under the floor
	k.hull([[-2.5, 0.12, 0.95, 0.06, 0.55], [-1.2, 0.5, 0.75, 0.25, 0.1], [1.2, 0.5, 0.75, 0.25, 0.1], [2.5, 0.12, 0.95, 0.06, 0.55]], 0.2)


static func _tiled(k: MeshKit, b: Kit) -> void:
	var tile := Color("b06038")
	var dark := Color("78402a")
	k.tone = Color("a59c8a")
	k.box(Vector3(8.2, 0.75, 6.2), Vector3(0, 0.05, 0.1))
	k.tone = Color("94602f")
	k.box(Vector3(7.0, 2.6, 4.0), Vector3(0, 1.7, -0.3))
	k.tone = Color("d9c49a")   # gable walls of plastered brick
	for s: float in [-1.0, 1.0]:
		k.loft([PackedVector3Array([Vector3(3.55 * s - 0.2, 0.3, -2.5), Vector3(3.55 * s - 0.2, 0.3, 1.9), Vector3(3.55 * s - 0.2, 2.9, 2.2), Vector3(3.55 * s - 0.2, 5.1, -0.1), Vector3(3.55 * s - 0.2, 2.9, -2.5)]),
			PackedVector3Array([Vector3(3.55 * s + 0.2, 0.3, -2.5), Vector3(3.55 * s + 0.2, 0.3, 1.9), Vector3(3.55 * s + 0.2, 2.9, 2.2), Vector3(3.55 * s + 0.2, 5.1, -0.1), Vector3(3.55 * s + 0.2, 2.9, -2.5)])])
	for i in 5:   # a front of folding doors, one pair open
		b.plate(Kit.HOLE if i == 2 else (Color("6b3d22") if i % 2 == 0 else Color("7d4a29")), Vector3(-2.52 + 1.26 * i, 1.65, 1.7), 1.12, 2.15, Vector3(0, 0, 1), 0.07)
	k.tone = Color("5e3520")
	for x: float in [-3.3, -1.15, 1.15, 3.3]:
		k.beam(Vector3(x, 0.35, 2.75), Vector3(x, 2.95, 2.75), 0.3, 0.3, Vector3.FORWARD)
	k.beam(Vector3(-3.7, 2.85, 2.75), Vector3(3.7, 2.85, 2.75), 0.24, 0.3)
	k.tone = dark
	b.gable(4.2, 3.45, 2.8, 5.25, 0.3, 0.07)
	k.tone = tile
	b.gable(4.05, 3.25, 3.05, 5.45, 0.26, 0.07)
	b.strips(dark, [-3.5, -2.8, -2.1, -1.4, -0.7, 0.0, 0.7, 1.4, 2.1, 2.8, 3.5], 3.25, 3.05, 5.45, 0.13, 0.06, 0.97, 0.07)
	k.tone = dark
	k.beam(Vector3(-4.1, 5.55, 0), Vector3(4.1, 5.55, 0), 0.5, 0.42)
	for s: float in [-1.0, 1.0]:
		k.tone = Color("d9c49a")
		b.block(Vector3(0.5, 0.75, 0.6), Vector3(4.0 * s, 5.5, 0), Vector2(0.6, 0.7))
	k.tone = Color("a59c8a")   # steps
	k.box(Vector3(2.2, 0.35, 0.7), Vector3(0, 0.0, 3.5))


static func _station(k: MeshKit, b: Kit) -> void:
	k.tone = Color("b08a5c")
	k.box(Vector3(9.0, 0.6, 5.6), Vector3(0, 0.0, 0.2))
	k.tone = Color("a8743c")
	k.box(Vector3(5.4, 2.7, 3.4), Vector3(-1.5, 1.6, -0.6))
	gables(k, 3.9, 2.2, 3.0, 5.0)
	k.tone = Kit.WOOD_DARK
	for x: float in [-4.0, -1.4, 1.2, 4.0]:
		k.beam(Vector3(x, 0.2, 2.5), Vector3(x, 3.0, 2.5), 0.28, 0.28, Vector3.FORWARD)
	k.beam(Vector3(4.0, 0.2, -2.0), Vector3(4.0, 3.0, -2.0), 0.28, 0.28, Vector3.FORWARD)
	b.plate(Kit.HOLE, Vector3(-1.5, 1.45, 1.1), 1.7, 2.2, Vector3(0, 0, 1), 0.07)
	for x: float in [-3.4, 0.4]:
		b.plate(Color("6b4526"), Vector3(x, 1.8, 1.1), 1.0, 1.2, Vector3(0, 0, 1), 0.07)
		for i in 2:
			b.plate(Color("c99a5b"), Vector3(x - 0.2 + 0.4 * i, 1.8, 1.1), 0.1, 1.2, Vector3(0, 0, 1), 0.1)
	hut_roof_dark(k, b)
	k.tone = Color("c99a5b")   # a blank plaque over the door
	k.box(Vector3(1.9, 0.6, 0.14), Vector3(-1.5, 2.95, 2.62))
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


static func hut_roof_dark(k: MeshKit, b: Kit) -> void:
	thatch(k, b, 4.6, 3.1, 2.85, 5.5, Color("94652f"), Color("5a3a1e"), 6)


static func _shelter(k: MeshKit, b: Kit) -> void:
	k.tone = Color("6b4e2a")
	for x: float in [-2.7, 0.0, 2.7]:
		k.beam(Vector3(x, -0.3, 1.7), Vector3(x, 3.9, 1.7), 0.22, 0.22, Vector3.FORWARD)
		k.beam(Vector3(x, -0.3, -1.9), Vector3(x, 1.5, -1.9), 0.2, 0.2, Vector3.FORWARD)
	k.beam(Vector3(-3.1, 3.8, 1.7), Vector3(3.1, 3.8, 1.7), 0.2, 0.2)
	# one slope of palm leaves in three courses, ragged edges
	for i in 3:
		k.tone = [Color("7a8a3c"), Color("93984a"), Color("6a7a34")][i]
		var z0 := 2.5 - 1.75 * i
		var y0 := 4.3 - 1.05 * i
		var w := 3.25 - 0.08 * i
		k.loft([PackedVector3Array([Vector3(-w, y0, z0), Vector3(w, y0, z0), Vector3(w, y0 + 0.24, z0), Vector3(-w, y0 + 0.24, z0)]),
			PackedVector3Array([Vector3(-w - 0.15, y0 - 1.3, z0 - 2.15), Vector3(w + 0.15, y0 - 1.3, z0 - 2.15), Vector3(w + 0.15, y0 - 1.1, z0 - 2.15), Vector3(-w - 0.15, y0 - 1.1, z0 - 2.15)])])
		for j in 6:
			var x := lerpf(-2.8, 2.8, j / 5.0) + 0.2 * (i % 2)
			b.quad(Color("4f6128"), Vector3(x - 0.08, y0 + 0.24, z0), Vector3(x + 0.08, y0 + 0.24, z0), Vector3(x + 0.05, y0 - 1.05, z0 - 2.1), Vector3(x - 0.1, y0 - 1.05, z0 - 2.1), Vector3.UP, 0.05)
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
	k.tone = Color("a9793f")
	k.box(Vector3(7.4, 0.24, 7.0), Vector3(0, 1.55, 0.3))
	for i in 5:
		b.floor_patch(Color("7d5630"), Vector3(-2.9 + 1.45 * i, 1.67, 2.75), 0.1, 2.1)
	k.tone = Color("c08e50")
	k.box(Vector3(6.2, 2.3, 4.2), Vector3(0, 2.8, -0.7))
	gables(k, 2.95, 2.3, 3.8, 5.7)
	b.plate(Kit.HOLE, Vector3(0.9, 2.7, 1.4), 1.5, 2.0, Vector3(0, 0, 1), 0.07)
	b.plate(Color("4f7f86"), Vector3(-1.7, 2.9, 1.4), 1.6, 1.2, Vector3(0, 0, 1), 0.07)   # a painted shutter
	b.plate(Color("3a6168"), Vector3(-1.7, 2.9, 1.4), 0.12, 1.2, Vector3(0, 0, 1), 0.1)
	for x: float in [-2.9, 2.6]:
		b.plate(Color("94683a"), Vector3(x, 2.8, 1.4), 0.14, 2.2, Vector3(0, 0, 1))
	thatch(k, b, 3.9, 3.3, 3.55, 6.2, Color("b98f4a"), Color("7a5a32"), 5)
	k.tone = Color("7d5630")   # two posts hold the eaves over the landing, steps down to the water
	for x: float in [-3.3, 3.3]:
		k.beam(Vector3(x, 1.6, 2.4), Vector3(x, 3.9, 2.4), 0.2, 0.2, Vector3.FORWARD)
	k.beam(Vector3(1.6, -0.6, 5.2), Vector3(1.6, 1.6, 3.7), 1.4, 0.16)
	_jar(k, Vector3(-3.0, 1.67, 2.9), 1.05)
	_jar(k, Vector3(-2.0, 1.67, 3.1), 0.8)
