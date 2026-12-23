extends Control
## "Easy to see, easy to use": every comfort setting in one place with a live preview card.
## Text size (Access SCALES 100 / 115 / 130), high contrast, reduce motion, screen shake, voice, easy mode for little
## ones, words under picture buttons. Each change is saved at once and the page (and its preview) redraws at once.
## Logic: src/core/access_logic.gd. Strings: src/data/ui/access_panel.json (ac_). Static screen: no _process.
## Save keys written: text_scale, big_text, high_contrast, reduce_motion (+ shake / motion mirror), shake, voice,
## difficulty + assist + auto_attack (easy mode), ac_labels (new: words under picture buttons, default true).
## Colour-blind palette (pal_mode, src/core/palette.gd; strings pal_ in src/data/ui/palette.json): a three-way selector
## plus a swatch strip; the shape marks and the preview rows follow the chosen palette at once.
## Args: back (scene to return to, default "settings").

const AL := preload("res://src/core/access_logic.gd")
const Access := preload("res://src/core/access.gd")
const Palette := preload("res://src/core/palette.gd")
const Diff := preload("res://src/core/difficulty.gd")
const MIN_TARGET := 56

var args: Dictionary = {}
var _scroll_v := 0


func _ready() -> void:
	_build()


## Rebuild the whole page (after a change that re-themes: text size, contrast).
func _rebuild() -> void:
	var sc := find_child("Scroll", true, false) as ScrollContainer
	_scroll_v = sc.scroll_vertical if sc else 0
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_build()
	await get_tree().process_frame
	var sc2 := find_child("Scroll", true, false) as ScrollContainer
	if sc2:
		sc2.scroll_vertical = _scroll_v


