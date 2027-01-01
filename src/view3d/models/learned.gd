extends RefCounted
## Two things of Thang Long under Hong Duc (ep19), to stand at the rim and in the pond; nobody fights round them.
##   0 a stele on the back of a stone turtle (the doctors' steles, from 1484)   1 lotus: leaves and flowers on still water
##   2 an old banyan in a round kerb of brick, 3 m in radius: what blocks the way in the streets of the capital
## Sure: a slab on a turtle, one for each examination. Inferred: the rounded head with its border, how large (raised to the
## size of the big people of the game). Invented: the lines on the slab are strokes, not writing: nothing here can be read.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const SIZE := Vector3(6.4, 6.6, 6.0)
const SIZES := [Vector3(3.4, 5.2, 4.6), Vector3(6.4, 1.4, 5.4), Vector3(6, 6.6, 6)]
const TRIS := 420
const VARIANTS := 3
const STONE := Color("9a9482")
const PALE := Color("b9b3a3")
const LEAF := [Color("4f7f4a"), Color("659653"), Color("3f6b3a")]


static func build(k: MeshKit, variant := 0) -> void:
	if variant == 0:
		_stele(k)
	elif variant == 1:
		_lotus(k)
	else:
		_kerb(k)


static func _stele(k: MeshKit) -> void:
	k.tone = Color("857f6f")
	k.box(Vector3(3.2, 0.3, 4.6), Vector3(0, 0.15, 0), 0.1)
	k.tone = STONE
	k.ball(1.3, Vector3(0, 0.62, -0.1), 8, 4, 0.62)
	k.tone = Color("7d8577")
	k.beam(Vector3(0, 0.75, 1.0), Vector3(0, 1.05, 1.95), 0.72, 0.55)
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(0.8 * s, 0.45, 0.8), Vector3(1.4 * s, 0.38, 1.35), 0.5, 0.3)
		k.beam(Vector3(0.8 * s, 0.45, -0.9), Vector3(1.4 * s, 0.38, -1.4), 0.5, 0.3)
	k.tone = PALE
	k.box(Vector3(2.0, 2.9, 0.42), Vector3(0, 2.7, -0.15), 0.06)
	k.box(Vector3(1.7, 0.45, 0.42), Vector3(0, 4.3, -0.15), 0.06)
	k.box(Vector3(1.1, 0.3, 0.42), Vector3(0, 4.65, -0.15), 0.06)
	k.line = 0.0
	k.tone = Color("8d8577")
	k.box(Vector3(1.5, 0.1, 0.06), Vector3(0, 4.0, 0.08))
	for i in 5:
		k.box(Vector3(0.1, 2.0, 0.05), Vector3(-0.64 + 0.32 * i, 2.75, 0.07))
	k.line = 1.0


static func _lotus(k: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1484
	for i in 13:
		var a := i * 2.4
		var r := 0.55 + 0.72 * sqrt(i) 
		var at := Vector3(cos(a) * r, 0.06 if i % 3 > 0 else 0.5, sin(a) * r * 0.8)
		var w := rng.randf_range(0.5, 0.82)
		k.tone = LEAF[i % 3]
		k.lathe(PackedVector2Array([Vector2(0.05, -0.04), Vector2(w, 0.02), Vector2(w * 0.96, 0.08)]), 7, at)
	for p: Array in [[Vector3(0.9, 0.9, 0.5), 0.34], [Vector3(-1.2, 1.0, -0.4), 0.38], [Vector3(-0.1, 0.85, 1.5), 0.28], [Vector3(1.9, 0.8, -1.0), 0.3]]:
		k.tone = Color("3f6b3a")
		k.cylinder(0.05, p[0].y, Vector3(p[0].x, 0, p[0].z), 4)
		k.tone = Color("e59aa4")
		k.lathe(PackedVector2Array([Vector2(0.1, 0), Vector2(p[1], 0.22), Vector2(p[1] * 0.75, 0.5), Vector2(0.06, 0.62)]), 6, p[0] - Vector3(0, 0.1, 0))


static func _kerb(k: MeshKit) -> void:
	k.tone = Color("a4472f")
	k.lathe(PackedVector2Array([Vector2(3.0, -0.2), Vector2(3.0, 0.95), Vector2(2.55, 1.0)]), 10)
	k.tone = Color("6b5636")
	k.cylinder(2.55, 1.06, Vector3.ZERO, 10)
	k.tone = Color("8a7250")     # roots that became trunks
	k.cylinder(0.62, 3.6, Vector3(0, 0.9, 0), 7, 0.5)
	for a: float in [0.4, 2.3, 4.5]:
		k.tube(PackedVector3Array([Vector3(cos(a) * 1.5, 0.9, sin(a) * 1.5), Vector3(cos(a) * 0.8, 2.0, sin(a) * 0.8), Vector3(cos(a) * 1.3, 4.0, sin(a) * 1.3)]), 0.24, 0.16, 5)
	for p: Array in [[Vector3(0, 5.1, 0), 1.7, 0], [Vector3(1.5, 4.5, 0.5), 1.35, 1], [Vector3(-1.4, 4.6, 0.7), 1.4, 2], [Vector3(0.1, 4.5, -1.5), 1.35, 1], [Vector3(0.2, 4.25, 1.5), 1.2, 0]]:
		k.tone = [Color("4f7f3a"), Color("659a48"), Color("3c6a35")][p[2]]
		k.ball(p[1], p[0], 7, 3, 0.72)
