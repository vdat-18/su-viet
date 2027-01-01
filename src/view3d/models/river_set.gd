extends RefCounted
## Things that only the battles on rivers need (docs/research/3d-co-dai.md ep01, 3d-trung-dai.md ep13, ep15, 3d-can-hien-dai.md ep20).
## Metres of the scene; y = 0 is the water. Pieces that go in a row run along X, their face towards -Z.
##   0 earth mound of Son Tinh's people (ep01), raised again and again: baskets, bamboo that holds its foot
##   1 the islet under the village of ep01: trodden earth, a fence of bamboo towards the east
##   2 a piece of the edge of the flood (ep01), 6 m long: a low wall of water that curls over, foam on its crest
##   3 a sandbank just above the water, its length along X (ep13)
##   4 the rampart of the Nhu Nguyet (ep15), 6 m long: a low bank in the shallows, rows of bamboo on it, spikes before it
##   5 the same piece broken through
##   6 the pontoon bridge of 1077, burnt: three boats, planks, black ends (ep15)
##   7 a few bare stakes standing out of the water (ep13): thin, no iron, no grass; whether there were any in 981 is disputed
## Sure: earth and woven bamboo against the flood in the legend (Toan thu tells of the fence), bank and bamboo of 1077, the bridge
## burnt by the defenders' raid. Inferred: how all of it looked. Invented: the sizes.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(18.0, 5.0, 16.0)
const TRIS := 620
const VARIANTS := 8
const EARTH := Color("8a5a33")
const PALE := Color("a87546")
const BAMBOO := Color("a8a04a")
const SAND := Color("c9b184")
const CHAR := Color("2e2622")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0: _mound(k, h)
		1: _islet(k)
		2: _edge(k, h)
		3: _bar(k)
		4: _rampart(k, false)
		5: _rampart(k, true)
		6: _pontoon(k)
		7: _stakes(k)


static func _ring(k: MeshKit, rx: float, rz: float, y: float, n: int, salt: float, rough := 0.07) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a := -TAU * i / n
		var w := 1.0 + rough * sin(a * 3.0 + salt) + rough * 0.6 * sin(a * 5.0 + salt * 2.0)
		out.append(Vector3(cos(a) * rx * w, y, sin(a) * rz * w))
	return out


static func _mound(k: MeshKit, h: Hazard) -> void:
	var b := Kit.new(k)
	var from := b.mark()
	k.tone = EARTH
	k._rings([_ring(k, 5.8, 4.3, -0.8, 11, 0.4), _ring(k, 5.1, 3.7, 0.5, 11, 0.4), _ring(k, 3.7, 2.6, 1.6, 11, 1.1), _ring(k, 2.1, 1.5, 2.5, 11, 2.0), _ring(k, 0.8, 0.6, 2.8, 11, 2.0)], true)
	b.tops(from, PALE, 0.86)
	k.line = 0.0
	for i in 9:   # fresh clods down the side that one sees
		var a := 0.5 + i * 0.27
		var d := 2.3 + 1.6 * fposmod(i * 0.618, 1.0)
		k.tone = [Color("6e4526"), Color("b98a52"), Color("7a4f2c")][i % 3]
		k.ball(0.28, Vector3(cos(a) * d * 1.25, 2.75 - d * 0.52, sin(a) * d * 0.95), 4, 3, 0.7)
	k.line = 1.0
	for i in 12:   # bamboo that holds the foot, and a band woven through it
		var a := TAU * i / 12.0 + 0.2
		k.tone = BAMBOO if i % 3 else Color("bdb25c")
		b.post(Vector3(cos(a) * 5.5, -0.8, sin(a) * 4.1), 2.3 + 0.35 * sin(i * 2.3), 0.26, 0.4, Vector3(-cos(a) * 0.25, 0, -sin(a) * 0.25))
	for i in 12:
		var a := TAU * i / 12.0 + 0.2
		var c := a + TAU / 12.0
		k.tone = Color("c7963f")
		k.beam(Vector3(cos(a) * 5.45, 0.62, sin(a) * 4.05), Vector3(cos(c) * 5.45, 0.66, sin(c) * 4.05), 0.16, 0.42)
	for q: Array in [[Vector3(-2.2, 1.55, 1.9), 0.0], [Vector3(2.5, 1.35, 1.9), 0.25], [Vector3(0.5, 1.5, 2.3), -0.1]]:   # baskets of earth
		k.tone = Color("c7963f")
		k.lathe(PackedVector2Array([Vector2(0.38, 0.0), Vector2(0.62, 0.62)]), 7, q[0])
		k.tone = Color("6e4526")
		k.lathe(PackedVector2Array([Vector2(0.52, 0.6), Vector2(0.2, 0.86)]), 6, q[0])
	h.still()


