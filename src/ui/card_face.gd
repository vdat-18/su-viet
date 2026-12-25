class_name CardFace
## Face of an upgrade card (docs/ui/10-the-nang-cap-va-cau-do.md 2a): frame, crown and emblems, all drawn in code.
## Static only; the only state is caches. Rarity is told by shape (lozenge count, inner rule), never by colour alone.

const PAD := 14
const CROWN_H := 60.0
const CROWN_H_TALL := 124.0
const CROWN_H_TIGHT := 44.0
const EMBLEM := 44.0
const EMBLEM_TIGHT := 32.0
const LINE := 2.0
const EMBLEMS: PackedStringArray = ["flame", "wave", "drum", "shadow", "blade", "wind", "heart", "coin", "stake", "shield"]
const TAG_EMBLEM := {"lua": "flame", "song": "wave", "trong": "drum", "bong": "shadow"}
## First match wins: [emblem, [[group, key], ...]]; group "" is the card itself.
const STAT_EMBLEM := [
	["heart", [["", "heal"], ["add", "maxhp"], ["add", "regen"]]],
	["wind", [["mul", "speed"], ["mul", "dash_cd"]]],
	["coin", [["mul", "merit_mul"]]],
	["stake", [["", "stakes"], ["add", "stake_cap"], ["mul", "stake_dmg"], ["add", "prep_bonus"], ["mul", "stuck_bonus"], ["set", "fire_stake"]]],
	["blade", [["mul", "dmg"], ["mul", "melee_r"], ["add", "multishot"], ["add", "pierce"]]],
]

enum { FILL, CUT_LINE, CUT_FILL }  # roles of an emblem part

static var _boxes := {}   # key -> StyleBoxFlat
static var _parts := {}   # emblem -> [[unit-square points, role], ...]
static var _scaled := {}  # "emblem:size" -> the same, in pixels
static var _rays := {}    # crown size and layout -> [[wedge, ...] per emblem]


## Card frame. Every variant has the same content margins, so swapping one for another never moves the content.
static func frame(rarity: String, selected := false) -> StyleBoxFlat:
	var plate := "common" if lozenges(rarity) == 0 else rarity
	var plain := _plain()
	var key := "frame:%s:%s:%s" % [plate, selected, plain]
	if not _boxes.has(key):
		var s := _flat(UI.PAPER_LIGHT, UI.RED if selected else UI.INK, UI.R_M, 4 if selected else 2)
		s.set_content_margin_all(PAD)
		if not plain:  # the second printing plate, slightly off register
			s.shadow_color = Color(UI.INDIGO if plate == "common" else UI.RED, 0.3)
			s.shadow_offset = Vector2(3, 3)
			s.shadow_size = 1
		_boxes[key] = s
	return _boxes[key]


## Inner rule and corner lozenges of a rare or duo card, drawn over the panel's own stylebox.
static func decorate(card: PanelContainer, rarity: String) -> void:
	if lozenges(rarity) > 0:
		card.draw.connect(_draw_rule.bind(card, rarity))


## Picture band at the top of a card. key_digit <= 0: no key chip.
static func crown(u: Dictionary, key_digit: int, h: float = CROWN_H) -> Control:
	var c := Control.new()
	c.name = "Crown"
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_crown.bind(c, inks_of(u), emblems_of(u), key_digit, lozenges(str(u.get("rarity", "common")))))
	return c


## The same picture band in one ink with a chosen emblem (the Steady / Bold blocks).
static func banner(ink: Color, emblem: String, key_digit: int, h: float) -> Control:
	var c := Control.new()
	c.name = "Banner"
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_draw_crown.bind(c, PackedColorArray([ink]), PackedStringArray([emblem]), key_digit, 0))
	return c


## 0 common, 1 rare, 2 duo.
static func lozenges(rarity: String) -> int:
	return {"rare": 1, "duo": 2}.get(rarity, 0)


