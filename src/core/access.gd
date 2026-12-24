extends RefCounted
## Accessibility pack. Preload this file; it has no class_name.
## Save keys: text_scale (100 / 115 / 130), dyslexia (bool), cb_marks (bool, default on),
## reduce_motion (bool), pal_mode ("default" / "deuteranopia" / "tritanopia", see palette.gd; marks use it). The older "big_text" switch still works (read as 118% when text_scale is 100).
## Other code asks:  Access.text_scale()  Access.reduce_motion()  Access.mark(kind)  Access.plain_panel(child)
## Settings mounts the controls with one line:  Access.build_section(vb)

const Palette := preload("res://src/core/palette.gd")
const STRINGS := "res://src/data/ui/access.json"
const SCALES := [100, 115, 130]
const LEGACY_BIG := 118
const GLYPH_SPACING := 2
const SPACE_SPACING := 5
const LINE_SPACING := 8
const MIN_TARGET := 56
const OK_COL := Color("2f6b3a")
const BAD_COL := Color("a3281a")
const WARN_COL := Color("c88a12")
const PREV_KEY := "acc_prev"  # shake / motion values remembered while reduce-motion is on

static var _strings: Dictionary = {}
static var _fonts: Dictionary = {}


static func text(key: String) -> String:
	if _strings.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
		if p is Dictionary:
			_strings = p
	return Loc.pick(_strings.get(key, key))


# ---- state

## Text size in percent (100 / 115 / 130; 118 for the legacy big_text switch).
static func text_scale() -> int:
	var s := int(Save.get_v("text_scale", 100))
	if s == 100 and bool(Save.get_v("big_text", false)):
		return LEGACY_BIG
	return s if s in SCALES else 100


static func dyslexia() -> bool:
	return bool(Save.get_v("dyslexia", false))


## High contrast: plain paper behind every page and no faded (semi-transparent) text.
static func high_contrast() -> bool:
	return bool(Save.get_v("high_contrast", false))


static func marks_on() -> bool:
	return bool(Save.get_v("cb_marks", true))


## True when screens should skip shake, flashes and decorative motion (also true for low_fx).
static func reduce_motion() -> bool:
	return bool(Save.get_v("reduce_motion", false)) or bool(Save.get_v("low_fx", false))


## Fonts for the theme: the plain face, or the same face with extra letter and word spacing.
static func font(base: Font, key: String) -> Font:
	if not dyslexia():
		return base
	if not _fonts.has(key):
		var v := FontVariation.new()
		v.base_font = base
		v.spacing_glyph = GLYPH_SPACING
		v.spacing_space = SPACE_SPACING
		_fonts[key] = v
	return _fonts[key]


# ---- shape markers (draw code, no emoji font)

## A right / wrong / careful marker that does not rely on colour: circle with a tick, square with a
## cross, triangle with a bar. kind: "ok", "bad", "warn". Returns a zero-size Control when the option is
## off, so callers can add it unconditionally. Meta "kind" is set; the tooltip names the meaning.
static func mark(kind: String, size: float = 28.0) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.set_meta("kind", kind)
	if not marks_on():
		return c
	c.custom_minimum_size = Vector2(size, size)
	c.tooltip_text = text("acc_mark_" + kind)
	c.draw.connect(func(): _draw_mark(c, kind, size))
	return c


static func _draw_mark(c: Control, kind: String, size: float) -> void:
	var ink := Color("2b1d14")
	var w := maxf(2.0, size * 0.1)
	var fill := Palette.color("ok")
	var pts := PackedVector2Array()
	match kind:
		"ok":
			for i in 28:
				pts.append(Vector2(0.5, 0.5) * size + Vector2.from_angle(TAU * i / 28.0) * size * 0.46)
		"bad":
			fill = Palette.color("bad")
			pts = _scaled([Vector2(0.06, 0.06), Vector2(0.94, 0.06), Vector2(0.94, 0.94), Vector2(0.06, 0.94)], size)
		_:
			fill = Palette.color("warn")
			pts = _scaled([Vector2(0.5, 0.04), Vector2(0.97, 0.92), Vector2(0.03, 0.92)], size)
	c.draw_colored_polygon(pts, fill)
	var ring := pts.duplicate()
	ring.append(pts[0])
	c.draw_polyline(ring, ink, maxf(1.5, size * 0.07), true)
	var pale := Color("f4e6c8")
	match kind:
		"ok":
			c.draw_polyline(_scaled([Vector2(0.27, 0.52), Vector2(0.43, 0.68), Vector2(0.74, 0.32)], size), pale, w, true)
		"bad":
			c.draw_line(Vector2(0.28, 0.28) * size, Vector2(0.72, 0.72) * size, pale, w, true)
			c.draw_line(Vector2(0.72, 0.28) * size, Vector2(0.28, 0.72) * size, pale, w, true)
		_:
			c.draw_line(Vector2(0.5, 0.36) * size, Vector2(0.5, 0.64) * size, ink, w, true)
			c.draw_circle(Vector2(0.5, 0.78) * size, w * 0.6, ink)


