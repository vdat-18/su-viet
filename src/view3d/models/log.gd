extends RefCounted
## Things that bar the road: 0 three felled logs, 1 a heap of fallen stones; and 2 a sign post with an empty board: the words
## are written by labels.gd, never on the model. The logs lie along X. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(6.4, 3.2, 3.6)
const TRIS := 150
const VARIANTS := 3


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	match variant:
		0:
			var cut_ := Color("dcb273")
			h.trunk(Vector3(-3.1, 0.52, 0.62), Vector3(2.9, 0.56, 0.5), 0.55, 0.5, Color("6b4524"), cut_, 7)
			h.trunk(Vector3(3.1, 0.5, -0.55), Vector3(-2.7, 0.5, -0.66), 0.54, 0.46, Color("7d5630"), cut_, 7)
			h.trunk(Vector3(-2.7, 1.4, 0.12), Vector3(2.9, 1.34, -0.14), 0.5, 0.42, Color("8a5a30"), cut_, 7)
			k.tone = Color("5e3d17")   # stubs of branches
			k.tube(PackedVector3Array([Vector3(-1.2, 1.6, 0.1), Vector3(-1.6, 2.35, 0.3)]), 0.17, 0.11, 4)
			k.tube(PackedVector3Array([Vector3(1.5, 0.8, 0.8), Vector3(1.9, 1.2, 1.5)]), 0.15, 0.1, 4)
		1:
			var i := 0
			for p: Array in [[-1.2, 0.7, 0.2, 1.2], [1.1, 0.62, 0.35, 1.05], [0.1, 1.45, 0.1, 0.95], [0.2, 0.45, -1.1, 0.75], [2.2, 0.35, -0.35, 0.6], [-2.2, 0.32, -0.6, 0.55]]:
				h.rock(Vector3(p[0], p[1], p[2]), Vector3(1.0, 0.82, 0.92) * float(p[3]), [Color("8f8e86"), Color("a49c8c"), Color("77756d")][i % 3], 90 + i, 6, 3, 0.17)
				i += 1
		_:
			k.tone = Color("5e3d17")
			k.beam(Vector3(0, 0, 0.1), Vector3(0, 3.1, 0.1), 0.24, 0.24, Vector3.BACK)
			k.tone = Color("c08a4a")
			k.box(Vector3(2.5, 1.15, 0.16), Vector3(0, 2.35, -0.08))
			k.tone = Color("8a5a30")
			for y: float in [1.72, 2.98]:
				k.box(Vector3(2.75, 0.17, 0.24), Vector3(0, y, -0.08))
			for s: float in [-1.0, 1.0]:
				h.rock(Vector3(0.32 * s, 0.14, 0.0), Vector3(0.34, 0.26, 0.34), Color("8d8577"), 97 + int(s), 5, 3)
