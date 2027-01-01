extends RefCounted
## Trees for whole woods (up to 215 on a map): no ink line, so each is drawn once and not twice. A dark plate under the
## crown, a little wider than it, takes the place of the line when seen from above. Same size as tree.gd.
## Sure: nothing. Inferred: broad-leaved woods and thorny bamboo. The bare trunks are for Dien Bien Phu and the storms.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(5.0, 7.0, 5.0)
const TRIS := 120
const VARIANTS := 3   # 0 = broad-leaved, 1 = bamboo, 2 = bare trunk
const SHADE := Color("25361f")


static func build(k: MeshKit, variant := 0) -> void:
	k.line = 0.0
	match variant:
		0:
			k.tone = Color("5e3d17")
			k.tube(PackedVector3Array([Vector3(0.15, -0.3, 0), Vector3(0, 3.0, 0)]), 0.42, 0.28, 3)
			_plate(k, Vector3(0, 2.75, 0.05), 2.62, 7, 0.3)
			k.tone = Color("47703a")
			Nature.boulder(k, Vector3(0, 2.8, 0), PackedVector2Array([Vector2(2.4, 0), Vector2(2.3, 1.6), Vector2(1.1, 3.0)]), 7, 0.3)
			k.tone = Color("7f9a48")
			Nature.boulder(k, Vector3(-0.35, 2.8, 0.25), PackedVector2Array([Vector2(1.6, 2.35), Vector2(0.85, 3.2)]), 5, 1.3)
			k.tone = Color("587f3c")
			Nature.boulder(k, Vector3(1.35, 2.5, 1.0), PackedVector2Array([Vector2(1.25, 0), Vector2(0.75, 1.7)]), 5, 2.0)
		1:
			_plate(k, Vector3(0, 0.05, 0), 1.25, 6, 0.0)
			for i in 6:
				var a := i * 2.4 + 0.5
				var out := Vector3(cos(a), 0, sin(a))
				var tall := 6.6 - 0.4 * i
				var top := out * (1.0 + 0.12 * i) + Vector3(0, tall, 0)
				k.tone = Color("c2b45c") if i % 2 == 0 else Color("94984a")
				Nature.blade(k, out * 0.45, top + Vector3(0, 0.3, 0), 0.5, 0.0)
				k.tone = [Color("7fa048"), Color("527a36"), Color("93ad55")][i % 3]   # one long plume of leaves, hanging out at its tip
				Nature.spindle(k, out * 0.75 + Vector3(0, tall * 0.42, 0), top + out * 0.9 + Vector3(0, 0.25, 0), 1.5, 0.0, 0.62)
				if i < 3:
					k.tone = Color("a5ba62")
					Nature.spindle(k, top + Vector3(0, 0.5, 0), top + out * 1.9 - Vector3(0, 1.3, 0), 0.95, 0.0, 0.45)
		2:
			k.tone = Color("6a5644")
			k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0.18, 2.6, 0), Vector3(-0.1, 5.2, 0.1)]), 0.42, 0.2, 5)
			k.tone = Color("c9a472")   # where the top was torn off
			Nature.blade(k, Vector3(-0.1, 5.1, 0.1), Vector3(0.25, 6.4, 0.1), 0.42, 0.0)
			k.tone = Color("54463a")
			for b: Array in [[Vector3(0.16, 2.9, 0), Vector3(1.9, 4.6, 0.5)], [Vector3(0.05, 3.7, 0), Vector3(-1.6, 5.3, -0.3)], [Vector3(-0.03, 4.4, 0), Vector3(0.9, 5.7, -0.8)], [Vector3(0.1, 2.0, 0), Vector3(-0.9, 2.8, 0.7)]]:
				k.tube(PackedVector3Array(b), 0.16, 0.05, 3)


static func _plate(k: MeshKit, at: Vector3, r: float, sides: int, salt: float) -> void:
	k.tone = SHADE
	Nature.boulder(k, at, PackedVector2Array([Vector2(r * 1.06, 0.0), Vector2(r, 0.12)]), sides, salt)
