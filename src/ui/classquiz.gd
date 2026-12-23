extends Control
## "Đố cả lớp": projector quiz for a teacher. Args: back (scene), optional eps (Array of episode ids).
## Pupils answer by raising hands or A-B-C-D cards; nothing is typed and nothing is stored per pupil.
## Questions use the quiz data format. Answers are NOT recorded in SRS or the quiz log (like duel.gd);
## the class tally lives in memory only and is thrown away on leaving.

const Pal := preload("res://src/core/palette.gd")
const SRS := preload("res://src/core/srs.gd")  # only for is_vocab(): read-only helper
const COUNT_CHOICES := [5, 10]
const CS := preload("res://src/core/classquiz_score.gd")  # team scoring, in memory only
const LETTERS := "ABCD"
const TEAM_COLORS := [Color("b8321f"), Color("2b5fa8"), Color("2f7a3a"), Color("8a5a00")]  # all carry white text

var args: Dictionary = {}
var _body: VBoxContainer
var _sel: Dictionary = {}          # episode id -> bool
var _ep_btns: Dictionary = {}
var _count := 5
var _count_btns: Array = []
var _timer_secs := 0               # 0 = off, else seconds per answer
var _team_n := 1                   # 1 = whole class (original flow), 2-4 = team mode
var _steal := true
var _names: Array = ["", "", "", ""]
var _match: Dictionary = {}
var _attempt := 0                  # 0 = owner team answers, 1 = stealing team
var _wrong: Array = []             # choice indexes already tried wrong on this question
var _q_winner := -1
var _q_pts := 0
var _team_btns: Array = []
var _timer_btns: Array = []
var _era_btns: Array = []
var _names_box: VBoxContainer
var _steal_cb: CheckBox
var _points_label: Label
var _board: HBoxContainer
var _turn_label: RichTextLabel
var _copy_note: Label
var _pool_label: Label
var _start_btn: Button
var _qs: Array = []
var _t := 0
var _order: Array = []
var _marks: Array = []             # per question: 1 class right, 0 class not yet, -1 not marked
var _revealed := false
var _left := 0.0
var _timer_label: Label
var _fb: RichTextLabel
var _buttons: Array = []
var _tally_label: Label
var _mark_row: HBoxContainer
var _action_btn: Button
var _mode := "setup"
var _static_ui: Dictionary = {}


