class_name UI
extends RefCounted
## Shared UI helpers and the folk-art theme (parchment, ink, vermilion, indigo, turmeric).

const PAPER := Color("f4e6c8")
const PAPER_DARK := Color("e6d2a5")
const INK := Color("3b2416")
const RED := Color("b8321f")
const INDIGO := Color("2b3a67")
const GOLD := Color("d9a12b")
const GREEN := Color("3f6b3a")
const BASE_FONT := 22
const BIG_TEXT_SCALE := 1.18
const BIG_TEXT_LIMIT := 28
const TITLE_SIZE := 26  # labels this large are headings
const FONT_BODY := preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
const FONT_STRONG := preload("res://assets/fonts/BeVietnamPro-SemiBold.ttf")
const FONT_ITALIC := preload("res://assets/fonts/BeVietnamPro-Italic.ttf")
const FONT_TITLE := preload("res://assets/fonts/Phudu.ttf")
const TITLE_WEIGHT := 700
const PRESS_SCALE := 0.95
const HOVER_SCALE := 1.03
const ANIM_TIME := 0.1
## Nine-patch paper frame: thick ink outline, thin vermilion rule, a turmeric lozenge in each corner.
const FRAME_SVG := """<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96">
<rect x="2" y="2" width="92" height="92" rx="14" fill="#f4e6c8" fill-opacity="0.97" stroke="#3b2416" stroke-width="4"/>
<rect x="9" y="9" width="78" height="78" rx="8" fill="none" stroke="#b8321f" stroke-opacity="0.55" stroke-width="1.5"/>
<g fill="#d9a12b" stroke="#3b2416" stroke-width="1.5">
<path d="M9 3l6 6-6 6-6-6z"/><path d="M87 3l6 6-6 6-6-6z"/><path d="M9 81l6 6-6 6-6-6z"/><path d="M87 81l6 6-6 6-6-6z"/>
</g></svg>"""
const FRAME_MARGIN := 20
const HUD_BG := Color("1c1412")  # lacquer black

static var _big_btn: Dictionary = {}
static var _frame: StyleBoxTexture
static var _title_font: FontVariation


static func box(bg: Color, border: Color = INK, radius: int = 12, bw: int = 3, pad: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = FONT_BODY
	t.default_font_size = BASE_FONT
	for type: String in ["Button", "OptionButton", "CheckButton"]:
		t.set_font("font", type, FONT_STRONG)
	t.set_font("italics_font", "RichTextLabel", FONT_ITALIC)
	t.set_font("bold_font", "RichTextLabel", FONT_STRONG)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "RichTextLabel", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", RED)
	t.set_color("font_pressed_color", "Button", PAPER)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.65))
	var bb := _button_boxes()
	for k: String in bb:
		t.set_stylebox(k, "Button", bb[k])
	t.set_stylebox("panel", "PanelContainer", frame())
	t.set_stylebox("normal", "LineEdit", box(Color.WHITE, INK, 8, 2, 10))
	t.set_stylebox("focus", "LineEdit", box(Color.WHITE, RED, 8, 3, 10))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_color", "CheckButton", INK)
	# Big switches: the knob side and the tick/cross say on/off, not colour alone.
	t.set_icon("checked", "CheckButton", _toggle_icon(true))
	t.set_icon("unchecked", "CheckButton", _toggle_icon(false))
	t.set_icon("checked_disabled", "CheckButton", _toggle_icon(true))
	t.set_icon("unchecked_disabled", "CheckButton", _toggle_icon(false))
	t.set_constant("h_separation", "CheckButton", 14)
	t.set_color("font_color", "OptionButton", INK)
	t.set_stylebox("normal", "OptionButton", box(PAPER_DARK, INK, 10, 2, 10))
	t.set_stylebox("hover", "OptionButton", box(Color("f0d890"), RED, 10, 2, 10))
	t.set_stylebox("pressed", "OptionButton", box(PAPER_DARK, INK, 10, 2, 10))
	return t


## Display face for headings (variable font pinned to a bold weight).
static func title_font() -> FontVariation:
	if _title_font == null:
		_title_font = FontVariation.new()
		_title_font.base_font = FONT_TITLE
		_title_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): TITLE_WEIGHT}
	return _title_font


