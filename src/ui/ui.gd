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

static var _big_btn: Dictionary = {}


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
	t.default_font_size = BASE_FONT
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "RichTextLabel", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", RED)
	t.set_color("font_pressed_color", "Button", PAPER)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.4))
	var bb := _button_boxes()
	for k: String in bb:
		t.set_stylebox(k, "Button", bb[k])
	t.set_stylebox("panel", "PanelContainer", box(Color(PAPER, 0.96), INK, 16, 4, 18))
	t.set_stylebox("normal", "LineEdit", box(Color.WHITE, INK, 8, 2, 10))
	t.set_stylebox("focus", "LineEdit", box(Color.WHITE, RED, 8, 3, 10))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_color", "CheckButton", INK)
	t.set_color("font_color", "OptionButton", INK)
	t.set_stylebox("normal", "OptionButton", box(PAPER_DARK, INK, 10, 2, 10))
	t.set_stylebox("hover", "OptionButton", box(Color("f0d890"), RED, 10, 2, 10))
	t.set_stylebox("pressed", "OptionButton", box(PAPER_DARK, INK, 10, 2, 10))
	return t


static func _button_boxes() -> Dictionary:
	return {
		"normal": box(PAPER_DARK, INK, 14, 3, 16),
		"hover": box(Color("f0d890"), RED, 14, 3, 16),
		"pressed": box(RED, INK, 14, 3, 16),
		"disabled": box(Color(PAPER_DARK, 0.5), Color(INK, 0.4), 14, 3, 16),
		"focus": box(Color(0, 0, 0, 0), GOLD, 14, 4, 16),
	}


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
	b.pressed.connect(func():
		Sfx.play("click")
		cb.call())
	return b


static func label(text: String, size: int = 22, color: Color = INK, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs(size))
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
	var t := label(title, 38, RED)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(t)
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
