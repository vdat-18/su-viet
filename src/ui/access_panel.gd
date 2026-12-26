extends Control
## "Easy to see, easy to use": every comfort setting in one place. One sheet: the rows scroll on the left, the proof
## card (src/ui/setting_row.gd) stays pinned on the right and is stamped "saved" after every change.
## Text size (Access SCALES 100 / 115 / 130), high contrast, reduce motion, screen shake, voice, easy mode for little
## ones, words under picture buttons. Each change is saved at once.
## Logic: src/core/access_logic.gd. Strings: src/data/ui/access_panel.json (ac_). Static screen: no _process.
## Save keys written: text_scale, big_text, high_contrast, reduce_motion (+ shake / motion mirror), shake, voice,
## difficulty + assist + auto_attack (easy mode), ac_labels (new: words under picture buttons, default true).
## Colour-blind palette (pal_mode, src/core/palette.gd; strings pal_ in src/data/ui/palette.json): a three-way selector
## plus a swatch strip; the swatches and the marks on the proof card follow the chosen palette at once.
## Args: back (scene to return to, default "settings").

const AL := preload("res://src/core/access_logic.gd")
const Access := preload("res://src/core/access.gd")
const Palette := preload("res://src/core/palette.gd")
const Diff := preload("res://src/core/difficulty.gd")
const SR := preload("res://src/ui/setting_row.gd")
const MIN_TARGET := 56

var args: Dictionary = {}
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _proof: PanelContainer
var _picture_word: Label
var _shake: CheckButton
var _swatches := {}  # role -> StyleBoxFlat of its chip


func _ready() -> void:
	_build()
	_fit_proof()
	resized.connect(_fit_proof)
	UI.enter(find_child("Sheet", true, false) as Control, "rise")
	for i in mini(_rows.get_child_count(), 8):
		UI.enter(_rows.get_child(i) as Control, "fade", i * 0.03)
	for b: Button in _rows.find_child("SizeRow", true, false).find_children("*", "Button", true, false):
		if b.button_pressed:  # start on the size in use, not on the first one of the row
			b.grab_focus.call_deferred()


## Rebuild the whole page (after a change that re-themes: text size, contrast, reset). The list keeps its place, the
## control in use keeps the focus.
func _rebuild() -> void:
	var at := _scroll.scroll_vertical
	var focus: Array[int] = []  # child numbers from the list down to the control in use
	var used: Node = get_viewport().gui_get_focus_owner()
	if used and _rows.is_ancestor_of(used):
		while used != _rows:
			focus.push_front(used.get_index())
			used = used.get_parent()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_build()
	_fit_proof()
	SR.proof_saved(_proof)
	if not focus.is_empty():
		var again: Node = _rows
		for i in focus:
			again = again.get_child(i)
		(again as Control).grab_focus()
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = at


func _build() -> void:
	var content := UI.page(self, Loc.t("ac_title"), str(args.get("back", "settings")))
	content.name = "Content"
	var body := HBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", UI.S4)
	var sheet := UI.panel(body)
	sheet.name = "Sheet"
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(sheet)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	body.add_child(SR.pull(_scroll))
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", SR.ROW_GAP)
	_scroll.add_child(SR.inset(_rows))
	_proof = _preview()
	body.add_child(_proof)

	_group("ac_grp_see", "lantern")
	var sizes: Array = []
	for s: int in AL.SIZE_LEVELS:
		sizes.append([s, Loc.t("ac_size_%d" % s), 120])
	var cur := Access.text_scale()
	_rows.add_child(SR.choice(Loc.t("ac_size"), sizes, 115 if cur == Access.LEGACY_BIG else cur, func(s: int):
		Save.set_v("text_scale", s)
		Save.set_v("big_text", false)
		_retheme(), "SizeRow"))
	_switch("Contrast", "ac_contrast", Access.high_contrast(), func(v: bool):
		Save.set_v("high_contrast", v)
		_retheme())
	_palette_rows()

	_group("ac_grp_move", "sound_on")
	_switch("Motion", "ac_motion", bool(Save.get_v("reduce_motion", false)), func(v: bool):
		Access.set_reduce_motion(v)
		_shake.set_pressed_no_signal(bool(Save.get_v("shake", true)))  # reduce motion also sets shake
		_saved())
	_shake = _switch("Shake", "ac_shake", bool(Save.get_v("shake", true)), func(v: bool):
		Save.set_v("shake", v)
		_saved())
	_switch("Voice", "ac_voice", bool(Save.get_v("voice", true)), func(v: bool):
		Save.set_v("voice", v)
		_saved())

	_group("ac_grp_kid", "kite")
	var kid := _switch("Kid", "ac_kid", kid_mode(), func(v: bool):
		set_kid_mode(v)
		_saved())
	_rows.remove_child(kid)
	_rows.add_child(SR.noted(kid, [SR.note(Loc.t("ac_kid_note"))]))
	_switch("Labels", "ac_labels", bool(Save.get_v("ac_labels", true)), func(v: bool):
		Save.set_v("ac_labels", v)
		_picture_word.visible = v
		_saved())

	var reset := UI.quiet(UI.button(Loc.t("ac_reset"), func():
		reset_defaults()
		_retheme(), Vector2(260, MIN_TARGET)))
	reset.name = "Reset"
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_rows.add_child(reset)


