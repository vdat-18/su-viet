extends RefCounted
## The storm as a boss, in the manner of the folk prints: heavy round clouds with brush scrolls and a scowl, gold lightning.
## All of it is invented by the game (the battles say so): a storm is a force of nature here, never a man, a flag or an army.
## 0 and 1 and 3 have a face towards -Z that looks up at the camera: let them keep it turned to the south. 2 and 3 may spin.
## Metres of the scene. It swims by itself (P_SAIL); it ends by growing thin (`calm`), not by falling.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(24, 24, 20)
const TRIS := 900
const VARIANTS := 4   # 0 night squall with the moon behind it, 1 rainstorm, 2 whirlwind, 3 typhoon with its eye
const FACES := [0, 1]               # view3d.gd keeps these turned to us ...
const TURNS := {2: -1.5, 3: -0.45}   # ... and lets these spin, radians a second
const GOLD := Color("f0b62f")
const PALE := Color("dfe6ea")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: _squall(k, h)
		1: _rain(k, h)
		2: _whirl(k, h)
		_: _typhoon(k, h)


## Puffs with one drift each: [x, y, z, rx, ry, rz, tone, sway, phase].
static func _puffs(h: Hazard, list: Array, tones: Array) -> void:
	for p: Array in list:
		h.drift(p[7], p[8])
		h.blob(Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]), tones[p[6]], 9, 4, 0.7)


static func _squall(k: MeshKit, h: Hazard) -> void:
	var c := Color("6c7996")
	h.drift(0.15, 0.1)   # the moon, half hidden
	var moon := PackedVector2Array()
	for i in 7:
		var a := lerpf(-1.75, 1.75, i / 6.0)
		moon.append(Vector2(cos(a), sin(a)) * 3.3)
	for i in 4:
		var a := lerpf(1.35, -1.35, i / 3.0)
		moon.append(Vector2(-1.3 + cos(a) * 2.9, sin(a) * 2.6))
	h.cut(moon, Vector3(-7.0, 20.5, 2.4), Vector3(-1, 0, 0), Vector3(0, 0.94, 0.34), 0.5, GOLD)
	_puffs(h, [[-6.6, 13.2, 1.2, 4.6, 3.6, 4.0, 0, 0.35, 0.0], [6.9, 13.4, 1.0, 4.9, 3.9, 4.2, 0, 0.35, 0.45], [2.6, 18.6, 2.0, 5.0, 4.0, 4.4, 2, 0.25, 0.7],
		[-3.2, 17.2, 2.2, 4.2, 3.6, 3.8, 2, 0.3, 0.3]], [c.darkened(0.12), c, c.lightened(0.16)])
	var at := Vector3(0, 13.0, -1.0)
	var r := Vector3(6.8, 5.0, 5.2)
	h.drift(0.18, 0.2)
	h.blob(at, r, c, 9, 5, 0.75)
	h.scowl(at, r, 0.78, Color("fbf3d6"), 0.42)
	h.drift(0.35, 0.0)
	h.scroll(Vector3(-6.6, 13.2, 1.2), Vector3(4.6, 3.6, 4.0), Vector3(-0.35, 0.45, -1), 0.6, PALE, 0.55, 1.5, 1.0, 9, 0.8)
	h.drift(0.35, 0.45)
	h.scroll(Vector3(6.9, 13.4, 1.0), Vector3(4.9, 3.9, 4.2), Vector3(0.35, 0.45, -1), 0.6, PALE, 0.55, 1.5, -1.0, 9, 0.8)
	h.drift(0.25, 0.7)
	h.scroll(Vector3(2.6, 18.6, 2.0), Vector3(5.0, 4.0, 4.4), Vector3(0.25, 0.75, -0.9), 0.55, PALE, 0.5, 1.4, -1.0, 9, 0.5)
	h.still()
	h.bolt(Vector3(0.6, 9.6, -1.6), Vector3(0, 0.3, -2.2), 2.1, GOLD)
	h.bolt(Vector3(5.2, 10.6, -0.4), Vector3(6.4, 4.6, -0.8), 1.2, GOLD)
	_streaks(k, h, 12, 7.5, 8.5, Vector3(-0.9, -3.0, 0), 0.16, Color("c4d4de"))


