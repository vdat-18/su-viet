extends RefCounted
## Own small things of the ancient battles on land (ep00-ep08; docs/research/3d-co-dai.md). Metres of the scene, where a
## light soldier stands 5 m tall.
##  0 ripe rice, a tuft of four bunches   1 the same trampled flat      2 a round wet field, 25 m, with its low bank (ep00)
##  3 a bronze drum hung in a wooden frame, the star up (ep00)          4 the arrow store: open thatched shelter (ep02)
##  5 a sheaf of bronze-headed arrows     6 lotus on a moat (ep02)      7 a potter's kiln, 8 a village well (ep08)
##  9 ferns, 10 a pine of the passes (ep03), 11 one post of the siege ring: short stockade, lances, a shelter (ep07)
##  12 jars drying beside the kiln (ep08)      13 the rice store of the village: a small house on posts like those on the drums (ep00)
##  14 a silk-cotton tree (cây gạo) in flower before its leaves, as it stands by villages in the third lunar month (ep04)
## Sure: wet rice, drums with a star in the middle and rows of rings, three-edged bronze arrowheads by the ten thousand, pottery of
## Đại La. Inferred: the frame of the drum, the shelter, the shapes of kiln and well. Invented: their sizes. No writing on anything.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const Build := preload("res://src/view3d/build_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(25.0, 8.0, 25.0)
const SIZES := [Vector3(3.4, 2.4, 3.4), Vector3(3.6, 0.6, 3.6), Vector3(25, 0.5, 25), Vector3(5.4, 4.6, 3.6), Vector3(9, 6.4, 6.4), Vector3(1.2, 2.4, 1.2),
	Vector3(6, 1.2, 5), Vector3(7, 5, 6), Vector3(3.6, 3.6, 3.6), Vector3(3.2, 1.6, 3.2), Vector3(5, 10, 5), Vector3(10, 4.4, 5), Vector3(5, 1.6, 3), Vector3(10, 8.4, 8), Vector3(8.5, 11, 8)]
const TRIS := 1500
const VARIANTS := 15
const WOOD := Color("7a5230")
const DARK := Color("4a3120")
const PALE := Color("b5803f")
const BRONZE := Color("b0793a")
const PATINA := Color("6f8f74")
const ROPE := Color("dcc48c")
const CLAY := Color("b0603a")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	var b := Build.new(k)
	match variant:
		0: _rice(k)
		1: _trampled(k)
		2: _paddy(k, h)
		3: _drum(k, h)
		4: _store(k, h, b)
		5: _sheaf(k, Vector3.ZERO, 0.0)
		6: _lotus(k)
		7: _kiln(k, h, b)
		8: _well(k, b)
		9: _ferns(k)
		10: _pine(k)
		11: _post(k, h, b)
		12: _jars(k)
		13: _rice_store(k, b)
		_: _silk_cotton(k)
	b.flush()


static func _rice(k: MeshKit) -> void:
	k.part(MeshKit.P_SAIL)
	k.line = 0.0
	var first := k._v.size()
	for i in 4:
		var a := i * 2.094 + 0.4
		var at := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 1.15)
		for j in 3:
			var b := j * 2.094 + i
			var out := Vector3(cos(b), 0, sin(b))
			Nature.bent(k, at + out * 0.10, at + out * 0.75 + Vector3(0, 1.6 + 0.2 * (j % 2), 0), 0.42, 0.2, Color("c6b44e") if j % 2 == 0 else Color("e6c65a"))
			if j < 2:   # the ear hangs over, heavy
				var from := k._v.size()
				k.tone = Color("f6cc55") if i % 2 == 0 else Color("e9b942")
				Nature.spindle(k, at + out * 0.5 + Vector3(0, 2.0, 0), at + out * 1.2 + Vector3(0, 1.3, 0), 0.36, 0.22)
				for n in range(from, k._v.size()):
					k._n[n] = (k._n[n] * 0.7 + Vector3.UP * 0.6).normalized()
	for n in range(first, k._v.size()):   # a ripe field takes the light from above, whichever way a leaf turns
		k._n[n] = (k._n[n] * 0.35 + Vector3(-0.35, 1.0, 0.25)).normalized()
	k.line = 1.0
	k.part(MeshKit.P_BODY)


