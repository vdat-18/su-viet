extends RefCounted
## Small boats of the people, and the two boats with a crew of modern times. All break in two at z = 0 like the war ships.
## Sure: a dugout poled through the marsh (ep06, Toan thu); the three-plank boat of the south, bow and stern nearly alike.
## Inferred: the arched mat roof in the 11th and 18th centuries, the clothes of the French of 1858, the long-tail motor.
## The hero stands on HERO_AT of 0, 1 and 3 (ep22: our boat is 1).
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Ship := preload("res://src/view3d/ship_kit.gd")
const Nature := preload("res://src/view3d/nature_kit.gd")
const SIZE := Vector3(1.9, 2.0, 8.2)
const SIZES := [Vector3(1.2, 1.2, 8.2), Vector3(1.6, 1.3, 6.4), Vector3(2.0, 2.6, 7.4), Vector3(2.2, 1.6, 7.6), Vector3(2.3, 1.6, 8.2)]
const TRIS := 1500    # 3 and 4, with their crews; 0-2 stay below 600
const VARIANTS := 5   # 0 dugout, 1 three-plank boat, 2 boat with a mat roof, 3 rescue boat (ep27), 4 landing boat of 1858
const HERO_AT := Vector3(0.0, 0.3, -0.9)
const WOOD := Color("9a6a34")
const DARK := Color("5e3d17")
const PALE := Color("c99a5b")


static func build(k: MeshKit, variant := 0) -> void:
	match variant:
		0: _dugout(k)
		1: _three_planks(k)
		2: _roofed(k)
		3: _rescue(k)
		4: _landing(k)


static func _dugout(k: MeshKit) -> void:
	var s := Ship.new(k, [[-4.1, 0.16, 0.95, 0.06, 0.45], [-3.0, 0.5, 0.6, 0.25, -0.18], [0.0, 0.62, 0.48, 0.34, -0.26], [3.0, 0.5, 0.58, 0.25, -0.18], [4.0, 0.2, 0.85, 0.08, 0.35]], 0.34)
	s.hull(Color("7a5230"), Color("d9ae6e"))
	s.strake(Color("a9743a"), 0.74, 0.98, -3.6, 3.6)   # the cut edge of the log, paler
	s.strake(DARK, 0.1, 0.42, -3.6, 3.6)
	s.planks(-2.9, -0.05, 0.9, PALE, Color("b98a52"))
	s.planks(0.05, 2.9, 0.9, PALE, Color("b98a52"))
	s.flush()
	k.tone = Color("d9b774")   # a bundle of stores under a mat
	k.box(Vector3(0.7, 0.4, 1.0), Vector3(0, 0.5, 0.75), 0.15)
	k.soft = 0.8
	Nature.crew(k, [[0, 0.2, 2.5, 0, {"coat": Color("cf9257"), "sash": Color("2b3a67"), "legs": Color("cf9257"), "hat": "band", "hat_tone": Color("b8321f"), "held": "pole"}]], 1.35)
	k.soft = 0.0


static func _three_planks(k: MeshKit) -> void:
	var s := Ship.new(k, [[-3.2, 0.34, 1.0, 0.18, 0.5], [-2.3, 0.72, 0.68, 0.45, -0.12], [0.0, 0.88, 0.52, 0.58, -0.2], [2.3, 0.72, 0.66, 0.45, -0.12], [3.1, 0.36, 0.96, 0.18, 0.5]], 0.32)
	s.hull(WOOD)
	s.strake(Color("c08a4a"), 0.56, 0.98, -3.1, 3.0)   # the side plank above the bottom one
	s.strake(DARK, 0.48, 0.55, -3.0, 2.9)
	s.ribs([-1.6, 1.5], DARK)
	s.planks(-2.6, -0.05, 0.5, Color("b98a52"), Color("d2a468"))
	s.planks(0.05, 2.6, 0.5, Color("b98a52"), Color("d2a468"))
	s.flush()
	k.tone = Color("7a5230")
	for z: float in [-2.1, 0.7, 2.3]:
		k.box(Vector3(s.rib(z)[1] * 2.0 + 0.06, 0.1, 0.28), Vector3(0, s.rib(z)[2] - 0.02, z))
	k.tone = Color("c7963f")   # two round baskets
	k.cylinder(0.26, 0.38, Vector3(-0.3, 0.25, 0.38), 6, 0.34)
	k.soft = 0.8
	k.place(Nature.man.bind({"skin": Color("dfa671"), "coat": Color("6b4a34"), "legs": Color("4a3626"), "hat": "band", "hat_tone": Color("b8321f")}), Vector3(0, 0.2, 1.7), 1.4)
	k.soft = 0.0
	for d: float in [-1.0, 1.0]:
		Nature.oar(k, s.gun(1.1, d, 0.05), d, 1.9)


