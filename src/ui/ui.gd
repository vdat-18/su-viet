class_name UI
extends RefCounted
## Shared UI helpers and the folk-art theme (parchment, ink, vermilion, indigo, turmeric).

const PAPER := Color("f4e6c8")
const PAPER_DARK := Color("e6d2a5")
const INK := Color("3b2416")
const RED := Color("b8321f")
const INDIGO := Color("2b3a67")
const GOLD := Color("d9a12b")
## GOLD darkened for TEXT on PAPER / PAPER_DARK (GOLD itself is ~2:1 there): same hue, contrast >= 4.5:1 on both. Fills, borders, icons and text on dark plates keep GOLD.
const GOLD_TEXT := Color("705314")
const GREEN := Color("3f6b3a")
const BASE_FONT := 22
const BIG_TEXT_SCALE := 1.18
const BIG_TEXT_LIMIT := 28
const TITLE_SIZE := 26  # labels this large are headings
const FONT_BODY := preload("res://assets/fonts/BeVietnamPro-Regular.ttf")
const FONT_STRONG := preload("res://assets/fonts/BeVietnamPro-SemiBold.ttf")
const FONT_ITALIC := preload("res://assets/fonts/BeVietnamPro-Italic.ttf")
const FONT_TITLE := preload("res://assets/fonts/Phudu.ttf")
## ✔ ✘ ★ ▶ ● and friends: the game fonts lack them and a browser has no system font to fall back on.
const FONT_SYMBOL := preload("res://assets/fonts/DejaVuSans.ttf")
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
## Smallest touch target height, in design pixels.
const MIN_TOUCH := 56.0
## Kit tokens (docs/ui/00-huong-thiet-ke.md, sections 2-4).
const PAPER_LIGHT := Color("fbf3dd")  # sheet and card fill, text on red / indigo / green
const PAPER_SHADE := Color("cdb583")  # side band of blocks, wells, tracks
const INK_SOFT := Color("6a4f38")  # captions, hints, disabled labels (opaque, not faded ink)
const RED_DEEP := Color("8a2416")  # red text on PAPER_DARK, washes and GOLD_LIGHT
const RED_LIGHT := Color("f0907a")  # red meaning on lacquer only
const GOLD_LIGHT := Color("f0d890")  # hover face, highlight wash
const GREEN_DEEP := Color("2f5a2e")  # green text on PAPER_DARK and washes
const JADE := Color("5aa888")  # fill only
const JADE_LIGHT := Color("8fd0ad")  # good / ally text on lacquer
const WASH_RED := Color("f2cdb6")
const WASH_INDIGO := Color("cfd6e6")
const WASH_JADE := Color("d2e2c4")
const LACQUER := HUD_BG
const SCRIM := Color(INK, 0.55)  # behind modals only
# type sizes (pass through fs() / label())
const T_DISPLAY := 84
const T_H1 := 38
const T_H2 := 28
const T_H3 := 24
const T_BODY_L := 24
const T_BODY := 22
const T_CAPTION := 18
const T_MICRO := 16
# spacing
const S1 := 4
const S2 := 8
const S3 := 12
const S4 := 16
const S5 := 24
const S6 := 32
const S7 := 40
# corner radius
const R_S := 8
const R_M := 12
const R_L := 14
# motion, seconds
const T_FAST := 0.10
const T_BASE := 0.18
const T_SLOW := 0.32
const T_REWARD := 0.50
const ACCESS := preload("res://src/core/access.gd")
const KEYNAV := preload("res://src/ui/keynav.gd")
const HINT_LAYER := preload("res://src/ui/hint_layer.gd")
const SKIN := preload("res://src/ui/ui_skin.gd")
const PARTS := preload("res://src/ui/ui_parts.gd")
const HOLD_SEC := 0.5  # press-and-hold on touch shows the button's usage hint
const HOLD_SLOP := 12.0
## Buttons whose label is not a Loc string: lower-cased label -> key of tip_<key> in src/data/ui/tips.json.
const TIP_LITERALS := {"ii": "pause_btn", "ok": "ok_btn", "vi": "lang_btn", "en": "lang_btn"}

