extends RefCounted
## Drawn pieces of the war-council table (docs/ui/07-chuan-bi-tran.md, T1): formation diagrams for the tablets, and the
## counters printed on the briefing map with their legend swatches. Preload this file; it has no class_name.
## Each piece is baked once per look (kit cache in ui_skin.gd) and then costs one textured quad, two for an arrow:
## smooth edges without anti-aliasing, and no new arrays per draw. Ally and enemy follow the colour-blind palette.

const SKIN := preload("res://src/ui/ui_skin.gd")
const Pal := preload("res://src/core/palette.gd")

const FORMATIONS: Array[String] = ["follow", "line", "ambush"]
const TOKENS: Array[String] = ["hero", "ally", "enemy", "target", "folk", "hide", "ambush"]
const DIAGRAM := 48  # units; baked at 96 px
const SWATCH := 24.0

const ARROW_LEN := 52.0  # tail to tip: shaft 34 + head 18
const ARROW_W := 26.0    # head 20 + the paper edge
const EDGE := 3.0        # clear margin around the arrow in its texture
const HEAD := 21.0       # tip to the cut between the shaft quad and the head quad
## Natural size of each counter's texture in units.
const SIZES := {"hero": 24, "ally": 16, "target": 24, "folk": 24, "hide": 24, "ambush": 56}

static var _tok := {}  # kind -> Texture2D in the current palette
static var _tok_mode := ""
static var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _uv := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
static var _white := PackedColorArray([Color.WHITE])


## Picture of a formation for its tablet, enemy to the right. `light`: for the indigo (chosen) face.
## Lays out at 48 x 48 units over 96 x 96 pixels. Null for an unknown kind or a failed bake.
static func formation_tex(kind: String, light: bool) -> Texture2D:
	if not FORMATIONS.has(kind):
		return null
	var key := _hex(UI.PAPER_LIGHT if light else UI.INK)
	var ally := _hex(Pal.pick("ally", UI.JADE))
	var body := ""
	match kind:
		"follow":
			for p: Vector2 in [Vector2(20, 14), Vector2(20, 34), Vector2(10, 8), Vector2(10, 40)]:
				body += _disc(p, 4.0, ally, key)
			body += _disc(Vector2(30, 24), 6.0, _hex(UI.GOLD), key)
		"line":
			for y: float in [6.0, 18.0, 30.0, 42.0]:
				body += _disc(Vector2(33, y), 4.0, ally, key)
			body += "<path d='M42 3V45' stroke='%s' stroke-width='3' stroke-linecap='round'/>" % key
			body += _disc(Vector2(12, 24), 6.0, _hex(UI.GOLD), key)
		"ambush":
			body = "<circle cx='29' cy='19' r='16' fill='none' stroke='%s' stroke-width='%s'/>" % [key, "0" if light else "5"]
			body += "<circle cx='29' cy='19' r='16' fill='none' stroke='%s' stroke-width='2.5'/>" % _hex(UI.GOLD)
			body += "<ellipse cx='29' cy='19' rx='13' ry='10' fill='%s'/>" % _hex(UI.GREEN)  # darker than the men, or they vanish in it
			for p: Vector2 in [Vector2(29, 14), Vector2(22, 21), Vector2(36, 21)]:
				body += _disc(p, 4.0, ally, key)
			body += _disc(Vector2(9, 39), 6.0, _hex(UI.GOLD), key)
	return SKIN._bake("brief|%s|%s|%s" % [kind, key, ally], DIAGRAM, DIAGRAM, body, true)


## Draws one map counter; call it inside `ci`'s _draw. `p` is the centre, except for "enemy": there it is the tip of the
## full arrow, which points along `dir` and reaches ARROW_LEN back. `grow` 0..1: the arrow runs out from its tail,
## the others scale up from their centre.
static func draw_token(ci: CanvasItem, kind: String, p: Vector2, dir := Vector2.RIGHT, grow := 1.0) -> void:
	_put(ci, kind, p, dir, grow, 1.0, ARROW_LEN)


## A painting as a framed print: ink frame, red misprint plate low-right, like the map beside it. Fills its box; what
## does not fit is cut at the sides and, below more than above, at the ends.
static func print_of(t: Texture2D, least: Vector2) -> Control:
	var c := Control.new()
	c.custom_minimum_size = least
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(_print.bind(c, t))
	return c


static func _print(ci: Control, t: Texture2D) -> void:
	var r := Rect2(Vector2.ZERO, ci.size - Vector2(4, 4))
	if r.size.x <= 8.0 or r.size.y <= 8.0:
		return
	if not UI.PARTS._plain():
		ci.draw_rect(Rect2(Vector2(3, 3), r.size), Color(UI.RED, 0.30))
	var whole := t.get_size()
	var part := r.size * minf(whole.x / r.size.x, whole.y / r.size.y)
	var from := 0.15 if part.y > whole.y * 0.55 else 0.4  # a thin strip keeps to the people, not the sky
	ci.draw_texture_rect_region(t, r, Rect2((whole - part) * Vector2(0.5, from), part))
	ci.draw_rect(r.grow(-1.5), UI.INK, false, 3.0)


## Legend swatch, 24 x 24. An unknown kind gives an empty one, so the legend keeps its columns.
static func swatch(kind: String) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(SWATCH, SWATCH)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(_swatch.bind(s, kind))
	return s


static func _swatch(ci: Control, kind: String) -> void:
	var c := ci.size * 0.5
	match kind:
		"enemy":
			_put(ci, kind, c + Vector2(10.5, 0), Vector2.RIGHT, 1.0, 0.75, 21.0)
		"ambush":
			_put(ci, kind, c, Vector2.RIGHT, 1.0, 0.42, 0.0)
		_:
			_put(ci, kind, c, Vector2.RIGHT, 1.0, 1.0, 0.0)


