extends RefCounted
## Tô màu (colouring): the palette, the line drawings and the fill / undo rules. No nodes, no Save.
## A picture is a list of closed regions in a SIZE canvas, painted back to front: a tap fills the
## topmost region under it. Region: {poly: PackedVector2Array, lines: Array (decoration only)}.
## A fill state is an Array with one palette index per region, BLANK = not coloured yet.

const SIZE := Vector2(900, 600)
const BLANK := -1
## [ui key of the colour name, colour]
const PALETTE := [
	["tm_c_red", Color("d7342a")], ["tm_c_orange", Color("f08a24")], ["tm_c_yellow", Color("f7d038")],
	["tm_c_lime", Color("9ccf4a")], ["tm_c_green", Color("2f8f4e")], ["tm_c_sky", Color("8fd0f0")],
	["tm_c_blue", Color("2f62b8")], ["tm_c_purple", Color("8452a8")], ["tm_c_pink", Color("f29bbb")],
	["tm_c_brown", Color("8c5a2f")], ["tm_c_grey", Color("a8a29a")], ["tm_c_white", Color("ffffff")],
]
const PICTURES := ["drum", "lotus", "boat", "pagoda", "lantern"]
const STEP := 10.0  # sampling step for anchors()


static func blank_state(n: int) -> Array:
	var out: Array = []
	out.resize(n)
	out.fill(BLANK)
	return out


## Colour one region. Records an undo step; false when nothing changed.
static func paint(state: Array, history: Array, region: int, colour: int) -> bool:
	if region < 0 or region >= state.size() or colour < 0 or colour >= PALETTE.size() or state[region] == colour:
		return false
	history.append(state.duplicate())
	state[region] = colour
	return true


static func clear(state: Array, history: Array) -> bool:
	if state.count(BLANK) == state.size():
		return false
	history.append(state.duplicate())
	state.fill(BLANK)
	return true


static func undo(state: Array, history: Array) -> bool:
	if history.is_empty():
		return false
	var old: Array = history.pop_back()
	for i in state.size():
		state[i] = old[i]
	return true


## Topmost region under a point of the canvas, -1 outside the picture.
static func region_at(list: Array, p: Vector2) -> int:
	for i in range(list.size() - 1, -1, -1):
		if Geometry2D.is_point_in_polygon(p, list[i]["poly"]):
			return i
	return -1


## One point well inside the visible part of every region (keyboard cursor). Each entry is
## {pos, room}: room is how far the point is from another region, in canvas units (0 = hidden).
static func anchors(list: Array) -> Array:
	var cols := int(SIZE.x / STEP)
	var rows := int(SIZE.y / STEP)
	var grid := PackedInt32Array()
	grid.resize(cols * rows)
	for y in rows:
		for x in cols:
			grid[y * cols + x] = region_at(list, Vector2(x + 0.5, y + 0.5) * STEP)
	var out: Array = []
	for i in list.size():
		out.append({"pos": Vector2(-1, -1), "room": 0.0})
	for y in rows:
		for x in cols:
			var id := grid[y * cols + x]
			if id < 0:
				continue
			var r := 1
			while r < 8 and _same(grid, cols, rows, x, y, r, id):
				r += 1
			if r * STEP > float(out[id]["room"]):
				out[id] = {"pos": Vector2(x + 0.5, y + 0.5) * STEP, "room": r * STEP}
	return out


static func _same(grid: PackedInt32Array, cols: int, rows: int, x: int, y: int, r: int, id: int) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var qx: int = x + dx * r
			var qy: int = y + dy * r
			if qx < 0 or qy < 0 or qx >= cols or qy >= rows or grid[qy * cols + qx] != id:
				return false
	return true


## The next part for an arrow key, -1 at the edge. Left / right walk the parts in order of their x,
## up / down in order of their y, so either pair of arrows reaches every part.
static func neighbour(points: Array, from: int, dir: Vector2) -> int:
	var major := 0 if dir.x != 0.0 else 1
	var forward := dir[major] > 0.0
	var here := _rank(points, from, major)
	var best := -1
	var best_rank := Vector3.ZERO
	for i in points.size():
		if float(points[i]["room"]) <= 0.0:
			continue
		var r := _rank(points, i, major)
		if (r > here if forward else r < here) and (best < 0 or (r < best_rank if forward else r > best_rank)):
			best = i
			best_rank = r
	return best


static func _rank(points: Array, i: int, major: int) -> Vector3:
	var p: Vector2 = points[i]["pos"]
	return Vector3(p[major], p[1 - major], i)


# ---- drawings -----------------------------------------------------------------------------------

static func regions(id: String) -> Array:
	match id:
		"drum": return _drum()
		"lotus": return _lotus()
		"boat": return _boat()
		"pagoda": return _pagoda()
		"lantern": return _lantern()
	return []


static func _r(poly: PackedVector2Array, lines: Array = []) -> Dictionary:
	return {"poly": poly, "lines": lines}


