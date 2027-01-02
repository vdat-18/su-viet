extends RefCounted
## A plot of wet rice, 10 x 7 m, low banks round it: 0 left waste (weeds, old stubble), 1 dry and cracked, 2 green in water,
## 3 ripe, the ears hanging. 4-7 = only what grows on 0-3: world/field.gd paints the ground of a plot that lies still.
## Flat ground as in the delta, no terraces. One walks through it: nothing is higher than 1.3 m.
## The rows run along X; plots laid side by side share the look of their banks. Metres of the scene.
const Nature := preload("res://src/view3d/nature_kit.gd")
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(10, 1.4, 7)
const TRIS := 820
const VARIANTS := 8
const BANK := Color("b08a55")
const FLOOR := [Color("94854f"), Color("d2b478"), Color("a5cbb0"), Color("cfa548")]
const COLS := [5, 5, 8, 8]
const ROWS := [4, 3, 5, 5]


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	var stage := variant % 4
	if variant < 4:
		_ground(k, h, stage)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + stage
	var cols: int = COLS[stage]
	var rows: int = ROWS[stage]
	for cz in rows:
		h.drift(0.05 if stage != 1 else 0.02, cz * 0.21)
		for cx in cols:
			var at := Vector3(lerpf(-4.1, 4.1, cx / (cols - 1.0)) + rng.randf_range(-0.2, 0.2) + (0.28 if cz % 2 == 0 else -0.28), 0.0, lerpf(-2.65, 2.65, cz / (rows - 1.0)) + rng.randf_range(-0.14, 0.14))
			var tall := rng.randf_range(0.85, 1.12)
			var turn := rng.randf() * TAU
			var odd := rng.randf()
			if stage < 2 and odd < 0.3:   # nothing wants to grow there
				continue
			match stage:
				0: _tuft(k, h, at, 0.55 * tall, 0.95 * tall, Color("8b9c46") if odd < 0.75 else Color("b89a56"), turn, 4)
				1: _tuft(k, h, at, 0.26, 0.42 * tall, Color("c9a24a"), turn, 3)
				2: _tuft(k, h, at, 0.72, 1.05 * tall, Color("9ed052").lerp(Color("74b840"), odd), turn, 4, 0.36)
				_: _tuft(k, h, at, 0.80, 1.20 * tall, Color("ffd45c").lerp(Color("e0a534"), odd), turn, 4, 0.36)
	h.still()
	k.line = 1.0


## For the plots a rule brings, moves or grows: banks, mud or water of its own.
static func _ground(k: MeshKit, h: Hazard, stage: int) -> void:
	k.line = 0.3
	k.tone = BANK if stage != 2 else Color("9a8450")
	for s: float in [-1.0, 1.0]:
		k.beam(Vector3(4.75 * s, 0.08, -3.5), Vector3(4.75 * s, 0.08, 3.5), 0.6, 0.34)
		k.beam(Vector3(-5, 0.08, 3.22 * s), Vector3(5, 0.08, 3.22 * s), 0.6, 0.34)
	k.line = 0.0
	var up := PackedVector3Array([Vector3.UP])
	h.stroke(PackedVector3Array([Vector3(0, 0.04, -3.2), Vector3(0, 0.04, 3.2)]), up, 9.2, 9.2, FLOOR[stage], 0.0)
	for i in 6:   # grass on the banks
		var s := 1.0 if i % 2 == 0 else -1.0
		_tuft(k, h, Vector3(-3.9 + 1.55 * i, 0.2, 3.22 * s), 0.35, 0.45, Color("7f9a45"), i * 1.3, 3)
	if stage > 1:
		for i in 5:   # the rows, as one sees them from afar
			var z := lerpf(-2.65, 2.65, i / 4.0)
			h.stroke(PackedVector3Array([Vector3(-4.3, 0.05, z), Vector3(4.3, 0.05, z + 0.1)]), up, 0.5, 0.42, Color("7fb166") if stage == 2 else Color("e2ba55"), 0.02)
	if stage == 1:   # cracks
		var rng := RandomNumberGenerator.new()
		rng.seed = 8
		for i in 9:
			var a := Vector3(rng.randf_range(-3.8, 3.8), 0.05, rng.randf_range(-2.4, 2.0))
			h.stroke(PackedVector3Array([a, a + Vector3(rng.randf_range(0.5, 1.0), 0, 0.5), a + Vector3(rng.randf_range(0.2, 1.6), 0, 1.1)]), up, 0.13, 0.06, Color("8a6c3c"), 0.02)


## A clump of rice as it is planted: blades out of one root that bow to all sides, pale at the tips (MeshKit.M_BLADE).
static func _tuft(k: MeshKit, _h: Hazard, at: Vector3, w: float, high: float, tone: Color, turn: float, blades := 5, wide := 0.24) -> void:
	k.made = MeshKit.M_BLADE
	k.line = 0.0
	for i in blades:
		var a := turn + TAU * i / float(blades)
		var out := Vector3(cos(a), 0, sin(a))
		k.tone = tone.lightened(0.10) if i % 2 == 0 else tone.darkened(0.08)
		Nature.blade(k, at + out * 0.05 - Vector3(0, 0.05, 0), at + out * w * 0.95 + Vector3(0, high * (0.86 + 0.09 * (i % 3)), 0), wide, 0.16)
	k.made = MeshKit.M_PLAIN
