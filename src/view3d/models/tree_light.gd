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
			k.tone = Color("6b4a2c")
			k.tube(PackedVector3Array([Vector3(0.25, -0.3, 0), Vector3(0, 3.2, 0)]), 0.42, 0.26, 4)
			k.made = MeshKit.M_LEAF
			k.soft = 1.0
			k.part(MeshKit.P_SAIL)
			for q: Array in [[Vector3(0.1, 4.4, -0.2), 2.05, 7, 3, Color("55813a")], [Vector3(-1.25, 3.5, 0.7), 1.35, 6, 3, Color("6b9440")],
					[Vector3(1.35, 3.4, 0.8), 1.3, 6, 3, Color("4c7639")], [Vector3(-0.35, 5.5, 0.2), 1.25, 6, 3, Color("7da148")]]:
				k.tone = q[4]
				_puff(k, q[0], q[1], q[2], q[3])
			k.part(MeshKit.P_BODY)
		1:
			for i in 7:   # bamboo: the stems lean out of the clump and bow at the tip under their feathers
				var a := i * 2.4 + 0.5
				var out := Vector3(cos(a), 0, sin(a))
				var tall := 7.2 - 0.36 * i
				k.made = MeshKit.M_PLAIN
				k.soft = 0.0
				k.tone = Color("c9c266") if i % 2 == 0 else Color("93a04a")
				Nature.blade(k, out * 0.35, out * 1.25 + Vector3(0, tall * 0.9, 0), 0.34, 0.0)
				k.made = MeshKit.M_LEAF
				k.soft = 0.8
				k.part(MeshKit.P_SAIL)
				k.tone = [Color("86a848"), Color("557f38"), Color("9fb955")][i % 3]
				Nature.spindle(k, out * 0.65 + Vector3(0, tall * 0.42, 0), out * 2.5 + Vector3(0, tall * 0.86, 0), 1.5, 0.16, 0.62)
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


## A round head of leaves, a little flat below.
static func _puff(k: MeshKit, at: Vector3, r: float, sides: int, bands: int) -> void:
	k.ball(r, at, sides, bands, 0.86)