static func _trampled(k: MeshKit) -> void:
	k.line = 0.5
	for i in 9:
		var a := i * 2.4
		var at := Vector3(cos(a), 0, sin(a)) * (0.35 + 0.13 * i)
		var way := Vector3(cos(a * 1.7 + 0.5), 0, sin(a * 1.7 + 0.5))
		k.tone = [Color("9a7f42"), Color("8a6c38"), Color("b09650")][i % 3]
		Nature.blade(k, at + Vector3(0, 0.08, 0), at + way * 1.5 + Vector3(0, 0.16, 0), 0.42, 0.14)


## The water is let off before the harvest: a floor of gold straw with the rows as strokes, a last gleam between them, a bank one steps over.
static func _paddy(k: MeshKit, h: Hazard) -> void:
	k.line = 0.0
	var n := 28
	var floor_ := PackedVector3Array()
	var ring := PackedVector3Array()
	for i in n + 1:
		var a := TAU * i / n
		ring.append(Vector3(cos(a) * 12.1, 0.0, sin(a) * 12.1))
	floor_.append(Vector3(0, 0.035, 0))
	var t := PackedInt32Array()
	for i in n:
		floor_.append(ring[i] + Vector3(0, 0.035, 0))
		t.append_array([0, 1 + i, 1 + (i + 1) % n])
	k.tone = Color("d8b455")
	k.solid(floor_, t)
	var up := PackedVector3Array([Vector3.UP])
	for i in 9:   # mud between, and light on the water
		var z := -9.6 + 2.4 * i
		var x := sqrt(maxf(0.0, 11.2 * 11.2 - z * z))
		h.stroke(PackedVector3Array([Vector3(-x, 0.045, z), Vector3(x, 0.045, z)]), up, 0.9, 0.9, Color("b98c40"), 0.0)
		h.stroke(PackedVector3Array([Vector3(-x * 0.7 + 2.0 * (i % 3), 0.05, z + 1.1), Vector3(-x * 0.1 + 2.4 * (i % 3), 0.05, z + 1.1)]), up, 0.26, 0.1, Color("f6e6a8"), 0.005)
	k.line = 0.8
	for i in n:
		if i % 9 == 4:   # where one walks in
			continue
		k.tone = Color("b98d55") if i % 2 == 0 else Color("c69a5e")
		k.beam(ring[i] + Vector3(0, 0.14, 0), ring[i + 1] * 1.004 + Vector3(0, 0.14, 0), 0.85, 0.42)


## Heger I by its outline: swelling shoulder, narrow waist, spreading foot. Hung level, so that the star is seen from above.
static func _drum(k: MeshKit, h: Hazard) -> void:
	k.tone = WOOD
	for x: float in [-2.3, 2.3]:
		for z: float in [-1.2, 1.2]:
			k.beam(Vector3(x * 1.08, 0, z * 1.2), Vector3(x, 3.1, z), 0.34, 0.34, Vector3.BACK)
		k.beam(Vector3(x, 2.8, -1.5), Vector3(x, 2.8, 1.5), 0.3, 0.3)
	for z: float in [-1.2, 1.2]:
		k.beam(Vector3(-2.7, 2.45, z), Vector3(2.7, 2.45, z), 0.26, 0.26)
	var c := Vector3(0, 0.75, 0)
	k.tone = BRONZE
	k.lathe(PackedVector2Array([Vector2(1.85, 0), Vector2(1.45, 0.75), Vector2(1.4, 1.5), Vector2(1.95, 2.05), Vector2(1.95, 2.45), Vector2(1.75, 2.7)]), 12, c)
	k.line = 0.0
	var top := c + Vector3(0, 2.72, 0)
	for q: Array in [[1.62, PATINA], [1.3, Color("d09a4e")], [0.98, PATINA.lightened(0.15)], [0.74, Color("c08c44")]]:
		var pts := PackedVector3Array([top])
		var t := PackedInt32Array()
		for i in 14:
			pts.append(top + Vector3(cos(TAU * i / 14.0), 0, sin(TAU * i / 14.0)) * float(q[0]))
			t.append_array([0, 1 + i, 1 + (i + 1) % 14])
		k.tone = q[1]
		k.solid(pts, t)
		top.y += 0.02
	var star := PackedVector3Array([top + Vector3(0, 0.03, 0)])   # twelve rays
	var t2 := PackedInt32Array()
	for i in 24:
		star.append(top + Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * (0.7 if i % 2 == 0 else 0.26))
		t2.append_array([0, 1 + i, 1 + (i + 1) % 24])
	k.tone = Color("f6dc8a")
	k.solid(star, t2)
	k.line = 1.0
	k.tone = ROPE
	for s: float in [-1.0, 1.0]:
		k.beam(c + Vector3(1.95 * s, 1.9, 0), Vector3(2.35 * s, 2.9, 0), 0.14, 0.14)


