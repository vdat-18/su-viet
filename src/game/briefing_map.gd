extends Control
## The printed map of the pre-battle briefing: the battlefield in the five inks (docs/ui/07, 2d).
## Usage: var m := BriefingMap.new(); m.b = briefing; add it, then m.refresh(true / false) after every choice.
##   b      the briefing node: run, choice, simple, face, hide_spot, preview_spots(), enemy_dirs(), _t()
##   refresh(animate)  reads the choice and the side goal again; the ally pieces march to their new posts
## Three layers, each redrawn only when its own content changes, and no _process anywhere:
##   Ground (terrain, place to defend) once; Pieces (arrows, villagers, allies, ambush ring) per change and
##   while a march lasts; Top (hero, name, frame) once. Ground and Pieces are clipped to the frame.
## The size comes from the caller; PLATE units on the right and at the bottom hold the misregistered red plate.
## A size with another shape than the battlefield gets paper mounts left and right, like a hanging scroll.

const ART := preload("res://src/game/briefing_art.gd")
const ACCESS := preload("res://src/core/access.gd")

const PLATE := 4.0
const FRAME := 3.0
const GLIDE := 0.40                # whole march, so at most 24 frames at 60 fps
const STAGGER := 0.02              # between the first 8 pieces
const PIECE := GLIDE - STAGGER * 7.0
const ARROW := ART.ARROW_LEN
const HUDDLE := 14.0              # smallest circle of six ally pieces, map units
const HIDING: Array[String] = ["grass", "reeds", "forest"]
const ZONE_ORDER: Array[String] = ["river", "sandbar", "marsh", "road", "stakes", "trench"]
const ZONE_FILL := {"river": UI.WASH_INDIGO, "sandbar": UI.GOLD_LIGHT, "marsh": UI.WASH_JADE, "road": UI.PAPER_DARK,
	"stakes": UI.PAPER_SHADE, "trench": UI.PAPER_SHADE}
const ZONE_EDGE := {"river": UI.INDIGO, "sandbar": UI.INK_SOFT, "marsh": UI.INK_SOFT, "road": UI.INK_SOFT,
	"stakes": UI.INK, "trench": UI.INK}
const MAX_WAVES := 60
const MAX_MARKS := 12              # per hiding place


class Layer extends Control:
	var paint: Callable

	func _draw() -> void:
		paint.call(self)


var b: Variant = null              # the briefing node
var prims := 0                     # draw calls of the last ground print (budget: 250)
var _ground: Layer
var _pieces: Layer
var _top: Layer
var _scale := 0.0                  # world units -> map units
var _from := PackedVector2Array()  # ally posts in world units: where the march starts,
var _to := PackedVector2Array()    # and where it ends
var _posts := PackedVector2Array() # b.preview_spots(); _to spreads them when they would print on top of each other
var _folk := PackedVector2Array()
var _tips := PackedVector2Array()  # enemy arrows, map units
var _dirs := PackedVector2Array()
var _enemies: Array = []           # b.enemy_dirs(), read once
var _ring := false
var _k := 1.0
var _grow := 1.0                   # arrows, 0 = only a tail
var _grow_from := 1.0
var _opened := false
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground = _layer(_paint_ground, true)
	_pieces = _layer(_paint_pieces, true)
	_top = _layer(_paint_top, false)
	resized.connect(_place)


func _layer(paint: Callable, clip: bool) -> Layer:
	var l := Layer.new()
	l.paint = paint
	l.clip_contents = clip
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _ready() -> void:
	_place()


