extends RefCounted
## Bridges along X; the deck is 0.15 m above y = 0, because everybody in the rules walks at ground level: lay the water under
## it as a flat strip. 0 a few planks on trestles over the Nam Rom or a trench, 10 m. 1, 2, 3 the wooden bridge of 1975,
## 24 x 5.2 m: whole, damaged, broken in the middle. It is a picture of speech ("joining the two banks"), no real bridge;
## no flag, no sign on it.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(24.0, 2.6, 5.8)
const SIZES := [Vector3(10, 1.5, 3.8), Vector3(24, 2.6, 5.8), Vector3(24, 2.6, 5.8), Vector3(24, 2.6, 5.8)]
const TRIS := 500
const VARIANTS := 4
const DECK := 0.15


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	if variant == 0:
		_small(k, b)
	else:
		_big(k, b, variant - 1)
	b.flush()


static func _small(k: MeshKit, b: Kit) -> void:
	k.tone = Kit.WOOD_DARK
	for x: float in [-3.3, 0.0, 3.3]:
		for z: float in [-1.75, 1.75]:
			b.post(Vector3(x, -1.5, z), 2.1 + 0.25 * absf(signf(x)), 0.34, 0.15)
		k.beam(Vector3(x, -0.15, -2.0), Vector3(x, -0.15, 2.0), 0.3, 0.3)
	for i in 4:
		k.tone = [Color("a9793f"), Color("94683a"), Color("b98a52"), Color("9c6f3e")][i]
		var z := -1.23 + 0.82 * i
		k.beam(Vector3(-5.0 + 0.3 * (i % 2), 0.05, z), Vector3(4.8 + 0.25 * (i % 3), 0.05, z), 0.75, 0.2)
	for x: float in [-3.3, 0.0, 3.3]:
		b.floor_patch(Kit.WOOD_DARK, Vector3(x, 0.15, 0), 0.16, 3.2)


static func _big(k: MeshKit, b: Kit, state: int) -> void:
	var wood := [Color("a07444"), Color("8a5f36"), Color("b0844e")]
	# beams on rows of piles
	for s: float in [-1.0, 1.0]:
		k.tone = Kit.WOOD_DARK
		if state < 2:
			k.beam(Vector3(-12.0, -0.35, 2.2 * s), Vector3(12.0, -0.35, 2.2 * s), 0.45, 0.5)
		else:
			k.beam(Vector3(-12.0, -0.35, 2.2 * s), Vector3(-2.6 - 0.7 * s, -0.55, 2.2 * s), 0.45, 0.5)
			k.beam(Vector3(12.0, -0.35, 2.2 * s), Vector3(2.9 - 0.6 * s, -0.55, 2.2 * s), 0.45, 0.5)
		for x: float in [-7.6, 0.0, 7.6]:
			if state == 2 and x == 0.0:
				b.post(Vector3(x, -2.0, 2.5 * s), 1.9 + 0.5 * s, 0.5, 0.5, Vector3(0.3 * s, 0, 0))
			else:
				b.post(Vector3(x, -2.0, 2.65 * s), 2.9, 0.5, 0.12)
	# the deck
	k.made = MeshKit.M_WOOD
	for i in 16:
		var x := -11.25 + 1.5 * i
		k.tone = wood[(i * 2 + i / 3) % 3]
		var drop := 0.0
		if state == 1 and i in [5, 10]:
			continue   # planks gone
		if state == 2 and i in [7, 8]:
			continue
		if state == 1 and i == 11:   # a new plank, pale: somebody is mending it
			k.tone = Color("d9a860")
		if state == 1 and i in [6, 13] or state == 2 and i in [5, 11]:   # broken off short
			k.box(Vector3(1.4, 0.22, 3.2), Vector3(x, 0.04, 1.0 if i % 2 == 0 else -1.0), 0.0, 0.05)
			continue
		if state == 2 and i in [6, 9]:   # hanging into the gap
			drop = 0.45 if i == 6 else -0.45
			k.beam(Vector3(x - 0.72, 0.04 - maxf(0.0, -drop), 0.2), Vector3(x + 0.72, 0.04 - maxf(0.0, drop), -0.2), 4.6, 0.22)
			continue
		k.box(Vector3(1.4, 0.22, 5.2), Vector3(x, 0.04, 0.06 * (i % 3 - 1)))
	k.made = MeshKit.M_PLAIN
	# rails
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var x := -11.4 + 4.56 * i
			if state == 1 and i == 3 and s > 0.0:
				continue
			k.tone = Color("5e3d22")
			var lean := 0.0 if state == 0 else 0.22 * (i * 3 % 4 - 1) * s
			if state == 2 and absf(x) < 4.5:
				lean = 0.7 * s
			k.beam(Vector3(x, 0.0, 2.5 * s), Vector3(x, 2.2, 2.5 * s + lean), 0.3, 0.3, Vector3.FORWARD)
		k.tone = wood[2]
		if state == 0:
			k.beam(Vector3(-11.9, 2.0, 2.5 * s), Vector3(11.9, 2.0, 2.5 * s), 0.28, 0.24)
			k.beam(Vector3(-11.9, 1.1, 2.5 * s), Vector3(11.9, 1.1, 2.5 * s), 0.18, 0.2)
		elif state == 1:
			if s > 0.0:
				k.beam(Vector3(-11.9, 2.0, 2.5), Vector3(0.6, 1.95, 2.5), 0.28, 0.24)
				k.beam(Vector3(1.6, 0.5, 2.9), Vector3(7.6, 2.0, 2.55), 0.28, 0.24)
				k.beam(Vector3(7.4, 2.0, 2.5), Vector3(11.9, 2.0, 2.5), 0.28, 0.24)
			else:
				k.beam(Vector3(-11.9, 2.0, -2.5), Vector3(11.9, 2.0, -2.5), 0.28, 0.24)
		else:
			k.beam(Vector3(-11.9, 2.0, 2.5 * s), Vector3(-3.0, 1.6 + 0.2 * s, 2.9 * s), 0.28, 0.24)
			k.beam(Vector3(11.9, 2.0, 2.5 * s), Vector3(3.4, 1.7 - 0.2 * s, 2.9 * s), 0.28, 0.24)
