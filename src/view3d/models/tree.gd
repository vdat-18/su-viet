extends RefCounted
## Trees of the banks and the villages.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(5.0, 7.5, 5.0)
const TRIS := 430
const VARIANTS := 7   # 0 = broad crown, 1 = areca palm, 2 = bamboo clump, 3 = banyan, 4 = banana, 5 = fan palm, 6 = nipa palm (no trunk, at the water)


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0: _broad(k)
		1: _areca(k)
		2: _bamboo(k)
		3: _banyan(k)
		4: _banana(k)
		5: _fan_palm(k)
		6: _nipa(k)


## The mango or jackfruit tree of a village: a forked trunk one can see, leaves in clouds of three sizes, light ones on top.
static func _broad(k: MeshKit) -> void:
	k.line = 0.6
	k.tone = Color("7a5636")
	var from := k._v.size()
	k.tube(PackedVector3Array([Vector3(0.1, -0.4, 0), Vector3(0.28, 1.3, 0.05), Vector3(-0.1, 3.4, 0.1)]), 0.5, 0.24, 5)
	k.tube(PackedVector3Array([Vector3(0.2, 1.2, 0), Vector3(1.5, 3.2, 0.5)]), 0.24, 0.13, 4)
	k.tube(PackedVector3Array([Vector3(0.2, 1.5, 0), Vector3(-1.3, 3.0, 0.6)]), 0.2, 0.12, 4)
	Nature.wash(k, from, 0.0, 3.4, Color(1.1, 1.05, 1.0), Color(0.6, 0.62, 0.72))
	k.line = 1.0
	for q: Array in [[Vector3(-1.35, 2.5, 0.75), 1.35, 1.6, Color("4d7a3c")], [Vector3(1.45, 2.65, 0.65), 1.3, 1.6, Color("47733e")], [Vector3(0.1, 2.85, 1.15), 1.25, 1.5, Color("5d8a40")],
			[Vector3(0.05, 2.9, -0.4), 2.05, 3.0, Color("4a783e")], [Vector3(-0.85, 3.95, 0.05), 1.35, 1.7, Color("65943f")], [Vector3(0.95, 4.05, -0.1), 1.3, 1.7, Color("5a8a40")],
			[Vector3(0.0, 4.9, -0.1), 1.15, 1.45, Color("7ba648")]]:
		Nature.puff(k, q[0], q[1], q[2], q[3], q[1] * 7.0)


## Areca, "cau": a stem as straight as a mast with pale rings, its green neck, nuts below a small head of arched feathers.
static func _areca(k: MeshKit) -> void:
	k.line = 0.45
	var path := PackedVector3Array()
	for i in 6:
		path.append(Vector3(0.28 * sin(i / 5.0 * PI), -0.3 + 6.0 * i / 5.0, 0))
	k.tone = Color("b9ac8e")
	var from := k._v.size()
	k.tube(path, 0.24, 0.15, 4)
	for i in range(from, k._v.size()):   # the scars of old leaves: light and dark in turn
		if k._c0[i * 4 + 3] < 50.0 and roundi((k._v[i].y + 0.3) / 6.0 * 5.0) % 2 == 1:
			k._c[i] = Color("8d7f64")
	k.tone = Color("8fae4c")
	k.tube(PackedVector3Array([Vector3(0, 5.7, 0), Vector3(0, 6.3, 0), Vector3(0, 6.8, 0)]), 0.24, 0.12, 5)
	k.line = 0.0
	for i in 2:
		var a := i * 1.9 + 0.7
		k.tone = Color("e09a3a") if i else Color("c9762c")
		Nature.spindle(k, Vector3(cos(a) * 0.15, 5.75, sin(a) * 0.15), Vector3(cos(a) * 0.42, 5.1, sin(a) * 0.42), 0.38, 0.0, 0.6)
	k.line = 1.0
	k.part(MeshKit.P_SAIL)
	for i in 8:
		var a := TAU * i / 8.0
		var young := i % 4 == 0
		Nature.feather(k, Vector3(0, 6.6, 0), Vector3(cos(a), 0, sin(a)), 1.9 if young else 2.35, 1.5 if young else 0.75, 0.2 if young else 1.2, 0.58,
			[Color("7fa845"), Color("4f8040"), Color("648f42")][i % 3], 4, 0.10)
	k.part(MeshKit.P_BODY)


