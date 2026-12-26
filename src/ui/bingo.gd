extends Control
## Class history bingo: the teacher prints N different 5x5 cards (HTML), then uses this screen on the
## projector to read clues one by one (answer hidden until revealed), keep the called list and check a
## claimed card by its number. Everything is deterministic per game code (seed). Logic: src/core/bingo_gen.gd.
## Args: back (scene to return to, default "explore").

const Shell := preload("res://src/ui/game_shell.gd")
const BG := preload("res://src/core/bingo_gen.gd")
const WG := preload("res://src/core/worksheet_gen.gd")

var args: Dictionary = {}
var _checks: Dictionary = {}    # episode id -> CheckBox
var _seed: SpinBox
var _ncards: SpinBox
var _lang := "vi"
var _lang_btns: Dictionary = {}
var _status: Label
var _caller: VBoxContainer
# calling state
var _pool: Array = []
var _order: Array = []
var _pos := -1                  # index into _order of the clue on screen
var _called: Dictionary = {}    # pool index -> true
var _clue_head: Label
var _clue_text: Label
var _answer: Label
var _called_lbl: Label
var _verify_no: SpinBox
var _verify_out: Label
var _game_seed := 0


func _ready() -> void:
	var content := Shell.open(self, Loc.t("bg_title"), str(args.get("back", "explore")),
		{"help": Shell.steps([Loc.t("bg_intro")]), "back_args": args.get("back_args", {})})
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


