extends Control
## So sanh hai su kien: pick two episodes, see a side-by-side table (period, opponent, leader, place,
## key tactic, result) and, for hand-curated pairs only, "giong / khac" lines; then a 6-question quiz.
## Logic lives in src/core/compare_gen.gd; data in src/data/compare.json (AI drafts, check:true, see
## docs/research/compare.md). For pairs without hand-written text the screen says so and writes nothing.
## Args: back (scene to return to, default "menu"), a, b (episode ids to start with).

const CG := preload("res://src/core/compare_gen.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const COL_W := 330.0
const LABEL_W := 170.0

var args: Dictionary = {}
var a_id := ""
var b_id := ""
var mode := "table"          # "table" | "quiz" | "result"
var _ids: Array[String] = []
var _pick_a: OptionButton
var _pick_b: OptionButton
var _body: VBoxContainer
var _content: VBoxContainer
var _pickers: Control
var _scroll: ScrollContainer
var _end: Control            # box of the shell card after the quiz
var _qs: Array = []
var _qi := 0
var _score := 0
var _answered := false
var _round := 0
var _feedback: Label
var _next_btn: Button
var _choice_btns: Array[Button] = []


func _ready() -> void:
	_content = Shell.open(self, Loc.t("cmp_title"), str(args.get("back", "menu")))
	_ids = CG.episode_ids()
	var dp := CG.default_pair()
	a_id = str(args.get("a", dp[0]))
	b_id = str(args.get("b", dp[1]))
	if not _ids.has(a_id):
		a_id = dp[0]
	if not _ids.has(b_id):
		b_id = dp[1]
	_build_pickers(_content)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(sc)
	sc.follow_focus = true
	_scroll = sc
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	sc.add_child(_body)
	_render()


func _ep_name(id: String) -> String:
	var e: Dictionary = Data.episode(id)
	if e.is_empty():
		return id
	return "%s  -  %s" % [Loc.pick(e.get("year", "")), Loc.pick(e.get("title", ""))]


func _build_pickers(content: VBoxContainer) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	content.add_child(hb)
	_pickers = hb
	_pick_a = _make_picker(hb, "cmp_pick_a", a_id, func(i: int): _on_pick(true, i))
	_pick_b = _make_picker(hb, "cmp_pick_b", b_id, func(i: int): _on_pick(false, i))


func _make_picker(parent: Control, label_key: String, current: String, cb: Callable) -> OptionButton:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(vb)
	vb.add_child(UI.label(Loc.t(label_key), 17, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false))
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(0, 56)
	ob.add_theme_font_size_override("font_size", UI.fs(19))
	ob.fit_to_longest_item = false
	ob.clip_text = true
	for i in _ids.size():
		ob.add_item(_ep_name(_ids[i]), i)
		if _ids[i] == current:
			ob.select(i)
	ob.item_selected.connect(cb)
	vb.add_child(ob)
	return ob


func _on_pick(first: bool, index: int) -> void:
	if first:
		select_pair(_ids[index], b_id)
	else:
		select_pair(a_id, _ids[index])


## Set both episodes (used by the pickers and by tests) and go back to the table.
func select_pair(a: String, b: String) -> void:
	if _ids.has(a):
		a_id = a
	if _ids.has(b):
		b_id = b
	_sync_pickers()
	mode = "table"
	_render()


func _sync_pickers() -> void:
	for pair in [[_pick_a, a_id], [_pick_b, b_id]]:
		var ob: OptionButton = pair[0]
		if ob:
			ob.select(_ids.find(pair[1]))


func _clear() -> void:
	for ob: Control in [_pick_a, _pick_b]:
		if ob != null:
			ob.focus_neighbor_bottom = NodePath()  # it led to the button that goes now
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


func _render() -> void:
	_clear()
	if _end != null:
		_content.remove_child(_end)
		_end.queue_free()
		_end = null
	_pickers.visible = mode != "result"
	_scroll.visible = mode != "result"
	match mode:
		"quiz":
			_render_quiz()
		"result":
			_render_result()
		_:
			_render_table()


# ---------------------------------------------------------------- table

func _cell(text: String, bold: bool = false, w: float = COL_W) -> PanelContainer:
	var l := UI.label(text, 19 if not bold else 21, UI.RED if bold else UI.INK)
	l.custom_minimum_size = Vector2(w, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p := UI.card(l, "gold" if bold else "")
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p


func _render_table() -> void:
	if a_id == b_id:
		_body.add_child(UI.label(Loc.t("cmp_same_pick"), 22, UI.RED))
		return
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_body.add_child(grid)
	grid.add_child(Control.new())
	grid.add_child(_cell(_ep_name(a_id), true))
	grid.add_child(_cell(_ep_name(b_id), true))
	for r: Dictionary in CG.rows(a_id, b_id):
		grid.add_child(_cell(Loc.t("cmp_row_" + str(r["id"])), true, LABEL_W))
		grid.add_child(_cell(Loc.pick(r["a"])))
		grid.add_child(_cell(Loc.pick(r["b"])))
	_body.add_child(UI.label(Loc.t("cmp_note"), 17, UI.INK_SOFT))
	_body.add_child(UI.label(Loc.t("cmp_sum_title"), 28, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	var pair: Dictionary = CG.pair_text(a_id, b_id)
	if pair.is_empty():
		_body.add_child(UI.label(Loc.t("cmp_none"), 20))
	else:
		_add_lines("cmp_same", pair.get("same", []), UI.GREEN)
		_add_lines("cmp_diff", pair.get("diff", []), UI.RED)
		_body.add_child(UI.label(Loc.t("cmp_draft"), 17, UI.INK_SOFT))
	var quiz := UI.primary(UI.button(Loc.t("cmp_quiz_btn"), start_quiz, Vector2(0, 56)))
	_body.add_child(quiz)
	for ob: Control in [_pick_a, _pick_b]:   # the table between them has nothing to focus
		ob.focus_neighbor_bottom = ob.get_path_to(quiz)
	quiz.focus_neighbor_top = quiz.get_path_to(_pick_a)


func _add_lines(head_key: String, lines: Array, color: Color) -> void:
	_body.add_child(UI.label(Loc.t(head_key), 22, color, HORIZONTAL_ALIGNMENT_LEFT, false))
	for line in lines:
		var l := UI.label("-  " + Loc.pick(line), 20)
		l.custom_minimum_size = Vector2(600, 0)
		_body.add_child(l)


# ---------------------------------------------------------------- quiz

func start_quiz() -> void:
	_round += 1
	_qs = CG.quiz(a_id, b_id, hash("%s|%s|%d" % [a_id, b_id, _round]) + int(Time.get_unix_time_from_system()))
	_qi = 0
	_score = 0
	_answered = false
	mode = "quiz"
	_render()


func _choice_label(choice: String) -> String:
	match choice:
		"a": return _ep_name(a_id)
		"b": return _ep_name(b_id)
	return Loc.t("cmp_both")


func _render_quiz() -> void:
	_choice_btns.clear()
	_feedback = null
	_next_btn = null
	if _qs.is_empty():
		mode = "table"
		_render_table()
		return
	var q: Dictionary = _qs[_qi]
	_body.add_child(UI.label(Loc.t("cmp_quiz_title"), 28, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	_body.add_child(UI.label(Loc.t("cmp_q_of") % [_qi + 1, _qs.size()], 18, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false))
	var ql := UI.label(Loc.pick(q["q"]), 24)
	ql.custom_minimum_size = Vector2(600, 0)
	_body.add_child(ql)
	for choice in ["a", "b", "both"]:
		var ch: String = choice
		var btn := UI.button(_choice_label(ch), func(): answer(ch), Vector2(0, 56))
		_choice_btns.append(btn)
		_body.add_child(btn)
	_feedback = UI.label("", 22, UI.INK)
	_feedback.custom_minimum_size = Vector2(600, 0)
	_body.add_child(_feedback)
	_next_btn = UI.button(Loc.t("cmp_finish") if _qi == _qs.size() - 1 else Loc.t("cmp_next"), _on_next, Vector2(0, 56))
	_next_btn.visible = false
	_body.add_child(_next_btn)
	_body.add_child(UI.button(Loc.t("cmp_to_table"), _to_table, Vector2(0, 56)))


## Answer the current question with "a", "b" or "both". Returns true when correct.
func answer(choice: String) -> bool:
	if _answered or mode != "quiz" or _qi >= _qs.size():
		return false
	_answered = true
	var q: Dictionary = _qs[_qi]
	var ok: bool = choice == str(q["answer"])
	if ok:
		_score += 1
	if _feedback:
		_feedback.text = Loc.t("cmp_right") if ok else Loc.t("cmp_wrong") % _choice_label(str(q["answer"]))
		_feedback.add_theme_color_override("font_color", UI.GREEN if ok else UI.RED)
	for b in _choice_btns:
		b.disabled = true
	if _next_btn:
		_next_btn.visible = true
	return ok


func _on_next() -> void:
	if not _answered:
		return
	_answered = false
	_qi += 1
	mode = "quiz" if _qi < _qs.size() else "result"
	_render()


func _to_table() -> void:
	mode = "table"
	_render()


func _render_result() -> void:
	var n := _qs.size()
	_end = Shell.finish(_content, {"won": _score * 2 >= n, "head": Loc.t("cmp_quiz_title"), "stars": _score, "stars_total": n,
		"stats": [Loc.t("cmp_score") % [_score, n]], "note": Loc.t("cmp_quiz_few") if n < CG.MAX_Q else "",
		"buttons": [[Loc.t("cmp_to_table"), _to_table, "quiet"], [Loc.t("cmp_again"), start_quiz, "primary", "Again"]]}).get_parent()
