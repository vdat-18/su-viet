extends RefCounted
## Opt-in widgets of the UI kit, reached through the forwarders on UI (docs/ui/01-ui-kit.md 4.4).
## Style boxes are cached and shared between widgets: duplicate() one before changing it.
## Nothing here runs per frame; every tween is one-shot.

const SKIN := preload("res://src/ui/ui_skin.gd")
const Pal := preload("res://src/core/palette.gd")

const CLEAR := Color(0, 0, 0, 0)
const CARD_PAD := 14
const TICKS: Array[float] = [0.25, 0.5, 0.75]
const SEAL_MIN := 56
const SEAL_TILT := -4.0  # degrees
const STAMP_TIME := 0.22
const RISE := 16.0
const MAX_DELAY := 0.35
const LABEL_COLORS: Array[String] = ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
	"font_focus_color", "font_disabled_color"]
const ICON_COLORS: Array[String] = ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color",
	"icon_focus_color", "icon_disabled_color"]
const FACES: Array[String] = ["normal", "hover", "pressed", "hover_pressed"]

static var _boxes := {}  # string key -> StyleBox
static var _heading_font: FontVariation


## High contrast and easy-read modes drop every ornament.
static func _plain() -> bool:
	return UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia()


# ---- surfaces ------------------------------------------------------------------------------------

## Light paper card. tone: "" or red / indigo / jade / gold (washes), "selected" (red edge), "locked" (flat, dull).
static func card(child: Control = null, tone := "") -> PanelContainer:
	return _plate(_card_box(tone), child)


## Shallow recess for read-only values, quotes and empty states.
static func well(child: Control) -> PanelContainer:
	var hc: bool = UI.ACCESS.high_contrast()
	var key := "well|%s" % hc
	if not _boxes.has(key):
		var s := UI.box(Color(UI.INK, 0.07), UI.INK if hc else Color(UI.INK, 0.25), UI.R_S, 2 if hc else 0, 12)
		s.border_width_top = 2
		_boxes[key] = s
	return _plate(_boxes[key], child)


## Dark plate with a gold rim. Text on it: PAPER, GOLD, GOLD_LIGHT, JADE_LIGHT or RED_LIGHT only.
static func lacquer(child: Control) -> PanelContainer:
	var hc: bool = UI.ACCESS.high_contrast()
	var key := "lacquer|%s" % hc
	if not _boxes.has(key):
		_boxes[key] = UI.box(Color(UI.LACQUER, 1.0 if hc else 0.94), UI.GOLD if hc else Color(UI.GOLD, 0.85), UI.R_M, 2, 12)
	return _plate(_boxes[key], child)


