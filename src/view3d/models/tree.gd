extends RefCounted
## Trees of the banks and the villages.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(5.0, 7.5, 5.0)
const TRIS := 430
const VARIANTS := 7   # 0 = broad crown, 1 = areca palm, 2 = bamboo clump, 3 = banyan, 4 = banana, 5 = fan palm, 6 = nipa palm (no trunk, at the water)


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			k.tone = Color("5e3d17")
			k.tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0.25, 1.5, 0), Vector3(-0.05, 3.4, 0.1)]), 0.5, 0.24, 5)
			k.tube(PackedVector3Array([Vector3(0.15, 1.7, 0), Vector3(1.5, 3.3, 0.5)]), 0.2, 0.12, 4)
			crown(k, Vector3(-1.1, 2.9, 0.5), 1.75, 1.9, Color("4b7036"), 1.0)
			crown(k, Vector3(1.5, 3.1, 0.3), 1.65, 1.9, Color("456a38"), 2.0)
			crown(k, Vector3(0.0, 3.9, -0.5), 2.15, 2.7, Color("55803a"), 3.0)
		1:
			k.tone = Color("94805c")
			k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.18, 3.2, 0), Vector3(0.0, 6.2, 0)]), 0.24, 0.15, 5)
			k.tone = Color("7f9440")
			k.cylinder(0.19, 0.8, Vector3(0, 6.1, 0), 5, 0.12)
			k.tone = Color("c98a2e")
			k.ball(0.32, Vector3(0.1, 5.95, 0.2), 5, 3, 0.8)
			for i in 8:
				var a := TAU * i / 8.0
				frond(k, Vector3(0, 6.8, 0), Vector3(cos(a), 0, sin(a)), 2.5 if i % 2 else 2.1, Color("4b7036") if i % 2 == 0 else Color("659045"))
		2:
			for i in 7:
				var a := i * 2.4
				var out := Vector3(cos(a), 0, sin(a))
				var foot := out * (0.2 + 0.07 * i)
				var tall := 6.6 - 0.35 * i
				k.tone = Color("a39a4a") if i % 2 == 0 else Color("7f8a3c")
				k.tube(PackedVector3Array([foot, foot + out * 0.3 + Vector3(0, tall * 0.55, 0), foot + out * 1.3 + Vector3(0, tall, 0)]), 0.13, 0.06, 4)
				leaf_mass(k, foot + out * 0.9 + Vector3(0, tall * 0.9, 0), out, Color("6f9440") if i % 2 == 0 else Color("577f38"))
		3: _banyan(k)
		4: _banana(k)
		5: _fan_palm(k)
		6: _nipa(k)


## A crown as a wood block prints it: a dark, lumpy dome with a lighter cap on the side of the sun.
static func crown(k: MeshKit, at: Vector3, r: float, h: float, tone: Color, salt := 0.0, sides := 7, cap := true) -> void:
	var was := [k.line, k.made, k.soft]
	k.made = MeshKit.M_LEAF
	k.soft = 1.0
	k.tone = tone.lerp(Color("7fa046"), 0.25)
	k.line = 0.6
	k.loft([_ring(at, r * 0.50, h * 0.02, salt, sides), _ring(at, r * 0.95, h * 0.24, salt, sides), _ring(at, r * 0.98, h * 0.55, salt, sides), _ring(at, r * 0.70, h * 0.86, salt, sides), _ring(at, r * 0.22, h * 1.02, salt, sides)])
	k.line = 0.0
	if cap:   # a second, smaller head of leaves towards the sun
		k.tone = tone.lerp(Color("b4c25a"), 0.45)
		var c := at + Vector3(-r * 0.42, h * 0.34, r * 0.34)
		k.ball(r * 0.52, c, 6, 3, 0.85)
	k.line = was[0]
	k.made = was[1]
	k.soft = was[2]


