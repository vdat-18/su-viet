extends RefCounted
## Battle HUD plates, bars and icons baked into ONE shared atlas texture. A StyleBoxFlat with a border or a
## drawn polygon is a draw call of its own (plus a buffer), so the old top bar alone cost ~17 draws; every
## baked piece here is a plain textured quad of the same texture, and the HUD pieces that follow each other
## in the tree merge into one draw. Pieces are rendered once from SVG (ThorVG), so no per-frame cost.

const HudIcons := preload("res://src/game/hud_icons.gd")
const AW := 1024   # boxes and buttons are baked at 2x (see BAKE): 1024 x 640 x 4 = 2.5 MB
const AH := 640
const BAKE := 2.0  # texture px per destination px of boxes and buttons
const PAD := 2     # transparent gap around every piece so linear filtering cannot pull in a neighbour

static var _img: Image
static var _tex: ImageTexture
static var _cache := {}     # key -> Rect2i (region of the atlas, padding excluded)
static var _x := PAD
static var _y := PAD
static var _row := 0
static var _dirty := false


static func _ensure() -> void:
	if _img == null:
		_img = Image.create(AW, AH, false, Image.FORMAT_RGBA8)
		_tex = ImageTexture.create_from_image(_img)


## Renders `svg` (natural size w x h px) at `scale` into the atlas; returns its region, or an empty Rect2i when
## the atlas is full or the SVG failed (callers then fall back to the drawn version).
static func _bake(key: String, svg: String, w: int, h: int, scale: float = 1.0) -> Rect2i:
	_ensure()
	if _cache.has(key):
		return _cache[key]
	var pw := int(ceil(w * scale))
	var ph := int(ceil(h * scale))
	if _x + pw + PAD > AW:
		_x = PAD
		_y += _row + PAD
		_row = 0
	if _y + ph + PAD > AH:
		return Rect2i()
	var im := Image.new()
	if im.load_svg_from_string(svg, scale) != OK or im.get_width() < 1:
		return Rect2i()
	if im.get_format() != Image.FORMAT_RGBA8:
		im.convert(Image.FORMAT_RGBA8)
	im.fix_alpha_edges()   # clear pixels are black: between two pixels they gave every edge a dirty seam
	var r := Rect2i(_x, _y, im.get_width(), im.get_height())
	_img.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), r.position)
	_x += r.size.x + PAD
	_row = maxi(_row, r.size.y)
	_cache[key] = r
	_dirty = true
	return r


## Call once after the HUD is built: uploads the atlas if anything was baked.
static func flush() -> void:
	if _dirty and _tex != null:
		_tex.update(_img)
		_dirty = false


static func _hex(c: Color) -> String:
	return "#" + c.to_html(false)


static func _rrect(x: float, y: float, w: float, h: float, r: float) -> String:
	r = minf(r, minf(w, h) * 0.5)
	return "M%f,%f H%f A%f,%f 0 0 1 %f,%f V%f A%f,%f 0 0 1 %f,%f H%f A%f,%f 0 0 1 %f,%f V%f A%f,%f 0 0 1 %f,%f Z" % [
		x + r, y, x + w - r, r, r, x + w, y + r, y + h - r, r, r, x + w - r, y + h, x + r, r, r, x, y + h - r, y + r, r, r, x + r, y]


## Same look as UI.box(bg, border, radius, bw, pad): a rounded plate with an inner border, as a nine-patch of the atlas.
static func box(bg: Color, border: Color, radius: int = 12, bw: int = 2, pad: int = 12) -> StyleBox:
	var key := "box|%s|%s|%d|%d" % [bg.to_html(true), border.to_html(true), radius, bw]
	var n := radius * 2 + 4
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>" % [n, n]
	svg += "<path d='%s' fill='%s' fill-opacity='%f'/>" % [_rrect(bw, bw, n - bw * 2, n - bw * 2, radius - bw), _hex(bg), bg.a]
	if bw > 0:
		svg += "<path fill-rule='evenodd' d='%s %s' fill='%s' fill-opacity='%f'/>" % [_rrect(0, 0, n, n, radius), _rrect(bw, bw, n - bw * 2, n - bw * 2, radius - bw), _hex(border), border.a]
	svg += "</svg>"
	var r := _bake(key, svg, n, n, BAKE)
	if r.size.x == 0:
		var s := UI.box(bg, border, radius, bw, pad)
		return s
	var s := AtlasBox.new()
	s.tex = _tex
	s.region = Rect2(r)
	s.ts = BAKE
	s.ml = radius
	s.mt = radius
	s.mr = radius
	s.mb = radius
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


