extends RefCounted
## The river market of ep27, what one guards there: a deck on stilts, 15 x 12 m, y = 0 is the water. The back half under a
## palm-leaf roof, the front open, so that one sees what is at stake: sacks of rice, baskets of fruit, jars, a stall under a
## cloth. 1 = after some blows of the storm: planks and a strip of the roof gone. Sure: markets and houses on posts along the
## canals of the Cuu Long delta. Inferred: the plan. No signboard, no brand, no price, nobody on it. Metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const SIZE := Vector3(15.4, 8.0, 13.0)
const TRIS := 1550
const VARIANTS := 2
const DECK := 1.5
const FRUIT := [Color("e0902a"), Color("d8452a"), Color("f2c81e"), Color("7fa83a")]


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	var h := Hazard.new(k)
	k.tone = Color("5e4127")
	for x: float in [-6.6, -2.2, 2.2, 6.6]:
		for z: float in [-5.0, 0.0, 5.0]:
			k.beam(Vector3(x, -2.2, z), Vector3(x, DECK - 0.1, z), 0.34, 0.34, Vector3.FORWARD)
	var planks := [Color("b98a52"), Color("a9793f"), Color("c49a60"), Color("9c6f3e")]
	k.line = 0.5
	for i in 10:   # planks along X, front to back
		if variant == 1 and i in [7]:
			continue
		k.tone = planks[(i * 3) % 4]
		var z := -5.4 + 1.2 * i
		if variant == 1 and i == 9:
			k.beam(Vector3(-7.4, DECK, z), Vector3(1.2, DECK, z), 1.14, 0.22)
			k.beam(Vector3(2.0, DECK - 0.5, z + 0.3), Vector3(6.4, DECK, z), 1.14, 0.22)
			continue
		k.beam(Vector3(-7.5 + 0.15 * (i % 2), DECK, z), Vector3(7.4 + 0.15 * (i % 3), DECK, z), 1.14, 0.22)
	k.line = 1.0
	# the roof over the back half
	k.tone = Color("6b4a2a")
	for x: float in [-6.2, 0.0, 6.2]:
		for z: float in [-5.2, 0.2]:
			k.beam(Vector3(x, DECK, z), Vector3(x, 4.9, z), 0.26, 0.26, Vector3.FORWARD)
	var was := k.xf
	k.xf = was * Transform3D(Basis(), Vector3(0, 0, -2.5))
	b.thatch(7.4, 3.85, 4.95, 7.4, Color("c7963f"), Color("8a6230"), 6)
	b.flush()
	k.xf = was
	if variant == 1:   # the rafters show
		for i in 3:
			var x := 2.6 + 1.0 * i
			h.stroke(PackedVector3Array([Vector3(x, 7.1, -2.0), Vector3(x + 0.1, 5.3, 0.9)]), PackedVector3Array([Vector3(0, 1, 0.9)]), 0.8, 0.95, Color("3b2416"), 0.3)
			h.stroke(PackedVector3Array([Vector3(x, 7.1, -2.0), Vector3(x + 0.1, 5.3, 0.9)]), PackedVector3Array([Vector3(0, 1, 0.9)]), 0.16, 0.16, Color("b98a52"), 0.36)
	# goods on the open deck
	var y := DECK + 0.11
	for p: Array in [[-5.9, 2.2, 0.2], [-4.6, 2.0, -0.2], [-5.3, 3.5, 1.5], [-5.3, 2.5, 0.8, 0.75]]:
		h.sack(Vector3(p[0], y + 0.44 + (p[3] if p.size() > 3 else 0.0), p[1]), Vector3(0.56, 0.42, 0.9), Color("e2c488") if p[2] > 0.5 else Color("d6b473"), p[2])
	var n := 0
	for p: Vector2 in [Vector2(-2.4, 4.6), Vector2(-0.6, 4.9), Vector2(-1.6, 3.2), Vector2(1.0, 4.4)]:   # fruit in baskets
		k.tone = Color("a9793f")
		k.lathe(PackedVector2Array([Vector2(0.5, 0), Vector2(0.82, 0.62)]), 7, Vector3(p.x, y, p.y))
		h.blob(Vector3(p.x, y + 0.66, p.y), Vector3(0.66, 0.42, 0.66), FRUIT[n], 6, 3)
		n += 1
	k.tone = Color("8a5a30")   # the stall: a table, a striped cloth on four sticks
	k.box(Vector3(3.4, 0.2, 1.7), Vector3(4.7, y + 1.0, 3.0))
	for x: float in [3.2, 6.2]:
		for z: float in [2.3, 3.8]:
			k.beam(Vector3(x, y, z), Vector3(x, 4.3 + (0.5 if z < 3.0 else 0.0), z), 0.14, 0.14, Vector3.FORWARD)
	for i in 4:
		h.blob(Vector3(3.6 + 0.75 * i, y + 1.25, 3.1), Vector3(0.34, 0.26, 0.5), FRUIT[(i + 2) % 4], 5, 3)
	h.drift(0.05, 0.4)
	for i in 5:
		k.tone = Color("c8402a") if i % 2 == 0 else Color("f3e7c4")
		k.beam(Vector3(3.1 + 0.8 * i, 4.85, 2.0), Vector3(3.1 + 0.8 * i, 4.2, 4.3), 0.8, 0.1)
	h.still()
	k.tone = Color("a4572f")   # jars by the post
	for p: Vector2 in [Vector2(2.0, 1.9), Vector2(1.0, 2.3)]:
		k.lathe(PackedVector2Array([Vector2(0.3, 0), Vector2(0.58, 0.55), Vector2(0.5, 0.95), Vector2(0.28, 1.2), Vector2(0.36, 1.35)]), 6, Vector3(p.x, y, p.y))
	k.tone = Color("7d5630")   # steps down to the boats
	k.beam(Vector3(-3.6, -0.5, 7.0), Vector3(-3.6, DECK, 5.8), 1.6, 0.16)
	k.beam(Vector3(7.3, -1.2, 5.6), Vector3(7.3, 3.0, 5.6), 0.26, 0.26, Vector3.FORWARD)   # mooring post
