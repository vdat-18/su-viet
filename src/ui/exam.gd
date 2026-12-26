extends Control
## Bài kiểm tra in được: the teacher picks episodes, question count, question types, a test code and a
## version (A / B); the game writes a student paper, an answer key with the source of each answer, and a
## .txt. Generation lives in src/core/exam_gen.gd. Never touches the save, SRS or quiz log.
## Args: back (scene to return to, default "explore").

const Shell := preload("res://src/ui/game_shell.gd")
const EG := preload("res://src/core/exam_gen.gd")

var args: Dictionary = {}
var _checks: Dictionary = {}    # episode id -> CheckBox
var _types: Dictionary = {}     # type id -> CheckBox
var _nq := 10
var _nq_btns: Dictionary = {}
var _seed: SpinBox
var _ver := "A"
var _ver_btns: Dictionary = {}
var _lang := "vi"
var _lang_btns: Dictionary = {}
var _status: Label


func _ready() -> void:
	var content := Shell.open(self, Loc.t("exm_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("exm_help")]), "back_args": args.get("back_args", {})})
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
	_lang = Loc.lang if Loc.lang in ["vi", "en"] else "vi"
	_build(vb)


func _check(text: String, on: bool) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = text
	cb.custom_minimum_size.y = 56.0
	cb.button_pressed = on
	cb.add_theme_font_size_override("font_size", UI.fs(19))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		cb.add_theme_color_override(k, UI.INK)
	cb.add_theme_stylebox_override("normal", UI.box(UI.PAPER, Color(UI.INK, 0.35), 10, 2, 10))
	cb.add_theme_stylebox_override("hover", UI.box(Color("f7e7b5"), UI.RED, 10, 2, 10))
	cb.add_theme_stylebox_override("pressed", UI.box(Color("f3d27a"), UI.INK, 10, 3, 10))
	cb.add_theme_stylebox_override("hover_pressed", UI.box(Color("f3d27a"), UI.RED, 10, 3, 10))
	return cb


func _row(vb: VBoxContainer, title: String) -> HFlowContainer:
	var t := UI.heading(title, UI.T_H3, UI.INDIGO)
	vb.add_child(t)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 6)
	vb.add_child(row)
	return row


func _build(vb: VBoxContainer) -> void:
	var help := UI.label(Loc.t("exm_help"), 18, UI.INK)
	help.custom_minimum_size = Vector2(700, 0)
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(help)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	vb.add_child(top)
	top.add_child(UI.primary(UI.button(Loc.t("exm_make"), _make, Vector2(300, 64))))
	_status = UI.label("", 18, UI.GREEN)
	_status.custom_minimum_size = Vector2(300, 0)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_status)

	var r1 := _row(vb, Loc.t("exm_nq"))
	for n in [10, 20]:
		var b := UI.button(str(n), _set_nq.bind(n), Vector2(110, 56))
		_nq_btns[n] = b
		r1.add_child(b)
	_set_nq(10)

	var r2 := _row(vb, Loc.t("exm_types"))
	for t in EG.TYPES:
		var cb := _check(Loc.t("exm_type_" + t), true)
		_types[t] = cb
		r2.add_child(cb)

	var r3 := _row(vb, Loc.t("exm_seed"))
	_seed = SpinBox.new()
	_seed.min_value = 1
	_seed.max_value = 999999
	_seed.value = 1
	r3.add_child(_seed)
	r3.add_child(UI.button(Loc.t("exm_seed_new"), _new_seed, Vector2(160, 56)))

	var r4 := _row(vb, Loc.t("exm_version"))
	for v in ["A", "B", "AB"]:
		var b := UI.button(Loc.t("exm_ver_" + v.to_lower()), _set_ver.bind(v), Vector2(150, 56))
		_ver_btns[v] = b
		r4.add_child(b)
	_set_ver("A")

	var r5 := _row(vb, Loc.t("exm_lang"))
	for l in ["vi", "en", "both"]:
		var b := UI.button(Loc.t("exm_lang_" + l), _set_lang.bind(l), Vector2(150, 56))
		_lang_btns[l] = b
		r5.add_child(b)
	_set_lang(_lang)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vb.add_child(head)
	var t := UI.label(Loc.t("exm_pick_eps"), 24, UI.INDIGO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UI.button(Loc.t("exm_all"), func(): _set_all(true), Vector2(150, 56)))
	head.add_child(UI.button(Loc.t("exm_none"), func(): _set_all(false), Vector2(150, 56)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid)
	for ep in Data.episodes:
		var cb := _check("%s  -  %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], false)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # long titles must not push the page wider than the screen
		_checks[str(ep["id"])] = cb
		grid.add_child(cb)


func _set_nq(n: int) -> void:
	_nq = n
	for k in _nq_btns:
		UI.selected(_nq_btns[k], k == n)


func _set_ver(v: String) -> void:
	_ver = v
	for k in _ver_btns:
		UI.selected(_ver_btns[k], k == v)


func _set_lang(l: String) -> void:
	_lang = l
	for k in _lang_btns:
		UI.selected(_lang_btns[k], k == l)


func _new_seed() -> void:
	_seed.value = randi_range(1, 999999)  # only a convenience: the test itself is deterministic for a code


func _set_all(on: bool) -> void:
	for id in _checks:
		(_checks[id] as CheckBox).button_pressed = on


func _ids() -> Array:
	var ids: Array = []
	for id in _checks:
		if (_checks[id] as CheckBox).button_pressed:
			ids.append(id)
	return ids


func _picked_types() -> Array:
	var out: Array = []
	for t in EG.TYPES:
		if (_types[t] as CheckBox).button_pressed:
			out.append(t)
	return out


func _fail(key: String) -> void:
	_status.text = Loc.t(key)
	_status.add_theme_color_override("font_color", UI.RED)


func _make() -> void:
	var ids := _ids()
	if ids.is_empty():
		_fail("exm_need_ep")
		return
	var types := _picked_types()
	if types.is_empty():
		_fail("exm_need_type")
		return
	var vers: Array = ["A", "B"] if _ver == "AB" else [_ver]
	var msg := ""
	var short := ""
	for v in vers:
		var ex := EG.generate(ids, {"nq": _nq, "types": types, "seed": int(_seed.value), "ver": v})
		var got := (ex["qs"] as Array).size()
		if got == 0:
			_fail("exm_need_type")
			return
		if got < _nq:
			short = Loc.t("exm_short") % [got, _nq]
		msg += ("\n" if msg != "" else "") + EG.deliver_all(ex, _lang)
	_status.text = Loc.t("exm_done") + (" " + short if short != "" else "") + "\n" + msg
	_status.add_theme_color_override("font_color", UI.GREEN)