static func _roofed(k: MeshKit) -> void:
	var s := Ship.new(k, [[-3.7, 0.4, 1.2, 0.2, 0.6], [-2.4, 0.86, 0.75, 0.55, -0.15], [0.0, 1.0, 0.6, 0.65, -0.28], [2.4, 0.9, 0.75, 0.55, -0.15], [3.6, 0.5, 1.25, 0.25, 0.6]], 0.3)
	s.hull(Color("7d5630"))
	s.strake(DARK, 0.1, 0.5, -3.5, 3.4)
	s.strake(Color("b98a52"), 0.72, 0.9, -3.5, 3.4)
	s.planks(-3.1, -1.5, 0.45, Color("b98a52"), Color("d2a468"))
	s.planks(1.7, 3.1, 0.45, Color("b98a52"), Color("d2a468"))
	for a: Array in [[-1.7, -0.02], [0.02, 1.7]]:
		Nature.mat_roof(k, s, a[0], a[1], 0.98, 0.62, 1.35, Color("c7963f"), Color("9c7434"), 2)
	s.patch(Color("2b1d14"), Vector3(-0.8, 0.66, -1.71), Vector3(0.8, 0.66, -1.71), Vector3(0.46, 1.8, -1.71), Vector3(-0.46, 1.8, -1.71), Vector3.FORWARD, 0.03)
	s.patch(Color("2b1d14"), Vector3(-0.8, 0.66, 1.71), Vector3(0.8, 0.66, 1.71), Vector3(0.46, 1.8, 1.71), Vector3(-0.46, 1.8, 1.71), Vector3.BACK, 0.03)
	s.flush()
	k.tone = Color("d9b774")
	k.ball(0.42, Vector3(0.1, 0.8, -2.4), 6, 3, 0.8)
	k.soft = 0.8
	Nature.crew(k, [[0, 0.45, 2.7, 0, {"coat": Color("84502c"), "legs": Color("4a3626"), "hat": "cone", "hat_tone": Color("e6c67c"), "held": "pole"}]], 1.3)
	k.soft = 0.0


