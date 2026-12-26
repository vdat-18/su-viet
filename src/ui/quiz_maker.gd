extends Control
## "Soan do" (route quiz_maker): players write their own multiple-choice questions, play them and share them
## as a text code. Logic and validation live in src/core/quiz_pack.gd.
## These questions are NOT verified by the game: a notice is on every screen, and they never touch the
## official quiz / exam banks, grades or progress. Save keys: qm_items (the questions), qm_best (best percent),
## qm_runs (rounds played). Text is typed in LineEdit / TextEdit, so a Vietnamese IME works; keys 1-4 answer
## only while a question is shown and nothing is being typed.
## Header, score plaque and end card: game_shell.gd.
## Args: back (scene to return to, default "explore"), seed (int, tests).

const QP := preload("res://src/core/quiz_pack.gd")
const Shell := preload("res://src/ui/game_shell.gd")

var args: Dictionary = {}
var items: Array = []
var mode := "home"
var rounds: Array = []
var idx := 0
var score := 0
var wrong: Array = []          # rounds answered wrongly (for the review)
var answered := false
var finished := false
var _body: VBoxContainer
var _page: VBoxContainer
var _list: ScrollContainer
var _end: Control              # the end card, in the place of the list
var _plaque_on := true
var _score_lbl: Label
var _round_lbl: Label
var _opts: Array[Button] = []
var _del := -1                 # item waiting for a delete confirmation
var _edit_idx := -1
var _q_in: LineEdit
var _a_in: Array[LineEdit] = []
var _c_btns: Array[Button] = []
var _e_in: LineEdit
var _msg: Label
var _code_box: TextEdit
var _import_box: TextEdit
var _pending: Array = []
var _confirm: VBoxContainer