static func _plate(sb: StyleBox, child: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE  # drags reach the ScrollContainer behind
	p.add_theme_stylebox_override("panel", sb)
	if child:
		p.add_child(child)
	return p


static func _card_box(tone: String) -> StyleBoxFlat:
	var hc: bool = UI.ACCESS.high_contrast()
	var key := "card|%s|%s" % [tone, hc]
	if _boxes.has(key):
		return _boxes[key]
	var s := UI.box(UI.PAPER_LIGHT, UI.INK, UI.R_M, 2, CARD_PAD)
	var plate := Color(UI.INK, 0.30)  # misregistered second plate, low-right
	match tone:
		"red":
			s.bg_color = UI.WASH_RED
			plate = Color(UI.RED, 0.45)
		"indigo":
			s.bg_color = UI.WASH_INDIGO
			plate = Color(UI.INDIGO, 0.45)
		"jade":
			s.bg_color = UI.WASH_JADE
			plate = Color(UI.GREEN, 0.45)
		"gold":
			s.bg_color = UI.GOLD_LIGHT
			plate = Color(UI.GOLD, 0.60)
		"selected":
			s.border_color = UI.RED
			s.set_border_width_all(4)
			plate = Color(UI.RED, 0.30)
		"locked":
			s.bg_color = UI.PAPER
			s.border_color = UI.INK_SOFT
	if tone != "locked" and not hc:
		s.shadow_color = plate
		s.shadow_size = 1
		s.shadow_offset = Vector2(3, 3)
	_boxes[key] = s
	return s


# ---- small marks ---------------------------------------------------------------------------------

## Pill label. role: indigo, red, green (or jade), gold.
static func badge(text: String, role := "indigo") -> PanelContainer:
	var face: Color = {"red": UI.RED, "green": UI.GREEN, "jade": UI.GREEN, "gold": UI.GOLD}.get(role, UI.INDIGO)
	var key := "badge|" + face.to_html()
	if not _boxes.has(key):
		var s := UI.box(face, UI.INK, 20, 2, 10)
		s.content_margin_top = 3.0
		s.content_margin_bottom = 3.0
		_boxes[key] = s
	var l := UI.label(text, UI.T_CAPTION, UI.INK if role == "gold" else UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var p := _plate(_boxes[key], l)
	p.custom_minimum_size.y = 28.0
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


## Tilted seal with one or two short words ("\n" stacks them). The outer box takes part in layout; the inner node
## (meta "inner") carries the tilt, so a container cannot reset it. Grows when the words would need type under T_MICRO.
static func seal(text: String, size := 64, color := UI.RED) -> Control:
	var font := UI.title_font()
	var lines := text.split("\n")
	var px := float(maxi(size, SEAL_MIN))
	var widest := 0.0
	for line: String in lines:
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x)
	var line_h := font.get_height(100) * 0.86  # stacked lines are set tight, but a tone mark clears the line above
	var k := 0.76 * 100.0 / maxf(maxf(widest, line_h * lines.size()), 1.0)  # type size per unit of seal
	k = minf(k, 0.34)
	px = ceilf(maxf(px, UI.T_MICRO / k))
	var fsize := maxi(UI.T_MICRO, floori(px * k))

	var outer := Control.new()
	outer.custom_minimum_size = Vector2(px, px)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_preset(Control.PRESET_CENTER)
	inner.offset_left = -px * 0.5
	inner.offset_top = -px * 0.5
	inner.offset_right = px * 0.5
	inner.offset_bottom = px * 0.5
	inner.pivot_offset = Vector2(px, px) * 0.5
	inner.rotation_degrees = SEAL_TILT
	outer.add_child(inner)
	outer.set_meta("inner", inner)
	var tex: Texture2D = SKIN.seal(int(px), color, _plain())
	if tex:
		var r := TextureRect.new()
		r.texture = tex
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.full(r)
		inner.add_child(r)
	else:
		var face := UI.box(color, color, roundi(px * 0.12), 0, 0)
		var line_box := UI.box(CLEAR, UI.PAPER_LIGHT, roundi(px * 0.07), 2, 0)
		line_box.draw_center = false
		inner.draw.connect(func():
			var full_rect := Rect2(Vector2.ZERO, inner.size)
			inner.draw_style_box(face, full_rect)
			inner.draw_style_box(line_box, full_rect.grow(-px * 0.09)))
	var l := UI.label(text, UI.T_BODY, UI.PAPER_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false)
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fsize)  # bound to the seal, not to the text scale
	l.add_theme_constant_override("line_spacing", -floori(font.get_height(fsize) * 0.14))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(l)
	inner.add_child(l)
	return outer


## Repeating ornament strip: "fret" or "cloud" (only where h >= 20). Hidden, so taking no room, in high-contrast and easy-read modes.
static func band(kind := "fret", color := UI.RED, h := 16) -> TextureRect:
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _plain():
		r.visible = false
	else:
		r.texture = SKIN.band(kind, color, h)
		r.self_modulate.a = 0.55  # an ornament stays behind the words
	return r


## Second ink plate behind a Phudu title of T_H2 or larger; smaller text is left alone.
static func misprint(l: Label, color := UI.GOLD) -> Label:
	var size := l.get_theme_font_size("font_size")
	if size < UI.T_H2 or _plain() or bool(Save.get_v("low_fx", false)):
		return l
	var off := Vector2i(4, 5) if size >= 48 else Vector2i(2, 3)
	l.add_theme_color_override("font_shadow_color", color)
	l.add_theme_constant_override("shadow_offset_x", off.x)
	l.add_theme_constant_override("shadow_offset_y", off.y)
	l.add_theme_constant_override("shadow_outline_size", 0)
	return l


## Section title at a T_* size. T_H1 and larger are printed in two inks; T_H3 is SemiBold body type.
static func heading(text: String, token := UI.T_H2, color := UI.RED) -> Label:
	var l := UI.label(text, token, color)
	if token < UI.TITLE_SIZE:
		l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
		return l
	l.add_theme_constant_override("line_spacing", 6)
	if token <= 30:
		if _heading_font == null:
			_heading_font = UI.title_font().duplicate()
			_heading_font.spacing_glyph = 1
		l.add_theme_font_override("font", _heading_font)
	if token >= UI.T_H1:
		misprint(l)
	return l