static var _big_btn: Dictionary = {}
static var _frame: StyleBoxTexture
static var _title_font: FontVariation
static var _tip_map: Dictionary = {}  # normalised label -> key, only for keys that have a tip_ entry
static var _tip_patterns: Array = []  # [prefix, suffix, key] for labels with a %d / %s
static var _any_map: Dictionary = {}  # same for every key (coverage audits)
static var _tip_lang := ""
static var _hint_hooked := false
static var _hint_layer: Node
static var _hold_serial := 0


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
	ACCESS.apply_os_default()  # web: OS prefers-reduced-motion is the first-run default (once per launch)
	for f: Font in [FONT_BODY, FONT_STRONG, FONT_ITALIC, FONT_TITLE]:
		f.fallbacks = [FONT_SYMBOL]
	var t := Theme.new()
	var body: Font = ACCESS.font(FONT_BODY, "body")
	var strong: Font = ACCESS.font(FONT_STRONG, "strong")
	t.default_font = body
	t.default_font_size = fs(BASE_FONT)
	for type: String in ["Button", "OptionButton", "CheckButton"]:
		t.set_font("font", type, strong)
	# easy-read mode: no italics, taller line gap
	t.set_font("italics_font", "RichTextLabel", body if ACCESS.dyslexia() else FONT_ITALIC)
	t.set_font("bold_font", "RichTextLabel", strong)
	if ACCESS.dyslexia():
		t.set_constant("line_spacing", "Label", ACCESS.LINE_SPACING)
		t.set_constant("line_separation", "RichTextLabel", ACCESS.LINE_SPACING)
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "RichTextLabel", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_focus_color", "Button", INK)  # Godot defaults this to near-white, unreadable on paper
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", PAPER)  # pressed face is vermilion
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
	# CheckBox / CheckButton / HSlider: the same gold focus ring as the buttons (the engine default is faint on paper).
	# (Row height: see _on_node_added, which gives every CheckBox a 56 px touch target.)
	var cb_focus := StyleBoxFlat.new()
	cb_focus.bg_color = Color(0, 0, 0, 0)
	cb_focus.set_border_width_all(3)
	cb_focus.border_color = GOLD
	cb_focus.set_corner_radius_all(10)
	for type: String in ["CheckBox", "CheckButton", "HSlider"]:
		t.set_stylebox("focus", type, cb_focus)
	# Native hover tooltip (usage hints): paper card, ink text.
	var tip := box(PAPER, INK, 10, 2, 12)
	tip.shadow_color = Color(INK, 0.35)
	tip.shadow_size = 1
	tip.shadow_offset = Vector2(0, 3)
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font("font", "TooltipLabel", body)
	t.set_font_size("font_size", "TooltipLabel", 20)
	t.set_constant("outline_size", "TooltipLabel", 0)
	install_hints()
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
	b.add_theme_stylebox_override("hover", _raised(RED.lightened(0.03), GOLD))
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
	if size < BIG_TEXT_LIMIT:
		var pct: int = ACCESS.text_scale()
		if pct != 100:
			return roundi(size * pct / 100.0)
	return size


## Right / wrong / careful marker drawn as a shape (circle+tick, square+cross, triangle+bar) so a state
## never rests on red/green alone. kind: "ok", "bad", "warn". Zero-size when the pupil turned markers off.
static func mark(kind: String, size: float = 28.0) -> Control:
	return ACCESS.mark(kind, size)


static func button(text: String, cb: Callable, min_size: Vector2 = Vector2(0, 56)) -> Button:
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
	if min_size.y >= 44.0 and min_size.y < 56.0:
		min_size.y = 56.0  # touch targets: at least 56 px tall
	b.custom_minimum_size = min_size
	_animate(b)
	attach_hint(b)
	b.pressed.connect(func():
		Sfx.play("click")
		preload("res://src/core/haptics.gd").tap()
		cb.call())
	return b


# ---- usage hints: hover tooltip, touch press-and-hold bubble, keyboard-focus bubble -------------
# Hints live in src/data/ui/tips.json as tip_<label key>. The label text is mapped back to its Loc
# key at hover / hold time (the label may be set after creation). No hint -> nothing is shown.

## Hook every Button that enters the tree (UI.button, CheckButton, plain Button.new()). Idempotent.
static func install_hints() -> void:
	if _hint_hooked:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_hint_hooked = true
	tree.node_added.connect(_on_node_added)