## Bamboo: stems go up together and bow outwards under their own leaves, like the plume of a hat.
static func _bamboo(k: MeshKit) -> void:
	for i in 9:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var foot := out * (0.12 + 0.06 * i)
		var tall := 7.0 - 0.36 * i
		k.line = 0.35
		k.tone = [Color("cdc560"), Color("9fae4c"), Color("b6b555")][i % 3]
		var bow := foot + out * (0.55 + 0.05 * i) + Vector3(0, tall * 0.88, 0)
		if i < 7:
			k.tube(PackedVector3Array([foot - Vector3(0, 0.3, 0), bow]), 0.14, 0.05, 3)
		k.part(MeshKit.P_SAIL)
		var tone: Color = [Color("86b04a"), Color("5c9042"), Color("a0bd52")][i % 3]
		var far := 1.55 + 0.1 * (i % 3)
		Nature.plume(k, PackedVector3Array([bow - out * 0.15 - Vector3(0, 0.9, 0), bow + out * 0.15 + Vector3(0, 0.15, 0), bow + out * far * 0.62 + Vector3(0, 0.15, 0), bow + out * far - Vector3(0, 0.75, 0)]), 1.35, tone)
		if i < 6:
			var b := foot + out * 0.15 + Vector3(0, tall * (0.44 + 0.08 * (i % 3)), 0)
			var o2 := out.rotated(Vector3.UP, 0.9 if i % 2 else -0.9)
			Nature.plume(k, PackedVector3Array([b, b + o2 * 0.55 + Vector3(0, 0.55, 0), b + o2 * 1.15 + Vector3(0, 0.45, 0), b + o2 * 1.7 - Vector3(0, 0.25, 0)]), 1.15, tone * 0.84)
		k.part(MeshKit.P_BODY)
	k.line = 1.0


## A crown of `r` metres, its foot at `at`, `h` high: one low cloud of leaves and four on its shoulders, the lightest on top.
static func crown(k: MeshKit, at: Vector3, r: float, h: float, tone: Color, salt := 0.0, sides := 7, cap := true) -> void:
	Nature.puff(k, at, r, h * 0.82, tone.lerp(Color("7fa046"), 0.15), salt, sides)
	if not cap:
		return
	for i in 3:
		var a := salt + 0.9 + TAU * i / 3.0
		Nature.puff(k, at + Vector3(cos(a) * r * 0.58, h * 0.30, sin(a) * r * 0.52), r * 0.52, h * 0.50, tone.lerp(Color("8fae4a"), 0.22 + 0.12 * i), a, 5)
	Nature.puff(k, at + Vector3(-r * 0.08, h * 0.52, r * 0.05), r * 0.56, h * 0.56, tone.lerp(Color("a9bf55"), 0.48), salt + 2.0, 5)


