extends RefCounted
## Trees for whole woods (up to 215 on a map): no ink line, so each is drawn once and not twice; round light and dabs of
## leaves (MeshKit.M_LEAF) take its place. Same size as tree.gd.
## Sure: nothing. Inferred: broad-leaved woods and thorny bamboo. The bare trunks are for Dien Bien Phu and the storms.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(5.0, 7.0, 5.0)
const TRIS := 220
const VARIANTS := 3   # 0 = broad-leaved, 1 = bamboo, 2 = bare trunk


static func build(k: MeshKit, variant := 0) -> void:
	k.line = 0.0
	match variant:
		0:
			k.tone = Color("7a5636")
			var from := k._v.size()
			k.tube(PackedVector3Array([Vector3(0.25, -0.3, 0), Vector3(0, 3.2, 0)]), 0.42, 0.26, 4)
			Nature.wash(k, from, 0.0, 3.2, Color(1.05, 1.0, 1.0), Color(0.6, 0.62, 0.72))
			k.part(MeshKit.P_SAIL)
			for q: Array in [[Vector3(-1.1, 2.35, 0.6), 1.35, 1.8, 6, Color("4b793c")], [Vector3(1.15, 2.45, 0.55), 1.35, 1.8, 6, Color("42703c")], [Vector3(0.05, 2.5, -0.35), 2.05, 3.1, 7, Color("4a783d")],
					[Vector3(0.1, 3.0, 0.75), 1.35, 1.6, 6, Color("5b8a40")], [Vector3(-0.7, 3.75, 0.0), 1.3, 1.6, 6, Color("67963f")], [Vector3(0.45, 4.35, -0.1), 1.3, 1.65, 6, Color("76a248")]]:
				Nature.puff(k, q[0], q[1], q[2], q[4], q[1] * 7.0 + q[2], q[3])
			k.part(MeshKit.P_BODY)
		1:
			for i in 5:   # bamboo: the stems go up together and bow outwards under their leaves
				var a := i * 2.4 + 0.5
				var out := Vector3(cos(a), 0, sin(a))
				var tall := 6.9 - 0.42 * i
				var bow := out * (0.7 + 0.06 * i) + Vector3(0, tall * 0.88, 0)
				k.tone = Color("cfc663") if i % 2 == 0 else Color("9dab4e")
				Nature.blade(k, out * 0.25, bow, 0.3, 0.0)
				k.part(MeshKit.P_SAIL)
				var tone: Color = [Color("86b04a"), Color("5c9042"), Color("a0bd52")][i % 3]
				Nature.plume(k, PackedVector3Array([bow - out * 0.25 - Vector3(0, 1.1, 0), bow + out * 0.1 + Vector3(0, 0.15, 0), bow + out * 0.95 + Vector3(0, 0.1, 0), bow + out * 1.5 - Vector3(0, 0.9, 0)]), 1.65, tone)
				if i < 2:
					var b := out * 0.4 + Vector3(0, tall * (0.42 + 0.07 * (i % 3)), 0)
					var o2 := out.rotated(Vector3.UP, 0.9 if i % 2 else -0.9)
					Nature.plume(k, PackedVector3Array([b, b + o2 * 0.6 + Vector3(0, 0.55, 0), b + o2 * 1.25 + Vector3(0, 0.4, 0), b + o2 * 1.8 - Vector3(0, 0.4, 0)]), 1.45, tone * 0.84)
				k.part(MeshKit.P_BODY)
		2:
			k.made = MeshKit.M_PLAIN
			k.soft = 0.0
			k.tone = Color("6a5644")
			k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.18, 2.6, 0), Vector3(-0.1, 5.2, 0.1)]), 0.42, 0.2, 5)
			k.tone = Color("c9a472")   # where the top was torn off
			Nature.blade(k, Vector3(-0.1, 5.1, 0.1), Vector3(0.25, 6.4, 0.1), 0.42, 0.0)
			k.tone = Color("54463a")
			for b: Array in [[Vector3(0.16, 2.9, 0), Vector3(1.9, 4.6, 0.5)], [Vector3(0.05, 3.7, 0), Vector3(-1.6, 5.3, -0.3)], [Vector3(-0.03, 4.4, 0), Vector3(0.9, 5.7, -0.8)], [Vector3(0.1, 2.0, 0), Vector3(-0.9, 2.8, 0.7)]]:
				k.tube(PackedVector3Array(b), 0.16, 0.05, 3)