# ---- progress ------------------------------------------------------------------------------------

## Bar with quarter ticks. role: "" / "jade", "gold" (reward), "bad" (health); add "_lacquer" for the dark track.
static func bar(role := "", h := 20) -> ProgressBar:
	var dark := role.ends_with("lacquer")
	var fill := UI.JADE
	match role.trim_suffix("lacquer").trim_suffix("_"):
		"gold":
			fill = UI.GOLD
		"bad":
			fill = Pal.pick("bad", UI.RED)
	var edge := UI.PAPER if dark and UI.ACCESS.high_contrast() else UI.INK
	var p := ProgressBar.new()
	p.custom_minimum_size = Vector2(0, h)
	p.show_percentage = false
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("background", _bar_box(Color(0, 0, 0, 0.55) if dark else Color(UI.INK, 0.18), edge))
	p.add_theme_stylebox_override("fill", _bar_box(fill, edge))
	var tick := Color(edge, 0.45)
	p.draw.connect(func():
		for t in TICKS:
			var x := roundf(p.size.x * t)
			p.draw_line(Vector2(x, 3), Vector2(x, p.size.y - 3), tick, 2.0))
	return p


static func _bar_box(face: Color, edge: Color) -> StyleBoxFlat:
	var key := "bar|%s|%s" % [face.to_html(), edge.to_html()]
	if not _boxes.has(key):
		var s := UI.box(face, edge, UI.R_S, 2, 0)
		_boxes[key] = s
	return _boxes[key]


