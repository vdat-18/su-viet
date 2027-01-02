extends RefCounted
## The people of the country, 18th century to 2007 (docs/research/3d-can-hien-dai.md): nobody fights, everybody carries or
## mends something. Sure: conical leaf hats, brown and indigo cotton, turban and long tunic of the lettered, baskets and sacks.
## Inferred: the floppy green hat of the southern roads and of the youth volunteers (6, 8, 9); use those only after 1954.
## The postal runner (10) is for 1802-58: small hat, leggings, bamboo tube for letters, brass bell. No writing, no badge.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const Modern := preload("res://src/view3d/modern_kit.gd")
const Era := preload("res://src/view3d/era_kit.gd")
const SIZE := Vector3(1.1, 2.3, 1.5)
const TRIS := 480
const VARIANTS := 11   # 0 man in a leaf hat, 1 woman, 2 with a lantern, 3 with a woven screen against wind and rain, 4 sitting,
# 5 scholar in a long tunic with a book, 6 with a shovel, 7 with a bag of earth, 8 porter with a back load, 9 the same under leaves, 10 postal runner

const SKIN := Color("e6aa80")
const TAN := Color("cf8c60")
const BROWN := Color("9a5c40")
const INDIGO := Color("3a5692")
const BLACK := Color("40364a")
const CREAM := Color("f4e8c4")
const SACK := Color("d2aa66")
const ROAD := Color("6f8a50")
const RED := Color("cf452e")


static func build(k: MeshKit, variant := 0) -> void:
	k.stance = Figure.STANCE["sword"]
	match variant:
		0:
			_shirt(k, BROWN, BLACK, TAN)
			_sash(k, INDIGO)
			Modern.cone_hat(k)
		1:
			_woman(k)
		2:
			_shirt(k, INDIGO, BLACK, SKIN)
			_turban(k, BLACK)
			_lantern(k)
		3:
			_shirt(k, BROWN, INDIGO, TAN)
			Modern.cone_hat(k)
			_screen(k)
		4:
			_sitting(k)
		5:
			_scholar(k)
		6:
			k.stance = Figure.STANCE["spear"]
			_shirt(k, ROAD, ROAD.darkened(0.25), SKIN, Modern.INK)
			_sash(k, Modern.INK)
			Modern.floppy_hat(k, Color("8a9a5c"))
			Modern.shovel(k)
		7:
			_shirt(k, Color("ae7046"), BLACK, TAN)
			Modern.cone_hat(k)
			_bag(k)
		8, 9:
			_porter(k, variant == 9)
		10:
			_runner(k)
	Figure.grow_head(k, 1.08)
	k.part(MeshKit.P_BODY)


## Short shirt, trousers rolled to the knee, bare feet or sandals. Ends on the head, for the hat.
static func _shirt(k: MeshKit, coat: Color, trousers: Color, skin: Color, shoe: Variant = null) -> void:
	Troop.legs(k, trousers, skin if shoe == null else trousers, null)
	if shoe is Color:
		Modern.sandals(k, skin)
	Troop.arms(k, coat, skin, skin)
	Troop.chest(k, coat, PackedVector2Array([Vector2(0.37, 0.66), Vector2(0.285, 0.94), Vector2(0.35, 1.3), Vector2(0.17, 1.51)]), 7)
	k.tone = CREAM   # the opening of the shirt
	Modern.mark(k, Vector3(0, 0.98, -0.25), Vector3(0, 1.5, -0.14), 0.12, Vector3(0, 0.1, -1).normalized(), 0.07)
	Troop.head(k, skin)


static func _sash(k: MeshKit, tone: Color) -> void:
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.34, 0.86), Vector2(0.34, 0.97)]), 6, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))


static func _turban(k: MeshKit, tone: Color) -> void:
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.tone = tone
	Era.turned(k, PackedVector2Array([Vector2(0.35, 1.77), Vector2(0.375, 1.86), Vector2(0.34, 1.96)]), 8)
	k.tone = Modern.INK
	Era.turned(k, PackedVector2Array([Vector2(0.27, 1.92), Vector2(0.1, 2.05)]), 6)