static func _islet(k: MeshKit) -> void:
	var b := Kit.new(k)
	var from := b.mark()
	k.tone = EARTH
	k._rings([_ring(k, 8.6, 6.8, -0.9, 16, 1.4), _ring(k, 8.0, 6.2, 0.15, 16, 1.4), _ring(k, 7.0, 5.3, 0.8, 16, 1.9)], true)
	b.tops(from, Color("b08a56"), 0.9)
	k.line = 0.0
	for i in 10:   # grass at the rim
		var a := i * 2.4
		k.tone = [Color("7f9a45"), Color("5b7c40")][i % 2]
		k.part(MeshKit.P_SAIL)
		for j in 3:
			var foot := Vector3(cos(a) * 6.9 + 0.3 * j, 0.7, sin(a) * 5.2)
			Nature.blade(k, foot, foot + Vector3(0.25 * (j - 1), 1.2, 0.1), 0.35, 0.12)
		k.part(MeshKit.P_BODY)
	k.line = 1.0
	for i in 11:   # the fence towards the flood, open to the landing
		var a := -1.15 + 0.23 * i
		if i == 5:
			continue
		k.tone = BAMBOO if i % 2 else Color("bdb25c")
		b.post(Vector3(cos(a) * 7.3, -0.4, sin(a) * 5.7), 3.0 + 0.3 * sin(i * 1.7), 0.3, 0.45)
		if i < 10 and i != 4:
			var c := a + 0.23
			k.tone = Color("8f8c40")
			k.beam(Vector3(cos(a) * 7.3, 1.5, sin(a) * 5.7), Vector3(cos(c) * 7.3, 1.5, sin(c) * 5.7), 0.14, 0.3)
	# a bronze drum on its low stand, the star up
	k.tone = Color("5e3d17")
	k.box(Vector3(1.9, 0.3, 1.9), Vector3(5.0, 0.95, 2.0))
	k.tone = Color("b0793a")
	k.lathe(PackedVector2Array([Vector2(0.85, 1.1), Vector2(0.66, 1.55), Vector2(0.7, 2.0), Vector2(1.0, 2.15), Vector2(1.0, 2.35)]), 10, Vector3(5.0, 0, 2.0))
	k.line = 0.0
	k.tone = Color("d8a352")
	k.lathe(PackedVector2Array([Vector2(0.82, 2.35), Vector2(0.8, 2.39)]), 10, Vector3(5.0, 0, 2.0))
	k.tone = Color("7d5222")
	k.lathe(PackedVector2Array([Vector2(0.34, 2.39), Vector2(0.05, 2.44)]), 8, Vector3(5.0, 0, 2.0))
	k.line = 1.0


