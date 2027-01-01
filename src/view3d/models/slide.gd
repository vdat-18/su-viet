extends RefCounted
## Earth and stone that come down the mountain (ep26, ep25b). 0 is the boss: a whole slope on the move, with trees torn
## loose and boulders before it. 1 the light one rolls, 2 the one that shoots is a burst of stones in the air, 3 the heavy
## one is a lump of wet earth. A force of nature, no face, nobody under it. 1 is round its own middle (y = its radius), so it
## may be rolled. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(24, 21, 17)
const TRIS := 900
const LIMITS := [900, 200, 200, 200]
const VARIANTS := 4
const ROLLS := {1: 1.1}   # view3d.gd rolls it as it goes: its radius
const FACES := [0]        # the great fall keeps its red side to us
const EARTH := Color("7a5230")
const RED_EARTH := Color("b0592f")
const DARK := Color("5a3a24")
const STONE := Color("8f8e86")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: _slope(k, h)
		1:
			h.rock(Vector3(0, 1.1, 0), Vector3(1.15, 1.1, 1.15), STONE, 11, 7, 4, 0.13)
			_cracks(h, Vector3(0, 1.1, 0), 1.16)
		2: _burst(h)
		_: _lump(k, h)
	h.still()


static func _cracks(h: Hazard, c: Vector3, r: float) -> void:
	for p: Array in [[Vector3(0.2, 0.9, -0.6), Vector3(0.6, 0.5, -0.8), Vector3(0.5, 0.1, -1)], [Vector3(-0.8, 0.6, 0.2), Vector3(-0.9, 0.1, 0.4), Vector3(-0.6, -0.3, 0.8)], [Vector3(0.3, 0.7, 0.8), Vector3(0.7, 0.2, 0.8)]]:
		var path := PackedVector3Array()
		for q: Vector3 in p:
			path.append(c + q.normalized() * r)
		h.stroke(path, PackedVector3Array([p[0] + p[1]]), 0.16, 0.05, Color("55524c"), 0.05)


static func _burst(h: Hazard) -> void:
	h.blob(Vector3(0, 0.3, 0.2), Vector3(1.2, 0.42, 1.0), Color("b79466"), 6, 3, 0.8)
	var i := 0
	for p: Array in [[Vector3(-0.55, 1.1, 0.3), 0.5], [Vector3(0.6, 1.4, 0.0), 0.42], [Vector3(-0.1, 2.1, -0.4), 0.52], [Vector3(0.75, 2.5, -0.6), 0.3], [Vector3(-0.8, 2.3, 0.0), 0.28]]:
		h.drift(0.1, 0.23 * i)
		h.rock(p[0], Vector3(1, 0.85, 1) * float(p[1]), [STONE, Color("a39a8a"), Color("77756d")][i % 3], 20 + i, 6, 3)
		i += 1


static func _lump(k: MeshKit, h: Hazard) -> void:
	h.rock(Vector3(0, 1.9, 0.1), Vector3(2.4, 1.95, 2.3), EARTH, 31, 7, 4, 0.14)
	h.drift(0.05, 0.3)
	h.rock(Vector3(0.1, 3.5, 0.3), Vector3(1.75, 0.55, 1.6), Color("6f8f3f"), 33, 7, 3, 0.12)   # the turf still on it
	h.still()
	for p: Array in [[Vector3(1.7, 0.6, -1.6), 0.6], [Vector3(-1.9, 0.5, -1.3), 0.5]]:
		h.rock(p[0], Vector3(1, 0.8, 1) * float(p[1]), STONE, 35, 5, 3)
	k.tone = Color("3b2416")   # roots hang out of it
	for q: Array in [[Vector3(-1.0, 2.9, -1.6), Vector3(-1.5, 1.6, -2.5)], [Vector3(0.9, 2.8, -1.7), Vector3(1.1, 1.8, -2.5)]]:
		k.tube(PackedVector3Array(q), 0.14, 0.04, 3)


