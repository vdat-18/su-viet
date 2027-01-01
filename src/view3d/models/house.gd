extends RefCounted
## A thatched house on stilts on the bank.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(6.4, 5.2, 5.0)
const TRIS := 250
const VARIANTS := 1


static func build(k: MeshKit, _variant := 0) -> void:
	k.tone = Color("5a3d22")
	for x: float in [-2.2, 2.2]:
		for z: float in [-1.5, 1.5]:
			k.cylinder(0.14, 1.2, Vector3(x, -0.1, z), 5)
	k.tone = Color("a8763e")
	k.box(Vector3(5.0, 1.7, 3.6), Vector3(0, 1.95, 0))
	k.tone = Color("3b2416")
	k.box(Vector3(0.9, 1.3, 0.1), Vector3(0.6, 1.8, 1.83))
	k.tone = Color("c9a55a")
	k.loft([PackedVector3Array([Vector3(-3.2, 2.6, -2.5), Vector3(3.2, 2.6, -2.5), Vector3(3.2, 2.85, -2.5), Vector3(-3.2, 2.85, -2.5)]),
		PackedVector3Array([Vector3(-2.3, 5.0, -0.1), Vector3(2.3, 5.0, -0.1), Vector3(2.3, 5.2, -0.1), Vector3(-2.3, 5.2, -0.1)]),
		PackedVector3Array([Vector3(-2.3, 5.0, 0.1), Vector3(2.3, 5.0, 0.1), Vector3(2.3, 5.2, 0.1), Vector3(-2.3, 5.2, 0.1)]),
		PackedVector3Array([Vector3(-3.2, 2.6, 2.5), Vector3(3.2, 2.6, 2.5), Vector3(3.2, 2.85, 2.5), Vector3(-3.2, 2.85, 2.5)])])
