extends RefCounted
## What grows between the feet of everybody: tufts of grass, rice-field flowers, ferns, small stones, and the spray of leaves
## at the lower corners of the picture. No ink line (there are a thousand of them) and nothing higher than a knee, so that
## nobody takes them for cover. Plain observation of today's plants: cỏ gà, cúc dại, dương xỉ, sim; no source is claimed.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(1.6, 1.0, 1.6)
const TRIS := 420     # the corner leaves; the others stay below 60
const VARIANTS := 8   # 0 grass, 1 grass with white flowers, 2 with pink ones, 3 fern, 4 low bush, 5 pebbles, 6 leaves at the corner, 7 butterfly


static func build(k: MeshKit, variant := 0) -> void:
	k.line = 0.0
	k.made = MeshKit.M_BLADE if variant < 4 else MeshKit.M_PLAIN
	match variant:
		7: _butterfly(k)
		0: _grass(k, 7, 0.95, [Color("86a445"), Color("a9bd58"), Color("6f9040")])
		1, 2:
			_grass(k, 4, 0.65, [Color("7d9e42"), Color("96b04e"), Color("6f9040")])
			for i in 5:
				var a := i * 2.4 + variant
				var at := Vector3(cos(a), 0, sin(a)) * (0.22 + 0.13 * i) + Vector3(0, 0.55 + 0.09 * (i % 3), 0)
				k.part(MeshKit.P_SAIL)
				k.tone = Color("fff6dc") if variant == 1 else Color("e58aa4")
				Nature.spindle(k, at, at + Vector3(0, 0.13, 0), 0.2, 0.08, 0.5)
				k.part(MeshKit.P_BODY)
		3:
			k.part(MeshKit.P_SAIL)
			for i in 7:
				var a := TAU * i / 7.0
				var out := Vector3(cos(a), 0, sin(a))
				k.tone = [Color("5f8f3e"), Color("7aa648")][i % 2]
				Nature.leaf(k, out * 0.08, out * 0.55 + Vector3(0, 0.62, 0), out * 1.15 + Vector3(0, 0.16, 0), 0.42, 0.04)
			k.part(MeshKit.P_BODY)
		4:
			k.made = MeshKit.M_LEAF
			k.soft = 1.0
			for q: Array in [[Vector3(-0.3, 0.35, 0.1), 0.72, Color("5d8a3c")], [Vector3(0.45, 0.25, 0.25), 0.5, Color("7ba046")]]:
				k.tone = q[2]
				k.ball(q[1], q[0], 6, 3, 0.85)
			k.made = MeshKit.M_PLAIN
			k.soft = 0.0
		5:
			k.made = MeshKit.M_STONE
			k.soft = 0.5
			for q: Array in [[Vector3(-0.3, 0.05, 0), 0.34], [Vector3(0.28, 0.02, 0.2), 0.24], [Vector3(0.1, 0.0, -0.34), 0.18]]:
				k.tone = Color("a8a294")
				k.ball(q[1], q[0], 5, 3, 0.7)
			k.made = MeshKit.M_PLAIN
			k.soft = 0.0
		6: _corner(k)
	k.line = 1.0
	k.made = MeshKit.M_PLAIN


## Four wings that beat (P_FLAG) and hardly a body: small and pale, so that it is never taken for a shot.
static func _butterfly(k: MeshKit) -> void:
	k.tone = Color("5a4636")
	k.beam(Vector3(0, 0, -0.22), Vector3(0, 0, 0.22), 0.07, 0.07)
	k.part(MeshKit.P_FLAG)
	k.tone = Color.WHITE
	for s: float in [-1.0, 1.0]:
		var out := PackedVector3Array()
		var sway := PackedFloat32Array()
		for y: float in [0.02, -0.02]:
			for q: Vector3 in [Vector3(0, 0, -0.05), Vector3(0.55 * s, 0.26, -0.42), Vector3(0.68 * s, 0.30, -0.02), Vector3(0.30 * s, 0.14, 0.10), Vector3(0.42 * s, 0.18, 0.42), Vector3(0, 0, 0.12)]:
				out.append(q + Vector3(0, y, 0))
				sway.append(absf(q.x) * 2.2)
		var t := PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 5, 3, 4, 5, 6, 8, 7, 6, 9, 8, 6, 11, 9, 9, 11, 10])
		for i in 6:
			var j := (i + 1) % 6
			t.append_array([i, 6 + j, j, i, 6 + i, 6 + j])
		MeshKit._outward(out, t)
		k.solid(out, t, sway)
	k.part(MeshKit.P_BODY)


static func _grass(k: MeshKit, n: int, h: float, tones: Array) -> void:
	k.part(MeshKit.P_SAIL)
	for i in n:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var r := 0.1 + 0.34 * sqrt(float(i) / n)
		k.tone = tones[i % tones.size()]
		Nature.blade(k, out * r - Vector3(0, 0.1, 0), out * (r * 2.1 + 0.12) + Vector3(0, h * (1.0 - 0.25 * (i % 3) * 0.5), 0), 0.24, 0.10)
	k.part(MeshKit.P_BODY)


## Banana and bamboo leaves close to the glass, fanning in from the corner (the origin) to the right and up. About 3 m wide.
static func _corner(k: MeshKit) -> void:
	k.part(MeshKit.P_SAIL)
	for i in 4:
		var a := 0.12 + 0.42 * i
		var out := Vector3(cos(a), sin(a), 0.0)
		var long: float = [2.5, 2.3, 1.75, 1.5][i]
		_broad(k, out, long, [Color("3f6a34"), Color("557f3a"), Color("456f36"), Color("5f8a3c")][i], 0.34, 0.02 * i)
	for i in 6:
		var a := 0.30 + 0.21 * i
		var out := Vector3(cos(a), sin(a), 0.0)
		_broad(k, out, 1.9 + 0.5 * sin(i * 2.1), Color("7a9c44") if i % 2 == 0 else Color("33592e"), 0.10, 0.12 + 0.02 * i)
	k.part(MeshKit.P_BODY)


static func _broad(k: MeshKit, out: Vector3, long: float, tone: Color, w: float, z: float) -> void:
	var side := Vector3(-out.y, out.x, 0.0)
	k.tone = tone
	var pts := PackedVector3Array()
	var sway := PackedFloat32Array()
	var ribs: Array = [[0.0, 0.1], [0.25, 0.8], [0.5, 1.0], [0.75, 0.75], [1.0, 0.02]]
	for q: Array in ribs:
		var u: float = q[0]
		var p := out * long * u + Vector3(0, -0.34 * long * u * u, z)
		pts.append_array([p - side * w * q[1], p + Vector3(0, 0, 0.12 * q[1]), p + side * w * q[1], p - Vector3(0, 0, 0.05)])
		for j in 4:
			sway.append(0.10 * u)
	var t := PackedInt32Array()
	for j in ribs.size() - 1:
		for i in 4:
			var a := j * 4 + i
			var b := j * 4 + (i + 1) % 4
			t.append_array([a, b, b + 4, a, b + 4, a + 4])
	t.append_array([0, 2, 1, 0, 3, 2])
	var e := (ribs.size() - 1) * 4
	t.append_array([e, e + 1, e + 2, e, e + 2, e + 3])
	MeshKit._outward(pts, t)
	k.solid(pts, t, sway)
