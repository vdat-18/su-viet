extends RefCounted
## What floats on the water (or lies on the ground) to be picked up.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Drum := preload("res://src/view3d/models/drum_flag.gd")
const SIZE := Vector3(1.8, 1.6, 1.8)
const TRIS := 400
const VARIANTS := 3   # 0 = drum (special attack), 1 = rice ball (health), 2 = scroll (a fact)


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			k.tone = Color("b8321f")
			k.lathe(PackedVector2Array([Vector2(0.7, 0.1), Vector2(0.95, 0.5), Vector2(0.95, 0.9), Vector2(0.7, 1.3)]), 9)
			k.tone = Color("f4e6c8")
			k.cylinder(0.62, 0.12, Vector3(0, 1.3, 0), 9)
		1:
			k.tone = Color("3f6b3a")
			k.box(Vector3(1.7, 0.35, 1.7), Vector3(0, 0.15, 0), 0.1, 0.5)
			k.tone = Color("fbf3dd")
			k.ball(0.72, Vector3(0, 0.75, 0), 7, 4, 0.85)
		2:
			k.tone = Color("f4e6c8")
			k.lathe(PackedVector2Array([Vector2(0.42, -0.8), Vector2(0.42, 0.8)]), 8, Vector3(0, 0.6, 0), Basis(Vector3.BACK, PI * 0.5))
			k.tone = Color("a3281a")
			for s: float in [-1.0, 1.0]:
				k.lathe(PackedVector2Array([Vector2(0.24, -0.2), Vector2(0.24, 0.2)]), 6, Vector3(1.0 * s, 0.6, 0), Basis(Vector3.BACK, PI * 0.5))
			k.box(Vector3(0.3, 0.9, 0.9), Vector3(0, 0.6, 0))
