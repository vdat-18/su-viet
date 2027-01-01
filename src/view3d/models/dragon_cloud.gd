extends RefCounted
## A cloud in the shape of a golden dragon, for the LEGEND of 1010 (ep14) and nothing else: always with its label, faint, and
## gone after a few seconds. 0 head, 1 a piece of the body, 2 the tip of the tail; the connector strings them on a wave.
## After the carved dragons of the Ly (a slender body in many even bends, a flame on the nose, a mane that streams back, no
## stag's horns): sure for the style of the carvings, invented as a cloud.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(3.0, 3.4, 5.6)
const TRIS := 300
const VARIANTS := 3
const GOLD := Color("f2cf6a")
const PALE := Color("fbeec0")


static func build(k: MeshKit, variant := 0) -> void:
	k.line = 0.5
	match variant:
		0:
			k.tone = GOLD
			k.ball(1.05, Vector3(0, 0, 0), 7, 4, 0.85)
			k.beam(Vector3(0, -0.1, -0.5), Vector3(0, 0.05, -2.3), 1.1, 0.6)
			k.tone = Color("e0a93c")
			k.beam(Vector3(0, -0.55, -0.4), Vector3(0, -0.75, -1.9), 0.9, 0.3)
			k.tone = Color("e2713a")      # the flame on the nose
			k.tube(PackedVector3Array([Vector3(0, 0.3, -2.1), Vector3(0, 1.1, -2.2), Vector3(0, 1.9, -1.6)]), 0.34, 0.04, 5)
			k.tone = PALE                 # the mane
			for s: float in [-1.0, 1.0]:
				k.tube(PackedVector3Array([Vector3(0.6 * s, 0.4, 0.3), Vector3(1.1 * s, 0.9, 1.6), Vector3(0.9 * s, 0.6, 3.2)]), 0.42, 0.05, 5)
				k.tube(PackedVector3Array([Vector3(0.4 * s, -0.3, 0.5), Vector3(1.0 * s, -0.5, 1.8), Vector3(0.7 * s, 0.0, 2.9)]), 0.36, 0.05, 5)
			k.tube(PackedVector3Array([Vector3(0, 0.8, 0.2), Vector3(0, 1.6, 1.5), Vector3(0, 1.2, 3.1)]), 0.45, 0.05, 5)
			k.line = 0.0
			k.tone = Color("3b2416")
			for s: float in [-1.0, 1.0]:
				k.ball(0.17, Vector3(0.62 * s, 0.42, -0.72), 5, 3)
		1:
			k.tone = GOLD
			k.ball(1.0, Vector3.ZERO, 7, 4, 0.9)
			k.tone = PALE
			k.ball(0.62, Vector3(0.5, -0.5, 0.3), 6, 3, 0.8)
			k.tone = Color("e0a93c")
			k.cone(0.3, 0.75, Vector3(0, 0.7, 0), 4)
		_:
			k.tone = PALE
			k.tube(PackedVector3Array([Vector3(0, 0, -0.6), Vector3(0, 0.3, 1.0), Vector3(0, 1.2, 2.4)]), 0.6, 0.05, 6)
