extends Control
## "Đố cả lớp": projector quiz for a teacher. Args: back (scene), optional eps (Array of episode ids).
## Pupils answer by raising hands or A-B-C-D cards; nothing is typed and nothing is stored per pupil.
## Questions use the quiz data format. Answers are NOT recorded in SRS or the quiz log (like duel.gd);
## the class tally lives in memory only and is thrown away on leaving.

const SRS := preload("res://src/core/srs.gd")  # only for is_vocab(): read-only helper
const COUNT_CHOICES := [5, 10]
const TIMER_SECS := 20
const LETTERS := "ABCD"

var args: Dictionary = {}
var _body: VBoxContainer
var _sel: Dictionary = {}          # episode id -> bool
var _ep_btns: Dictionary = {}
var _count := 5
var _count_btns: Array = []
var _timed := false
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
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/classquiz.json"))
		if parsed is Dictionary:
			_static_ui = parsed
	return Loc.pick(_static_ui.get(key, key))


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_buttons.clear()
	_ep_btns.clear()
	_count_btns.clear()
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
	_timed = false
	_body.add_child(UI.label(s("cq_intro"), 20, UI.INDIGO))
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
	var cb := CheckBox.new()
	cb.text = s("cq_timer") % TIMER_SECS
	cb.button_pressed = false
	cb.add_theme_font_size_override("font_size", UI.fs(20))
	cb.add_theme_color_override("font_color", UI.INK)
	cb.custom_minimum_size = Vector2(0, 52)
	cb.toggled.connect(func(v: bool): _timed = v)
	_body.add_child(cb)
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


func _pool() -> Array:
	return Data.quiz.filter(func(q): return bool(_sel.get(str(q["episode"]), false)) and not SRS.is_vocab(q))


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
	_question()


# ---------------------------------------------------------------- questions

func _question() -> void:
	_clear()
	_mode = "question"
	_revealed = false
	var q: Dictionary = _qs[_t]
	var choices: Array = q.get("choices", [])
	_order = range(choices.size())
	_order.shuffle()
	var head := HBoxContainer.new()
	_body.add_child(head)
	var hl := _big(s("cq_head") % [_t + 1, _qs.size()], 30, UI.RED)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	_tally_label = UI.label("", 28, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false)
	head.add_child(_tally_label)
	if _timed:
		_left = float(TIMER_SECS)
		_timer_label = UI.label(s("cq_seconds") % TIMER_SECS, 40, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false)
		_timer_label.custom_minimum_size = Vector2(150, 0)
		head.add_child(_timer_label)
	_body.add_child(UI.rich(Loc.both(q.get("q", "")), 44))
	for slot in _order.size():
		var i: int = _order[slot]
		var b := UI.button("%s.  %s" % [LETTERS[slot], _plain(choices[i])], _reveal, Vector2(0, 84))
		b.add_theme_font_size_override("font_size", 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(b)
		_buttons.append([i, b])
	_fb = UI.rich("", 30)
	_fb.visible = false
	_body.add_child(_fb)
	_mark_row = HBoxContainer.new()
	_mark_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_mark_row.add_theme_constant_override("separation", 16)
	_mark_row.visible = false
	_body.add_child(_mark_row)
	_mark_row.add_child(UI.label(s("cq_class_ask"), 24, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false))
	_mark_row.add_child(UI.button(s("cq_class_ok"), func(): _mark(1), Vector2(260, 64)))
	_mark_row.add_child(UI.button(s("cq_class_bad"), func(): _mark(0), Vector2(260, 64)))
	_action_btn = UI.primary(UI.button(s("cq_reveal"), _reveal, Vector2(360, 72)))
	_center(_action_btn)
	_body.add_child(_action_btn)
	_body.add_child(UI.label(s("cq_keys"), 16, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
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
	if _mode != "question" or not _revealed:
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
	var q: Dictionary = _qs[_t]
	var ans := int(q.get("answer", 0))
	for pair in _buttons:
		var b: Button = pair[1]
		b.disabled = true
		if pair[0] == ans:
			b.add_theme_stylebox_override("disabled", UI.box(Color("bfe0a8"), UI.GREEN, 14, 4, 16))
			b.text = "✔ " + b.text
		else:
			b.modulate = Color(1, 1, 1, 0.55)
	_fb.visible = true
	_fb.text = "[b][color=#3f6b3a]" + (s("cq_answer_is") % _plain(q["choices"][ans])).replace("[", "[lb]") + "[/color][/b]\n" + Loc.both(q.get("explain", ""))
	_mark_row.visible = true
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
				_reveal()
				get_viewport().set_input_as_handled()
		KEY_UP, KEY_DOWN:
			if _mode == "question" and _revealed:
				_mark(1 if k.keycode == KEY_UP else 0)
				get_viewport().set_input_as_handled()


func _leave() -> void:
	Fx.goto(str(args.get("back", "menu")), {})


# ---------------------------------------------------------------- end

func _finish() -> void:
	_clear()
	_mode = "end"
	Sfx.play("win")
	var t := _tally()
	_body.add_child(_big(s("cq_end_title"), 48, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(_big(s("cq_end_tally") % [t[0], t[1]], 34, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	if int(t[1]) < _qs.size():
		_body.add_child(UI.label(s("cq_end_unmarked") % (_qs.size() - int(t[1])), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_body.add_child(row)
	var again := UI.primary(UI.button(s("cq_again"), _setup, Vector2(240, 60)))
	row.add_child(again)
	row.add_child(UI.button(s("cq_leave"), _leave, Vector2(240, 60)))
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
	_body.add_child(UI.label(s("cq_note"), 16, UI.INDIGO))
	_focus.call_deferred(again)
