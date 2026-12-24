extends Control
## Teacher dashboard. Local and anonymous: nickname + class code only, no personal data.
## The PIN is a light gate against curious students, not real security.
## Classroom tools (lesson codes, importing result codes) use the offline codec in classroom.gd.

const CL := preload("res://src/ui/classroom.gd")

var args: Dictionary = {}
var _http: HTTPRequest
var _status: Label
var _sections: Dictionary = {}   # tab name -> ScrollContainer
var _tabs: Dictionary = {}       # tab name -> Button
var _checks: Dictionary = {}     # episode id -> CheckBox
var _story_cb: CheckBox
var _code_box: VBoxContainer
var _lesson_msg: Label
var _paste: TextEdit
var _imp_status: Label
var _table_box: VBoxContainer
var _rows: Array = []            # decoded result codes (best per nickname + episode + lesson)


func _ready() -> void:
	CL.ensure_strings()
	var content := UI.page(self, Loc.t("teacher_title"), "menu")
	# dev flags only work in debug runs, so an exported (public) build can never skip the PIN
	var cmd := OS.get_cmdline_user_args() if OS.is_debug_build() else PackedStringArray()
	if cmd.has("--export-test"):  # dev: exercise the report export headless
		_dashboard(content)
		_export()
		print("EXPORT ", _status.text)
	elif cmd.has("--teacher-test"):  # dev: open the dashboard without the PIN (screenshots, import test)
		_dashboard(content)
		for a in cmd:
			if a.begins_with("--tab="):
				_show_tab(a.substr(6))
		if cmd.has("--demo-lesson"):  # show a code for the first five episodes without saving it
			var ids: Array = []
			for ep in Data.episodes.slice(0, 5):
				ids.append(str(ep["id"]))
				(_checks[str(ep["id"])] as CheckBox).button_pressed = true
			_show_code(CL.encode_lesson(ids, true))
		if cmd.has("--import-test"):
			_import_test()
	elif bool(args.get("ok", false)):
		_dashboard(content)
	else:
		_gate(content)