static func _put(ci: CanvasItem, kind: String, p: Vector2, dir: Vector2, grow: float, k: float, length: float) -> void:
	grow = clampf(grow, 0.0, 1.0)
	if grow <= 0.0 or not TOKENS.has(kind):
		return
	var t := _token_tex(kind)
	if t == null:  # no SVG in this build: a plain dot still marks the place
		ci.draw_circle(p, 8.0 * k * grow, UI.INK)
		ci.draw_circle(p, 6.0 * k * grow, _colour(kind))
		return
	if kind == "enemy":
		_arrow(ci, t, p, dir, grow, k, length)
		return
	var sz := Vector2.ONE * float(SIZES[kind]) * k * grow
	ci.draw_texture_rect(t, Rect2(p - sz * 0.5, sz), false)


## Two quads: the shaft stretches, the head keeps its shape.
static func _arrow(ci: CanvasItem, t: Texture2D, tip: Vector2, dir: Vector2, grow: float, k: float, length: float) -> void:
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var tail := tip - d * length
	var run := length * grow
	var hk := k * minf(1.0, run / (HEAD * k))  # the head opens first, then the shaft follows it
	var neck := run - HEAD * hk
	var cut := (EDGE + ARROW_LEN - HEAD) / (ARROW_LEN + EDGE * 2.0)
	if neck > 0.0:
		_slice(ci, t, tail - d * EDGE * k, tail + d * neck, d, ARROW_W * 0.5 * k, 0.0, cut)
	_slice(ci, t, tail + d * neck, tail + d * (run + EDGE * hk), d, ARROW_W * 0.5 * hk, cut, 1.0)


static func _slice(ci: CanvasItem, t: Texture2D, a: Vector2, b: Vector2, d: Vector2, half: float, u0: float, u1: float) -> void:
	var s := d.orthogonal() * half
	_quad[0] = a - s
	_quad[1] = b - s
	_quad[2] = b + s
	_quad[3] = a + s
	_uv[0] = Vector2(u0, 0.0)
	_uv[1] = Vector2(u1, 0.0)
	_uv[2] = Vector2(u1, 1.0)
	_uv[3] = Vector2(u0, 1.0)
	ci.draw_primitive(_quad, _white, _uv, t)


static func _token_tex(kind: String) -> Texture2D:
	var mode := Pal.mode()
	if mode != _tok_mode:
		_tok_mode = mode
		_tok.clear()
	if not _tok.has(kind):
		_tok[kind] = _bake_token(kind)
	return _tok[kind]


static func _colour(kind: String) -> Color:
	match kind:
		"hero", "ambush":
			return UI.GOLD
		"ally":
			return Pal.pick("ally", UI.JADE)
		"enemy":
			return Pal.pick("enemy", UI.RED)
		"target":
			return UI.INDIGO
		"hide":
			return UI.JADE
	return UI.PAPER_LIGHT


static func _bake_token(kind: String) -> Texture2D:
	var c := _hex(_colour(kind))
	var ink := _hex(UI.INK)
	var pale := _hex(UI.PAPER_LIGHT)
	var w := int(SIZES.get(kind, 0))
	var h := w
	var body := ""
	match kind:
		"hero":
			body = _disc(Vector2(12, 12), 9.0, c, ink)
		"ally":
			body = _disc(Vector2(8, 8), 6.0, c, ink)  # the pale eye keeps a jade man visible in a jade forest
			body += "<circle cx='8' cy='8' r='2.4' fill='%s'/>" % pale
		"enemy":  # a brush stroke: split tail, swelling shaft; the pale edge lifts it off water and forest alike
			w = int(ARROW_LEN + EDGE * 2.0)
			h = int(ARROW_W)
			var d := "M3 10.6L8 11.6L4.5 13L8 14.4L3 15.4Q20 17 37 16L36 23L55 13L36 3L37 10Q20 9 3 10.6Z"
			body = "<path d='%s' fill='%s' stroke='%s' stroke-width='4' stroke-linejoin='round'/><path d='%s' fill='%s'/>" % [d, pale, pale, d, c]
		"target":
			body = "<rect x='2' y='2' width='20' height='20' fill='%s'/><rect x='6' y='6' width='12' height='12' fill='none' stroke='%s' stroke-width='2'/>" % [c, pale]
		"folk":
			body = "<path d='M12 4L22 16.5Q12 21.5 2 16.5Z' fill='%s' stroke='%s' stroke-width='2' stroke-linejoin='round'/>" % [c, ink]
		"hide":
			body = "<ellipse cx='12' cy='12' rx='11' ry='9' fill='%s'/>" % c
			body += "<path d='M7 15V9M12 17V11M17 15V9' stroke='%s' stroke-width='2' stroke-linecap='round'/>" % _hex(UI.GREEN_DEEP)
		"ambush":
			body = "<g fill='none'><circle cx='28' cy='28' r='24' stroke='%s' stroke-width='6'/><circle cx='28' cy='28' r='24' stroke='%s' stroke-width='3'/></g>" % [ink, c]
	return SKIN._bake("brieftok|%s|%s" % [kind, c], w, h, body, true)


static func _disc(p: Vector2, r: float, fill: String, key: String) -> String:
	return "<circle cx='%s' cy='%s' r='%s' fill='%s' stroke='%s' stroke-width='2'/>" % [p.x, p.y, r, fill, key]


static func _hex(c: Color) -> String:
	return "#" + c.to_html(false)