static func frame() -> StyleBoxTexture:
	if _frame == null:
		var img := Image.new()
		img.load_svg_from_string(FRAME_SVG)
		_frame = StyleBoxTexture.new()
		_frame.texture = ImageTexture.create_from_image(img)
		_frame.set_texture_margin_all(FRAME_MARGIN)
		_frame.content_margin_left = 18.0
		_frame.content_margin_right = 18.0
		_frame.content_margin_top = 11.0
		_frame.content_margin_bottom = 11.0
	return _frame


## A button face raised off the paper like a carved block; `depth` 0 means pushed in.
static func _raised(bg: Color, border: Color, depth: int = 4) -> StyleBoxFlat:
	var s := box(bg, border, 14, 3, 16)
	if depth > 0:
		s.shadow_color = Color(INK, 0.45)
		s.shadow_size = 1
		s.shadow_offset = Vector2(0, depth)
	return s


static func _button_boxes() -> Dictionary:
	return {
		"normal": _raised(PAPER_DARK, INK),
		"hover": _raised(Color("f0d890"), RED),
		"pressed": _raised(RED, INK, 0),
		"disabled": _raised(Color(PAPER_DARK, 0.6), Color(INK, 0.4), 0),
		"focus": box(Color(0, 0, 0, 0), GOLD, 14, 4, 16),
	}


## The one main action of a screen: vermilion face, paper text.
static func primary(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", _raised(RED, INK))
	b.add_theme_stylebox_override("hover", _raised(RED.lightened(0.12), GOLD))
	b.add_theme_stylebox_override("pressed", _raised(RED.darkened(0.15), INK, 0))
	for k: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(k, PAPER)
	return b


## Grow on hover, sink on press. The offset transform is visual only, so containers keep their layout.
static func _animate(b: Button) -> void:
	b.offset_transform_enabled = true
	b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var to := func(k: float):
		if not b.disabled and b.is_inside_tree():
			b.create_tween().tween_property(b, "offset_transform_scale", Vector2(k, k), ANIM_TIME)
	b.mouse_entered.connect(to.bind(HOVER_SCALE))
	b.mouse_exited.connect(to.bind(1.0))
	b.button_down.connect(to.bind(PRESS_SCALE))
	b.button_up.connect(to.bind(1.0))


## Small glyphs for the battle HUD, drawn from polygons so they stay sharp at any scale.
## kinds: heart, coin (old square-holed coin = merit), stake, shield (allies).
static func icon(kind: String, size: float = 28.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		for part: Array in _icon_parts(kind):
			var pts := PackedVector2Array()
			for p: Vector2 in part[0]:
				pts.append(p * size)
			c.draw_colored_polygon(pts, part[1])
			if part[2]:
				pts.append(pts[0])
				c.draw_polyline(pts, INK, maxf(1.5, size * 0.07), true))
	return c


## Each part: [unit-square polygon, fill colour, outlined?]
static func _icon_parts(kind: String) -> Array:
	match kind:
		"heart":
			var h := PackedVector2Array()
			for i in 40:
				var a := TAU * i / 40.0
				h.append(Vector2(0.5 + 0.031 * 16.0 * pow(sin(a), 3.0),
					0.46 - 0.031 * (13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))))
			return [[h, Color("d8402a"), true]]
		"coin":
			var ring := PackedVector2Array()
			for i in 24:
				ring.append(Vector2(0.5, 0.5) + Vector2.from_angle(TAU * i / 24.0) * 0.44)
			return [[ring, GOLD, true], [PackedVector2Array([Vector2(0.38, 0.38), Vector2(0.62, 0.38), Vector2(0.62, 0.62), Vector2(0.38, 0.62)]), HUD_BG, true]]
		"stake":
			return [[PackedVector2Array([Vector2(0.5, 0.04), Vector2(0.66, 0.34), Vector2(0.58, 0.96), Vector2(0.42, 0.96), Vector2(0.34, 0.34)]), Color("c98b4a"), true]]
		"shield":
			return [[PackedVector2Array([Vector2(0.1, 0.1), Vector2(0.9, 0.1), Vector2(0.9, 0.52), Vector2(0.5, 0.96), Vector2(0.1, 0.52)]), Color("5b8f6a"), true]]
	return []


