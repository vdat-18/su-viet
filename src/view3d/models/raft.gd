extends RefCounted
## Bamboo rafts of the Song crossing the Nhu Nguyet, 1077 (docs/research/3d-trung-dai.md, ep15).
## Sure: they crossed on rafts, many men to each. Inferred: lashed bamboo, the mat screen, coats of iron plates on lacing.
## Invented: the colour of their coats (a8402c, as soldier_song.gd), the parasol. No writing, no cannon.
## The commander (general.gd) stands on BOSS_AT of variant 3.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(4.0, 3.0, 6.6)
const SIZES := [Vector3(4.0, 3.0, 6.6), Vector3(4.0, 3.0, 6.6), Vector3(5.2, 3.2, 8.4), Vector3(5.8, 8.7, 9.4)]
const TRIS := 1800    # with its men
const VARIANTS := 4   # 0 = spears, 1 = crossbows behind a screen, 2 = large, six men in armour, 3 = the commander's
const BOSS_AT := Vector3(0.0, 1.35, 1.9)
const BAMBOO := [Color("a8a04a"), Color("bdb25c"), Color("8f8c40")]
const RED := Color("a8402c")
const LIGHT := {"skin": Color("dcae80"), "coat": RED, "legs": Color("3a2c26"), "hem": 0.5, "sash": Color("2a1c1c"), "hat": "felt", "hat_tone": Color("efe0bd"), "held": "spear"}
const HEAVY := {"skin": Color("dcae80"), "coat": RED, "plates": Color("8f8a7d"), "legs": Color("3a2c26"), "hem": 0.42, "sleeve": Color("77736a"), "hat": "helmet", "hat_tone": Color("a29d90"), "tuft": Color("d8452c"), "held": "spear"}


static func build(k: MeshKit, variant := 0) -> void:
	var s := Ship.new(k, [[-4.5, 2.0, 0.3, 1.5, -0.3], [4.5, 2.0, 0.3, 1.5, -0.3]], 0.0)
	var big := variant >= 2
	_logs(k, [1.9, 1.9, 2.5, 2.8][variant], [3.2, 3.2, 4.1, 4.6][variant], 7 if not big else 8)
	match variant:
		0:
			_poler(k, Vector3(-0.9, 0.42, 2.4))
			k.soft = 0.8
			Nature.crew(k, [[-0.95, 0.42, -1.9, 0, LIGHT], [0.9, 0.42, -1.3, 0, LIGHT], [0.1, 0.42, 0.5, 0, _with(LIGHT, {"shield": Color("7a3a24")})]])
			k.soft = 0.0
		1:
			_screen(k, s, 1.75, -2.5)
			var bow := _with(LIGHT, {"held": "crossbow", "hem": 0.55})
			_poler(k, Vector3(0.9, 0.42, 2.4))
			k.soft = 0.8
			Nature.crew(k, [[-1.0, 0.42, -1.3, 0, bow], [0.75, 0.42, -1.2, 0, bow], [-0.2, 0.42, 0.5, 0, bow]])
			k.soft = 0.0
		2:
			for i in 5:   # shields standing along the front
				k.tone = [Color("7a3a24"), Color("8f4a2c")][i % 2]
				k.box(Vector3(0.9, 1.3, 0.14), Vector3(-1.9 + 0.95 * i, 1.05, -3.5))
				s.patch(Color("d9a12b"), Vector3(-2.1 + 0.95 * i, 0.95, -3.58), Vector3(-1.7 + 0.95 * i, 0.95, -3.58), Vector3(-1.7 + 0.95 * i, 1.35, -3.58), Vector3(-2.1 + 0.95 * i, 1.35, -3.58), Vector3.FORWARD, 0.02)
			s.flush()
			var at := []
			for i in 6:
				at.append([[-1.5, 0.0, 1.5][i % 3] + (0.3 if i > 2 else 0.0), 0.46, -2.3 if i < 3 else -0.4, 0, HEAVY])
			k.soft = 0.8
			Nature.crew(k, at, 1.5)
			k.soft = 0.0
			_poler(k, Vector3(-1.7, 0.46, 3.3))
		3:
			k.tone = Color("8a5a30")   # a low platform for him
			k.box(Vector3(3.0, 0.9, 2.6), Vector3(0, 0.85, 2.2))
			for i in 4:
				s.patch(Color("c99a5b") if i % 2 == 0 else Color("b07f45"), Vector3(-1.45, 1.3, 0.95 + 0.64 * i), Vector3(1.45, 1.3, 0.95 + 0.64 * i), Vector3(1.45, 1.3, 1.54 + 0.64 * i), Vector3(-1.45, 1.3, 1.54 + 0.64 * i), Vector3.UP, 0.02)
			for d: float in [-1.0, 1.0]:
				s.patch(RED, Vector3(1.5 * d, 0.55, 1.0), Vector3(1.5 * d, 0.55, 3.4), Vector3(1.5 * d, 1.1, 3.4), Vector3(1.5 * d, 1.1, 1.0), Vector3(d, 0, 0))
			s.patch(RED, Vector3(-1.4, 0.55, 0.9), Vector3(1.4, 0.55, 0.9), Vector3(1.4, 1.1, 0.9), Vector3(-1.4, 1.1, 0.9), Vector3.FORWARD)
			s.flush()
			_screen(k, s, 2.5, -3.7)
			Nature.parasol(k, Vector3(1.15, 1.2, 1.7), 7.0, 1.1, RED, Color("d9a12b"))
			Nature.pennant(k, Vector3(-2.3, 0.4, 3.9), 5.6, RED, 2.2, 0.9)
			Nature.pennant(k, Vector3(2.4, 0.4, -3.3), 4.4, Color("d9a12b"), 1.6, 0.8, 0.4)
			k.soft = 0.8
			Nature.crew(k, [[-1.6, 0.46, -2.2, 0, HEAVY], [1.5, 0.46, -2.2, 0, HEAVY], [0.0, 0.46, -1.4, 0, _with(HEAVY, {"held": "crossbow"})], [-2.1, 0.46, 1.1, 1, HEAVY], [2.1, 0.46, 1.1, 7, HEAVY]])
			k.soft = 0.0
			_poler(k, Vector3(0.9, 0.46, 4.1))


