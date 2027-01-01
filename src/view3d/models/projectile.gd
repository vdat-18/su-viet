extends RefCounted
## What flies. Points along -Z, centred; far larger than life so that a shot can be seen and dodged. Ours are long and pale
## with a leaf-shaped iron head; the enemy's bolts are short, thick and dark with a red barbed head: two shapes, not only two
## colours. The view adds the stroke each leaves in the air.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(0.7, 0.5, 4.0)
const TRIS := 80
const VARIANTS := 4   # 0 = arrow (ours), 1 = javelin (ours), 2 = enemy bolt, 3 = stone

const PALE := Color("f3f0e2")
const RED := Color("d23c22")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			k.tone = Color("f2d58c")
			k.beam(Vector3(0, 0, 1.55), Vector3(0, 0, -1.0), 0.16, 0.16)
			k.tone = PALE
			_leaf(k, -0.95, 0.9, 0.3)
			_vanes(k, RED, 1.05, 0.75, 0.3)
			k.tone = RED
			k.box(Vector3(0.24, 0.24, 0.16), Vector3(0, 0, -0.92))
		1:
			k.tone = Color("dcae5c")
			k.beam(Vector3(0, 0, 2.2), Vector3(0, 0, -1.1), 0.22, 0.22)
			k.tone = PALE
			_leaf(k, -1.0, 1.35, 0.34)
			k.tone = RED   # a rag tied under the head
			k.loft([_diamond(-1.1, 0.24), _diamond(-0.45, 0.34), _diamond(-0.3, 0.1)])
			k.tone = Color("8a5a2e")
			k.box(Vector3(0.28, 0.28, 0.2), Vector3(0, 0, 1.2))
		2:
			k.tone = Color("3b1c16")
			k.beam(Vector3(0, 0, 1.3), Vector3(0, 0, -0.7), 0.24, 0.24)
			k.tone = Color("f0532f")
			var head := PackedVector3Array([Vector3(0, 0, -1.65), Vector3(-0.5, 0, -0.42), Vector3(0.5, 0, -0.42), Vector3(0, 0.22, -0.75), Vector3(0, -0.22, -0.75)])
			var t := PackedInt32Array([0, 1, 3, 0, 3, 2, 0, 4, 1, 0, 2, 4, 1, 4, 3, 3, 4, 2])
			MeshKit._outward(head, t)
			k.solid(head, t)
			_vanes(k, Color("f0532f"), 0.85, 0.6, 0.34)
		3:
			k.tone = Color("a39c8e")
			k.xf = k.xf * Transform3D(Basis(Vector3(1.0, 0.15, 0.0), Vector3(-0.2, 0.86, 0.1), Vector3(0.0, 0.1, 1.12)), Vector3.ZERO)
			k.lathe(PackedVector2Array([Vector2(0.22, -0.56), Vector2(0.56, -0.24), Vector2(0.62, 0.16), Vector2(0.3, 0.56)]), 7)


## A flat leaf of iron from `z` forward, `long` metres.
static func _leaf(k: MeshKit, z: float, long: float, wide: float) -> void:
	k.lathe(PackedVector2Array([Vector2(0.09, 0), Vector2(wide, long * 0.32), Vector2(0.01, long)]), 4, Vector3(0, 0, z), Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(1.25, 1.0, 0.45)))


static func _vanes(k: MeshKit, tone: Color, z: float, long: float, out: float) -> void:
	k.tone = tone
	for flat: bool in [true, false]:
		var rib := func(at: float, w: float) -> PackedVector3Array:
			return PackedVector3Array([Vector3(-w, -0.03, at), Vector3(w, -0.03, at), Vector3(w, 0.03, at), Vector3(-w, 0.03, at)] if flat else [Vector3(-0.03, -w, at), Vector3(0.03, -w, at), Vector3(0.03, w, at), Vector3(-0.03, w, at)])
		k.loft([rib.call(z, 0.09), rib.call(z + long, out)])


static func _diamond(z: float, r: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-r, 0, z), Vector3(0, -r, z), Vector3(r, 0, z), Vector3(0, r, z)])