func _ready() -> void:
	Sfx.music("story")
	var content := Shell.open(self, Loc.t("qm_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("qm_intro"), Loc.t("qm_pick_help"), Loc.t("qm_share_intro")])})
	_page = content
	content.add_theme_constant_override("separation", 8)
	var warn := UI.label(Loc.t("qm_notice"), 19, UI.RED)
	var wp := UI.panel(warn)
	wp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(wp)
	var sc := ScrollContainer.new()
	_list = sc
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	sc.add_child(_body)
	items = QP.clean_list(Save.get_v(QP.SAVE_KEY, []))
	show_home()


func _clear() -> void:
	if _end != null:
		_page.remove_child(_end)
		_end.queue_free()
		_end = null
	_list.visible = true
	_list.scroll_vertical = 0
	_readouts(false)
	_opts.clear()
	_a_in.clear()
	_c_btns.clear()
	_q_in = null
	_e_in = null
	_msg = null
	_code_box = null
	_import_box = null
	_confirm = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


## The plaque belongs to a round; a list or a card to read has none.
func _readouts(on: bool) -> void:
	if on != _plaque_on:
		_plaque_on = on
		_page.get_meta("shell").on_card(-1 if on else 1)


func _persist() -> void:
	Save.set_v(QP.SAVE_KEY, items.duplicate(true))
	Save.save()


func _btn(text: String, cb: Callable, h: int = 60) -> Button:
	var b := UI.button(text, cb, Vector2(0, maxi(h, 56)))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _toast(text: String) -> void:
	if Fx.main:
		Fx.main.toast(text)


func _is_touch() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## Message line that starts with a word (never colour alone).
func _say(text: String, bad: bool) -> void:
	if _msg:
		_msg.text = text
		_msg.add_theme_color_override("font_color", UI.RED if bad else UI.GREEN)


# ---- home: the list --------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	mode = "home"
	finished = false
	_body.add_child(UI.label(Loc.t("qm_intro"), 21, UI.INK))
	_body.add_child(UI.label(Loc.t("qm_count") % [items.size(), QP.MAX_ITEMS], 22, UI.INDIGO))
	var best := int(Save.get_v("qm_best", -1))
	if best >= 0:
		_body.add_child(UI.label(Loc.t("qm_best") % best, 19, Color(UI.INK, 0.75)))
	var add := _btn(Loc.t("qm_add"), func(): show_edit(-1))
	_body.add_child(UI.primary(add))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	var play := _btn(Loc.t("qm_play"), func(): start_play(Time.get_ticks_usec()))
	play.disabled = items.is_empty()
	row.add_child(play)
	row.add_child(_btn(Loc.t("qm_share"), show_share))
	if items.is_empty():
		_body.add_child(UI.label(Loc.t("qm_empty"), 21, Color(UI.INK, 0.8)))
	for i in items.size():
		_body.add_child(_item_row(i))
	_body.add_child(UI.label(Loc.t("qm_samples_head"), 22, UI.INDIGO))
	_body.add_child(UI.label(Loc.t("qm_samples_note"), 18, Color(UI.INK, 0.75)))
	_body.add_child(_btn(Loc.t("qm_samples_add"), add_samples))
	add.grab_focus()


func _item_row(i: int) -> Control:
	var it: Dictionary = items[i]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.add_child(UI.label("%d. %s" % [i + 1, it["q"]], 21, UI.INK))
	vb.add_child(UI.label(Loc.t("qm_right_is") % it["a"][it["c"]], 18, UI.GREEN))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	if _del == i:
		var l := UI.label(Loc.t("qm_del_ask"), 19, UI.RED)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(l)
		hb.add_child(_btn(Loc.t("qm_del_yes"), func(): delete_item(i)))
		hb.add_child(_btn(Loc.t("qm_del_no"), func():
			_del = -1
			show_home()))
	else:
		hb.add_child(_btn(Loc.t("qm_edit"), func(): show_edit(i)))
		hb.add_child(_btn(Loc.t("qm_delete"), func():
			_del = i
			show_home()))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return pn


func delete_item(i: int) -> void:
	if i >= 0 and i < items.size():
		items.remove_at(i)
		_persist()
	_del = -1
	show_home()


## Add the 5 example questions (in the current language) to the list. Returns how many were added.
func add_samples() -> int:
	var r := QP.merge(items, QP.samples(Loc.lang))
	items = r["items"]
	_persist()
	var n: int = r["added"]
	show_home()
	_toast(Loc.t("qm_samples_done") % n)
	return n


# ---- edit ------------------------------------------------------------------------------------------------

func _line(text: String, max_len: int, ph: String) -> LineEdit:
	var l := LineEdit.new()
	l.text = text
	l.max_length = max_len
	l.placeholder_text = ph
	l.custom_minimum_size = Vector2(0, 60)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", UI.fs(22))
	l.add_theme_color_override("font_placeholder_color", Color(UI.INK, 0.55))
	l.clear_button_enabled = true
	return l


func show_edit(i: int) -> void:
	_clear()
	mode = "edit"
	_edit_idx = i
	var it: Dictionary = items[i] if i >= 0 and i < items.size() else {"q": "", "a": ["", "", "", ""], "c": -1, "e": ""}
	_body.add_child(UI.label(Loc.t("qm_edit_head") if i >= 0 else Loc.t("qm_new_head"), 26, UI.INDIGO))
	_body.add_child(UI.label(Loc.t("qm_f_q") % QP.Q_MAX, 20, UI.INK))
	_q_in = _line(str(it["q"]), QP.Q_MAX, Loc.t("qm_ph_q"))
	_body.add_child(_q_in)
	_body.add_child(UI.label(Loc.t("qm_f_a") % [QP.A_MIN, QP.A_MAX], 20, UI.INK))
	var group := ButtonGroup.new()
	for k in QP.A_MAX:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		_body.add_child(hb)
		var pick := UI.button(Loc.t("qm_pick"), func(): pass, Vector2(110, 60))
		pick.toggle_mode = true
		pick.button_group = group
		pick.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var kk := k
		pick.toggled.connect(func(_on: bool): _paint_picks())
		hb.add_child(pick)
		_c_btns.append(pick)
		var ans := ""
		if k < (it["a"] as Array).size():
			ans = str(it["a"][k])
		var ph := Loc.t("qm_ph_a") % (k + 1) + (" " + Loc.t("qm_optional") if k >= QP.A_MIN else "")
		var le := _line(ans, QP.ANS_MAX, ph)
		hb.add_child(le)
		_a_in.append(le)
		if int(it["c"]) == kk and ans != "":
			pick.button_pressed = true
	_paint_picks()
	_body.add_child(UI.label(Loc.t("qm_pick_help"), 18, Color(UI.INK, 0.75)))
	_body.add_child(UI.label(Loc.t("qm_f_e") % QP.E_MAX, 20, UI.INK))
	_e_in = _line(str(it["e"]), QP.E_MAX, Loc.t("qm_ph_e"))
	_body.add_child(_e_in)
	_msg = UI.label("", 20, UI.RED)
	_body.add_child(_msg)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	row.add_child(_btn(Loc.t("qm_cancel"), show_home))
	row.add_child(UI.primary(_btn(Loc.t("qm_save"), _on_save)))
	if not _is_touch():
		_q_in.grab_focus.call_deferred()  # a phone would pop its keyboard up at once


func _paint_picks() -> void:
	for b in _c_btns:
		b.text = Loc.t("qm_picked") if b.button_pressed else Loc.t("qm_pick")
		b.modulate = Color(0.6, 0.95, 0.6) if b.button_pressed else Color.WHITE


func _on_save() -> void:
	var answers: Array = []
	var c := -1
	for k in _a_in.size():
		answers.append(_a_in[k].text)
		if _c_btns[k].button_pressed:
			c = k
	var errs := save_item(_q_in.text, answers, c, _e_in.text, _edit_idx)
	if errs.is_empty():
		_toast(Loc.t("qm_saved"))
		show_home()
		return
	var names: Array = []
	for k in errs:
		names.append(Loc.t(str(k)))
	_say(Loc.t("qm_error") % "; ".join(names), true)


## Validate and store one question. answers: up to 4 texts (blank ones in the tail are dropped), c: index of the
## right one in `answers`, at: index to replace (-1 = new). Returns the list of error keys ([] = saved).
func save_item(q: String, answers: Array, c: int, e: String, at: int = -1) -> Array:
	var cleaned: Array = []
	var right := c
	# blank trailing answers are simply not used; a blank one in the middle is an error caught by check_item
	var last := answers.size()
	while last > 0 and QP.clean_text(str(answers[last - 1])) == "":
		last -= 1
	for k in last:
		cleaned.append(str(answers[k]))
	var r := QP.check_item({"q": q, "a": cleaned, "c": right, "e": e})
	if not bool(r["ok"]):
		return r["errs"]
	var item: Dictionary = r["item"]
	if at < 0 and items.size() >= QP.MAX_ITEMS:
		return ["qm_err_too_many"]
	for k in items.size():
		if k != at and str(items[k]["q"]).to_lower() == str(item["q"]).to_lower():
			return ["qm_err_q_dup"]
	if at >= 0 and at < items.size():
		items[at] = item
	else:
		items.append(item)
	_persist()
	return []


# ---- play ------------------------------------------------------------------------------------------------

func start_play(seed_value: int) -> void:
	rounds = QP.session(items, seed_value)
	idx = 0
	score = 0
	wrong = []
	finished = false
	if rounds.is_empty():
		show_home()
		return
	mode = "play"
	_show_round()


func _head() -> void:
	_score_lbl = Shell.stat(_page, "score", "coin")
	_round_lbl = Shell.stat(_page, "round")
	_score_lbl.text = Loc.t("qm_score") % score
	_round_lbl.text = Loc.t("qm_round") % [idx + 1, rounds.size()]
	_readouts(true)


func _show_round() -> void:
	_clear()
	answered = false
	var r: Dictionary = rounds[idx]
	_head()
	var ask := UI.heading(str(r["q"]), UI.T_H2, UI.INK)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(UI.panel(ask))
	var opts: Array = r["opts"]
	for i in opts.size():
		var b := _btn("%d. %s" % [i + 1, opts[i]], func(): choose(i), 64)
		_body.add_child(b)
		_opts.append(b)
	_opts[0].grab_focus()


## Pick option n (0-3). Returns true when right. Ignored when already answered.
func choose(n: int) -> bool:
	if mode != "play" or answered or finished or rounds.is_empty():
		return false
	var r: Dictionary = rounds[idx]
	if n < 0 or n >= (r["opts"] as Array).size():
		return false
	answered = true
	var ok: bool = n == int(r["ok"])
	if ok:
		score += 1
		_score_lbl.text = Loc.t("qm_score") % score
		Shell.bump(_score_lbl)
	else:
		wrong.append(r)
	Sfx.play("good" if ok else "bad")
	for i in _opts.size():
		_opts[i].disabled = true
		if i == int(r["ok"]):
			_opts[i].modulate = Color(0.55, 0.9, 0.55)
		elif i == n:
			_opts[i].modulate = Color(1.0, 0.6, 0.55)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	var said := HBoxContainer.new()
	said.add_theme_constant_override("separation", UI.S3)
	said.add_child(UI.mark("ok" if ok else "bad"))
	said.add_child(UI.label(Loc.t("qm_right") if ok else Loc.t("qm_wrong"), 26, UI.GREEN if ok else UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	vb.add_child(said)
	if not ok:
		vb.add_child(UI.label(Loc.t("qm_answer") % r["opts"][r["ok"]], 21, UI.INK))
	if str(r["e"]) != "":
		vb.add_child(UI.label(str(r["e"]), 20, UI.INK))
	vb.add_child(UI.label(Loc.t("qm_unverified_short"), 17, Color(UI.INK, 0.7)))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var last := idx >= rounds.size() - 1
	var nb := UI.primary(_btn(Loc.t("qm_finish") if last else Loc.t("qm_next"), advance, 64))
	_body.add_child(nb)
	nb.grab_focus()
	return ok


func advance() -> void:
	if not answered or finished or mode != "play":
		return
	idx += 1
	if idx >= rounds.size():
		_show_results()
	else:
		_show_round()


func _show_results() -> void:
	finished = true
	mode = "results"
	answered = false
	var pct := int(round(100.0 * score / maxi(rounds.size(), 1)))
	Save.set_v("qm_runs", int(Save.get_v("qm_runs", 0)) + 1)
	Save.set_v("qm_best", maxi(int(Save.get_v("qm_best", -1)), pct))
	Save.save()
	_clear()
	_list.visible = false
	var won := score * 2 >= rounds.size()
	Sfx.play("win" if won else "lose")
	var learn: Array = []
	for r: Dictionary in wrong:
		var line := "%s\n[color=#%s]%s[/color]" % [_plain(r["q"]), UI.GREEN.to_html(false), _plain(Loc.t("qm_answer") % r["opts"][r["ok"]])]
		learn.append(line + ("\n" + _plain(r["e"]) if str(r["e"]) != "" else ""))
	_end = Shell.finish(_page, {"won": won, "head": Loc.t("qm_result") % [score, rounds.size()], "score": score,
		"score_fmt": "%d/" + str(rounds.size()), "best": Loc.t("qm_best") % int(Save.get_v("qm_best", 0)),
		"seal": Shell.tier(won, false, score, rounds.size()), "stats": [Loc.t("qm_all_right")] if wrong.is_empty() else [],
		"learn_title": Loc.t("qm_review") % wrong.size(), "learn": learn, "note": Loc.t("qm_unverified_short"),
		"buttons": [[Loc.t("qm_home"), show_home, "quiet"],
			[Loc.t("qm_again"), func(): start_play(Time.get_ticks_usec()), "primary"]]}).get_parent()


## A player's own words, safe inside BBCode.
func _plain(v: Variant) -> String:
	return str(v).replace("[", "[lb]")


# ---- share -----------------------------------------------------------------------------------------------

func _box(editable: bool) -> TextEdit:
	var t := TextEdit.new()
	t.tab_input_mode = false
	t.editable = editable
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.custom_minimum_size = Vector2(0, 110)
	t.add_theme_font_size_override("font_size", UI.fs(16))
	t.add_theme_color_override("font_color", UI.INK)
	t.add_theme_color_override("font_readonly_color", UI.INK)
	t.add_theme_stylebox_override("normal", UI.box(Color.WHITE, UI.INK, 8, 2, 10))
	t.add_theme_stylebox_override("read_only", UI.box(Color.WHITE, UI.INK, 8, 2, 10))
	t.add_theme_stylebox_override("focus", UI.box(Color.WHITE, UI.RED, 8, 3, 10))
	return t


func show_share() -> void:
	_clear()
	mode = "share"
	_pending = []
	_body.add_child(UI.label(Loc.t("qm_share_head"), 26, UI.INDIGO))
	_body.add_child(UI.label(Loc.t("qm_share_intro"), 19, Color(UI.INK, 0.85)))
	_body.add_child(UI.label(Loc.t("qm_export_head"), 24, UI.INDIGO))
	_code_box = _box(false)
	_code_box.text = QP.pack(items)
	_body.add_child(_code_box)
	var info := UI.label(Loc.t("qm_export_info") % [items.size(), _code_box.text.length()] if _code_box.text != "" else Loc.t("qm_export_none"), 18, Color(UI.INK, 0.8))
	_body.add_child(info)
	var copy := UI.primary(_btn(Loc.t("qm_copy"), func():
		if _code_box.text != "":
			DisplayServer.clipboard_set(_code_box.text)
			_toast(Loc.t("qm_copied"))))
	_body.add_child(copy)
	_body.add_child(UI.label(Loc.t("qm_import_head"), 24, UI.INDIGO))
	_import_box = _box(true)
	_import_box.placeholder_text = Loc.t("qm_import_hint")
	_body.add_child(_import_box)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	hb.add_child(_btn(Loc.t("qm_paste"), func():
		_import_box.text = DisplayServer.clipboard_get().substr(0, QP.MAX_CODE_CHARS + 1)))
	hb.add_child(UI.primary(_btn(Loc.t("qm_check"), check_import)))
	_msg = UI.label("", 20, UI.RED)
	_body.add_child(_msg)
	_confirm = VBoxContainer.new()
	_confirm.add_theme_constant_override("separation", 8)
	_confirm.visible = false
	_body.add_child(_confirm)
	_body.add_child(_btn(Loc.t("qm_home"), show_home))
	copy.grab_focus()


## Check the pasted text. Nothing is added until the player confirms. Returns the result of QP.unpack.
func check_import() -> Dictionary:
	_clear_confirm()
	var r := QP.unpack(_import_box.text.substr(0, QP.MAX_CODE_CHARS + 1))
	if not bool(r["ok"]):
		_say(Loc.t("qm_error") % Loc.t(str(r["err"])), true)
		return r
	_pending = r["items"]
	_say("", false)
	var m := QP.merge(items, _pending)
	_confirm.visible = true
	_confirm.add_child(UI.label(Loc.t("qm_confirm_head") % _pending.size(), 22, UI.RED))
	_confirm.add_child(UI.label(Loc.t("qm_confirm_body") % [m["added"], m["skipped"]], 19, UI.INK))
	_confirm.add_child(UI.label(Loc.t("qm_unverified_short"), 18, Color(UI.INK, 0.75)))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_confirm.add_child(hb)
	hb.add_child(_btn(Loc.t("qm_confirm_no"), _clear_confirm))
	hb.add_child(UI.primary(_btn(Loc.t("qm_confirm_yes"), do_import)))
	return r


func do_import() -> int:
	if _pending.is_empty():
		return 0
	var m := QP.merge(items, _pending)
	items = m["items"]
	_persist()
	var n: int = m["added"]
	_pending = []
	_toast(Loc.t("qm_imported") % n)
	show_home()
	return n


func _clear_confirm() -> void:
	_pending = []
	if _confirm:
		_confirm.visible = false
		for c in _confirm.get_children():
			c.queue_free()


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var fo := get_viewport().gui_get_focus_owner()
	if fo is LineEdit or fo is TextEdit:
		return  # typing: never steal keys
	var k := (e as InputEventKey).keycode
	if mode == "play" and not answered and not finished and not _opts.is_empty():
		var n := -1
		if k >= KEY_1 and k <= KEY_4:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_4:
			n = k - KEY_KP_1
		if n >= 0:
			choose(n)
			get_viewport().set_input_as_handled()
	elif mode == "play" and answered and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
		advance()
		get_viewport().set_input_as_handled()
