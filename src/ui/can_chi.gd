extends Control
## "Đổi năm Can Chi": type or step a solar year (1 CE and later) and see its Can Chi name, zodiac animal,
## the element of its Can, the reign (from a small hand-written table) and the nearest game events.
## Kids tool "Em sinh năm con gì?" and a 5-question quiz. Logic: src/core/can_chi.gd, data: src/data/can_chi.json.
## Args: back (scene to return to, default "explore"), year (int, optional).

const Shell := preload("res://src/ui/game_shell.gd")
const Core := preload("res://src/core/can_chi.gd")

var args: Dictionary = {}
var _d: Dictionary = {}
var _events: Array = []
var _y := 2000
var _page: VBoxContainer
var _scroll: ScrollContainer
var _stat: Label
var _host: VBoxContainer
var _edit: LineEdit
var _big: Label
var _animal_l: Label
var _elem_l: Label
var _reign_l: Label
var _ev_box: VBoxContainer
var _qs: Array = []
var _qi := 0
var _score := 0
var _answered := false
var _qfeed: Label
var _qnext: Button
var _qbtns: Array[Button] = []


func _ready() -> void:
	_d = Core.load_all()
	_events = Core.build_events(Data.episodes, Core.load_yearline())
	_page = Shell.open(self, Loc.t("cc_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("cc_desc")])})
	_page.add_theme_constant_override("separation", 8)
	_stat = Shell.stat(_page, "now")
	var sc := ScrollContainer.new()
	_scroll = sc
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(sc)
	_host = VBoxContainer.new()
	_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host.add_theme_constant_override("separation", 10)
	sc.add_child(_host)
	_y = Core.clamp_year(_d, int(args.get("year", 2000)))
	show_tool()


func _clear() -> void:
	for c in _host.get_children():
		c.queue_free()
		_host.remove_child(c)
	for c in _page.get_children():  # the end card stands in for the scroller
		if c != _scroll:
			_page.remove_child(c)
			c.queue_free()
	_scroll.show()
	_scroll.scroll_vertical = 0
	_qbtns.clear()


func _narrow() -> bool:
	return get_viewport_rect().size.x < 1000.0


# ---- converter ---------------------------------------------------------------------------------

func show_tool() -> void:
	_clear()
	_host.add_child(UI.label(Loc.t("cc_desc"), 20, UI.INDIGO))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_host.add_child(row)
	row.add_child(UI.button(Loc.t("cc_m10"), step.bind(-10), Vector2(72, 56)))
	row.add_child(UI.button(Loc.t("cc_m1"), step.bind(-1), Vector2(72, 56)))
	_edit = LineEdit.new()
	_edit.custom_minimum_size = Vector2(150, 56)
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.max_length = 4
	_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_edit.tooltip_text = Loc.t("cc_year")
	_edit.add_theme_font_size_override("font_size", UI.fs(28))
	_edit.text_submitted.connect(_on_text)
	_edit.focus_exited.connect(func(): _on_text(_edit.text))
	row.add_child(_edit)
	row.add_child(UI.button(Loc.t("cc_p1"), step.bind(1), Vector2(72, 56)))
	row.add_child(UI.button(Loc.t("cc_p10"), step.bind(10), Vector2(72, 56)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var quiz := UI.primary(UI.button(Loc.t("cc_quiz_btn"), start_quiz, Vector2(170, 56)))
	row.add_child(quiz)
	var pc := PanelContainer.new()
	_host.add_child(pc)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	pc.add_child(rv)
	_big = UI.label("", 54, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false)
	_animal_l = UI.label("", 26, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_elem_l = UI.label("", 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_reign_l = UI.label("", 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	for l in [_big, _animal_l, _elem_l, _reign_l]:
		rv.add_child(l)
	_host.add_child(UI.label(Loc.t("cc_events"), 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	_ev_box = VBoxContainer.new()
	_ev_box.add_theme_constant_override("separation", 6)
	_host.add_child(_ev_box)
	_host.add_child(UI.label(Loc.t("cc_kids"), 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
	_host.add_child(UI.label(Loc.t("cc_kids_hint"), 20))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_host.add_child(flow)
	var now := int(Time.get_datetime_dict_from_system().get("year", 2026))
	for by: int in Core.birth_hints(now):
		flow.add_child(UI.button(str(by), set_year.bind(by), Vector2(96, 56)))
	_host.add_child(UI.label(Loc.t("cc_kids_tet"), 18, UI.INDIGO))
	_host.add_child(UI.label(Loc.t("cc_draft") % Core.max_year(_d), 16, Color(UI.INK, 0.8)))
	_refresh()
	quiz.grab_focus()


func step(delta: int) -> void:
	set_year(_y + delta)


func set_year(y: int) -> void:
	_y = Core.clamp_year(_d, y)
	_refresh()


func _on_text(t: String) -> void:
	if _edit == null or not is_instance_valid(_edit):
		return
	if t.strip_edges().is_valid_int():
		_y = Core.clamp_year(_d, int(t))
	_refresh()


func _refresh() -> void:
	if _big == null:
		return
	_edit.text = str(_y)
	_big.text = Core.name_of(_d, _y, Loc.lang)
	_stat.text = _big.text  # stays in sight while the events scroll
	_animal_l.text = Loc.t("cc_animal") % Core.animal(_d, _y, Loc.lang)
	_elem_l.text = Loc.t("cc_element") % Core.element(_d, _y, Loc.lang)
	var r := Core.reign(_d, _y)
	if r.is_empty():
		_reign_l.text = Loc.t("cc_no_reign")
	else:
		_reign_l.text = Loc.t("cc_reign") % [Loc.pick(r["king"]), Loc.pick(r["era"]), int(r["n"])]
	for c in _ev_box.get_children():
		_ev_box.remove_child(c)
		c.queue_free()
	var near := Core.near_events(_events, _y)
	if near.is_empty():
		_ev_box.add_child(UI.label(Loc.t("cc_ev_none"), 20))
	for it: Dictionary in near:
		var ev: Dictionary = it["ev"]
		var tag := Loc.t("cc_ev_exact") if int(it["gap"]) == 0 else Loc.t("cc_ev_gap") % int(it["gap"])
		var yr := str(ev["a"]) if ev["a"] == ev["b"] else "%d–%d" % [ev["a"], ev["b"]]
		var txt := "%s  (%s%s)\n%s" % [Loc.pick(ev["title"]), "~" if ev["approx"] else "", yr, tag]
		_ev_box.add_child(UI.panel(UI.label(txt, 20)))


# ---- quiz ----------------------------------------------------------------------------------------

func start_quiz() -> void:
	_qs = Core.make_quiz(_d, _events, int(Time.get_ticks_usec()))
	_qi = 0
	_score = 0
	_show_question()


func _choice_text(q: Dictionary, v: int) -> String:
	if q["kind"] == "canchi":
		return Core.name_of(_d, v + 4, Loc.lang)
	return Core.animal_of_chi(_d, v, Loc.lang)


func _show_question() -> void:
	_clear()
	if _qs.is_empty():
		_host.add_child(UI.label(Loc.t("cc_no_quiz"), 24, UI.RED))
		_host.add_child(UI.button(Loc.t("cc_to_tool"), show_tool, Vector2(220, 56)))
		return
	if _qi >= _qs.size():
		_show_result()
		return
	var q: Dictionary = _qs[_qi]
	_answered = false
	_stat.text = Loc.t("cc_q_count") % [_qi + 1, _qs.size()]
	var key := "cc_q_canchi" if q["kind"] == "canchi" else "cc_q_animal"
	_host.add_child(UI.label(Loc.t(key) % [q["year"], Loc.pick(q["title"])], 26))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_host.add_child(grid)
	for i in (q["choices"] as Array).size():
		var b := UI.button(_choice_text(q, int(q["choices"][i])), answer.bind(i), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
		_qbtns.append(b)
	_qbtns[0].grab_focus()
	_qfeed = UI.label("", 24, UI.INK)
	_host.add_child(_qfeed)
	var last := _qi == _qs.size() - 1
	_qnext = UI.button(Loc.t("cc_finish") if last else Loc.t("cc_next"), func(): _qi += 1; _show_question(), Vector2(220, 56))
	UI.primary(_qnext)
	_qnext.name = "QNext"
	_qnext.visible = false
	_host.add_child(_qnext)


func _show_result() -> void:
	_scroll.hide()
	var learn: Array = []
	for q: Dictionary in _qs:
		learn.append("%d (%s): %s" % [q["year"], Loc.pick(q["title"]), _choice_text(q, int(q["choices"][int(q["answer"])]))])
	Shell.finish(_page, {"won": _score * 2 >= _qs.size(), "head": Loc.t("cc_score") % [_score, _qs.size()],
		"seal": "best" if _score == _qs.size() else "done", "learn": learn, "note": Loc.t("cc_draft") % Core.max_year(_d),
		"buttons": [[Loc.t("cc_to_tool"), show_tool, "quiet"], [Loc.t("cc_again"), start_quiz, "primary"]]})


func answer(i: int) -> void:
	if _answered or _qi >= _qs.size():
		return
	_answered = true
	var q: Dictionary = _qs[_qi]
	var ok := i == int(q["answer"])
	if ok:
		_score += 1
		_qfeed.text = Loc.t("cc_right")
	else:
		_qfeed.text = Loc.t("cc_wrong") % _choice_text(q, int(q["choices"][int(q["answer"])]))
	for b in _qbtns:
		b.disabled = true
	_qnext.visible = true
	_qnext.grab_focus()