## Read the formation and the side goal again. animate: the allies march from where they stand now; the
## first time they leave the hero's side while the enemy arrows grow.
func refresh(animate: bool) -> void:
	if b == null or b.run == null:
		return
	var run: Variant = b.run
	var spots: Array = b.preview_spots()
	var home: Vector2 = run.player.position
	var now := PackedVector2Array()
	now.resize(spots.size())
	for i in spots.size():
		now[i] = _spot(i) if _opened and i < _to.size() else home
	_from = now
	_posts = PackedVector2Array(spots)
	_ring = str(b.choice) == "ambush" and (b.hide_spot as Vector2).is_finite()
	_aim()
	_folk.clear()
	if not b.simple and run.side != null and str(run.side.get("kind")) == "rescue":
		for f: Dictionary in run.side.folk:
			_folk.append(f["p"])
	if _enemies.is_empty():
		_enemies = b.enemy_dirs()
		_place_arrows()
	_grow_from = _grow if _opened else 0.0
	_opened = true
	if _tween != null:
		_tween.kill()
		_tween = null
	if animate and is_inside_tree() and not ACCESS.reduce_motion():
		_set_k(0.0)
		_tween = create_tween()
		_tween.tween_method(_set_k, 0.0, 1.0, GLIDE)
	else:
		_set_k(1.0)
	_top.queue_redraw()  # the name moves out of the way of the new posts


## In an ambush the allies stand 40 world units around the hiding spot, about 11 on this map: open that circle
## enough to count the pieces.
func _aim() -> void:
	_to = _posts.duplicate()
	if not _ring or _scale <= 0.0:
		return
	var k := maxf(1.0, HUDDLE / (40.0 * _scale))
	for i in _to.size():
		_to[i] = b.hide_spot + (_to[i] - b.hide_spot) * k


func _set_k(v: float) -> void:
	_k = v
	_grow = lerpf(_grow_from, 1.0, ease(v, 0.4))
	_pieces.queue_redraw()


## Where ally i stands right now, in world units.
func _spot(i: int) -> Vector2:
	if _k >= 1.0:
		return _to[i]
	var t := clampf((_k * GLIDE - minf(i, 7.0) * STAGGER) / PIECE, 0.0, 1.0)
	return _from[i].lerp(_to[i], 1.0 - pow(1.0 - t, 3.0))


# ---------------------------------------------------------------- placing
func _place() -> void:
	if b == null or b.run == null or size.x <= PLATE or size.y <= PLATE:
		return
	var world := Vector2(b.run.WW, b.run.WH)
	var room := size - Vector2(PLATE, PLATE)
	_scale = minf(room.x / world.x, room.y / world.y)
	var sheet := (world * _scale).round()
	for l: Layer in [_ground, _pieces, _top]:
		l.position = ((room - sheet) * 0.5).round()
		l.size = sheet
		l.queue_redraw()
	_aim()
	_place_arrows()
	queue_redraw()


## Whole arrows only: one that starts at the edge of the world is pushed in along with its tail.
func _place_arrows() -> void:
	_tips.clear()
	_dirs.clear()
	if _scale <= 0.0:
		return
	var lo := Vector2(14, 14)
	var hi := _ground.size - lo
	for e: Array in _enemies:
		var d: Vector2 = e[1]
		var tip: Vector2 = (e[0] as Vector2) * _scale
		var tail := tip - d * ARROW
		tip += tail.clamp(lo, hi) - tail
		_tips.append(tip.clamp(lo, hi))
		_dirs.append(d)


# ---------------------------------------------------------------- the sheet under the map
func _draw() -> void:
	if _scale <= 0.0:
		return
	var sheet := Rect2(Vector2.ZERO, size - Vector2(PLATE, PLATE))
	var side := _ground.position.x
	if side < 8.0:
		sheet = Rect2(_ground.position, _ground.size)
	if not (ACCESS.high_contrast() or ACCESS.dyslexia()):
		draw_rect(Rect2(sheet.position + Vector2(3, 3), sheet.size), Color(UI.RED, 0.30))
	if side < 8.0:
		return
	# mounts: a scroll hung sideways, with a wooden roller at each end
	draw_rect(sheet, UI.PAPER_DARK)
	var roller := minf(12.0, side * 0.4)
	for x: float in [0.0, sheet.size.x - roller]:
		draw_rect(Rect2(x, 0.0, roller, sheet.size.y), UI.INK_SOFT)
		var inner := x + roller if x == 0.0 else x
		draw_line(Vector2(inner, 0.0), Vector2(inner, sheet.size.y), UI.INK, 2.0)
	if side > 40.0 and not _low():
		_draw_mount(roller, side)
		_draw_mount(sheet.size.x - side, sheet.size.x - roller)
	draw_rect(sheet.grow(-FRAME * 0.5), UI.INK, false, FRAME)