## The cut of the slope, (z, y): up its back, the broken edge with its turf, the scar, then two lobes of earth down to the foot.
const SLOPE := [Vector2(8.0, 0.0), Vector2(6.8, 9.0), Vector2(5.2, 16.5), Vector2(1.8, 17.5), Vector2(0.6, 11.6), Vector2(-2.4, 9.8), Vector2(-3.4, 6.0), Vector2(-6.0, 4.6), Vector2(-7.4, 0.0)]
const TURF := [Vector2(6.5, 14.6), Vector2(5.0, 18.2), Vector2(1.2, 18.9), Vector2(0.9, 16.9), Vector2(4.4, 15.4)]


static func _slope(k: MeshKit, h: Hazard) -> void:
	var ribs := [[-11.6, 0.42, 0.72, 1.6], [-8.2, 0.74, 0.92, 0.5], [-4.4, 0.92, 1.0, 0.9], [-0.6, 1.06, 1.1, -0.3], [3.6, 0.9, 0.98, 0.5], [7.8, 0.96, 0.95, 0.0], [11.4, 0.5, 0.7, 1.4]]
	var side := PackedVector2Array(SLOPE)
	h.drift(0.12, 0.0)
	h.wave(side, ribs, EARTH)
	h.wave(PackedVector2Array(TURF), ribs, Color("7d9f45"))
	for p: Array in [[0.7, 1.5, 2.6, RED_EARTH], [1.55, 1.0, 1.5, DARK], [2.35, 1.6, 3.4, RED_EARTH], [3.3, 1.1, 1.8, DARK], [4.1, 1.5, 3.0, RED_EARTH], [5.2, 1.3, 2.4, RED_EARTH]]:
		h.run(side, ribs, [3.25, 4.0, 5.0, 6.0, 7.0, 7.8], p[0], p[1], p[3], p[2])   # raw earth running down
	for u: float in [1.2, 2.8, 4.5]:   # its back, should one see it
		h.run(side, ribs, [0.2, 1.0, 1.7], u, 2.2, DARK, 1.0)
	var n := 0
	for p: Array in [[-8.4, 1.6, -5.2, 2.2], [-4.6, 1.3, -8.2, 1.7], [0.2, 1.9, -7.9, 2.5], [5.4, 1.5, -7.2, 1.9], [9.6, 1.4, -4.0, 1.9], [-3.2, 8.4, -3.2, 1.4], [6.6, 7.2, -3.6, 1.6]]:   # boulders before it and on it
		h.drift(0.2, 0.17 * n)
		h.rock(Vector3(p[0], p[1], p[2]), Vector3(1.05, 0.9, 1.0) * float(p[3]), STONE if n % 2 == 0 else Color("a49c8c"), 40 + n, 6, 4, 0.16)
		n += 1
	for p: Array in [[Vector3(-6.0, 7.6, -1.6), Vector3(-9.6, 11.6, -4.2), 1.9], [Vector3(2.8, 11.0, -1.0), Vector3(5.2, 13.6, -5.4), 2.0], [Vector3(-1.2, 18.4, 3.0), Vector3(-3.0, 21.6, -0.2), 1.7]]:   # trees going over
		h.drift(0.3, 0.3 * n)
		k.tone = Color("5e3d17")
		k.tube(PackedVector3Array([p[0], p[1]]), 0.5, 0.28, 5)
		for a: Vector3 in [Vector3(-0.9, -0.5, 0.8), Vector3(0.8, -0.7, 0.9)]:
			k.tube(PackedVector3Array([p[0], p[0] + a * 1.3]), 0.26, 0.05, 3)
		h.blob(p[1], Vector3(1.15, 0.85, 1.05) * float(p[2]), Color("3f6b35"), 7, 4)
		h.blob(Vector3(p[1]).lerp(p[0], 0.35) + Vector3(0.9, 0.5, 0), Vector3(0.7, 0.55, 0.7) * float(p[2]), Color("5d8a42"), 6, 3)
		n += 1
	for i in 3:   # the dust it drives before it
		h.drift(0.35, 0.33 * i)
		h.blob(Vector3([-6.6, 2.8, 8.0][i], 0.8, [-7.4, -8.6, -5.8][i]), Vector3(2.5, 1.2, 1.5), Color("d9c49a"), 7, 3, 0.7)
