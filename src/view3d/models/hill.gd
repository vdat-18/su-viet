extends RefCounted
## Limestone towers of Tràng Kênh: sheer fluted walls, round or broken tops, a notch worn by the tide at the foot, green on
## the ledges. y = 0 is the foot; the walls go on 3 m below, so a tower may stand in the water.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Tree_ := preload("res://src/view3d/models/tree.gd")
const SIZE := Vector3(26.0, 17.0, 20.0)
const TRIS := 400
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
	k.made = MeshKit.M_STONE
	k.soft = 0.45
	k.tone = ROCK[i % 3]
	k.loft([_ring(at, r * 0.96, -3.0, salt, n), _ring(at, r * 0.86, 0.9, salt, n), _ring(at, r, 2.0, salt, n), _ring(at, r * 0.90, h * 0.66, salt, n),
		_ring(at, r * 0.56, h * 0.93, salt, n)])
	# woods: a cap, and thickets on the ledges towards the river
	var top := at + Vector3(0, h * 0.84, 0)
	k.made = MeshKit.M_LEAF
	k.soft = 1.0
	k.tone = GREEN[i % 3]
	var cap := [Tree_._ring(top, r * 0.78, h * 0.05, salt, 7), Tree_._ring(top, r * 0.42, h * 0.19, salt, 7)]
	if i == 0:
		cap.push_front(Tree_._ring(top, r * 0.62, -0.02 * h, salt, 7))
	k.loft(cap)
	for j: int in [3, 1, 0][i]:
		var a := 0.75 + 0.8 * j + 0.25 * sin(salt + j)   # the side we see
		var y: float = h * [0.56, 0.3, 0.64][(j + i) % 3]
		var p := at + Vector3(cos(a) * r * 0.9, y, sin(a) * r * 0.9)
		k.tone = GREEN[(i + j + 1) % 3]
		k.loft([Tree_._ring(p, r * 0.27, -0.3, salt + j, 5), Tree_._ring(p, r * 0.13, 1.2, salt + j, 5)])
	k.made = MeshKit.M_PLAIN
	k.soft = 0.0


## Ribs and hollows in turn: the light finds the flutes by itself.
static func _ring(at: Vector3, r: float, y: float, salt: float, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a := TAU * i / n + salt * 0.37
		var w := r * ((1.04 if i % 2 == 0 else 0.84) + 0.07 * sin(i * 2.3 + salt))
		out.append(at + Vector3(cos(a) * w, y + (0.0 if y < 2.5 else 0.05 * r * sin(i * 1.9 + salt)), sin(a) * w))
	return out
