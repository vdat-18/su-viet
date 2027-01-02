extends RefCounted
## Limestone towers of Tràng Kênh: sheer fluted walls, round or broken tops, a notch worn by the tide at the foot, green on
## the ledges. y = 0 is the foot; the walls go on 3 m below, so a tower may stand in the water.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(26.0, 17.0, 20.0)
const TRIS := 900
const VARIANTS := 2   # 0 = tall, 1 = low and wide

const ROCK := [Color("a39c8a"), Color("948d7c"), Color("aea793")]
const GREEN := [Color("48703a"), Color("5b7c40"), Color("3f6438")]


static func build(k: MeshKit, variant := 0) -> void:
	# [x, z, radius, height, seed]
	var list := [[0.5, -2.0, 6.6, 17.0, 0.0], [-7.6, 0.6, 4.3, 11.0, 2.0], [7.2, 1.6, 4.0, 8.0, 4.0]] if variant == 0 \
		else [[-4.0, -1.0, 6.4, 9.5, 1.0], [5.2, 0.0, 5.6, 7.0, 3.0], [12.0, 1.5, 3.0, 4.0, 5.0]]
	for i in list.size():
		_tower(k, Vector3(list[i][0], 0, list[i][1]), list[i][2], list[i][3], list[i][4], i)


static func _tower(k: MeshKit, at: Vector3, r: float, h: float, salt: float, i: int) -> void:
	var n := 10 if i == 0 else 8
	var from := k._v.size()
	k.made = MeshKit.M_STONE
	k.soft = 0.15
	k.tone = ROCK[i % 3]
	k.loft([_ring(at, r * 0.96, -3.0, salt, n), _ring(at, r * 0.84, 0.9, salt, n), _ring(at, r, 2.0, salt, n), _ring(at, r * 0.95, h * 0.44, salt, n), _ring(at, r * 0.84, h * 0.48, salt, n),
		_ring(at, r * 0.82, h * 0.74, salt, n), _ring(at, r * 0.52, h * 0.93, salt, n)])
	Nature.wash(k, from, 0.0, h, Color(0.90, 0.92, 0.98), Color(1.10, 1.07, 0.99))
	# woods: a broken wig of trees on the head, and thickets that hang from the ledges we see
	k.made = MeshKit.M_PLAIN
	k.soft = 0.0
	var many: int = [6, 5, 4][i]
	for j in many:
		var a := j * 2.4 + salt
		var d := 0.0 if j == 0 else r * 0.40
		var y := h * (0.90 if j == 0 else 0.84)
		var big := r * (0.34 if j == 0 else 0.30 + 0.06 * sin(j * 2.0 + salt))
		Nature.puff(k, at + Vector3(cos(a) * d, y - big * 0.2, sin(a) * d), big, big * 1.15, GREEN[(i + j) % 3].lerp(Color("8fae4c"), 0.4 if j == 0 else 0.0), a, 6)
	for j: int in [4, 3, 2][i]:
		var a := 0.35 + 0.75 * j + 0.25 * sin(salt + j)   # the side we see
		var y: float = h * [0.56, 0.30, 0.66, 0.42][(j + i) % 4]
		var big := r * (0.20 + 0.05 * sin(j * 2.6 + salt))
		Nature.puff(k, at + Vector3(cos(a) * r * 0.9, y - big, sin(a) * r * 0.9), big, big * 1.9, GREEN[(i + j + 1) % 3], a, 5)


## Ribs and hollows in turn: the light finds the flutes by itself.
static func _ring(at: Vector3, r: float, y: float, salt: float, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a := TAU * i / n + salt * 0.37
		var w := r * ((1.04 if i % 2 == 0 else 0.84) + 0.07 * sin(i * 2.3 + salt))
		out.append(at + Vector3(cos(a) * w, y + (0.0 if y < 2.5 else 0.05 * r * sin(i * 1.9 + salt)), sin(a) * w))
	return out
