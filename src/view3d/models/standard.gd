extends RefCounted
## The standard of the place one guards (the 2D "hold this"): a tall bamboo mast with three stays on a floor of split logs,
## a swallowtail of plain cloth, no letters, no emblem. Here the cloth has its own colour, so that wood and stones keep
## theirs (flag/4 takes the tint of the scene all over). 0 indigo (08), 1 madder red (04, 07), 2 ochre, 3 green, 4 red-brown (02),
## 5 brown of an enemy camp. Inferred: every shape and dye; indigo, madder and clay brown are the old dyes of the country.
## Cloth flies to +X: seen from the south it lies flat to the eye. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(5.6, 10.6, 4.6)
const TRIS := 420
const VARIANTS := 6
const CLOTH := [Color("33508c"), Color("cf3d2a"), Color("dda133"), Color("4c8446"), Color("a9482c"), Color("6b5138")]
const WOOD := Color("7a5230")
const BAMBOO := Color("b99f56")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	k.tone = WOOD
	for i in 5:   # the floor: logs side by side, their ends uneven
		var x := -1.6 + 0.8 * i
		var z := 1.9 - 0.28 * absf(i - 2.0)
		k.beam(Vector3(x, 0.22, -z), Vector3(x, 0.22, z + 0.12 * (i % 2)), 0.74, 0.44)
	k.tone = WOOD.darkened(0.3)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(-2.15, 0.5, 1.15 * s), Vector3(2.15, 0.5, 1.15 * s), 0.3, 0.2)
	for i in 3:   # stays
		var a := TAU * i / 3.0 + PI * 0.5
		k.beam(Vector3(cos(a) * 1.65, 0.5, sin(a) * 1.65), Vector3(0, 3.5, 0), 0.24, 0.24)
	k.tone = Color("e6d2a5")   # lashing
	k.cylinder(0.36, 0.5, Vector3(0, 3.1, 0), 6)
	k.tone = BAMBOO
	k.tube(PackedVector3Array([Vector3(0, 0.3, 0), Vector3(0, 5.4, 0), Vector3(0, 10.4, 0)]), 0.24, 0.15, 6)
	for y: float in [1.7, 4.6, 6.2]:
		k.cylinder(0.28, 0.14, Vector3(0, y, 0), 6)
	k.tone = Color("d9a12b")
	k.cone(0.26, 0.6, Vector3(0, 10.35, 0), 5)
	for i in 4:
		var a := TAU * i / 4.0 + 0.7
		h.rock(Vector3(cos(a) * 2.35, 0.2, sin(a) * 2.1), Vector3(0.46, 0.32, 0.4), Color("a39c8a"), 40 + i, 5, 3)
	var tone: Color = CLOTH[clampi(variant, 0, CLOTH.size() - 1)]
	k.part(MeshKit.P_FLAG)
	var tail := [Vector2(0, 0), Vector2(0.36, -0.01), Vector2(0.7, -0.05), Vector2(1, -0.1), Vector2(0.72, -0.5), Vector2(1, -0.95), Vector2(0.68, -0.97), Vector2(0.34, -0.99), Vector2(0, -1)]
	h.cut(PackedVector2Array(tail), Vector3(0.16, 10.0, 0), Vector3(4.9, 0, 0), Vector3(0, 2.9, 0), 0.09, tone, 1.2)
	for s: float in [-1.0, 1.0]:   # a hem along the mast
		h.stroke(PackedVector3Array([Vector3(0.42, 10.0, 0.045 * s), Vector3(0.42, 7.1, 0.045 * s)]), PackedVector3Array([Vector3(0, 0, s)]), 0.5, 0.5, tone.lightened(0.45), 0.03)
	k.part(MeshKit.P_BODY)
