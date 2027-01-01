extends RefCounted
## The war drum on its stand, and the command banner. On the flagship and on the banks.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(2.0, 2.4, 1.6)         # variant 0; the banner is 1.9 x 6.2 x 0.4
const TRIS := 500
const VARIANTS := 3   # 0 = drum, 1 = Southern Han banner (dark red and gold), 2 = Ngô Quyền's banner (indigo and gold)


static func build(k: MeshKit, variant := 0) -> void:
	if variant == 0:
		k.tone = Color("a3281a")
		k.lathe(PackedVector2Array([Vector2(0.62, -0.7), Vector2(0.85, -0.3), Vector2(0.85, 0.3), Vector2(0.62, 0.7)]), 9, Vector3(0, 1.45, 0), Basis(Vector3.RIGHT, PI * 0.5))
		k.tone = Color("efdcb0")
		for s: float in [-1.0, 1.0]:
			k.lathe(PackedVector2Array([Vector2(0.56, -0.05), Vector2(0.56, 0.05)]), 9, Vector3(0, 1.45, 0.72 * s), Basis(Vector3.RIGHT, PI * 0.5))
		k.tone = Color("4a2f1c")
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(0.85 * s, 0, 0), Vector3(0.85 * s, 1.9, 0), 0.16, 0.16, Vector3.FORWARD)
		k.box(Vector3(2.0, 0.16, 0.9), Vector3(0, 0.08, 0))
		return
	k.tone = Color("4a2f1c")
	k.cylinder(0.09, 6.2, Vector3.ZERO, 5, 0.05)
	k.tone = Color("d9a12b")
	k.ball(0.16, Vector3(0, 6.25, 0), 5, 3, 1.4)
	k.part(MeshKit.P_FLAG)
	k.tone = Color("a3281a") if variant == 1 else Color("2b3a67")
	k.cloth(Vector3(0.05, 6.0, 0), Vector3(1.8, 0, 0), Vector3(0, -2.5, 0), 3, 2)
	k.line = 0.0
	k.tone = Color("d9a12b")
	k.cloth(Vector3(0.15, 5.0, 0.0), Vector3(1.6, 0, 0), Vector3(0, -0.5, 0), 3, 1, func(_u: float, _v: float) -> float: return 0.0, 0.9)
	k.line = 1.0
	k.part(MeshKit.P_BODY)