static func _sheaf(k: MeshKit, at: Vector3, lean: float) -> void:
	k.tone = Color("c9a25a")
	k.tube(PackedVector3Array([at + Vector3(0, 0, 0), at + Vector3(lean, 1.7, 0)]), 0.42, 0.5, 6)
	k.tone = Color("8e3a22")
	k.cylinder(0.52, 0.24, at + Vector3(lean * 0.5, 0.85, 0), 6)
	for i in 5:   # the heads, three-edged
		var a := i * 1.257
		var p := at + Vector3(lean + cos(a) * 0.32, 1.7, sin(a) * 0.32)
		k.tone = BRONZE if i % 2 == 0 else Color("d0974c")
		k.tube(PackedVector3Array([p, p + Vector3(0.0, 0.75, 0)]), 0.2, 0.01, 3)


static func _store(k: MeshKit, _h: Hazard, b: Build) -> void:
	k.tone = WOOD
	for x: float in [-3.5, 3.5]:
		k.beam(Vector3(x, 0, -2.9), Vector3(x, 4.3, -2.9), 0.36, 0.36, Vector3.BACK)
		k.beam(Vector3(x, 0, 0.1), Vector3(x, 5.7, 0.1), 0.36, 0.36, Vector3.BACK)
	k.tone = PALE   # a low floor, a bench at the back
	k.made = MeshKit.M_WOOD
	k.box(Vector3(8.0, 0.4, 5.4), Vector3(0, 0.1, 0))
	k.made = MeshKit.M_PLAIN
	k.tone = WOOD
	k.box(Vector3(6.6, 0.3, 1.3), Vector3(0, 1.45, -1.5))
	# one slope of straw, high at the front: one looks in from the south
	k.made = MeshKit.M_STRAW
	k.tone = Color("a87c36")
	k.beam(Vector3(0, 3.95, -3.9), Vector3(0, 5.9, 0.5), 9.0, 0.4)
	for i in 11:   # bundles of straw side by side, no two as long
		k.tone = [Color("dcb35a"), Color("c99c45"), Color("e8c673")][(i * 2) % 3]
		var x := -4.45 + 0.89 * i
		var low := 0.16 * float((i * 5) % 4)
		k.beam(Vector3(x, 4.25, -3.95 - low * 0.5), Vector3(x, 6.3 - 0.75, 0.95 + low), 0.94, 0.34)
	k.made = MeshKit.M_PLAIN
	k.tone = Color("8f6a30")
	k.tube(PackedVector3Array([Vector3(-4.8, 5.35, -0.9), Vector3(4.8, 5.35, -0.9)]), 0.12, 0.12, 4)
	for i in 4:
		_sheaf(k, Vector3(-2.9 + 1.9 * i, 0.3, 1.0 - 0.5 * (i % 2)), 0.05 * (i - 1.5))
	for i in 3:   # baskets of loose heads
		var c := Vector3(-2.3 + 2.3 * i, 1.6, -1.5)
		k.tone = Color("c7963f")
		k.lathe(PackedVector2Array([Vector2(0.5, 0), Vector2(0.72, 0.62)]), 7, c)
		k.tone = BRONZE
		k.cone(0.62, 0.55, c + Vector3(0, 0.6, 0), 6)
	b.flush()


