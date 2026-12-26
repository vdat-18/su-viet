extends Control
## Thẻ học: pick episodes and card kinds, then print double-sided flashcards (A4 HTML + .txt) or
## practise them on screen by flipping. Generation lives in src/core/flashcard_gen.gd.
## Args: back (scene to return to, default "explore").

const Platform := preload("res://src/core/platform.gd")
const FG := preload("res://src/core/flashcard_gen.gd")
const WG := preload("res://src/core/worksheet_gen.gd")
const Shell := preload("res://src/ui/game_shell.gd")

var args: Dictionary = {}
var _checks: Dictionary = {}    # episode id -> CheckBox
var _kinds: Dictionary = {}     # kind -> CheckBox
var _lang := "vi"
var _lang_btns: Dictionary = {}
var _status: Label
var _setup: Control
var _practice: Control
var _deck: Array = []
var _idx := 0
var _flipped := false
var _count: Label
var _face: Label
var _meta: Label
var _flip_btn: Button


func _ready() -> void:
	var content := Shell.open(self, Loc.t("fl_title"), str(args.get("back", "explore")), {
		"back_args": args.get("back_args", {}), "help": Shell.steps([Loc.t("fl_intro")]), "keys": Loc.t("fl_keys")})
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(pn)
	_setup = vb
	_lang = Loc.lang if Loc.lang in ["vi", "en"] else "vi"
	_build(vb)
	_practice = _build_practice()
	_practice.visible = false
	content.add_child(_practice)


func _check(text: String, on: bool) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = on
	cb.custom_minimum_size = Vector2(0, 56)
	cb.add_theme_font_size_override("font_size", UI.fs(19))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		cb.add_theme_color_override(k, UI.INK)
	cb.add_theme_stylebox_override("normal", UI.box(UI.PAPER, Color(UI.INK, 0.35), 10, 2, 10))
	cb.add_theme_stylebox_override("hover", UI.box(Color("f7e7b5"), UI.RED, 10, 2, 10))
	cb.add_theme_stylebox_override("pressed", UI.box(Color("f3d27a"), UI.INK, 10, 3, 10))
	cb.add_theme_stylebox_override("hover_pressed", UI.box(Color("f3d27a"), UI.RED, 10, 3, 10))
	return cb


