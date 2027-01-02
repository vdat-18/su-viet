extends RefCounted
## Something to hide in, 2.6 m wide: a clump of reeds with plumes, tall grass, or low sedge of a marsh. The tips sway.
## y = 0 is the ground; the stems go on 0.4 m below it, for shallow water. All plain observation of today's plants.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(2.6, 3.2, 2.6)
const TRIS := 60
const VARIANTS := 3   # 0 = reeds with plumes, 1 = tall grass, 2 = marsh sedge


static func build(k: MeshKit, variant := 0) -> void:
	k.part(MeshKit.P_SAIL)
	k.made = MeshKit.M_BLADE
	k.line = 0.6
	var many: int = [9, 15, 13][variant]
	var tones: Array = [[Color("8fa04c"), Color("6f8040"), Color("b0a557")], [Color("9aa84a"), Color("7a8f3e"), Color("c2b45c")], [Color("5f7a3c"), Color("4f6a3a"), Color("84924a")]][variant]
	for i in many:
		var a := i * 2.4 + variant
		var r := sqrt((i + 0.4) / many)
		var out := Vector3(cos(a), 0, sin(a))
		var foot: Vector3 = out * r * [0.95, 1.05, 0.95][variant] + Vector3(0, -0.4, 0)
		var h: float = [2.5, 1.9, 1.15][variant] * (1.0 - 0.22 * r + 0.14 * sin(i * 1.7))
		var tip: Vector3 = out * r * [1.45, 1.5, 1.55][variant] + Vector3(0, h, 0)
		k.tone = tones[i % 3]
		Nature.blade(k, foot, tip, [0.46, 0.44, 0.38][variant], 0.13 * h)
		if variant == 0 and i % 3 == 0:
			k.tone = Color("f1e4bc")
			Nature.spindle(k, tip + Vector3(0, -0.5, 0) - out * 0.06, tip + Vector3(0, 0.75, 0) + out * 0.3, 0.46, 0.13 * h)
	k.made = MeshKit.M_PLAIN
	k.part(MeshKit.P_BODY)