## Solid paper panel for long text (hides the illustrated background).
static func plain_panel(child: Control) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("fbf3dd")
	s.border_color = Color("3b2416")
	s.set_border_width_all(2)
	s.set_corner_radius_all(8)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", s)
	if child:
		p.add_child(child)
	return p


# ---- applying

## Re-theme the app and rebuild the open screen so size and spacing changes show at once.
static func apply(rebuild: bool = true) -> void:
	var m: Node = Fx.main
	if m == null:
		return
	var ui_root: Variant = m.get("ui")
	if ui_root is Control:
		(ui_root as Control).theme = UI.make_theme()
		var toasts: Variant = m.get("toast_box")  # on its own CanvasLayer, so it does not inherit ui's theme
		if toasts is Control:
			(toasts as Control).theme = (ui_root as Control).theme
	if not rebuild:
		return
	var cur: Variant = m.get("current")
	var scenes: Variant = m.get("SCENES")
	if cur is Node and scenes is Dictionary:
		var path: String = (cur as Node).get_script().resource_path
		for k: String in scenes:
			if scenes[k] == path:
				var a: Variant = (cur as Node).get("args")
				m.goto(k, a if a is Dictionary else {})
				return


## Pure: should the first run switch reduce-motion on? Only when the player never chose (no saved key)
## and the OS / browser asks for it.
static func default_reduce_motion(has_saved_choice: bool, os_prefers_reduced: bool) -> bool:
	return os_prefers_reduced and not has_saved_choice


static var _os_checked := false


## Web only: the browser's prefers-reduced-motion setting is the default for reduce-motion until the player
## picks their own. Runs once per launch (UI.make_theme calls it); on desktop / mobile builds it does nothing.
static func apply_os_default() -> void:
	if _os_checked:
		return
	_os_checked = true
	if not OS.has_feature("web") or not Engine.has_singleton("JavaScriptBridge"):
		return
	var v: Variant = JavaScriptBridge.eval("!!(window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches)", true)
	if default_reduce_motion(Save.d.has("reduce_motion"), bool(v)):
		set_reduce_motion(true)


## Reduce motion mirrors into the existing shake / motion switches (so old code keeps working) and
## restores the pupil's own values when switched off.
static func set_reduce_motion(on: bool) -> void:
	Save.set_v("reduce_motion", on)
	if on:
		if not Save.d.has(PREV_KEY):
			Save.set_v(PREV_KEY, {"shake": Save.get_v("shake", true), "motion": Save.get_v("motion", true)})
		Save.set_v("shake", false)
		Save.set_v("motion", false)
	elif Save.d.has(PREV_KEY):
		var prev: Dictionary = Save.get_v(PREV_KEY, {})
		Save.set_v("shake", bool(prev.get("shake", true)))
		Save.set_v("motion", bool(prev.get("motion", true)))
		Save.d.erase(PREV_KEY)


# ---- settings section

## Adds the whole accessibility block (heading, text size, switches, live sample) to `parent`.
## Every target is at least 56px tall. Changes persist through Save and apply at once.
static func build_section(parent: Control) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	box.add_child(UI.label(text("acc_title"), 28, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := UI.label(text("acc_text_size"), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var cur := text_scale()
	for s: int in SCALES:
		var b := UI.button(text("acc_size_%d" % s), func():
			Save.set_v("text_scale", s)
			Save.set_v("big_text", false)
			apply(), Vector2(110, MIN_TARGET))
		b.disabled = cur == s
		row.add_child(b)
	box.add_child(row)
	var sample := UI.label(text("acc_sample"), 22)
	sample.custom_minimum_size = Vector2(320, 0)
	sample.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(plain_panel(sample))
	box.add_child(_check(text("acc_dyslexia"), dyslexia(), func(v):
		Save.set_v("dyslexia", v)
		apply()))
	box.add_child(_check(text("acc_contrast"), high_contrast(), func(v):
		Save.set_v("high_contrast", v)
		apply()))
	box.add_child(_check(text("acc_marks"), marks_on(), func(v):
		Save.set_v("cb_marks", v)
		apply()))
	var marks := HBoxContainer.new()
	marks.add_theme_constant_override("separation", 14)
	for k in ["ok", "bad", "warn"]:
		marks.add_child(mark(k, 32.0))
		marks.add_child(UI.label(text("acc_mark_" + k), 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	box.add_child(marks)
	box.add_child(_check(text("acc_reduce_motion"), bool(Save.get_v("reduce_motion", false)), func(v):
		set_reduce_motion(v)))


static func _check(label: String, on: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = label
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.custom_minimum_size = Vector2(320, MIN_TARGET)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.button_pressed = on
	c.add_theme_font_size_override("font_size", UI.fs(22))
	c.toggled.connect(func(v): cb.call(v))
	return c


static func _scaled(unit: Array, size: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in unit:
		out.append(p * size)
	return out
