extends Control
## "Đố vui nhiều người": pass-and-play party quiz for 2-4 players on one device.
## Args: back (scene, default "explore"). Names live only in memory. Questions come from the episode quiz
## banks (see src/core/party_logic.gd); answers are NOT written to the personal schedule (SRS), the quiz
## log or merit. Save keys (lightweight): py_games (games finished), py_best (best single score).
## Keys while a question is open: 1-4 or A-D answer, 5 = 50/50, 6 = skip; arrows move focus, Enter picks.

const PL := preload("res://src/core/party_logic.gd")
const Platform := preload("res://src/core/platform.gd")
const STRINGS := "res://src/data/ui/party.json"
const SPARE := 4


## Circular countdown: the arc shrinks as time runs out, the number sits in the middle.
class Ring extends Control:
	var frac := 1.0
	var text := ""
	var color := Color("2f6f3a")

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 5.0
		draw_arc(c, r, 0.0, TAU, 48, Color(0, 0, 0, 0.15), 6.0, true)
		if frac > 0.0:
			draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, color, 6.0, true)
		var f := get_theme_default_font()
		var fs := int(r * 0.9)
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(f, Vector2(c.x - w.x / 2.0, c.y + fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("2a1d12"))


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
	var content := UI.page(self, s("py_title"), str(args.get("back", "explore")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8 if _compact else 12)
	sc.add_child(_body)
	_setup()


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


## Heading in the normal font (names are free text); brackets escaped so a name cannot inject BBCode.
func _big(text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Control:
	var r := UI.rich("[b]" + _esc(text) + "[/b]", size)
	r.add_theme_color_override("default_color", color)
	r.horizontal_alignment = align as HorizontalAlignment
	return r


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


# ---------------------------------------------------------------- setup

func _setup() -> void:
	_clear()
	_body.add_child(UI.label(s("py_intro"), _fsz(20, 17), UI.INDIGO))
	_body.add_child(UI.label(s("py_players"), _fsz(20, 18)))
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 10)
	_body.add_child(pr)
	for k in range(PL.MIN_PLAYERS, PL.MAX_PLAYERS + 1):
		var b := UI.button("", func(): _set_players(k), Vector2(120, 56))
		b.set_meta("n", k)
		pr.add_child(b)
		_round_btns.append(b)
	_name_row = GridContainer.new()
	_name_row.columns = 2
	_name_row.add_theme_constant_override("h_separation", 12)
	_name_row.add_theme_constant_override("v_separation", 6)
	_body.add_child(_name_row)
	for i in PL.MAX_PLAYERS:
		var le := LineEdit.new()
		le.max_length = 16
		le.text = str(_names[i])
		le.placeholder_text = s("py_name_n") % (i + 1)
		le.custom_minimum_size = Vector2(0, 56)
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		le.add_theme_font_size_override("font_size", UI.fs(20))
		le.text_changed.connect(func(t: String): _names[i] = t)
		_name_row.add_child(le)
		_edits.append(le)
	_body.add_child(UI.label(s("py_eras"), _fsz(20, 18)))
	for which in 2:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_body.add_child(row)
		var cap := UI.label(s("py_era_from") if which == 0 else s("py_era_to"), 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
		cap.custom_minimum_size = Vector2(70, 0)
		row.add_child(cap)
		row.add_child(UI.button("<", func(): _step_era(which, -1), Vector2(64, 56)))
		var l := UI.label("", 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		_era_lbl.append(l)
		row.add_child(UI.button(">", func(): _step_era(which, 1), Vector2(64, 56)))
		if which == 1:
			row.add_child(UI.button(s("py_era_all"), func(): _era_all(), Vector2(0, 56)))
	_body.add_child(UI.label(s("py_rounds"), _fsz(20, 18)))
	var rr := HBoxContainer.new()
	rr.add_theme_constant_override("separation", 10)
	_body.add_child(rr)
	for n: int in PL.ROUND_CHOICES:
		var b := UI.button("", func(): _set_rounds(n), Vector2(0, 56))
		b.set_meta("rounds", n)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rr.add_child(b)
		_round_btns.append(b)
	_body.add_child(UI.label(s("py_diff"), _fsz(20, 18)))
	var dr := HBoxContainer.new()
	dr.add_theme_constant_override("separation", 10)
	_body.add_child(dr)
	for d: String in PL.DIFFS:
		var b := UI.button("", func(): _set_diff(d), Vector2(0, 56))
		b.set_meta("diff", d)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dr.add_child(b)
		_diff_btns.append(b)
	_pool_lbl = UI.label("", 18, UI.INDIGO)
	_body.add_child(_pool_lbl)
	if Platform.show_keys():
		_body.add_child(UI.label(s("py_keys"), 17, UI.INDIGO))
	_start_btn = UI.primary(UI.button(s("py_start"), _begin, Vector2(300, 60)))
	_center(_start_btn)
	_body.add_child(_start_btn)
	_refresh()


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
		(_edits[i] as LineEdit).visible = i < _n
	for b: Button in _round_btns:
		if b.has_meta("n"):
			var k: int = b.get_meta("n")
			b.text = ("✔ " if k == _n else "") + s("py_players_n") % k
			b.modulate = Color.WHITE if k == _n else Color(1, 1, 1, 0.75)
		elif b.has_meta("rounds"):
			var r: int = b.get_meta("rounds")
			b.text = ("✔ " if r == _rounds else "") + s("py_rounds_btn") % r
			b.modulate = Color.WHITE if r == _rounds else Color(1, 1, 1, 0.75)
	for b: Button in _diff_btns:
		var d: String = b.get_meta("diff")
		b.text = ("✔ " if d == _diff else "") + s("py_diff_" + d) % int(PL.timer_for(d))
		b.modulate = Color.WHITE if d == _diff else Color(1, 1, 1, 0.75)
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


func _scores_text() -> String:
	var parts: Array = []
	for p in _st["players"]:
		parts.append(s("py_scores_line") % [p["name"], p["score"]])
	return "   ".join(parts)


func _hand_over() -> void:
	_clear()
	var p := _owner()
	_cur_p = p
	_phase = "own"
	_hidden = []
	_removed = -1
	var pn := _name(p)
	_body.add_child(UI.label(s("py_turn_no") % [_turn + 1, _total()], 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(_big(s("py_get_ready") % pn, _fsz(44, 32), UI.RED))
	_body.add_child(UI.label(s("py_hand_over") % pn, _fsz(24, 18), UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(UI.label(s("py_scores_label"), 16, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	_body.add_child(_big(_scores_text(), _fsz(26, 20), UI.INK))
	var b := UI.primary(UI.button(s("py_ready") % pn, _ask, Vector2(380, 68)))
	_center(b)
	_body.add_child(b)
	_focus.call_deferred(b)


func _power_text(kind: String) -> String:
	return s("py_" + kind)


## The open question. Phase "own": the owner; phase "steal": the next player (owner's wrong pick removed).
func _ask() -> void:
	_clear()
	var q: Dictionary = _qs[_turn]
	var p := _cur_p
	var choices: Array = q["choices"]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_body.add_child(head)
	_ring = Ring.new()
	var rs := 56 if _compact else 76
	_ring.custom_minimum_size = Vector2(rs, rs)
	head.add_child(_ring)
	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tvb)
	var who := s("py_q_head") % _name(p) if _phase == "own" else s("py_steal_head") % _name(p)
	var hl := UI.label(who, _fsz(24, 20), UI.RED)
	tvb.add_child(hl)
	tvb.add_child(UI.label("%s  |  %s" % [s("py_turn_no") % [_turn + 1, _total()], s("py_kind_" + str(q["kind"]))], 16, UI.INDIGO))
	if _phase == "own":
		var pw := HBoxContainer.new()
		pw.add_theme_constant_override("separation", 8)
		head.add_child(pw)
		_half_btn = UI.button(_power_text("half"), func(): _power("half"), Vector2(110, 56))
		_skip_btn = UI.button(_power_text("skip"), func(): _power("skip"), Vector2(110, 56))
		pw.add_child(_half_btn)
		pw.add_child(_skip_btn)
		_update_power()
	var qr := UI.rich(Loc.both(q["q"]), _fsz(26, 20))
	_body.add_child(qr)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	_body.add_child(grid)
	for i in choices.size():
		var txt := "%s.  %s" % ["ABCD"[i], _plain(choices[i]) if not _compact else Loc.pick(choices[i])]
		var b := UI.button(txt, func(): _pick(i), Vector2(0, 56 if _compact else 64))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UI.fs(_fsz(22, 18)))
		if i == _removed:
			b.disabled = true
		grid.add_child(b)
		_buttons.append(b)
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
	_body.add_child(_big(s("py_skipped_none") % _name(_cur_p), _fsz(28, 20), UI.INDIGO))
	_next_button()


func _tick_ui() -> void:
	if _ring == null:
		return
	var total := float(_st["timer"])
	_ring.frac = clampf(_left / total, 0.0, 1.0)
	_ring.text = s("py_seconds") % ceili(maxf(_left, 0.0))
	_ring.color = UI.RED if _left <= 5.0 else Color("2f6f3a")
	_ring.queue_redraw()


func _process(delta: float) -> void:
	if not _active:
		return
	_left -= delta
	if _left <= 0.0:
		_left = 0.0
		_pick(-1)
	else:
		_tick_ui()


func _input(e: InputEvent) -> void:
	if not _active or not (e is InputEventKey) or not e.pressed or e.echo:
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
	if not _active:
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
	_body.add_child(_big(s("py_timeout") if bool(_own_res["timeout"]) else s("py_wrong"), _fsz(40, 28), UI.RED))
	_body.add_child(UI.label(s("py_steal_offer") % [_name(owner), _name(thief)], _fsz(22, 18), UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	var go := UI.primary(UI.button(s("py_steal_go") % _name(thief), func(): _steal_go(thief), Vector2(320, 64)))
	row.add_child(go)
	row.add_child(UI.button(s("py_steal_no"), func(): _reveal({"declined": true}), Vector2(200, 64)))
	_focus.call_deferred(go)


func _steal_go(thief: int) -> void:
	_cur_p = thief
	_phase = "steal"
	_removed = _owner_choice
	_ask()


func _reveal(steal: Dictionary) -> void:
	_clear()
	var q: Dictionary = _qs[_turn]
	var owner := _owner()
	var ans := int(q["answer"])
	var own_ok := bool(_own_res.get("ok", false))
	var lines: Array = []
	if own_ok:
		Sfx.play("good")
		lines.append("[b][color=#3f6b3a]✔ %s[/color][/b]  %s" % [s("py_right"), _esc(_name(owner))])
		lines.append(s("py_pts") % int(_own_res["pts"]) + "  (" + s("py_pts_detail") % [_own_res["base"], _own_res["speed"], _own_res["streak"]] + ")")
	else:
		var word := s("py_timeout") if bool(_own_res.get("timeout", false)) else s("py_wrong")
		lines.append("[b][color=#b8321f]✘ %s[/color][/b]  %s" % [word, _esc(_name(owner))])
		lines.append(s("py_no_pts"))
		if steal.has("pts") or steal.has("ok"):
			var thief := _cur_p
			if bool(steal["ok"]):
				Sfx.play("good")
				lines.append("[b][color=#3f6b3a]✔ %s[/color][/b]  %s" % [s("py_steal_pts") % int(steal["pts"]), _esc(_name(thief))])
			else:
				lines.append("[color=#b8321f]✘ %s[/color]  %s" % [s("py_steal_wrong"), _esc(_name(thief))])
	_body.add_child(UI.rich("\n".join(lines), _fsz(24, 18)))
	_body.add_child(UI.rich("[b]✔ " + _esc(s("py_correct_is") % _plain(q["choices"][ans]).replace("\n", "  ")) + "[/b]", _fsz(24, 19)))
	var ex: Variant = q.get("explain", "")
	if not (ex is String and ex == ""):
		_body.add_child(UI.rich(Loc.both(ex), _fsz(20, 16)))
	_body.add_child(UI.label(_scores_text(), _fsz(20, 17), UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	_next_button()


func _next_button() -> void:
	var last := _turn + 1 >= _total()
	var nb := UI.primary(UI.button(s("py_see_podium") if last else s("py_next"), _after, Vector2(320, 60)))
	_center(nb)
	_body.add_child(nb)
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
	Save.set_v("py_games", int(Save.get_v("py_games", 0)) + 1)
	Save.set_v("py_best", maxi(int(Save.get_v("py_best", 0)), top))
	Save.save()
	_body.add_child(UI.label(s("py_podium"), 18, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	var winners: Array = []
	for i in players.size():
		if ranks[i] == 1:
			winners.append(str(players[i]["name"]))
	if winners.size() > 1:
		_body.add_child(_big(s("py_tie") + "  " + " + ".join(winners), _fsz(36, 26), UI.RED))
	else:
		_body.add_child(_big(s("py_winner") % winners[0], _fsz(40, 28), UI.RED))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	var again := UI.primary(UI.button(s("py_rematch"), func(): _start_game(int(_st["rounds"])), Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(again)
	var ns := UI.button(s("py_new_game"), _setup, Vector2(0, 56))
	ns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ns)
	var lv := UI.button(s("py_leave"), func(): Fx.goto(str(args.get("back", "explore")), {}), Vector2(0, 56))
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lv)
	for pos in order.size():
		var i: int = order[pos]
		var pl: Dictionary = players[i]
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		var h := HBoxContainer.new()
		var rank: int = ranks[i]
		var tl := UI.label("%d. %s" % [rank, s(PL.title_key(rank))], _fsz(24, 19), UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
		h.add_child(tl)
		var nm := UI.label("  " + str(pl["name"]), _fsz(24, 19), UI.INK, HORIZONTAL_ALIGNMENT_LEFT, false)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		h.add_child(nm)
		h.add_child(UI.label(s("py_score_pts") % int(pl["score"]), _fsz(24, 19), UI.INK, HORIZONTAL_ALIGNMENT_RIGHT, false))
		vb.add_child(h)
		var fast := s("py_secs") % float(pl["fastest"]) if float(pl["fastest"]) >= 0.0 else s("py_fastest_none")
		vb.add_child(UI.label(s("py_stat_line") % [PL.accuracy(pl), pl["right"], pl["asked"], fast, pl["best_streak"], pl["steals"]], _fsz(18, 15), UI.INDIGO))
		_body.add_child(UI.panel(vb))
	_body.add_child(UI.label(s("py_disclaimer"), 15, UI.INDIGO))
	_focus.call_deferred(again)


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return not _active