func _build() -> void:
	var content := UI.page(self, Loc.t("ac_title"), str(args.get("back", "settings")))
	var sc := ScrollContainer.new()
	sc.name = "Scroll"
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 14)
	sc.add_child(col)
	col.add_child(UI.label(Loc.t("ac_saved"), 20, Color(UI.INK, 0.85)))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var pn := UI.panel(box)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(pn)
	# 1. text size
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	var l := UI.label(Loc.t("ac_size"), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	l.custom_minimum_size = Vector2(160, MIN_TARGET)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	var cur := Access.text_scale()
	for s: int in AL.SIZE_LEVELS:
		var b := UI.button(Loc.t("ac_size_%d" % s), func():
			Save.set_v("text_scale", s)
			Save.set_v("big_text", false)
			_retheme(), Vector2(130, MIN_TARGET))
		if cur == s or (cur == Access.LEGACY_BIG and s == 115):
			b.disabled = true
		row.add_child(b)
	box.add_child(row)
	# 2..5 switches
	box.add_child(_check(Loc.t("ac_contrast"), Access.high_contrast(), func(v):
		Save.set_v("high_contrast", v)
		_retheme()))
	box.add_child(_check(Loc.t("ac_motion"), bool(Save.get_v("reduce_motion", false)), func(v):
		Access.set_reduce_motion(v)
		_rebuild()))
	box.add_child(_check(Loc.t("ac_shake"), bool(Save.get_v("shake", true)), func(v):
		Save.set_v("shake", v)))
	box.add_child(_check(Loc.t("ac_voice"), bool(Save.get_v("voice", true)), func(v):
		Save.set_v("voice", v)))
	# 6. easy mode for little ones
	box.add_child(_check(Loc.t("ac_kid"), kid_mode(), func(v):
		set_kid_mode(v)))
	box.add_child(UI.label(Loc.t("ac_kid_note"), 18, Color(UI.INK, 0.85)))
	# 7. words under picture buttons
	box.add_child(_check(Loc.t("ac_labels"), bool(Save.get_v("ac_labels", true)), func(v):
		Save.set_v("ac_labels", v)
		_rebuild()))
	# 8. colour-blind palette
	_palette_rows(box)
	# preview
	col.add_child(UI.label(Loc.t("ac_preview"), 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	col.add_child(_preview())
	var rb := UI.button(Loc.t("ac_reset"), func():
		reset_defaults()
		_retheme(), Vector2(260, MIN_TARGET))
	col.add_child(rb)


## Palette selector (default / red-green / blue-yellow) and a strip showing the five semantic colours.
func _palette_rows(box: VBoxContainer) -> void:
	box.add_child(UI.label(Loc.t("pal_title"), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	var row := HFlowContainer.new()
	row.name = "PaletteRow"
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	var cur := Palette.mode()
	for m: String in Palette.MODES:
		var b := UI.button(Loc.t("pal_mode_" + m), func():
			Palette.set_mode(m)
			_rebuild(), Vector2(200, MIN_TARGET))
		b.disabled = cur == m
		row.add_child(b)
	box.add_child(row)
	box.add_child(UI.label(Loc.t("pal_note"), 18, Color(UI.INK, 0.85)))
	var sw := HFlowContainer.new()
	sw.name = "PaletteSwatches"
	sw.add_theme_constant_override("h_separation", 14)
	sw.add_theme_constant_override("v_separation", 6)
	for r: String in Palette.ROLES:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 6)
		var chip := ColorRect.new()
		chip.color = Palette.color(r)
		chip.custom_minimum_size = Vector2(28, 28)
		item.add_child(chip)
		item.add_child(UI.label(Loc.t("pal_role_" + r), 18, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
		sw.add_child(item)
	box.add_child(sw)


## Re-theme (font sizes, faded text) and redraw this page.
func _retheme() -> void:
	Access.apply(false)
	_rebuild()


## The sample card: title, paragraph, button, right / wrong rows with shape markers, a picture button with a word.
func _preview() -> Control:
	var hc := Access.high_contrast()
	var ink := UI.INK
	var vb := VBoxContainer.new()
	vb.name = "Preview"
	vb.add_theme_constant_override("separation", 10)
	vb.add_child(UI.label(Loc.t("ac_pv_title"), 26, UI.RED if not hc else AL.contrast_color(UI.RED, AL.PANEL_PAPER), HORIZONTAL_ALIGNMENT_LEFT, true))
	vb.add_child(UI.label(Loc.t("ac_pv_text"), 22, ink))
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 10)
	r1.add_child(Access.mark("ok", 32.0))
	var l1 := UI.label(Loc.t("ac_pv_ok"), 22, ink, HORIZONTAL_ALIGNMENT_LEFT, true)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(l1)
	vb.add_child(r1)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 10)
	r2.add_child(Access.mark("bad", 32.0))
	var l2 := UI.label(Loc.t("ac_pv_bad"), 22, ink, HORIZONTAL_ALIGNMENT_LEFT, true)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r2.add_child(l2)
	vb.add_child(r2)
	var br := HFlowContainer.new()
	br.add_theme_constant_override("h_separation", 14)
	vb.add_child(br)
	br.add_child(UI.primary(UI.button(Loc.t("ac_pv_btn"), func(): pass, Vector2(180, MIN_TARGET))))
	var ib := VBoxContainer.new()
	var icon_btn := UI.button("", func(): pass, Vector2(MIN_TARGET, MIN_TARGET))
	var ic := UI.icon("heart", 32.0)
	icon_btn.custom_minimum_size = Vector2(MIN_TARGET + 8, MIN_TARGET)
	ic.position = Vector2(20, 12)
	icon_btn.add_child(ic)
	ib.add_child(icon_btn)
	if bool(Save.get_v("ac_labels", true)):
		ib.add_child(UI.label(Loc.t("ac_pv_icon"), 18, ink, HORIZONTAL_ALIGNMENT_CENTER, false))
	br.add_child(ib)
	return Access.plain_panel(vb)


func _check(text: String, on: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.custom_minimum_size = Vector2(320, MIN_TARGET)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.button_pressed = on
	c.add_theme_font_size_override("font_size", UI.fs(22))
	c.toggled.connect(func(v): cb.call(v))
	return c


## Easy mode for little ones: difficulty "easy" (which also sets "assist") plus auto attack.
static func kid_mode() -> bool:
	return Diff.current() == AL.KID_DIFFICULTY and bool(Save.get_v("auto_attack", false))


static func set_kid_mode(on: bool) -> void:
	Diff.store(AL.KID_DIFFICULTY if on else AL.KID_OFF_DIFFICULTY)
	Save.set_v("auto_attack", on)


## Everything this panel owns back to the defaults (the pupil's own shake / motion are restored by reduce motion).
static func reset_defaults() -> void:
	Access.set_reduce_motion(false)
	for k: String in AL.defaults():
		Save.set_v(k, AL.DEFAULTS[k])
	set_kid_mode(false)
	Palette.set_mode(Palette.DEFAULT_MODE)


## True when every visible button is at least 56 px tall (checked by the tests).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true