static func _lotus(k: MeshKit) -> void:
	k.part(MeshKit.P_SAIL)
	for i in 9:   # leaves: some float, some stand over the water like cups, pale where the stalk meets them
		var a := i * 2.4
		var high := 0.10 if i % 3 == 0 else 0.45 + 0.13 * (i % 4)
		var at := Vector3(cos(a) * 1.15, high, sin(a) * 0.95) * Vector3(0.5 + 0.24 * i, 1.0, 0.5 + 0.24 * i)
		_pad(k, at, 1.0 - 0.07 * (i % 4), [Color("4f8f58"), Color("74a65a"), Color("3f7f52")][i % 3], 0.0 if i % 3 == 0 else 0.22, a)
	for i in 4:
		var at: Vector3 = [Vector3(0.6, 0, 0.7), Vector3(-1.7, 0, -0.4), Vector3(1.5, 0, -1.2), Vector3(-0.5, 0, 1.5)][i]
		k.line = 0.0
		k.tone = Color("6b9a4c")
		k.beam(at, at + Vector3(0.05, 1.1, 0), 0.08, 0.08, Vector3.BACK)
		if i == 3:   # a bud
			k.tone = Color("ee8fa6")
			Nature.spindle(k, at + Vector3(0.05, 1.0, 0), at + Vector3(0.05, 1.75, 0), 0.42, 0.0, 0.35)
			continue
		_flower(k, at + Vector3(0.05, 1.08, 0), 0.62, Color("f08fab") if i != 1 else Color("fbd9de"))
	k.line = 1.0
	k.part(MeshKit.P_BODY)


## A round leaf with a wavy rim; `cup` metres its rim stands over its middle.
static func _pad(k: MeshKit, at: Vector3, r: float, tone: Color, cup: float, salt: float) -> void:
	var pts := PackedVector3Array([at])
	var tones := PackedColorArray([tone.lerp(Color("dce8a8"), 0.55)])
	var t := PackedInt32Array()
	for i in 9:
		var a := TAU * i / 9.0 + salt
		pts.append(at + Vector3(cos(a) * r, cup + 0.06 * sin(i * 2.2 + salt), sin(a) * r))
		tones.append(tone * (1.06 if i % 2 == 0 else 0.84))
		t.append_array([0, 1 + i, 1 + (i + 1) % 9])
	Nature.sheet(k, pts, t, tones, 0.8)


## Eight petals in two rows round a yellow heart, rosy at their tips.
static func _flower(k: MeshKit, at: Vector3, r: float, tone: Color) -> void:
	var pts := PackedVector3Array()
	var tones := PackedColorArray()
	var t := PackedInt32Array()
	for i in 11:
		var far := i < 6
		var a := TAU * i / 6.0 if far else TAU * (i - 6) / 5.0 + 0.4
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP) * r * 0.34
		var n := pts.size()
		var mid := at + out * r * (0.62 if far else 0.36) + Vector3(0, r * (0.34 if far else 0.62), 0)
		pts.append_array([at, mid - side, mid + side, at + out * r * (1.05 if far else 0.42) + Vector3(0, r * (0.62 if far else 1.25), 0)])
		tones.append_array([tone.lerp(Color.WHITE, 0.7), tone.lerp(Color.WHITE, 0.35), tone.lerp(Color.WHITE, 0.35), tone])
		t.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])
	Nature.sheet(k, pts, t, tones, 0.8)
	k.tone = Color("f6d25c")
	k.cone(r * 0.26, r * 0.42, at + Vector3(0, r * 0.2, 0), 5)



static func _kiln(k: MeshKit, h: Hazard, b: Build) -> void:
	k.made = MeshKit.M_CLAY
	k.soft = 0.7
	k.tone = Color("bb6c46")   # a beehive of clay, its mouth to the south
	k.lathe(PackedVector2Array([Vector2(2.9, -0.2), Vector2(2.85, 1.3), Vector2(2.1, 2.9), Vector2(0.95, 3.8), Vector2(0.8, 4.5)]), 12, Vector3(0, 0, -0.3))
	k.made = MeshKit.M_PLAIN
	k.soft = 0.0
	k.tone = CLAY.darkened(0.3)
	k.cylinder(0.95, 0.35, Vector3(0, 4.35, -0.3), 8)
	b.plate(Color("2b150d"), Vector3(0, 0.85, 2.62), 1.6, 1.7, Vector3.BACK, 0.1)
	k.tone = Color("8a4a30")
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(1.0 * s, -0.1, 2.6), Vector3(0.8 * s, 1.9, 2.45), 0.4, 0.5, Vector3.BACK)
	k.beam(Vector3(-1.15, 1.95, 2.45), Vector3(1.15, 1.95, 2.45), 0.5, 0.42)
	k.tone = Color("f2913a")   # the glow in it
	k.cone(0.5, 1.0, Vector3(0, 0.05, 2.75), 5)
	k.tone = Color("ffd76a")
	k.cone(0.26, 0.65, Vector3(0.05, 0.05, 2.98), 5)
	for i in 5:   # firewood
		h.trunk(Vector3(3.2, 0.25 + 0.42 * (i / 3), 0.2 + 0.5 * (i % 3) + 0.25 * (i / 3)), Vector3(5.0, 0.25 + 0.42 * (i / 3), 0.35 + 0.5 * (i % 3) + 0.25 * (i / 3)), 0.24, 0.22, DARK, Color("d0a15c"), 5)


