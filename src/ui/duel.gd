extends Control
## "Đấu trí": pass-and-play quiz duel for two pupils (or teams) on one device.
## Args: back (scene). Nicknames live only in memory. Questions use the quiz data format, but answers
## are NOT recorded in the personal schedule (SRS) or the quiz log: a duel never touches them.
## Merit: +PART_MERIT for each player, +WIN_MERIT more for a winner, once per duel, at most
## DAY_CAP per day (Save keys duel_day / duel_merit_today).

const Journal := preload("res://src/core/journal.gd")
const SRS := preload("res://src/core/srs.gd")  # only for is_vocab() / day_number(): read-only helpers
const ROUND_CHOICES := [5, 8, 10]
const TIMER_SECS := 20
const PART_MERIT := 3
const WIN_MERIT := 2
const DAY_CAP := 12
const LETTERS := "ABCD"

var args: Dictionary = {}
var _body: VBoxContainer
var _names: Array = ["", ""]
var _edits: Array = []
var _sel: Dictionary = {}          # episode id -> bool
var _ep_btns: Dictionary = {}
var _rounds := 8
var _timed := false
var _round_btns: Array = []
var _pool_label: Label
var _start_btn: Button
var _qs: Array = []                # one question per turn
var _t := 0                        # current turn index
var _scores: Array = [0, 0]
var _misses: Array = []            # {p, q}
var _order: Array = []
var _buttons: Array = []
var _answered := false
var _left := 0.0
var _timer_label: Label
var _fb: RichTextLabel
var _static_ui: Dictionary = {}


