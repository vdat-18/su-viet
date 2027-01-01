extends RefCounted
## Trees of the banks and the villages.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(5.0, 7.5, 5.0)
const TRIS := 350
const VARIANTS := 3   # 0 = broad crown, 1 = areca palm, 2 = bamboo clump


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


## A crown as a wood block prints it: a dark, lumpy dome with a lighter cap on the side of the sun.
static func crown(k: MeshKit, at: Vector3, r: float, h: float, tone: Color, salt := 0.0, sides := 7, cap := true) -> void:
	k.tone = tone
	k.loft([_ring(at, r * 0.62, 0.0, salt, sides), _ring(at, r, h * 0.28, salt, sides), _ring(at, r * 0.86, h * 0.68, salt, sides), _ring(at, r * 0.34, h, salt, sides)])
	if cap:
		var was := k.line
		k.line = 0.0
		k.tone = tone.lerp(Color("b9c45a"), 0.42)
		var c := at + Vector3(-r * 0.16, 0, r * 0.14)
		k.loft([_ring(c, r * 0.70, h * 0.76, salt + 1.7, sides), _ring(c, r * 0.30, h * 1.05, salt + 1.7, sides)])
		k.line = was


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