static func _well(k: MeshKit, b: Build) -> void:
	k.made = MeshKit.M_BRICK
	k.soft = 0.5
	k.tone = Color("b0745a")
	k.lathe(PackedVector2Array([Vector2(1.55, -0.1), Vector2(1.5, 1.1)]), 10)
	k.made = MeshKit.M_PLAIN
	k.tone = Color("c49a78")
	k.lathe(PackedVector2Array([Vector2(1.7, 1.0), Vector2(1.7, 1.3)]), 10)
	k.soft = 0.0
	k.line = 0.0
	k.tone = Color("2b1d16")
	k.cylinder(1.38, 0.03, Vector3(0, 1.3, 0), 10)
	k.tone = Color("355f68")
	k.cylinder(1.18, 0.03, Vector3(0, 1.32, 0.1), 10)
	k.tone = Color("bcd6cc")   # the sky in it
	k.beam(Vector3(-0.7, 1.36, 0.45), Vector3(0.1, 1.36, 0.6), 0.16, 0.02)
	k.line = 1.0
	k.tone = WOOD
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(1.75 * s, 0, 0), Vector3(1.5 * s, 3.3, 0), 0.28, 0.28, Vector3.BACK)
	k.beam(Vector3(-1.9, 3.1, 0), Vector3(1.9, 3.1, 0), 0.26, 0.26)
	k.tone = ROPE
	k.beam(Vector3(0.3, 3.0, 0), Vector3(0.3, 1.9, 0), 0.09, 0.09, Vector3.BACK)
	k.tone = PALE
	k.lathe(PackedVector2Array([Vector2(0.3, 1.5), Vector2(0.42, 2.0)]), 6, Vector3(0.3, 0, 0))
	b.flush()


static func _ferns(k: MeshKit) -> void:
	k.part(MeshKit.P_SAIL)
	for i in 7:
		var a := i * 2.4
		var young := i % 4 == 0
		Nature.feather(k, Vector3(0, 0.05, 0), Vector3(cos(a), 0, sin(a)), 0.8 if young else 1.45, 1.5 if young else 1.0, -0.5 if young else 0.15, 0.42, [Color("7aa84a"), Color("4c8242"), Color("629244")][i % 3], 3, 0.12)
	k.part(MeshKit.P_BODY)


## Two-needle pine of the limestone passes, flat crowns one over the other, a bent trunk.
static func _pine(k: MeshKit) -> void:
	k.line = 0.6
	k.tone = Color("9a5f3e")
	var from := k._v.size()
	k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.45, 3.0, 0.1), Vector3(0.1, 6.0, 0), Vector3(0.5, 8.6, 0)]), 0.42, 0.16, 5)
	for q: Array in [[Vector3(0.35, 3.2, 0.1), Vector3(-1.3, 4.6, 0.4)], [Vector3(0.2, 4.6, 0.05), Vector3(1.7, 5.8, -0.1)], [Vector3(0.1, 6.0, 0), Vector3(-0.9, 7.1, 0.2)]]:
		k.tube(PackedVector3Array(q), 0.17, 0.09, 3)
	Nature.wash(k, from, 0.0, 8.0, Color(1.05, 1.0, 1.0), Color(0.72, 0.68, 0.74))
	for q: Array in [[Vector3(-1.45, 4.3, 0.35), 1.75], [Vector3(1.75, 5.5, -0.1), 1.8], [Vector3(-0.85, 6.9, 0.1), 1.6], [Vector3(0.6, 8.3, 0), 1.5]]:
		var at: Vector3 = q[0]
		var r: float = q[1]
		Nature.puff(k, at, r, 1.0, Color("35684f"), r * 9.0, 7)
		Nature.puff(k, at + Vector3(-r * 0.25, 0.45, 0.1), r * 0.62, 0.85, Color("5f9160"), r * 5.0, 5)
	k.line = 1.0