# ---- lacquer (docs/ui/20-3d-dep.md, "Giao diện"): red-brown son mai, one gold hairline inside the edge, scooped corners with a stud
const LACQUER := Color("3d1a12")       # cockroach-wing brown; on bright grass a plate of it is as dark as the black one was
const LACQUER_DEEP := Color("1f0d09")  # wells and edges
const LACQUER_A := 0.88
const HAIR := Color("e2b24a")


## Outline of a board of side `n` with its four corners scooped out (radius c), `d` units inside the edge.
static func _scoop(n: float, c: float, d: float) -> String:
	var r := c + d
	var x := sqrt(r * r - d * d)
	var m := n - d
	return "M%f,%f H%f A%f,%f 0 0 0 %f,%f V%f A%f,%f 0 0 0 %f,%f H%f A%f,%f 0 0 0 %f,%f V%f A%f,%f 0 0 0 %f,%f Z" % [
		x, d, n - x, r, r, m, x, n - x, r, r, n - x, m, x, r, r, d, n - x, x, r, r, x, d]


## The board every plate of the HUD is cut from. `a`: how much of it covers the field; `line`: with its hairline and studs.
static func board(pad: int = 10, a: float = LACQUER_A, line := true) -> StyleBox:
	var n := 34.0
	var c := 7.0
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='34' height='34'>"
	svg += "<path d='%s' fill='%s' fill-opacity='%f'/>" % [_scoop(n, c, 0.0), _hex(LACQUER), a]
	if line:
		svg += "<path d='%s' fill='none' stroke='%s' stroke-width='1'/>" % [_scoop(n, c, 0.5), _hex(LACQUER_DEEP)]
		svg += "<path d='%s' fill='none' stroke='%s' stroke-width='1.2'/>" % [_scoop(n, c, 2.6), _hex(HAIR)]
		for at: Vector2 in [Vector2(3, 3), Vector2(n - 3.0, 3), Vector2(3, n - 3.0), Vector2(n - 3.0, n - 3.0)]:
			svg += "<circle cx='%f' cy='%f' r='2' fill='%s' stroke='%s' stroke-width='1'/>" % [at.x, at.y, _hex(HAIR), _hex(LACQUER_DEEP)]
	svg += "</svg>"
	var r := _bake("board|%f|%d" % [a, int(line)], svg, int(n), int(n), BAKE)
	if r.size.x == 0:
		return UI.box(Color(LACQUER, a), Color(UI.GOLD, 0.85 if line else 0.0), 8, 1 if line else 0, pad)
	var s := _atlas_box(r, 14.0)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


