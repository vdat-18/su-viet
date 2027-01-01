extends RefCounted
## The boards of Ngọc Hồi, 1789: planks joined into one shield that ten men carry before the others, goes towards -Z.
## Sure: boards against arrows and shot, men in red headcloths behind them (Liệt truyện; Qing reports). "Covered with wet
## straw" is how it is told; the straw is drawn. Inferred: the size (6 x 2.5 m), the crossbars. The men walk with action 1.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Man := preload("res://src/view3d/models/soldier_dai.gd")
const SIZE := Vector3(16.0, 6.5, 8.0)
const TRIS := 3600          # with its seven men
const VARIANTS := 1
const MAN := 2.5


static func build(k: MeshKit, _variant := 0) -> void:
	for i in 7:
		var row := 0 if i < 4 else 1
		var x := -5.1 + 3.4 * i if row == 0 else -3.4 + 3.4 * (i - 4)
		k.place(Man.build.bind(9 if row == 0 else 9), Vector3(x, 0, 0.3 + 2.9 * row), MAN, 0, fposmod(i * 0.37, 1.0))
	k.part(MeshKit.P_BODY)
	var foot := Vector3(0, 0.9, -2.9)     # leans back towards them
	var up := Vector3(0, 0.97, 0.24)
	for i in 8:
		k.tone = Color("9a6b3c") if i % 2 == 0 else Color("85582f")
		var x := -6.3 + 1.8 * i
		k.beam(foot + Vector3(x, 0, 0), foot + Vector3(x, 0, 0) + up * (4.5 + 0.25 * (i % 3)), 1.74, 0.34, Vector3.FORWARD)
	k.tone = Color("4a2f1c")
	for h: float in [1.1, 3.4]:
		k.beam(foot + up * h + Vector3(-7.3, 0, 0.35), foot + up * h + Vector3(7.3, 0, 0.35), 0.3, 0.3)
	# straw on the outer side, in three courses
	for j in 3:
		for i in 6:
			k.tone = [Color("d7b25a"), Color("c7963f"), Color("b98a3c")][(i + j) % 3]
			var at := foot + up * (0.5 + 1.35 * j) + Vector3(-5.9 + 2.36 * i + 0.3 * (j % 2), 0, -0.4)
			k.beam(at, at + up * 1.5 + Vector3(0, 0, 0.1), 2.1, 0.22, Vector3.FORWARD)
	# and hanging over the upper edge, the part one sees from behind
	for i in 11:
		k.tone = [Color("e6c46a"), Color("cfa048"), Color("dab457")][i % 3]
		var top := foot + up * (4.95 + 0.12 * (i % 2)) + Vector3(-6.5 + 1.3 * i, 0, -0.25)
		k.beam(top, top + Vector3(0.1 * (i % 3 - 1), -1.0 - 0.3 * (i % 3), 0.95), 1.24, 0.3, Vector3.UP)