## Only what shows under a long skirt or tunic.
static func _shins(k: MeshKit, tone: Color, shoe: Variant) -> void:
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.15 * s, 0.85, 0.0))
		k.tone = tone
		k.beam(Vector3(0.16 * s, 0.08, 0.02), Vector3(0.16 * s, 0.44, 0.0), 0.17, 0.19, Vector3.FORWARD)
		k.tone = shoe if shoe is Color else tone.darkened(0.08)
		k.box(Vector3(0.2, 0.12, 0.38), Vector3(0.17 * s, 0.06, -0.07))


## Long black skirt, brown bodice over a cream bib, black kerchief with its beak under the leaf hat, a basket on her arm.
static func _woman(k: MeshKit) -> void:
	_shins(k, SKIN, null)
	Troop.arms(k, BROWN, BROWN, SKIN, 0.19)
	Troop.chest(k, BLACK, PackedVector2Array([Vector2(0.45, 0.3), Vector2(0.29, 0.92)]), 7)
	k.tone = Color("b25438")
	Era.turned(k, PackedVector2Array([Vector2(0.33, 0.8), Vector2(0.265, 0.97), Vector2(0.32, 1.3), Vector2(0.16, 1.5)]), 7, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.tone = CREAM
	Modern.mark(k, Vector3(0, 0.98, -0.23), Vector3(0, 1.51, -0.13), 0.2, Vector3(0, 0.1, -1).normalized(), 0.08)
	k.tone = Color("7fa04a")
	Era.turned(k, PackedVector2Array([Vector2(0.325, 0.87), Vector2(0.325, 0.96)]), 6, Vector3.ZERO, Basis.from_scale(Figure.WIDE))
	k.box(Vector3(0.1, 0.36, 0.05), Vector3(0.1, 0.74, -0.33))
	Troop.head(k, SKIN)
	k.tone = BLACK
	Era.turned(k, PackedVector2Array([Vector2(0.24, 1.42), Vector2(0.33, 1.62), Vector2(0.33, 1.84)]), 6, Vector3(0, 0, 0.09))
	Modern.cone_hat(k, Color("ecd9a0"), 0.6, false)
	k.part(MeshKit.P_HELD, Figure.SHOULDER_L)
	k.tone = Color("c8964a")
	Era.turned(k, PackedVector2Array([Vector2(0.16, -0.34), Vector2(0.26, -0.1)]), 6, Figure.HAND_L + Vector3(0, 0, -0.1))
	k.tone = Color("7fa04a")
	Era.turned(k, PackedVector2Array([Vector2(0.23, -0.12), Vector2(0.08, 0.06)]), 5, Figure.HAND_L + Vector3(0, 0, -0.1))


## A paper lantern hung from a short bamboo.
static func _lantern(k: MeshKit) -> void:
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	var h := Figure.HAND_R
	k.tone = Color("c8964a")
	k.beam(h + Vector3(0, -0.3, 0), h + Vector3(0, 0.95, 0), 0.06, 0.06, Vector3.FORWARD)
	k.beam(h + Vector3(0, 0.92, 0.03), h + Vector3(0, 0.92, -0.42), 0.05, 0.05)
	var at := h + Vector3(0, 0.36, -0.4)
	k.tone = Color("ffd35a")
	Era.turned(k, PackedVector2Array([Vector2(0.12, 0.0), Vector2(0.23, 0.14), Vector2(0.23, 0.3), Vector2(0.12, 0.44)]), 7, at)
	k.tone = RED
	k.box(Vector3(0.2, 0.07, 0.2), at + Vector3(0, -0.03, 0))
	k.box(Vector3(0.2, 0.08, 0.2), at + Vector3(0, 0.47, 0))


## A big panel of palm spathe and bamboo, held up against the wind.
static func _screen(k: MeshKit) -> void:
	var c := Troop.shield(k, Color("dcb878"), PackedVector2Array([Vector2(-0.5, -0.5), Vector2(-0.56, 0.5), Vector2(-0.3, 0.86), Vector2(0.3, 0.86), Vector2(0.56, 0.5), Vector2(0.5, -0.5)]), Vector3(0.24, 0.05, -0.26))
	k.tone = Color("8a5a2e")
	k.line = 0.0
	for y: float in [-0.3, 0.15, 0.6]:
		k.box(Vector3(0.98, 0.08, 0.05), c + Vector3(0, y, -0.06))
	for x: float in [-0.25, 0.25]:
		k.box(Vector3(0.07, 1.2, 0.05), c + Vector3(x, 0.12, -0.05))
	k.line = 1.0


## On a log, hands out to the warmth; the shader seats him (stance of the rowers).
static func _sitting(k: MeshKit) -> void:
	k.stance = Figure.STANCE["none"]
	_shirt(k, Color("ae7046"), INDIGO, SKIN)
	_turban(k, Color("4a3a52"))
	k.part(MeshKit.P_BODY)
	k.tone = Color("7a5030")
	k.beam(Vector3(-0.5, 0.2, 0.06), Vector3(0.5, 0.2, 0.06), 0.34, 0.36)


## Turban, long black tunic buttoned at the side, white trousers, wooden clogs, a book.
static func _scholar(k: MeshKit) -> void:
	_shins(k, CREAM, Color("8a5a2e"))
	var coat := Color("40364a")
	Troop.arms(k, coat, coat, SKIN, 0.22)
	Troop.chest(k, coat, PackedVector2Array([Vector2(0.46, 0.34), Vector2(0.29, 0.94), Vector2(0.34, 1.3), Vector2(0.18, 1.53)]))
	k.tone = CREAM
	Era.turned(k, PackedVector2Array([Vector2(0.21, 1.44), Vector2(0.19, 1.54)]), 7)
	Modern.mark(k, Vector3(0.05, 1.46, -0.2), Vector3(0.28, 1.02, -0.2), 0.05, Vector3(0.3, 0, -1).normalized(), 0.05)
	Troop.head(k, SKIN)
	_turban(k, BLACK)
	k.tone = Color("6a5a78")   # folds of the turban
	k.line = 0.0
	Era.turned(k, PackedVector2Array([Vector2(0.385, 1.84), Vector2(0.37, 1.89)]), 9)
	k.line = 1.0
	k.part(MeshKit.P_HELD, Figure.SHOULDER_L)
	var h := Figure.HAND_L + Vector3(0.05, 0.03, -0.16)
	k.tone = RED
	k.box(Vector3(0.36, 0.06, 0.28), h)
	k.tone = CREAM
	k.box(Vector3(0.32, 0.07, 0.25), h + Vector3(0, 0.05, 0))


## A bag of earth held before the chest in both hands; it goes with the right one.
static func _bag(k: MeshKit) -> void:
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	k.tone = SACK
	var h := Figure.HAND_R + Vector3(-0.28, 0.1, -0.16)
	k.loft([_oval(h + Vector3(-0.36, 0, 0), 0.1), _oval(h + Vector3(-0.24, 0, 0), 0.2), _oval(h + Vector3(0.24, 0, 0), 0.2), _oval(h + Vector3(0.36, 0, 0), 0.1)])
	k.tone = BROWN
	k.beam(h + Vector3(0.3, 0, 0), h + Vector3(0.48, 0.06, 0), 0.14, 0.12)


static func _oval(c: Vector3, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 6:
		var a := TAU * i / 6.0
		out.append(c + Vector3(0, sin(a) * r * 1.15, cos(a) * r))
	return out


## The porters of the southern road: a tall frame with sacks; 9 = the same under cut branches.
static func _porter(k: MeshKit, leaves: bool) -> void:
	k.stance = Figure.STANCE["spear"]
	_shirt(k, ROAD, ROAD.darkened(0.3), SKIN, Modern.INK)
	Modern.floppy_hat(k, Color("93a065"))
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = SACK
	Era.turned(k, PackedVector2Array([Vector2(0.27, 0.8), Vector2(0.37, 1.08), Vector2(0.24, 1.36)]), 6, Vector3(0, 0, 0.52), Basis.from_scale(Vector3(1.0, 1.0, 0.7)))
	k.tone = SACK.lightened(0.18)
	k.box(Vector3(0.5, 0.3, 0.32), Vector3(0, 1.49, 0.5))
	k.tone = Color("6a4526")
	for s: float in ([] if leaves else [-1.0, 1.0]):
		Modern.mark(k, Vector3(0.18 * s, 1.5, -0.12), Vector3(0.24 * s, 1.0, -0.25), 0.1, Vector3(0, 0.1, -1).normalized(), 0.07)
	k.tone = CREAM   # a chequered scarf round his neck, here only pale
	Era.turned(k, PackedVector2Array([Vector2(0.25, 1.38), Vector2(0.19, 1.53)]), 6)
	if leaves:
		var at: Array[Vector3] = [Vector3(-0.2, 1.7, 0.5), Vector3(0.2, 1.72, 0.55), Vector3(-0.3, 1.15, 0.6), Vector3(0.3, 1.15, 0.6)]
		for i in at.size():
			k.tone = Color("3f7a34") if i % 2 == 0 else Color("6a9a3e")
			var d := (at[i] - Vector3(0, 1.3, 0.35)).normalized()
			Modern.leaf(k, at[i], at[i] + d * 0.55 + Vector3(0, 0.12, 0), 0.34)
		k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
		k.tone = Color("3f7a34")
		for s: float in [-1.0, 1.0]:
			Modern.leaf(k, Vector3(0.1 * s, 1.98, 0.0), Vector3(0.5 * s, 2.3, 0.1), 0.3)
		return
	# his walking stick
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	k.tone = Color("c8a05a")
	k.beam(Figure.HAND_R + Vector3(0, -0.62, 0), Figure.HAND_R + Vector3(0, 0.55, 0), 0.07, 0.07, Vector3.FORWARD)


## The runner of the post stations: letters in a bamboo tube across his back, a bell on his short staff.
static func _runner(k: MeshKit) -> void:
	k.stance = Figure.STANCE["spear"]
	_shirt(k, BROWN, BROWN.darkened(0.2), SKIN)
	for s: float in [-1.0, 1.0]:
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, Vector3(0.15 * s, 0.85, 0.0))
		k.tone = CREAM   # leggings
		k.beam(Vector3(0.16 * s, 0.12, 0.02), Vector3(0.16 * s, 0.4, 0.0), 0.21, 0.23, Vector3.FORWARD)
	_sash(k, RED)
	k.tone = Color("e2b95a")
	Era.turned(k, PackedVector2Array([Vector2(0.44, 1.82), Vector2(0.2, 2.02), Vector2(0.03, 2.1)]), 7)
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = Color("b9a04a")
	k.tube(PackedVector3Array([Vector3(-0.38, 0.98, 0.34), Vector3(0.36, 1.62, 0.36)]), 0.12, -1.0, 6)
	k.tone = RED
	k.tube(PackedVector3Array([Vector3(0.28, 1.55, 0.36), Vector3(0.4, 1.655, 0.363)]), 0.145, -1.0, 5)
	Modern.mark(k, Vector3(0.24, 1.47, -0.12), Vector3(-0.26, 0.98, -0.22), 0.13, Vector3(0, 0, -1), 0.13)
	k.part(MeshKit.P_HELD, Figure.SHOULDER_R)
	var h := Figure.HAND_R
	k.tone = Modern.WOOD
	k.beam(h + Vector3(0, -0.6, 0), h + Vector3(0, 0.85, 0), 0.065, 0.065, Vector3.FORWARD)
	k.tone = Color("f0b62f")
	Era.turned(k, PackedVector2Array([Vector2(0.17, 0.5), Vector2(0.11, 0.66), Vector2(0.03, 0.74)]), 5, h + Vector3(0, 0, -0.16))
