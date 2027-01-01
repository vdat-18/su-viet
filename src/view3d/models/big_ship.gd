extends RefCounted
## The great war ship of the Southern Han: high sides, a fighting deck, a cabin and a ribbed sail. It sits deep, so the
## stakes stop it first. Variant 1 is the flagship: longer, red and gold, with the drum and the great banner.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Soldier := preload("res://src/view3d/models/soldier_han.gd")
const Officer := preload("res://src/view3d/models/officer_han.gd")
const Boat := preload("res://src/view3d/models/light_boat.gd")
const Drum := preload("res://src/view3d/models/drum_flag.gd")
const SIZE := Vector3(5.2, 11.5, 15.5)
const SIZE_FLAG := Vector3(7.0, 15.0, 22.0)
const TRIS := 9000   # with its crew
const VARIANTS := 2     # 0 = war ship, 1 = flagship
const CREW := 1.45
const BOSS_AT := Vector3(0.0, 4.25, 6.4)   # flagship: where the commander (boss.gd) stands


static func build(k: MeshKit, variant := 0) -> void:
	var f := variant == 1
	var s := Transform3D(Basis.from_scale(Vector3(1.3, 1.2, 1.42)), Vector3.ZERO) if f else Transform3D()
	var was := k.xf
	k.xf = was * s
	k.tone = Color("6b2a1c") if f else Color("5a3a2a")
	k.hull([[-7.7, 1.0, 3.0, 0.5, 1.3], [-6.0, 1.9, 2.3, 1.0, -0.2], [-2.0, 2.5, 1.9, 1.7, -0.9], [3.0, 2.5, 2.0, 1.7, -0.9], [6.4, 2.2, 2.6, 1.3, -0.3], [7.7, 1.8, 3.3, 1.0, 0.9]], 0.55)
	k.tone = Color("d9a12b") if f else Color("8e1f17")
	for side: float in [-1.0, 1.0]:
		k.beam(Vector3(2.35 * side, 2.15, -3.6), Vector3(2.55 * side, 2.15, 4.8), 0.2, 0.5)
		k.tone = Color("b8321f") if f else Color("d9a12b")
		for i in 5:
			k.box(Vector3(0.14, 0.8, 0.7), Vector3(2.62 * side, 2.35, -2.8 + 1.7 * i), 0.05)
		k.tone = Color("d9a12b") if f else Color("8e1f17")
	k.tone = Color("b8321f")
	k.box(Vector3(2.0, 0.9, 0.3), Vector3(0, 2.7, -7.6), 0.1)
	k.tone = Color("8a5a2e")   # cabin
	k.box(Vector3(3.2, 1.7, 3.0), Vector3(0, 2.6, 4.7), 0.08)
	k.tone = Color("3b2416") if not f else Color("8a2416")
	k.loft([_roof(2.9, 1.9, 3.45), _roof(6.5, 1.9, 3.45)])
	k.tone = Color("6b4426")   # mast and ribbed sail
	k.cylinder(0.2, 8.6, Vector3(0, 1.4, -0.9), 6, 0.1)
	k.part(MeshKit.P_SAIL)
	k.tone = Color("c8452c") if f else Color("cda25c")
	k.cloth(Vector3(-2.7, 9.6, -1.25), Vector3(5.4, 0, 0), Vector3(0.0, -5.6, 0), 3, 5, func(u: float, v: float) -> float: return sin(u * PI) * 0.9 + sin(v * PI) * 0.35, 0.08)
	k.part(MeshKit.P_BODY)
	k.tone = Color("6b4426")
	for i in 4:
		k.beam(Vector3(-2.75, 9.5 - 1.8 * i, -1.1), Vector3(2.75, 9.5 - 1.8 * i, -1.1), 0.12, 0.12)
	for i in 4:
		for side: float in [-1.0, 1.0]:
			Boat.oar(k, Vector3(2.45 * side, 1.5, -2.6 + 1.9 * i), side, 2.7, 0.08 * i)
	k.xf = was
	var up := 1.2 if f else 1.0
	var far := 1.42 if f else 1.0
	for p: Array in [[-1.0, -4.6, 2, 0], [1.0, -4.6, 2, 0], [-1.5, -2.2, 1, 1], [1.5, -2.2, 1, 7], [-1.5, 1.6, 3, 2], [1.5, 1.6, 1, 6]]:
		k.place(Soldier.build.bind(int(p[2])), Vector3(p[0] * (1.3 if f else 1.0), 1.4 * up, p[1] * far), CREW, int(p[3]), 0.13 * int(p[3]))
	if f:
		k.place(Drum.build.bind(0), Vector3(0, 1.7, -7.2), 1.2)
		k.place(Drum.build.bind(1), Vector3(-2.4, 3.6, 9.4), 1.35)
	else:
		k.place(Officer.build.bind(0), Vector3(0, 1.45, 0.6), CREW)


static func _roof(z: float, w: float, y: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(-w, y, z), Vector3(w, y, z), Vector3(w * 0.9, y + 0.25, z), Vector3(0, y + 0.95, z), Vector3(-w * 0.9, y + 0.25, z)])
