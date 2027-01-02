extends RefCounted
## Four metres of trench along X, 6.8 m across as the 2D rules have it: the ground is flat, so the cut is a dark strip
## between two banks 0.9 m high, sandbags on the side of the enemy (-Z). 0 dug, 1 still to dig: a line of pegs with a cord, the
## first sods, a shovel. Pieces lap over at the ends and close in a curve. Sure: 1.5 m deep and as wide (men who were at
## Dien Bien Phu); the width here is the game's.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(4.0, 1.5, 6.8)
const TRIS := 120
const VARIANTS := 2
const STEP := 4.0


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	if variant == 1:
		_marked(k, b)
	else:
		_dug(k, b)
	b.flush()


static func _dug(k: MeshKit, b: Kit) -> void:
	b.quad(Color("4a2f1d"), Vector3(-2.3, 0, -1.75), Vector3(2.3, 0, -1.75), Vector3(2.3, 0, 1.75), Vector3(-2.3, 0, 1.75), Vector3.UP, 0.05)
	b.quad(Color("2e1c12"), Vector3(-2.1, 0, -1.2), Vector3(2.1, 0, -1.2), Vector3(2.1, 0, 0.9), Vector3(-2.1, 0, 0.9), Vector3.UP, 0.08)
	for s: float in [-1.0, 1.0]:
		k.made = MeshKit.M_CLAY
		k.tone = Color("a86a3c")
		var from := b.mark()
		# steep towards the cut, flat behind; the nose closes the gap of a curve
		var ribs := []
		for q: Array in [[-2.5, 0.72], [-1.7, 1.0], [1.7, 1.0], [2.5, 0.72]]:
			ribs.append(PackedVector3Array([Vector3(q[0], -0.1, 1.45 * s), Vector3(q[0], 0.9 * q[1], 1.95 * s), Vector3(q[0], 0.7 * q[1], 2.7 * s), Vector3(q[0], -0.1, 3.4 * s)]))
		k.loft(ribs)
		b.faces(from, func(p: Vector3, n: Vector3) -> Color: return Color("c48a55") if n.y > 0.75 else (Color("6e4024") if n.z * s < -0.3 else Color(0, 0, 0, 0)))
	k.made = MeshKit.M_PLAIN
	k.soft = 0.45
	for i in 3:   # sandbags
		k.tone = Color("ecd59a") if i != 1 else Color("cdb075")
		b.block(Vector3(1.38, 0.62, 0.9), Vector3(-1.34 + 1.34 * i, 0.72, -2.2), Vector2(0.78, 0.68), 0.06 * (i - 1))
	k.tone = Color("ddc488")
	b.block(Vector3(1.25, 0.55, 0.82), Vector3(-0.6, 1.3, -2.2), Vector2(0.78, 0.68), -0.05)
	k.soft = 0.0


static func _marked(k: MeshKit, b: Kit) -> void:
	b.quad(Color("b98352"), Vector3(-2.0, 0, -1.3), Vector3(2.0, 0, -1.3), Vector3(2.0, 0, 1.3), Vector3(-2.0, 0, 1.3), Vector3.UP, 0.04)
	for x: float in [-1.5, 0.5]:
		b.quad(Color("8a5631"), Vector3(x, 0, -1.0), Vector3(x + 1.0, 0, -1.0), Vector3(x + 0.8, 0, 0.9), Vector3(x - 0.1, 0, 0.9), Vector3.UP, 0.07)
	for s: float in [-1.0, 1.0]:
		k.tone = Kit.WOOD
		b.post(Vector3(-1.9 if s < 0.0 else 0.1, -0.2, 1.7 * s), 1.15, 0.2, 0.2)
		b.quad(Color("ecd59a"), Vector3(-2.0, 0.7, 1.7 * s - 0.05), Vector3(2.0, 0.7, 1.7 * s - 0.05), Vector3(2.0, 0.7, 1.7 * s + 0.07), Vector3(-2.0, 0.7, 1.7 * s + 0.07), Vector3.UP, 0.0)
	k.tone = Color("a86a3c")   # the first sods
	b.block(Vector3(1.3, 0.5, 0.9), Vector3(-0.7, -0.05, 2.5), Vector2(0.5, 0.5), 0.4)
	b.block(Vector3(0.8, 0.35, 0.7), Vector3(0.6, -0.05, 2.7), Vector2(0.5, 0.5), -0.2)
	k.tone = Color("8f6238")   # a short army shovel stuck in them
	k.beam(Vector3(-0.7, 0.5, 2.5), Vector3(-0.35, 2.0, 2.3), 0.13, 0.13, Vector3.FORWARD)
	k.tone = Color("565d68")
	b.block(Vector3(0.5, 0.55, 0.14), Vector3(-0.75, 0.25, 2.52), Vector2(1.25, 1.0))