## A lacquer plate. kind "" and "rim": with its gold hairline; "bare": without, a little lighter (hint strip). "rim" and
## "bare" turn opaque in the high-contrast and dyslexia modes, "" always keeps the see-through fill.
static func plate(child: Control, kind: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := 0.78 if kind == "bare" else LACQUER_A
	if kind != "" and (UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia()):
		a = 1.0
	p.add_theme_stylebox_override("panel", board(12 if kind == "bare" else 10, a, kind != "bare"))
	p.add_child(child)
	return p


## The well a bar runs in: deep lacquer in a gold hairline, which stays in sight round the fill.
static func bar_track() -> StyleBox:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='20' height='20'>"
	svg += "<path d='%s' fill='%s' fill-opacity='0.94'/>" % [_rrect(0, 0, 20, 20, 6), _hex(LACQUER_DEEP)]
	svg += "<path fill-rule='evenodd' d='%s %s' fill='%s' fill-opacity='0.8'/></svg>" % [_rrect(1, 1, 18, 18, 5), _rrect(2, 2, 16, 16, 4), _hex(HAIR)]
	var r := _bake("bar_track", svg, 20, 20, BAKE)
	return box(Color(LACQUER_DEEP, 0.94), HAIR, 6, 1, 0) if r.size.x == 0 else _atlas_box(r, 8.0)


## Fill of a bar, 3 units inside its well: three flat inks like a print, `stripe` along the top (a lighter `color` when it is
## transparent) and a darker line along the bottom.
static func bar_fill(color: Color, stripe: Color = Color.TRANSPARENT) -> StyleBox:
	if stripe.a <= 0.0:
		stripe = color.lerp(UI.PAPER_LIGHT, 0.4)
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='20' height='20'>"
	svg += "<path d='%s' fill='%s'/>" % [_rrect(3, 3, 14, 14, 3.5), _hex(color)]
	svg += "<path d='M3.3,5 A3.5,3.5 0 0 1 6.5,3 H13.5 A3.5,3.5 0 0 1 16.7,5 Z' fill='%s'/>" % _hex(stripe)
	svg += "<path d='M3.3,15 A3.5,3.5 0 0 0 6.5,17 H13.5 A3.5,3.5 0 0 0 16.7,15 Z' fill='%s'/></svg>" % _hex(color.lerp(LACQUER_DEEP, 0.35))
	var r := _bake("bar|%s|%s" % [color.to_html(true), stripe.to_html(true)], svg, 20, 20, BAKE)
	return box(color, UI.INK, 8, 2, 0) if r.size.x == 0 else _atlas_box(r, 8.0)


static func _atlas_box(r: Rect2i, margin: float) -> AtlasBox:
	var s := AtlasBox.new()
	s.tex = _tex
	s.region = Rect2(r)
	s.ts = BAKE
	s.ml = margin
	s.mt = margin
	s.mr = margin
	s.mb = margin
	s.content_margin_left = 0.0
	s.content_margin_right = 0.0
	s.content_margin_top = 0.0
	s.content_margin_bottom = 0.0
	return s


# ---- sprites: small ornaments and state marks, plus the discs and rings of the thumb buttons
## White, tint with modulate: loz (its ink keyline darkens with the tint), loz_open, drum, disc, ring4, ring2.
## Own colours: loz_done (jade with a tick), coin_done, coin_now, coin_todo, crest (faces right).
const SPRITES: Array[String] = ["disc", "ring4", "ring2", "drum_l", "drum", "coin_done", "coin_now", "coin_todo", "loz", "loz_open", "loz_done", "crest"]
const DISC_TILE := 184.0   # disc, ring4 and ring2: tile size, and the outer radius inside it
const DISC_R := 90.0
static var _sprites_baked := false
static var _icons_baked := false


static func _star(c: float, points: int, outer: float, inner: float) -> String:
	var d := ""
	for i in points * 2:
		var v := Vector2(c, c) + Vector2.from_angle(PI * i / points - PI * 0.5) * (outer if i % 2 == 0 else inner)
		d += "%s%f,%f " % ["M" if i == 0 else "L", v.x, v.y]
	return d + "Z"


static func _ring_svg(c: float, r: float, w: float, col: String) -> String:
	return "<circle cx='%f' cy='%f' r='%f' fill='none' stroke='%s' stroke-width='%f'/>" % [c, c, r, col, w]


## [svg body, width, height, bake scale]
static func _sprite_def(key: String) -> Array:
	var ink := _hex(UI.INK)
	var loz := "<path d='M7,1.4 L12.6,7 L7,12.6 L1.4,7 Z' fill='%s' stroke='%s' stroke-width='2' stroke-linejoin='round'/>"
	match key:
		"disc":
			return ["<circle cx='92' cy='92' r='90' fill='#ffffff'/>", 184, 184, 1.0]
		"ring4":
			return [_ring_svg(92, 88, 4, "#ffffff"), 184, 184, 1.0]
		"ring2":
			return [_ring_svg(92, 89, 2, "#ffffff"), 184, 184, 1.0]
		"drum":
			return [_ring_svg(12, 10.5, 2, "#ffffff") + "<path d='%s' fill='#ffffff'/>" % _star(12, 8, 8.4, 3.4), 24, 24, BAKE]
		"drum_l":   # the face of a Dong Son drum: rim, bead band, inner rule, 14-ray star
			var d := _ring_svg(28, 26, 2.6, "#ffffff") + _ring_svg(28, 18.6, 1.4, "#ffffff")
			for i in 28:
				var v := Vector2(28, 28) + Vector2.from_angle(TAU * i / 28.0) * 22.0
				d += "<circle cx='%f' cy='%f' r='1.25' fill='#ffffff'/>" % [v.x, v.y]
			return [d + "<path d='%s' fill='#ffffff'/>" % _star(28, 14, 16.4, 6.6), 56, 56, BAKE]
		"coin_done":
			return ["<path fill-rule='evenodd' d='M9,1 A8,8 0 1 1 8.99,1 Z M6.5,6.5 V11.5 H11.5 V6.5 Z' fill='%s' stroke='%s' stroke-width='2' stroke-linejoin='round'/>" % [_hex(UI.GOLD), ink], 18, 18, BAKE]
		"coin_now":
			return [_ring_svg(9, 7.3, 3, _hex(UI.GOLD_LIGHT)) + "<circle cx='9' cy='9' r='2.6' fill='%s'/>" % _hex(UI.GOLD_LIGHT), 18, 18, BAKE]
		"coin_todo":
			return [_ring_svg(9, 7.6, 2, _hex(UI.PAPER_SHADE)), 18, 18, BAKE]
		"loz":
			return [loz % ["#ffffff", ink], 14, 14, BAKE]
		"loz_open":
			return [loz.replace("fill='%s'", "fill='none'") % "#ffffff", 14, 14, BAKE]
		"loz_done":
			return ["<path d='M7,0.4 L13.6,7 L7,13.6 L0.4,7 Z' fill='%s'/><path d='M4.4,7.2 L6.4,9.2 L9.8,5.2' fill='none' stroke='%s' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'/>" % [_hex(UI.JADE_LIGHT), ink], 14, 14, BAKE]
		"crest":   # a woodblock wave: the back rises from the left and curls over to the right
			return ["<path d='M0.5,15.5 C2.5,11.5 1.8,1 8,0.8 C11.6,0.7 13.7,3.4 13.3,6.6 C12.2,4.9 10.2,4.6 9.2,6 C7.8,8 9.6,12.6 13.5,15.5 Z' fill='%s'/>" % _hex(UI.PAPER_LIGHT), 14, 16, BAKE]
	return []


## Atlas region of a sprite; empty when the key is unknown or the atlas is full (the caller then draws its own
## fallback). The first call bakes the whole set, big tiles first, so they share one row of the atlas.
static func sprite(key: String) -> Rect2i:
	if not _sprites_baked:
		_sprites_baked = true
		for k in SPRITES:
			var d := _sprite_def(k)
			var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>%s</svg>" % [d[1], d[2], d[0]]
			_bake("sprite|" + k, svg, d[1], d[2], d[3])
		flush()
	return _cache.get("sprite|" + key, Rect2i())


## Atlas region of "i_<name>", a picture of hud_icons.gd. All are baked on the first call, so none is uploaded in mid-fight.
static func _picture(key: String) -> Rect2i:
	if not _icons_baked:
		_icons_baked = true
		var inks := {"k": _hex(UI.INK), "p": _hex(UI.PAPER_LIGHT), "g": _hex(UI.GOLD), "r": "#c43a26", "j": _hex(UI.JADE), "b": "#9db4d8", "d": _hex(UI.PAPER_SHADE)}
		var n := HudIcons.SIZE
		for k: String in HudIcons.ART:
			_bake("sprite|i_" + k, "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>%s</svg>" % [n, n, str(HudIcons.ART[k]).format(inks)], n, n, BAKE)
		flush()
	return _cache.get("sprite|" + key, Rect2i())


## True when the HUD can draw this picture.
static func has_picture(name: String) -> bool:
	return HudIcons.ART.has(name) and _picture("i_" + name).size.x > 0


## A picture as a control of its own, `size` units wide.
static func picture(name: String, size: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_meta("pic", name)
	c.draw.connect(func(): draw_sprite(c, "i_" + str(c.get_meta("pic")), Rect2(0, 0, size, size)))
	return c


## Draws a sprite stretched over `rect`; false when it has no region. `flip` mirrors it left to right (tide crest).
static func draw_sprite(ci: CanvasItem, key: String, rect: Rect2, modulate: Color = Color.WHITE, flip: bool = false) -> bool:
	if key == "drum" and rect.size.x > 40.0:
		key = "drum_l"   # the thumb button is big enough for the full drum face
	var src := _picture(key) if key.begins_with("i_") else sprite(key)
	if src.size.x == 0:
		return false
	if flip:
		rect.size.x = -rect.size.x   # a negative width mirrors the quad in place
	ci.draw_texture_rect_region(_tex, rect, Rect2(src), modulate)
	return true


## disc, ring4 or ring2 with its outer edge exactly at radius `r` around `p`.
static func draw_round(ci: CanvasItem, key: String, p: Vector2, r: float, modulate: Color = Color.WHITE) -> bool:
	var h := r * DISC_TILE * 0.5 / DISC_R
	return draw_sprite(ci, key, Rect2(p - Vector2(h, h), Vector2(h, h) * 2.0), modulate)


## Same as UI.icon: the polygons of UI._icon_parts, baked at 2x so they stay smooth when the window is bigger.
static func icon(kind: String, size: float = 28.0) -> Control:
	var S := 2.0
	var pad := 2.0
	var key := "icon|%s|%d" % [kind, int(size)]
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>" % [int(ceil(size + pad * 2.0)), int(ceil(size + pad * 2.0))]
	for part: Array in UI._icon_parts(kind):
		var pts := ""
		for p: Vector2 in part[0]:
			pts += "%f,%f " % [p.x * size + pad, p.y * size + pad]
		var col: Color = part[1]
		svg += "<polygon points='%s' fill='%s' fill-opacity='%f'" % [pts, _hex(col), col.a]
		if part[2]:
			svg += " stroke='%s' stroke-width='%f' stroke-linejoin='round'" % [_hex(UI.INK), maxf(1.5, size * 0.07)]
		svg += "/>"
	svg += "</svg>"
	var r := _bake(key, svg, int(ceil(size + pad * 2.0)), int(ceil(size + pad * 2.0)), S)
	if r.size.x == 0:
		return UI.icon(kind, size)
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var src := Rect2(r)
	c.draw.connect(func(): c.draw_texture_rect_region(_tex, Rect2(-pad, -pad, size + pad * 2.0, size + pad * 2.0), src))
	return c


## Same as UI.hud_stat: icon + value label (meta "value").
static func stat(kind: String, color: Color = UI.PAPER, size: int = 22) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(icon(kind, size + 4.0))
	var l := UI.label("", size, color, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.add_theme_font_override("font", UI.FONT_STRONG)
	hb.add_child(l)
	hb.set_meta("value", l)
	return hb


## A nine-patch StyleBox that draws its nine slices as plain textured rects (a StyleBoxTexture draws a
## "nine patch" command, which cannot share a draw call with ordinary rects such as the icons).
class AtlasBox extends StyleBox:
	var tex: Texture2D
	var region := Rect2()
	var ts := 1.0   # texture px per destination px (the pieces are baked at 2x, drawn to the destination rect)
	var ml := 0.0   # margins in destination px (the source margin is this * ts)
	var mt := 0.0
	var mr := 0.0
	var mb := 0.0
	var el := 0.0   # the face is drawn this far outside the control (shadows)
	var et := 0.0
	var er := 0.0
	var eb := 0.0

	func _get_draw_rect(rect: Rect2) -> Rect2:
		return Rect2(rect.position - Vector2(el, et), rect.size + Vector2(el + er, et + eb))

	func _draw(ci: RID, rect: Rect2) -> void:
		var r := _get_draw_rect(rect)
		var rid := tex.get_rid()
		var sx := minf(1.0, r.size.x / maxf(ml + mr, 0.001))
		var sy := minf(1.0, r.size.y / maxf(mt + mb, 0.001))
		var dx := [r.position.x, r.position.x + ml * sx, r.end.x - mr * sx, r.end.x]
		var dy := [r.position.y, r.position.y + mt * sy, r.end.y - mb * sy, r.end.y]
		var tx := [region.position.x, region.position.x + ml * ts, region.end.x - mr * ts, region.end.x]
		var ty := [region.position.y, region.position.y + mt * ts, region.end.y - mb * ts, region.end.y]
		for j in 3:
			for i in 3:
				var w: float = dx[i + 1] - dx[i]
				var h: float = dy[j + 1] - dy[j]
				var tw: float = tx[i + 1] - tx[i]
				var th: float = ty[j + 1] - ty[j]
				if w <= 0.0 or h <= 0.0 or tw <= 0.0 or th <= 0.0:
					continue
				RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(dx[i], dy[j], w, h), rid, Rect2(tx[i], ty[j], tw, th))


## Frame of the small map: a narrow lacquer rim with the same hairline.
static func map_frame() -> StyleBox:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='20' height='20'>"
	svg += "<path d='%s' fill='%s'/>" % [_rrect(0, 0, 20, 20, 5), _hex(LACQUER)]
	svg += "<path fill-rule='evenodd' d='%s %s' fill='%s'/></svg>" % [_rrect(1.8, 1.8, 16.4, 16.4, 3.4), _rrect(3, 3, 14, 14, 2.4), _hex(HAIR)]
	var r := _bake("map_frame", svg, 20, 20, BAKE)
	return box(LACQUER, HAIR, 6, 2, 0) if r.size.x == 0 else _atlas_box(r, 7.0)


# ---- minimap shapes: a solid block and a disc of the same atlas, drawn as plain rects, so the map shares the HUD's draw call
static var _solid := Rect2i()
static var _dotr := Rect2i()


## Bakes the minimap pieces; false when the atlas has no room (the caller keeps its drawn fallback).
static func map_ready() -> bool:
	if _solid.size.x == 0:
		_solid = _bake("solid", "<svg xmlns='http://www.w3.org/2000/svg' width='4' height='4'><rect width='4' height='4' fill='#ffffff'/></svg>", 4, 4)
		_dotr = _bake("dot", "<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32'><circle cx='16' cy='16' r='15' fill='#ffffff'/></svg>", 32, 32)
		flush()
	return _solid.size.x > 0 and _dotr.size.x > 0


static func fill_rect(ci: CanvasItem, r: Rect2, col: Color) -> void:
	ci.draw_texture_rect_region(_tex, r, Rect2(_solid.position + Vector2i(1, 1), Vector2(2, 2)), col)


## Outline of r, `w` px wide, centred on the edge (four rects).
static func frame_rect(ci: CanvasItem, r: Rect2, col: Color, w: float) -> void:
	var h := w * 0.5
	fill_rect(ci, Rect2(r.position.x - h, r.position.y - h, r.size.x + w, w), col)
	fill_rect(ci, Rect2(r.position.x - h, r.end.y - h, r.size.x + w, w), col)
	fill_rect(ci, Rect2(r.position.x - h, r.position.y + h, w, r.size.y - w), col)
	fill_rect(ci, Rect2(r.end.x - h, r.position.y + h, w, r.size.y - w), col)


## The four corners of r only: says "this part" without a box over the picture.
static func corner_marks(ci: CanvasItem, r: Rect2, col: Color, w: float, arm: float) -> void:
	arm = minf(arm, minf(r.size.x, r.size.y) * 0.5)
	for x: float in [r.position.x, r.end.x]:
		for y: float in [r.position.y, r.end.y]:
			fill_rect(ci, Rect2(x - w if x > r.position.x else x, y - w if y > r.position.y else y, w, w), col)
			fill_rect(ci, Rect2(x - arm if x > r.position.x else x + w, y - w if y > r.position.y else y, arm - w, w), col)
			fill_rect(ci, Rect2(x - w if x > r.position.x else x, y - arm if y > r.position.y else y + w, w, arm - w), col)


## Same look as ci.draw_circle(p, r, col).
static func disc(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var h := r * 32.0 / 30.0   # the disc has a 1 px clear margin in its 32 px tile
	ci.draw_texture_rect_region(_tex, Rect2(p - Vector2(h, h), Vector2(h, h) * 2.0), Rect2(_dotr), col)


# ---- buttons: the raised carved-block faces of UI._button_boxes as atlas nine-patches (shadow included)
static var _btn := {}


static func _btn_style(state: String, bg: Color, border: Color, depth: int, vpad: float) -> StyleBox:
	var radius := 14
	var bw := 3
	var n := radius * 2 + 4
	var sh := 1     # shadow_size
	var w := n + sh * 2
	var h := n + (sh + depth if depth > 0 else 0)
	var key := "btn|%s|%s|%d" % [bg.to_html(true), border.to_html(true), depth]
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>" % [w, h]
	if depth > 0:
		svg += "<path d='%s' fill='%s' fill-opacity='0.45'/>" % [_rrect(0, depth, w, n + sh * 2, radius + sh), _hex(UI.INK)]
	svg += "<path d='%s' fill='%s' fill-opacity='%f'/>" % [_rrect(sh + bw, bw, n - bw * 2, n - bw * 2, radius - bw), _hex(bg), bg.a]
	svg += "<path fill-rule='evenodd' d='%s %s' fill='%s' fill-opacity='%f'/>" % [_rrect(sh, 0, n, n, radius), _rrect(sh + bw, bw, n - bw * 2, n - bw * 2, radius - bw), _hex(border), border.a]
	svg += "</svg>"
	var r := _bake(key, svg, w, h, BAKE)
	if r.size.x == 0:
		return null
	var s := AtlasBox.new()
	s.tex = _tex
	s.region = Rect2(r)
	s.ts = BAKE
	s.ml = radius + sh
	s.mr = radius + sh
	s.mt = radius
	s.mb = radius + (sh + depth if depth > 0 else 0)
	s.el = sh
	s.er = sh
	s.eb = (sh + depth) if depth > 0 else 0
	s.content_margin_left = 16.0
	s.content_margin_right = 16.0
	s.content_margin_top = vpad
	s.content_margin_bottom = vpad
	return s


## Carved block of the kit (docs/ui/00, section 6): a side band 4 units under the face; `sunk` = pushed in, no band.
static func _block_style(face: Color, band: Color, key: Color, kw: float, sunk: bool, hi: bool, gold: bool) -> StyleBox:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='34' height='38'>"
	if band.a > 0.0:
		svg += "<rect x='1' y='5' width='32' height='32' rx='13' fill='%s' stroke='%s' stroke-width='2'/>" % [_hex(band), _hex(key)]
	svg += "<rect x='%f' y='%f' width='%f' height='%f' rx='%f' fill='%s' stroke='%s' stroke-width='%f'/>" % [
		kw * 0.5, kw * 0.5 + (4.0 if sunk else 0.0), 34.0 - kw, 34.0 - kw, 14.0 - kw * 0.5, _hex(face), _hex(key), kw]
	if hi:
		svg += "<path d='M13,4.5 H21' stroke='%s' stroke-opacity='0.7' stroke-width='2' stroke-linecap='round'/>" % _hex(UI.PAPER_LIGHT)
	if gold:
		svg += "<rect x='5' y='5' width='24' height='24' rx='9' fill='none' stroke='%s' stroke-width='2'/>" % _hex(UI.GOLD)
	svg += "</svg>"
	var r := _bake("block|%s|%s|%s|%d%d%d" % [_hex(face), band.to_html(true), _hex(key), int(sunk), int(hi), int(gold)], svg, 34, 38, BAKE)
	if r.size.x == 0:
		return null
	var s := _atlas_box(r, 16.0)
	s.mb = 20.0
	s.eb = 4.0
	return s


static func _faces(kind: String, vpad: float) -> Dictionary:
	var none := Color.TRANSPARENT
	match kind:
		"block":
			return {
				"normal": _block_style(UI.PAPER_DARK, UI.PAPER_SHADE, UI.INK, 2.0, false, true, false),
				"hover": _block_style(UI.GOLD_LIGHT, UI.PAPER_SHADE, UI.INK, 2.0, false, true, false),
				"pressed": _block_style(UI.INDIGO, none, UI.INK, 2.0, true, false, true),
				"disabled": _block_style(UI.PAPER, none, UI.INK_SOFT, 2.0, false, false, false),
			}
		"primary":
			return {
				"normal": _block_style(UI.RED, UI.RED_DEEP, UI.INK, 3.0, false, false, false),
				"hover": _block_style(UI.RED, UI.RED_DEEP, UI.INK, 3.0, false, false, true),
				"pressed": _block_style(UI.RED_DEEP, none, UI.INK, 3.0, true, false, false),
				"disabled": _block_style(UI.PAPER, none, UI.INK_SOFT, 2.0, false, false, false),
			}
	return {
		"normal": _btn_style("normal", UI.PAPER_DARK, UI.INK, 4, vpad),
		"hover": _btn_style("hover", Color("f0d890"), UI.RED, 4, vpad),
		"pressed": _btn_style("pressed", UI.RED, UI.INK, 0, vpad),
		"disabled": _btn_style("disabled", Color(UI.PAPER_DARK, 0.6), Color(UI.INK, 0.4), 0, vpad),
	}


## Which baked face a button shows right now.
static func face_state(b: Button) -> String:
	if b.disabled:
		return "disabled"
	if b.button_pressed or (b.is_hovered() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		return "pressed"
	if b.is_hovered():
		return "hover"
	return "normal"


## Gives a HUD Button the baked face. The face is drawn by a child on z -1 (so z 0 overall, where it shares one
## draw call with every other plate, bar and icon) while the Button itself sits on z 1 with its text: a button's
## own face and glyphs would otherwise split the batch twice per button.
## kind "": the plain theme look; "block": the kit's carved block (indigo when pressed or toggled on); "primary": the
## one red action. Falls back to the theme faces when the atlas is full.
static func button(b: Button, kind: String = "") -> Button:
	var vpad := 9.6 if UI.fs(UI.BASE_FONT) == UI.BASE_FONT else 6.0
	var set_key := "%s|%f" % [kind, vpad]
	if not _btn.has(set_key):
		_btn[set_key] = _faces(kind, vpad)
	var d: Dictionary = _btn[set_key]
	flush()
	if d["normal"] == null or d["hover"] == null or d["pressed"] == null or d["disabled"] == null:
		return UI.primary(b) if kind == "primary" else b   # no room in the atlas: keep the theme faces
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 16.0
	empty.content_margin_right = 16.0
	empty.content_margin_top = vpad
	empty.content_margin_bottom = vpad
	for k: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, empty)
	if kind != "":
		var sunk := empty.duplicate() as StyleBoxEmpty   # the label goes down with the pushed-in face
		sunk.content_margin_top = vpad + 4.0
		sunk.content_margin_bottom = vpad - 4.0
		b.add_theme_stylebox_override("pressed", sunk)
		b.add_theme_stylebox_override("hover_pressed", sunk)
		var idle := UI.PAPER_LIGHT if kind == "primary" else UI.INK
		b.add_theme_color_override("font_color", idle)
		b.add_theme_color_override("font_focus_color", idle)
		b.add_theme_color_override("font_hover_color", UI.PAPER_LIGHT if kind == "primary" else UI.RED_DEEP)
		b.add_theme_color_override("font_pressed_color", UI.PAPER_LIGHT)
		b.add_theme_color_override("font_hover_pressed_color", UI.PAPER_LIGHT)
		b.add_theme_color_override("font_disabled_color", UI.INK_SOFT)
	var face := Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.z_index = -1
	face.draw.connect(func():
		var key := face_state(b)
		face.set_meta("state", key)
		(d[key] as StyleBox).draw(face.get_canvas_item(), Rect2(Vector2.ZERO, face.size)))
	for sig: Signal in [b.mouse_entered, b.mouse_exited, b.button_down, b.button_up, b.visibility_changed]:
		sig.connect(face.queue_redraw)
	b.toggled.connect(func(_on: bool): face.queue_redraw())
	# 'disabled' and a script-set button_pressed have no signal, but the button itself queues a redraw of its own
	# for both: its draw signal is the hook, and the face only redraws when its state really changed.
	b.draw.connect(func():
		if is_instance_valid(face) and face.get_meta("state", "") != face_state(b):
			face.queue_redraw())
	b.add_child(face)
	b.z_index = 1
	return b