static func _on_node_added(n: Node) -> void:
	if n is Button and not n is OptionButton:
		attach_hint(n as Button)
	if n is CheckBox and (n as CheckBox).custom_minimum_size.y < MIN_TOUCH:
		(n as CheckBox).custom_minimum_size.y = MIN_TOUCH  # touch target: a bare CheckBox row is only ~37 px tall
	elif n is BaseButton and n.get_parent() is Container:
		# list rows / chips built with Button.new() and a 40-55 px minimum (UI.button already rounds these up);
		# only in layout containers: free-placed chips (map pins) keep their own size
		var c := n as Control
		if c.custom_minimum_size.y >= 40.0 and c.custom_minimum_size.y < MIN_TOUCH:
			c.custom_minimum_size.y = MIN_TOUCH


## Lower-case label without leading / trailing decoration ("< ", " >", icons, a trailing colon).
static func _tip_norm(s: String) -> String:
	s = s.get_slice("\n", 0).strip_edges().to_lower()
	var a := 0
	var z := s.length()
	while a < z and not _is_word_char(s[a]):
		a += 1
	while z > a and not _is_word_char(s[z - 1]):
		z -= 1
	return s.substr(a, z - a)


static func _is_word_char(c: String) -> bool:
	return c.to_upper() != c.to_lower() or c.is_valid_int()


static func _tip_build() -> void:
	_tip_lang = Loc.lang
	_tip_map = {}
	_any_map = {}
	_tip_patterns = []
	if not Loc.language_changed.is_connected(_tip_reset):
		Loc.language_changed.connect(_tip_reset)
	var table: Dictionary = Loc._ui
	for k: String in table:
		if k.begins_with("tip_"):
			continue
		var txt := Loc.t(k)
		var tipped := table.has("tip_" + k)
		var pct := txt.find("%")
		if pct >= 0:
			var pre := _tip_norm(txt.substr(0, pct))
			var rest := txt.substr(pct + 1)
			var e := 0
			while e < rest.length() and not rest[e] in "dsfi":
				e += 1
			var suf := rest.substr(e + 1)
			if suf.find("%") >= 0:
				suf = suf.substr(0, suf.find("%"))
			if pre.length() >= 4 and tipped:
				_tip_patterns.append([pre, _tip_norm(suf), k])
			continue
		var n := _tip_norm(txt)
		if n == "":
			continue
		if not _any_map.has(n):
			_any_map[n] = k
		if tipped and (not _tip_map.has(n)):
			_tip_map[n] = k


static func _tip_reset() -> void:
	_tip_lang = ""


## Loc key behind a button label ("" if unknown). `any` also returns keys without a tip (audits).
static func hint_key(text: String, any: bool = false) -> String:
	if _tip_lang != Loc.lang or _tip_map.is_empty():
		_tip_build()
	var n := _tip_norm(text)
	if n == "":
		return ""
	var cands := [n]
	var k := 0
	while k < n.length() and n[k].is_valid_int():
		k += 1
	if k > 0 and k < n.length():
		cands.append(n.substr(k).strip_edges())  # "1  Name" from numbered lists
	for c: String in cands:
		if _tip_map.has(c):
			return _tip_map[c]
		if TIP_LITERALS.has(c) and Loc._ui.has("tip_" + str(TIP_LITERALS[c])):
			return TIP_LITERALS[c]
		for p: Array in _tip_patterns:
			if c.begins_with(p[0]) and (p[1] == "" or c.ends_with(p[1])):
				return p[2]
		if any and _any_map.has(c):
			return _any_map[c]
	return ""


## The usage hint for a button in the current language: a literal meta "tip" wins, else the tips file.
static func hint_for(b: BaseButton) -> String:
	if b.has_meta("tip"):
		return str(b.get_meta("tip"))
	if not b is Button:
		return ""
	var key := hint_key((b as Button).text)
	if key == "":
		return ""
	return Loc.t("tip_" + key) if Loc._ui.has("tip_" + key) else ""


## Hover tooltip + touch hold + keyboard focus for one button. Safe to call twice.
static func attach_hint(b: Button) -> void:
	if b.has_meta("hint_on"):
		return
	b.set_meta("hint_on", true)
	b.mouse_entered.connect(_refresh_tip.bind(b))
	b.gui_input.connect(_hint_input.bind(b))
	b.focus_entered.connect(_hint_focus.bind(b))


## Fill tooltip_text from the label (kept in step if the label changes); a tooltip set by a screen is left alone.
static func _refresh_tip(b: Button) -> void:
	var cur := b.tooltip_text
	if cur != "" and cur != str(b.get_meta("auto_tip", "")):
		return
	var tip := hint_for(b)
	b.set_meta("auto_tip", tip)
	b.tooltip_text = _wrap_tip(tip, b)


