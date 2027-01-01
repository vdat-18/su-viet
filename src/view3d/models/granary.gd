extends RefCounted
## The rice stores on posts that the people of 1285 empty before the enemy comes, door on +Z. 0 full, 1 being carried
## away, 2 empty (door open, green flag: saved), 3 plundered (dark roof, red flag). 4 a small Dong Son store.
## Inferred: a store on posts is not proved by any find of the Tran period; that one from the houses on bronze drums.
## The four states are the game's. Nobody burns houses here: 3 is torn and dark, not on fire.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const Hut := preload("res://src/view3d/models/hut.gd")
const SIZE := Vector3(9.0, 7.5, 9.0)
const SIZES := [Vector3(9, 7.5, 8.5), Vector3(9, 7.5, 8.5), Vector3(9, 7.5, 8.5), Vector3(9, 7.5, 8.5), Vector3(6, 6, 5)]
const TRIS := 350
const VARIANTS := 5


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	if variant == 4:
		_small(k, b)
	else:
		_store(k, b, variant)
	b.flush()


static func _sack(k: MeshKit, b: Kit, at: Vector3, turn: float, s := 1.0) -> void:
	k.tone = Color("e0c284")
	b.block(Vector3(1.35, 0.85, 0.95) * s, at, Vector2(0.7, 0.66), turn)


static func _store(k: MeshKit, b: Kit, state: int) -> void:
	var lost := state == 3
	k.tone = Kit.WOOD_DARK
	for x: float in [-3.2, 3.2]:
		for z: float in [-2.2, 2.0]:
			k.beam(Vector3(x, -0.3, z), Vector3(x, 1.5, z), 0.5, 0.5, Vector3.FORWARD)
			k.box(Vector3(0.95, 0.16, 0.95), Vector3(x, 1.3, z))   # a board against rats
	k.tone = Color("94683a")
	k.box(Vector3(8.2, 0.32, 7.2), Vector3(0, 1.6, 0.5))
	k.tone = Color("6f4a2a") if lost else Color("8a5a33")
	k.box(Vector3(6.9, 2.5, 4.9), Vector3(0, 3.0, -0.3))
	Hut.gables(k, 3.4, 2.6, 4.1, 6.5)
	for i in 6:   # planks
		if i != 2 and i != 3:
			b.plate(Color("5e3d22"), Vector3(-2.9 + 1.16 * i, 3.0, 2.15), 0.12, 2.4, Vector3(0, 0, 1))
	for s: float in [-1.0, 1.0]:
		for i in 2:
			b.plate(Color("5e3d22"), Vector3(3.45 * s, 3.0, -1.5 + 2.0 * i), 0.12, 2.4, Vector3(s, 0, 0))
	b.plate(Kit.HOLE if state > 0 else Color("c08e50"), Vector3(0, 2.85, 2.15), 1.9, 2.1, Vector3(0, 0, 1), 0.08)
	if state == 0:   # shut, two bars across
		for y: float in [2.3, 3.4]:
			b.plate(Kit.WOOD_DARK, Vector3(0, y, 2.15), 2.3, 0.26, Vector3(0, 0, 1), 0.14)
	else:   # the door leaf: folded back, or torn off and lying
		k.tone = Color("c08e50")
		if lost:
			k.beam(Vector3(-2.9, 0.15, 4.6), Vector3(-1.2, 0.35, 5.3), 1.7, 0.16)
		else:
			k.box(Vector3(0.95, 2.1, 0.14), Vector3(-1.5, 2.85, 2.28))
			k.box(Vector3(0.95, 2.1, 0.14), Vector3(1.5, 2.85, 2.28))
	var tone := Color("a07a3c") if lost else Color("d7b25a")
	Hut.thatch(k, b, 4.5, 3.95, 3.95, 7.1, tone, tone.darkened(0.3), 4)
	if lost:   # holes in the straw
		for q: Array in [[-2.0, 0.55], [1.7, 0.68]]:
			var y := lerpf(7.2, 4.77, q[1] + 0.06)
			b.quad(Kit.HOLE, Vector3(q[0] - 0.8, y + 0.35, 3.0 * (q[1] - 0.14)), Vector3(q[0] + 0.5, y + 0.45, 3.0 * (q[1] - 0.16)), Vector3(q[0] + 0.9, y - 0.5, 3.0 * (q[1] + 0.16)), Vector3(q[0] - 0.4, y - 0.4, 3.0 * (q[1] + 0.14)), Vector3(0, 1, 1), 0.12)
	k.tone = Color("94683a")
	k.beam(Vector3(0, -0.2, 5.6), Vector3(0, 1.6, 4.0), 1.5, 0.18)
	match state:
		0:
			_sack(k, b, Vector3(-2.6, 1.76, 3.2), 0.1)
			_sack(k, b, Vector3(2.4, 1.76, 3.2), -0.15)
			_sack(k, b, Vector3(-2.5, 2.55, 3.15), 0.35, 0.9)
		1:
			_sack(k, b, Vector3(2.6, 1.76, 3.2), 0.2)
			_sack(k, b, Vector3(2.2, 0.0, 5.0), -0.3)
		3:   # spilt rice
			k.tone = Color("ead08a")
			k.lathe(PackedVector2Array([Vector2(1.3, 0), Vector2(0.15, 0.4)]), 6, Vector3(2.4, 0, 4.9))
	if state >= 2:
		b.flag(Vector3(4.1, -0.2, 3.9), 7.6, Color("3f8a4a") if state == 2 else Color("c0392b"), 1.9, 1.2)