static func _edge(k: MeshKit, h: Hazard) -> void:
	var side := PackedVector2Array([Vector2(-0.5, -0.6), Vector2(1.0, -0.6), Vector2(0.95, 0.15), Vector2(0.45, 0.75), Vector2(0.05, 1.0), Vector2(-0.45, 0.92), Vector2(-0.62, 0.62), Vector2(-0.3, 0.68), Vector2(-0.12, 0.35)])
	var ribs := [[-3.3, 1.5, 2.3, 0.35], [-1.2, 1.85, 2.5, -0.1], [1.0, 1.65, 2.4, 0.1], [3.3, 1.5, 2.3, 0.35]]
	h.drift(0.18, 0.0)
	h.wave(side, ribs, Color("2f6f8f"))
	h.drift(0.18, 0.0)
	var path := PackedVector3Array()
	var out := PackedVector3Array()
	for i in 7:
		path.append(Hazard.on_wave(side, ribs, 4.6, i * 0.5))
		out.append(Vector3(0, 1, -0.5))
	h.stroke(path, out, 0.7, 0.7, Color("f4f0e0"), 0.1)
	for i in 3:   # lines of the print along its back
		path = PackedVector3Array()
		out = PackedVector3Array()
		for j in 4:
			path.append(Hazard.on_wave(side, ribs, 2.3 + 0.55 * i, 0.3 + 0.3 * i + j * 0.5))
			out.append(Vector3(0, 0.7, 0.7))
		h.stroke(path, out, 0.24, 0.08, Color("9cc9d6"), 0.08)
	for i in 5:   # drops thrown forward
		h.drift(0.35, 0.2 * i)
		h.blob(Vector3(-2.7 + i * 1.35, 1.0 + 0.5 * sin(i * 2.1), -2.0 - 0.3 * (i % 2)), Vector3(0.26, 0.26, 0.26), Color("f4f0e0"), 5, 3)
	h.drift(0.3, 0.5)
	for i in 3:   # foam that runs before it
		h.blob(Vector3(-2.2 + i * 2.1, 0.05, -1.75 + 0.3 * (i % 2)), Vector3(1.1, 0.34, 0.5), Color("e8f0ea"), 6, 3)
	h.still()


static func _bar(k: MeshKit) -> void:
	var b := Kit.new(k)
	var from := b.mark()
	k.line = 0.4
	k.tone = Color("a88f62")
	k._rings([_ring(k, 9.6, 6.0, -0.5, 20, 0.7), _ring(k, 8.6, 5.1, 0.08, 20, 0.7), _ring(k, 7.0, 3.8, 0.22, 20, 1.2)], true)
	b.tops(from, SAND, 0.9)
	k.line = 0.0
	for i in 7:   # ripples the water left
		var z := -2.9 + i * 0.95
		var half := sqrt(maxf(0.1, 1.0 - z * z / 15.0)) * 5.0
		k.tone = Color("e2cf9f") if i % 2 else Color("a88f62")
		k.beam(Vector3(-half + 0.8 * sin(i * 2.0), 0.24, z), Vector3(half * 0.55 * (0.6 + 0.4 * sin(i * 3.1)), 0.24, z + 0.25), 0.2, 0.04)
	k.line = 1.0


static func _rampart(k: MeshKit, broken: bool) -> void:
	var b := Kit.new(k)
	var from := b.mark()
	k.tone = Color("8a6442")
	if not broken:
		b.bank(Kit.slope(1.9, 0.95, 1.15, -0.7), 2.6, 0.7, 0.75, 0.85)
	else:
		for q: Array in [[-2.3, 0.75, 0.3], [1.9, 0.95, -0.4], [0.1, 0.35, 0.2]]:
			b.block(Vector3(2.0, q[1] + 0.6, 2.6), Vector3(q[0], -0.6, 0.1), Vector2(0.62, 0.5), q[2])
	b.tops(from, Color("a98a58"), 0.8)
	for row in 2:   # several rows of bamboo
		for i in 7:
			var x := -2.7 + i * 0.9 + row * 0.42
			var lean := Vector3(0.1 * sin(i * 2.1), 0, -0.25)
			var tall := 2.1 + 0.3 * sin(i * 1.7 + row) + 0.35 * row
			if broken:
				if (i + row) % 3 == 0:
					continue
				lean = Vector3(0.9 * sin(i * 2.7 + row), 0, 1.3 + 0.6 * sin(i * 1.3))
				tall *= 0.7
			k.tone = [BAMBOO, Color("bdb25c"), Color("8f8c40")][(i + row) % 3]
			b.post(Vector3(x, 0.3, -0.45 + row * 0.9), tall, 0.3, 0.45, lean, 0.3 * i)
	if not broken:
		k.tone = Color("c7963f")   # laths tied across
		k.beam(Vector3(-3.0, 1.75, -0.72), Vector3(3.1, 1.7, -0.72), 0.14, 0.24)
		k.tone = Color("6b4f2a")
		k.beam(Vector3(-2.7, 2.1, 0.28), Vector3(3.4, 2.15, 0.28), 0.14, 0.24)
	for i in (6 if not broken else 3):   # spikes in the shallows before it
		k.tone = Color("bdb25c")
		b.post(Vector3(-2.5 + i * 1.0, -0.5, -2.35 - 0.35 * (i % 2)), 1.5, 0.2, 0.5, Vector3(0, 0, -0.75))
	k.line = 0.0   # straw-coloured foam of mud at its foot
	b.flush()
	k.line = 1.0


