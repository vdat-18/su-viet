extends RefCounted
## Mangrove of the river mouth, standing where the tide comes and goes: y = 0 is the mud.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const Tree_ := preload("res://src/view3d/models/tree.gd")
const SIZE := Vector3(4.6, 4.2, 4.0)
const TRIS := 430
const VARIANTS := 3   # 0 = on arched stilt roots (đước), 1 = reeds, 2 = forked trunk with breathing roots round it (bần)


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0:
			k.tone = Color("7a5236")
			for i in 7:
				var a := TAU * (i + 0.25) / 7.0
				var d := Vector3(cos(a), 0, sin(a) * 0.8)
				var far := 1.75 if i % 2 else 1.45
				k.tube(PackedVector3Array([d * far + Vector3(0, -0.7, 0), d * far * 0.72 + Vector3(0, 0.75, 0), Vector3(0, 1.75, 0)]), 0.13, 0.15, 3)
			Tree_.crown(k, Vector3(-1.15, 1.45, 0.35), 1.45, 1.35, Color("3f6b3a"), 0.4)
			Tree_.crown(k, Vector3(1.2, 1.6, 0.25), 1.35, 1.3, Color("38603a"), 1.3)
			Tree_.crown(k, Vector3(0.05, 1.95, -0.35), 1.65, 1.75, Color("47753a"), 2.1)
		1:
			k.part(MeshKit.P_SAIL)
			for i in 15:
				var a := i * 2.4
				var r := sqrt(i + 0.3) * 0.30
				var out := Vector3(cos(a), 0, sin(a))
				var h := 2.2 + 0.45 * sin(i * 1.7)
				var tip := out * (r * 1.35 + 0.2) + Vector3(0, h, 0)
				Nature.bent(k, out * r - Vector3(0, 0.5, 0), tip, 0.32, 0.12 * h, [Color("9cae52"), Color("7b9246"), Color("b9b05c")][i % 3])
				if i % 3 == 0:   # a plume
					k.line = 0.0
					Nature.lau(k, tip, out, 0.40, 0.12 * h)
			k.part(MeshKit.P_BODY)
			k.line = 1.0
		2:
			k.tone = Color("6b4a34")
			k.tube(PackedVector3Array([Vector3(0, -0.6, 0), Vector3(0.1, 1.1, 0)]), 0.34, 0.26, 5)
			k.tube(PackedVector3Array([Vector3(0.05, 0.8, 0), Vector3(-1.0, 2.2, 0.2)]), 0.2, 0.12, 4)
			k.tube(PackedVector3Array([Vector3(0.05, 0.8, 0), Vector3(1.0, 2.5, -0.1)]), 0.2, 0.12, 4)
			for i in 9:
				var a := i * 2.4
				k.cone(0.11, 0.95, Vector3(cos(a), 0, sin(a)) * (1.0 + 0.1 * i) + Vector3(0, -0.45, 0), 3)
			Tree_.crown(k, Vector3(-1.1, 1.9, 0.3), 1.35, 1.35, Color("56703f"), 4.0)
			Tree_.crown(k, Vector3(1.05, 2.3, -0.1), 1.6, 1.6, Color("4b6a3c"), 5.2)