## One column of printed lozenges down the middle of a mount.
func _draw_mount(x0: float, x1: float) -> void:
	var x := (x0 + x1) * 0.5
	var h := size.y - PLATE
	var n := maxi(1, int(h / 34.0))
	var seg := PackedVector2Array()
	for i in n:
		var c := Vector2(x, h * (i + 0.5) / n)
		for r: float in [11.0, 4.0]:
			var p: Array[Vector2] = [c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]
			for j in 4:
				seg.append(p[j])
				seg.append(p[(j + 1) % 4])
	draw_multiline(seg, UI.PAPER_SHADE, 2.0)


# ---------------------------------------------------------------- terrain
func _low() -> bool:
	return bool(Save.get_v("low_fx", false))


func _paint_ground(ci: Control) -> void:
	prims = 0
	if _scale <= 0.0:
		return
	var run: Variant = b.run
	var marks := not _low()
	var waves := PackedVector2Array()
	_rect(ci, Rect2(Vector2.ZERO, ci.size), UI.PAPER)
	if not run.land:
		var y0 := 82.0
		var y1: float = run.WH - 82.0
		if run.has_method("_bank_top"):
			y0 = float(run._bank_top())
			y1 = float(run._bank_bot())
		var water := Rect2(0.0, y0 * _scale, ci.size.x, (y1 - y0) * _scale)
		_rect(ci, water, UI.WASH_INDIGO)
		var banks := PackedVector2Array([water.position, Vector2(water.end.x, water.position.y),
			Vector2(water.position.x, water.end.y), water.end])
		_lines(ci, banks, UI.INDIGO, 2.0)
		_open_waves(water, waves)
	if marks:
		_lines(ci, waves, UI.INDIGO, 2.0)
	var ter: Variant = run.terrain
	if ter != null:
		for t in ZONE_ORDER:
			_zones(ci, ter.zones, [t], ZONE_FILL[t], ZONE_EDGE[t])
			if t == "river" and marks:
				_river_waves(ci, ter.zones)
			elif t == "stakes" and marks:
				_stake_marks(ci, ter.zones)
		_zones(ci, ter.zones, HIDING, UI.JADE, UI.GREEN_DEEP)
		if marks:
			_hiding_marks(ci, ter.zones)
		_solids(ci, ter.solids, marks)
	if run.target != null:
		ART.draw_token(ci, "target", _inside(run.target.position, ci.size))


func _rect(ci: Control, r: Rect2, col: Color) -> void:
	ci.draw_rect(r, col)
	prims += 1


func _lines(ci: Control, seg: PackedVector2Array, col: Color, w: float) -> void:
	if seg.size() >= 2:
		ci.draw_multiline(seg, col, w)
		prims += 1


## Zones of these kinds as one printed shape: all outlines first, then all fills, so zones that touch join up.
func _zones(ci: Control, zones: Array, kinds: Array, fill: Color, edge: Color) -> void:
	for rim: float in [2.0, 0.0]:
		var col := edge if rim > 0.0 else fill
		for z: Dictionary in zones:
			if not kinds.has(str(z["t"])):
				continue
			if str(z["kind"]) == "ell":
				var c: Vector2 = z["c"] * _scale
				var r := Vector2(maxf(float(z["rx"]) * _scale, 4.0) + rim, maxf(float(z["ry"]) * _scale, 4.0) + rim)
				var pts := PackedVector2Array()
				for i in 28:
					pts.append(c + Vector2.from_angle(TAU * i / 28.0) * r)
				ci.draw_colored_polygon(pts, col)
				prims += 1
			else:
				var pts := _thin(z["pts"])
				if pts.size() < 2:
					continue
				var hw := maxf(float(z["hw"]) * _scale, 2.0) + rim
				ci.draw_polyline(pts, col, hw * 2.0)
				ci.draw_circle(pts[0], hw, col)
				ci.draw_circle(pts[pts.size() - 1], hw, col)
				prims += 3


