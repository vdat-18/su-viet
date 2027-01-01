extends RefCounted
## A peach tree in flower, the sign of Tet: it stands along the march of 1789 (ep21). Two sizes: 0 a garden tree, 1 a young one.
## Sure: peach blossom belongs to Tet in the north; these trees on this road are ours. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(5.4, 6.4, 5.2)
const TRIS := 420
const VARIANTS := 2


static func build(k: MeshKit, variant := 0) -> void:
	var s := 1.0 if variant == 0 else 0.72
	k.tone = Color("5a3a26")
	k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.25, 1.2, 0) * s, Vector3(-0.05, 2.5, 0.1) * s]), 0.34 * s, 0.22 * s, 5)
	var arms := [Vector3(-1.5, 4.0, 0.3), Vector3(1.55, 4.1, 0.2), Vector3(0.1, 4.9, -0.5), Vector3(-0.5, 3.6, 1.4), Vector3(0.9, 3.4, 1.2)]
	for a: Vector3 in arms:
		k.tube(PackedVector3Array([Vector3(0, 2.2, 0.05) * s, a * s]), 0.16 * s, 0.07 * s, 3)
	var pinks := [Color("e88a9c"), Color("f2a9b4"), Color("f7c3c8"), Color("ee97a6"), Color("f4b3bc")]
	for i in arms.size():
		k.tone = pinks[i]
		var r := (1.25 if i < 3 else 0.95) * s
		Nature.boulder(k, (arms[i] as Vector3) * s - Vector3(0, r * 0.7, 0), PackedVector2Array([Vector2(r * 0.8, 0), Vector2(r, r * 0.7), Vector2(r * 0.45, r * 1.4)]), 6, 0.7 * i)
	k.tone = Color("9cb25a")      # a few first leaves
	for a: Vector3 in [Vector3(-2.3, 3.5, 0.9), Vector3(2.3, 3.7, 0.9), Vector3(0.3, 2.9, 1.9)]:
		Nature.blade(k, a * s, (a + Vector3(0.3, 0.9, 0.2)) * s, 0.3 * s, 0.0)
