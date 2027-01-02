extends RefCounted
## The war elephant. 0 is the one of legend (05, Bà Triệu): bare, a yellow cloth on its back. 1 of the Hồ (17b): saddle with a
## parapet, driver and spearman. 2 of the Tây Sơn (21): red saddle edged with gold, driver and two men in red headcloths.
## Sure: red headcloths and three or four men on each elephant of the Tây Sơn (from the Qing side), a seated driver on the
## neck. Inferred: shape of the saddles. Nobody is trampled: it only throws back.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Beast := preload("res://src/view3d/beast_kit.gd")
const Troop := preload("res://src/view3d/troop_kit.gd")
const SIZE := Vector3(2.0, 3.0, 4.6)   # without saddle and men
const TRIS := 1100
const VARIANTS := 3   # 0 no saddle (05), 1 army of the Hồ, 2 Tây Sơn in red headcloths

const HIDE := Color("8f8a90")
const IVORY := Color("fbf0cf")
const GOLD := Color("f0b62f")
const RED := Color("c8321f")
const BODY := [[-1.3, 1.95, 0.5, 0.6], [-0.85, 1.95, 0.8, 0.84], [0.0, 1.9, 0.94, 0.94], [0.8, 1.86, 0.85, 0.86], [1.3, 1.72, 0.5, 0.58]]


static func build(k: MeshKit, variant := 0) -> void:
	Beast.start(k, 1.45)
	Beast.legs(k, [Vector3(0.5, 1.45, -0.82), Vector3(0.48, 1.45, 0.92)], [0.37, 0.28, 0.27, 0.36], HIDE, HIDE, HIDE.darkened(0.12), 0.0, 0.0, 5)
	k.tone = IVORY   # toenails
	k.line = 0.0
	for s: float in [-1.0, 1.0]:   # on the fore feet only
		var hip := Vector3(0.5 * s, 1.45, -0.82)
		k.part(MeshKit.P_LEG_L if s < 0.0 else MeshKit.P_LEG_R, hip)
		for x: float in [-0.15, 0.0, 0.15]:
			Troop.chip(k, Vector3(hip.x + x, 0.1, hip.z - 0.3 + absf(x) * 0.4), 0.14, 0.18)
	k.line = 1.0
	Beast.body(k, 1.45)
	k.tone = HIDE
	Beast.trunk(k, BODY)
	# ---- head: two domes, ears like leaves of taro, tusks, and the trunk that sways by itself
	Beast.head(k, Vector3(0, 2.2, -1.25))
	k.tone = HIDE
	Beast.trunk(k, [[-2.16, 1.92, 0.24, 0.3], [-1.95, 2.18, 0.42, 0.54], [-1.6, 2.35, 0.54, 0.62], [-1.2, 2.2, 0.48, 0.54]])
	for s: float in [-1.0, 1.0]:
		k.ball(0.34, Vector3(0.19 * s, 2.72, -1.6), 5, 2, 0.95)
		k.tone = HIDE.lightened(0.1)
		var c := Vector3(0.46 * s, 2.3, -1.4)
		var ear := [Vector3(0, 0.38, 0), Vector3(0.42 * s, 0.5, 0.3), Vector3(0.72 * s, 0.16, 0.46), Vector3(0.62 * s, -0.36, 0.42), Vector3(0.2 * s, -0.62, 0.22), Vector3(0, -0.2, 0)]
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for p: Vector3 in ear:
			a.append(c + p + Vector3(0, 0, -0.045))
			b.append(c + p + Vector3(0, 0, 0.045))
		k.loft([a, b])
		k.tone = IVORY
		Beast.horn(k, PackedVector3Array([Vector3(0.26 * s, 1.86, -2.0), Vector3(0.34 * s, 1.55, -2.42), Vector3(0.3 * s, 1.56, -2.86), Vector3(0.24 * s, 1.74, -3.1)]), 0.1, null, 4)
		Beast.eye(k, Vector3(0.4 * s, 2.28, -1.98), 0.065, Vector3(s * 0.8, 0, -0.6))
		k.tone = HIDE
	k.part(Beast.TRUNK, Vector3(0, 2.0, -2.05))
	k.tube(PackedVector3Array([Vector3(0, 2.05, -2.0), Vector3(0, 1.6, -2.36), Vector3(0, 1.0, -2.42), Vector3(0, 0.55, -2.42), Vector3(0, 0.42, -2.66), Vector3(0, 0.6, -2.84)]), 0.27, 0.1, 5)
	k.part(Beast.TAIL, Vector3(0, 2.05, 1.25))
	k.tube(PackedVector3Array([Vector3(0, 2.05, 1.22), Vector3(0.03, 1.7, 1.5), Vector3(0.06, 1.1, 1.52)]), 0.07, 0.04, 4)
	k.tone = Beast.INK
	k.box(Vector3(0.14, 0.3, 0.14), Vector3(0.06, 0.96, 1.52))
	# ---- what it carries
	k.part(Beast.LOAD, Vector3(0, 2.8, 0))
	match variant:
		0:
			_cloth(k, GOLD, RED, 1.55)
		1:
			_cloth(k, Color("4a6a86"), IVORY, 1.5)
			_saddle(k, Color("8a5a2e"), Color("c8964a"))
			_man(k, Vector3(0, 2.62, -1.0), Color("8a5636"), Color("33292c"), false)
			_man(k, Vector3(0, 3.1, 0.16), Color("35507a"), Color("33292c"), true)
		2:
			_cloth(k, RED, GOLD, 1.5)
			_saddle(k, RED.darkened(0.15), GOLD)
			_man(k, Vector3(0, 2.62, -1.0), Color("7c4a2a"), RED, false)
			_man(k, Vector3(0, 3.1, 0.16), Color("6a4a32"), RED, true)
	k.soft = 0.0
	k.part(MeshKit.P_BODY)