## A world polyline in map units, without the points that lie closer than 6 units.
func _thin(src: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in src.size():
		var p := src[i] * _scale
		if out.is_empty() or out[out.size() - 1].distance_to(p) >= 6.0:
			out.append(p)
		elif i == src.size() - 1 and out.size() > 1:
			out[out.size() - 1] = p
	return out


## A little double crest, the way a woodblock cuts water.
func _crest(c: Vector2, seg: PackedVector2Array, k := 1.0) -> void:
	for s: float in [-6.0, 6.0]:
		var prev := c + Vector2(s - 6.0, 0.0) * k
		for i in range(1, 6):
			var a := PI + PI * i / 5.0
			var p := c + Vector2(s + cos(a) * 6.0, sin(a) * 5.0) * k
			seg.append(prev)
			seg.append(p)
			prev = p


func _open_waves(water: Rect2, seg: PackedVector2Array) -> void:
	var step := Vector2(48.0, 32.0)
	while int(water.size.x / step.x) * int(water.size.y / step.y) > MAX_WAVES:
		step *= 1.1
	var cols := int(water.size.x / step.x)
	var rows := int(water.size.y / step.y)
	var hero := _inside(b.run.player.position, _ground.size)
	for r in rows:
		for c in cols:
			var x := (c + (0.35 if r % 2 == 0 else 0.65)) * water.size.x / cols
			var p := water.position + Vector2(x, (r + 0.55) * water.size.y / rows)
			if absf(p.x - hero.x) > 62.0 or absf(p.y - hero.y) > 16.0:  # calm water behind the hero and the name
				_crest(p, seg)


func _river_waves(ci: Control, zones: Array) -> void:
	var seg := PackedVector2Array()
	var left := MAX_WAVES
	for z: Dictionary in zones:
		if str(z["t"]) != "river":
			continue
		if str(z["kind"]) == "ell":
			if float(z["rx"]) * _scale > 16.0 and float(z["ry"]) * _scale > 8.0 and left > 0:
				_crest(z["c"] * _scale, seg)
				left -= 1
			continue
		if float(z["hw"]) * _scale < 7.0:
			continue
		for p in _along(z["pts"], 48.0, left):
			_crest(p, seg, clampf(float(z["hw"]) * _scale / 20.0, 0.5, 1.0))  # clear of both banks
			left -= 1
	_lines(ci, seg, UI.INDIGO, 2.0)


## Points every `step` map units along a world polyline, at most `most`.
func _along(src: PackedVector2Array, step: float, most: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var walked := step * 0.5
	for i in range(src.size() - 1):
		var p := src[i] * _scale
		var q := src[i + 1] * _scale
		var d := p.distance_to(q)
		while walked <= d and d > 0.0:
			if out.size() >= most:
				return out
			out.append(p.lerp(q, walked / d))
			walked += step
		walked -= d
	return out


## Crossed stakes, as they stand on the battlefield.
func _stake_marks(ci: Control, zones: Array) -> void:
	var seg := PackedVector2Array()
	for z: Dictionary in zones:
		if str(z["t"]) != "stakes":
			continue
		var at := PackedVector2Array()
		if str(z["kind"]) == "ell":
			var r := Vector2(float(z["rx"]), float(z["ry"])) * _scale
			var n := clampi(int((r.x * 2.0 - 6.0) / 11.0), 1, 5)
			for i in n:
				at.append(z["c"] * _scale + Vector2((i - (n - 1) * 0.5) * 11.0, 0.0))
		else:
			at = _along(z["pts"], 13.0, MAX_MARKS)
		for p in at:
			seg.append_array([p + Vector2(-3, 4), p + Vector2(3, -4), p + Vector2(3, 4), p + Vector2(-3, -4)])
	_lines(ci, seg, UI.INK, 2.0)


## Tree dots or grass strokes on the hiding places.
func _hiding_marks(ci: Control, zones: Array) -> void:
	var strokes := PackedVector2Array()
	var dots := PackedVector2Array()
	for z: Dictionary in zones:
		if not HIDING.has(str(z["t"])):
			continue
		var at := PackedVector2Array()
		if str(z["kind"]) == "ell":
			var r := Vector2(float(z["rx"]), float(z["ry"])) * _scale
			var n := clampi(int(r.x * r.y / 70.0), 1, MAX_MARKS)
			for i in n:
				var a := i * 2.39996 + float(int(z["seed"]) % 7)
				at.append(z["c"] * _scale + Vector2.from_angle(a) * sqrt((i + 0.4) / n) * 0.78 * r)
		else:
			at = _along(z["pts"], 20.0, MAX_MARKS)
		if str(z["t"]) == "forest":
			dots.append_array(at)
			continue
		for p in at:
			strokes.append_array([p + Vector2(-3, 3), p + Vector2(-3, -2), p + Vector2(1, 3), p + Vector2(1, -4)])
	_lines(ci, strokes, UI.GREEN_DEEP, 2.0)
	_dots(ci, dots, 2.5, UI.GREEN_DEEP)


## Many small dots in one draw call (six-sided at this size reads as round).
func _dots(ci: Control, at: PackedVector2Array, r: float, col: Color) -> void:
	if at.is_empty():
		return
	var pts := PackedVector2Array()
	var idx := PackedInt32Array()
	for c in at:
		var first := pts.size()
		for i in 6:
			pts.append(c + Vector2.from_angle(TAU * i / 6.0) * r)
		for i in range(1, 5):
			idx.append_array([first, first + i, first + i + 1])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), idx, pts, PackedColorArray([col]))
	prims += 1