## Thin rule that fills the free width beside a page title: red line, gold lozenge at each end,
## a small cloud curl in the middle. Costs no height.
static func ornament_rule() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(60, 24)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var w := c.size.x
		var y := c.size.y * 0.5
		var line := Color(RED, 0.55)
		c.draw_line(Vector2(14, y), Vector2(w - 14, y), line, 2.0)
		c.draw_line(Vector2(14, y + 5), Vector2(w - 14, y + 5), Color(RED, 0.25), 1.0)
		for x in [7.0, w - 7.0]:
			var d := PackedVector2Array([Vector2(x, y - 7), Vector2(x + 7, y), Vector2(x, y + 7), Vector2(x - 7, y)])
			c.draw_colored_polygon(d, GOLD)
			c.draw_polyline(PackedVector2Array([d[0], d[1], d[2], d[3], d[0]]), INK, 1.5)
		var m := w * 0.5
		c.draw_circle(Vector2(m, y), 5.0, GOLD)
		c.draw_arc(Vector2(m, y), 5.0, 0.0, TAU, 20, INK, 1.5)
		c.draw_arc(Vector2(m - 14, y), 5.0, PI, TAU + PI * 0.5, 16, line, 2.0)
		c.draw_arc(Vector2(m + 14, y), 5.0, -PI * 0.5, PI * 1.5 + PI * 0.5, 16, line, 2.0))
	return c


static var _toggle_cache := {}


static func _toggle_icon(on: bool) -> Texture2D:
	if _toggle_cache.has(on):
		return _toggle_cache[on]
	var svg: String
	if on:
		svg = "<svg xmlns='http://www.w3.org/2000/svg' width='68' height='36' viewBox='0 0 68 36'>" \
			+ "<rect x='2' y='2' width='64' height='32' rx='16' fill='#3f6b3a' stroke='#2b1d14' stroke-width='3'/>" \
			+ "<path d='M15 18 l5 5 l9 -10' fill='none' stroke='#f4e6c8' stroke-width='3.5' stroke-linecap='round' stroke-linejoin='round'/>" \
			+ "<circle cx='50' cy='18' r='11' fill='#f4e6c8' stroke='#2b1d14' stroke-width='3'/></svg>"
	else:
		svg = "<svg xmlns='http://www.w3.org/2000/svg' width='68' height='36' viewBox='0 0 68 36'>" \
			+ "<rect x='2' y='2' width='64' height='32' rx='16' fill='#8a7a64' stroke='#2b1d14' stroke-width='3'/>" \
			+ "<path d='M44 12 l10 12 M54 12 l-10 12' fill='none' stroke='#f4e6c8' stroke-width='3.5' stroke-linecap='round'/>" \
			+ "<circle cx='18' cy='18' r='11' fill='#f4e6c8' stroke='#2b1d14' stroke-width='3'/></svg>"
	var img := Image.new()
	img.load_svg_from_string(svg)
	var tex := ImageTexture.create_from_image(img)
	_toggle_cache[on] = tex
	return tex