## Native tooltips do not wrap, so break lines at ~360 px ourselves.
static func _wrap_tip(tip: String, b: Control) -> String:
	if tip == "":
		return ""
	var f: Font = b.get_theme_font("font", "TooltipLabel")
	var fsz := b.get_theme_font_size("font_size", "TooltipLabel")
	if f == null:
		return tip
	var out: Array = []
	for para in tip.split("\n"):
		var line := ""
		for w in para.split(" "):
			var t := w if line == "" else line + " " + w
			if line != "" and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > 360.0:
				out.append(line)
				line = w
			else:
				line = t
		out.append(line)
	return "\n".join(PackedStringArray(out))


static func _layer(b: Node) -> Node:
	if not is_instance_valid(_hint_layer):
		_hint_layer = HINT_LAYER.new()
		_hint_layer.name = "HintLayer"
		b.get_tree().root.add_child(_hint_layer)
	return _hint_layer


## Keyboard / gamepad focus (not a mouse click) shows the hint for a moment.
static func _hint_focus(b: Button) -> void:
	if not b.is_inside_tree():
		return
	var tip := hint_for(b)
	if tip == "":
		return
	var l := _layer(b)
	if l.recent_nav():
		l.show_for(b, tip, 2500)


## Press-and-hold (touch only, finger still): show the hint, and cancel the press so the action does not run.
static func _hint_input(e: InputEvent, b: Button) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := e as InputEventMouseButton
		if mb.pressed:
			_hold_serial += 1
			b.set_meta("hold_id", _hold_serial)
			b.set_meta("hold_pos", mb.global_position)
			b.set_meta("hold_fired", false)
			if mb.device == InputEvent.DEVICE_ID_EMULATION and b.is_inside_tree():
				b.get_tree().create_timer(HOLD_SEC, true, false, true).timeout.connect(_hold_fire.bind(b, _hold_serial))
		else:
			b.set_meta("hold_id", 0)
			if b.get_meta("hold_fired", false):
				b.set_meta("hold_fired", false)
				if is_instance_valid(_hint_layer):
					_hint_layer.release(1200)
	elif e is InputEventMouseMotion and int(b.get_meta("hold_id", 0)) != 0:
		var mm := e as InputEventMouseMotion
		if mm.global_position.distance_to(b.get_meta("hold_pos", mm.global_position)) > HOLD_SLOP:
			b.set_meta("hold_id", 0)  # a drag (scrolling) is not a hold


static func _hold_fire(b: Button, id: int) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree() or int(b.get_meta("hold_id", 0)) != id:
		return
	var tip := hint_for(b)
	if tip == "":
		return  # nothing to say: leave the tap alone
	b.set_meta("hold_fired", true)
	# Drop the half-made press: BaseButton clears its press state when disabled, so the release is ignored.
	if not b.disabled:
		b.disabled = true
		b.disabled = false
	if b.offset_transform_enabled:
		b.create_tween().tween_property(b, "offset_transform_scale", Vector2(HOVER_SCALE, HOVER_SCALE) if b.is_hovered() else Vector2.ONE, ANIM_TIME)
	_layer(b).show_for(b, tip, 2500)


static func label(text: String, size: int = 22, color: Color = INK, align: int = HORIZONTAL_ALIGNMENT_LEFT, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs(size))
	if size >= TITLE_SIZE:
		l.add_theme_font_override("font", title_font())
	if color.a < 1.0 and ACCESS.high_contrast():
		color.a = 1.0  # high contrast: no faded text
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
	r.add_theme_font_size_override("italics_font_size", size if ACCESS.dyslexia() else int(size * 0.85))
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


## Canvas shape. Screens are laid out on a 1280x720 base. Wide windows (16:9 up to ~21:9) get a canvas that is wider
## than 1280 (height stays 720) so phones use the whole screen; wider than MAX_ASPECT letterboxes at that cap,
## narrower than 16:9 (4:3, portrait) keeps the old letterboxed 1280x720. Battle is hard-coded to 1280x720
## (camera, bounds, HUD), so it always uses the letterboxed canvas: a wider view would show extra map.
const MAX_ASPECT := 2.4
static var _wide_ok := true


