extends RefCounted
## Two things of Thang Long under Hong Duc (ep19), to stand at the rim and in the pond; nobody fights round them.
##   0 a stele on the back of a stone turtle (the doctors' steles, from 1484)   1 lotus: leaves and flowers on still water
##   2 an old banyan in a round kerb of brick, 3 m in radius: what blocks the way in the streets of the capital
## Sure: a slab on a turtle, one for each examination. Inferred: the rounded head with its border, how large (raised to the
## size of the big people of the game). Invented: the lines on the slab are strokes, not writing: nothing here can be read.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(6.4, 6.6, 6.0)
const SIZES := [Vector3(3.4, 5.2, 4.6), Vector3(6.4, 1.4, 5.4), Vector3(6, 6.6, 6)]
const TRIS := 560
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
	k.line = 0.0
	k.soft = 0.7
	for i in 15:       # round plates on the water, some held up over it, each with its pale heart
		var a := i * 2.4
		var r := 0.55 + 0.70 * sqrt(i)
		var at := Vector3(cos(a) * r, 0.05 + 0.02 * (i % 4) if i % 3 > 0 else rng.randf_range(0.45, 0.75), sin(a) * r * 0.8)
		var w := rng.randf_range(0.5, 0.86)
		k.tone = [Color("5f9a5c"), Color("84b466"), Color("43784c")][i % 3]
		k.lathe(PackedVector2Array([Vector2(0.05, -0.05), Vector2(w, 0.05), Vector2(w * 0.5, 0.06), Vector2(0.03, 0.01)]), 8, at)
	k.soft = 0.5
	for p: Array in [[Vector3(0.9, 1.05, 0.5), 0.40], [Vector3(-1.2, 1.15, -0.4), 0.44], [Vector3(-0.1, 0.95, 1.5), 0.34], [Vector3(1.9, 0.9, -1.0), 0.36]]:
		k.tone = Color("4f8450")
		k.cylinder(0.05, p[0].y, Vector3(p[0].x, 0, p[0].z), 4)
		k.tone = Color("f2b9c0")       # open petals, darker at the tip, round a closed heart
		k.lathe(PackedVector2Array([Vector2(0.08, 0), Vector2(p[1], 0.16), Vector2(p[1] * 1.18, 0.40)]), 7, p[0] - Vector3(0, 0.1, 0))
		k.tone = Color("e07f95")
		k.lathe(PackedVector2Array([Vector2(0.06, 0.05), Vector2(p[1] * 0.62, 0.30), Vector2(0.03, 0.74)]), 6, p[0] - Vector3(0, 0.1, 0))
	k.soft = 0.0
	k.line = 1.0


## A banyan like tree/3, standing in a round bed of brick: the same soft clouds of leaves, roots let down from the boughs.
static func _kerb(k: MeshKit) -> void:
	k.line = 0.5
	k.made = MeshKit.M_BRICK
	k.tone = Color("b9684c")
	k.lathe(PackedVector2Array([Vector2(3.0, -0.2), Vector2(3.0, 0.9), Vector2(2.6, 0.95)]), 12)
	k.made = MeshKit.M_PLAIN
	k.tone = Color("7c8a4e")
	k.cylinder(2.6, 0.98, Vector3.ZERO, 12)
	k.tone = Color("93714e")     # roots that became trunks
	var from := k._v.size()
	k.cylinder(0.62, 3.0, Vector3(0, 0.8, 0), 7, 0.5)
	for a: float in [0.4, 2.3, 4.5]:
		k.tube(PackedVector3Array([Vector3(cos(a) * 1.5, 0.8, sin(a) * 1.5), Vector3(cos(a) * 0.8, 1.9, sin(a) * 0.8), Vector3(cos(a) * 1.3, 3.4, sin(a) * 1.3)]), 0.24, 0.16, 5)
	Nature.wash(k, from, 0.8, 3.4, Color(1.08, 1.04, 1.0), Color(0.55, 0.60, 0.72))
	k.line = 1.0
	for q: Array in [[Vector3(-1.5, 2.9, 0.6), 1.45, 1.5, Color("4f7f48")], [Vector3(1.55, 3.0, 0.5), 1.4, 1.5, Color("4a7a4a")], [Vector3(0.0, 3.0, 1.35), 1.5, 1.4, Color("5f8f4a")],
			[Vector3(0.0, 3.1, -0.8), 2.1, 2.2, Color("4a7a46")], [Vector3(-0.7, 3.95, -0.1), 1.5, 1.5, Color("69984c")], [Vector3(0.95, 4.05, -0.1), 1.35, 1.5, Color("5f9049")],
			[Vector3(0.05, 4.9, -0.1), 1.25, 1.4, Color("8aae54")]]:
		Nature.puff(k, q[0], q[1], q[2], q[3], q[1] * 5.0)