static func _pts(xy: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		out.append(Vector2(xy[i], xy[i + 1]))
	return out


static func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return _pts([x, y, x + w, y, x + w, y + h, x, y + h])


static func _oval(cx: float, cy: float, rx: float, ry: float, n: int = 48) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(Vector2(cx + rx * cos(a), cy + ry * sin(a)))
	return out


static func _star(c: Vector2, points: int, outer: float, inner: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		out.append(c + Vector2.from_angle(-PI * 0.5 + PI * i / points) * (outer if i % 2 == 0 else inner))
	return out


## A pointed leaf / petal from `base` to `tip`, `width` across at the middle.
static func _petal(base: Vector2, tip: Vector2, width: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := (tip - base).orthogonal().normalized() * width
	for s: float in [1.0, -1.0]:
		var a := base if s > 0 else tip
		var b := tip if s > 0 else base
		var ctrl := (base + tip) * 0.5 + side * s
		for i in 16:
			var t := i / 16.0
			out.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
	return out


## Face of a Dong Son bronze drum: star, rings, flying Lac birds.
static func _drum() -> Array:
	var c := Vector2(450, 300)
	var out: Array = [_r(_rect(0, 0, 900, 600))]
	for radius: float in [295.0, 260.0, 190.0, 160.0]:
		var lines: Array = []
		if radius == 295.0:  # saw-tooth border
			var zig := PackedVector2Array()
			for i in 145:
				zig.append(c + Vector2.from_angle(TAU * i / 144.0) * (265.0 if i % 2 == 0 else 290.0))
			lines.append(zig)
		if radius == 190.0:
			for i in 32:
				var p := c + Vector2.from_angle(TAU * i / 32.0) * 175.0
				var ring := _oval(p.x, p.y, 8, 8, 12)
				ring.append(ring[0])
				lines.append(ring)
		out.append(_r(_oval(c.x, c.y, radius, radius, 96), lines))
	out.append(_r(_star(c, 12, 150.0, 76.0)))
	out.append(_r(_oval(c.x, c.y, 50, 50)))
	# six birds flying round the wide ring (drawn head first, then turned into place)
	var bird := [62, -6, 26, -9, 12, -17, -4, -33, -30, -37, -16, -17, -24, -9, -64, -22, -52, 0, -64, 22,
		-24, 9, -16, 17, -30, 37, -4, 33, 12, 17, 26, 9, 36, 3]
	for i in 6:
		var a := TAU * i / 6.0 - PI * 0.5
		var turn := Transform2D(a + PI * 0.5, Vector2(0.92, 0.92), 0.0, c + Vector2.from_angle(a) * 225.0)
		out.append(_r(turn * _pts(bird), [turn * _pts([-18, 0, 20, 0])]))
	return out


static func _lotus() -> Array:
	var out: Array = [
		_r(_rect(0, 0, 900, 380)),                                   # sky
		_r(_oval(770, 95, 62, 62)),                                  # sun
		_r(_rect(0, 380, 900, 220), [_pts([40, 430, 150, 430]), _pts([700, 410, 840, 410]), _pts([380, 570, 520, 570])]),
		_r(_rect(430, 340, 40, 180)),                                # stem
	]
	for pad: Array in [[190, 500, 170, 66], [720, 495, 160, 62]]:
		var leaf := _oval(pad[0], pad[1], pad[2], pad[3])
		var veins: Array = []
		for k in [4, 12, 20, 28, 36, 44]:
			veins.append(PackedVector2Array([Vector2(pad[0], pad[1]), Vector2(pad[0], pad[1]).lerp(leaf[k], 0.82)]))
		out.append(_r(leaf, veins))
	var base := Vector2(450, 365)
	for tip: Array in [[180, 270, 100], [720, 270, 100], [260, 130, 108], [640, 130, 108], [450, 45, 130]]:
		out.append(_r(_petal(base, Vector2(tip[0], tip[1]), tip[2])))
	for tip: Array in [[250, 320, 90], [650, 320, 90], [450, 180, 140]]:
		out.append(_r(_petal(Vector2(450, 400), Vector2(tip[0], tip[1]), tip[2])))
	# a bud on its own stalk
	out.append(_r(_rect(748, 300, 32, 170)))
	out.append(_r(_petal(Vector2(763, 320), Vector2(763, 190), 62), [_pts([763, 315, 763, 215])]))
	return out


static func _boat() -> Array:
	var waves: Array = []
	for x0: float in [40.0, 380.0, 700.0]:
		var w := PackedVector2Array()
		for i in 25:
			w.append(Vector2(x0 + i * 6.0, 565.0 + sin(i * PI / 4.0) * 7.0))
		waves.append(w)
	return [
		_r(_rect(0, 0, 900, 380)),                                                          # sky
		_r(_oval(100, 90, 58, 58)),                                                         # sun
		_r(_pts([0, 380, 0, 270, 110, 170, 200, 260, 290, 210, 420, 380])),                 # mountains
		_r(_pts([520, 380, 640, 220, 720, 280, 800, 180, 900, 260, 900, 380])),
		_r(_oval(760, 90, 90, 38)),                                                         # cloud
		_r(_rect(0, 380, 900, 220), waves),                                                 # water
		_r(_rect(432, 60, 32, 380)),                                                        # mast
		_r(_pts([464, 62, 575, 88, 464, 124])),                                             # pennant
		_r(_pts([432, 90, 360, 140, 290, 230, 255, 380, 432, 380]), [_pts([383, 124, 432, 150]), _pts([325, 180, 432, 230]), _pts([276, 280, 432, 310])]),
		_r(_pts([464, 140, 550, 180, 625, 270, 655, 380, 464, 380]), [_pts([464, 195, 568, 195]), _pts([464, 285, 634, 300])]),
		_r(_pts([150, 390, 250, 420, 650, 420, 770, 375, 710, 500, 600, 530, 300, 530, 200, 490])),  # hull
		_r(_pts([200, 450, 250, 465, 650, 465, 735, 440, 715, 485, 640, 500, 260, 500, 215, 480])),  # hull band
		_r(_pts([762, 556, 692, 516, 706, 556, 692, 596])),                                 # fish tail
		_r(_petal(Vector2(740, 556), Vector2(870, 556), 70), [_oval(838, 548, 5, 5, 10)]),  # fish
	]


## One Pillar Pagoda (Chua Mot Cot), standing in its lotus pond.
static func _pagoda() -> Array:
	return [
		_r(_rect(0, 0, 900, 430)),                                                  # sky
		_r(_oval(130, 100, 56, 56)),                                                # sun
		_r(_oval(745, 110, 100, 42)),                                               # cloud
		_r(_oval(108, 375, 100, 105)),                                               # trees
		_r(_oval(788, 365, 104, 115)),
		_r(_rect(0, 430, 900, 170), [_pts([60, 470, 180, 470]), _pts([650, 580, 800, 580])]),  # pond
		_r(_rect(415, 350, 70, 200)),                                               # the one pillar
		_r(_pts([415, 450, 285, 355, 340, 355, 415, 405])),                         # brackets
		_r(_pts([485, 450, 615, 355, 560, 355, 485, 405])),
		_r(_rect(250, 325, 400, 36), [_pts([300, 325, 300, 361]), _pts([600, 325, 600, 361])]),  # floor
		_r(_rect(295, 210, 310, 115)),                                              # walls
		_r(_rect(415, 235, 70, 90), [_pts([450, 235, 450, 325])]),                  # door
		_r(_rect(325, 248, 60, 52), [_pts([355, 248, 355, 300]), _pts([325, 274, 385, 274])]),
		_r(_rect(515, 248, 60, 52), [_pts([545, 248, 545, 300]), _pts([515, 274, 575, 274])]),
		_r(_pts([190, 150, 235, 195, 290, 210, 610, 210, 665, 195, 710, 150, 700, 230, 620, 245, 280, 245, 200, 230])),  # eaves
		_r(_pts([235, 195, 330, 140, 380, 95, 520, 95, 570, 140, 665, 195, 610, 210, 290, 210]), [_pts([380, 105, 340, 205]), _pts([450, 98, 450, 205]), _pts([520, 105, 560, 205])]),  # roof
		_r(_oval(450, 72, 28, 28)),                                                 # ornament
		_r(_oval(170, 530, 95, 36)),                                                # lily pads
		_r(_oval(720, 505, 90, 34)),
		_r(_petal(Vector2(170, 525), Vector2(90, 470), 40)),
		_r(_petal(Vector2(170, 525), Vector2(250, 470), 40)),
		_r(_petal(Vector2(170, 530), Vector2(170, 435), 36)),
	]


## Mid-Autumn star lantern with the full moon.
static func _lantern() -> Array:
	var c := Vector2(450, 270)
	var star := _star(c, 5, 245.0, 105.0)
	var out: Array = [
		_r(_rect(0, 0, 900, 600)),                                   # night sky
		_r(_oval(125, 125, 85, 85)),                                 # moon
		_r(_oval(795, 525, 95, 48)),                                # cloud
		_r(_star(Vector2(780, 100), 5, 55, 28)),                     # little stars
		_r(_star(Vector2(100, 380), 5, 55, 28)),
		_r(_rect(432, 330, 36, 260)),                                # stick
		_r(_oval(c.x, c.y, 235, 235, 72)),                           # hoop
		_r(_oval(c.x, c.y, 190, 190, 72)),
		_r(star),
	]
	for i in 5:  # each arm of the star is its own piece around the centre
		out.append(_r(PackedVector2Array([star[(i * 2 + 9) % 10], star[i * 2], star[i * 2 + 1]])))
	out.append(_r(_oval(c.x, c.y, 62, 62)))
	for x: float in [245.0, 655.0]:  # tassels
		out.append(_r(_pts([x - 14, 420, x + 14, 420, x + 38, 520, x - 38, 520]), [_pts([x - 12, 450, x - 22, 520]), _pts([x, 450, x, 520]), _pts([x + 12, 450, x + 22, 520])]))
		out.append(_r(_oval(x, 415, 24, 24)))
	return out