func _gate(content: VBoxContainer) -> void:
	var c := CenterContainer.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(c)
	var pn := UI.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.custom_minimum_size = Vector2(420, 0)
	pn.add_child(vb)
	var first := str(Save.get_v("teacher_pin", "")) == ""  # nobody has chosen a PIN yet: choose one now
	vb.add_child(UI.label(Loc.t("t_pin_first") if first else Loc.t("teacher_pin"), 26, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var le := LineEdit.new()
	le.secret = true
	le.max_length = 8
	le.custom_minimum_size = Vector2(0, 52)
	le.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER  # touch screens: show the number pad
	vb.add_child(le)
	var msg := UI.label("", 18, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(msg)
	var go := func():
		if first:
			var p := le.text.strip_edges()
			if p.length() < 4 or not p.is_valid_int() or p[0] == "-" or p[0] == "+":
				msg.text = Loc.t("t_pin_bad")
				return
			Save.set_v("teacher_pin", p)
			Save.save()
			Fx.goto("teacher", {"ok": true})
		elif le.text == str(Save.get_v("teacher_pin", "")):
			Fx.goto("teacher", {"ok": true})
		else:
			msg.text = Loc.t("teacher_wrong")
	le.text_submitted.connect(func(_t): go.call())
	vb.add_child(UI.button(Loc.t("btn_open"), go))
	c.add_child(pn)


func _dashboard(content: VBoxContainer) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	content.add_child(bar)
	for t in ["lesson", "import", "device"]:
		var b := UI.button(Loc.t("t_tab_" + t), _show_tab.bind(t), Vector2(236, 52))
		_tabs[t] = b
		bar.add_child(b)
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
		_sections[t] = sc
		match t:
			"lesson":
				_lesson_section(vb)
			"import":
				_import_section(vb)
			_:
				_device_section(vb)
	# printable material (the test comes with its answer key, so it stays behind the PIN)
	var pr := HFlowContainer.new()
	pr.add_theme_constant_override("h_separation", 10)
	pr.add_theme_constant_override("v_separation", 8)
	content.add_child(pr)
	content.move_child(pr, bar.get_index() + 1)
	for it in [["ws_title", "worksheet"], ["t_exam_short", "exam"], ["lsn_title", "lesson"], ["plt_title", "playtest"], ["bg_title", "bingo"]]:
		var route: String = it[1]
		pr.add_child(UI.button(Loc.t(it[0]), func(): Fx.goto(route, {"back": "teacher", "back_args": {"ok": true}}), Vector2(170, 52)))
	_show_tab(str(args.get("tab", "lesson")))


func _show_tab(t: String) -> void:
	if not _sections.has(t):
		return
	for k in _sections:
		(_sections[k] as Control).visible = k == t
		(_tabs[k] as Button).disabled = k == t


# ---- 1. lesson code: the teacher ticks episodes, the game makes a short code for the board

func _lesson_section(vb: VBoxContainer) -> void:
	# options and the code first, so a fresh code is visible without scrolling; the episode list below
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 16)
	vb.add_child(opts)
	opts.add_child(UI.button(Loc.t("t_make_code"), _make_code, Vector2(300, 58)))
	var ov := VBoxContainer.new()
	ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opts.add_child(ov)
	_story_cb = _check(Loc.t("t_story_ok"), bool(Save.get_v("teacher_lesson_story", true)))
	ov.add_child(_story_cb)
	ov.add_child(UI.label(Loc.t("t_quiz_always"), 17, Color(UI.INK, 0.7)))
	_lesson_msg = UI.label("", 20, UI.RED)
	vb.add_child(_lesson_msg)
	_code_box = VBoxContainer.new()
	_code_box.add_theme_constant_override("separation", 6)
	vb.add_child(_code_box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)
	var head := UI.label(Loc.t("t_lesson_pick"), 24, UI.INDIGO)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	top.add_child(UI.button(Loc.t("t_all"), func(): _set_all(true), Vector2(150, 46)))
	top.add_child(UI.button(Loc.t("t_none"), func(): _set_all(false), Vector2(150, 46)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid)
	var sel: Array = Save.get_v("teacher_lesson_sel", [])
	for ep in Data.episodes:
		var full := "%s  -  %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))]
		var cb := _check(full, sel.has(str(ep["id"])))
		cb.custom_minimum_size = Vector2(565, 46)
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # long titles wrap: touch has no tooltip
		cb.tooltip_text = full
		_checks[str(ep["id"])] = cb
		grid.add_child(cb)
	vb.add_child(UI.label(Loc.t("t_content_warn"), 17, Color(UI.INK, 0.7)))
	var last := str(Save.get_v("teacher_lesson", ""))
	if last != "":
		_show_code(last)


func _check(text: String, on: bool) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = on
	cb.add_theme_font_size_override("font_size", UI.fs(19))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		cb.add_theme_color_override(k, UI.INK)
	# the theme's red "pressed" button look is too dark for a ticked box: use a light gold instead
	cb.add_theme_stylebox_override("normal", UI.box(UI.PAPER, Color(UI.INK, 0.35), 10, 2, 10))
	cb.add_theme_stylebox_override("hover", UI.box(Color("f7e7b5"), UI.RED, 10, 2, 10))
	cb.add_theme_stylebox_override("pressed", UI.box(Color("f3d27a"), UI.INK, 10, 3, 10))
	cb.add_theme_stylebox_override("hover_pressed", UI.box(Color("f3d27a"), UI.RED, 10, 3, 10))
	return cb


func _set_all(on: bool) -> void:
	for id in _checks:
		(_checks[id] as CheckBox).button_pressed = on


func _make_code() -> void:
	var ids: Array = []
	for ep in Data.episodes:
		if (_checks[str(ep["id"])] as CheckBox).button_pressed:
			ids.append(str(ep["id"]))
	if ids.is_empty():
		_lesson_msg.text = Loc.t("t_pick_one")
		return
	_lesson_msg.text = ""
	var code := CL.encode_lesson(ids, _story_cb.button_pressed)
	Save.set_v("teacher_lesson", code)
	Save.set_v("teacher_lesson_sel", ids)
	Save.set_v("teacher_lesson_story", _story_cb.button_pressed)
	Save.save()
	_show_code(code)


func _show_code(code: String) -> void:
	for c in _code_box.get_children():
		c.queue_free()
	var l := CL.decode_lesson(code)
	if not l["ok"]:
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	var pn := UI.panel(vb)
	pn.add_theme_stylebox_override("panel", UI.box(Color("fff4d6"), UI.GOLD, 16, 5, 18))
	_code_box.add_child(pn)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	vb.add_child(hb)
	var big := UI.label(str(l["code"]), 76, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false)
	big.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(big)
	hb.add_child(CL.copy_button(str(l["code"])))
	vb.add_child(UI.label(Loc.t("t_code_hint"), 20, UI.INDIGO))
	var names := PackedStringArray()
	for id in l["ids"]:
		names.append(Loc.pick(Data.episode(id).get("title", "")))
	var opt := ("   |   " + Loc.t("t_story_ok")) if l["story_ok"] else ""
	vb.add_child(UI.label("%d: %s%s" % [names.size(), ", ".join(names), opt], 17, Color(UI.INK, 0.75)))


# ---- 2. result codes: paste, read into a table, export CSV

func _import_section(vb: VBoxContainer) -> void:
	vb.add_child(UI.label(Loc.t("t_import_hint"), 22, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("t_private_note"), 17, Color(UI.INK, 0.7)))
	_paste = TextEdit.new()
	_paste.tab_input_mode = false
	_paste.custom_minimum_size = Vector2(0, 190)
	_paste.placeholder_text = "LAN-A4SY4-R30A7\nMINH-....."
	_paste.add_theme_font_size_override("font_size", 24)
	_paste.add_theme_stylebox_override("normal", UI.box(Color.WHITE, UI.INK, 8, 2, 10))
	_paste.add_theme_stylebox_override("focus", UI.box(Color.WHITE, UI.RED, 8, 3, 10))
	_paste.add_theme_color_override("font_color", UI.INK)
	_paste.add_theme_color_override("caret_color", UI.INK)
	_paste.add_theme_color_override("font_placeholder_color", Color(UI.INK, 0.4))
	_paste.text = str(Save.get_v("teacher_import", ""))
	vb.add_child(_paste)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	vb.add_child(btns)
	btns.add_child(UI.button(Loc.t("t_read"), _read_codes, Vector2(220, 52)))
	btns.add_child(UI.button(Loc.t("t_export_class"), _export_class, Vector2(240, 52)))
	btns.add_child(UI.button(Loc.t("t_clear"), func():
		_paste.text = ""
		_read_codes(), Vector2(140, 52)))
	_imp_status = UI.label("", 19, UI.GREEN)
	vb.add_child(_imp_status)
	_table_box = VBoxContainer.new()
	_table_box.add_theme_constant_override("separation", 8)
	vb.add_child(_table_box)
	if _paste.text.strip_edges() != "":
		_read_codes()


## Better result first: won, then more stars, then a higher quiz score.
func _score(r: Dictionary) -> float:
	var q := float(r["right"]) / float(r["total"]) if int(r["total"]) > 0 else 0.0
	return (1000.0 if r["win"] else 0.0) + float(r["stars"]) * 10.0 + q


func _read_codes() -> void:
	Save.set_v("teacher_import", _paste.text)
	_rows.clear()
	var best: Dictionary = {}
	var bad := PackedStringArray()
	var n := 0
	for line in _paste.text.split("\n"):
		n += 1
		if line.strip_edges() == "":
			continue
		var r := CL.decode_result(line)
		if not r["ok"]:
			bad.append("%s %d: %s" % [Loc.t("t_line"), n, line.strip_edges().left(40)])
			continue
		# a student may play an episode twice: keep their best try
		var key := "%s|%s|%d" % [r["nick"], r["ep"], r["tag"]]
		if not best.has(key) or _score(r) > _score(best[key]):
			best[key] = r
	var order := CL.code_order()
	_rows = best.values()
	_rows.sort_custom(func(a, b):
		if a["nick"] != b["nick"]:
			return str(a["nick"]) < str(b["nick"])
		return order.find(a["ep"]) < order.find(b["ep"]))
	_imp_status.text = "OK: %d" % _rows.size()
	_imp_status.add_theme_color_override("font_color", UI.GREEN)
	if not bad.is_empty():
		_imp_status.text += "   |   %s (%d):\n%s" % [Loc.t("t_bad_lines"), bad.size(), "\n".join(bad)]
		_imp_status.add_theme_color_override("font_color", UI.RED)
	_render_table()


func _lesson_mark(r: Dictionary) -> String:
	var mine := CL.lesson_tag(str(Save.get_v("teacher_lesson", "")))
	if mine < 0:
		return "-"
	return Loc.t("t_lesson_same") if int(r["tag"]) == mine else Loc.t("t_lesson_other")


func _kind(r: Dictionary) -> String:
	if r["watched"]:
		return Loc.t("cl_res_watch")
	return Loc.t("cl_res_win") if r["win"] else Loc.t("cl_res_lose")


func _pct(right: int, total: int) -> String:
	return ("%d%%" % int(round(float(right) / float(total) * 100.0))) if total > 0 else "-"


func _cell(text: String, size: int = 18, color: Color = UI.INK) -> Label:
	return UI.label(text, size, color, HORIZONTAL_ALIGNMENT_LEFT, false)


func _render_table() -> void:
	for c in _table_box.get_children():
		c.queue_free()
	if _rows.is_empty():
		_table_box.add_child(UI.label(Loc.t("t_no_rows"), 20, Color(UI.INK, 0.7)))
		return
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 4)
	_table_box.add_child(grid)
	for h in ["t_col_nick", "t_col_ep", "t_col_result", "cl_stars", "t_col_quiz", "t_col_lesson"]:
		grid.add_child(_cell(Loc.t(h), 19, UI.INDIGO))
	for r in _rows:
		var ep := Data.episode(str(r["ep"]))
		var title := _cell("%s %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))])
		title.custom_minimum_size = Vector2(380, 0)
		title.clip_text = true
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		grid.add_child(_cell(str(r["nick"]), 19, UI.RED))
		grid.add_child(title)
		grid.add_child(_cell(_kind(r)))
		grid.add_child(_cell("-" if r["watched"] else CL.stars_text(int(r["stars"]))))
		grid.add_child(_cell("%d/%d  %s" % [r["right"], r["total"], _pct(int(r["right"]), int(r["total"]))]))
		grid.add_child(_cell(_lesson_mark(r), 17, Color(UI.INK, 0.7)))
	var s := _summary()
	_table_box.add_child(UI.label(Loc.t("t_summary"), 26, UI.RED))
	_table_box.add_child(UI.label("%s: %d   |   %s: %s" % [Loc.t("t_students"), s["students"], Loc.t("t_avg_quiz"), _pct(s["right"], s["total"])], 20))
	for e in s["eps"]:
		var ep := Data.episode(str(e["ep"]))
		_table_box.add_child(UI.label("• %s: %d   |   %s: %.1f   |   %s: %s" % [Loc.pick(ep.get("title", "")), e["n"],
			Loc.t("t_avg_stars"), e["stars"], Loc.t("t_avg_quiz"), _pct(e["right"], e["total"])], 18))
	if not (s["hard"] as Array).is_empty():
		_table_box.add_child(UI.label(Loc.t("t_hardest"), 22, UI.INDIGO))
		for h in s["hard"]:
			_table_box.add_child(UI.label("• (%d %s) %s" % [h["n"], Loc.t("t_wrong_n"), h["text"]], 18))


## Class numbers from the decoded rows. Story-only rows count as students but not in star/quiz averages.
func _summary() -> Dictionary:
	var nicks: Dictionary = {}
	var per: Dictionary = {}
	var wrong: Dictionary = {}
	var right := 0
	var total := 0
	for r in _rows:
		nicks[r["nick"]] = true
		if r["watched"]:
			continue
		if not per.has(r["ep"]):
			per[r["ep"]] = {"ep": r["ep"], "n": 0, "stars_sum": 0, "right": 0, "total": 0}
		var e: Dictionary = per[r["ep"]]
		e["n"] += 1
		e["stars_sum"] += int(r["stars"])
		e["right"] += int(r["right"])
		e["total"] += int(r["total"])
		right += int(r["right"])
		total += int(r["total"])
		for q in r["wrong"]:
			wrong[q] = int(wrong.get(q, 0)) + 1
	var eps: Array = []
	for ep in Data.episodes:
		if per.has(ep["id"]):
			var e: Dictionary = per[ep["id"]]
			e["stars"] = float(e["stars_sum"]) / float(e["n"])
			eps.append(e)
	var text_of: Dictionary = {}
	for qq in Data.quiz:
		text_of[str(qq["id"])] = Loc.pick(qq.get("q", ""))
	var hard: Array = []
	for q in wrong:
		hard.append({"id": q, "n": wrong[q], "text": str(text_of.get(q, q))})
	hard.sort_custom(func(a, b): return int(a["n"]) > int(b["n"]))
	return {"students": nicks.size(), "right": right, "total": total, "eps": eps, "hard": hard.slice(0, 5)}


func _export_class() -> void:
	_read_codes()
	var t := CL.csv_line(["nickname", "episode_id", "episode", "result", "stars", "quiz_right", "quiz_total", "quiz_percent", "lesson", "wrong_questions", "code"])
	for r in _rows:
		t += CL.csv_line([r["nick"], r["ep"], Loc.pick(Data.episode(str(r["ep"])).get("title", "")), _kind(r),
			"" if r["watched"] else str(r["stars"]), r["right"], r["total"], _pct(int(r["right"]), int(r["total"])).trim_suffix("%"),
			_lesson_mark(r), " ".join(PackedStringArray(r["wrong"])), r["code"]])
	var s := _summary()
	t += "\r\n" + CL.csv_line(["summary", "students", s["students"], "quiz_percent", _pct(s["right"], s["total"]).trim_suffix("%")])
	for e in s["eps"]:
		t += CL.csv_line(["episode", e["ep"], Loc.pick(Data.episode(str(e["ep"])).get("title", "")), "n", e["n"],
			"avg_stars", "%.2f" % e["stars"], "quiz_percent", _pct(e["right"], e["total"]).trim_suffix("%")])
	for h in s["hard"]:
		t += CL.csv_line(["hard_question", h["id"], h["text"], "wrong", h["n"]])
	_imp_status.text = CL.deliver("class_results.csv", t) + "\n" + _imp_status.text


## dev: fill the import box with made-up codes (plus junk lines) and read them, then export.
func _import_test() -> void:
	var keep: String = str(Save.get_v("teacher_import", ""))  # do not leave test codes in the real save
	var lesson := str(Save.get_v("teacher_lesson", ""))
	if lesson == "":
		lesson = CL.encode_lesson([Data.episodes[0]["id"], Data.episodes[1]["id"]], true)
	var l := CL.decode_lesson(lesson)
	var lines := PackedStringArray()
	var nicks := ["LAN", "MINH", "HOA", "BAO", "TU"]
	for i in nicks.size():
		for id in l["ids"]:
			var qs := CL._ep_questions(id)
			lines.append(CL.encode_result(nicks[i], lesson, id, {"win": i != 3, "watched": i == 4, "stars": i % 4, "right": 3 + i % 3, "total": 6, "wrong": qs.slice(0, i % 3)}))
	lines.append("XYZ-12345-67890")
	lines.append("hello")
	_paste.text = "\n".join(lines)
	_read_codes()
	_show_tab("import")
	print("IMPORT rows=%d status=%s" % [_rows.size(), _imp_status.text.replace("\n", " / ")])
	_export_class()
	print("IMPORT export: ", _imp_status.text)
	Save.set_v("teacher_import", keep)


# ---- this device: the single-player numbers kept on this computer

func _device_section(vb: VBoxContainer) -> void:
	var nick: String = str(Save.get_v("nickname", ""))
	vb.add_child(UI.label("%s: %s   |   %s: %s" % [Loc.t("set_nick"), nick if nick != "" else "-", Loc.t("set_class"), (str(Save.get_v("class_code", "")) if str(Save.get_v("class_code", "")) != "" else "-")], 22))
	var done := (Save.get_v("done") as Dictionary).size()
	var mins := int(float(Save.get_v("play_seconds", 0.0)) / 60.0)
	vb.add_child(UI.label("%s: %d min   |   %s: %d   |   %s: %d   |   %s: %d/%d   |   %s: %d/%d" % [
		Loc.t("t_playtime"), mins, Loc.t("t_runs"), int(Save.get_v("runs", 0)), Loc.t("t_wins"), int(Save.get_v("wins", 0)),
		Loc.t("t_episodes"), done, Data.episodes.size(), Loc.t("t_codex"), (Save.get_v("codex") as Array).size(), Data.codex.size()], 20))
	vb.add_child(UI.label(Loc.t("t_tutor_q") + ": " + str(int(Save.get_v("tutor_questions", 0))), 20))
	vb.add_child(UI.label(Loc.t("t_by_episode"), 26, UI.INDIGO))
	var weak: Array = []
	for ep in Data.episodes:
		var q: Dictionary = (Save.get_v("quiz") as Dictionary).get(ep["id"], {"right": 0, "wrong": 0})
		var tot := int(q["right"]) + int(q["wrong"])
		var pct := (float(q["right"]) / float(tot) * 100.0) if tot > 0 else -1.0
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var nm := UI.label("%s %s" % [Loc.pick(ep.get("year", "")), Loc.pick(ep.get("title", ""))], 18)
		nm.custom_minimum_size = Vector2(430, 0)
		row.add_child(nm)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(260, 22)
		bar.value = maxf(pct, 0.0)
		bar.show_percentage = false
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", UI.box(Color(UI.INK, 0.15), Color(UI.INK, 0.3), 6, 1, 0))
		bar.add_theme_stylebox_override("fill", UI.box(UI.GREEN, UI.GREEN, 6, 0, 0))  # the theme has no visible fill
		row.add_child(bar)
		var status := "-" if tot == 0 else "%d%% (%d)" % [int(pct), tot]
		if str(ep.get("status", "draft")) == "draft":
			status += "   [" + Loc.t("draft_tag") + "]"
		# no autowrap: inside the scroll panel a wrapping label is squeezed to one letter per line
		var st := UI.label(status, 18, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		st.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(st)
		vb.add_child(row)
		if tot >= 2 and pct < 60.0:
			weak.append(Loc.pick(ep.get("title", "")))
	if not weak.is_empty():
		vb.add_child(UI.label(Loc.t("t_weak") + ": " + ", ".join(weak), 20, UI.RED))
	vb.add_child(UI.label(Loc.t("t_content_warn"), 17, Color(UI.INK, 0.7)))
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	vb.add_child(btns)
	btns.add_child(UI.button(Loc.t("t_export"), _export, Vector2(240, 48)))
	var uc := CheckButton.new()
	uc.text = Loc.t("t_unlock_all")
	uc.button_pressed = bool(Save.get_v("unlock_all", false))
	uc.toggled.connect(func(v): Save.set_v("unlock_all", v))
	btns.add_child(uc)
	btns.add_child(UI.button(Loc.t("t_gen"), _gen_quiz, Vector2(300, 48)))
	_status = UI.label("", 18, UI.GREEN)
	vb.add_child(_status)
	_pin_row(vb)
	_http = HTTPRequest.new()
	_http.timeout = 120.0
	add_child(_http)
	_http.request_completed.connect(_on_gen)


## The default PIN is public (the game is open source and on the web), so let the teacher pick their own.
## It is stored on this device only, like everything else.
func _pin_row(vb: VBoxContainer) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	hb.add_child(UI.label(Loc.t("t_pin_new"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	var le := LineEdit.new()
	le.secret = true
	le.max_length = 8
	le.custom_minimum_size = Vector2(180, 48)
	le.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	hb.add_child(le)
	var msg := UI.label("", 18, UI.GREEN, HORIZONTAL_ALIGNMENT_LEFT, false)
	var save_pin := func():
		var p := le.text.strip_edges()
		if p.length() < 4 or not p.is_valid_int() or p[0] == "-" or p[0] == "+":
			msg.text = Loc.t("t_pin_bad")
			msg.add_theme_color_override("font_color", UI.RED)
			return
		Save.set_v("teacher_pin", p)
		Save.save()
		le.text = ""
		msg.text = Loc.t("t_pin_saved")
		msg.add_theme_color_override("font_color", UI.GREEN)
	le.text_submitted.connect(func(_t): save_pin.call())
	hb.add_child(UI.button(Loc.t("t_pin_set"), save_pin, Vector2(160, 48)))
	hb.add_child(msg)


func _export() -> void:
	var report := {
		"nickname": Save.get_v("nickname"), "class_code": Save.get_v("class_code"),
		"play_minutes": float(Save.get_v("play_seconds", 0.0)) / 60.0, "runs": Save.get_v("runs"), "wins": Save.get_v("wins"),
		"episodes_done": Save.get_v("done"), "codex_unlocked": Save.get_v("codex"), "quiz": Save.get_v("quiz"),
		"generated_at": Time.get_datetime_string_from_system(),
	}
	_status.text = ""
	if not OS.has_feature("web"):  # on the web user:// is hidden browser storage, so only the CSV download is offered
		var f := FileAccess.open("user://report.json", FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(report, "\t"))
			_status.text = Loc.t("t_exported") + " " + ProjectSettings.globalize_path("user://report.json") + "\n"
	# spreadsheet-friendly copy: one row per episode, then one row per question answered
	var t := CL.csv_line(["type", "id", "title", "right", "wrong", "percent"])
	for ep in Data.episodes:
		var q: Dictionary = (Save.get_v("quiz") as Dictionary).get(ep["id"], {"right": 0, "wrong": 0})
		var tot := int(q["right"]) + int(q["wrong"])
		t += CL.csv_line(["episode", str(ep["id"]), Loc.pick(ep.get("title", "")), str(int(q["right"])), str(int(q["wrong"])),
			str(int(float(q["right"]) / float(tot) * 100.0)) if tot > 0 else ""])
	var per: Dictionary = {}
	for r in Save.d["qlog"]:
		var id := str(r["q"])
		if not per.has(id):
			per[id] = [0, 0]
		per[id][0 if r["ok"] else 1] += 1
	var text_of: Dictionary = {}
	for qq in Data.quiz:
		text_of[str(qq["id"])] = Loc.pick(qq.get("q", ""))
	for id in per:
		var n := int(per[id][0]) + int(per[id][1])
		t += CL.csv_line(["question", id, str(text_of.get(id, "")), str(per[id][0]), str(per[id][1]), str(int(float(per[id][0]) / float(n) * 100.0))])
	_status.text += CL.deliver("report.csv", t)


func _gen_quiz() -> void:
	if not Tutor.online:
		_status.text = Loc.t("tutor_offline")
		return
	_status.text = Loc.t("tutor_thinking")
	var ep: Dictionary = Data.episodes[0]
	for e in Data.episodes:
		if Data.is_unlocked(e) and not Save.episode_done(e["id"]):
			ep = e
			break
	var cards: Array = []
	for c in ep.get("codex", []):
		cards.append({"id": c["id"], "title": c["title"], "body": c["body"]})
	_http.request(str(Save.get_v("proxy_url")) + "/quizgen", PackedStringArray(["Content-Type: application/json"]),
		HTTPClient.METHOD_POST, JSON.stringify({"episode": ep["id"], "cards": cards, "n": 4}))


func _on_gen(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if code != 200:
		_status.text = Loc.t("tutor_fail")
		return
	var p: Variant = JSON.parse_string(body.get_string_from_utf8())
	if p is Dictionary and p.has("questions"):
		var f := FileAccess.open("user://quiz_pending.json", FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(p["questions"], "\t"))
		_status.text = "%s: %d  (%s)" % [Loc.t("t_gen_done"), (p["questions"] as Array).size(), ProjectSettings.globalize_path("user://quiz_pending.json")]
