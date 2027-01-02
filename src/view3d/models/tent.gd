extends RefCounted
## Tents, open on +Z. 0 the envoys' tent of mats (196 BC): a low table, rolls of silk, a box of bamboo slips, a small green
## flag. 1 a tent of an enemy camp, sailcloth and rope (Liang, Song, Qing: one shape for the three). 2 the same one burnt:
## black frame, ash, nobody in it. Inferred: everything but the bamboo slips (no paper yet in 196 BC).
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(9.0, 7.0, 7.0)
const TRIS := 480
const VARIANTS := 3


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	match variant:
		0: _envoy(k, b)
		1: _camp(k, b)
		_: _burnt(k, b)
	b.flush()


## A ridge tent along Z: skirts that stand out, a back wall, the front thrown open.
static func _cloth(k: MeshKit, b: Kit, w: float, d: float, h: float, tone: Color, band: Color, inside: Color) -> void:
	k.soft = 0.35
	for s: float in [-1.0, 1.0]:
		k.tone = tone
		var ribs := []
		for i in 7:   # the cloth hangs between ridge and pegs, and is pulled out at every rope
			var z := lerpf(-d, d, i / 6.0)
			var sag := 0.30 * sin(PI * i / 6.0)
			var pull := 0.22 * (i % 2)
			ribs.append(PackedVector3Array([Vector3(0, h - sag, z), Vector3(w * 0.27 * s, h * 0.66 - sag - 0.14, z), Vector3(w * 0.58 * s, h * 0.33 - sag * 0.5 - 0.12, z), Vector3((w + 0.1 - pull) * s, 0.0, z), Vector3((w - 0.1 - pull) * s, 0.0, z),
				Vector3((w * 0.58 - 0.12) * s, h * 0.33 - 0.3 - sag * 0.5, z), Vector3((w * 0.27 - 0.12) * s, h * 0.66 - sag - 0.36, z), Vector3(0, h - 0.24 - sag, z)]))
		k.loft(ribs)
		var was := k.soft
		for i in 6:   # a band along the foot, seams between the strips of cloth
			var p: PackedVector3Array = ribs[i]
			var q: PackedVector3Array = ribs[i + 1]
			b.quad(band, p[3], q[3], q[3].lerp(q[2], 0.34), p[3].lerp(p[2], 0.34), Vector3(s, 0.6, 0), 0.05)
			if i % 2 == 1:
				var e := Vector3(0, 0, 0.05)
				for j in 2:
					b.quad(tone.darkened(0.28), p[j] - e, p[j] + e, p[j + 1] + e, p[j + 1] - e, Vector3(s, 1, 0), 0.04)
		k.soft = was
	k.soft = 0.0
	k.tone = inside
	k.loft([PackedVector3Array([Vector3(-w * 0.9, 0, -d * 0.86), Vector3(w * 0.9, 0, -d * 0.86), Vector3(w * 0.48, h * 0.4, -d * 0.86), Vector3(0, h * 0.9, -d * 0.86), Vector3(-w * 0.48, h * 0.4, -d * 0.86)]),
		PackedVector3Array([Vector3(-w * 0.9, 0, -d * 0.8), Vector3(w * 0.9, 0, -d * 0.8), Vector3(w * 0.48, h * 0.4, -d * 0.8), Vector3(0, h * 0.9, -d * 0.8), Vector3(-w * 0.48, h * 0.4, -d * 0.8)])])
	k.tone = Kit.WOOD_DARK
	k.beam(Vector3(0, -0.2, d * 0.92), Vector3(0, h + 0.55, d * 0.92), 0.22, 0.22, Vector3.FORWARD)
	k.beam(Vector3(0, h - 0.05, -d - 0.3), Vector3(0, h - 0.05, d + 0.3), 0.22, 0.2)


static func _envoy(k: MeshKit, b: Kit) -> void:
	k.made = MeshKit.M_WEAVE
	_cloth(k, b, 4.1, 3.0, 5.6, Color("d2b878"), Color("94793f"), Color("7d6a3c"))
	k.made = MeshKit.M_PLAIN
	k.tone = Color("6b4524")   # low table
	k.box(Vector3(2.2, 0.2, 1.1), Vector3(-1.2, 0.62, 2.2))
	for x: float in [-2.1, -0.3]:
		k.box(Vector3(0.2, 0.6, 0.9), Vector3(x, 0.3, 2.2))
	for q: Array in [[-1.7, "b8321f"], [-1.2, "3f78b5"]]:   # silk
		k.tone = Color(str(q[1]))
		k.beam(Vector3(q[0], 0.92, 1.8), Vector3(q[0], 0.92, 2.6), 0.36, 0.36)
	k.tone = Color("8f6238")   # a box, slips of bamboo standing in it
	k.box(Vector3(0.75, 0.35, 0.6), Vector3(-0.55, 0.9, 2.2))
	for i in 3:
		b.plate(Color("ead08a"), Vector3(-0.78 + 0.22 * i, 1.28, 2.2), 0.14, 0.5, Vector3(0, 0, 1), 0.02 + 0.05 * i)
	b.flag(Vector3(3.6, -0.2, 3.2), 7.2, Color("3f6b3a"), 1.7, 1.1)


