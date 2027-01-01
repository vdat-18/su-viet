extends RefCounted
## Gates. They stand across X in the line of the wall (wall.gd), the way through runs along Z; both faces are finished.
##   0 bamboo, village or canal town (04c)     5 brick, five arches, a low pavilion (Thang Long, 15th century)
##   1 timber with a thatched watch floor      6 brick, one arch, blue-grey roof (Thang Long, 1789)
##   2 Dai La: earth faced with brick, a timber-lined way, a wooden hall with grey tiles
##   3 grey brick, one arch, a wooden hall     7, 8, 9 the leaves of a village rampart gate: whole, cracked, fallen (19b)
##   4 Tay Do: dressed stone, three arches, nothing on top
## Sure: the three arches of Tay Do without a pavilion today, the five of Doan Mon, wood and grey tiles at Dai La.
## Inferred: the shape of the gates of Dai La and of 1010, the flat timber head (Tang fashion). Invented: 0, 1, 7-9 and the
## pavilion of 5. Widened about 1.4 times, so that a soldier of the game can walk through. No writing anywhere.
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Kit := preload("res://src/view3d/build_kit.gd")
const SIZE := Vector3(30.0, 13.0, 8.0)
const SIZES := [Vector3(8, 7.5, 1.6), Vector3(9, 10, 5), Vector3(13, 13, 7), Vector3(24, 15, 7), Vector3(30, 9.5, 8), Vector3(29, 13.5, 8), Vector3(22, 14, 7), Vector3(15, 4.4, 1), Vector3(15, 4.4, 1), Vector3(15, 4, 3)]
const WAY := [5.4, 5.6, 5.6, 5.6, 5.8, 5.2, 5.6, 13.0, 13.0, 13.0]   # metres one can walk through, in the middle
const TRIS := 1200   # 0, 1, 7, 8, 9 stay under 250
const VARIANTS := 10

const TILE_GREY := Color("6b675e")
const TILE_RED := Color("b8562f")
const TILE_BLUE := Color("7d8fa6")
const LACQUER := Color("7c3626")


static func build(k: MeshKit, variant := 0) -> void:
	var b := Kit.new(k)
	match variant:
		0: _bamboo(k, b)
		1: _timber(k, b)
		2: _dai_la(k, b)
		3: _one_arch(k, b, 12.0, Color("8d8a80"), Color("6a675f"), Color("b3ae9f"), TILE_RED, 7.0)
		4: _tay_do(k, b)
		5: _five(k, b)
		6: _one_arch(k, b, 11.0, Color("b8562f"), Color("8a3a22"), Color("e0a873"), TILE_BLUE, 6.6)
		_: _leaves(k, b, variant - 7)
	b.flush()


static func _bamboo(k: MeshKit, b: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		k.tone = Kit.BAMBOO
		for d: Array in [[3.0, 6.6], [3.5, 5.9]]:
			k.tube(PackedVector3Array([Vector3(d[0] * s, -0.3, 0), Vector3(d[0] * s, d[1], 0)]), 0.2, 0.17, 5)
		k.tone = Color("94863a")
		k.beam(Vector3(3.5 * s, 0.2, 0), Vector3(3.9 * s, 3.4, 0), 0.2, 0.2, Vector3.FORWARD)
		# a leaf of split bamboo, pushed open inwards
		var h := Vector3(2.9 * s, 0, 0.1)
		var e := Vector3(2.1 * s, 0, 2.5)
		k.tone = Color("cdb965")
		for y: float in [0.5, 1.7, 2.9]:
			k.beam(h + Vector3(0, y, 0), e + Vector3(0, y, 0), 0.16, 0.16)
		k.beam(e + Vector3(0, 0.2, 0), e + Vector3(0, 3.3, 0), 0.2, 0.2, Vector3.FORWARD)
	k.tone = Kit.BAMBOO
	k.beam(Vector3(-4.0, 5.3, 0), Vector3(4.0, 5.3, 0), 0.26, 0.26)
	k.tone = Kit.STRAW
	b.gable(4.1, 1.0, 5.9, 7.1, 0.3)


static func _timber(k: MeshKit, b: Kit) -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.5, 1.5]:
			k.tone = Kit.WOOD
			k.beam(Vector3(3.5 * s, -0.3, z), Vector3(3.3 * s, 8.0, z), 0.62, 0.62, Vector3.FORWARD)
		k.tone = Color("8f6238")   # a leaf of planks, open
		k.box(Vector3(0.22, 4.4, 2.6), Vector3(2.95 * s, 2.4, 2.9))
		for y: float in [1.0, 3.6]:
			b.plate(Kit.WOOD_DARK, Vector3(2.84 * s, y, 2.9), 2.5, 0.35, Vector3(-s, 0, 0))
			b.plate(Kit.WOOD_DARK, Vector3(3.06 * s, y, 2.9), 2.5, 0.35, Vector3(s, 0, 0))
	k.tone = Kit.WOOD_DARK
	k.box(Vector3(8.6, 0.5, 4.2), Vector3(0, 5.7, 0))
	k.tone = Color("8f6238")
	for z: float in [-1.95, 1.95]:   # the rail of the watch floor
		k.box(Vector3(8.2, 0.9, 0.2), Vector3(0, 6.4, z))
		for i in 5:
			b.plate(Kit.WOOD_DARK, Vector3(-3.2 + 1.6 * i, 6.4, z * 1.05), 0.22, 0.85, Vector3(0, 0, signf(z)))
	k.tone = Kit.STRAW_DARK
	b.gable(4.8, 3.1, 7.6, 9.5, 0.3)
	k.tone = Kit.STRAW
	b.gable(4.5, 2.5, 8.2, 10.2, 0.3)
	k.tone = Kit.STRAW_DARK
	k.beam(Vector3(-4.6, 10.2, 0), Vector3(4.6, 10.2, 0), 0.7, 0.3)