## Front on -Z, towards the walls of the town.
static func _post(k: MeshKit, _h: Hazard, b: Build) -> void:
	for i in 9:
		var x := -4.4 + 1.1 * i
		k.tone = [Color("7a5230"), Color("8c6238"), Color("6b4628")][i % 3]
		b.post(Vector3(x, -0.2, -1.5 + 0.10 * x * x), 3.0 + 0.3 * ((i * 7) % 3), 0.62, 0.6, Vector3(0, 0, -0.35))
	k.tone = Color("4a3120")
	k.tube(PackedVector3Array([Vector3(-4.7, 1.5, 0.95), Vector3(-2.3, 1.5, -0.75), Vector3(0, 1.5, -1.25), Vector3(2.3, 1.5, -0.75), Vector3(4.7, 1.5, 0.95)]), 0.14, 0.14, 4)
	k.tone = Color("c7a050")   # a lean-to of straw
	k.beam(Vector3(2.7, 2.7, 0.4), Vector3(2.7, 1.3, 3.0), 3.2, 0.32)
	k.tone = WOOD
	for x: float in [1.4, 4.0]:
		k.beam(Vector3(x, 0, 2.6), Vector3(x, 1.3, 2.6), 0.18, 0.18, Vector3.BACK)
	for i in 3:   # lances leaning on the stakes
		var x := -3.4 + 0.5 * i
		k.tone = Color("c9a25a")
		k.beam(Vector3(x, 0, 1.3), Vector3(x + 0.15, 4.0, -0.3), 0.12, 0.12, Vector3.RIGHT)
		k.tone = Color("b9bcc0")
		k.tube(PackedVector3Array([Vector3(x + 0.15, 3.95, -0.28), Vector3(x + 0.18, 4.7, -0.56)]), 0.18, 0.01, 4)


static func _jars(k: MeshKit) -> void:
	k.soft = 0.5
	for i in 6:
		var at := Vector3(-2.0 + 1.35 * (i % 3) + 0.3 * (i / 3), 0, -0.8 + 1.4 * (i / 3))
		var s := 1.0 - 0.14 * ((i * 5) % 3)
		k.tone = [Color("b5643c"), Color("c77e4e"), Color("8f4c30")][i % 3]
		k.lathe(PackedVector2Array([Vector2(0.3, 0) * s, Vector2(0.62, 0.55) * s, Vector2(0.5, 1.1) * s, Vector2(0.28, 1.3) * s, Vector2(0.4, 1.5) * s]), 8, at)
		k.line = 0.0   # the dark mouth, a band under the shoulder
		k.tone = Color("3a2018")
		k.cylinder(0.3 * s, 0.03, at + Vector3(0, 1.5 * s, 0), 7)
		k.line = 1.0
	k.soft = 0.0