static func _streaks(k: MeshKit, h: Hazard, n: int, wide: float, top: float, d: Vector3, w: float, tone: Color) -> void:
	k.line = 0.0
	for i in n:
		var a := i * 2.399   # the golden angle spreads them evenly
		var r := sqrt((i + 0.5) / n)
		if i % 4 == 0:
			h.drift(0.12, i * 0.13)
		h.drop(Vector3(cos(a) * r * wide, lerpf(top, top * 0.45, fposmod(i * 0.618, 1.0)), sin(a) * r * wide * 0.6 + 0.5), d, w, tone)
	h.still()
	k.line = 1.0


static func _rain(k: MeshKit, h: Hazard) -> void:
	var c := Color("5a6f84")
	_puffs(h, [[-7.2, 15.6, 1.0, 4.9, 3.4, 4.3, 0, 0.3, 0.1], [7.3, 15.8, 1.0, 4.9, 3.5, 4.3, 0, 0.3, 0.55], [-3.9, 19.2, 2.4, 4.9, 3.8, 4.2, 1, 0.25, 0.35],
		[4.2, 19.6, 2.4, 5.2, 4.0, 4.4, 1, 0.25, 0.8]], [c, c.lightened(0.14)])
	var at := Vector3(0, 15.6, -1.0)
	var r := Vector3(7.4, 4.4, 5.2)
	h.drift(0.15, 0.2)
	h.blob(at, r, c.darkened(0.08), 9, 5, 0.6)
	h.scowl(at, r, 0.74, Color("fbf3d6"), 0.5)
	h.drift(0.3, 0.1)
	h.scroll(Vector3(-7.2, 15.6, 1.0), Vector3(4.9, 3.4, 4.3), Vector3(-0.35, 0.5, -1), 0.58, PALE, 0.5, 1.4, 1.0, 8, 0.7)
	h.drift(0.3, 0.55)
	h.scroll(Vector3(7.3, 15.8, 1.0), Vector3(4.9, 3.5, 4.3), Vector3(0.35, 0.5, -1), 0.58, PALE, 0.5, 1.4, -1.0, 8, 0.7)
	# the rain is what it does: a slanting curtain down to the ground, with splashes
	_streaks(k, h, 42, 9.6, 12.6, Vector3(-1.5, -4.6, 0), 0.2, Color("b9d2de"))
	k.line = 0.0
	for i in 7:
		var a := i * 2.399
		h.leaf(Vector3(cos(a) * 7.0 - 2.0, 0.12, sin(a) * 4.4), Vector3(0.9, 0, 0), Vector3(0, 0, 0.6), Color("dcebf0"))
	k.line = 1.0


static func _whirl(k: MeshKit, h: Hazard) -> void:
	var tones := [Color("7d8c9e"), Color("a9b4c0"), Color("8f9dae")]
	var y := 0.2
	for i in 7:
		var q := i / 6.0
		var r := 1.3 + 6.6 * pow(q, 1.25)
		var high := 2.5 + 2.3 * q
		var at := Vector3(sin(i * 1.15) * 1.3 * (0.4 + q * 0.6), y, cos(i * 0.9) * 0.6)
		h.drift(0.25 + 0.45 * q, 0.86 * i)   # one turn of beat from foot to rim: the whole body whips round
		k.tone = tones[i % 3]
		var lean := Basis(Vector3.BACK, 0.16 * sin(i * 1.9)) * Basis(Vector3.RIGHT, 0.12 * cos(i * 1.3))
		var cut := PackedVector2Array([Vector2(r * 0.72, 0), Vector2(r * 1.06, high * 0.72), Vector2(r * 0.98, high), Vector2(r * 0.6, high * 0.82)])
		if i == 6:   # one looks down into the top one
			cut.append(Vector2(r * 0.2, high * 0.1))
		k.lathe(cut, 9, at, lean)
		var path := PackedVector3Array()
		var out := PackedVector3Array()
		for j in 7:   # the brush stroke runs up round each ring, on the side one sees and on the other
			var a := TAU * (j + 0.5 + 4 * i) / 9.0   # from corner to corner of the ring
			var up := 0.22 + 0.07 * j
			var w := r * lerpf(0.72, 1.06, up / 0.72)
			path.append(at + lean * Vector3(cos(a) * w, high * up, sin(a) * w))
			out.append(Vector3(cos(a), -0.1, sin(a)))
		h.stroke(path, out, 0.55 + 0.4 * q, 0.15, Color("eef1ee"), 0.12)
		y += high * 0.78
	for i in 4:   # dust it raises
		var a := TAU * i / 4.0 + 0.5
		h.drift(0.3, 0.25 * i)
		var at := Vector3(cos(a) * 2.5, 0.55, sin(a) * 2.1)
		h.blob(at, Vector3(1.9, 1.0, 1.5), Color("d9cba6"), 6, 3, 0.6)
		h.scroll(at, Vector3(1.9, 1.0, 1.5), Vector3(cos(a) * 0.5, 0.9, sin(a) * 0.5), 0.6, Color("a98a5a"), 0.2, 1.2, 1.0, 6, 0.4)
	for i in 9:   # leaves and a few sheets of paper, going round
		var a := i * 2.399
		var up := 3.0 + 2.0 * i
		var r := 2.8 + 6.4 * pow(up / 21.0, 1.2)
		h.drift(1.3, i * 0.37)
		h.leaf(Vector3(cos(a) * r, up, sin(a) * r), Vector3(0.75, 0.3 * sin(a), 0), Vector3(0, 0.5, 0.62), [Color("5d7a3a"), Color("c7963f"), Color("fbf3d6")][i % 3])
	h.still()