static func _dai_la(k: MeshKit, b: Kit) -> void:
	var h := 6.0
	var hole := [0.0, 3.4, 5.0, 0.0]
	var from := b.mark()
	k.tone = Kit.EARTH
	b.slab(Kit.arched(6.5, 5.7, h, [hole]), -3.4, 3.4)
	b.faces(from, func(p: Vector3, n: Vector3) -> Color:
		return Color("c9a870") if n.y > 0.6 else (Kit.WOOD_DARK if absf(p.x) < 3.5 and absf(n.z) < 0.5 and p.y > -0.2 else Color(0, 0, 0, 0)))
	var brick := Color("a87458")
	for s: float in [-1.0, 1.0]:
		for d: float in [-1.0, 1.0]:   # brick facing at the foot, uneven above
			var z := 3.4 * s
			b.quad(brick, Vector3(3.5 * d, -0.1, z), Vector3(6.45 * d, -0.1, z), Vector3(6.2 * d, 2.1, z), Vector3(3.15 * d, 2.1, z), Vector3(0, 0, s))
			for q: Array in [[3.9, 0.4], [5.1, 0.4], [4.5, 1.0], [5.7, 1.0], [3.9, 1.6], [5.2, 1.6]]:
				b.plate(Color("86503a"), Vector3(q[0] * d, q[1], z), 0.9, 0.3, Vector3(0, 0, s), 0.09)
			for y: float in [3.0, 3.9, 4.8]:
				b.quad(Kit.EARTH_DARK, Vector3(3.2 * d, y, z), Vector3(5.95 * d, y, z), Vector3(5.94 * d, y + 0.14, z), Vector3(3.2 * d, y + 0.14, z), Vector3(0, 0, s))
			b.quad(Kit.EARTH_DARK, Vector3(6.28 * d, 1.5, -3.4), Vector3(6.28 * d, 1.5, 3.4), Vector3(6.22 * d, 1.9, 3.4), Vector3(6.22 * d, 1.9, -3.4), Vector3(d, 0, 0))
		# the frame of the way through
		k.tone = Kit.WOOD
		k.beam(Vector3(-3.3, 5.15, 3.4 * s), Vector3(3.3, 5.15, 3.4 * s), 0.35, 0.5)
		for d: float in [-1.0, 1.0]:
			k.beam(Vector3(3.5 * d, -0.3, 3.4 * s), Vector3(2.75 * d, 5.0, 3.4 * s), 0.5, 0.35, Vector3.FORWARD)
	_hall(k, b, h, 5.2, 2.7, 4, TILE_GREY, Color("4a473f"), 2.5)