static func _camp(k: MeshKit, b: Kit) -> void:
	_cloth(k, b, 4.1, 3.3, 5.4, Color("eadcb6"), Color("8c4438"), Color("9c8f74"))
	for s: float in [-1.0, 1.0]:   # ropes and pegs
		for z: float in [-2.9, 2.9]:
			k.tone = Color("8a7a5a")
			k.beam(Vector3(2.05 * s, 2.3, z), Vector3(4.9 * s, 0.05, z * 1.1), 0.1, 0.1)
			k.tone = Kit.WOOD
			b.post(Vector3(4.95 * s, -0.2, z * 1.1), 0.75, 0.24, 0.2, Vector3(0.15 * s, 0, 0))
	k.tone = Color("8c4438")   # a plain pennant at the front pole
	k.part(MeshKit.P_FLAG, Vector3(0, 6.0, 3.04))
	k.cloth(Vector3(0.1, 6.0, 3.04), Vector3(1.5, 0, 0), Vector3(0, -0.6, 0), 3, 1)
	k.part(MeshKit.P_BODY)
	for q: Array in [[2.5, 3.9, 0.0, 0.2], [3.4, 3.6, 0.0, -0.3]]:   # sacks
		k.tone = Color("c9a468")
		b.block(Vector3(1.05, 0.6, 0.75), Vector3(q[0], q[2], q[1]), Vector2(0.72, 0.7), q[3])


static func _burnt(k: MeshKit, b: Kit) -> void:
	var char_ := Color("2e2622")
	k.tone = char_
	k.beam(Vector3(0, -0.2, 3.0), Vector3(0.25, 5.4, 2.8), 0.26, 0.26, Vector3.FORWARD)
	k.beam(Vector3(0.2, 5.0, 3.0), Vector3(-0.3, 2.6, -3.0), 0.24, 0.24)   # the ridge has come down behind
	k.beam(Vector3(0, -0.2, -3.0), Vector3(-0.3, 2.9, -3.0), 0.24, 0.24, Vector3.FORWARD)
	for q: Array in [[-3.9, 2.9, 4.6], [3.9, 2.9, 4.5], [-3.7, 0.2, 3.3], [3.6, -0.2, 3.6], [3.5, -2.9, 2.2]]:
		k.beam(Vector3(q[0], 0, q[1]), Vector3(q[0] * 0.06, q[2], q[1] * 0.85), 0.17, 0.17)
	k.tone = Color("7a6850")   # rags with burnt edges
	k.loft([PackedVector3Array([Vector3(-4.0, 0, -0.2), Vector3(-2.3, 2.0, 0.0), Vector3(-2.2, 1.9, 0.0), Vector3(-3.85, 0, -0.2)]), PackedVector3Array([Vector3(-4.1, 0, 2.8), Vector3(-2.9, 1.2, 2.4), Vector3(-2.8, 1.1, 2.4), Vector3(-3.95, 0, 2.8)])])
	k.tone = Color("5a4c3c")
	k.loft([PackedVector3Array([Vector3(3.9, 0, -2.8), Vector3(2.1, 2.1, -2.4), Vector3(2.0, 2.0, -2.4), Vector3(3.75, 0, -2.8)]), PackedVector3Array([Vector3(4.0, 0, 0.4), Vector3(3.0, 1.0, 0.1), Vector3(2.9, 0.9, 0.1), Vector3(3.85, 0, 0.4)])])
	k.line = 0.0   # the ash on the ground
	k.tone = Color("4a413a")
	k.lathe(PackedVector2Array([Vector2(4.0, 0.0), Vector2(3.6, 0.06)]), 9)
	k.line = 1.0
	k.tone = Color("6a5f55")
	k.lathe(PackedVector2Array([Vector2(1.9, 0.0), Vector2(1.2, 0.35), Vector2(0.2, 0.55)]), 7, Vector3(0.4, 0.0, 0.2))
	for q: Array in [[-0.3, 0.5, 0.6], [1.0, 0.45, -0.3], [0.5, 0.58, 1.0]]:   # embers
		b.floor_patch(Color("e8702a"), Vector3(q[0], q[1], q[2]), 0.5, 0.35, 0.06)
	for q: Array in [[-1.8, 0.9, 0.4], [1.9, 1.2, 2.2]]:   # charred logs
		k.tone = char_
		k.beam(Vector3(q[0] - 0.9, 0.2, q[1]), Vector3(q[0] + 0.8, 0.3, q[1] + q[2]), 0.34, 0.34)