static func _with(look: Dictionary, more: Dictionary) -> Dictionary:
	var d := look.duplicate()
	d.merge(more, true)
	return d


static func _poler(k: MeshKit, at: Vector3) -> void:
	k.soft = 0.8
	Nature.crew(k, [[at.x, at.y, at.z, 0, _with(LIGHT, {"coat": Color("8a5a3c"), "hat": "band", "hat_tone": Color("2a1c1c"), "held": "pole"})]], 1.35)
	k.soft = 0.0


## Bamboo lashed to cross poles, uneven at the ends; every stem in two lengths that part at z = 0.
static func _logs(k: MeshKit, half: float, long: float, many: int) -> void:
	var step := half * 2.0 / many
	for i in many:
		var x := -half + step * (i + 0.5)
		k.tone = BAMBOO[i % 3]
		for d: float in [-1.0, 1.0]:
			k.tube(PackedVector3Array([Vector3(x, 0.12, 0.02 * d), Vector3(x, 0.12 + 0.12 * d * d, (long + 0.28 * sin(i * 2.3 + d)) * d)]), step * 0.56, step * 0.5, 5)
	for z: float in [-0.72, -0.28, 0.28, 0.72]:
		k.tone = Color("7a5230")
		k.beam(Vector3(-half - 0.15, 0.42, long * z), Vector3(half + 0.15, 0.42, long * z), 0.2, 0.16)


## A screen of split bamboo against arrows, leaning back, with slits.
static func _screen(k: MeshKit, s: Ship, half: float, z: float) -> void:
	for i in 3:
		var w := half * 2.0 / 3.0
		var x := -half + w * (i + 0.5)
		var a := Vector3(x - w * 0.43, 0.3, z)
		var b := Vector3(x + w * 0.43, 0.3, z)
		var up := Vector3(0, 1.75, 0.35)
		k.tone = Color("c7a050")
		k.beam((a + b) * 0.5, (a + b) * 0.5 + up, w * 0.9, 0.14, Vector3.FORWARD)
		for y: float in [0.3, 0.72]:
			s.patch(Color("7a5a2c"), a + up * y, b + up * y, b + up * (y + 0.1), a + up * (y + 0.1), Vector3.FORWARD, 0.09)
	s.flush()
