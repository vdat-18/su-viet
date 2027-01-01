extends RefCounted
## Limestone hills far behind the banks, as round and steep as around Hạ Long and Tràng Kênh.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(26.0, 17.0, 20.0)
const TRIS := 400
const VARIANTS := 2   # 0 = tall, 1 = low and wide


static func build(k: MeshKit, variant := 0) -> void:
	var w := 1.0 if variant == 0 else 1.25
	var h := 1.0 if variant == 0 else 0.6
	for b: Array in [[Vector3(0, 0, 0), 8.0, 17.0, "7d8f6a"], [Vector3(8, 0, 2), 5.5, 10.0, "8a9a70"], [Vector3(-8, 0, 1), 5.0, 12.0, "70845f"]]:
		k.tone = Color(b[3])
		var r: float = b[1] * w
		var t: float = b[2] * h
		k.lathe(PackedVector2Array([Vector2(r, -1.0), Vector2(r * 0.95, t * 0.35), Vector2(r * 0.7, t * 0.75), Vector2(r * 0.3, t)]), 8, b[0])