## The wooden hall on a gate: floor, railing, posts, lattice between them, a hipped roof.
static func _hall(k: MeshKit, b: Kit, y: float, w: float, d: float, bays: int, tile: Color, dark: Color, tall := 2.6, roof := 2.9) -> void:
	k.tone = Color("c9a870")
	k.box(Vector3(w * 2.0 + 0.7, 0.35, d * 2.0 + 0.7), Vector3(0, y + 0.17, 0))
	k.tone = Color("b98a55")
	k.box(Vector3(w * 1.72, tall, d * 1.6), Vector3(0, y + 0.3 + tall * 0.5, 0))
	k.tone = LACQUER
	for s: float in [-1.0, 1.0]:
		for i in bays + 1:
			k.beam(Vector3(lerpf(-w, w, float(i) / bays) * 0.97, y + 0.2, d * s * 0.97), Vector3(lerpf(-w, w, float(i) / bays) * 0.97, y + 0.3 + tall, d * s * 0.97), 0.3, 0.3, Vector3.FORWARD)
		k.beam(Vector3(-w, y + 0.95, d * s), Vector3(w, y + 0.95, d * s), 0.14, 0.2)
		for i in bays:
			var x := lerpf(-w, w, (i + 0.5) / bays) * 0.86
			b.plate(Kit.HOLE if i == bays / 2 or bays % 2 == 0 and i == bays / 2 - 1 else Color("5c2f22"), Vector3(x, y + 0.3 + tall * 0.52, d * 0.8 * s), w * 1.3 / bays, tall * 0.72, Vector3(0, 0, s))
		b.plate(Color("5c2f22"), Vector3(w * 0.86 * s, y + 0.3 + tall * 0.55, 0), d * 1.0, tall * 0.6, Vector3(s, 0, 0))
	k.tone = dark
	var low := y + 0.3 + tall
	b.hip(w + 1.25, d + 1.25, w * 0.72, low - 0.1, low + roof - 0.25, 0.35, 0.45)
	k.tone = tile
	b.hip(w + 0.95, d + 0.95, w * 0.72, low + 0.28, low + roof, 0.3, 0.5)
	k.tone = dark   # ridge with turned-up ends
	k.beam(Vector3(-w * 0.78, low + roof + 0.05, 0), Vector3(w * 0.78, low + roof + 0.05, 0), 0.4, 0.4)
	for s: float in [-1.0, 1.0]:
		b.post(Vector3(w * 0.78 * s, low + roof, 0), 0.95, 0.42, 0.5, Vector3(0.3 * s, 0, 0))
		for i in 5:   # rows of tiles
			var x := lerpf(-0.62, 0.62, i / 4.0) * w
			b.quad(dark, Vector3(x - 0.08, low + roof - 0.08, 0.2 * s), Vector3(x + 0.08, low + roof - 0.08, 0.2 * s), Vector3(x * 1.14 + 0.08, lerpf(low + 0.28, low + roof, 0.38), (d + 0.95) * 0.5 * s), Vector3(x * 1.14 - 0.08, lerpf(low + 0.28, low + roof, 0.38), (d + 0.95) * 0.5 * s), Vector3.UP, 0.06)
			b.quad(dark, Vector3(x * 1.14 - 0.08, lerpf(low + 0.28, low + roof, 0.38), (d + 0.95) * 0.5 * s), Vector3(x * 1.14 + 0.08, lerpf(low + 0.28, low + roof, 0.38), (d + 0.95) * 0.5 * s), Vector3(x * 1.3 + 0.08, low + 0.4, (d + 0.9) * s), Vector3(x * 1.3 - 0.08, low + 0.4, (d + 0.9) * s), Vector3.UP, 0.1)


## Walls of a masonry gate: brick marks, a pale course, parapet with low teeth on both faces.
static func _masonry(k: MeshKit, b: Kit, half: float, h: float, z: float, holes: Array, tone: Color, dark: Color, pale: Color, teeth: int) -> void:
	k.tone = tone
	var from := b.mark()
	b.slab(Kit.arched(half, half - 0.5, h, holes), -z, z)
	b.faces(from, func(p: Vector3, n: Vector3) -> Color:
		if n.y > 0.6:
			return pale
		if absf(n.z) < 0.5 and absf(p.x) < half - 0.8:
			return dark.darkened(0.25)
		return Color(0, 0, 0, 0))
	for s: float in [-1.0, 1.0]:
		for q: Array in holes:
			b.ring(pale, q, z * s, s, 0.65)
		b.quad(pale, Vector3(-half + 0.5, h - 1.0, z * s), Vector3(half - 0.5, h - 1.0, z * s), Vector3(half - 0.5, h - 0.65, z * s), Vector3(-half + 0.5, h - 0.65, z * s), Vector3(0, 0, s))
		# bricks that show, kept off the arches
		var row := 0
		var y := 0.5
		while y < h - 1.5:
			var x := -half + 1.2 + 0.75 * (row % 3)
			while x < half - 1.0:
				var free := true
				for q: Array in holes:
					if absf(x - q[0]) < q[1] + 1.25 and y < q[2] + q[3] + 0.9:
						free = false
				if free:
					b.plate(dark if (row + int(x * 2.0)) % 3 != 0 else pale, Vector3(x, y, z * s), 0.95, 0.34, Vector3(0, 0, s))
				x += 2.6
			y += 0.95
			row += 1
		if teeth > 0:
			k.tone = tone
			k.box(Vector3(half * 2.0 - 1.0, 0.55, 0.45), Vector3(0, h + 0.27, (z - 0.25) * s))
			for i in teeth:
				k.box(Vector3(0.95, 0.65, 0.45), Vector3(lerpf(-half + 1.1, half - 1.1, float(i) / (teeth - 1)), h + 0.85, (z - 0.25) * s))