static func _ring(at: Vector3, r: float, y: float, salt: float, sides: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in sides:
		var a := TAU * i / sides + salt
		var w := r * (1.0 + 0.13 * sin(i * 2.9 + salt * 5.0))
		out.append(at + Vector3(cos(a) * w, y, sin(a) * w))
	return out


# ---------------------------------------------------------------- 3-6: for the other battles

## A banyan: a trunk of many strands, wide low crowns, roots let down from the boughs. Old ones are far wider than this;
## it is built no larger than the other trees, so scale it up.
static func _banyan(k: MeshKit) -> void:
	k.line = 0.6
	k.tone = Color("8a6444")
	var from := k._v.size()
	var ribs := []
	for q: Array in [[1.45, -0.3], [0.86, 0.55], [0.66, 1.5], [0.95, 2.9]]:   # every other corner runs out into a root
		var ring := PackedVector3Array()
		for i in 8:
			var a := TAU * i / 8.0
			var w: float = q[0] * (1.0 if i % 2 == 0 else (0.52 if float(q[1]) < 1.0 else 0.72))
			ring.append(Vector3(cos(a) * w, q[1], sin(a) * w))
		ribs.append(ring)
	k.loft(ribs)
	for s: Array in [[Vector3(0, 1.5, 0), Vector3(-2.0, 3.1, 0.6)], [Vector3(0, 1.5, 0), Vector3(2.0, 3.2, 0.5)]]:
		k.tube(PackedVector3Array(s), 0.34, 0.22, 4)
	k.line = 0.35
	k.tone = Color("a98560")
	for q: Array in [[-1.9, 1.15], [-1.15, 1.6], [1.75, 1.3], [2.2, 0.45], [0.55, 1.6], [-2.15, 0.2]]:
		k.beam(Vector3(q[0], -0.3, q[1]), Vector3(q[0] * 0.9, 3.1, q[1] * 0.9), 0.15, 0.15)
	Nature.wash(k, from, 0.2, 3.1, Color(1.08, 1.04, 1.0), Color(0.55, 0.60, 0.72))
	k.line = 1.0
	for q: Array in [[Vector3(-1.85, 2.55, 0.65), 1.35, 1.35, Color("3d6b3a")], [Vector3(1.85, 2.65, 0.55), 1.3, 1.35, Color("3a673c")], [Vector3(0.0, 2.85, 1.2), 1.4, 1.35, Color("4b7a3e")],
			[Vector3(0.0, 2.85, -0.5), 2.1, 2.4, Color("416f3c")], [Vector3(-1.0, 3.55, -0.1), 1.45, 1.5, Color("54843f")], [Vector3(1.05, 3.65, -0.15), 1.4, 1.5, Color("4b7b3e")],
			[Vector3(0.0, 4.35, -0.2), 1.3, 1.35, Color("719c45")]]:
		Nature.puff(k, q[0], q[1], q[2], q[3], q[1] * 5.0)


## Three banana plants from one root, one with its red flower.
static func _banana(k: MeshKit) -> void:
	for q: Array in [[Vector3(-0.5, 0, 0.35), 2.5, 6, 0.2], [Vector3(0.75, 0, 0.15), 1.8, 4, 1.1], [Vector3(0.05, 0, -0.75), 2.1, 3, 2.3]]:
		var foot: Vector3 = q[0]
		var h: float = q[1]
		k.line = 0.6
		k.tone = Color("b9b862")
		var from := k._v.size()
		k.tube(PackedVector3Array([foot - Vector3(0, 0.3, 0), foot + Vector3(0, h, 0)]), 0.3, 0.17, 4)
		Nature.wash(k, from, 0.0, h, Color(0.78, 0.70, 0.62), Color(1.0, 1.05, 0.9))
		k.line = 1.0
		for i: int in q[2]:
			var a := TAU * i / float(q[2]) + float(q[3])
			var young := i == 2
			Nature.paddle(k, foot + Vector3(0, h - 0.15, 0), Vector3(cos(a), 0, sin(a)), 1.25 if young else 1.95 + 0.25 * sin(i * 2.3), 1.9 if young else 1.25, 0.1 if young else 1.0 + 0.3 * sin(i * 1.7), 0.56,
				[Color("86b94a"), Color("5f9a42"), Color("a8c95a")][i % 3], 3 if h > 2.2 else 2, i)
	k.tone = Color("a33446")
	k.tube(PackedVector3Array([Vector3(-0.35, 2.3, 0.6), Vector3(-0.2, 1.75, 1.0), Vector3(-0.2, 1.3, 1.05)]), 0.05, 0.2, 4)


## The fan palm of the midlands, "cọ": a tall grey trunk, a round head of pleated fans with split rims, dry ones hanging below.
static func _fan_palm(k: MeshKit) -> void:
	k.line = 0.5
	k.tone = Color("998a78")
	var from := k._v.size()
	k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(-0.1, 2.8, 0), Vector3(0.05, 5.4, 0)]), 0.34, 0.24, 6)
	Nature.wash(k, from, 0.0, 5.4, Color(1.06, 1.02, 0.96), Color(0.62, 0.62, 0.70))
	k.line = 1.0
	var c := Vector3(0.05, 5.6, 0)
	Nature.puff(k, c - Vector3(0, 0.15, 0), 0.75, 0.75, Color("5b8c42"), 0.0, 6)   # where the stalks meet
	k.part(MeshKit.P_SAIL)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		Nature.fan(k, c, Vector3(cos(a), -0.95, sin(a)).normalized(), 1.45, Color("b9964c"), 3, 0.7)
	for i in 8:
		var a := TAU * i / 8.0
		Nature.fan(k, c + Vector3(0, 0.15, 0), Vector3(cos(a), 0.10 if i % 2 == 0 else 0.62, sin(a)).normalized(), 2.15, Color("4c8040") if i % 2 == 0 else Color("6a9c44"), 6)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		Nature.fan(k, c + Vector3(0, 0.25, 0), Vector3(cos(a) * 0.55, 1.0, sin(a) * 0.55).normalized(), 1.9, Color("93b850"), 5)
	k.part(MeshKit.P_BODY)


## Nipa palm, the "water coconut" of muddy creeks: no trunk, long feathers straight out of the mud, a brown ball of fruit.
static func _nipa(k: MeshKit) -> void:
	k.part(MeshKit.P_SAIL)
	for i in 12:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var low := i / 11.0
		Nature.feather(k, out * 0.25 - Vector3(0, 0.5, 0), out, lerpf(1.0, 2.7, low), lerpf(6.6, 4.6, low), lerpf(-3.9, -0.7, low), 0.62, [Color("5f9140"), Color("83ad48"), Color("47793c")][i % 3], 6, 0.12)
	k.part(MeshKit.P_BODY)
	k.line = 0.6
	k.tone = Color("8a5730")
	k.ball(0.38, Vector3(0.5, 0.75, 0.75), 6, 3)
	k.line = 1.0
