extends RefCounted
## The war drum on its stand, and the command banner. On the flagship and on the banks. No writing on any of them.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(2.0, 2.4, 1.6)         # variant 0; the banners are about 1.9 x 6.4 x 0.4
const TRIS := 500
const VARIANTS := 3   # 0 = drum, 1 = Southern Han banner (upright, red and gold, tails), 2 = Ngô Quyền's (indigo swallowtail, cream)


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0: _drum(k)
		1: _han(k)
		_: _viet(k)


## A skin drum in a cradle, its face towards +Z and a little up, so that the camera sees it.
static func _drum(k: MeshKit) -> void:
	var lean := Basis(Vector3.RIGHT, PI * 0.5 - 0.22)
	var c := Vector3(0, 1.5, 0)
	k.tone = Color("b8321f")
	k.lathe(PackedVector2Array([Vector2(0.72, -0.72), Vector2(0.95, -0.25), Vector2(0.95, 0.25), Vector2(0.72, 0.72)]), 10, c, lean)
	k.tone = Color("f4e6c8")
	for s: float in [-1.0, 1.0]:
		k.lathe(PackedVector2Array([Vector2(0.7, -0.06), Vector2(0.7, 0.06)]), 10, c + lean * Vector3(0, 0.76 * s, 0), lean)
	k.line = 0.0
	k.tone = Color("3b2416")   # the worn middle of the skin
	k.lathe(PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.24, 0.05)]), 6, c + lean * Vector3(0, 0.8, 0), lean)
	k.line = 1.0
	k.tone = Color("4a2f1c")
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.98 * s, -0.1, 0.45), Vector3(0.98 * s, 2.0, -0.1), 0.16, 0.18, Vector3.FORWARD)
		k.beam(Vector3(0.98 * s, -0.1, -0.6), Vector3(0.98 * s, 1.3, 0.1), 0.16, 0.18, Vector3.FORWARD)
	k.box(Vector3(2.2, 0.16, 0.3), Vector3(0, 0.45, 0.28))


static func _pole(k: MeshKit, high: float) -> void:
	k.tone = Color("4a2f1c")
	k.cylinder(0.1, high, Vector3.ZERO, 5, 0.06)
	k.tone = Color("d9a12b")
	k.lathe(PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.17, 0.16), Vector2(0.01, 0.6)]), 4, Vector3(0, high - 0.05, 0))


## The army of the court: a cross bar, a stiff upright sheet, gold border, three tails.
static func _han(k: MeshKit) -> void:
	_pole(k, 6.4)
	k.tone = Color("4a2f1c")
	k.beam(Vector3(-0.15, 6.0, 0), Vector3(1.75, 6.0, 0), 0.1, 0.1)
	k.part(MeshKit.P_FLAG)
	k.tone = Color("d9a12b")
	k.cloth(Vector3(0.05, 5.95, 0), Vector3(1.65, 0, 0), Vector3(0, -2.5, 0), 2, 2, Callable(), 0.55)
	k.tone = Color("b8321f")
	for i in 3:
		k.cloth(Vector3(0.1 + 0.55 * i, 3.45, 0), Vector3(0.42, 0, 0), Vector3(0, -0.95, 0), 1, 1, Callable(), 0.6)
	k.line = 0.0
	for s: float in [-1.0, 1.0]:   # the red field lies on both faces of the border
		k.cloth(Vector3(0.27, 5.72, 0.05 * s), Vector3(1.22, 0, 0), Vector3(0, -2.04, 0), 2, 2, Callable(), 0.55)
	k.line = 1.0
	k.part(MeshKit.P_BODY)


## Our side: a long swallowtail that streams in the wind, indigo with a narrow cream hem, red at the pole. One plain field: three equal bands
## look like the flag of a state today.
static func _viet(k: MeshKit) -> void:
	_pole(k, 6.4)
	k.part(MeshKit.P_FLAG)
	# strips: colour, upper edge at the pole and how far it has moved at the tip, the same for the lower edge; the slit opens
	for q: Array in [["f4e6c8", 6.05, -0.5, 5.85, -0.5], ["2b3a67", 5.85, -0.5, 5.15, 0.1], ["2b3a67", 5.15, -0.1, 4.45, 0.5], ["f4e6c8", 4.45, 0.5, 4.25, 0.5]]:
		k.tone = Color(q[0])
		var pts := PackedVector3Array()
		var sway := PackedFloat32Array()
		for z: float in [0.04, -0.04]:
			for i in 4:
				var u := i / 3.0
				var x := 0.05 + 2.9 * u
				pts.append_array([Vector3(x, q[1] + q[2] * u * u, z), Vector3(x, q[3] + q[4] * u * u, z)])
				sway.append_array([u * 1.2, u * 1.2])
		var t := PackedInt32Array()
		for i in 3:
			var a := i * 2
			t.append_array([a, a + 2, a + 3, a, a + 3, a + 1, 8 + a, 8 + a + 3, 8 + a + 2, 8 + a, 8 + a + 1, 8 + a + 3])
			t.append_array([a, 8 + a, 8 + a + 2, a, 8 + a + 2, a + 2, a + 1, a + 3, 8 + a + 3, a + 1, 8 + a + 3, 8 + a + 1])
		t.append_array([0, 1, 9, 0, 9, 8, 6, 14, 15, 6, 15, 7])
		MeshKit._outward(pts, t)
		k.solid(pts, t, sway)
	k.tone = Color("b8321f")
	k.cloth(Vector3(0.0, 6.12, 0), Vector3(0.24, 0, 0), Vector3(0, -1.95, 0), 1, 1, Callable(), 0.0)
	k.part(MeshKit.P_BODY)