func _wrap(text: String, size: int, color: Color = UI.INK) -> Label:
	var l := UI.label(text, size, color)
	l.custom_minimum_size = Vector2(600, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _check(text: String, on: bool) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = on
	cb.custom_minimum_size = Vector2(0, 56)
	cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # two long titles side by side stay on the screen
	cb.add_theme_font_size_override("font_size", UI.fs(19))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		cb.add_theme_color_override(k, UI.INK)
	cb.add_theme_stylebox_override("normal", UI.box(UI.PAPER, Color(UI.INK, 0.35), 10, 2, 10))
	cb.add_theme_stylebox_override("hover", UI.box(Color("f7e7b5"), UI.RED, 10, 2, 10))
	cb.add_theme_stylebox_override("pressed", UI.box(Color("f3d27a"), UI.INK, 10, 3, 10))
	cb.add_theme_stylebox_override("hover_pressed", UI.box(Color("f3d27a"), UI.RED, 10, 3, 10))
	return cb


func _spin(lo: int, hi: int, v: int) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.value = v
	s.custom_minimum_size = Vector2(150, 56)
	return s


func _build(vb: VBoxContainer) -> void:
	vb.add_child(_wrap(Loc.t("bg_intro"), 20))
	var opt := HFlowContainer.new()
	opt.add_theme_constant_override("h_separation", 12)
	opt.add_theme_constant_override("v_separation", 8)
	vb.add_child(opt)
	opt.add_child(UI.label(Loc.t("bg_seed"), 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	_seed = _spin(1, 9999, 1 + int(Time.get_unix_time_from_system()) % 9999)
	opt.add_child(_seed)
	opt.add_child(UI.label(Loc.t("bg_ncards"), 20, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	_ncards = _spin(1, 60, 30)
	opt.add_child(_ncards)
	for l in ["vi", "en", "both"]:
		var b := UI.button(Loc.t("ws_lang_" + l), _set_lang.bind(l), Vector2(150, 56))
		_lang_btns[l] = b
		opt.add_child(b)
	_set_lang(_lang)

	var acts := HFlowContainer.new()
	acts.add_theme_constant_override("h_separation", 12)
	vb.add_child(acts)
	acts.add_child(UI.button(Loc.t("bg_print"), _print, Vector2(280, 58)))
	acts.add_child(UI.button(Loc.t("bg_start"), _start, Vector2(280, 58)))
	_status = _wrap("", 18, UI.GREEN)
	vb.add_child(_status)

	_caller = VBoxContainer.new()
	_caller.add_theme_constant_override("separation", 10)
	vb.add_child(_caller)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vb.add_child(head)
	var t := UI.label(Loc.t("ws_pick_eps"), 24, UI.INDIGO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(UI.button(Loc.t("ws_all"), func(): _set_all(true), Vector2(150, 56)))
	head.add_child(UI.button(Loc.t("ws_none"), func(): _set_all(false), Vector2(150, 56)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid)
	for ep in Data.episodes:
		var cb := _check("%s  -  %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], true)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.toggled.connect(func(_on: bool): _show_pool())
		_checks[str(ep["id"])] = cb
		grid.add_child(cb)
	_show_pool()


func _set_lang(l: String) -> void:
	_lang = l
	for k in _lang_btns:
		UI.selected(_lang_btns[k], k == l)


func _set_all(on: bool) -> void:
	for id in _checks:
		(_checks[id] as CheckBox).set_pressed_no_signal(on)
	_show_pool()


func _ids() -> Array:
	var ids: Array = []
	for id in _checks:
		if (_checks[id] as CheckBox).button_pressed:
			ids.append(id)
	return ids


func _show_pool() -> void:
	var n := BG.pool(_ids()).size()
	_status.text = "%s: %d" % [Loc.t("bg_pool"), n] + ("" if n >= BG.NEED else "\n" + Loc.t("bg_need_more"))
	_status.add_theme_color_override("font_color", UI.GREEN if n >= BG.NEED else UI.RED)


func _print() -> void:
	var ids := _ids()
	if BG.pool(ids).size() < BG.NEED:
		_show_pool()
		return
	var msg := WG.deliver("bingo_cards.html", BG.html(ids, int(_seed.value), int(_ncards.value), _lang), "text/html")
	_status.text = Loc.t("bg_done") + "\n" + msg
	_status.add_theme_color_override("font_color", UI.GREEN)


# ---------------------------------------------------------------- projector / calling

func _start() -> void:
	var pool := BG.pool(_ids())
	if pool.size() < BG.NEED:  # a game that is being called keeps its own questions
		_show_pool()
		return
	_pool = pool
	_game_seed = int(_seed.value)
	_order = BG.call_order(_pool, _game_seed)
	_pos = -1
	_called.clear()
	for c in _caller.get_children():
		c.queue_free()
	_caller.add_child(UI.label("%s %d" % [Loc.t("bg_seed"), _game_seed], 22, UI.INDIGO))
	_clue_head = UI.label("", 26, UI.RED)
	_caller.add_child(_clue_head)
	_clue_text = _wrap("", 34)
	_caller.add_child(_clue_text)
	_answer = _wrap("", 30, UI.GREEN)
	_caller.add_child(_answer)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 12)
	_caller.add_child(row)
	row.add_child(UI.button(Loc.t("bg_reveal"), _reveal, Vector2(240, 58)))
	var nb := UI.button(Loc.t("bg_next"), _next, Vector2(240, 58))
	row.add_child(nb)
	var vr := HFlowContainer.new()
	vr.add_theme_constant_override("h_separation", 12)
	_caller.add_child(vr)
	vr.add_child(UI.label(Loc.t("bg_verify"), 22, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
	_verify_no = _spin(1, 999, 1)
	vr.add_child(_verify_no)
	vr.add_child(UI.button(Loc.t("bg_check"), _verify, Vector2(180, 58)))
	_verify_out = _wrap("", 22)
	_caller.add_child(_verify_out)
	_called_lbl = _wrap("", 18)
	_caller.add_child(_called_lbl)
	_next()
	nb.grab_focus()


func _item_line(it: Dictionary) -> String:
	return "%s [%s, %s]" % [Loc.pick(it["answer"]), Loc.t(BG.type_key(str(it["type"]))), Loc.t(WG._kind_key(str(it["kind"])))]


func _next() -> void:
	if _pos + 1 >= _order.size():
		_clue_head.text = Loc.t("bg_all_called")
		return
	_pos += 1
	var idx := int(_order[_pos])
	_called[idx] = true
	var it: Dictionary = _pool[idx]
	_clue_head.text = (Loc.t("bg_clue_n") % [_pos + 1, _order.size()]) + "  -  " + Loc.t(BG.type_key(str(it["type"])))
	_clue_text.text = "%s  [%s]" % [Loc.pick(it["clue"]), Loc.t(WG._kind_key(str(it["kind"])))]
	_answer.text = Loc.t("bg_hidden")
	var parts := PackedStringArray()
	for i in range(_pos - 1, -1, -1):  # newest first; the current clue stays hidden until revealed
		parts.append("%d. %s" % [i + 1, _item_line(_pool[int(_order[i])])])
	_called_lbl.text = Loc.t("bg_called") + ":\n" + "\n".join(parts)


func _reveal() -> void:
	if _pos >= 0:
		_answer.text = _item_line(_pool[int(_order[_pos])])


func _verify() -> void:
	var n := int(_verify_no.value)
	var cd := BG.card(_pool, _game_seed, n)
	var lines := BG.check(cd, _called)
	if lines > 0:
		_verify_out.text = Loc.t("bg_win") % [n, lines]
		_verify_out.add_theme_color_override("font_color", UI.GREEN)
	else:
		_verify_out.text = Loc.t("bg_not_yet") % [n, BG.marked(cd, _called)]
		_verify_out.add_theme_color_override("font_color", UI.RED)
