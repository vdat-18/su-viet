extends RefCounted
## The flood as a boss. 0: Thuy Tinh, spirit of the water in the legend of Son Tinh and Thuy Tinh (ep01): half of him stands
## out of the crest, after his portrait of the game: crown of waves rimmed with gold, black beard, blue robe crossed with gold
## and red. He is revered in places, so he is stately, never a monster; beaten, the wave sinks and goes back to the east.
## 1: the forest flood of ep25b, mud, trunks and a tree torn out with its roots; no face, nobody in it.
## All looks are invented. Water line at y = 0, metres of the scene.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Hazard := preload("res://src/view3d/hazard_kit.gd")
const Figure := preload("res://src/view3d/figure_kit.gd")
const SIZE := Vector3(16.5, 15, 12)
const TRIS := 1000
const VARIANTS := 2
const ROBE := Color("2e75a0")
const GOLD := Color("f0b62f")
const RED := Color("c8331f")
const BARK := Color("6b4524")
const WOOD := Color("d8b070")
const MAN := 4.3         # he is more than four times a man
const AT := Vector3(0, 3.1, -0.2)


static func build(k: MeshKit, variant := 0) -> void:
	var h := Hazard.new(k)
	if variant == 0:
		_spirit(k, h)
	else:
		_forest(k, h)
	h.still()


static func _spirit(k: MeshKit, h: Hazard) -> void:
	h.drift(0.3, 0.0)
	h.breaker(Vector3(0, -0.4, 1.0), Vector3(13.5, 7.4, 7.4), Color("2f6f8f"), 6, 4, 4)
	for s: float in [-1.0, 1.0]:
		h.drift(0.35, 0.4 + 0.2 * s)
		h.breaker(Vector3(4.6 * s, -0.3, -2.4), Vector3(6.0, 3.8, 4.0), Color("4f8f9a"), 3, 1, 0, Hazard.FOAM, -0.35 * s)
	h.still()
	var from := k._c1.size()
	k.place(_man, AT, MAN)
	var c := k._c1   # both hands are free: he moves like a swordsman (arm up, then down), not like a rower
	for i in range(from + 3, c.size(), 4):
		if c[i] >= 32.0:
			c[i] -= 32.0
	k._c1 = c


static func _man(k: MeshKit) -> void:
	var h := Hazard.new(k)
	Figure.person(k, {"coat": ROBE, "hem": 0.7, "belt": GOLD, "sleeve": ROBE, "cuff": Color("e8eef0"), "skin": Color("ecc294"), "face": true, "beard": true, "hat_kind": "none"}, false)
	k.part(MeshKit.P_TORSO, Figure.HIP)
	k.tone = GOLD   # the crossed collar
	k.beam(Vector3(-0.2, 1.47, -0.2), Vector3(0.12, 1.0, -0.33), 0.13, 0.06, Vector3.BACK)
	k.tone = RED
	k.beam(Vector3(0.2, 1.47, -0.2), Vector3(0.02, 1.2, -0.31), 0.1, 0.05, Vector3.BACK)
	k.part(MeshKit.P_HEAD, Vector3(0, 1.45, 0))
	k.tone = Color("231a1c")
	k.lathe(PackedVector2Array([Vector2(0.29, 1.5), Vector2(0.3, 1.88)]), 7, Vector3(0, 0, 0.1))
	k.tone = GOLD
	k.lathe(PackedVector2Array([Vector2(0.35, 1.78), Vector2(0.38, 1.9)]), 8)
	k.tone = ROBE
	k.lathe(PackedVector2Array([Vector2(0.35, 1.89), Vector2(0.42, 2.12)]), 8)
	k.tone = RED
	k.box(Vector3(0.17, 0.24, 0.1), Vector3(0, 2.0, -0.38), 0.0)
	var hook := PackedVector2Array([Vector2(-0.16, 0), Vector2(0.14, 0), Vector2(0.17, 0.25), Vector2(0.34, 0.3), Vector2(0.28, 0.44), Vector2(0.06, 0.48), Vector2(-0.1, 0.3)])
	for i in 3:   # waves of the crown, each with a white head
		var s: float = [-1.0, 1.0, 1.0][i]
		var at: Vector3 = [Vector3(-0.27, 2.0, 0.0), Vector3(0.27, 2.0, 0.0), Vector3(-0.03, 2.08, 0.02)][i]
		var big := 1.0 if i == 2 else 0.8
		h.cut(hook, at, Vector3(s * big, 0, 0), Vector3(0, big, 0), 0.14, Color("3f8fbf"))
		h.cut(PackedVector2Array([Vector2(0.13, 0.33), Vector2(0.4, 0.24), Vector2(0.33, 0.48), Vector2(0.02, 0.54)]), at, Vector3(s * big, 0, 0), Vector3(0, big, 0), 0.2, Color("f4f0e0"))
	k.tone = Color("231a1c")   # long hair, down his back: nothing may stick out sideways like the cap of a mandarin
	for s: float in [-1.0, 1.0]:   # it belongs to the head: loose cloth would fly out level when he moves
		k.beam(Vector3(0.14 * s, 1.84, 0.3), Vector3(0.3 * s, 1.08, 0.46), 0.3, 0.13, Vector3.BACK)
	k.part(MeshKit.P_BODY)


