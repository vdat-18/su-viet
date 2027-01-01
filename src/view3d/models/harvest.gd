extends RefCounted
## The rice of the village, ep26b: 0 a haystack round its pole; 1, 2, 3 the common field one guards, 15 x 12 m: full of ripe
## rice, half eaten, nearly bare, with a scarecrow and sheaves in the middle so that it is known from afar. Invented: the
## sizes, that one field stands for a whole village. 4 a white egret standing, 5 the same on the wing. Hand tools and straw only: no machine, no sprayer. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const Plot := preload("res://src/view3d/models/field.gd")
const SIZE := Vector3(15.4, 5.6, 12.4)
const TRIS := 900
const VARIANTS := 6
const STRAW := Color("d9ab45")
const PALE := Color("ecd07f")
const DARK := Color("9c7433")
const WOOD := Color("5e3d17")


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	if variant == 0:
		_stack(k, h)
	elif variant >= 4:
		_egret(k, h, variant == 5)
	else:
		_common(k, h, variant - 1)
	h.still()


static func _stack(k: MeshKit, h: Hazard) -> void:
	k.tone = WOOD
	k.beam(Vector3.ZERO, Vector3(0.1, 5.5, 0), 0.22, 0.22, Vector3.BACK)
	k.tone = STRAW
	k.lathe(PackedVector2Array([Vector2(1.75, 0), Vector2(2.15, 1.3), Vector2(2.0, 2.5), Vector2(1.1, 3.9), Vector2(0.15, 4.7)]), 9)
	for i in 9:   # straw combed down
		var a := TAU * (i + 0.5) / 9.0
		var o := Vector3(cos(a), 0, sin(a))
		h.stroke(PackedVector3Array([o * 0.5 + Vector3(0, 4.35, 0), o * 1.5 + Vector3(0, 3.1, 0), o * 2.02 + Vector3(0, 2.0, 0), o * 1.9 + Vector3(0, 0.7, 0)]), PackedVector3Array([o + Vector3.UP * 0.5]), 0.1, 0.26, DARK if i % 3 == 0 else PALE, 0.1)
	k.tone = Color("7a4a26")   # a pot over the pole keeps the rain out
	k.lathe(PackedVector2Array([Vector2(0.42, 4.75), Vector2(0.45, 5.1), Vector2(0.2, 5.4)]), 6)


static func _egret(k: MeshKit, h: Hazard, flies: bool) -> void:
	var white := Color("fffaf0")
	k.line = 0.7
	h.blob(Vector3(0, 1.35, 0.1), Vector3(0.34, 0.36, 0.72), white, 6, 3)
	k.tone = white
	k.tube(PackedVector3Array([Vector3(0, 1.5, -0.45), Vector3(0, 1.95, -0.75), Vector3(0, 2.3, -0.55), Vector3(0, 2.55, -0.72)] if not flies else [Vector3(0, 1.4, -0.45), Vector3(0, 1.65, -0.95), Vector3(0, 1.85, -0.8), Vector3(0, 1.9, -1.1)]), 0.13, 0.09, 4)
	var head := Vector3(0, 2.6, -0.8) if not flies else Vector3(0, 1.9, -1.2)
	k.tone = Color("e8a52e")
	k.beam(head, head + Vector3(0, -0.06, -0.55), 0.1, 0.1)
	k.tone = Color("3b2f28")
	for s: float in [-1.0, 1.0]:
		if flies:
			k.beam(Vector3(0.1 * s, 1.2, 0.5), Vector3(0.1 * s, 1.15, 1.5), 0.08, 0.08)
		else:
			k.beam(Vector3(0.14 * s, 0.0, 0.05), Vector3(0.14 * s, 1.1, 0.1), 0.08, 0.08, Vector3.BACK)
	if flies:
		for s: float in [-1.0, 1.0]:
			h.drift(0.35, 0.25)
			k.tone = white
			k.beam(Vector3(0.2 * s, 1.5, 0.0), Vector3(1.1 * s, 2.05, 0.05), 0.75, 0.1)
			k.beam(Vector3(1.05 * s, 2.05, 0.05), Vector3(1.9 * s, 1.85, 0.3), 0.55, 0.08)
		h.still()


