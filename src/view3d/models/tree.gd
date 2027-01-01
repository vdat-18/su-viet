extends RefCounted
## Trees of the banks and the villages.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(5.0, 7.5, 5.0)
const TRIS := 350
const VARIANTS := 3   # 0 = broad crown, 1 = areca palm, 2 = bamboo clump


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			k.tone = Color("6b4a2c")
			k.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.2, 1.6, 0), Vector3(-0.1, 3.4, 0.1)]), 0.42, 0.2, 5)
			for b: Array in [[Vector3(0, 4.6, 0), 2.2, "4f7a3a"], [Vector3(1.3, 3.8, 0.7), 1.5, "44703a"], [Vector3(-1.4, 4.0, -0.4), 1.5, "5d8a40"]]:
				k.tone = Color(b[2])
				k.ball(b[1], b[0], 7, 4, 0.8)
		1:
			k.tone = Color("8a7350")
			k.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.15, 3.0, 0), Vector3(0.0, 6.4, 0)]), 0.24, 0.14, 5)
			k.part(MeshKit.P_SAIL)
			for i in 7:
				var d := Vector3(cos(TAU * i / 7.0), 0, sin(TAU * i / 7.0))
				k.tone = Color("4f7a3a") if i % 2 == 0 else Color("5d8a40")
				k.beam(Vector3(0, 6.4, 0), d * 1.3 + Vector3(0, 7.1, 0), 0.45, 0.08)
				k.beam(d * 1.3 + Vector3(0, 7.1, 0), d * 2.4 + Vector3(0, 6.1, 0), 0.4, 0.08)
			k.part(MeshKit.P_BODY)
		2:
			for i in 7:
				var a := i * 2.4
				var foot := Vector3(cos(a), 0, sin(a)) * (0.3 + 0.1 * i)
				k.tone = Color("7f9440") if i % 2 == 0 else Color("6b8238")
				k.tube(PackedVector3Array([foot, foot * 1.5 + Vector3(0, 3.4, 0), foot * 3.2 + Vector3(0, 6.2, 0)]), 0.13, 0.05, 4)
				k.tone = Color("5d8a40")
				k.ball(0.9, foot * 2.8 + Vector3(0, 5.4, 0), 5, 3, 0.9)
