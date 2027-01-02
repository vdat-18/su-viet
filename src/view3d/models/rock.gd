extends RefCounted
## Stones that stand in the way of men and arrows. 0-2 are boulders of grey limestone with moss, 3 m in radius on the ground:
## no corner reaches farther, so scale by (radius of the rule / R). 3 is a stack of rice straw round its pole (ep16), same
## radius. 4 is a far cliff of limestone for the horizon, 30 m long, its foot 3 m under the ground.
## Sure: limestone at Hoa Lu, Chi Lang, Dong Khe. Inferred: the straw stack is an old custom, its shape is today's.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(6.0, 4.2, 6.0)
const SIZE_CLIFF := Vector3(30.0, 17.0, 11.0)
const TRIS := 300     # the cliff; the others stay below 60
const VARIANTS := 5   # 0 broad boulder, 1 tall leaning one, 2 two stones, 3 straw stack, 4 far limestone cliff
const R := 3.0
const MOSS := Color("7f9a45")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			_worn(k, Vector3(-0.3, 0, -0.35), 2.55, 3.1, Color("aaa596"), 0.4, 0.2)
			_worn(k, Vector3(1.75, 0, 1.25), 1.15, 1.25, Color("b8b2a2"), 1.9, 0.0)
			_worn(k, Vector3(-1.6, 0, 1.75), 0.85, 0.8, Color("9d988a"), 3.1, 0.0)
		1:
			_worn(k, Vector3(-0.45, 0, -0.5), 2.2, 4.5, Color("a29d8f"), 2.2, 0.5)
			_worn(k, Vector3(1.35, 0, 0.35), 1.45, 2.4, Color("b3ad9d"), 0.8, 0.3)
			_worn(k, Vector3(-1.1, 0, 1.75), 1.0, 1.0, Color("a8a293"), 4.0, 0.0)
		2:
			_worn(k, Vector3(-0.9, 0, -0.6), 2.05, 3.0, Color("b0aa9a"), 3.3, 0.3)
			_worn(k, Vector3(1.4, 0, 0.95), 1.5, 1.9, Color("a19c8d"), 1.5, 0.2)
		3:
			k.tone = Color("dcb25c")
			k.lathe(PackedVector2Array([Vector2(2.35, 0.0), Vector2(2.75, 1.3), Vector2(2.3, 1.9)]), 9)
			k.tone = Color("c0913f")   # laid in courses, each hanging over the one below
			k.lathe(PackedVector2Array([Vector2(2.95, 1.35), Vector2(1.75, 2.75)]), 9, Vector3.ZERO, Basis(Vector3.UP, 0.3))
			k.tone = Color("ecc978")
			k.lathe(PackedVector2Array([Vector2(2.35, 2.35), Vector2(0.3, 4.3)]), 9, Vector3.ZERO, Basis(Vector3.UP, 0.3))
			k.tone = Color("7a5230")
			k.beam(Vector3(0, 3.7, 0), Vector3(0.05, 5.1, 0), 0.2, 0.2)
		4:
			_cliff(k)


## A stone the rain has worn: a broad foot, a shoulder, a rounded head; the light goes round it (soft), the layers and the
## moss are painted by toon.gdshader. `lean` metres to the right at the top.
static func _worn(k: MeshKit, at: Vector3, r: float, h: float, tone: Color, salt: float, lean: float) -> void:
	var was := [k.made, k.soft]
	k.made = MeshKit.M_STONE
	k.soft = 0.62
	k.tone = tone
	var ribs := []
	for q: Array in [[0.98, -0.3], [1.0, 0.22], [0.86, 0.58], [0.60, 0.86], [0.24, 1.0]]:
		var ring := PackedVector3Array()
		for i in 8:
			var a := TAU * i / 8.0 + salt
			var w: float = r * q[0] * (0.90 + 0.10 * sin(i * 2.6 + salt * 2.0 + float(q[1])))
			var y: float = h * q[1] * (1.0 + 0.09 * sin(a - salt * 1.7)) if float(q[1]) > 0.0 else float(q[1])
			ring.append(at + Vector3(cos(a) * w + lean * maxf(0.0, q[1]), y, sin(a) * w))
		ribs.append(ring)
	k.loft(ribs)
	k.made = was[0]
	k.soft = was[1]


## Broken, not round: corners and hollows in turn, the top cut off at a slant. `rings` = [radius, height] from below.
static func _rough(k: MeshKit, at: Vector3, rings: Array, sides: int, salt: float, lean := Vector3.ZERO) -> void:
	var ribs := []
	for j in rings.size():
		var ring := PackedVector3Array()
		var r: float = rings[j][0]
		var y: float = rings[j][1]
		for i in sides:
			var a := TAU * (i + 0.22 * sin(i * 3.7 + salt)) / sides + salt + 0.12 * j
			var w := r * (0.9 + 0.1 * sin(i * 2.6 + salt * 2.0 + j * 1.4))
			var p := Vector3(cos(a) * w, y, sin(a) * w)
			if j > 0:
				p.y += r * (0.20 * sin(a - salt) + 0.10 * sin(i * 2.1 + j))
			ring.append(at + lean * y + p)
		ribs.append(ring)
	k.loft(ribs)


static func _cliff(k: MeshKit) -> void:
	# [x, z, radius, height, tone]
	var list := [[-9.5, 0.5, 5.2, 11.0, Color("a7a293")], [-1.5, -0.8, 6.4, 16.0, Color("98998f")], [8.0, 0.4, 6.0, 12.5, Color("aaa493")], [13.0, 1.8, 2.8, 6.5, Color("939084")]]
	for i in list.size():
		var q: Array = list[i]
		var at := Vector3(q[0], 0, q[1])
		var r: float = q[2]
		var h: float = q[3]
		k.tone = q[4]
		k.loft([_ring(at, r, -3.0, i), _ring(at, r * 0.97, h * 0.55, i), _ring(at, r * 0.72, h * 0.9, i)])
		k.tone = [Color("5b7c40"), Color("48703a")][i % 2]
		Nature.boulder(k, at, PackedVector2Array([Vector2(r * 0.84, h * 0.84), Vector2(r * 0.42, h * 1.03)]), 6, i * 1.3)
		if i < 3:   # a thicket on the ledge towards us
			Nature.boulder(k, at + Vector3(r * (0.25 - 0.3 * i), 0, r * 0.72), PackedVector2Array([Vector2(r * 0.3, h * (0.3 + 0.1 * i)), Vector2(r * 0.14, h * (0.42 + 0.1 * i))]), 4, i * 2.0)


## Flutes worn by the rain: every other corner stands back.
static func _ring(at: Vector3, r: float, y: float, salt: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 8:
		var a := TAU * i / 8.0 + salt * 0.5
		var w := r * ((1.0 if i % 2 == 0 else 0.8) + 0.06 * sin(i * 2.3 + salt))
		out.append(at + Vector3(cos(a) * w, y * (1.0 if y < 0.0 else 1.0 + 0.07 * sin(i * 2.1 + salt)), sin(a) * w * 0.8))
	return out
