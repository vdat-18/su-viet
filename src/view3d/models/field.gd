extends RefCounted
## A plot of wet rice, 10 x 7 m, low banks round it: 0 left waste (weeds, old stubble), 1 dry and cracked, 2 green in water,
## 3 ripe, the ears hanging. Flat ground as in the delta, no terraces. One walks through it: nothing is higher than 1.3 m.
## The rows run along Z; plots laid side by side share the look of their banks. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(10, 1.4, 7)
const TRIS := 200
const VARIANTS := 4
const BANK := Color("a9824f")
const FLOOR := [Color("8c7a4e"), Color("c0a466"), Color("86b3a6"), Color("b9a05a")]


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	k.line = 0.6
	k.tone = BANK if variant != 2 else Color("8a7142")
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(4.75 * s, 0.1, -3.5), Vector3(4.75 * s, 0.1, 3.5), 0.5, 0.4)
		k.beam(Vector3(-5, 0.1, 3.25 * s), Vector3(5, 0.1, 3.25 * s), 0.5, 0.4)
	k.line = 0.0
	h.stroke(PackedVector3Array([Vector3(0, 0.04, -3.2), Vector3(0, 0.04, 3.2)]), PackedVector3Array([Vector3.UP]), 9.2, 9.2, FLOOR[variant], 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + variant
	if variant == 2:   # light on the water between the rows
		for i in 3:
			h.stroke(PackedVector3Array([Vector3(-3.2 + 2.1 * i, 0.05, -1.8 + 0.9 * (i % 2)), Vector3(-3.2 + 2.1 * i, 0.05, 0.4 + 0.9 * (i % 2))]), PackedVector3Array([Vector3.UP]), 0.24, 0.1, Color("dcebe2"), 0.02)
	if variant == 1:   # cracks
		for i in 7:
			var a := Vector3(rng.randf_range(-3.8, 3.8), 0.05, rng.randf_range(-2.4, 2.4))
			h.stroke(PackedVector3Array([a, a + Vector3(rng.randf_range(0.5, 1.0), 0, 0.5), a + Vector3(rng.randf_range(0.2, 1.6), 0, 1.1)]), PackedVector3Array([Vector3.UP]), 0.16, 0.08, Color("7d6338"), 0.02)
	k.line = 0.45 if variant > 1 else 0.3
	var cols: int = [4, 4, 6, 6][variant]
	var rows: int = [3, 4, 4, 4][variant]
	var i := 0
	for cx in cols:
		for cz in rows:
			var at := Vector3(lerpf(-3.9, 3.9, cx / (cols - 1.0)) + rng.randf_range(-0.16, 0.16), 0.0, lerpf(-2.4, 2.4, cz / (rows - 1.0)) + rng.randf_range(-0.16, 0.16) + (0.3 if cx % 2 == 0 else -0.3))
			var tall := rng.randf_range(0.9, 1.1)
			if i % cols == 0:
				h.drift(0.05 if variant != 1 else 0.02, i * 0.21)
			match variant:
				0: _tuft(k, h, at, 0.5 * tall, 0.95 * tall, Color("7c8f3e") if i % 3 else Color("a98a4a"), rng.randf() * TAU)
				1: _tuft(k, h, at, 0.3, 0.55 * tall, Color("c9a24a"), rng.randf() * TAU)
				2: _tuft(k, h, at, 0.62, 1.05 * tall, Color("6fb043") if i % 2 == 0 else Color("5a9a3a"), rng.randf() * TAU)
				_: _tuft(k, h, at, 0.72, 1.15 * tall, Color("e3b23c") if i % 2 == 0 else Color("d09a2e"), rng.randf() * TAU)
			i += 1
	h.still()
	k.line = 1.0


## A clump: narrow at the foot, three points spreading above, the middle sunk between them. Six triangles and no base (it stands in the mud).
static func _tuft(k: MeshKit, h: Hazard, at: Vector3, w: float, high: float, tone: Color, turn: float) -> void:
	var p := PackedVector3Array([at - Vector3(0, 0.05, 0)])
	for i in 3:
		var a := turn + TAU * i / 3.0
		p.append(at + Vector3(cos(a) * w * 0.8, high * (0.95 + 0.14 * i), sin(a) * w * 0.8))
	p.append(at + Vector3(0.03, high * 0.52, 0.02))
	var t := PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 1, 4, 2, 1, 4, 3, 2, 4, 1, 3])
	MeshKit._outward(p, t)
	k.tone = tone
	k.made = MeshKit.M_BLADE
	k.solid(p, t)
	k.made = MeshKit.M_PLAIN