static func _stakes(k: MeshKit) -> void:
	for q: Array in [[-0.7, 0.4, 1.9, 0.27], [0.55, -0.5, 2.5, 0.31], [0.9, 0.9, 1.5, 0.24]]:
		var foot := Vector3(q[0], -1.2, q[1])
		var tip := Vector3(q[0] + 0.45, q[2], q[1])
		k.tone = Color("704a28")
		k.tube(PackedVector3Array([foot, foot.lerp(tip, 0.72)]), q[3], q[3] * 0.95, 6)
		k.tone = Color("c08a4a")
		k.tube(PackedVector3Array([foot.lerp(tip, 0.7), tip]), q[3] * 0.96, 0.03, 6)


static func _pontoon(k: MeshKit) -> void:
	var b := Kit.new(k)
	for i in 3:   # boats across the line of the bridge, which runs out along +Z from the north bank
		var z := -5.2 + i * 4.6
		k.tone = Color("7a5230") if i < 2 else CHAR
		var was := k.xf
		k.xf = was * Transform3D(Basis.from_euler(Vector3(0.0 if i < 2 else 0.16, PI * 0.5 + 0.06 * i, 0.0 if i < 2 else 0.22)), Vector3(0.0, -0.1 * i, z))
		k.hull([[-3.5, 0.2, 1.1, 0.1, 0.5], [-2.0, 0.95, 0.75, 0.6, -0.3], [2.0, 0.95, 0.75, 0.6, -0.3], [3.5, 0.2, 1.1, 0.1, 0.5]], 0.25)
		k.xf = was
	for i in 11:
		var z := -7.6 + i * 1.0
		var burnt := i > 6
		if i in [8, 10]:
			continue
		k.tone = [Color("b98a52"), Color("a9743a"), Color("c99a5b")][i % 3] if not burnt else CHAR
		var drop := 0.0 if not burnt else 0.18 * (i - 6)
		k.beam(Vector3(-1.9 + 0.3 * sin(i * 2.2), 1.05 - drop, z), Vector3(1.9 - (1.2 if burnt else 0.0), 1.05 - drop * 1.8, z + 0.1), 0.8, 0.16)
	for s: float in [-1.0, 1.0]:
		k.tone = Color("6b4524")
		k.beam(Vector3(1.5 * s, 0.9, -7.8), Vector3(1.5 * s, 0.85, 0.6), 0.24, 0.24)
		k.tone = CHAR
		k.beam(Vector3(1.5 * s, 0.85, 0.6), Vector3(1.3 * s, 0.35, 3.2 + s), 0.22, 0.22)
	k.line = 0.0
	for q: Vector3 in [Vector3(0.4, 0.75, 1.6), Vector3(-0.8, 0.55, 3.6)]:
		k.tone = Color("e8702a")
		k.ball(0.22, q, 5, 3, 0.5)
	k.line = 1.0