static func fit_canvas(win: Window, battle: bool = false) -> void:
	if win == null:
		return
	_wide_ok = not battle
	var sz := Vector2(win.size)
	var asp := sz.x / maxf(sz.y, 1.0)
	var mode := Window.CONTENT_SCALE_ASPECT_KEEP
	var base := Vector2i(1280, 720)
	if _wide_ok and asp >= 1280.0 / 720.0 - 0.001:
		if asp > MAX_ASPECT:
			base = Vector2i(int(720.0 * MAX_ASPECT), 720)
		else:
			mode = Window.CONTENT_SCALE_ASPECT_EXPAND
	if win.content_scale_size != base:
		win.content_scale_size = base
	if win.content_scale_aspect != mode:
		win.content_scale_aspect = mode


static func full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Standard page: paper background, header with a back button and a title. Returns the content box.
static func page(parent: Control, title: String, back: String = "timeline", back_args: Dictionary = {}) -> VBoxContainer:
	var bg := tex_rect("bg_menu_paper")
	full(bg)
	parent.add_child(bg)
	var tint := ColorRect.new()
	tint.color = Color(PAPER, 1.0 if (ACCESS.dyslexia() or ACCESS.high_contrast()) else 0.80)  # fade the illustrated paper so it never competes with text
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
	hb.add_child(button("< " + Loc.t("btn_back"), func(): Fx.goto(back, back_args), Vector2(150, 56)))
	var esc := preload("res://src/ui/esc_back.gd").new()
	esc.back = back
	esc.back_args = back_args
	parent.add_child(esc)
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
	add_keynav(parent)
	if fs(BASE_FONT) != BASE_FONT:
		m.minimum_size_changed.connect(_fit_page.bind(m))
		_fit_page(m)
	return content


## First keyboard / gamepad focus, plus arrow-key stepping through scrolled lists (see keynav.gd).
static func add_keynav(screen: Control) -> void:
	var kn: Node = KEYNAV.new()
	kn.set("page", screen)
	screen.add_child(kn)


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


# ---- kit parts: bodies in ui_parts.gd ------------------------------------------------------------

## Paper card for grouped content; tone tints it.
static func card(child: Control = null, tone_name := "") -> PanelContainer:
	return PARTS.card(child, tone_name)


## Sunken area for inputs and lists.
static func well(child: Control) -> PanelContainer:
	return PARTS.well(child)


## Dark lacquer plate.
static func lacquer(child: Control) -> PanelContainer:
	return PARTS.lacquer(child)


## Small pill label.
static func badge(text: String, role := "indigo") -> PanelContainer:
	return PARTS.badge(text, role)


## Tilted red seal; the outer box keeps the layout.
static func seal(text: String, size := 64, color := RED) -> Control:
	return PARTS.seal(text, size, color)


## Repeating ornament strip.
static func band(kind := "fret", color := RED, h := 16) -> TextureRect:
	return PARTS.band(kind, color, h)


## Second ink plate behind a big title.
static func misprint(l: Label, color := GOLD) -> Label:
	return PARTS.misprint(l, color)


## Section title at a T_* size.
static func heading(text: String, token := T_H2, color := RED) -> Label:
	return PARTS.heading(text, token, color)


static func bar(role := "", h := 20) -> ProgressBar:
	return PARTS.bar(role, h)


## `done` of `total` steps.
static func pips(done: int, total: int, size := 18) -> Control:
	return PARTS.pips(done, total, size)


## Mark a button as the current choice (it stays enabled).
static func selected(b: Button, on := true) -> Button:
	return PARTS.selected(b, on)


## Tint a button's face: red, indigo, jade or gold.
static func tone(b: Button, tone_name: String) -> Button:
	return PARTS.tone(b, tone_name)


## Low-emphasis button.
static func quiet(b: Button) -> Button:
	return PARTS.quiet(b)


static func button_icon(kind: String, text: String, cb: Callable, min_size := Vector2(0, 56)) -> Button:
	return PARTS.button_icon(kind, text, cb, min_size)


## Line icon texture; null when the kind is unknown.
static func icon_tex(kind: String, size := 28, color := INK) -> Texture2D:
	return PARTS.icon_tex(kind, size, color)


## One-shot entrance: rise, pop or fade.
static func enter(node: Control, kind := "rise", delay := 0.0) -> void:
	PARTS.enter(node, kind, delay)


## One-shot seal stamp.
static func stamp(node: Control) -> void:
	PARTS.stamp(node)


## Is this a page's back button?
static func is_back(c: Object) -> bool:
	return PARTS.is_back(c)