## One or two emblem names; never empty, whatever the card holds.
static func emblems_of(u: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for tag in _tags(u):
		out.append(TAG_EMBLEM[tag])
	if not out.is_empty():
		return out
	for rule: Array in STAT_EMBLEM:
		for path: Array in rule[1]:
			var group: Variant = u if path[0] == "" else u.get(path[0])
			if group is Dictionary and (group as Dictionary).has(path[1]):
				return PackedStringArray([rule[0]])
	return PackedStringArray(["drum"])


## Crown fills, one per emblem.
static func inks_of(u: Dictionary) -> PackedColorArray:
	var out := PackedColorArray()
	for tag in _tags(u):
		out.append(tag_ink(tag))
	return out if not out.is_empty() else PackedColorArray([tag_ink("")])


static func tag_ink(tag: String) -> Color:
	match tag:
		"lua": return UI.RED
		"song": return UI.INDIGO
		"trong": return UI.GOLD
		"bong": return UI.HUD_BG
	return UI.PAPER_SHADE


## Emblem colour that reads on a crown fill.
static func motif_ink(ground: Color) -> Color:
	return UI.INK if ground == UI.GOLD or ground == UI.PAPER_SHADE else UI.PAPER_LIGHT


## Second ink of a crown: broad rays behind the emblem, always moving the ground away from the emblem's own colour.
static func ray_ink(ground: Color) -> Color:
	match ground:
		UI.GOLD: return Color(UI.GOLD_LIGHT, 0.7)
		UI.PAPER_SHADE: return Color(UI.PAPER_LIGHT, 0.6)
		UI.HUD_BG: return Color(UI.INDIGO, 0.55)
	return Color(UI.HUD_BG, 0.24)


## Draws an emblem into rect (square, centred) from inside a `draw` callback; an unknown kind draws the drum.
## `cut` colours the inner cuts: pass the ground so they look carved out (default: the keyline colour).
## Resets the canvas item's draw transform.
static func draw_emblem(ci: CanvasItem, kind: String, rect: Rect2, fill: Color, line: Color, cut := Color.TRANSPARENT) -> void:
	var side := minf(rect.size.x, rect.size.y)
	if side < 1.0:
		return
	if cut.a == 0.0:
		cut = line
	ci.draw_set_transform(rect.get_center() - Vector2(side, side) * 0.5)
	for part: Array in _emblem(kind, side):
		match part[1]:
			FILL:
				ci.draw_colored_polygon(part[0], fill)
				ci.draw_polyline(part[2], line, LINE, true)
			CUT_FILL:
				ci.draw_colored_polygon(part[0], cut)
			CUT_LINE:
				ci.draw_polyline(part[0], cut, LINE, true)
	ci.draw_set_transform(Vector2.ZERO)


# --- drawing -------------------------------------------------------------------------------------------------------

static func _draw_rule(card: Control, rarity: String) -> void:
	var r := Rect2(Vector2.ZERO, card.size).grow(-6)
	card.draw_style_box(_outline(UI.RED if rarity == "duo" else UI.GOLD, 3), r)
	if _plain():
		return
	r = r.grow(-4)
	for p: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		_lozenge(card, p, 5.0)


static func _draw_crown(c: Control, inks: PackedColorArray, emblems: PackedStringArray, digit: int, marks: int) -> void:
	var w := c.size.x
	var h := c.size.y
	var full := Rect2(Vector2.ZERO, c.size)
	var e := EMBLEM + (h - CROWN_H) * 0.75 if h >= CROWN_H else minf(EMBLEM_TIGHT, h - 8.0)
	c.draw_style_box(_solid(inks[0]), full)
	if inks.size() > 1:
		var lean := h * 0.35
		var top := Vector2(w * 0.5 + lean, 0)
		var foot := Vector2(w * 0.5 - lean, h)
		c.draw_colored_polygon(_half(c.size, true), inks[1])
		_draw_rays(c, inks)
		c.draw_line(top, foot, UI.INK, LINE, true)
	else:
		_draw_rays(c, inks)
	for i in emblems.size():
		var x := _emblem_x(w, i, emblems.size())
		var ground := inks[mini(i, inks.size() - 1)]
		var box := Rect2(Vector2(x - e * 0.5, (h - e) * 0.5), Vector2(e, e))
		draw_emblem(c, emblems[i], box, motif_ink(ground), UI.GOLD if ground == UI.HUD_BG else UI.INK, ground)
	c.draw_style_box(_outline(UI.INK, 2), full)
	if digit > 0:
		var chip := Rect2(8, 8, 28, 28)
		c.draw_style_box(_chip(), chip)
		var f: Font = UI.FONT_STRONG
		var base := chip.get_center().y + (f.get_ascent(UI.T_CAPTION) - f.get_descent(UI.T_CAPTION)) * 0.5
		c.draw_string(f, Vector2(chip.position.x, base), str(digit), HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, UI.T_CAPTION, UI.PAPER)
	for i in marks:
		_lozenge(c, Vector2(w - 18.0 - 20.0 * i, 18.0), 8.0)


static func _emblem_x(w: float, i: int, n: int) -> float:
	return w * 0.5 if n == 1 else w * (0.28 + 0.44 * i)


## The crown's area right (or left) of the slanted cut, with its two rounded corners.
static func _half(size: Vector2, right: bool) -> PackedVector2Array:
	var lean := size.y * 0.35
	var rad := float(UI.R_S)
	var pts := PackedVector2Array([Vector2(size.x * 0.5 + lean, 0)])
	for i in 5:
		pts.append(Vector2(size.x - rad, rad) + Vector2.from_angle(-PI / 2 + PI / 8 * i) * rad)
	for i in 5:
		pts.append(Vector2(size.x - rad, size.y - rad) + Vector2.from_angle(PI / 8 * i) * rad)
	pts.append(Vector2(size.x * 0.5 - lean, size.y))
	if not right:  # the cut is the same after half a turn
		for i in pts.size():
			pts[i] = size - pts[i]
	return pts


## Rays of light behind each emblem, cut once per crown size. Left out in high contrast / easy-read modes.
static func _draw_rays(c: Control, inks: PackedColorArray) -> void:
	if _plain() or c.size.x < 40.0:
		return
	var n := inks.size()
	var key := "%s:%d" % [c.size.round(), n]
	if not _rays.has(key):
		var sets := []
		for i in n:
			var mid := Vector2(_emblem_x(c.size.x, i, n), c.size.y * 0.5)
			var areas := [_half(c.size, i == 1)] if n > 1 else [_half(c.size, false), _half(c.size, true)]
			var cut := []
			for k in 10:
				var a := TAU * k / 10.0 - PI / 2 - PI / 20.0
				var wedge := PackedVector2Array([mid, mid + Vector2.from_angle(a) * c.size.x, mid + Vector2.from_angle(a + PI / 10.0) * c.size.x])
				for area: PackedVector2Array in areas:
					for bit in Geometry2D.intersect_polygons(wedge, area):
						if not Geometry2D.triangulate_polygon(bit).is_empty():  # a sliver cannot be drawn
							cut.append(bit)
			sets.append(cut)
		_rays[key] = sets
	for i in n:
		for pts: PackedVector2Array in _rays[key][i]:
			c.draw_colored_polygon(pts, ray_ink(inks[i]))


## A tapering stroke with a small lozenge on each side of an emblem or a title; call from c's `draw`. Left out where
## there is no room, and in high contrast / easy-read modes.
static func flank(c: Control, mid: Vector2, gap: float, col: Color, longest := 48.0) -> void:
	var reach := minf(longest, c.size.x * 0.5 - gap - 44.0)  # clear of the key chip and the rarity mark
	if reach < 16.0 or _plain():
		return
	for dir: float in [-1.0, 1.0]:
		var a := mid + Vector2(dir * gap, 0)
		c.draw_colored_polygon(_diamond(a, 4.0), col)
		var b := a + Vector2(dir * 8.0, 0)
		c.draw_colored_polygon(PackedVector2Array([b + Vector2(0, -1.5), a + Vector2(dir * reach, 0), b + Vector2(0, 1.5)]), col)


static func _lozenge(ci: CanvasItem, at: Vector2, r: float) -> void:
	ci.draw_colored_polygon(_diamond(at, r), UI.INK)
	ci.draw_colored_polygon(_diamond(at, r - LINE * 1.2), UI.GOLD)


static func _diamond(at: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])