static func _rescue(k: MeshKit) -> void:
	var s := Ship.new(k, [[-3.8, 0.5, 1.35, 0.25, 0.7], [-2.5, 1.0, 0.95, 0.65, -0.1], [0.0, 1.1, 0.75, 0.75, -0.25], [2.5, 1.02, 0.8, 0.7, -0.15], [3.6, 0.85, 0.95, 0.55, 0.3]], 0.35)
	s.hull(Color("3f7f95"))
	s.strake(Color("e6d2a5"), 0.66, 0.84, -3.7, 3.5)
	s.strake(DARK, 0.05, 0.4, -3.5, 3.4)
	s.planks(-3.0, -0.05, 0.55, Color("b98a52"), Color("d2a468"))
	s.planks(0.05, 3.2, 0.55, Color("b98a52"), Color("d2a468"))
	s.flush()
	k.tone = Color("e0762c")
	s.rail(-3.5, 3.4, 0.16, 0.14, 0.05)
	k.tone = Color("c9a86a")   # bags of earth for the dyke
	for p: Array in [[-0.38, 0.55, 0.75, 0.2], [0.42, 0.55, 0.8, -0.1], [0.0, 0.85, 0.8, 0.5], [-0.4, 0.55, -2.35, 0.1], [0.35, 0.55, -2.3, -0.3]]:
		k.box(Vector3(0.72, 0.34, 0.5), Vector3(p[0], p[1], p[2]), 0.12, p[3])
	k.tone = Color("e0762c")   # a life ring on the bow
	k.lathe(PackedVector2Array([Vector2(0.42, 0.0), Vector2(0.42, 0.14)]), 8, Vector3(0, 1.0, -3.0))
	k.tone = Color("f4ead0")
	k.lathe(PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.2, 0.17)]), 6, Vector3(0, 1.0, -3.0))
	k.tone = Color("4a4f57")   # the long-tail motor at the stern
	k.box(Vector3(0.42, 0.5, 0.55), Vector3(0.45, 1.25, 3.45), 0.08)
	k.beam(Vector3(0.45, 1.2, 3.6), Vector3(0.6, -0.1, 5.0), 0.09, 0.09)
	k.beam(Vector3(0.45, 1.35, 3.3), Vector3(0.2, 1.5, 2.6), 0.07, 0.07)
	var vest := {"skin": Color("dfa671"), "coat": Color("5b4a78"), "plates": Color("e0762c"), "legs": Color("2f3440"), "hat": "leaf", "hat_tone": Color("ecd9a4"), "held": "pole"}
	var two := vest.duplicate()
	two.merge({"coat": Color("7a4a2c"), "hat": "band", "hat_tone": Color("f4ead0"), "held": "none"}, true)
	k.soft = 0.8
	Nature.crew(k, [[-0.1, 0.45, 2.4, 0, two], [0.35, 0.45, -1.6, 7, vest]], 1.3)
	k.soft = 0.0


## Longboat of the fleet: rowed by sailors, soldiers between them with bayonets fixed. No flag.
static func _landing(k: MeshKit) -> void:
	var s := Ship.new(k, [[-4.1, 0.14, 1.35, 0.05, 0.3], [-3.1, 0.75, 1.0, 0.3, -0.3], [0.0, 1.2, 0.78, 0.55, -0.42], [2.9, 0.95, 0.95, 0.45, -0.3], [4.0, 0.62, 1.2, 0.25, 0.25]], 0.4)
	s.hull(Color("e8e0cc"))
	s.strake(Color("2b2b30"), 0.78, 0.99, -3.9, 3.9)
	s.strake(Color("7a4630"), 0.0, 0.34, -3.5, 3.8)
	Nature.floor_(s, -3.4, 3.8, Color("a87742"))
	s.planks(-3.0, -0.05, 0.9, Color("b98a52"), Color("d2a468"))
	s.planks(0.05, 3.5, 0.9, Color("b98a52"), Color("d2a468"))
	s.flush()
	k.tone = Color("8a5a30")
	for z: float in [-1.75, 1.95]:
		k.box(Vector3(s.rib(z)[1] * 2.0 - 0.1, 0.1, 0.3), Vector3(0, s.rib(z)[2] - 0.04, z))
	var sailor := {"skin": Color("dcae80"), "coat": Color("f0e8d4"), "legs": Color("f0e8d4"), "sash": Color("2a3350"), "hat": "boater", "hat_tone": Color("d9b15a")}
	var marine := {"skin": Color("dcae80"), "coat": Color("2a3350"), "legs": Color("d9d2bd"), "hem": 0.5, "sash": Color("f0e8d4"), "hat": "kepi", "hat_tone": Color("f4eedd"), "held": "musket"}
	k.soft = 0.8
	Nature.rowers(k, s, [-1.2, 1.1, 2.5], sailor, 0.38, 1.9)
	k.soft = 0.0
	k.soft = 0.8
	Nature.crew(k, [[0.0, 0.4, -2.6, 0, marine], [0.45, 0.4, -0.35, 7, marine], [-0.45, 0.4, 0.4, 1, marine]], 1.3)
	k.soft = 0.0
	k.tone = Color("8a5a30")   # the rudder
	k.box(Vector3(0.1, 1.5, 0.45), Vector3(0, 0.55, 4.2))
