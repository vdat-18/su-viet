extends RefCounted
## Battle HUD plates, bars and icons baked into ONE shared atlas texture. A StyleBoxFlat with a border or a
## drawn polygon is a draw call of its own (plus a buffer), so the old top bar alone cost ~17 draws; every
## baked piece here is a plain textured quad of the same texture, and the HUD pieces that follow each other
## in the tree merge into one draw. Pieces are rendered once from SVG (ThorVG), so no per-frame cost.

const AW := 1024   # boxes and buttons are baked at 2x (see BAKE): 1024 x 512 x 4 = 2 MB
const AH := 512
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


static func plate(child: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := UI.HUD_BG
	bg.a = 0.82
	p.add_theme_stylebox_override("panel", box(bg, Color(UI.GOLD, 0.85), 12, 2, 12))
	p.add_child(child)
	return p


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


## Which baked face a button shows right now.
static func face_state(b: Button) -> String:
	if b.disabled:
		return "disabled"
	if b.button_pressed or (b.is_hovered() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		return "pressed"
	if b.is_hovered():
		return "hover"
	return "normal"


## Gives a HUD Button the baked faces (same colours and shadow as the theme's). Falls back to the theme faces.
## Gives a HUD Button the baked face. The face is drawn by a child on z -1 (so z 0 overall, where it shares one
## draw call with every other plate, bar and icon) while the Button itself sits on z 1 with its text: a button's
## own face and glyphs would otherwise split the batch twice per button.
static func button(b: Button) -> Button:
	var vpad := 9.6 if UI.fs(UI.BASE_FONT) == UI.BASE_FONT else 6.0
	if not _btn.has(vpad):
		var d := {}
		d["normal"] = _btn_style("normal", UI.PAPER_DARK, UI.INK, 4, vpad)
		d["hover"] = _btn_style("hover", Color("f0d890"), UI.RED, 4, vpad)
		d["pressed"] = _btn_style("pressed", UI.RED, UI.INK, 0, vpad)
		d["disabled"] = _btn_style("disabled", Color(UI.PAPER_DARK, 0.6), Color(UI.INK, 0.4), 0, vpad)
		_btn[vpad] = d
	var d: Dictionary = _btn[vpad]
	flush()
	if d["normal"] == null or d["hover"] == null or d["pressed"] == null or d["disabled"] == null:
		return b   # no room in the atlas: keep the theme faces
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 16.0
	empty.content_margin_right = 16.0
	empty.content_margin_top = vpad
	empty.content_margin_bottom = vpad
	for k: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, empty)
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