# --- cached boxes ----------------------------------------------------------------------------------------------------

static func _plain() -> bool:
	return UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia()


static func _flat(bg: Color, border: Color, radius: int, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_corner_radius_all(radius)
	s.set_border_width_all(width)
	return s


static func _solid(col: Color) -> StyleBoxFlat:
	var key := "solid:" + col.to_html()
	if not _boxes.has(key):
		_boxes[key] = _flat(col, col, UI.R_S, 0)
	return _boxes[key]


static func _outline(col: Color, width: int) -> StyleBoxFlat:
	var key := "line:%s:%d" % [col.to_html(), width]
	if not _boxes.has(key):
		var s := _flat(col, col, UI.R_S, width)
		s.draw_center = false
		_boxes[key] = s
	return _boxes[key]


static func _chip() -> StyleBoxFlat:
	if not _boxes.has("chip"):
		_boxes["chip"] = _flat(UI.HUD_BG, UI.GOLD, UI.R_S, 2)
	return _boxes["chip"]


## Known tags of a card, at most two.
static func _tags(u: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var tags: Variant = u.get("tags")
	if tags is Array:
		for tag in tags:
			if TAG_EMBLEM.has(str(tag)) and out.size() < 2:
				out.append(str(tag))
	return out


# --- emblem shapes ---------------------------------------------------------------------------------------------------

static func _emblem(kind: String, side: float) -> Array:
	var key := "%s:%d" % [kind, roundi(side)]
	if not _scaled.has(key):
		var out := []
		for part: Array in unit_parts(kind):
			var pts := PackedVector2Array()
			for p: Vector2 in part[0]:
				pts.append(p * roundf(side))
			var closed := pts.duplicate()
			closed.append(pts[0])
			out.append([pts, part[1], closed])
		_scaled[key] = out
	return _scaled[key]


## Shapes in the unit square, baked once.
static func unit_parts(kind: String) -> Array:
	if not EMBLEMS.has(kind):
		kind = "drum"
	if not _parts.has(kind):
		_parts[kind] = _bake(kind)
	return _parts[kind]


static func _bake(kind: String) -> Array:
	match kind:
		"flame":
			return [
				[_bezier([Vector2(0.56, 0.03), Vector2(0.60, 0.26), Vector2(0.88, 0.36), Vector2(0.86, 0.64),
					Vector2(0.84, 0.86), Vector2(0.68, 0.97), Vector2(0.50, 0.97), Vector2(0.30, 0.97), Vector2(0.14, 0.84),
					Vector2(0.14, 0.62), Vector2(0.14, 0.46), Vector2(0.24, 0.38), Vector2(0.27, 0.22), Vector2(0.34, 0.28),
					Vector2(0.37, 0.36), Vector2(0.38, 0.43), Vector2(0.50, 0.32), Vector2(0.56, 0.18), Vector2(0.56, 0.03)]), FILL],
				[_bezier([Vector2(0.52, 0.50), Vector2(0.54, 0.62), Vector2(0.67, 0.66), Vector2(0.65, 0.77),
					Vector2(0.62, 0.90), Vector2(0.40, 0.90), Vector2(0.37, 0.77), Vector2(0.36, 0.66), Vector2(0.50, 0.62),
					Vector2(0.52, 0.50)]), CUT_FILL]]
		"wave":
			var out := []
			for base: float in [0.46, 0.84]:
				var row := PackedVector2Array()
				var cuts := []
				for i in 3:
					var mid := Vector2(0.18 + 0.32 * i, base)
					row.append_array(_arc(mid, Vector2(0.16, 0.32), PI, TAU if i == 2 else TAU - PI / 9, 10 if i == 2 else 9))
					cuts.append([_arc(mid + Vector2(0, 0.02), Vector2(0.07, 0.15), PI, TAU, 9), CUT_LINE])
				row.append_array(PackedVector2Array([Vector2(0.98, base + 0.09), Vector2(0.02, base + 0.09)]))
				out.append([row, FILL])
				out.append_array(cuts)
			return out
		"drum":
			var star := PackedVector2Array()
			for i in 24:
				star.append(Vector2(0.5, 0.5) + Vector2.from_angle(TAU * i / 24.0 - PI / 2) * (0.49 if i % 2 == 0 else 0.25))
			return [[star, FILL], [_disc(Vector2(0.5, 0.5), 0.11), CUT_FILL]]
		"shadow":
			var moon := Geometry2D.clip_polygons(_disc(Vector2(0.48, 0.5), 0.46, 40), _disc(Vector2(0.68, 0.40), 0.37, 40))
			return [[moon[0], FILL]]
		"blade":
			var turn := Transform2D(PI / 4, Vector2.ZERO)
			var spear := PackedVector2Array()
			for p: Vector2 in [Vector2(0, -0.63), Vector2(0.15, -0.36), Vector2(0.15, -0.22), Vector2(0.05, -0.04), Vector2(0.05, 0.6),
					Vector2(-0.05, 0.6), Vector2(-0.05, -0.04), Vector2(-0.15, -0.22), Vector2(-0.15, -0.36)]:
				spear.append(turn * p + Vector2(0.5, 0.5))
			return [[spear, FILL], [PackedVector2Array([turn * Vector2(0, -0.48) + Vector2(0.5, 0.5),
				turn * Vector2(0, -0.12) + Vector2(0.5, 0.5)]), CUT_LINE]]
		"wind":
			return [[_curl(), FILL]]
		"heart":
			var h := PackedVector2Array()
			for i in 40:
				var a := TAU * i / 40.0
				h.append(Vector2(0.5 + 0.029 * 16.0 * pow(sin(a), 3.0),
					0.46 - 0.029 * (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))))
			return [[h, FILL]]
		"coin":
			return [[_disc(Vector2(0.5, 0.5), 0.46), FILL], [PackedVector2Array([Vector2(0.36, 0.36), Vector2(0.64, 0.36),
				Vector2(0.64, 0.64), Vector2(0.36, 0.64)]), CUT_FILL]]
		"stake":
			return [[PackedVector2Array([Vector2(0.5, 0.03), Vector2(0.67, 0.34), Vector2(0.60, 0.97), Vector2(0.40, 0.97),
				Vector2(0.33, 0.34)]), FILL], [PackedVector2Array([Vector2(0.36, 0.38), Vector2(0.64, 0.38)]), CUT_LINE]]
		"shield":
			return [[_bezier([Vector2(0.5, 0.04), Vector2(0.62, 0.13), Vector2(0.76, 0.16), Vector2(0.9, 0.16),
				Vector2(0.92, 0.56), Vector2(0.78, 0.84), Vector2(0.5, 0.97), Vector2(0.22, 0.84), Vector2(0.08, 0.56),
				Vector2(0.1, 0.16), Vector2(0.24, 0.16), Vector2(0.38, 0.13), Vector2(0.5, 0.04)]), FILL],
				[_disc(Vector2(0.5, 0.48), 0.13), CUT_FILL]]
	return []


## Cloud curl: a spiral ribbon that opens into a tail to the right and tapers to a point.
static func _curl() -> PackedVector2Array:
	var mid := PackedVector2Array()
	for i in 29:
		var t := i / 28.0
		mid.append(Vector2(0.43, 0.45) + Vector2.from_angle(PI / 2 + TAU * 1.1 * (1.0 - t)) * lerpf(0.09, 0.37, t))
	mid.append_array(PackedVector2Array([Vector2(0.62, 0.81), Vector2(0.80, 0.76), Vector2(0.97, 0.64)]))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := mid.size()
	for i in n:
		var dir := (mid[mini(i + 1, n - 1)] - mid[maxi(i - 1, 0)]).normalized().orthogonal()
		var half := 0.055 * minf(1.0, (n - 1 - i) / 3.0)
		left.append(mid[i] + dir * half)
		if half > 0.0:
			right.append(mid[i] - dir * half)
	right.reverse()
	left.append_array(right)
	return left


## Closed run of cubic curves: start, then (control, control, end) for each; the last end (= start) is left out.
static func _bezier(p: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in range(0, p.size() - 1, 3):
		for i in 8:
			out.append((p[s] as Vector2).bezier_interpolate(p[s + 1], p[s + 2], p[s + 3], i / 8.0))
	return out


static func _disc(mid: Vector2, r: float, n := 24) -> PackedVector2Array:
	return _arc(mid, Vector2(r, r), 0.0, TAU * (n - 1) / n, n)


static func _arc(mid: Vector2, r: Vector2, from: float, to: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(mid + Vector2.from_angle(lerpf(from, to, i / float(n - 1))) * r)
	return out