static func _forest(k: MeshKit, h: Hazard) -> void:
	var mud := Color("8c6638")
	var foam := Color("f0e2bd")
	h.drift(0.35, 0.0)
	h.breaker(Vector3(0, -0.5, 1.4), Vector3(16.5, 10.8, 8.0), mud, 7, 0, 6, foam, 0.0, 0.4)
	_streaks(k, h, Vector3(0, -0.5, 1.4), Vector3(16.5, 10.8, 8.0), mud)
	h.drift(0.35, 0.35)
	h.breaker(Vector3(-3.6, -0.4, -3.0), Vector3(7.4, 4.6, 4.2), mud.lightened(0.13), 4, 0, 0, foam, 0.25)
	h.drift(0.35, 0.7)
	h.breaker(Vector3(4.4, -0.4, -2.6), Vector3(6.4, 3.8, 3.8), mud.lightened(0.13), 4, 0, 0, foam, -0.3)
	# what it carries: three trunks and a whole tree, roots first
	h.drift(0.3, 0.15)
	h.trunk(Vector3(-7.6, 5.6, -0.6), Vector3(-1.4, 7.4, -4.6), 0.75, 0.6, BARK, WOOD, 7)
	h.trunk(Vector3(1.0, 3.6, -5.6), Vector3(7.4, 5.0, -2.6), 0.66, 0.55, Color("7d5630"), WOOD, 7)
	h.drift(0.4, 0.55)
	h.trunk(Vector3(-4.6, 2.2, -6.2), Vector3(-0.6, 3.2, -5.2), 0.5, 0.45, BARK, WOOD, 6)
	h.drift(0.35, 0.8)
	k.tone = BARK
	k.tube(PackedVector3Array([Vector3(1.0, 9.0, -3.4), Vector3(3.6, 10.4, -1.4), Vector3(5.6, 12.0, 1.0)]), 0.75, 0.35, 6)
	for a: Vector3 in [Vector3(-1.5, 0.9, -0.7), Vector3(-1.3, -1.1, -0.5), Vector3(-0.4, 0.3, -1.8), Vector3(0.2, 1.5, -1.0)]:
		k.tube(PackedVector3Array([Vector3(1.3, 9.1, -3.2), Vector3(1.0, 9.0, -3.4) + a]), 0.3, 0.06, 4)
	h.blob(Vector3(6.2, 12.3, 1.4), Vector3(2.5, 1.7, 2.2), Color("3f6b35"), 7, 4)
	h.blob(Vector3(4.4, 12.3, 0.2), Vector3(1.6, 1.2, 1.5), Color("5d8a42"), 6, 3)


## Water that runs up the back of the great wave and down its face: thin strokes of a dry brush, long and short, mostly of
## its own brown; only two are foam. (The even white bars of `breaker` looked like planks from the side.)
static func _streaks(k: MeshKit, h: Hazard, at: Vector3, size: Vector3, mud: Color) -> void:
	var n := 7
	var ribs := []   # the same ribs as breaker()
	for i in n:
		var u := 2.0 * i / (n - 1) - 1.0
		ribs.append([u * size.x * 0.5, size.y * lerpf(0.4, 1.0, sqrt(maxf(0.0, 1.0 - u * u))) * (1.0 if i % 2 == 0 else 0.92), size.z * lerpf(0.6, 1.0, 1.0 - u * u), size.z * 0.34 * u * u])
	var was := k.xf
	k.xf = was * Transform3D(Basis(), at)
	var side := PackedVector2Array(Hazard.CUT)
	var tones := [mud.lightened(0.26), mud.darkened(0.22), Color("ead7ab"), mud.lightened(0.16), mud.darkened(0.14)]
	for i in 10:
		var u := 0.35 + 5.3 * i / 9.0
		var back: Array = [[0.4, 1.2, 2.2], [1.1, 2.1, 3.1, 3.9], [0.7, 1.6, 2.5]][i % 3]
		h.run(side, ribs, back, u, [0.34, 0.2, 0.26][i % 3], tones[i % 5])
		if i % 2 == 0:
			h.run(side, ribs, [9.0, 8.0, 7.2], clampf(u + 0.25, 0.0, n - 1.001), 0.26, tones[(i + 1) % 5])
	k.xf = was