static func _ring(at: Vector3, r: float, y: float, salt: float, sides: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in sides:
		var a := TAU * i / sides + salt
		var w := r * (1.0 + 0.13 * sin(i * 2.9 + salt * 5.0))
		out.append(at + Vector3(cos(a) * w, y, sin(a) * w))
	return out


## One drooping palm leaf: a folded blade that gets narrow at the tip.
static func frond(k: MeshKit, from: Vector3, out: Vector3, long: float, tone: Color) -> void:
	k.tone = tone
	var side := out.cross(Vector3.UP)
	var mid := from + out * long * 0.5 + Vector3(0, 0.55, 0)
	var tip := from + out * long + Vector3(0, -0.75, 0)
	var ribs := []
	for q: Array in [[from, 0.14, 0.1], [mid, 0.46, 0.1], [tip, 0.08, 0.05]]:
		ribs.append(PackedVector3Array([q[0] - side * q[1] - Vector3(0, 0.16, 0), q[0] + side * q[1] - Vector3(0, 0.16, 0), q[0] + Vector3(0, q[2], 0)]))
	k.loft(ribs)


## The hanging leaves of one bamboo stem.
static func leaf_mass(k: MeshKit, at: Vector3, out: Vector3, tone: Color) -> void:
	k.tone = tone
	var side := out.cross(Vector3.UP)
	var pts := PackedVector3Array([at + Vector3(0, 0.9, 0) - out * 0.3, at - side * 0.95 - Vector3(0, 0.3, 0), at + out * 1.4 - Vector3(0, 0.9, 0), at + side * 0.95 - Vector3(0, 0.3, 0), at - Vector3(0, 0.9, 0) - out * 0.5])
	var t := PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 1, 1, 4, 2, 2, 4, 3])
	MeshKit._outward(pts, t)
	k.solid(pts, t)


# ---------------------------------------------------------------- 3-6: for the other battles

## A banyan: a trunk of many strands, wide low crowns, roots let down from the boughs. Old ones are far wider than this;
## it is built no larger than the other trees, so scale it up.
static func _banyan(k: MeshKit) -> void:
	k.tone = Color("6b4a30")
	k.lathe(PackedVector2Array([Vector2(1.3, -0.3), Vector2(0.72, 0.9), Vector2(0.85, 2.7)]), 6)
	for s: Array in [[Vector3(0, 1.5, 0), Vector3(-2.0, 3.1, 0.6)], [Vector3(0, 1.5, 0), Vector3(2.0, 3.2, 0.5)]]:
		k.tube(PackedVector3Array(s), 0.34, 0.22, 4)
	k.tone = Color("8f6a48")
	k.line = 0.5
	for q: Array in [[-1.9, 1.15], [-1.15, 1.75], [1.75, 1.3], [2.3, 0.45], [0.5, 1.7]]:
		k.beam(Vector3(q[0], -0.3, q[1]), Vector3(q[0] * 0.94, 3.1, q[1] * 0.94), 0.17, 0.17)
	k.line = 1.0
	crown(k, Vector3(-1.75, 2.75, 0.55), 1.6, 1.5, Color("3f6438"), 0.6)
	crown(k, Vector3(1.8, 2.85, 0.45), 1.55, 1.5, Color("44693a"), 2.2)
	crown(k, Vector3(0.0, 3.3, -0.55), 2.2, 2.3, Color("4f7a3c"), 3.1)


## Three banana plants from one root, one with its red flower.
static func _banana(k: MeshKit) -> void:
	for q: Array in [[Vector3(-0.5, 0, 0.35), 2.5, 7, 0.2], [Vector3(0.75, 0, 0.15), 1.9, 5, 1.1], [Vector3(0.05, 0, -0.75), 2.1, 4, 2.3]]:
		var foot: Vector3 = q[0]
		var h: float = q[1]
		k.tone = Color("a3a552")
		k.tube(PackedVector3Array([foot - Vector3(0, 0.3, 0), foot + Vector3(0, h, 0)]), 0.3, 0.17, 5)
		for i: int in q[2]:
			var a := TAU * i / float(q[2]) + float(q[3])
			var out := Vector3(cos(a), 0, sin(a))
			var long := 1.9 + 0.35 * sin(i * 2.3)
			_paddle(k, foot + Vector3(0, h - 0.1, 0), out, long, [Color("7fa83f"), Color("5f8f3a"), Color("92b552")][i % 3])
	k.tone = Color("8e2f3c")
	k.tube(PackedVector3Array([Vector3(-0.35, 2.3, 0.6), Vector3(-0.2, 1.75, 1.0), Vector3(-0.2, 1.3, 1.05)]), 0.05, 0.2, 4)


