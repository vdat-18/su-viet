extends RefCounted
## Accessibility pack. Preload this file; it has no class_name.
## Save keys: text_scale (100 / 115 / 130), dyslexia (bool), cb_marks (bool, default on),
## reduce_motion (bool), pal_mode ("default" / "deuteranopia" / "tritanopia", see palette.gd; marks use it). The older "big_text" switch still works (read as 118% when text_scale is 100).
## Other code asks:  Access.text_scale()  Access.reduce_motion()  Access.mark(kind)  Access.plain_panel(child)
## Settings mounts the rows with  Access.build_text_rows(vb)  and  Access.build_see_rows(vb)

const Palette := preload("res://src/core/palette.gd")
const SR := preload("res://src/ui/setting_row.gd")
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
	var ink := UI.INK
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
	var pale := UI.PAPER_LIGHT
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
	s.bg_color = UI.PAPER_LIGHT
	s.border_color = UI.INK
	s.set_border_width_all(2)
	s.set_corner_radius_all(UI.R_S)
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


# ---- settings rows (src/ui/setting_row.gd). Changes persist through Save and apply at once.

## Heading, both groups of rows and a line of sample text, for a page without a proof card.
static func build_section(parent: Control) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", SR.ROW_GAP)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	box.add_child(UI.heading(text("acc_title")))
	build_text_rows(box)
	box.add_child(plain_panel(UI.label(text("acc_sample"), UI.T_BODY)))
	build_see_rows(box)


## Text size and easy-read. `on_saved` (no arguments, optional) runs after the save and before apply() rebuilds the
## open screen, so a page can leave a note in its args for the next build.
static func build_text_rows(parent: Control, on_saved := Callable()) -> void:
	var sizes: Array = []
	for s: int in SCALES:
		sizes.append([s, text("acc_size_%d" % s), 110])
	var cur := text_scale()
	parent.add_child(SR.choice(text("acc_text_size"), sizes, 115 if cur == LEGACY_BIG else cur, func(s: int):
		Save.set_v("text_scale", s)
		Save.set_v("big_text", false)
		_saved(on_saved, true), "TextSizeRow"))
	parent.add_child(SR.switch(text("acc_dyslexia"), dyslexia(), func(v: bool):
		Save.set_v("dyslexia", v)
		_saved(on_saved, true)))


## High contrast, shape marks with their legend, reduce motion. `on_saved` as in build_text_rows(); reduce motion does
## not rebuild the screen, so a page that also shows shake / motion switches refreshes them there.
static func build_see_rows(parent: Control, on_saved := Callable()) -> void:
	parent.add_child(SR.switch(text("acc_contrast"), high_contrast(), func(v: bool):
		Save.set_v("high_contrast", v)
		_saved(on_saved, true)))
	parent.add_child(SR.switch(text("acc_marks"), marks_on(), func(v: bool):
		Save.set_v("cb_marks", v)
		_saved(on_saved, true)))
	var legend := HFlowContainer.new()
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	legend.add_theme_constant_override("h_separation", UI.S5)
	legend.add_theme_constant_override("v_separation", UI.S1)
	for k: String in ["ok", "bad", "warn"]:
		var item := HBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_theme_constant_override("separation", UI.S2)
		var m := mark(k, 32.0)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item.add_child(m)
		item.add_child(UI.label(text("acc_mark_" + k), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
		legend.add_child(item)
	parent.add_child(legend)
	parent.add_child(SR.switch(text("acc_reduce_motion"), bool(Save.get_v("reduce_motion", false)), func(v: bool):
		set_reduce_motion(v)
		_saved(on_saved, false)))


static func _saved(on_saved: Callable, rebuild: bool) -> void:
	if on_saved.is_valid():
		on_saved.call()
	if rebuild:
		apply()


static func _scaled(unit: Array, size: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in unit:
		out.append(p * size)
	return out