## Counted steps: old coins, gold with a square hole when done, small and dull when still to come.
## To move on: set_meta("done", n) and queue_redraw().
static func pips(done: int, total: int, size := 18) -> Control:
	var c := Control.new()
	var step := size + UI.S1 + 2
	c.custom_minimum_size = Vector2(maxi(step * total - (step - size), 0), size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_meta("done", done)
	c.draw.connect(func():
		var r := size * 0.5
		var key_w := maxf(2.0, size * 0.1)
		var n := int(c.get_meta("done", 0))
		for i in total:
			var at := Vector2(i * step + r, c.size.y * 0.5)
			var got := i < n
			var rad := r if got else r * 0.78
			c.draw_circle(at, rad, UI.INK if got else UI.INK_SOFT, true, -1.0, true)
			c.draw_circle(at, rad - key_w, UI.GOLD if got else UI.PAPER_SHADE, true, -1.0, true)
			if got:
				var hole := size * 0.26
				c.draw_rect(Rect2(at - Vector2(hole, hole) * 0.5, Vector2(hole, hole)), UI.INK))
	return c


# ---- buttons -------------------------------------------------------------------------------------

## "You are here": sunken indigo face with a tick. The button stays enabled and focusable; selected(b, false)
## puts back exactly what it wore before.
static func selected(b: Button, on := true) -> Button:
	if on == b.has_meta("sel_prev"):
		return b
	if not on:
		var prev: Dictionary = b.get_meta("sel_prev")
		b.remove_meta("sel_prev")
		b.begin_bulk_theme_override()
		for k: String in FACES:
			_put_box(b, k, prev[k])
		for k: String in LABEL_COLORS:
			if prev[k] == null:
				b.remove_theme_color_override(k)
			else:
				b.add_theme_color_override(k, prev[k])
		b.end_bulk_theme_override()
		b.icon = prev["icon"]
		_sync_icon(b)
		return b
	var was := {"icon": b.icon}
	for k: String in FACES:
		was[k] = b.get_theme_stylebox(k) if b.has_theme_stylebox_override(k) else null
	for k: String in LABEL_COLORS:
		was[k] = b.get_theme_color(k) if b.has_theme_color_override(k) else null
	b.set_meta("sel_prev", was)
	var face := _block("pressed")
	b.begin_bulk_theme_override()
	for k: String in FACES:
		b.add_theme_stylebox_override(k, face)
	for k: String in LABEL_COLORS:
		if k != "font_disabled_color":
			b.add_theme_color_override(k, UI.PAPER_LIGHT)
	b.end_bulk_theme_override()
	if b.icon == null or b.has_meta("kit_icon"):  # a picture of the caller's own stays
		var tick := SKIN.icon("check", 24, Color.WHITE)
		if tick:
			b.icon = tick
			_track_icon(b)
	return b


## Group tint: red, indigo, jade or gold. Hover and pressed stay as on every block.
static func tone(b: Button, tone_name: String) -> Button:
	if not tone_name in ["red", "indigo", "jade", "gold"]:
		return b
	return _dress(b, {"normal": _block(tone_name)})


## Tertiary action (skip, "another one"): an outline without a block under it.
static func quiet(b: Button) -> Button:
	return _dress(b, {"normal": _block("quiet"), "hover": _block("quiet_hover")})


## Overrides that also hold when the button is selected right now.
static func _dress(b: Button, boxes: Dictionary) -> Button:
	var was_on := b.has_meta("sel_prev")
	if was_on:
		selected(b, false)
	for k: String in boxes:
		_put_box(b, k, boxes[k])
	if was_on:
		selected(b)
	return b


static func _put_box(b: Button, k: String, sb: Variant) -> void:
	if sb == null:
		b.remove_theme_stylebox_override(k)
	else:
		b.add_theme_stylebox_override(k, sb)


## Shared block faces with the content margins of UI.button (16 x 9.6, or 16 x 6 with larger text).
static func _block(kind: String) -> StyleBox:
	var big := UI.fs(UI.BASE_FONT) != UI.BASE_FONT
	var hc: bool = UI.ACCESS.high_contrast()
	var key := "block|%s|%s|%s" % [kind, big, hc]
	if _boxes.has(key):
		return _boxes[key]
	var sink := 0.0
	var s: StyleBox
	match kind:
		"pressed":
			sink = 4.0
			s = SKIN.block(UI.INDIGO, CLEAR, UI.INK, 3, true)
			if s == null:
				var f := UI.box(UI.INDIGO, UI.INK, UI.R_L, 3, 16)
				f.expand_margin_top = -4.0
				f.expand_margin_bottom = 4.0
				s = f
		"quiet", "quiet_hover":
			s = UI.box(CLEAR if kind == "quiet" else UI.GOLD_LIGHT, UI.INK if hc else UI.INK_SOFT, UI.R_L, 2, 16)
		_:
			var face: Color = {"red": UI.WASH_RED, "indigo": UI.WASH_INDIGO, "jade": UI.WASH_JADE}.get(kind, UI.GOLD_LIGHT)
			var side := face.darkened(0.18)
			s = SKIN.block(face, side)
			if s == null:
				var f := UI.box(face, UI.INK, UI.R_L, 3, 16)
				f.shadow_color = side
				f.shadow_size = 1
				f.shadow_offset = Vector2(0, 4)
				s = f
	var v := 6.0 if big else 9.6
	s.content_margin_left = 16.0
	s.content_margin_right = 16.0
	s.content_margin_top = v + sink  # the label sinks with the face, the sum stays
	s.content_margin_bottom = v - sink
	_boxes[key] = s
	return s


## UI.button with a line icon left of the words. An unknown kind gives a plain button.
static func button_icon(kind: String, text: String, cb: Callable, min_size := Vector2(0, 56)) -> Button:
	var b := UI.button(text, cb, min_size)
	var tex := SKIN.icon(kind, 28, Color.WHITE)
	if tex:
		b.icon = tex
		b.add_theme_constant_override("h_separation", UI.S2)
		_track_icon(b)
	return b


## The icon is baked white and takes the label's colour in every state, also after UI.primary() or selected().
static func _track_icon(b: Button) -> void:
	if not b.has_meta("kit_icon"):
		b.set_meta("kit_icon", true)
		b.theme_changed.connect(_on_icon_theme.bind(b))
	_sync_icon(b)


## On entering the tree the signal comes before the engine drops its cached colours, so look once more afterwards.
static func _on_icon_theme(b: Button) -> void:
	if b.has_meta("kit_sync"):
		return
	_sync_icon(b)
	_resync.call_deferred(b.get_instance_id())


static func _resync(id: int) -> void:
	var b := instance_from_id(id) as Button
	if b:
		_sync_icon(b)


static func _sync_icon(b: Button) -> void:
	if not b.has_meta("kit_icon") or b.has_meta("kit_sync"):
		return
	b.set_meta("kit_sync", true)  # our own overrides fire theme_changed again
	for i in LABEL_COLORS.size():
		var c := b.get_theme_color(LABEL_COLORS[i])
		if not b.has_theme_color_override(ICON_COLORS[i]) or b.get_theme_color(ICON_COLORS[i]) != c:
			b.add_theme_color_override(ICON_COLORS[i], c)
	b.remove_meta("kit_sync")


static func icon_tex(kind: String, size := 28, color := UI.INK) -> Texture2D:
	return SKIN.icon(kind, size, color)


# ---- motion --------------------------------------------------------------------------------------

## One-shot entrance: "rise" (16 up and fade), "pop" (scale 0.92 to 1) or "fade". Layout and input are live at once.
## May be called before the node is in the tree. Nothing moves under reduced motion or low effects.
static func enter(node: Control, kind := "rise", delay := 0.0) -> void:
	if node == null or UI.ACCESS.reduce_motion():
		return
	if not node.is_inside_tree():
		var again := enter.bind(node, kind, delay)
		if not node.has_meta("enter_wait"):
			node.set_meta("enter_wait", true)
			node.tree_entered.connect(again, CONNECT_ONE_SHOT)
		return
	node.remove_meta("enter_wait")
	var tw := _begin(node)
	var alpha: float = node.get_meta("fx_alpha")
	node.modulate.a = 0.0
	delay = clampf(delay, 0.0, MAX_DELAY)
	tw.set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", alpha, UI.T_BASE).set_delay(delay)
	match kind:
		"rise":
			node.offset_transform_position = Vector2(0, RISE)
			tw.tween_property(node, "offset_transform_position", Vector2.ZERO, UI.T_BASE).set_delay(delay)
		"pop":
			node.offset_transform_scale = Vector2(0.92, 0.92)
			tw.tween_property(node, "offset_transform_scale", Vector2.ONE, UI.T_BASE).set_delay(delay)
	tw.chain().tween_callback(_settle.bind(node))


## One-shot woodblock thunk: the node lands on the paper, a seal keeps its tilt. Reduced motion: in place, sound kept.
static func stamp(node: Control) -> void:
	if node == null:
		return
	if not node.is_inside_tree():
		if not node.has_meta("stamp_wait"):
			node.set_meta("stamp_wait", true)
			node.tree_entered.connect(stamp.bind(node), CONNECT_ONE_SHOT)
		return
	node.remove_meta("stamp_wait")
	Sfx.play("stake", 0.6, 1.2)
	if UI.ACCESS.reduce_motion():
		return
	var tw := _begin(node)
	node.offset_transform_scale = Vector2(1.6, 1.6)
	node.offset_transform_rotation = deg_to_rad(-8.0)  # with the seal's own -4: from -12 to -4
	tw.set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "offset_transform_scale", Vector2.ONE, STAMP_TIME)
	tw.tween_property(node, "offset_transform_rotation", 0.0, STAMP_TIME)
	tw.chain().tween_callback(_settle.bind(node))


## Ends a running kit animation on the node and opens a new one (meta "fx_tw").
static func _begin(node: Control) -> Tween:
	if node.has_meta("fx_tw"):
		(node.get_meta("fx_tw") as Tween).kill()
		_settle(node)
	node.set_meta("fx_alpha", node.modulate.a)
	node.set_meta("fx_offset", node.offset_transform_enabled)
	node.offset_transform_enabled = true
	node.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var tw := node.create_tween()
	node.set_meta("fx_tw", tw)
	return tw


## Rest pose; also drops the metas, so an idle node holds no tween.
static func _settle(node: Control) -> void:
	node.modulate.a = node.get_meta("fx_alpha", 1.0)
	node.offset_transform_position = Vector2.ZERO
	node.offset_transform_scale = Vector2.ONE
	node.offset_transform_rotation = 0.0
	node.offset_transform_enabled = node.get_meta("fx_offset", false)
	for k: String in ["fx_tw", "fx_alpha", "fx_offset"]:
		node.remove_meta(k)


## True for a page's back button: meta `back`, or the older "< ..." label.
static func is_back(c: Object) -> bool:
	if c == null:
		return false
	return bool(c.get_meta("back", false)) or (c is Button and (c as Button).text.begins_with("<"))