## Saddle roof, its gables leaning out, two birds on the ridge; a ladder up to a shut door.
static func _rice_store(k: MeshKit, b: Build) -> void:
	k.tone = DARK
	for x: float in [-2.5, 2.5]:
		for z: float in [-1.6, 1.7]:
			k.beam(Vector3(x, -0.3, z), Vector3(x, 2.2, z), 0.46, 0.46, Vector3.BACK)
			k.cylinder(0.62, 0.16, Vector3(x, 1.75, z), 6)   # a board against rats
	k.made = MeshKit.M_WOOD
	k.tone = Color("94683a")
	k.box(Vector3(6.8, 0.34, 5.2), Vector3(0, 2.2, 0.25))
	k.made = MeshKit.M_WEAVE
	k.tone = Color("d9b36a")   # walls of woven bamboo
	k.box(Vector3(5.5, 2.6, 3.6), Vector3(0, 3.6, 0.0))
	k.tone = Color("a87a3a")
	k.loft([PackedVector3Array([Vector3(-2.7, 4.5, -1.7), Vector3(-2.7, 4.5, 1.7), Vector3(-3.9, 7.1, 0)]), PackedVector3Array([Vector3(2.7, 4.5, -1.7), Vector3(2.7, 4.5, 1.7), Vector3(3.9, 7.1, 0)])])
	k.made = MeshKit.M_PLAIN
	for i in 5:
		if i != 2:
			b.plate(Color("a87f42"), Vector3(-2.3 + 1.15 * i, 3.4, 1.8), 0.14, 2.1, Vector3.BACK)
	b.plate(Color("6b4526"), Vector3(0, 3.3, 1.8), 1.5, 1.9, Vector3.BACK, 0.1)
	b.plate(Color("e0b060"), Vector3(0, 3.3, 1.92), 1.7, 0.24, Vector3.BACK, 0.1)
	k.tone = PALE
	for s: float in [-0.45, 0.45]:
		k.beam(Vector3(s, 0, 4.4), Vector3(s, 2.5, 2.7), 0.2, 0.2)
	for i in 4:
		k.beam(Vector3(-0.55, 0.5 + 0.55 * i, 4.06 - 0.37 * i), Vector3(0.55, 0.5 + 0.55 * i, 4.06 - 0.37 * i), 0.2, 0.16)
	b.saddle(3.5, 2.6, 4.55, 6.75, 1.35, 1.1, Color("d8a94c"), Color("94692e"))
	b.birds(4.6, 8.2)


## Tall grey trunk with buttresses, branches in level tiers, no leaves, red flowers.
static func _silk_cotton(k: MeshKit) -> void:
	k.line = 0.6
	k.tone = Color("aa9f8c")
	var from := k._v.size()
	k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.1, 3.5, 0), Vector3(-0.05, 7.0, 0), Vector3(0.1, 10.4, 0)]), 0.62, 0.16, 6)
	for i in 4:
		var a := i * TAU / 4.0 + 0.5
		k.beam(Vector3(cos(a) * 1.15, -0.2, sin(a) * 1.15), Vector3(0, 1.9, 0), 0.30, 0.3)
	var n := 0
	var heads: Array = []
	for tier in 3:
		var y := 4.6 + 2.2 * tier
		var far := 3.7 - 0.85 * tier
		for i in 4:
			var a := i * TAU / 4.0 + tier * 0.75 + 0.3
			var out := Vector3(cos(a), 0, sin(a))
			var tip := out * far + Vector3(0, y + 1.0, 0)
			k.tube(PackedVector3Array([Vector3(0, y - 0.5, 0), out * far * 0.6 + Vector3(0, y + 0.15, 0), tip]), 0.17, 0.06, 3)   # level, then up at the end like a hand
			for j in 3:
				n += 1
				heads.append([out * far * (0.48 + 0.26 * j) + Vector3(0.35 * sin(n * 2.1), y + 0.05 + 0.42 * j, 0.35 * cos(n * 2.1)), 0.74 - 0.08 * tier + 0.14 * sin(n * 1.7), n])
	Nature.wash(k, from, 0.0, 10.0, Color(0.88, 0.84, 0.84), Color(1.02, 1.0, 0.98))
	heads.append([Vector3(0.1, 10.1, 0), 0.72, 1])
	for q: Array in heads:
		from = k._v.size()
		var at: Vector3 = q[0]
		var r: float = q[1]
		Nature.puff(k, at, r, r * 1.15, [Color("d8402c"), Color("e4512f"), Color("f0743e")][int(q[2]) % 3], r * 11.0, 5)
		Nature.wash(k, from, at.y, at.y + r, Color(1.30, 0.86, 0.90), Color(0.98, 1.02, 1.0))   # the shade in red is crimson, not blue
	k.line = 0.0
	for i in 8:   # some have fallen
		var a := i * 2.4
		k.tone = Color("d8402c") if i % 2 else Color("ee6a3c")
		k.cone(0.30, 0.16, Vector3(cos(a), 0, sin(a)) * (1.5 + 0.28 * i), 5)
	k.line = 1.0