static func _one_arch(k: MeshKit, b: Kit, half: float, tone: Color, dark: Color, pale: Color, tile: Color, h: float) -> void:
	_masonry(k, b, half, h, 3.5, [[0.0, 2.8, 3.1, 2.3]], tone, dark, pale, 8)
	_hall(k, b, h, 5.4, 2.3, 5, tile, tile.darkened(0.38), 2.5, 2.9)


static func _tay_do(k: MeshKit, b: Kit) -> void:
	var tone := Color("b9b3a3")
	var dark := Color("8d8577")
	var holes := [[-8.2, 2.9, 3.2, 2.6], [0.0, 2.9, 3.7, 2.8], [8.2, 2.9, 3.2, 2.6]]
	k.tone = tone
	var from := b.mark()
	b.slab(Kit.arched(15.0, 14.5, 8.6, holes), -4.0, 4.0)
	b.faces(from, func(p: Vector3, n: Vector3) -> Color:
		return Color("cfc9b8") if n.y > 0.6 else (Color("6e675b") if absf(n.z) < 0.5 and absf(p.x) < 13.0 else Color(0, 0, 0, 0)))
	k.tone = Color("cfc9b8")   # one long course on top, worn: the pavilion is gone
	k.box(Vector3(29.4, 0.55, 8.4), Vector3(0, 8.6, 0))
	k.tone = tone
	for q: Array in [[-11.8, 2.6, 0.7], [-5.5, 3.4, 0.5], [3.6, 2.8, 0.7], [11.4, 3.6, 0.55]]:
		b.block(Vector3(q[1], q[2], 2.2), Vector3(q[0], 8.85, -2.2), Vector2(0.9, 0.9))
	for s: float in [-1.0, 1.0]:
		var z := 4.0 * s
		for q: Array in holes:   # wedge-shaped stones
			b.ring(Color("d6d0bf"), q, z, s, 0.95)
			var a := Kit.arch(q, 0.0)
			for i in range(1, 6):
				var d := (a[i] - Vector2(q[0], q[2])).normalized()
				var n := Vector2(-d.y, d.x) * 0.06
				var e := a[i] + d * 0.95
				b.quad(dark, Vector3(a[i].x - n.x, a[i].y - n.y, z), Vector3(a[i].x + n.x, a[i].y + n.y, z), Vector3(e.x + n.x, e.y + n.y, z), Vector3(e.x - n.x, e.y - n.y, z), Vector3(0, 0, s), 0.1)
		for row in 8:   # the joints of big blocks: level lines, and uprights between them
			var y := 0.95 + 1.05 * row
			for q: Array in [[-14.8, -12.2], [-4.2, -3.95], [3.95, 4.2], [12.2, 14.8]] if row < 6 else [[-14.5, 14.5]]:
				if q[1] - q[0] > 1.0:
					b.quad(dark, Vector3(q[0], y, z), Vector3(q[1], y, z), Vector3(q[1], y + 0.1, z), Vector3(q[0], y + 0.1, z), Vector3(0, 0, s))
			if y < 8.0:
				for x: float in ([-13.4, 13.9, -4.1, 4.1] if row % 2 == 0 else [-12.9, 13.2]):
					b.plate(dark, Vector3(x, y + 0.55, z), 0.1, 1.0, Vector3(0, 0, s))
				if row >= 5:
					for i in 6:
						b.plate(dark, Vector3(-11.0 + 4.3 * i + (row % 2) * 1.9, y + 0.55, z), 0.1, 0.95, Vector3(0, 0, s))