static func _small(k: MeshKit, b: Kit) -> void:
	k.tone = Kit.WOOD_DARK
	for x: float in [-1.5, 1.5]:
		for z: float in [-1.1, 1.1]:
			k.beam(Vector3(x, -0.3, z), Vector3(x, 1.7, z), 0.32, 0.32, Vector3.FORWARD)
	k.tone = Color("94683a")
	k.box(Vector3(4.2, 0.24, 3.5), Vector3(0, 1.75, 0))
	k.tone = Color("c08e50")
	k.loft([PackedVector3Array([Vector3(-1.5, 1.9, -1.1), Vector3(-1.5, 1.9, 1.1), Vector3(1.5, 1.9, 1.1), Vector3(1.5, 1.9, -1.1)]),
		PackedVector3Array([Vector3(-2.0, 3.5, -1.45), Vector3(-2.0, 3.5, 1.45), Vector3(2.0, 3.5, 1.45), Vector3(2.0, 3.5, -1.45)])])
	b.quad(Kit.HOLE, Vector3(-0.45, 2.1, 1.14), Vector3(0.45, 2.1, 1.14), Vector3(0.45, 3.2, 1.38), Vector3(-0.45, 3.2, 1.38), Vector3(0, 0, 1), 0.07)
	for x: float in [-1.2, 1.2]:
		b.quad(Color("94683a"), Vector3(x - 0.06, 1.95, 1.11), Vector3(x + 0.06, 1.95, 1.11), Vector3(x * 1.3 + 0.06, 3.4, 1.43), Vector3(x * 1.3 - 0.06, 3.4, 1.43), Vector3(0, 0, 1))
	k.tone = Color("8f6830")
	k.loft([PackedVector3Array([Vector3(-2.0, 3.4, -1.35), Vector3(-2.0, 3.4, 1.35), Vector3(-2.5, 5.1, 0)]), PackedVector3Array([Vector3(2.0, 3.4, -1.35), Vector3(2.0, 3.4, 1.35), Vector3(2.5, 5.1, 0)])])
	k.tone = Kit.STRAW_DARK
	b.gable(2.4, 2.3, 3.1, 4.5, 0.3, 0.0, 0.7, 0.7)
	k.tone = Color("c7963f")
	b.gable(2.25, 1.8, 3.6, 4.95, 0.3, 0.0, 0.8, 0.7)
	k.tone = Color("94683a")
	k.beam(Vector3(0, -0.2, 2.9), Vector3(0, 1.8, 1.7), 0.9, 0.14)
	_sack(k, b, Vector3(2.5, 0, 1.6), 0.4, 0.8)
	for i in 3:   # sheaves of rice leaning on the posts
		k.tone = Color("d9b04a")
		k.lathe(PackedVector2Array([Vector2(0.34, 0), Vector2(0.15, 0.75), Vector2(0.38, 1.35)]), 5, Vector3(-2.3 + 0.55 * i, 0, 1.7 + 0.2 * (i % 2)))
