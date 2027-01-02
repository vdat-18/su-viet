extends RefCounted
## Goods on the ground: 0 sacks of rice, 1 jars and baskets, 2 fragrant wood and tusks (trade goods of Champa and Oc Eo;
## ivory is shown as history, nobody hunts here), 3 a market stall, 4 a wall of sand bags (1954 and floods). No writing, no
## price boards. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(3.6, 3.6, 2.8)
const TRIS := 190
const VARIANTS := 5
const SACK := Color("e2c488")
const CLAY := Color("a4572f")
const WOOD := Color("8a5a30")
const DARK := Color("4a2f1c")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0:
			for p: Array in [[Vector3(-0.68, 0.42, 0.3), 0.25, SACK], [Vector3(0.7, 0.42, 0.35), -0.2, Color("c9a262")], [Vector3(0.0, 0.42, -0.65), 1.45, Color("d6b473")], [Vector3(0.02, 1.13, 0.1), 0.8, SACK]]:
				h.sack(p[0], Vector3(0.5, 0.38, 0.82), p[2], p[1])
			k.tone = Color("c7963f")   # one stands open, full of grain
			k.lathe(PackedVector2Array([Vector2(0.42, 0), Vector2(0.5, 0.5), Vector2(0.38, 0.85)]), 6, Vector3(1.45, 0, -0.75))
		1:
			k.soft = 0.5
			k.tone = CLAY
			k.lathe(PackedVector2Array([Vector2(0.34, 0), Vector2(0.66, 0.6), Vector2(0.58, 1.05), Vector2(0.32, 1.3), Vector2(0.42, 1.5)]), 6, Vector3(-0.65, 0, 0.1))
			k.tone = Color("6b3a24")
			k.lathe(PackedVector2Array([Vector2(0.26, 0), Vector2(0.48, 0.42), Vector2(0.26, 0.86), Vector2(0.32, 0.98)]), 6, Vector3(0.25, 0, -0.65))
			k.tone = Color("c7963f")
			k.lathe(PackedVector2Array([Vector2(0.44, 0), Vector2(0.64, 0.55)]), 7, Vector3(0.75, 0, 0.4))
			k.tone = Color("7f9a45")   # fruit in the basket
			k.lathe(PackedVector2Array([Vector2(0.56, 0.5), Vector2(0.3, 0.8)]), 6, Vector3(0.75, 0, 0.4))
			k.soft = 0.0
		2:
			var i := 0
			for p: Array in [[-0.7, 0.28], [-0.1, 0.28], [0.5, 0.28], [-0.4, 0.78], [0.2, 0.78]]:
				h.trunk(Vector3(p[0], p[1], 1.25 - 0.14 * i), Vector3(p[0], p[1], -1.2 + 0.1 * i), 0.29, 0.26, Color("6b4524") if i % 2 == 0 else Color("7d5230"), Color("d39a5c"), 5)
				i += 1
			k.tone = Color("f3ead0")
			for s: float in [0.0, 1.0]:
				k.tube(PackedVector3Array([Vector3(1.0 + 0.3 * s, 0.14, 1.0), Vector3(1.35 + 0.25 * s, 0.2, 0.0), Vector3(1.0 + 0.3 * s, 0.75, -1.1)]), 0.17, 0.03, 4)
		3:
			k.tone = WOOD
			k.box(Vector3(2.9, 0.16, 1.5), Vector3(0, 0.95, 0))
			k.tone = DARK
			for x: float in [-1.35, 1.35]:
				k.beam(Vector3(x, 0, 0.68), Vector3(x, 3.1, 0.68), 0.13, 0.13, Vector3.BACK)
				k.beam(Vector3(x, 0, -0.68), Vector3(x, 2.6, -0.68), 0.13, 0.13, Vector3.BACK)
			k.tone = Color("d7b25a")   # a roof of palm leaf that leans forward
			k.made = MeshKit.M_STRAW
			for i in 4:
				k.tone = [Color("d7b25a"), Color("b98f42"), Color("e0c06c"), Color("c49c48")][i]
				k.beam(Vector3(-1.38 + 0.92 * i, 3.25, 1.05 + 0.14 * (i % 2)), Vector3(-1.38 + 0.92 * i, 2.55, -1.15 - 0.1 * (i % 3)), 0.95, 0.18)
			k.made = MeshKit.M_PLAIN
			for i in 3:
				h.blob(Vector3(-0.9 + 0.9 * i, 1.16, -0.1), Vector3(0.38, 0.28, 0.45), [Color("c8452a"), Color("e0a92e"), Color("5d8a42")][i], 5, 3)
		_:
			for p: Array in [[-1.05, 0.3, 0.0], [0.0, 0.3, 0.06], [1.05, 0.3, 0.0], [-0.52, 0.86, 0.0], [0.52, 0.86, 0.05]]:
				h.sack(Vector3(p[0], p[1], p[2]), Vector3(0.36, 0.28, 0.54), Color("c8a768") if p[1] < 0.5 else Color("b08a55"), PI * 0.5 + p[2])