static func _five(k: MeshKit, b: Kit) -> void:
	var holes := [[-11.2, 1.75, 2.7, 1.6], [-5.9, 1.95, 3.0, 1.9], [0.0, 2.6, 3.4, 2.4], [5.9, 1.95, 3.0, 1.9], [11.2, 1.75, 2.7, 1.6]]
	_masonry(k, b, 14.4, 7.4, 3.9, holes, Color("b0553a"), Color("843722"), Color("d9b48a"), 10)
	_hall(k, b, 7.4, 6.4, 2.5, 5, Color("c96a38"), Color("7c3620"), 1.9, 2.5)


## Two broad leaves of planks between heavy posts, one frame for the three states.
static func _leaves(k: MeshKit, b: Kit, state: int) -> void:
	for s: float in [-1.0, 1.0]:
		k.tone = Kit.WOOD_DARK
		b.post(Vector3(7.0 * s, -0.3, 0), 4.7 if state < 2 or s > 0.0 else 3.2, 0.75, 0.5, Vector3.ZERO if state < 2 else Vector3(0.5 * s, 0, 0.3))
		if state == 2:
			continue
		var was := k.xf
		if state == 1:   # sagging on its hinge
			k.xf = was * Transform3D(Basis(Vector3.BACK, -0.055 * s) * Basis(Vector3.UP, 0.1 * s), Vector3(0.15 * s, -0.05, 0.1))
		for i in 4:
			if state == 1 and (i == 1 and s < 0.0):
				k.tone = Color("c99a5b")   # a plank broken off: pale stump
				b.block(Vector3(1.5, 1.5, 0.3), Vector3((0.95 + 1.62 * i) * s, 0.1, 0), Vector2(0.55, 1.0))
				continue
			k.tone = [Color("8f6238"), Kit.WOOD, Color("9c6f3e"), Color("85592f")][i]
			k.box(Vector3(1.56, 3.3 + 0.12 * (i % 2), 0.3), Vector3((0.95 + 1.62 * i) * s, 1.8, 0))
		k.tone = Kit.WOOD_DARK
		for y: float in [0.85, 2.7]:
			k.box(Vector3(6.5, 0.34, 0.52), Vector3(3.4 * s, y, 0))
		if state == 0:
			k.beam(Vector3(0.5 * s, 0.9, 0), Vector3(6.4 * s, 2.65, 0), 0.3, 0.48, Vector3.FORWARD)
		else:   # cracks
			for q: Array in [[1.2, 1.9], [4.4, 1.6], [5.6, 2.0]]:
				for z: float in [-1.0, 1.0]:
					b.quad(Kit.HOLE, Vector3((q[0] - 0.25) * s, q[1] - 0.8, 0.15 * z), Vector3((q[0] + 0.05) * s, q[1] - 0.1, 0.15 * z), Vector3((q[0] + 0.35) * s, q[1] + 0.7, 0.15 * z), Vector3((q[0] - 0.1) * s, q[1] + 0.1, 0.15 * z), Vector3(0, 0, z))
		k.xf = was
	if state == 0:
		k.tone = Color("c99a5b")   # the bar
		k.box(Vector3(3.6, 0.42, 0.34), Vector3(0, 1.75, 0.34))
	if state == 2:
		for q: Array in [[-4.6, 0.25, 0.5, 0.3, 0.1], [-2.7, 0.12, -0.5, -0.5, -0.04], [-0.4, 0.3, 0.3, 0.15, 0.12], [1.9, 0.1, 0.7, 1.1, 0.0], [4.0, 0.2, -0.4, -0.2, -0.1], [5.6, 0.14, 0.9, 0.6, 0.03]]:
			var i := int(q[0] + 10.0)
			k.tone = [Color("8f6238"), Kit.WOOD, Color("9c6f3e"), Color("c99a5b")][i % 4]
			var d := Vector3(cos(q[3]), q[4], sin(q[3])) * 1.7
			k.beam(Vector3(q[0], q[1], q[2]) - d, Vector3(q[0], q[1], q[2]) + d, 0.9, 0.22)
		for q: Array in [[6.3, 2.0], [6.55, 1.2], [-6.4, 1.1]]:   # stumps still on the hinges
			k.tone = Color("9c6f3e")
			b.block(Vector3(0.9, q[1], 0.3), Vector3(q[0] - 0.4 * signf(q[0]), 0.0, 0.05), Vector2(0.4, 1.0))
