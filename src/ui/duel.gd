extends Control
## "Đấu trí": pass-and-play quiz duel for two pupils (or teams) on one device.
## Args: back (scene). Nicknames live only in memory. Questions use the quiz data format, but answers
## are NOT recorded in the personal schedule (SRS) or the quiz log: a duel never touches them.
## Merit: +PART_MERIT for each player, +WIN_MERIT more for a winner, once per duel, at most
## DAY_CAP per day (Save keys duel_day / duel_merit_today).

const Journal := preload("res://src/core/journal.gd")
const SRS := preload("res://src/core/srs.gd")  # only for is_vocab() / day_number(): read-only helpers
const Shell := preload("res://src/ui/game_shell.gd")
const ROUND_CHOICES := [5, 8, 10]
const TIMER_SECS := 20
const PART_MERIT := 3
const WIN_MERIT := 2
const DAY_CAP := 12
const LETTERS := "ABCD"
const INKS: Array[Color] = [UI.RED, UI.INDIGO]  # one colour per player, always beside the name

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
var _time_bar: ProgressBar
var _shown_sec := -1
var _paused := false               # the rules are open
var _fb: Control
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
	_body = Shell.open(self, s("duel_title"), str(args.get("back", "menu")),
		{"help": Shell.steps([s("duel_intro")]), "on_help": _on_help})
	_setup()


## The clock stands still while the rules are open, and the question is out of sight.
func _on_help(open: bool) -> void:
	_paused = open
	_body.visible = not (open and _timer_label != null and not _answered)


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
	_time_bar = null
	_fb = null


func _focus(c: Variant) -> void:  # Variant: the control may already be freed when this runs deferred
	if is_instance_valid(c) and (c as Control).is_inside_tree():
		(c as Control).grab_focus()


