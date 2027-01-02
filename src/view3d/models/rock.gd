extends RefCounted
## Stones that stand in the way of men and arrows. 0-2 are boulders of grey limestone with moss, 3 m in radius on the ground:
## no corner reaches farther, so scale by (radius of the rule / R). 3 is a stack of rice straw round its pole (ep16), same
## radius. 4 is a far cliff of limestone for the horizon, 30 m long, its foot 3 m under the ground.
## Sure: limestone at Hoa Lu, Chi Lang, Dong Khe. Inferred: the straw stack is an old custom, its shape is today's.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const Build := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(6.0, 4.2, 6.0)
const SIZE_CLIFF := Vector3(30.0, 17.0, 11.0)
const TRIS := 800     # the cliff; the others stay below 250, the straw stack has 190
const VARIANTS := 5   # 0 broad boulder, 1 tall leaning one, 2 two stones, 3 straw stack, 4 far limestone cliff
const R := 3.0
const MOSS := Color("7f9a45")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			Nature.crag(k, Vector3(-0.35, 0, -0.35), 2.45, 2.7, Color("b3ac9b"), 0.4, Vector3(0.25, 0, 0), 8)
			Nature.crag(k, Vector3(1.65, 0, 1.15), 1.25, 1.35, Color("bdb5a2"), 1.9, Vector3.ZERO, 6, 0.55)
			Nature.crag(k, Vector3(-1.5, 0, 1.75), 0.85, 0.75, Color("a8a190"), 3.1, Vector3.ZERO, 5, 0.6)
		1:
			Nature.crag(k, Vector3(-0.45, 0, -0.55), 2.1, 4.2, Color("aaa494"), 2.2, Vector3(0.5, 0, -0.1), 8, 0.52)
			Nature.crag(k, Vector3(1.4, 0, 0.45), 1.45, 2.3, Color("b9b1a0"), 0.8, Vector3(0.1, 0, 0), 7, 0.4)
			Nature.crag(k, Vector3(-1.1, 0, 1.75), 0.95, 0.95, Color("aea695"), 4.0, Vector3.ZERO, 5, 0.6)
		2:
			Nature.crag(k, Vector3(-0.95, 0, -0.6), 1.9, 3.0, Color("b6af9e"), 3.3, Vector3(0.3, 0, 0), 7, 0.5)
			Nature.crag(k, Vector3(1.4, 0, 0.85), 1.45, 1.7, Color("aba494"), 1.5, Vector3(0.15, 0, 0), 7, 0.45)
		3:
			Build.new(k).haystack(2.9, 4.4)
		4:
			_cliff(k)


static func _cliff(k: MeshKit) -> void:
	# [x, z, radius, height, tone]
	var list := [[-9.5, 0.5, 5.2, 11.0, Color("b0aa9a")], [-1.5, -0.8, 6.4, 16.0, Color("a2a196")], [8.0, 0.4, 6.0, 12.5, Color("b2ab99")], [13.0, 1.8, 2.8, 6.5, Color("9f9b8d")]]
	for i in list.size():
		var q: Array = list[i]
		var at := Vector3(q[0], 0, q[1])
		var r: float = q[2]
		var h: float = q[3]
		var from := k._v.size()
		k.made = MeshKit.M_STONE
		k.soft = 0.15
		k.tone = q[4]
		k.loft([_ring(at, r, -3.0, i), _ring(at, r * 0.97, h * 0.42, i), _ring(at, r * 0.85, h * 0.47, i), _ring(at, r * 0.80, h * 0.78, i), _ring(at, r * 0.52, h * 0.95, i)])
		k.made = MeshKit.M_PLAIN
		k.soft = 0.0
		Nature.wash(k, from, 0.0, h, Color(0.90, 0.92, 0.98), Color(1.10, 1.07, 0.99))
		for j: int in [4, 5, 5, 2][i]:   # trees on its head
			var a := j * 2.4 + i
			var d := 0.0 if j == 0 else r * 0.38
			var big := r * (0.34 if j == 0 else 0.30)
			Nature.puff(k, at + Vector3(cos(a) * d, h * (0.90 if j == 0 else 0.84) - big * 0.2, sin(a) * d * 0.8), big, big * 1.1, [Color("7fa048"), Color("4f7d3e"), Color("406f3c")][mini(j, 1 + j % 2)], a, 6)
		if i < 3:   # thickets that hang from the ledge towards us
			for j in 2:
				var big := r * (0.22 + 0.05 * j)
				Nature.puff(k, at + Vector3(r * (0.35 - 0.3 * i + 0.5 * j), h * (0.34 + 0.1 * j), r * 0.66), big, big * 1.8, [Color("4f7d3e"), Color("406f3c")][j], i + j, 5)


## Flutes worn by the rain: every other corner stands back.
static func _ring(at: Vector3, r: float, y: float, salt: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 8:
		var a := TAU * i / 8.0 + salt * 0.5
		var w := r * ((1.0 if i % 2 == 0 else 0.8) + 0.06 * sin(i * 2.3 + salt))
		out.append(at + Vector3(cos(a) * w, y * (1.0 if y < 0.0 else 1.0 + 0.07 * sin(i * 2.1 + salt)), sin(a) * w * 0.8))
	return out