func _ready() -> void:
	Sfx.music("story")
	var any := false
	for ep: Dictionary in Data.episodes:
		var id := str(ep["id"])
		_sel[id] = Save.episode_done(id)
		any = any or _sel[id]
	if not any and Data.episodes.size() > 0:
		_sel[str(Data.episodes[0]["id"])] = true
	var content := UI.page(self, s("duel_title"), str(args.get("back", "menu")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	sc.add_child(_body)
	_setup()


## UI text; Loc merges src/data/ui/*.json, the file is read directly as a fallback.
func s(key: String) -> String:
	var r := Loc.t(key)
	if r != key:
		return r
	if _static_ui.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/duel.json"))
		if parsed is Dictionary:
			_static_ui = parsed
	return Loc.pick(_static_ui.get(key, key))


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_buttons.clear()
	_ep_btns.clear()
	_round_btns.clear()
	_timer_label = null
	_fb = null


func _focus(c: Variant) -> void:  # Variant: the control may already be freed when this runs deferred
	if is_instance_valid(c) and (c as Control).is_inside_tree():
		(c as Control).grab_focus()


## Large heading drawn with the normal font: the title font lacks some Vietnamese capitals, and
## nicknames are free text. Square brackets are escaped so a nickname cannot inject BBCode.
func _big(text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Control:
	var r := UI.rich("[b]" + text.replace("[", "[lb]") + "[/b]", size)
	r.add_theme_color_override("default_color", color)
	r.horizontal_alignment = align as HorizontalAlignment
	return r


func _center(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return c


# ---------------------------------------------------------------- setup

func _setup() -> void:
	_clear()
	_timed = false
	_body.add_child(UI.label(s("duel_intro"), 20, UI.INDIGO))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_body.add_child(row)
	_edits.clear()
	for i in 2:
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(UI.label(s("duel_name%d" % (i + 1)), 20))
		var le := LineEdit.new()
		le.max_length = 16
		le.text = str(_names[i])
		le.placeholder_text = s("duel_name_hint")
		le.custom_minimum_size = Vector2(0, 56)
		le.add_theme_font_size_override("font_size", UI.fs(22))
		vb.add_child(le)
		row.add_child(vb)
		_edits.append(le)
	_body.add_child(UI.label(s("duel_eps"), 20))
	var quick := HBoxContainer.new()
	quick.add_theme_constant_override("separation", 10)
	_body.add_child(quick)
	quick.add_child(UI.button(s("duel_eps_reached"), func(): _set_eps(true), Vector2(190, 52)))
	quick.add_child(UI.button(s("duel_eps_all"), func(): _set_eps(false, true), Vector2(150, 52)))
	quick.add_child(UI.button(s("duel_eps_none"), func(): _set_eps(false, false, true), Vector2(150, 52)))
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
	_body.add_child(UI.label(s("duel_rounds"), 20))
	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", 10)
	_body.add_child(rr)
	for n: int in ROUND_CHOICES:
		var b := UI.button("", func(): _set_rounds(n), Vector2(150, 56))
		rr.add_child(b)
		_round_btns.append([n, b])
	var cb := CheckBox.new()
	cb.text = s("duel_timer") % TIMER_SECS
	cb.button_pressed = false  # no time pressure by default
	cb.add_theme_font_size_override("font_size", UI.fs(20))
	cb.add_theme_color_override("font_color", UI.INK)
	cb.custom_minimum_size = Vector2(0, 52)
	cb.toggled.connect(func(v: bool): _timed = v)
	_body.add_child(cb)
	_pool_label = UI.label("", 19, UI.INDIGO)
	_body.add_child(_pool_label)
	_start_btn = UI.primary(UI.button(s("duel_start"), _begin, Vector2(320, 64)))
	_center(_start_btn)
	_body.add_child(_start_btn)
	_refresh_setup()


func _set_eps(reached: bool, all := false, none := false) -> void:
	for ep: Dictionary in Data.episodes:
		var id := str(ep["id"])
		_sel[id] = all or (reached and Save.episode_done(id))
	_refresh_setup()


func _toggle_ep(id: String) -> void:
	_sel[id] = not bool(_sel.get(id, false))
	_refresh_setup()


func _set_rounds(n: int) -> void:
	_rounds = n
	_refresh_setup()


## Questions of the chosen episodes (history only; vocabulary has its own practice screen).
func _pool() -> Array:
	return Data.quiz.filter(func(q): return bool(_sel.get(str(q["episode"]), false)) and not SRS.is_vocab(q))


func _max_rounds() -> int:
	return _pool().size() / 2


func _refresh_setup() -> void:
	for ep: Dictionary in Data.episodes:
		var id := str(ep["id"])
		var on := bool(_sel.get(id, false))
		var b: Button = _ep_btns[id]
		b.text = ("✔ " if on else "☐ ") + Loc.pick(ep.get("title", id))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # long English titles wrap instead of being cut
		b.modulate = Color.WHITE if on else Color(1, 1, 1, 0.65)
	for pair in _round_btns:
		var b: Button = pair[1]
		var n: int = pair[0]
		b.text = ("✔ " if n == _rounds else "") + s("duel_rounds_btn") % n
		b.modulate = Color.WHITE if n == _rounds else Color(1, 1, 1, 0.75)
	var mx := _max_rounds()
	if mx < 1:
		_pool_label.text = s("duel_pool_none")
	elif mx < _rounds:
		_pool_label.text = s("duel_pool_short") % mx
	else:
		_pool_label.text = s("duel_pool") % _pool().size()
	_start_btn.disabled = mx < 1


func _begin() -> void:
	for i in 2:
		var n := (_edits[i] as LineEdit).text.strip_edges() if i < _edits.size() else ""
		_names[i] = n
	for i in 2:
		if str(_names[i]) == "":
			_names[i] = s("duel_default%d" % (i + 1))
	if _names[0] == _names[1]:
		_names[1] = str(_names[1]) + " (2)"
	var rounds := mini(_rounds, _max_rounds())
	if rounds < 1:
		return
	var pool := _pool()
	pool.shuffle()
	_qs = pool.slice(0, rounds * 2)
	_t = 0
	_scores = [0, 0]
	_misses = []
	_hand_over()


# ---------------------------------------------------------------- turns

func _total() -> int:
	return _qs.size()


func _hand_over() -> void:
	_clear()
	var p := _t % 2
	var pn := str(_names[p])
	_body.add_child(UI.label(s("duel_turn_no") % [_t + 1, _total()], 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(_big(s("duel_turn_of") % pn, 44, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(UI.label(s("duel_hand_over") % pn, 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(UI.label(s("duel_scores_label"), 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(_big(_score_line(), 28, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var b := UI.primary(UI.button(s("duel_ready") % pn, _question, Vector2(420, 80)))
	_center(b)
	_body.add_child(b)
	_focus.call_deferred(b)


func _score_line() -> String:
	return s("duel_scores") % [_names[0], _scores[0], _names[1], _scores[1]]


func _question() -> void:
	_clear()
	_answered = false
	var q: Dictionary = _qs[_t]
	var p := _t % 2
	var choices: Array = q.get("choices", [])
	_order = range(choices.size())
	_order.shuffle()
	var pn := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pn.add_child(vb)
	_body.add_child(pn)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var hl := UI.label(s("duel_q_head") % [_names[p], _t + 1, _total()], 24, UI.RED)
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	if _timed:
		_left = float(TIMER_SECS)
		_timer_label = UI.label(s("duel_seconds") % TIMER_SECS, 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false)
		head.add_child(_timer_label)
	vb.add_child(UI.rich(Loc.both(q.get("q", "")), 26))
	for slot in _order.size():
		var i: int = _order[slot]
		var label := "%s.  %s" % [LETTERS[slot], Loc.both(choices[i]).replace("[i]", "").replace("[/i]", "")]
		var b := UI.button(label, func(): _pick(i), Vector2(0, 60))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(b)
		_buttons.append([i, b])
	_fb = UI.rich("", 21)
	_fb.visible = false
	vb.add_child(_fb)
	_focus.call_deferred(_buttons[0][1])


func _process(delta: float) -> void:
	if _timer_label == null or _answered:
		return
	_left -= delta
	if _left <= 0.0:
		_pick(-1)
	else:
		_timer_label.text = s("duel_seconds") % ceili(_left)


## i = chosen choice index, -1 when the timer ran out.
func _pick(i: int) -> void:
	if _answered:
		return
	_answered = true
	var q: Dictionary = _qs[_t]
	var p := _t % 2
	var ans := int(q.get("answer", 0))
	var ok := i == ans
	for pair in _buttons:
		var b: Button = pair[1]
		b.disabled = true
		if pair[0] == ans:
			b.add_theme_stylebox_override("disabled", UI.box(Color("bfe0a8"), UI.GREEN, 14, 4, 16))
			b.text = "✔ " + b.text
		elif pair[0] == i:
			b.add_theme_stylebox_override("disabled", UI.box(Color("f0b4a8"), UI.RED, 14, 4, 16))
			b.text = "✘ " + b.text
	if ok:
		_scores[p] = int(_scores[p]) + 1
	else:
		_misses.append({"p": p, "q": q})
	var head := ""
	if ok:
		head = "[b][color=#3f6b3a]✔ " + s("duel_right") + "[/color][/b]"
	else:
		var word := s("duel_timeout") if i < 0 else s("duel_wrong")
		head = "[b][color=#b8321f]✘ " + word + "[/color][/b]  " + s("duel_correct_is") % _choice_text(q, ans)
	_fb.visible = true
	_fb.text = head + "\n" + Loc.both(q.get("explain", ""))
	Sfx.play("good" if ok else "bad")
	var last := _t + 1 >= _total()
	var nb := UI.primary(UI.button(s("duel_see_result") if last else s("duel_next"), _after_answer, Vector2(300, 60)))
	_center(nb)
	(_fb.get_parent() as Control).add_child(nb)
	_focus.call_deferred(nb)


func _after_answer() -> void:
	_t += 1
	if _t >= _total():
		_finish()
	else:
		_hand_over()


func _choice_text(q: Dictionary, idx: int) -> String:
	var ch: Array = q.get("choices", [])
	if idx < 0 or idx >= ch.size():
		return ""
	return Loc.both(ch[idx]).replace("[i]", "").replace("[/i]", "").replace("\n", "  ")


# ---------------------------------------------------------------- end

## Adds the duel's merit (once, called from _finish) within the daily cap. Returns [gain0, gain1].
func _award(winner: int) -> Array:
	var want := [PART_MERIT, PART_MERIT]
	if winner >= 0:
		want[winner] += WIN_MERIT
	var today := SRS.day_number()
	if int(Save.get_v("duel_day", -1)) != today:
		Save.set_v("duel_day", today)
		Save.set_v("duel_merit_today", 0)
	var room := maxi(0, DAY_CAP - int(Save.get_v("duel_merit_today", 0)))
	var gain := [0, 0]
	for p in 2:  # fill each player's share while the daily room lasts
		gain[p] = mini(int(want[p]), room)
		room -= gain[p]
	var total: int = int(gain[0]) + int(gain[1])
	if total > 0:
		Save.add_merit(total)
		Save.set_v("duel_merit_today", int(Save.get_v("duel_merit_today", 0)) + total)
	Save.save()
	return gain


func _finish() -> void:
	Journal.touch("duel")
	_clear()
	var winner := -1
	if _scores[0] != _scores[1]:
		winner = 0 if int(_scores[0]) > int(_scores[1]) else 1
	var gain := _award(winner)
	Sfx.play("win")
	if winner < 0:
		_body.add_child(_big(s("duel_draw"), 44, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		_body.add_child(_big(s("duel_win") % _names[winner], 44, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
		_body.add_child(UI.label(s("duel_win_kind"), 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(_big(s("duel_final") % _score_line(), 30, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var total_gain: int = int(gain[0]) + int(gain[1])
	var want_total := PART_MERIT * 2 + (WIN_MERIT if winner >= 0 else 0)
	if total_gain == 0:
		_body.add_child(UI.label(s("duel_merit_capped"), 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		for p in 2:
			_body.add_child(UI.label(s("duel_merit_line") % [_names[p], gain[p]], 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		if total_gain < want_total:
			_body.add_child(UI.label(s("duel_merit_part"), 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	_body.add_child(row)
	var again := UI.primary(UI.button(s("duel_again"), _setup, Vector2(240, 60)))
	row.add_child(again)
	row.add_child(UI.button(s("duel_leave"), func(): Fx.goto(str(args.get("back", "menu")), {}), Vector2(240, 60)))
	_body.add_child(_big(s("duel_recap"), 28, UI.RED))
	if _misses.is_empty():
		_body.add_child(UI.label(s("duel_recap_none"), 22, UI.GREEN))
	for m: Dictionary in _misses:
		var q: Dictionary = m["q"]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.add_child(UI.label(s("duel_recap_who") % _names[int(m["p"])], 18, UI.INDIGO))
		box.add_child(UI.rich(Loc.both(q.get("q", "")), 21))
		box.add_child(UI.rich("[b]✔ " + s("duel_correct_is") % _choice_text(q, int(q.get("answer", 0))) + "[/b]\n" + Loc.both(q.get("explain", "")), 19))
		_body.add_child(UI.panel(box))
