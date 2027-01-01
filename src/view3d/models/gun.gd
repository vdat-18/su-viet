extends RefCounted
## Great weapons that stand on the ground. ROUGH: blocks of the right size (docs/ui/19-3d-moi-tran.md, 11.1, group M5). Metres of the scene, not of life.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(9, 8, 9)
const TRIS := 500
const VARIANTS := 4   # 0 great crossbow, 1 bronze gun of the Ho on a wooden rest, 2 shore cannon, 3 pulled stone thrower
const ROUGH := [[Vector3(9, 4.5, 9), "8a5a2e"], [Vector3(1.8, 2.2, 3.6), "8a6a3a"], [Vector3(2, 1.9, 3.4), "3a3a3a"], [Vector3(5, 8, 6), "8a5a30"]]


static func build(k: MeshKit, variant := 0) -> void:
	var r: Array = ROUGH[variant]
	k.tone = Color(r[1])
	k.box(r[0], Vector3(0, r[0].y * 0.5, 0), 0.2)
