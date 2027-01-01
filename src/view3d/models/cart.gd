extends RefCounted
## What carries the rice. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(4, 3.2, 7.4)
const TRIS := 400
const VARIANTS := 3   # 0 ox cart, 1 rice raft, 2 pack bicycle
const ROUGH := [[Vector3(3.4, 3.2, 7.4), "8a5a30"], [Vector3(4, 2.2, 6), "a8a04a"], [Vector3(1.9, 2.3, 3.6), "56633f"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
