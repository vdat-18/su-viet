extends RefCounted
## What flies. Points along -Z, centred; larger than life so that a shot can be seen and dodged.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(0.5, 0.5, 4.0)
const TRIS := 80
const VARIANTS := 4   # 0 = arrow (ours), 1 = spear (ours), 2 = enemy bolt, 3 = stone


static func build(k: MeshKit, variant := 0) -> void:
	if variant == 3:
		k.tone = Color("6d6a66")
		k.ball(0.55, Vector3.ZERO, 6, 4)
		return
	var n := 4.2 if variant == 1 else 3.2
	k.tone = Color("f0d890") if variant == 0 else (Color("a8763e") if variant == 1 else Color("3b1c16"))
	k.beam(Vector3(0, 0, n * 0.5), Vector3(0, 0, -n * 0.5 + 0.5), 0.16, 0.16)
	k.tone = Color("e8e6da") if variant < 2 else Color("e0482c")
	k.lathe(PackedVector2Array([Vector2(0.26, 0), Vector2(0.01, 0.8)]), 4, Vector3(0, 0, -n * 0.5 + 0.55), Basis(Vector3.RIGHT, -PI * 0.5))
	k.tone = Color("b8321f") if variant < 2 else Color("e0482c")
	k.box(Vector3(0.5, 0.05, 0.6), Vector3(0, 0, n * 0.5 - 0.2))
	k.box(Vector3(0.05, 0.5, 0.6), Vector3(0, 0, n * 0.5 - 0.2))