func _solids(ci: Control, solids: Array, marks: bool) -> void:
	# walls: pieces that follow each other make one line, so bends have no gaps
	var chain := PackedVector2Array()
	var width := 0.0
	var notches := PackedVector2Array()
	for s: Dictionary in solids:
		if int(s["kind"]) == 0:
			continue
		var p: Vector2 = s["a"] * _scale
		var q: Vector2 = s["b"] * _scale
		var w := clampf(float(s["r"]) * 2.0 * _scale, 4.0, 9.0)
		if chain.is_empty() or chain[chain.size() - 1].distance_to(p) > 0.5 or not is_equal_approx(w, width):
			_wall(ci, chain, width)
			chain = PackedVector2Array([p])
			width = w
		if p.distance_to(q) > 0.5:
			chain.append(q)
		if marks and w >= 6.0:
			_notch(p, q, notches)
	_wall(ci, chain, width)
	_lines(ci, notches, UI.PAPER_LIGHT, 2.0)
	var crowns := PackedVector2Array()
	for s: Dictionary in solids:
		if int(s["kind"]) != 0:
			continue
		var c: Vector2 = s["a"] * _scale
		var r := float(s["r"]) * _scale
		match str(s["t"]):
			"hut":
				r = maxf(r * 0.8, 6.0)
				ci.draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), UI.INK)
				ci.draw_rect(Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0).grow(-2.0), UI.PAPER_DARK)
				prims += 2
			"tree":
				crowns.append(c)
			_:
				r = maxf(r, 5.0)
				ci.draw_circle(c, r, UI.INK)
				ci.draw_circle(c, r - 2.0, UI.PAPER_SHADE)
				prims += 2
	_dots(ci, crowns, 5.0, UI.GREEN_DEEP)


func _wall(ci: Control, chain: PackedVector2Array, w: float) -> void:
	if chain.size() >= 2:
		ci.draw_polyline(chain, UI.INK, w)
		prims += 1


## Short paper dashes along the middle of a wall: reads as masonry, not as a river.
func _notch(p: Vector2, q: Vector2, seg: PackedVector2Array) -> void:
	var d := p.distance_to(q)
	if d < 8.0:
		return
	var n := maxi(1, int(d / 12.0))
	var u := (q - p) / d
	for i in n:
		var c := p + u * d * (i + 0.5) / n
		seg.append(c - u * 2.5)
		seg.append(c + u * 2.5)