static func _typhoon(k: MeshKit, h: Hazard) -> void:
	var dark := Color("465670")
	var mid := Color("5d6f8a")
	var c := Vector3(0, 15.0, 0)
	h.drift(0.12, 0.0)   # the underside, a broad bowl that hangs down
	k.tone = dark.darkened(0.1)
	k.lathe(PackedVector2Array([Vector2(1.6, -7.5), Vector2(4.2, -4.0), Vector2(8.4, -1.0), Vector2(8.0, 0.6), Vector2(3.0, 0.9)]), 10, c)
	for i in 4:   # four arms, thick at the eye, thin at the end, one above the other
		var a0 := TAU * i / 4.0 + 0.4
		var ribs := []
		for j in 6:
			var q := j / 5.0
			var a := a0 + q * 2.1
			var r := lerpf(3.9, 11.6, q)
			var fat := [1.9, 2.5, 2.4, 1.9, 1.2, 0.2][j] as float
			var o := Vector3(cos(a), 0, sin(a))
			var m := c + o * r + Vector3(0, 1.3 - 1.7 * q, 0)
			ribs.append(PackedVector3Array([m - o * fat, m + Vector3(0, fat * 0.85, 0) - o * fat * 0.3, m + Vector3(0, fat * 0.6, 0) + o * fat * 0.65, m + o * fat * 1.05 - Vector3(0, fat * 0.3, 0), m - Vector3(0, fat * 0.6, 0)]))
		h.drift(0.3, 0.25 * i)
		k.tone = mid if i % 2 == 0 else mid.lightened(0.13)
		k._rings(ribs, true)
		var path := PackedVector3Array()
		var out := PackedVector3Array()
		for j in 5:
			var rib: PackedVector3Array = ribs[j]
			path.append(rib[1].lerp(rib[2], 0.35))
			out.append(Vector3(0, 1, 0) + (rib[3] - rib[0]).normalized() * 0.35)
		h.stroke(path, out, 0.75, 0.2, PALE, 0.12)
	h.still()
	k.tone = Color("2f3c52")   # the wall round the eye, and the clear eye itself
	k.lathe(PackedVector2Array([Vector2(3.6, 0.6), Vector2(3.5, 2.9), Vector2(2.5, 3.4), Vector2(2.1, 2.2)]), 10, c)
	k.line = 0.0
	k.tone = Color("f6e7b0")
	k.lathe(PackedVector2Array([Vector2(1.9, 2.1), Vector2(1.9, 2.4)]), 10, c)
	k.line = 1.0
	h.bolt(Vector3(-3.6, 11.4, -3.4), Vector3(-4.6, 2.4, -4.2), 1.8, GOLD)
	h.bolt(Vector3(4.6, 11.8, -2.2), Vector3(6.0, 5.0, -2.8), 1.3, GOLD)
	_streaks(k, h, 11, 8.6, 11.0, Vector3(-2.2, -3.6, 0), 0.19, Color("c9dbe2"))
	for i in 2:   # the sea it whips up: two breakers that turn round its foot
		h.drift(0.35, 0.5 * i)
		h.breaker(Vector3(0.9 if i == 0 else -0.9, -0.15, -1.7 if i == 0 else 1.7), Vector3(6.4, 2.6, 3.0), Color("4f8f9a"), 4, 2, 0, Hazard.FOAM, 0.15 + PI * i)
	h.still()
