extends RefCounted
## White egrets of the mud banks: the one thing here that flies.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(3.0, 0.4, 2.7)
const TRIS := 90
const VARIANTS := 1   # in flight: the cloth movement of toon.gdshader beats its wings


static func build(k: MeshKit, _variant := 0) -> void:
	var white := Color("fbf3dd")
	k.line = 0.6
	k.tone = white
	k.lathe(PackedVector2Array([Vector2(0.03, -0.8), Vector2(0.2, -0.1), Vector2(0.16, 0.4), Vector2(0.05, 0.95)]), 4, Vector3.ZERO, Basis(Vector3.RIGHT, -PI * 0.5))
	k.tone = Color("d9a12b")
	k.beam(Vector3(0, 0, -0.9), Vector3(0, -0.02, -1.35), 0.09, 0.09)
	k.tone = Color("3b2416")
	k.beam(Vector3(0, 0, 0.75), Vector3(0, 0.0, 1.35), 0.08, 0.06)
	k.part(MeshKit.P_FLAG)
	for s: float in [-1.0, 1.0]:
		k.tone = white
		var p := PackedVector3Array([Vector3(0.1 * s, 0.1, -0.35), Vector3(0.75 * s, 0.16, -0.5), Vector3(1.5 * s, 0.1, 0.1), Vector3(0.7 * s, 0.12, 0.3), Vector3(0.1 * s, 0.1, 0.35)])
		var all := PackedVector3Array()
		var sway := PackedFloat32Array()
		for y: float in [0.03, -0.03]:
			for q: Vector3 in p:
				all.append(q + Vector3(0, y, 0))
				sway.append(absf(q.x) * 2.8)
		var t := PackedInt32Array([0, 1, 4, 1, 3, 4, 1, 2, 3, 5, 9, 6, 6, 9, 8, 6, 8, 7])
		for i in 5:
			var j := (i + 1) % 5
			t.append_array([i, 5 + j, j, i, 5 + i, 5 + j])
		MeshKit._outward(all, t)
		k.solid(all, t, sway)
	k.part(MeshKit.P_BODY)