func _ready() -> void:
	Sfx.music("story")
	var pre: Array = args.get("eps", [])
	for ep: Dictionary in Data.episodes:
		var id := str(ep["id"])
		_sel[id] = pre.has(id) if not pre.is_empty() else Save.episode_done(id)
	if not _sel.values().has(true) and Data.episodes.size() > 0:
		_sel[str(Data.episodes[0]["id"])] = true
	var content := UI.page(self, s("cq_title"), str(args.get("back", "menu")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	sc.add_child(_body)
	_setup()


func s(key: String) -> String:
	var r := Loc.t(key)
	if r != key:
		return r
	if _static_ui.is_empty():
		for f in ["classquiz", "classquiz2"]:
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/%s.json" % f))
			if parsed is Dictionary:
				_static_ui.merge(parsed)
	return Loc.pick(_static_ui.get(key, key))


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_buttons.clear()
	_ep_btns.clear()
	_count_btns.clear()
	_team_btns.clear()
	_timer_btns.clear()
	_era_btns.clear()
	_names_box = null
	_steal_cb = null
	_points_label = null
	_board = null
	_turn_label = null
	_copy_note = null
	_timer_label = null
	_fb = null
	_tally_label = null
	_mark_row = null
	_action_btn = null


func _focus(c: Variant) -> void:
	if is_instance_valid(c) and (c as Control).is_inside_tree():
		(c as Control).grab_focus()


func _big(text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Control:
	var r := UI.rich("[b]" + text.replace("[", "[lb]") + "[/b]", size)
	r.add_theme_color_override("default_color", color)
	r.horizontal_alignment = align as HorizontalAlignment
	return r


func _center(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return c


func _ep_title(id: String) -> String:
	var ep: Dictionary = Data.episode_by_id.get(id, {})
	return Loc.pick(ep.get("title", id))


func _plain(v: Variant) -> String:
	return Loc.both(v).replace("[i]", "").replace("[/i]", "").replace("\n", "  ")


# ---------------------------------------------------------------- setup

func _setup() -> void:
	_clear()
	_mode = "setup"
	_body.add_child(UI.label(s("cq_intro"), 20, UI.INDIGO))
	_body.add_child(UI.label(s("cq2_mode"), 20))
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 10)
	_body.add_child(mrow)
	for n in range(1, CS.MAX_TEAMS + 1):
		var nn: int = n
		var tb := UI.button("", func(): _set_teams(nn), Vector2(170, 56))
		mrow.add_child(tb)
		_team_btns.append([n, tb])
	_body.add_child(UI.label(s("cq2_mode_hint"), 17, UI.INDIGO))
	_names_box = VBoxContainer.new()
	_names_box.add_theme_constant_override("separation", 8)
	_body.add_child(_names_box)
	_rebuild_names()
	_steal_cb = CheckBox.new()
	_steal_cb.text = s("cq2_steal")
	_steal_cb.button_pressed = _steal
	_steal_cb.add_theme_font_size_override("font_size", UI.fs(20))
	_steal_cb.add_theme_color_override("font_color", UI.INK)
	_steal_cb.custom_minimum_size = Vector2(0, 52)
	_steal_cb.toggled.connect(func(v: bool): _steal = v)
	_body.add_child(_steal_cb)
	_points_label = UI.label(s("cq2_points_hint") % [CS.POINTS_OWN, CS.POINTS_STEAL], 17, UI.INDIGO)
	_body.add_child(_points_label)
	_body.add_child(UI.label(s("cq2_eras"), 20))
	var erow := HFlowContainer.new()
	erow.add_theme_constant_override("h_separation", 10)
	erow.add_theme_constant_override("v_separation", 8)
	_body.add_child(erow)
	for era: Dictionary in CS.eras(Data.episodes):
		var ids: Array = era["ids"]
		var eb := UI.button("", func(): _toggle_era(ids), Vector2(0, 52))
		erow.add_child(eb)
		_era_btns.append([era, eb])
	_body.add_child(UI.label(s("cq_eps"), 20))
	var quick := HBoxContainer.new()
	quick.add_theme_constant_override("separation", 10)
	_body.add_child(quick)
	quick.add_child(UI.button(s("cq_eps_reached"), func(): _set_eps(true), Vector2(190, 52)))
	quick.add_child(UI.button(s("cq_eps_all"), func(): _set_eps(false, true), Vector2(150, 52)))
	quick.add_child(UI.button(s("cq_eps_none"), func(): _set_eps(false), Vector2(150, 52)))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_body.add_child(grid)
	for ep: Dictionary in Data.episodes:
		var id := str(ep["id"])
		var b := UI.button("", func(): _toggle_ep(id), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(b)
		_ep_btns[id] = b
	_body.add_child(UI.label(s("cq_count"), 20))
	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", 10)
	_body.add_child(rr)
	for n: int in COUNT_CHOICES:
		var b := UI.button("", func(): _set_count(n), Vector2(170, 56))
		rr.add_child(b)
		_count_btns.append([n, b])
	_body.add_child(UI.label(s("cq2_timer"), 20))
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 10)
	_body.add_child(tr)
	for secs: int in CS.TIMER_CHOICES:
		var ss: int = secs
		var tbn := UI.button("", func(): _set_timer(ss), Vector2(150, 56))
		tr.add_child(tbn)
		_timer_btns.append([secs, tbn])
	_pool_label = UI.label("", 19, UI.INDIGO)
	_body.add_child(_pool_label)
	_start_btn = UI.primary(UI.button(s("cq_start"), _begin, Vector2(320, 64)))
	_center(_start_btn)
	_body.add_child(_start_btn)
	_refresh_setup()


func _set_eps(reached: bool, all := false) -> void:
	for ep: Dictionary in Data.episodes:
		var id := str(ep["id"])
		_sel[id] = all or (reached and Save.episode_done(id))
	_refresh_setup()


func _toggle_ep(id: String) -> void:
	_sel[id] = not bool(_sel.get(id, false))
	_refresh_setup()


func _set_count(n: int) -> void:
	_count = n
	_refresh_setup()


func _set_teams(n: int) -> void:
	_team_n = clampi(n, 1, CS.MAX_TEAMS)
	_rebuild_names()
	_refresh_setup()


func _set_timer(secs: int) -> void:
	_timer_secs = secs
	_refresh_setup()


## Selects every episode of the era, or clears them when they are all selected already.
func _toggle_era(ids: Array) -> void:
	var on := not CS.all_selected(ids, _sel)
	for id in ids:
		_sel[str(id)] = on
	_refresh_setup()


func _team_default(i: int) -> String:
	return s("cq2_team_default") % (i + 1)


## One editable name field per team. Rebuilt only when the team count changes, so typing keeps focus.
func _rebuild_names() -> void:
	if _names_box == null:
		return
	for ch in _names_box.get_children():
		_names_box.remove_child(ch)
		ch.queue_free()
	_names_box.visible = _team_n > 1
	if _team_n < 2:
		return
	_names_box.add_child(UI.label(s("cq2_names"), 20))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_names_box.add_child(row)
	for i in _team_n:
		var idx: int = i
		var le := LineEdit.new()
		le.text = str(_names[i])
		le.placeholder_text = _team_default(i)
		le.max_length = CS.MAX_NAME
		le.custom_minimum_size = Vector2(200, 52)
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		le.add_theme_font_size_override("font_size", UI.fs(22))
		le.add_theme_color_override("font_color", Color.WHITE)
		le.add_theme_color_override("font_placeholder_color", Color(1, 1, 1, 0.75))
		le.add_theme_color_override("caret_color", Color.WHITE)
		le.add_theme_stylebox_override("normal", UI.box(TEAM_COLORS[i], UI.INK, 10, 3, 8))
		le.add_theme_stylebox_override("focus", UI.box(TEAM_COLORS[i], UI.GOLD, 10, 5, 8))
		le.text_changed.connect(func(v: String): _names[idx] = v)
		row.add_child(le)


func _pool() -> Array:
	return CS.pool(Data.quiz, _sel, SRS.is_vocab)


func _refresh_setup() -> void:
	for ep: Dictionary in Data.episodes:
		var id := str(ep["id"])
		var on := bool(_sel.get(id, false))
		var b: Button = _ep_btns[id]
		b.text = ("✔ " if on else "☐ ") + Loc.pick(ep.get("title", id))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # long English titles wrap instead of being cut
		b.modulate = Color.WHITE if on else Color(1, 1, 1, 0.65)
	for pair in _count_btns:
		var b: Button = pair[1]
		var n: int = pair[0]
		b.text = ("✔ " if n == _count else "") + s("cq_count_btn") % n
		b.modulate = Color.WHITE if n == _count else Color(1, 1, 1, 0.75)
	for pair in _team_btns:
		var tb: Button = pair[1]
		var tn: int = pair[0]
		tb.text = ("✔ " if tn == _team_n else "") + (s("cq2_mode_class") if tn == 1 else s("cq2_mode_teams") % tn)
		tb.modulate = Color.WHITE if tn == _team_n else Color(1, 1, 1, 0.75)
	for pair in _timer_btns:
		var rb: Button = pair[1]
		var secs: int = pair[0]
		rb.text = ("✔ " if secs == _timer_secs else "") + (s("cq2_timer_off") if secs == 0 else s("cq_seconds") % secs)
		rb.modulate = Color.WHITE if secs == _timer_secs else Color(1, 1, 1, 0.75)
	for pair in _era_btns:
		var eb: Button = pair[1]
		var era: Dictionary = pair[0]
		var all := CS.all_selected(era["ids"], _sel)
		eb.text = ("✔ " if all else "☐ ") + Loc.pick(era)
		eb.modulate = Color.WHITE if all else Color(1, 1, 1, 0.65)
	if _names_box != null and _names_box.get_child_count() == 0 and _team_n > 1:
		_rebuild_names()
	_names_box.visible = _team_n > 1
	_steal_cb.visible = _team_n > 1
	_points_label.visible = _team_n > 1
	var size := _pool().size()
	if size < 1:
		_pool_label.text = s("cq_pool_none")
	elif size < _count:
		_pool_label.text = s("cq_pool_short") % size
	else:
		_pool_label.text = s("cq_pool") % size
	_start_btn.disabled = size < 1


func _begin() -> void:
	var pool := _pool()
	if pool.is_empty():
		return
	pool.shuffle()
	_qs = pool.slice(0, mini(_count, pool.size()))
	_marks = []
	for i in _qs.size():
		_marks.append(-1)
	_t = 0
	_match = {}
	if _team_n > 1:
		var fb: Array = []
		for i in _team_n:
			fb.append(_team_default(i))
		_match = CS.new_match(CS.clean_names(_names.slice(0, _team_n), fb), _steal)
	_question()


func _teams() -> bool:
	return _team_n > 1 and not _match.is_empty()


# ---------------------------------------------------------------- questions

func _question() -> void:
	_clear()
	_mode = "question"
	_revealed = false
	_attempt = 0
	_wrong = []
	_q_winner = -1
	_q_pts = 0
	var teams := _teams()
	var q: Dictionary = _qs[_t]
	var choices: Array = q.get("choices", [])
	_order = range(choices.size())
	_order.shuffle()
	var head := HBoxContainer.new()
	_body.add_child(head)
	var hl := _big(s("cq_head") % [_t + 1, _qs.size()], 30, UI.RED)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	if not teams:
		_tally_label = UI.label("", 28, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false)
		head.add_child(_tally_label)
	if _timer_secs > 0:
		_left = float(_timer_secs)
		_timer_label = UI.label(s("cq_seconds") % _timer_secs, 40, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false)
		_timer_label.custom_minimum_size = Vector2(150, 0)
		head.add_child(_timer_label)
	if teams:
		_board = HBoxContainer.new()
		_board.add_theme_constant_override("separation", 10)
		_body.add_child(_board)
		_turn_label = UI.rich("", 38)
		_body.add_child(_turn_label)
		_build_board()
		_update_turn()
	_body.add_child(UI.rich(Loc.both(q.get("q", "")), 44))
	for slot in _order.size():
		var i: int = _order[slot]
		var b := UI.button("%s.  %s" % [LETTERS[slot], _plain(choices[i])], (func(sl: int): _pick_slot(sl)).bind(slot) if teams else _reveal, Vector2(0, 84))
		b.add_theme_font_size_override("font_size", 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(b)
		_buttons.append([i, b])
	_fb = UI.rich("", 30)
	_fb.visible = false
	_body.add_child(_fb)
	if not teams:
		_mark_row = HBoxContainer.new()
		_mark_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_mark_row.add_theme_constant_override("separation", 16)
		_mark_row.visible = false
		_body.add_child(_mark_row)
		_mark_row.add_child(UI.label(s("cq_class_ask"), 24, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
		_mark_row.add_child(UI.button(s("cq_class_ok"), func(): _mark(1), Vector2(260, 64)))
		_mark_row.add_child(UI.button(s("cq_class_bad"), func(): _mark(0), Vector2(260, 64)))
	_action_btn = UI.primary(UI.button(s("cq2_skip") if teams else s("cq_reveal"), _reveal, Vector2(360, 72)))
	_center(_action_btn)
	_body.add_child(_action_btn)
	_body.add_child(UI.label(s("cq2_keys") if teams else s("cq_keys"), 16, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	_update_tally()
	_focus.call_deferred(_action_btn)


func _tally() -> Array:
	var ok := 0
	var marked := 0
	for m: int in _marks:
		if m >= 0:
			marked += 1
		if m == 1:
			ok += 1
	return [ok, marked]


func _update_tally() -> void:
	if _tally_label == null:
		return
	var t := _tally()
	_tally_label.text = s("cq_tally") % [t[0], t[1]]


func _mark(v: int) -> void:
	if _mode != "question" or not _revealed or _teams():
		return
	_marks[_t] = v
	_update_tally()
	Sfx.play("good" if v == 1 else "click")


func _process(delta: float) -> void:
	if _timer_label == null or _revealed or _mode != "question":
		return
	_left -= delta
	if _left <= 0.0:
		_timer_label.text = s("cq_timeup")
		if _teams():
			_fail_attempt()
		else:
			_reveal()
	else:
		_timer_label.text = s("cq_seconds") % ceili(_left)


## Reveals the answer; when it is already shown, moves on to the next question.
func _reveal() -> void:
	if _mode != "question":
		return
	if _revealed:
		_next()
		return
	_revealed = true
	if _teams() and int(_marks[_t]) != 1:
		_marks[_t] = 0  # nobody got it: listed as a hard question at the end
	var q: Dictionary = _qs[_t]
	var ans := int(q.get("answer", 0))
	for pair in _buttons:
		var b: Button = pair[1]
		b.disabled = true
		if pair[0] == ans:
			b.add_theme_stylebox_override("disabled", UI.box(Pal.pale("ok", Color("bfe0a8")), Pal.pick("ok", UI.GREEN), 14, 4, 16))
			b.text = "✔ " + b.text
		else:
			b.modulate = Color(1, 1, 1, 0.55)
	_fb.visible = true
	_fb.text = "[b][color=#" + Pal.pick("ok", Color("3f6b3a")).to_html(false) + "]" + (s("cq_answer_is") % _plain(q["choices"][ans])).replace("[", "[lb]") + "[/color][/b]\n" + Loc.both(q.get("explain", ""))
	if _mark_row != null:
		_mark_row.visible = true
	if _teams():
		_build_board()
		_update_turn()
	var last := _t + 1 >= _qs.size()
	_action_btn.text = s("cq_result") if last else s("cq_next")
	Sfx.play("good")
	_focus.call_deferred(_action_btn)


func _next() -> void:
	_t += 1
	if _t >= _qs.size():
		_finish()
	else:
		_question()


func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_ESCAPE:
			_leave()
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			if _mode == "question":
				_reveal()
				get_viewport().set_input_as_handled()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_R:
			if _mode == "question" and not _revealed:
				if _teams() and k.keycode != KEY_R:
					var slot := (k.keycode - KEY_1) if k.keycode <= KEY_4 else (k.keycode - KEY_KP_1)
					_pick_slot(slot)
				else:
					_reveal()
				get_viewport().set_input_as_handled()
		KEY_UP, KEY_DOWN:
			if _mode == "question" and _revealed and not _teams():
				_mark(1 if k.keycode == KEY_UP else 0)
				get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- team mode

func _team_name(i: int) -> String:
	return str(_match["names"][i])


func _team_panel(i: int, active: bool, size: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UI.box(TEAM_COLORS[i], UI.GOLD if active else UI.INK, 14, 8 if active else 3, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var nm := UI.label(("▶ " if active else "") + "%d. %s" % [i + 1, _team_name(i)], size, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	nm.custom_minimum_size = Vector2(120, 0)
	v.add_child(nm)
	v.add_child(UI.label(str(int(_match["scores"][i])), int(size * 1.8), Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, false))
	return p


## Scoreboard in team colours, large enough to read from the back of the room.
func _build_board() -> void:
	if _board == null:
		return
	for ch in _board.get_children():
		_board.remove_child(ch)
		ch.queue_free()
	var acting := CS.team_for_attempt(_match, _t, _attempt)
	for i in CS.team_count(_match):
		_board.add_child(_team_panel(i, i == acting and not _revealed, 26))


func _update_turn() -> void:
	if _turn_label == null:
		return
	var text := ""
	var col: Color = UI.INK
	if _revealed:
		if _q_winner >= 0:
			text = s("cq2_scored") % [_team_name(_q_winner), _q_pts]
			col = TEAM_COLORS[_q_winner]
		else:
			text = s("cq2_nobody")
	else:
		var tm := CS.team_for_attempt(_match, _t, _attempt)
		col = TEAM_COLORS[tm]
		if _attempt == 0:
			text = s("cq2_turn") % _team_name(tm)
		else:
			text = s("cq2_steal_turn") % [_team_name(tm), CS.POINTS_STEAL]
	_turn_label.text = "[b]" + text.replace("[", "[lb]") + "[/b]"
	_turn_label.add_theme_color_override("default_color", col)


## The acting team answers with answer slot A-D (0-3). Right: scores and the answer is shown.
## Wrong: the next team may steal once (if enabled), otherwise the answer is shown.
func _pick_slot(slot: int) -> void:
	if not _teams() or _mode != "question" or _revealed or slot < 0 or slot >= _order.size():
		return
	var i: int = _order[slot]
	if _wrong.has(i):
		return
	var q: Dictionary = _qs[_t]
	var team := CS.team_for_attempt(_match, _t, _attempt)
	var ok := i == int(q.get("answer", 0))
	var pts := CS.answer(_match, team, _attempt, ok)
	if ok:
		_q_winner = team
		_q_pts = pts
		_marks[_t] = 1
		_reveal()
		return
	_wrong.append(i)
	var b: Button = _buttons[slot][1]
	b.disabled = true
	b.modulate = Color(1, 0.6, 0.6, 0.7)
	b.text = "✘ " + b.text
	Sfx.play("click")
	_fail_attempt()


## Wrong answer or timeout: pass to the stealing team, or show the answer when nobody may steal.
func _fail_attempt() -> void:
	_attempt += 1
	if CS.can_steal(_match, _attempt):
		_left = float(_timer_secs)
		_build_board()
		_update_turn()
	else:
		_reveal()


func _leave() -> void:
	Fx.goto(str(args.get("back", "menu")), {})


# ---------------------------------------------------------------- end

func _finish() -> void:
	_clear()
	_mode = "end"
	Sfx.play("win")
	var again: Button
	if _teams():
		again = _finish_teams()
	else:
		var t := _tally()
		_body.add_child(_big(s("cq_end_title"), 48, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
		_body.add_child(_big(s("cq_end_tally") % [t[0], t[1]], 34, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		if int(t[1]) < _qs.size():
			_body.add_child(UI.label(s("cq_end_unmarked") % (_qs.size() - int(t[1])), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
		again = _end_buttons()
	_add_hard_list()
	_body.add_child(UI.label(s("cq_note"), 16, UI.INDIGO))
	_focus.call_deferred(again)


func _end_buttons() -> Button:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_body.add_child(row)
	var again := UI.primary(UI.button(s("cq_again"), _setup, Vector2(240, 60)))
	row.add_child(again)
	row.add_child(UI.button(s("cq_leave"), _leave, Vector2(240, 60)))
	return again


func _add_hard_list() -> void:
	_body.add_child(_big(s("cq_hard"), 30, UI.RED))
	var any := false
	for i in _qs.size():
		if int(_marks[i]) != 0:
			continue
		any = true
		var q: Dictionary = _qs[i]
		var ans := int(q.get("answer", 0))
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.add_child(UI.label(s("cq_from") % _ep_title(str(q.get("episode", ""))), 20, UI.INDIGO))
		box.add_child(UI.rich(Loc.both(q.get("q", "")), 26))
		box.add_child(UI.rich("[b]✔ " + (s("cq_answer_is") % _plain(q["choices"][ans])).replace("[", "[lb]") + "[/b]\n" + Loc.both(q.get("explain", "")), 22))
		_body.add_child(UI.panel(box))
	if not any:
		_body.add_child(UI.label(s("cq_hard_none"), 24, UI.GREEN))


func _summary_text() -> String:
	var L := {
		"title": s("cq2_sum_title") % _qs.size(), "row": s("cq2_sum_row"), "steal_row": s("cq2_sum_steal"),
		"winner": s("cq2_sum_win"), "tie": s("cq2_sum_tie"), "nobody": s("cq2_sum_none"),
	}
	return CS.summary(_match, L, _qs.size())


## Podium and a copyable text summary. Returns the "play again" button for focus.
func _finish_teams() -> Button:
	_body.add_child(_big(s("cq2_podium"), 48, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var w := CS.winners(_match)
	var line := s("cq2_win_none")
	if w.size() == 1:
		line = s("cq2_win_one") % _team_name(w[0])
	elif w.size() > 1:
		var nm: Array = []
		for tm in w:
			nm.append(_team_name(tm))
		line = s("cq2_win_tie") % ", ".join(nm)
	_body.add_child(_big(line, 34, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var pod := HBoxContainer.new()
	pod.alignment = BoxContainer.ALIGNMENT_CENTER
	pod.add_theme_constant_override("separation", 14)
	pod.custom_minimum_size = Vector2(0, 300)
	_body.add_child(pod)
	for r: Dictionary in CS.ranking(_match):
		var tm: int = r["team"]
		var rank: int = r["rank"]
		var col := PanelContainer.new()
		col.size_flags_vertical = Control.SIZE_SHRINK_END
		col.custom_minimum_size = Vector2(230, 300 - (mini(rank, 4) - 1) * 50)
		col.add_theme_stylebox_override("panel", UI.box(TEAM_COLORS[tm], UI.GOLD if rank == 1 else UI.INK, 14, 8 if rank == 1 else 3, 12))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		col.add_child(v)
		v.add_child(UI.label(s("cq2_rank") % rank, 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
		var nm := UI.label(_team_name(tm), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		nm.custom_minimum_size = Vector2(190, 0)
		v.add_child(nm)
		v.add_child(UI.label(s("cq2_pts") % int(r["score"]), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
		pod.add_child(col)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var sum := UI.label(_summary_text(), 20)
	sum.custom_minimum_size = Vector2(400, 0)
	box.add_child(sum)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 12)
	box.add_child(crow)
	crow.add_child(UI.button(s("cq2_copy"), _copy_summary, Vector2(260, 56)))
	_copy_note = UI.label("", 18, UI.GREEN, HORIZONTAL_ALIGNMENT_LEFT, false)
	crow.add_child(_copy_note)
	_body.add_child(UI.panel(box))
	return _end_buttons()


func _copy_summary() -> void:
	DisplayServer.clipboard_set(_summary_text())
	if _copy_note != null:
		_copy_note.text = s("cq2_copied")
	Sfx.play("click")
