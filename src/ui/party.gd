extends Control
## "Đố vui nhiều người": pass-and-play party quiz for 2-4 players on one device.
## Args: back (scene, default "explore"). Names live only in memory. Questions come from the episode quiz
## banks (see src/core/party_logic.gd); answers are NOT written to the personal schedule (SRS), the quiz
## log or merit. Save keys (lightweight): py_games (games finished), py_best (best single score).
## Keys while a question is open: 1-4 or A-D answer, 5 = 50/50, 6 = skip; arrows move focus, Enter picks.
## Header, setup card and podium card: game_shell.gd.

const Shell := preload("res://src/ui/game_shell.gd")
const PL := preload("res://src/core/party_logic.gd")
const STRINGS := "res://src/data/ui/party.json"
const SPARE := 4
const P_COLS: Array[Color] = [UI.RED, UI.INDIGO, UI.GREEN, UI.GOLD]


## Circular countdown: the arc shrinks as time runs out, the number sits in the middle.
class Ring extends Control:
	var frac := 1.0
	var text := ""
	var color := UI.GREEN

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 7.0
		draw_circle(c, r + 6.0, UI.INK, true, -1.0, true)
		draw_circle(c, r + 4.0, UI.PAPER_LIGHT, true, -1.0, true)
		draw_arc(c, r, 0.0, TAU, 48, UI.PAPER_SHADE, 7.0, true)
		if frac > 0.0:
			draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, color, 7.0, true)
		var f: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var fs := int(r * 0.85)
		draw_string(f, Vector2(0, c.y + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, color.darkened(0.15))


## A player's playing piece: own colour and own number.
class Token extends Control:
	var n := 0

	func _init(player: int, px: float) -> void:
		n = player
		custom_minimum_size = Vector2(px, px)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := custom_minimum_size.x * 0.5
		var c := Vector2(r, r)
		var col: Color = P_COLS[n % 4]
		var ink := UI.INK if col == UI.GOLD else UI.PAPER_LIGHT
		draw_circle(c, r, UI.INK, true, -1.0, true)
		draw_circle(c, r * 0.92, col, true, -1.0, true)
		draw_arc(c, r * 0.76, 0.0, TAU, 36, Color(ink, 0.7), maxf(1.0, r * 0.05), true)
		var f: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var fs := int(r * 0.95)
		draw_string(f, Vector2(0, r + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5), str(n + 1), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, ink)


var args: Dictionary = {}
var _body: VBoxContainer
var _static_ui: Dictionary = {}
var _compact := false
# setup
var _n := 2
var _names: Array = ["", "", "", ""]
var _edits: Array = []
var _era_from := 0
var _era_to := 0
var _eras: Array = []
var _rounds := 10
var _diff := "normal"
var _era_lbl: Array = []
var _round_btns: Array = []
var _diff_btns: Array = []
var _pool_lbl: Label
var _start_btn: Button
var _name_row: GridContainer
# game
var _st: Dictionary = {}
var _qs: Array = []
var _spare: Array = []
var _ids: Array = []
var _turn := 0
var _phase := "own"
var _cur_p := 0
var _hidden: Array = []
var _removed := -1
var _own_res: Dictionary = {}
var _owner_choice := -1
var _left := 0.0
var _active := false
var _paused := false          # the help sheet is open
var _turn_lbl: Label          # header plaque
var _buttons: Array = []
var _ring: Ring
var _half_btn: Button
var _skip_btn: Button
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	_compact = get_viewport_rect().size.x < 900.0
	_eras = PL.FG.eras()
	_era_from = 0
	_era_to = maxi(_eras.size() - 1, 0)
	var content := Shell.open(self, s("py_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([s("py_intro")]), "keys": s("py_keys"), "on_help": _on_help})
	_turn_lbl = Shell.stat(content, "turn")
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_body)
	_setup()


## The clock stands still while the rules are open, and an open question is out of sight.
func _on_help(open: bool) -> void:
	_paused = open
	_body.visible = not (open and _active)


## UI text: Loc merges src/data/ui/*.json; the file is read directly as a fallback.
func s(key: String) -> String:
	var r := Loc.t(key)
	if r != key:
		return r
	if _static_ui.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
		if parsed is Dictionary:
			_static_ui = parsed
	return Loc.pick(_static_ui.get(key, key))


func _clear() -> void:
	_active = false
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_buttons.clear()
	_edits.clear()
	_era_lbl.clear()
	_round_btns.clear()
	_diff_btns.clear()
	_ring = null
	_half_btn = null
	_skip_btn = null


func _focus(c: Variant) -> void:
	if is_instance_valid(c) and (c as Control).is_inside_tree() and not (c as BaseButton).disabled:
		(c as Control).grab_focus()


## One paper sheet in the middle of the page; it scrolls when it is taller than the window.
func _sheet(width := 940.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	_body.add_child(sc)
	var mid := CenterContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(mid)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2 if _compact else UI.S4)
	var inset := MarginContainer.new()
	for m: Array in [["left", 12], ["right", 12], ["top", 0 if _compact else 10], ["bottom", 0 if _compact else 12]]:
		inset.add_theme_constant_override("margin_" + str(m[0]), m[1])
	inset.add_child(vb)
	var card := UI.panel(inset)
	card.custom_minimum_size.x = minf(width, get_viewport_rect().size.x - 92.0)
	mid.add_child(card)
	UI.enter(card)
	return vb


## Large line in the body font: names are free text and the title font lacks some letters.
func _big(text: String, size: int, color: Color) -> Label:
	var l := UI.label(text, size, color, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	return l


func _esc(t: String) -> String:
	return t.replace("[", "[lb]")


func _center(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return c


func _fsz(big: int, small: int) -> int:
	return small if _compact else big


func _plain(d: Variant) -> String:
	return Loc.both(d).replace("[i]", "").replace("[/i]", "")


func _name(p: int) -> String:
	return str(_st["players"][p]["name"])


## Everybody's piece, name and score; `who` is lit up.
func _score_row(who: int) -> Control:
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", UI.S3)
	row.add_theme_constant_override("v_separation", UI.S2)
	for p in _st["players"].size():
		var pl: Dictionary = _st["players"][p]
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", UI.S2)
		hb.add_child(Token.new(p, 32.0))
		hb.add_child(UI.label(str(pl["name"]), UI.T_CAPTION, UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false))
		var pts := UI.heading(str(int(pl["score"])), UI.T_BODY, UI.INDIGO)
		pts.autowrap_mode = TextServer.AUTOWRAP_OFF
		hb.add_child(pts)
		row.add_child(UI.card(hb, "gold" if p == who else ""))
	return row


# ---------------------------------------------------------------- setup

## One line of the form: what it is about on the left, the choices on the right.
func _form_row(form: Control, title: String, extra: Control = null) -> VBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	form.add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 112
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(UI.heading(title, UI.T_CAPTION, UI.RED))
	if extra != null:
		left.add_child(extra)
	row.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", UI.S2)
	row.add_child(right)
	return right


func _choices(into: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S2)
	into.add_child(row)
	return row


func _choice(row: Control, text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(80, 60))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	row.add_child(b)
	return b


func _setup() -> void:
	_clear()
	var form := VBoxContainer.new()
	form.custom_minimum_size.x = 628
	form.add_theme_constant_override("separation", UI.S3)
	var people := _form_row(form, s("py_players"))
	var pr := _choices(people)
	for k in range(PL.MIN_PLAYERS, PL.MAX_PLAYERS + 1):
		var b := _choice(pr, s("py_players_n") % k, func(): _set_players(k))
		b.set_meta("n", k)
		_round_btns.append(b)
	_name_row = GridContainer.new()
	_name_row.columns = 2
	_name_row.add_theme_constant_override("h_separation", UI.S3)
	_name_row.add_theme_constant_override("v_separation", UI.S2)
	people.add_child(_name_row)
	for i in PL.MAX_PLAYERS:
		var seat := HBoxContainer.new()
		seat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seat.add_theme_constant_override("separation", UI.S2)
		seat.add_child(Token.new(i, 36.0))
		var le := LineEdit.new()
		le.max_length = 16
		le.text = str(_names[i])
		le.placeholder_text = s("py_name_n") % (i + 1)
		le.custom_minimum_size = Vector2(0, 56)
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		le.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
		le.text_changed.connect(func(t: String): _names[i] = t)
		seat.add_child(le)
		_name_row.add_child(seat)
		_edits.append(le)
	var all := UI.quiet(UI.button(s("py_era_all"), _era_all, Vector2(0, 56)))
	all.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	all.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	var eras := _form_row(form, s("py_eras"), all)
	for which in 2:
		var row := _choices(eras)
		var cap := UI.label(s("py_era_from") if which == 0 else s("py_era_to"), UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_LEFT, false)
		cap.custom_minimum_size = Vector2(44, 0)
		cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(cap)
		row.add_child(_step_button("back", which, -1))
		var l := UI.heading("", UI.T_CAPTION, UI.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var well := UI.well(l)
		well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(well)
		_era_lbl.append(l)
		row.add_child(_step_button("next", which, 1))
	var rr := _choices(_form_row(form, s("py_rounds")))
	for n: int in PL.ROUND_CHOICES:
		var b := _choice(rr, s("py_rounds_btn") % n, func(): _set_rounds(n))
		b.set_meta("rounds", n)
		_round_btns.append(b)
	var dr := _choices(_form_row(form, s("py_diff")))
	for d: String in PL.DIFFS:
		var b := _choice(dr, (s("py_diff_" + d) % int(PL.timer_for(d))).replace(" (", "\n("), func(): _set_diff(d))
		b.set_meta("diff", d)
		_diff_btns.append(b)
	_pool_lbl = UI.label("", UI.T_CAPTION, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	form.add_child(_pool_lbl)
	var room := MarginContainer.new()  # for focus rings and the lower edge of blocks
	for m: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(m[0]), m[1])
	room.add_child(form)
	var card := Shell.intro(_body, {"steps": Shell.steps([s("py_intro")]), "keys": s("py_keys"), "extra": room, "wide": true,
		"note": s("py_disclaimer"), "start_text": s("py_start"), "start": _begin})
	_start_btn = card.find_child("ShellStart", true, false)
	_refresh()


func _step_button(kind: String, which: int, d: int) -> Button:
	var b := UI.button_icon(kind, "", func(): _step_era(which, d), Vector2(60, 56))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.set_meta("tip", s("py_era_from" if which == 0 else "py_era_to"))
	return b


func _era_all() -> void:
	_era_from = 0
	_era_to = maxi(_eras.size() - 1, 0)
	_refresh()


func _set_rounds(n: int) -> void:
	_rounds = n
	_refresh()


func _set_diff(d: String) -> void:
	_diff = d
	_refresh()


func _set_players(k: int) -> void:
	_n = k
	_refresh()


func _step_era(which: int, d: int) -> void:
	var last := _eras.size() - 1
	if which == 0:
		_era_from = clampi(_era_from + d, 0, last)
		_era_to = maxi(_era_to, _era_from)
	else:
		_era_to = clampi(_era_to + d, 0, last)
		_era_from = mini(_era_from, _era_to)
	_refresh()


func _era_name(i: int) -> String:
	if i < 0 or i >= _eras.size():
		return ""
	return Loc.pick(_eras[i]["name"])


func _scope_ids() -> Array:
	return PL.ids_for_eras(_era_from, _era_to)


func _refresh() -> void:
	for i in _edits.size():
		((_edits[i] as LineEdit).get_parent() as Control).visible = i < _n
	for b: Button in _round_btns:
		UI.selected(b, b.get_meta("n") == _n if b.has_meta("n") else b.get_meta("rounds") == _rounds)
	for b: Button in _diff_btns:
		UI.selected(b, b.get_meta("diff") == _diff)
	if _era_lbl.size() == 2:
		(_era_lbl[0] as Label).text = _era_name(_era_from)
		(_era_lbl[1] as Label).text = _era_name(_era_to)
	var mx := PL.max_rounds(_scope_ids(), _n)
	if mx < 1:
		_pool_lbl.text = s("py_pool_none")
	elif mx < _rounds:
		_pool_lbl.text = s("py_pool_short") % [mx, mx]
	else:
		_pool_lbl.text = s("py_pool") % _rounds
	_start_btn.disabled = mx < 1


func _begin() -> void:
	_ids = _scope_ids()
	var mx := PL.max_rounds(_ids, _n)
	var rounds := mini(_rounds, mx)
	if rounds < 1:
		return
	_start_game(rounds)


## Builds the questions and enters the first turn. Players, era range and difficulty stay as set.
func _start_game(rounds: int) -> void:
	var names := PL.clean_names(_names, _n, s("py_default"))
	var built := PL.build(_ids, rounds * _n, SPARE, _rng.randi())
	_qs = built["qs"]
	_spare = built["spare"]
	rounds = mini(rounds, _qs.size() / _n)
	if rounds < 1:
		return
	_qs = _qs.slice(0, rounds * _n)
	_st = PL.new_state(names, rounds, _diff)
	_turn = 0
	_hand_over()


# ---------------------------------------------------------------- turns

func _total() -> int:
	return _qs.size()


func _owner() -> int:
	return PL.owner_of(_turn, _st["players"].size())


func _hand_over() -> void:
	_clear()
	var p := _owner()
	_cur_p = p
	_phase = "own"
	_hidden = []
	_removed = -1
	var pn := _name(p)
	_turn_lbl.text = s("py_turn_no") % [_turn + 1, _total()]
	var vb := _sheet(820.0)
	vb.add_child(Token.new(p, 64.0 if _compact else 120.0))
	vb.add_child(_big(s("py_get_ready") % pn, _fsz(38, 28), UI.RED))
	vb.add_child(UI.label(s("py_hand_over") % pn, _fsz(22, 18), UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_score_row(p))
	var b := UI.primary(UI.button(s("py_ready") % pn, _ask, Vector2(380, 72)))
	_center(b)
	vb.add_child(b)
	_focus.call_deferred(b)


func _power_text(kind: String) -> String:
	return s("py_" + kind)


## The open question. Phase "own": the owner; phase "steal": the next player (owner's wrong pick removed).
func _ask() -> void:
	_clear()
	var q: Dictionary = _qs[_turn]
	var p := _cur_p
	var choices: Array = q["choices"]
	var vb := _sheet(1080.0)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UI.S3)
	vb.add_child(head)
	head.add_child(Token.new(p, 48.0 if _compact else 64.0))
	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tvb.add_theme_constant_override("separation", UI.S1)
	head.add_child(tvb)
	tvb.add_child(UI.heading(s("py_q_head" if _phase == "own" else "py_steal_head") % _name(p), UI.T_H3))
	tvb.add_child(UI.badge(s("py_kind_" + str(q["kind"])), "indigo"))
	_ring = Ring.new()
	var rs := 64 if _compact else 88
	_ring.custom_minimum_size = Vector2(rs, rs)
	_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_ring)
	vb.add_child(UI.rich("[b]" + Loc.both(q["q"]) + "[/b]", _fsz(26, 20)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	vb.add_child(grid)
	for i in choices.size():
		var txt := "%s.  %s" % ["ABCD"[i], _plain(choices[i]) if not _compact else Loc.pick(choices[i])]
		var b := UI.button(txt, func(): _pick(i), Vector2(0, 56 if _compact else 76))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UI.fs(_fsz(22, 18)))
		if i == _removed:
			b.disabled = true
		grid.add_child(b)
		_buttons.append(b)
	if _phase == "own":
		var pw := HBoxContainer.new()
		pw.alignment = BoxContainer.ALIGNMENT_CENTER
		pw.add_theme_constant_override("separation", UI.S3)
		vb.add_child(pw)
		_half_btn = UI.tone(UI.button(_power_text("half"), func(): _power("half"), Vector2(180, 56)), "gold")
		_skip_btn = UI.tone(UI.button(_power_text("skip"), func(): _power("skip"), Vector2(180, 56)), "gold")
		pw.add_child(_half_btn)
		pw.add_child(_skip_btn)
		_update_power()
	_left = float(_st["timer"])
	_active = true
	_tick_ui()
	for b in _buttons:
		if not (b as Button).disabled:
			_focus.call_deferred(b)
			break


func _update_power() -> void:
	if _half_btn == null:
		return
	var pl: Dictionary = _st["players"][_cur_p]
	var q: Dictionary = _qs[_turn]
	_half_btn.disabled = int(pl["half"]) < 1 or (q["choices"] as Array).size() < 3 or not _hidden.is_empty()
	_skip_btn.disabled = int(pl["skip"]) < 1


func _power(kind: String) -> void:
	if not _active or _phase != "own":
		return
	var q: Dictionary = _qs[_turn]
	if kind == "half":
		if (q["choices"] as Array).size() < 3 or not _hidden.is_empty():
			return
		if not PL.use_power(_st, _cur_p, "half"):
			return
		_hidden = PL.fifty_hidden(q, _rng)
		for i in _hidden:
			(_buttons[i] as Button).disabled = true
		_update_power()
		for b in _buttons:
			if not (b as Button).disabled:
				_focus.call_deferred(b)
				break
	else:
		if not PL.use_power(_st, _cur_p, "skip"):
			return
		var rep: Variant = PL.take_spare(_spare)
		if rep == null:
			_no_spare_skip()
			return
		_qs[_turn] = rep
		_hidden = []
		_ask()


func _no_spare_skip() -> void:
	_active = false
	_clear()
	var vb := _sheet(820.0)
	vb.add_child(_big(s("py_skipped_none") % _name(_cur_p), _fsz(26, 20), UI.INDIGO))
	_next_button(vb)


func _tick_ui() -> void:
	if _ring == null:
		return
	var total := float(_st["timer"])
	_ring.frac = clampf(_left / total, 0.0, 1.0)
	_ring.text = s("py_seconds") % ceili(maxf(_left, 0.0))
	_ring.color = UI.RED if _left <= 5.0 else UI.GREEN
	_ring.queue_redraw()


func _process(delta: float) -> void:
	if not _active or _paused:
		return
	_left -= delta
	if _left <= 0.0:
		_left = 0.0
		_pick(-1)
	else:
		_tick_ui()


func _input(e: InputEvent) -> void:
	if not _active or _paused or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	var idx := -1
	match k:
		KEY_1, KEY_KP_1, KEY_A: idx = 0
		KEY_2, KEY_KP_2, KEY_B: idx = 1
		KEY_3, KEY_KP_3, KEY_C: idx = 2
		KEY_4, KEY_KP_4, KEY_D: idx = 3
		KEY_5, KEY_KP_5:
			_power("half")
			get_viewport().set_input_as_handled()
			return
		KEY_6, KEY_KP_6:
			_power("skip")
			get_viewport().set_input_as_handled()
			return
	if idx >= 0 and idx < _buttons.size() and not (_buttons[idx] as Button).disabled:
		get_viewport().set_input_as_handled()
		_pick(idx)


## choice = index, or -1 when the timer ran out.
func _pick(choice: int) -> void:
	if not _active or _paused:
		return
	_active = false
	var left := maxf(_left, 0.0)
	var q: Dictionary = _qs[_turn]
	if _phase == "own":
		_own_res = PL.answer_owner(_st, _cur_p, q, choice, left)
		_owner_choice = choice
		if bool(_own_res["ok"]) or _st["players"].size() < 2:
			_reveal({})
		else:
			_steal_offer()
	else:
		var res := PL.answer_steal(_st, _cur_p, q, choice, left)
		_reveal(res)


## After a wrong answer the answer stays hidden; the next player decides whether to steal.
func _steal_offer() -> void:
	_clear()
	Sfx.play("bad")
	var owner := _owner()
	var thief := PL.stealer_of(owner, _st["players"].size())
	var vb := _sheet(820.0)
	vb.add_child(_verdict(false, s("py_timeout") if bool(_own_res["timeout"]) else s("py_wrong"), owner))
	vb.add_child(UI.label(s("py_steal_offer") % [_name(owner), _name(thief)], _fsz(22, 18), UI.INK))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UI.S3)
	vb.add_child(row)
	row.add_child(Token.new(thief, 56.0))
	var go := UI.primary(UI.button(s("py_steal_go") % _name(thief), func(): _steal_go(thief), Vector2(320, 68)))
	row.add_child(go)
	row.add_child(UI.quiet(UI.button(s("py_steal_no"), func(): _reveal({"declined": true}), Vector2(180, 68))))
	_focus.call_deferred(go)


func _steal_go(thief: int) -> void:
	_cur_p = thief
	_phase = "steal"
	_removed = _owner_choice
	_ask()


## Right or wrong in one line: marker, whose answer it was, the word, and the points under it.
func _verdict(good: bool, word: String, p: int, detail := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	row.add_child(Token.new(p, 48.0))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", UI.S2)
	words.add_child(line)
	line.add_child(UI.mark("ok" if good else "bad"))
	var l := UI.heading("%s  %s" % [_name(p), word], UI.T_H3, UI.GREEN if good else UI.RED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(l)
	if detail != "":
		words.add_child(UI.label(detail, UI.T_CAPTION, UI.INK))
	return row


func _reveal(steal: Dictionary) -> void:
	_clear()
	var q: Dictionary = _qs[_turn]
	var owner := _owner()
	var ans := int(q["answer"])
	var lucky := -1
	var vb := _sheet(980.0)
	if bool(_own_res.get("ok", false)):
		Sfx.play("good")
		lucky = owner
		vb.add_child(_verdict(true, s("py_right"), owner,
			s("py_pts") % int(_own_res["pts"]) + "  (" + s("py_pts_detail") % [_own_res["base"], _own_res["speed"], _own_res["streak"]] + ")"))
	else:
		vb.add_child(_verdict(false, s("py_timeout") if bool(_own_res.get("timeout", false)) else s("py_wrong"), owner, s("py_no_pts")))
		if steal.has("pts") or steal.has("ok"):
			if bool(steal["ok"]):
				Sfx.play("good")
				lucky = _cur_p
				vb.add_child(_verdict(true, s("py_steal_pts") % int(steal["pts"]), _cur_p))
			else:
				vb.add_child(_verdict(false, s("py_steal_wrong"), _cur_p))
	var truth := VBoxContainer.new()
	truth.add_theme_constant_override("separation", UI.S2)
	truth.add_child(UI.rich("[b]" + _esc(s("py_correct_is") % _plain(q["choices"][ans]).replace("\n", "  ")) + "[/b]", _fsz(24, 19)))
	var ex: Variant = q.get("explain", "")
	if not (ex is String and ex == ""):
		truth.add_child(UI.rich(Loc.both(ex), _fsz(20, 18)))
	vb.add_child(UI.card(truth, "jade"))
	vb.add_child(_score_row(lucky))
	_next_button(vb)


func _next_button(vb: Control) -> void:
	var last := _turn + 1 >= _total()
	var nb := UI.primary(UI.button(s("py_see_podium") if last else s("py_next"), _after, Vector2(320, 64)))
	_center(nb)
	vb.add_child(nb)
	_focus.call_deferred(nb)


func _after() -> void:
	_turn += 1
	if _turn >= _total():
		_finish()
	else:
		_hand_over()


# ---------------------------------------------------------------- podium

func _finish() -> void:
	_clear()
	Sfx.play("win")
	var players: Array = _st["players"]
	var order := PL.standings(players)
	var ranks := PL.ranks(players)
	var top := int(players[order[0]]["score"])
	var best := top > int(Save.get_v("py_best", 0))
	Save.set_v("py_games", int(Save.get_v("py_games", 0)) + 1)
	Save.set_v("py_best", maxi(int(Save.get_v("py_best", 0)), top))
	Save.save()
	var winners: Array = []
	for i in players.size():
		if ranks[i] == 1:
			winners.append(str(players[i]["name"]))
	var head := s("py_tie") + "  " + " + ".join(winners) if winners.size() > 1 else s("py_winner") % winners[0]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	vb.add_child(_podium(players, order, ranks))
	for i: int in order:
		vb.add_child(_stat_card(players[i], i, ranks[i]))
	Shell.finish(_body, {"won": true, "head": head, "new_best": best, "body": vb, "note": s("py_disclaimer"),
		"buttons": [[s("py_leave"), func(): Fx.goto(str(args.get("back", "explore")), {}), "quiet"], [s("py_new_game"), _setup, ""],
			[s("py_rematch").get_slice(" (", 0), func(): _start_game(int(_st["rounds"])), "primary"]]})


## Steps for the players, the winner in the middle; equal ranks stand equally high.
func _podium(players: Array, order: Array, ranks: Array) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UI.S1)
	for pos: int in [1, 0, 2, 3]:
		if pos >= order.size():
			continue
		var i: int = order[pos]
		var rank: int = ranks[i]
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_END
		col.custom_minimum_size.x = 148
		col.add_theme_constant_override("separation", UI.S1)
		row.add_child(col)
		col.add_child(Token.new(i, 64.0 if rank == 1 else 48.0))
		var nm := _big(str(players[i]["name"]), UI.T_CAPTION, UI.INK)
		nm.autowrap_mode = TextServer.AUTOWRAP_OFF
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(nm)
		var step := PanelContainer.new()
		step.custom_minimum_size.y = [104.0, 80.0, 60.0, 48.0][rank - 1]
		step.add_theme_stylebox_override("panel", UI.box([UI.GOLD, UI.PAPER_SHADE, UI.PAPER_DARK, UI.PAPER_LIGHT][rank - 1], UI.INK, UI.R_S, 3, 4))
		var num := UI.heading(str(rank), UI.T_H1 if rank < 3 else UI.T_H2, UI.INK)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		step.add_child(num)
		col.add_child(step)
	return row


func _stat_card(pl: Dictionary, p: int, rank: int) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UI.S3)
	hb.add_child(Token.new(p, 40.0))
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", UI.S3)
	vb.add_child(h)
	var nm := UI.heading("%s · %s" % [pl["name"], s(PL.title_key(rank))], UI.T_BODY, UI.RED if rank == 1 else UI.INK)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(nm)
	var pts := UI.heading(s("py_score_pts") % int(pl["score"]), UI.T_BODY, UI.INDIGO)
	pts.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(pts)
	var fast := s("py_secs") % float(pl["fastest"]) if float(pl["fastest"]) >= 0.0 else s("py_fastest_none")
	vb.add_child(UI.label(s("py_stat_line") % [PL.accuracy(pl), pl["right"], pl["asked"], fast, pl["best_streak"], pl["steals"]], UI.T_MICRO, UI.INK_SOFT))
	return UI.card(hb, "gold" if rank == 1 else "")


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return not _active or _paused