func _build(vb: VBoxContainer) -> void:
	var intro := UI.label(Loc.t("fl_intro"), 19, UI.INK)
	intro.custom_minimum_size = Vector2(600, 0)
	vb.add_child(intro)
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 12)
	top.add_theme_constant_override("v_separation", 8)
	vb.add_child(top)
	top.add_child(UI.button(Loc.t("fl_make"), _make, Vector2(260, 58)))
	top.add_child(UI.primary(UI.button(Loc.t("fl_practice"), _start_practice, Vector2(260, 58))))
	_status = UI.label("", 18, UI.GREEN)
	_status.custom_minimum_size = Vector2(600, 0)
	vb.add_child(_status)

	vb.add_child(UI.label(Loc.t("fl_kinds"), 24, UI.INDIGO))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 6)
	vb.add_child(row)
	for k in FG.KINDS:
		var cb := _check(Loc.t("fl_kind_" + k), true)
		_kinds[k] = cb
		row.add_child(cb)

	var opt := HFlowContainer.new()
	opt.add_theme_constant_override("h_separation", 12)
	vb.add_child(opt)
	var lgl := UI.label(Loc.t("fl_lang"), 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
	lgl.custom_minimum_size = Vector2(110, 0)
	opt.add_child(lgl)
	for l in ["vi", "en", "both"]:
		var b := UI.button(Loc.t("fl_lang_" + l), _set_lang.bind(l), Vector2(150, 56))
		_lang_btns[l] = b
		opt.add_child(b)
	_set_lang(_lang)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vb.add_child(head)
	var t := UI.label(Loc.t("fl_pick_eps"), 24, UI.INDIGO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.custom_minimum_size = Vector2(200, 0)
	head.add_child(t)
	head.add_child(UI.button(Loc.t("fl_all"), func(): _set_all(true), Vector2(150, 56)))
	head.add_child(UI.button(Loc.t("fl_none_btn"), func(): _set_all(false), Vector2(150, 56)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid)
	for ep in Data.episodes:
		var cb := _check("%s  -  %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], false)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # two columns always fit the page
		_checks[str(ep["id"])] = cb
		grid.add_child(cb)


func _build_practice() -> Control:
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	_count = UI.label("", 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	_count.custom_minimum_size = Vector2(300, 0)
	vb.add_child(_count)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 10)
	var pn := UI.panel(card)
	pn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pn.custom_minimum_size = Vector2(0, 260)
	vb.add_child(pn)
	_face = UI.label("", 26, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_face.custom_minimum_size = Vector2(500, 0)
	_face.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(_face)
	_meta = UI.label("", 17, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	_meta.custom_minimum_size = Vector2(500, 0)
	card.add_child(_meta)
	var nav := HFlowContainer.new()
	nav.alignment = FlowContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("h_separation", 12)
	vb.add_child(nav)
	nav.add_child(UI.button(Loc.t("fl_prev"), func(): _go(-1), Vector2(170, 58)))
	_flip_btn = UI.primary(UI.button(Loc.t("fl_flip"), _flip, Vector2(220, 58)))
	nav.add_child(_flip_btn)
	nav.add_child(UI.button(Loc.t("fl_next"), func(): _go(1), Vector2(170, 58)))
	nav.add_child(UI.button(Loc.t("fl_shuffle"), _shuffle, Vector2(170, 58)))
	nav.add_child(UI.quiet(UI.button(Loc.t("fl_back_setup"), _end_practice, Vector2(220, 58))))
	var hint := UI.label(Loc.t("fl_keys"), 16, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	hint.visible = Platform.show_keys()
	hint.custom_minimum_size = Vector2(400, 0)
	vb.add_child(hint)
	return vb


func _set_lang(l: String) -> void:
	_lang = l
	for k in _lang_btns:
		UI.selected(_lang_btns[k], k == l)


func _set_all(on: bool) -> void:
	for id in _checks:
		(_checks[id] as CheckBox).button_pressed = on


func _opts() -> Dictionary:
	var ks: Array = []
	for k in FG.KINDS:
		if (_kinds[k] as CheckBox).button_pressed:
			ks.append(k)
	return {"lang": _lang, "kinds": ks}


func _ids() -> Array:
	var ids: Array = []
	for id in _checks:
		if (_checks[id] as CheckBox).button_pressed:
			ids.append(id)
	return ids


func _fail(key: String) -> void:
	_status.text = Loc.t(key)
	_status.add_theme_color_override("font_color", UI.RED)


func _make() -> void:
	var ids := _ids()
	if ids.is_empty():
		_fail("fl_need_ep")
		return
	var o := _opts()
	if FG.cards(ids, o).is_empty():
		_fail("fl_none")
		return
	var msg := FG.deliver("flashcards.html", FG.html(ids, o), "text/html")
	msg += "\n" + FG.deliver("flashcards.txt", FG.text(ids, o), "text/plain")
	_status.text = Loc.t("fl_done") + "\n" + msg
	_status.add_theme_color_override("font_color", UI.GREEN)


func _start_practice() -> void:
	var ids := _ids()
	if ids.is_empty():
		_fail("fl_need_ep")
		return
	var o := _opts()
	o["lang"] = "en" if Loc.lang == "en" else "vi"   # on screen: the player's own language
	_deck = FG.cards(ids, o)
	if _deck.is_empty():
		_fail("fl_none")
		return
	_idx = 0
	_flipped = false
	(_setup.get_parent().get_parent() as Control).visible = false
	_practice.visible = true
	_show()
	_flip_btn.grab_focus()


func _end_practice() -> void:
	_practice.visible = false
	(_setup.get_parent().get_parent() as Control).visible = true


func _show() -> void:
	if _deck.is_empty():
		return
	var c: Dictionary = _deck[_idx]
	_count.text = Loc.t("fl_card_n") % [_idx + 1, _deck.size()]
	_face.text = str(c["back"]) if _flipped else str(c["front"])
	_meta.text = ("%s  |  %s" % [c["label"], c["source"]]) if _flipped else Loc.t("fl_tap_flip")
	_flip_btn.text = Loc.t("fl_flip_back") if _flipped else Loc.t("fl_flip")


func _flip() -> void:
	_flipped = not _flipped
	_show()


func _go(d: int) -> void:
	if _deck.is_empty():
		return
	_idx = posmod(_idx + d, _deck.size())
	_flipped = false
	_show()


func _shuffle() -> void:
	_deck.shuffle()
	_idx = 0
	_flipped = false
	_show()


func _unhandled_key_input(e: InputEvent) -> void:
	if _practice == null or not _practice.visible or not e.is_pressed():
		return
	var k := e as InputEventKey
	if k == null:
		return
	match k.keycode:
		KEY_LEFT:
			_go(-1)
		KEY_RIGHT:
			_go(1)
		KEY_F:
			_flip()
		_:
			return
	get_viewport().set_input_as_handled()