## Dark lacquer plate behind HUD text: every colour on it reads at 4.5:1 or better.
static func hud_plate(child: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := box(HUD_BG, Color(GOLD, 0.85), 12, 2, 12)
	s.bg_color.a = 0.82
	p.add_theme_stylebox_override("panel", s)
	p.add_child(child)
	return p


## HUD readout: icon + value. Returns the box; the value Label is meta "value".
static func hud_stat(kind: String, color: Color = PAPER, size: int = 22) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(icon(kind, size + 4.0))
	var l := label("", size, color, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.add_theme_font_override("font", FONT_STRONG)
	hb.add_child(l)
	hb.set_meta("value", l)
	return hb


## Row of `total` stars with `got` of them filled.
static func stars(got: int, size: float = 24.0, total: int = 3) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size * 1.15 * total, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var r := size * 0.5
		var x := (c.size.x - size * 1.15 * total) * 0.5 + size * 0.575
		for i in total:
			var pts := PackedVector2Array()
			for k in 10:
				var rad := r if k % 2 == 0 else r * 0.46
				pts.append(Vector2(x + i * size * 1.15, r) + Vector2.from_angle(-PI * 0.5 + k * PI / 5.0) * rad)
			c.draw_colored_polygon(pts, GOLD if i < got else Color(INK, 0.15))
			pts.append(pts[0])
			c.draw_polyline(pts, INK, maxf(1.5, size * 0.06), true))
	return c


## Font size honouring the "large text" accessibility option (save key big_text).
## Sizes of BIG_TEXT_LIMIT and above are left alone so big titles do not break layouts.
static func fs(size: int) -> int:
	if size < BIG_TEXT_LIMIT and bool(Save.get_v("big_text", false)):
		return roundi(size * BIG_TEXT_SCALE)
	return size


static func button(text: String, cb: Callable, min_size: Vector2 = Vector2(0, 52)) -> Button:
	var b := Button.new()
	b.text = text
	var big := fs(BASE_FONT)
	if big != BASE_FONT:
		# Bigger text, same button height: trade vertical padding for the taller glyphs.
		if _big_btn.is_empty():
			_big_btn = _button_boxes()
			for sb: StyleBoxFlat in _big_btn.values():
				sb.content_margin_top = 6.0
				sb.content_margin_bottom = 6.0
		b.add_theme_font_size_override("font_size", big)
		for k: String in _big_btn:
			b.add_theme_stylebox_override(k, _big_btn[k])
	b.custom_minimum_size = min_size
	_animate(b)
	b.pressed.connect(func():
		Sfx.play("click")
		cb.call())
	return b


static func label(text: String, size: int = 22, color: Color = INK, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs(size))
	if size >= TITLE_SIZE:
		l.add_theme_font_override("font", title_font())
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align as HorizontalAlignment
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	return l


static func rich(bbcode: String, size: int = 22) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	size = fs(size)
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("italics_font_size", int(size * 0.85))
	r.add_theme_font_size_override("bold_font_size", size)
	r.text = bbcode
	return r


static func panel(child: Control = null) -> PanelContainer:
	var p := PanelContainer.new()
	if child:
		p.add_child(child)
	return p


static func tex_rect(name: String, expand: int = TextureRect.EXPAND_IGNORE_SIZE, stretch: int = TextureRect.STRETCH_KEEP_ASPECT_COVERED) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Fx.tex(name)
	r.expand_mode = expand as TextureRect.ExpandMode
	r.stretch_mode = stretch as TextureRect.StretchMode
	return r


static func full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Standard page: paper background, header with a back button and a title. Returns the content box.
static func page(parent: Control, title: String, back: String = "timeline", back_args: Dictionary = {}) -> VBoxContainer:
	var bg := tex_rect("bg_menu_paper")
	full(bg)
	parent.add_child(bg)
	var tint := ColorRect.new()
	tint.color = Color(PAPER, 0.35)
	full(tint)
	parent.add_child(tint)
	var m := MarginContainer.new()
	full(m)
	m.add_theme_constant_override("margin_left", 40)
	m.add_theme_constant_override("margin_right", 40)
	m.add_theme_constant_override("margin_top", 28)
	m.add_theme_constant_override("margin_bottom", 24)
	parent.add_child(m)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	m.add_child(vb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)
	hb.add_child(button("< " + Loc.t("btn_back"), func(): Fx.goto(back, back_args), Vector2(150, 48)))
	var t := label(title, 38, RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	hb.add_child(t)
	var rule := ornament_rule()
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(rule)
	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	vb.add_child(content)
	if fs(BASE_FONT) != BASE_FONT:
		m.minimum_size_changed.connect(_fit_page.bind(m))
		_fit_page(m)
	return content


## Large text can make a tightly packed page need more room than the screen has (the timeline has
## no slack at all). Rather than let controls fall off-screen, shrink the whole page to fit.
static func _fit_page(m: Control) -> void:
	if not m.is_inside_tree() or m.has_meta("fitting"):
		return
	m.set_meta("fitting", true)
	await m.get_tree().process_frame  # wrapped text needs a layout pass before its height is real
	if not is_instance_valid(m) or not m.is_inside_tree():
		return
	m.remove_meta("fitting")
	var have := (m.get_parent() as Control).size
	var need := m.get_combined_minimum_size()
	var k := minf(1.0, minf(have.x / maxf(need.x, 1.0), have.y / maxf(need.y, 1.0)))
	var cur := m.scale.x
	# Shrinking widens the page, which re-wraps text and lowers `need`: only grow back on a clear gain.
	if k > cur and k < cur + 0.06:
		k = cur
	if k >= 1.0 and cur >= 1.0:
		return
	m.set_anchors_preset(Control.PRESET_TOP_LEFT)
	m.scale = Vector2(k, k)
	m.position = Vector2.ZERO
	m.size = have / k


static func kind_badge(kind: String) -> String:
	match kind:
		"true": return "[color=#3f6b3a]● " + Loc.t("kind_true") + "[/color]"
		"legend": return "[color=#a8761a]● " + Loc.t("kind_legend") + "[/color]"
		"fiction": return "[color=#2b3a67]● " + Loc.t("kind_fiction") + "[/color]"
	return ""