# ---------------------------------------------------------------- pieces and the hero
func _inside(world_pos: Vector2, area: Vector2, pad := 14.0) -> Vector2:
	return (world_pos * _scale).clamp(Vector2(pad, pad), area - Vector2(pad, pad))


func _paint_pieces(ci: Control) -> void:
	if _scale <= 0.0:
		return
	if _ring:
		ART.draw_token(ci, "ambush", b.hide_spot * _scale)
	for i in _tips.size():
		ART.draw_token(ci, "enemy", _tips[i], _dirs[i], _grow)
	for p in _folk:
		ART.draw_token(ci, "folk", p * _scale)
	for i in _to.size():
		ART.draw_token(ci, "ally", _spot(i) * _scale)


func _paint_top(ci: Control) -> void:
	if _scale <= 0.0:
		return
	var hero := _inside(b.run.player.position, ci.size)
	ART.draw_token(ci, "hero", hero)
	var text := str(b._t("brief_lg_hero"))
	var font := ACCESS.font(UI.FONT_STRONG, "strong")
	var fs := UI.fs(UI.T_CAPTION)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := _name_spot(hero, Vector2(wide, fs), ci.size) + Vector2(0.0, fs * 0.86)
	ci.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, UI.PAPER_LIGHT)
	ci.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size).grow(-FRAME * 0.5), UI.INK, false, FRAME)


## Top-left corner of the hero's name: of the eight places around the hero, the one inside the frame that covers
## least of what is printed there. Behind the hero wins a tie.
func _name_spot(hero: Vector2, box: Vector2, area: Vector2) -> Vector2:
	var back := Vector2(-signf(b.face.x) if absf(b.face.x) > 0.3 else -1.0, 0.0)
	var frame := Rect2(Vector2.ZERO, area).grow(-FRAME - 3.0)
	var best := Vector2.INF
	var least := INF
	var rank := 0.0
	for d: Vector2 in [back, -back, Vector2.DOWN, Vector2.UP, back + Vector2.UP, back + Vector2.DOWN, Vector2.UP - back, Vector2.DOWN - back]:
		rank += 0.05
		var gap := Vector2(14, 13) if d.x == 0.0 or d.y == 0.0 else Vector2(8, 6)
		var r := Rect2(hero + d * (gap + box * 0.5) - box * 0.5, box)
		if not frame.encloses(r):
			continue
		var cost := rank + _covered(r, area)
		if cost < least:
			least = cost
			best = r.position
	if best.is_finite():
		return best
	return (hero + Vector2(14.0, -box.y * 0.5)).clamp(frame.position, frame.end - box)


## How much a label at `r` would hide: pieces count most, then walls and rocks.
func _covered(r: Rect2, area: Vector2) -> float:
	var cost := 0.0
	if b.run.target != null and r.grow(12.0).has_point(_inside(b.run.target.position, area)):
		cost += 10.0
	for p in _to:
		cost += 3.0 if r.grow(8.0).has_point(p * _scale) else 0.0
	for p in _folk:
		cost += 3.0 if r.grow(10.0).has_point(p * _scale) else 0.0
	for i in _tips.size():
		for t: float in [0.0, 0.5, 1.0]:
			cost += 3.0 if r.grow(8.0).has_point(_tips[i] - _dirs[i] * ARROW * t) else 0.0
	if _ring and r.grow(24.0).has_point(b.hide_spot * _scale):
		cost += 3.0
	if b.run.terrain != null:
		for s: Dictionary in b.run.terrain.solids:
			var p: Vector2 = s["a"] * _scale
			var q: Vector2 = s["b"] * _scale if s.has("b") else p
			for t: float in [0.0, 0.5, 1.0]:
				if r.grow(3.0).has_point(p.lerp(q, t)):
					cost += 0.4
	return cost