## A banana leaf: up, over, and broad to the end.
static func _paddle(k: MeshKit, from: Vector3, out: Vector3, long: float, tone: Color) -> void:
	k.tone = tone
	var side := out.cross(Vector3.UP)
	var ribs := []
	for q: Array in [[0.0, 0.0, 0.08], [0.5, 0.95, 0.42], [1.0, 0.35, 0.3]]:
		var p: Vector3 = from + out * long * float(q[0]) + Vector3(0, q[1], 0)
		ribs.append(PackedVector3Array([p - side * q[2] + Vector3(0, 0.08, 0), p + side * q[2] + Vector3(0, 0.08, 0), p - Vector3(0, 0.12, 0)]))
	k.loft(ribs)


## The fan palm of the south and the hills: a tall grey trunk, a round head of fans, dry ones hanging below.
static func _fan_palm(k: MeshKit) -> void:
	k.tone = Color("85776a")
	k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(-0.1, 2.8, 0), Vector3(0.05, 5.4, 0)]), 0.34, 0.24, 6)
	var c := Vector3(0.05, 5.7, 0)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		_fan(k, c, Vector3(cos(a), -0.75, sin(a)).normalized(), 1.35, Color("b59a55"))
	for i in 8:
		var a := TAU * i / 8.0
		_fan(k, c + Vector3(0, 0.15, 0), Vector3(cos(a), 0.22 if i % 2 == 0 else 0.55, sin(a)).normalized(), 1.95, Color("4f7d3c") if i % 2 == 0 else Color("74a048"))
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		_fan(k, c + Vector3(0, 0.25, 0), Vector3(cos(a) * 0.6, 1.0, sin(a) * 0.6).normalized(), 1.9, Color("93b455"))


## One fan on its stalk, `out` its direction: a flat leaf of five points with a fold, 12 triangles.
static func _fan(k: MeshKit, c: Vector3, out: Vector3, long: float, tone: Color) -> void:
	k.tone = tone
	var side := out.cross(Vector3.UP).normalized()
	var up := side.cross(out).normalized()
	var mid := c + out * long * 0.55
	var pts := PackedVector3Array([c + out * 0.15, mid - side * long * 0.46, c + out * long * 0.95 - side * long * 0.3, c + out * long * 1.08, c + out * long * 0.95 + side * long * 0.3, mid + side * long * 0.46])
	pts.append(mid + up * 0.13)
	pts.append(mid - up * 0.07)
	var t := PackedInt32Array()
	for i in 6:
		t.append_array([6, i, (i + 1) % 6, 7, (i + 1) % 6, i])
	MeshKit._outward(pts, t)
	k.solid(pts, t)


## Nipa palm, the "water coconut" of muddy creeks: no trunk, long feathers straight out of the mud, a brown ball of fruit.
static func _nipa(k: MeshKit) -> void:
	for i in 11:
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var far := 0.55 + 0.17 * i
		var h := 5.4 - 0.27 * i
		var foot := out * 0.3 - Vector3(0, 0.4, 0)
		var side := out.cross(Vector3.UP)
		k.tone = [Color("5f8a3c"), Color("7ba347"), Color("4b7036")][i % 3]
		var ribs := []
		for q: Array in [[0.0, 0.0, 0.09], [0.35, 0.5, 0.42], [0.75, 0.9, 0.36], [1.25, 1.0, 0.05]]:
			var p: Vector3 = foot + out * far * float(q[0]) + Vector3(0, h * float(q[1]), 0)
			ribs.append(PackedVector3Array([p - side * q[2], p + side * q[2], p + out * 0.16 + Vector3(0, 0.05, 0)]))
		k.loft(ribs)
	k.tone = Color("7a4a26")
	k.ball(0.38, Vector3(0.5, 0.75, 0.75), 6, 3)
