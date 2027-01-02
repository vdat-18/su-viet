extends RefCounted
## Something to hide in, 2.6 m wide: a clump of reeds with plumes, tall grass, or low sedge of a marsh. The tips sway.
## y = 0 is the ground; the stems go on 0.4 m below it, for shallow water. All plain observation of today's plants.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(2.6, 3.2, 2.6)
const TRIS := 90
const VARIANTS := 3   # 0 = reeds with plumes, 1 = tall grass, 2 = marsh sedge


static func build(k: MeshKit, variant := 0) -> void:
	k.part(MeshKit.P_SAIL)
	k.line = 0.0
	var many: int = [9, 9, 10][variant]
	var tones: Array = [[Color("9cae52"), Color("7b9246"), Color("b9b05c")], [Color("b2c258"), Color("8fa84a"), Color("d6c96a")], [Color("6b8c42"), Color("587a3e"), Color("90a44e")]][variant]
	for i in many:
		var a := i * 2.4 + variant
		var r := sqrt((i + 0.4) / many)
		var out := Vector3(cos(a), 0, sin(a))
		var foot: Vector3 = out * r * [0.8, 0.9, 0.9][variant] + Vector3(0, -0.4, 0)
		var h: float = [2.5, 1.8, 1.1][variant] * (1.0 - 0.25 * r + 0.14 * sin(i * 1.7))
		var tip: Vector3 = out * (0.25 + r * [1.25, 1.3, 1.4][variant]) + Vector3(0, h, 0)
		Nature.bent(k, foot, tip, [0.34, 0.34, 0.30][variant], 0.13 * h, tones[i % 3])
		if variant == 0 and i % 3 == 0:   # the white plume of "lau"
			Nature.lau(k, tip, out, 0.44, 0.13 * h)
	k.line = 1.0
	k.part(MeshKit.P_BODY)