## Over its back to both sides, with a border.
static func _cloth(k: MeshKit, tone: Color, border: Color, low: float) -> void:
	var cut := func(z: float, grow: float, y: float) -> PackedVector3Array:
		return PackedVector3Array([Vector3(-0.99 - grow, y, z), Vector3(-1.0 - grow, 1.95, z), Vector3(-0.74 - grow, 2.6 + grow, z), Vector3(0, 2.88 + grow, z), Vector3(0.74 + grow, 2.6 + grow, z), Vector3(1.0 + grow, 1.95, z), Vector3(0.99 + grow, y, z)])
	k.tone = border
	k.loft([cut.call(-0.62, 0.0, low - 0.14), cut.call(0.72, 0.0, low - 0.14)])
	k.tone = tone
	k.line = 0.0
	k.loft([cut.call(-0.5, 0.025, low), cut.call(0.6, 0.025, low)])
	k.soft = 0.0
	for s: float in [-1.0, 1.0]:   # a row of lozenges woven in, and tassels along the border
		for i in 3:
			var c := Vector3(1.035 * s, lerpf(low, 1.95, 0.5), -0.28 + 0.33 * i)
			k.tone = border
			k.solid(PackedVector3Array([c + Vector3(0, -0.15, 0), c + Vector3(0, 0, 0.12), c + Vector3(0, 0.15, 0), c + Vector3(0, 0, -0.12), c + Vector3(0.03 * s, 0, 0)]),
				PackedInt32Array([0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4] if s < 0.0 else [1, 0, 4, 2, 1, 4, 3, 2, 4, 0, 3, 4]))
		for i in 5:
			k.tone = border if i % 2 == 0 else tone
			k.lathe(PackedVector2Array([Vector2(0.075, -0.24), Vector2(0.03, 0.02)]), 4, Vector3(1.0 * s, low - 0.14, -0.52 + 0.285 * i))
	k.line = 1.0


## A box of planks open above, and the girth that holds it.
static func _saddle(k: MeshKit, tone: Color, edge: Color) -> void:
	k.tone = tone
	k.box(Vector3(1.16, 0.34, 1.16), Vector3(0, 3.0, 0.1))
	k.tone = edge
	k.box(Vector3(1.28, 0.1, 1.28), Vector3(0, 3.2, 0.1))
	k.tone = tone.darkened(0.25)   # the floor inside the rim
	k.line = 0.0
	k.box(Vector3(1.06, 0.04, 1.06), Vector3(0, 3.24, 0.1))
	k.line = 1.0


## A man up there from the waist up, `at` = his seat. He goes with the elephant (beast_kit LOAD).
static func _man(k: MeshKit, at: Vector3, coat: Color, scarf: Color, spear: bool) -> void:
	var was := k.xf
	k.xf = k.xf * Transform3D(Basis(), at)
	var skin := Color("cf9257")
	k.soft = 0.8
	k.tone = coat
	k.lathe(PackedVector2Array([Vector2(0.37, 0.0), Vector2(0.38, 0.52), Vector2(0.18, 0.76)]), 6, Vector3.ZERO, Basis.from_scale(Vector3(1.1, 1, 0.85)))
	k.tone = skin
	for s: float in ([1.0] if spear else [-1.0, 1.0]):
		var hand := Vector3(0.44, 0.32, -0.42) if s > 0.0 else Vector3(-0.3, 0.3, -0.5)
		k.beam(Vector3(0.36 * s, 0.62, 0.0), hand, 0.2, 0.2, Vector3.UP)
	k.lathe(PackedVector2Array([Vector2(0.2, 0.66), Vector2(0.3, 1.06)]), 6)
	k.tone = scarf
	k.lathe(PackedVector2Array([Vector2(0.36, 0.98), Vector2(0.29, 1.22)]), 6)
	k.tone = Color("8a5a2e")
	var up := 1.9 if spear else 0.85
	k.beam(Vector3(0.44, -0.1 if spear else 0.1, -0.44), Vector3(0.44, up, -0.56), 0.085, 0.085, Vector3.FORWARD)
	if spear:
		k.tone = Troop.IRON
		k.cone(0.13, 0.5, Vector3(0.44, up - 0.05, -0.56), 4)
	if not spear:   # his legs, behind the ears
		k.tone = Color("3b2c20")
		for s: float in [-1.0, 1.0]:
			k.beam(Vector3(0.2 * s, 0.05, -0.05), Vector3(0.5 * s, -0.25, -0.05), 0.22, 0.22, Vector3.FORWARD)
	k.soft = 0.0
	k.xf = was