## Large line in the body typeface: the title font lacks some Vietnamese capitals, and nicknames are free text.
## A Label, so a nickname cannot inject BBCode.
func _big(text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := UI.label(text, size, color, align)
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	return l


## Both players side by side: name, score and an optional line; `lit` = whose card stands out (-1 = nobody's).
func _score_board(lit: int, notes: Array = []) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S4)
	for p in 2:
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		vb.add_child(_big(str(_names[p]), UI.T_H3, INKS[p], HORIZONTAL_ALIGNMENT_CENTER))
		vb.add_child(UI.misprint(UI.label(str(_scores[p]), 56, INKS[p], HORIZONTAL_ALIGNMENT_CENTER, false)))
		if p < notes.size() and str(notes[p]) != "":
			vb.add_child(UI.label(notes[p], UI.T_BODY, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
		var card := UI.card(vb, "gold" if p == lit else "")
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
	return row


## A sheet in the middle of the page; it scrolls when the text is long. Returns the column inside.
func _sheet(width: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(cc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S4)
	var sheet := UI.panel(vb)
	sheet.custom_minimum_size.x = minf(width, get_viewport_rect().size.x - 104.0)
	cc.add_child(sheet)
	UI.enter(sheet)
	return vb


# ---------------------------------------------------------------- setup

func _setup() -> void:
	_clear()
	_timed = false
	# left: the episodes
	var eps := VBoxContainer.new()
	eps.add_theme_constant_override("separation", UI.S3)
	eps.add_child(UI.label(s("duel_intro"), UI.T_CAPTION, UI.INK_SOFT))
	var quick := HBoxContainer.new()
	quick.add_theme_constant_override("separation", UI.S3)
	eps.add_child(quick)
	for it: Array in [["duel_eps_reached", func(): _set_eps(true)], ["duel_eps_all", func(): _set_eps(false, true)],
			["duel_eps_none", func(): _set_eps(false, false, true)]]:
		var b := UI.quiet(UI.button(s(it[0]), it[1], Vector2(130, 56)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quick.add_child(b)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	eps.add_child(grid)
	for ep: Dictionary in Data.episodes:
		var id := str(ep["id"])
		var b := UI.button(Loc.pick(ep.get("title", id)), func(): _toggle_ep(id), Vector2(200, 72))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # long English titles wrap instead of being cut
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(b)
		_ep_btns[id] = b
	# right: who plays, how long
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", UI.S2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	who.add_child(row)
	_edits.clear()
	for i in 2:
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", UI.S1)
		vb.add_child(_big(s("duel_name%d" % (i + 1)), UI.T_CAPTION, INKS[i]))
		var le := LineEdit.new()
		le.max_length = 16
		le.text = str(_names[i])
		le.placeholder_text = s("duel_default%d" % (i + 1))
		le.tooltip_text = s("duel_name_hint")
		le.custom_minimum_size = Vector2(0, 56)
		le.add_theme_font_size_override("font_size", UI.fs(UI.T_BODY))
		vb.add_child(le)
		row.add_child(vb)
		_edits.append(le)
	who.add_child(UI.label(s("duel_name_hint"), UI.T_MICRO, UI.INK_SOFT))
	who.add_child(_big(s("duel_rounds"), UI.T_CAPTION, UI.INK))
	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", UI.S2)
	who.add_child(rr)
	for n: int in ROUND_CHOICES:
		var b := UI.button(str(n), func(): _set_rounds(n), Vector2(0, 56))
		b.tooltip_text = s("duel_rounds_btn") % n
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rr.add_child(b)
		_round_btns.append([n, b])
	var cb := CheckBox.new()
	cb.text = s("duel_timer") % TIMER_SECS
	cb.button_pressed = false  # no time pressure by default
	cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cb.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	cb.add_theme_color_override("font_color", UI.INK)
	cb.custom_minimum_size = Vector2(0, 56)
	cb.toggled.connect(func(v: bool): _timed = v)
	who.add_child(cb)
	_pool_label = _big("", UI.T_CAPTION, UI.INDIGO)
	who.add_child(_pool_label)
	var card := Shell.intro(_body, {"lead": s("duel_eps"), "extra": eps, "wide": true, "aside": who,
		"start_text": s("duel_start"), "start": _begin})
	_start_btn = card.find_child("ShellStart", true, false)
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
		UI.selected(_ep_btns[id], on)
	for pair in _round_btns:
		UI.selected(pair[1], pair[0] == _rounds)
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
	var vb := _sheet(820.0)
	vb.add_child(UI.label(s("duel_turn_no") % [_t + 1, _total()], UI.T_BODY, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_big(s("duel_turn_of") % pn, 44, INKS[p], HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(s("duel_hand_over") % pn, UI.T_BODY_L, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(s("duel_scores_label"), UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_score_board(p))
	var b := UI.primary(UI.button(s("duel_ready") % pn, _question, Vector2(420, 80)))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(b)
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
	_tally()
	var vb := _sheet(1080.0)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S4)
	vb.add_child(head)
	var hl := _big(s("duel_q_head") % [_names[p], _t + 1, _total()], UI.T_H3, INKS[p])
	hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hl)
	if _timed:
		_left = float(TIMER_SECS)
		_shown_sec = TIMER_SECS
		_timer_label = _big(s("duel_seconds") % TIMER_SECS, UI.T_BODY, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT)
		_timer_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		head.add_child(_timer_label)
		_time_bar = UI.bar("gold", 14)
		_time_bar.max_value = TIMER_SECS
		_time_bar.value = TIMER_SECS
		vb.add_child(_time_bar)
	vb.add_child(UI.rich(Loc.both(q.get("q", "")), UI.T_H2))
	var grid := GridContainer.new()
	grid.columns = 2 if get_viewport_rect().size.x >= 700.0 else 1
	grid.add_theme_constant_override("h_separation", UI.S4)
	grid.add_theme_constant_override("v_separation", UI.S4)
	vb.add_child(grid)
	for slot in _order.size():
		var i: int = _order[slot]
		var label := "%s.  %s" % [LETTERS[slot], Loc.both(choices[i]).replace("[i]", "").replace("[/i]", "")]
		var b := UI.button(label, func(): _pick(i), Vector2(0, 84))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
		_buttons.append([i, b])
	_fb = VBoxContainer.new()  # filled by _pick()
	_fb.visible = false
	vb.add_child(_fb)
	_focus.call_deferred(_buttons[0][1])


## Header readout, seen while a question is up.
func _tally() -> void:
	Shell.stat(_body, "score", "coin").text = _score_line()


func _process(delta: float) -> void:
	if _timer_label == null or _answered or _paused:
		return
	_left -= delta
	if _left <= 0.0:
		_pick(-1)
	elif ceili(_left) != _shown_sec:
		_shown_sec = ceili(_left)
		_timer_label.text = s("duel_seconds") % _shown_sec
		_timer_label.add_theme_color_override("font_color", UI.RED if _shown_sec <= 5 else UI.INDIGO)
		_time_bar.value = _shown_sec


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
			_show_as(b, "check", UI.WASH_JADE, UI.GREEN_DEEP)
		elif pair[0] == i:
			_show_as(b, "cross", UI.WASH_RED, UI.RED_DEEP)
	if ok:
		_scores[p] = int(_scores[p]) + 1
	else:
		_misses.append({"p": p, "q": q})
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S3)
	var m := UI.mark("ok" if ok else "bad", 32.0)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(m)
	var word := s("duel_right") if ok else (s("duel_timeout") if i < 0 else s("duel_wrong")) + "  " + s("duel_correct_is") % _choice_text(q, ans)
	var said := _big(word, UI.T_BODY_L, UI.GREEN if ok else UI.RED)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(said)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(head)
	words.add_child(UI.rich(Loc.both(q.get("explain", "")), UI.T_BODY))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S5)
	row.add_child(words)
	Sfx.play("good" if ok else "bad")
	_tally()
	if ok:
		Shell.bump(Shell.stat(_body, "score", "coin"))
	var last := _t + 1 >= _total()
	var nb := UI.primary(UI.button_icon("next", s("duel_see_result") if last else s("duel_next"), _after_answer, Vector2(230, 72)))
	nb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nb)
	var card := UI.card(row)
	_fb.add_child(card)
	_fb.visible = true
	UI.enter(card)
	_focus.call_deferred(nb)
	_reveal.call_deferred(nb)


## A long answer may start below the fold: bring the button into view.
func _reveal(c: Variant) -> void:
	await get_tree().process_frame
	if not is_instance_valid(c):
		return
	var up: Node = c
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		(up as ScrollContainer).ensure_control_visible(c)


## An answered choice: its own colour and a sign, readable although the button is off.
func _show_as(b: Button, sign: String, face: Color, ink: Color) -> void:
	b.add_theme_stylebox_override("disabled", UI.box(face, ink, UI.R_L, 4, 14))
	b.add_theme_color_override("font_disabled_color", UI.INK)
	b.add_theme_color_override("icon_disabled_color", Color.WHITE)
	b.icon = UI.icon_tex(sign, 28, ink)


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
	var head := s("duel_draw") if winner < 0 else s("duel_win") % _names[winner]
	var total_gain: int = int(gain[0]) + int(gain[1])
	var want_total := PART_MERIT * 2 + (WIN_MERIT if winner >= 0 else 0)
	var stats: Array = []
	if winner >= 0:
		stats.append(s("duel_win_kind"))
	var notes := ["", ""]
	if total_gain == 0:
		stats.append(s("duel_merit_capped"))
	else:
		for p in 2:
			notes[p] = (s("duel_merit_line") % ["", gain[p]]).trim_prefix(": ")
		if total_gain < want_total:
			stats.append(s("duel_merit_part"))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", UI.S3)
	body.add_child(_score_board(winner, notes))
	body.add_child(UI.heading(s("duel_recap"), UI.T_H3))
	if _misses.is_empty():
		body.add_child(UI.label(s("duel_recap_none"), UI.T_BODY, UI.GREEN))
	for m: Dictionary in _misses:
		var q: Dictionary = m["q"]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", UI.S1)
		box.add_child(_big(s("duel_recap_who") % _names[int(m["p"])], UI.T_CAPTION, INKS[int(m["p"])]))
		box.add_child(UI.rich(Loc.both(q.get("q", "")), UI.T_BODY))
		box.add_child(_big(s("duel_correct_is") % _choice_text(q, int(q.get("answer", 0))), UI.T_BODY, UI.GREEN))
		box.add_child(UI.rich(Loc.both(q.get("explain", "")), UI.T_CAPTION))
		body.add_child(UI.card(box))
	var card := Shell.finish(_body, {"won": true, "head": head, "seal": Shell.tier(true, false, -1, 0), "stats": stats, "body": body,
		"buttons": [[s("duel_leave"), func(): Fx.goto(str(args.get("back", "menu")), {}), "quiet"], [s("duel_again"), _setup, "primary", "Again"]]})
	for l: Label in card.find_child("ShellHead", true, false).find_children("*", "Label", true, false):
		l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))  # the head carries a nickname, see _big()