## Sub-head of a group of rows; a little air above it, except at the top of the list.
func _group(key: String, icon: String) -> void:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_top", 0 if _rows.get_child_count() == 0 else UI.S4)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", UI.S2)
	m.add_child(h)
	var pic := TextureRect.new()
	pic.texture = UI.icon_tex(icon, 28, UI.RED)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(pic)
	var l := UI.heading(Loc.t(key), UI.T_H3, UI.INK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	_rows.add_child(m)


func _switch(node_name: String, key: String, on: bool, cb: Callable) -> CheckButton:
	var c := SR.switch(Loc.t(key), on, cb)
	c.name = node_name
	_rows.add_child(c)
	return c


## Palette selector (default / red-green / blue-yellow) and a strip showing the five semantic colours.
func _palette_rows() -> void:
	var modes: Array = []
	for m: String in Palette.MODES:
		modes.append([m, Loc.t("pal_mode_" + m), 200])
	var row := SR.choice("", modes, Palette.mode(), func(m: String):
		Palette.set_mode(m)
		for r: String in _swatches:
			(_swatches[r] as StyleBoxFlat).bg_color = Palette.color(r)
		_saved(), "PaletteRow")
	var sw := HFlowContainer.new()
	sw.name = "PaletteSwatches"
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw.add_theme_constant_override("h_separation", UI.S4)
	sw.add_theme_constant_override("v_separation", UI.S2)
	for r: String in Palette.ROLES:
		var item := HBoxContainer.new()
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_theme_constant_override("separation", UI.S2)
		var chip := Panel.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.custom_minimum_size = Vector2(32, 32)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_swatches[r] = UI.box(Palette.color(r), UI.INK, UI.R_S, 2, 0)
		chip.add_theme_stylebox_override("panel", _swatches[r])
		item.add_child(chip)
		item.add_child(UI.label(Loc.t("pal_role_" + r), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
		sw.add_child(item)
	var group := SR.noted(row, [sw, SR.note(Loc.t("pal_note"))])
	var words := SR.name_label(Loc.t("pal_title"))
	words.custom_minimum_size.y = 40.0
	words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	group.add_child(words)
	group.move_child(words, 0)
	_rows.add_child(group)


## A change that needs no rebuild: the proof card follows and gets its seal.
func _saved() -> void:
	SR.proof_saved(_proof)


## Re-theme (font sizes, faded text) and redraw this page.
func _retheme() -> void:
	Access.apply(false)
	_rebuild()


## The proof card, with a main button and a picture button (its word follows the "ac_labels" switch).
## They are samples: a tap shows the press, keys and pads skip them.
func _preview() -> PanelContainer:
	var card := SR.proof()
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UI.S4)
	var play := UI.primary(UI.button(Loc.t("ac_pv_btn"), func(): pass, Vector2(150, MIN_TARGET)))
	play.focus_mode = Control.FOCUS_NONE
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(play)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", UI.S1)
	var pic := UI.button_icon("sound_on", "", func(): pass, Vector2(72, MIN_TARGET))
	pic.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pic.tooltip_text = Loc.t("ac_pv_icon")
	pic.focus_mode = Control.FOCUS_NONE
	col.add_child(pic)
	_picture_word = UI.label(Loc.t("ac_pv_icon"), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_CENTER, false)
	_picture_word.visible = bool(Save.get_v("ac_labels", true))
	col.add_child(_picture_word)
	row.add_child(col)
	card.find_child("Preview", true, false).add_child(row)
	return card


func _fit_proof() -> void:
	_proof.custom_minimum_size.x = SR.widths(size.x).y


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