static func _common(k: MeshKit, h: Hazard, eaten: int) -> void:
	k.line = 0.6
	k.tone = Color("a9824f")
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(7.2 * s, 0.12, -6.0), Vector3(7.2 * s, 0.12, 6.0), 0.6, 0.46)
		k.beam(Vector3(-7.5, 0.12, 5.7 * s), Vector3(7.5, 0.12, 5.7 * s), 0.6, 0.46)
	k.line = 0.0
	h.stroke(PackedVector3Array([Vector3(0, 0.04, -5.6), Vector3(0, 0.04, 5.6)]), PackedVector3Array([Vector3.UP]), 14.2, 14.2, Color("b08f4c") if eaten == 0 else Color("a07c48"), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1988
	k.line = 0.45
	var i := 0
	for cx in 9:
		for cz in 7:
			var at := Vector3(lerpf(-6.4, 6.4, cx / 8.0) + rng.randf_range(-0.2, 0.2), 0.0, lerpf(-4.9, 4.9, cz / 6.0) + rng.randf_range(-0.2, 0.2) + (0.35 if cx % 2 == 0 else -0.35))
			var tall := rng.randf_range(0.9, 1.15)
			var turn := rng.randf() * TAU
			var luck := rng.randf()
			i += 1
			if Vector2(at.x, at.z).length() < 2.6:
				continue   # room for the scarecrow
			if i % 7 == 0:
				h.drift(0.06, i * 0.21)
			if luck < 0.42 * eaten:
				if luck < 0.14 * eaten:
					Plot._tuft(k, h, at, 0.4, 0.45, Color("8f7a44"), turn)   # a gnawed stump
				continue
			Plot._tuft(k, h, at, 0.95, 1.35 * tall, [Color("e8b83c"), Color("d6a030"), Color("efc95a")][i % 3], turn)
	h.still()
	k.line = 1.0
	# sheaves, tied in the middle, leaning together
	for j in 4:
		var a := TAU * j / 4.0 + 0.5
		var at := Vector3(cos(a) * 1.35, 0, sin(a) * 1.2)
		k.tone = STRAW if j % 2 == 0 else Color("e2bb55")
		k.lathe(PackedVector2Array([Vector2(0.62, 0), Vector2(0.3, 1.0), Vector2(0.66, 1.9), Vector2(0.3, 2.15)]), 6, at, Basis(Vector3(sin(a), 0, -cos(a)), 0.2))
		k.tone = Color("8a5a30")
		k.lathe(PackedVector2Array([Vector2(0.36, 0.9), Vector2(0.36, 1.1)]), 6, at, Basis(Vector3(sin(a), 0, -cos(a)), 0.2))
	# the scarecrow: an old brown shirt on a cross of bamboo, a leaf hat, streamers of straw on its arms
	k.tone = Color("b9a24e")
	k.beam(Vector3.ZERO, Vector3(0, 4.3, 0), 0.24, 0.24, Vector3.BACK)
	k.beam(Vector3(-2.0, 3.25, 0), Vector3(2.0, 3.45, 0), 0.2, 0.2)
	h.drift(0.05, 0.2)
	k.tone = Color("8a5636")
	k.lathe(PackedVector2Array([Vector2(0.85, 1.7), Vector2(0.62, 2.9), Vector2(0.72, 3.5), Vector2(0.28, 3.85)]), 7, Vector3.ZERO, Basis.from_scale(Vector3(1, 1, 0.7)))
	k.beam(Vector3(-1.5, 3.28, 0), Vector3(1.5, 3.42, 0), 0.62, 0.6)
	k.tone = Color("3d5488")
	h.stroke(PackedVector3Array([Vector3(0.1, 2.5, 0.52), Vector3(0.45, 2.5, 0.48)]), PackedVector3Array([Vector3(0, 0, 1)]), 0.4, 0.4, Color("3d5488"), 0.06)
	k.tone = PALE
	k.ball(0.46, Vector3(0, 4.2, 0), 7, 4)
	k.tone = Color("ecd9a0")
	k.lathe(PackedVector2Array([Vector2(1.15, 4.35), Vector2(0.55, 4.85), Vector2(0.04, 5.3)]), 9)
	h.still()
	for s: float in [-1.0, 1.0]:
		h.drift(0.16, 0.3 + 0.3 * s)
		k.tone = STRAW
		k.lathe(PackedVector2Array([Vector2(0.34, 2.45), Vector2(0.12, 3.35)]), 5, Vector3(1.75 * s, 0, 0))
	h.still()
