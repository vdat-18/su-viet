extends Control
## "Hoi lang": five quick village-festival arcade games for 1 or 2 players on one device.
## Logic: src/core/festival_logic.gd (fixed step, 30 ticks/s). Texts: src/data/festival.json (names, how-to,
## culture cards; AI draft) and src/data/ui/festival.json (UI strings, prefix hl_).
## Controls: P1 = A D W S + F, P2 = arrow keys + L, gamepad 1 / 2, or the big touch buttons.
## With one human every key set (and Space / Enter) drives player 1; the other side is the AI or empty (practice).
## Save keys: hl_best / hl_best_light {game: best score}, hl_h2h {game: [p1 match wins, p2 match wins]},
## hl_vs {game: [wins vs AI, matches vs AI]}, hl_light (bool), hl_ai (easy/medium/hard), hl_rounds (1/3/5),
## hl_seen (bool), hl_tours (int), hl_tour_best (int).
## Args: back (scene to return to, default "minigames"). Scene id "festival".

const Logic = preload("res://src/core/festival_logic.gd")
const Access = preload("res://src/core/access.gd")
const Haptics = preload("res://src/core/haptics.gd")

const DATA_PATH := "res://src/data/festival.json"
const PCOL: Array[Color] = [Color("b8321f"), Color("2b3a67")]
const WATER := Color("5d8fb8")
const GRASS := Color("9bb868")
const SKY := Color("bfdcea")
const EARTH := Color("b98f55")
const AI_ORDER: Array[String] = ["easy", "medium", "hard"]
const ACTS: Array[String] = ["l", "r", "u", "d", "act"]

enum S { HOME, HOWTO, PLAY, ROUND, MATCH, TOUR, CULTURE }

var args: Dictionary = {}
var _data: Dictionary = {}
var _scr := S.HOME
var _body: VBoxContainer
var _game := ""
var _mode := "ai"             # practice | ai | two
var _tour: Array = []         # games still to play in the party tour
var _tour_wins: Array = [0, 0]
var _in_tour := false
var _match: Dictionary = {}
var _st: Dictionary = {}
var _seed_base := 1
var _count := 0               # ticks left of the 3-2-1
var _acc := 0.0
var _paused := false
var _held: Array = [{}, {}]
var _edge: Array = [{}, {}]
var _axis: Array = [{}, {}]
var _fx: Array = [{"t": "", "left": 0}, {"t": "", "left": 0}]
var _prev: Dictionary = {}    # counters of the last tick, to play sounds on changes
var _canvas: Control
var _status_text := ""
var _pause_btn: Button
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		_data = parsed
	_body = UI.page(self, Loc.t("hl_title"), str(args.get("back", "minigames")))
	_show_home()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _g(game: String) -> Dictionary:
	var d: Variant = (_data.get("games", {}) as Dictionary).get(game, {})
	return d if d is Dictionary else {}


func _gt(game: String, key: String) -> String:
	return Loc.pick((_g(game) as Dictionary).get(key, ""))


func _light() -> bool:
	return bool(Save.get_v("hl_light", false))


func _skill() -> float:
	return float(Logic.SKILL.get(str(Save.get_v("hl_ai", "medium")), 0.7))


func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_canvas = null
	_pause_btn = null


func _note_labels(into: Control) -> void:
	for key: String in ["hl_note_num", "hl_note_draft"]:
		var l := UI.label(Loc.t(key), 16, UI.INK)
		into.add_child(l)


# ================================================================ home

func _show_home() -> void:
	_scr = S.HOME
	_clear()
	_in_tour = false
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	vb.add_child(UI.label(Loc.t("hl_intro"), 20, UI.INK))
	if not bool(Save.get_v("hl_seen", false)):
		vb.add_child(UI.label(Loc.t("hl_first"), 19, UI.RED))
	_note_labels(vb)

	var opts := HFlowContainer.new()
	opts.add_theme_constant_override("h_separation", 12)
	opts.add_theme_constant_override("v_separation", 8)
	vb.add_child(opts)
	var light_b := UI.button("", func() -> void: pass, Vector2(210, 56))
	light_b.toggle_mode = true
	light_b.button_pressed = _light()
	light_b.text = Loc.t("hl_light_on") if _light() else Loc.t("hl_light_off")
	light_b.toggled.connect(func(on: bool) -> void:
		Save.set_v("hl_light", on)
		Save.save()
		light_b.text = Loc.t("hl_light_on") if on else Loc.t("hl_light_off"))
	opts.add_child(light_b)
	var ai_b := UI.button("", func() -> void: pass, Vector2(210, 56))
	ai_b.text = Loc.t("hl_ai_" + str(Save.get_v("hl_ai", "medium")))
	ai_b.pressed.connect(func() -> void:
		var i := AI_ORDER.find(str(Save.get_v("hl_ai", "medium")))
		var nxt: String = AI_ORDER[(i + 1) % AI_ORDER.size()]
		Save.set_v("hl_ai", nxt)
		Save.save()
		ai_b.text = Loc.t("hl_ai_" + nxt))
	opts.add_child(ai_b)
	var rounds_b := UI.button("", func() -> void: pass, Vector2(210, 56))
	rounds_b.text = Loc.t("hl_rounds") % int(Save.get_v("hl_rounds", 3))
	rounds_b.pressed.connect(func() -> void:
		var r := int(Save.get_v("hl_rounds", 3))
		r = 3 if r == 1 else (5 if r == 3 else 1)
		Save.set_v("hl_rounds", r)
		Save.save()
		rounds_b.text = Loc.t("hl_rounds") % r)
	opts.add_child(rounds_b)

	var tour_row := HFlowContainer.new()
	tour_row.add_theme_constant_override("h_separation", 12)
	tour_row.add_theme_constant_override("v_separation", 8)
	vb.add_child(tour_row)
	tour_row.add_child(UI.primary(UI.button(Loc.t("hl_tour_ai"), _start_tour.bind("ai"), Vector2(280, 60))))
	tour_row.add_child(UI.primary(UI.button(Loc.t("hl_tour_two"), _start_tour.bind("two"), Vector2(280, 60))))
	var tours := int(Save.get_v("hl_tours", 0))
	vb.add_child(UI.label(Loc.t("hl_tour_stat") % [tours, int(Save.get_v("hl_tour_best", 0))], 17, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("hl_keys_all") if _show_keys() else Loc.t("hl_touch_all"), 17, UI.INK))

	for g: String in Logic.GAMES:
		vb.add_child(_game_card(g))
	vb.add_child(UI.label(Loc.t("hl_scoreboard_note"), 16, UI.INK))


func _show_keys() -> bool:
	return preload("res://src/core/platform.gd").show_keys()


func _game_card(g: String) -> Control:
	var panel := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	vb.add_child(UI.label(_gt(g, "name"), 28, UI.RED))
	vb.add_child(UI.label(_gt(g, "blurb"), 19, UI.INK))
	var bkey := "hl_best_light" if _light() else "hl_best"
	var best := int((Save.get_v(bkey, {}) as Dictionary).get(g, 0))
	var h2h: Array = (Save.get_v("hl_h2h", {}) as Dictionary).get(g, [0, 0])
	var vs: Array = (Save.get_v("hl_vs", {}) as Dictionary).get(g, [0, 0])
	vb.add_child(UI.label(Loc.t("hl_card_stats") % [best, vs[0], vs[1], h2h[0], h2h[1]], 16, UI.INDIGO))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	vb.add_child(row)
	row.add_child(UI.button(Loc.t("hl_practice"), _open.bind(g, "practice"), Vector2(150, 56)))
	row.add_child(UI.primary(UI.button(Loc.t("hl_play_ai"), _open.bind(g, "ai"), Vector2(180, 56))))
	row.add_child(UI.button(Loc.t("hl_play_two"), _open.bind(g, "two"), Vector2(150, 56)))
	row.add_child(UI.button(Loc.t("hl_about"), _show_culture.bind(g), Vector2(180, 56)))
	return panel


func _open(g: String, mode: String) -> void:
	_in_tour = false
	_game = g
	_mode = mode
	_show_howto()


func _start_tour(mode: String) -> void:
	_in_tour = true
	_mode = mode
	_tour = Logic.GAMES.duplicate()
	_tour_wins = [0, 0]
	_next_tour_game()


func _next_tour_game() -> void:
	if _tour.is_empty():
		_show_tour_end()
		return
	_game = str(_tour.pop_front())
	_show_howto()


# ================================================================ how to

func _controls_text() -> String:
	var lines: PackedStringArray = []
	if _mode == "two":
		lines.append(Loc.t("hl_keys_p1"))
		lines.append(Loc.t("hl_keys_p2"))
		lines.append(Loc.t("hl_pad_two"))
	else:
		lines.append(Loc.t("hl_keys_solo"))
		lines.append(Loc.t("hl_pad_solo"))
	lines.append(Loc.t("hl_act_" + _game))
	return "\n".join(lines)


func _show_howto() -> void:
	_scr = S.HOWTO
	_clear()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	vb.add_child(UI.label(_gt(_game, "name"), 32, UI.RED))
	var head := Loc.t("hl_mode_" + _mode)
	if _in_tour:
		head += "  -  " + Loc.t("hl_tour_step") % [Logic.GAMES.size() - _tour.size(), Logic.GAMES.size()]
	vb.add_child(UI.label(head, 20, UI.INDIGO))
	vb.add_child(UI.label(_gt(_game, "howto"), 21, UI.INK))
	vb.add_child(UI.label(Loc.t("hl_tip") + " " + _gt(_game, "tip"), 19, UI.GREEN))
	if _show_keys() or _mode == "two":
		vb.add_child(UI.label(_controls_text(), 18, UI.INK))
	else:
		vb.add_child(UI.label(Loc.t("hl_touch_hint"), 18, UI.INK))
	if _mode == "ai":
		vb.add_child(UI.label(Loc.t("hl_vs_ai") % Loc.t("hl_ai_" + str(Save.get_v("hl_ai", "medium"))), 18, UI.INK))
	if _light():
		vb.add_child(UI.label(Loc.t("hl_light_note"), 18, UI.INK))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	vb.add_child(row)
	var go := UI.primary(UI.button(Loc.t("hl_start"), _begin, Vector2(220, 60)))
	row.add_child(go)
	row.add_child(UI.button(Loc.t("hl_about"), _show_culture.bind(_game), Vector2(200, 56)))
	row.add_child(UI.button(Loc.t("hl_to_home"), _show_home, Vector2(200, 56)))
	_focus.call_deferred(go)


# ================================================================ culture card

func _show_culture(g: String) -> void:
	_scr = S.CULTURE
	_clear()
	var c: Dictionary = (_g(g).get("culture", {}) as Dictionary)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)
	vb.add_child(UI.label(_gt(g, "name"), 28, UI.RED))
	vb.add_child(UI.label(Loc.pick(c.get("title", "")), 22, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("hl_kind_" + str(c.get("kind", "tradition"))), 17, UI.GREEN))
	vb.add_child(UI.label(Loc.pick(c.get("body", "")), 19, UI.INK))
	vb.add_child(UI.label(Loc.t("hl_region") + " " + Loc.pick(c.get("region", "")), 18, UI.INK))
	vb.add_child(UI.label(Loc.pick(c.get("note", "")), 17, UI.INK))
	vb.add_child(UI.label(Loc.t("hl_sources"), 18, UI.RED))
	for s: Variant in c.get("sources", []):
		if s is Dictionary:
			vb.add_child(UI.label("- %s\n  %s" % [str(s.get("name", "")), str(s.get("url", ""))], 15, UI.INK))
	vb.add_child(UI.label(Loc.t("hl_note_draft"), 16, UI.RED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	vb.add_child(row)
	var back := UI.primary(UI.button(Loc.t("hl_back_games"), _show_home, Vector2(240, 56)))
	row.add_child(back)
	_focus.call_deferred(back)


# ================================================================ playing

func _begin() -> void:
	Save.set_v("hl_seen", true)
	Save.save()
	if _mode == "practice":
		_match = {}
	elif not _match_continues():
		_match = Logic.new_match(1 if _in_tour else int(Save.get_v("hl_rounds", 3)))
	_seed_base = _rng.randi_range(1, 900000)
	_start_round()


func _match_continues() -> bool:
	return false


func _start_round() -> void:
	_scr = S.PLAY
	_clear()
	var players := 2 if _mode != "practice" else 1
	var seed_v := _seed_base + int(_match.get("played", 0)) * 37
	_st = Logic.new_game(_game, seed_v, _light(), players)
	_count = Logic.HZ * 3
	_acc = 0.0
	_paused = false
	_held = [{}, {}]
	_edge = [{}, {}]
	_axis = [{}, {}]
	_fx = [{"t": "", "left": 0}, {"t": "", "left": 0}]
	_snapshot()
	_canvas = Control.new()
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.custom_minimum_size = Vector2(320, 150)
	_canvas.clip_contents = true
	_canvas.draw.connect(_draw_game)
	_body.add_child(_canvas)
	_body.add_child(_touch_row())
	_update_status()
	Sfx.play("horn", 0.5)


func _quit_round() -> void:
	_scr = S.HOME
	_show_home()


func _toggle_pause() -> void:
	if _scr != S.PLAY:
		return
	_paused = not _paused
	if _pause_btn:
		_pause_btn.text = Loc.t("hl_resume") if _paused else Loc.t("hl_pause")
	if _canvas:
		_canvas.queue_redraw()


func _humans() -> int:
	return 2 if _mode == "two" else 1


## Big touch buttons: one group per human player (left half = player 1, right half = player 2).
func _touch_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var specs: Array = []
	match _game:
		"keo_co": specs = [["hl_btn_pull", "act"]]
		"dap_nieu": specs = [["hl_btn_left", "l"], ["hl_btn_near", "d"], ["hl_btn_far", "u"], ["hl_btn_right", "r"], ["hl_btn_smash", "act"]]
		"dua_ghe": specs = [["hl_btn_left", "l"], ["hl_btn_right", "r"]]
		"tha_dieu": specs = [["hl_btn_let", "u"], ["hl_btn_reel", "d"]]
		"nem_con": specs = [["hl_btn_throw", "act"]]
	for p in _humans():
		var group := HBoxContainer.new()
		group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		group.add_theme_constant_override("separation", 8)
		if _humans() > 1:
			var tag := UI.label(Loc.t("hl_player") % (p + 1), 18, PCOL[p], HORIZONTAL_ALIGNMENT_CENTER, false)
			group.add_child(tag)
		for s: Array in specs:
			var b := Button.new()
			b.text = Loc.t(str(s[0]))
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 64)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
			b.add_theme_font_size_override("font_size", UI.fs(20 if specs.size() <= 2 else 16))
			b.add_theme_stylebox_override("normal", UI.box(Color(PCOL[p], 0.18), PCOL[p], 14, 3, 8))
			b.add_theme_stylebox_override("pressed", UI.box(Color(PCOL[p], 0.55), PCOL[p], 14, 4, 8))
			b.add_theme_stylebox_override("hover", UI.box(Color(PCOL[p], 0.28), PCOL[p], 14, 3, 8))
			b.button_down.connect(_set_ctl.bind(p, str(s[1]), true))
			b.button_up.connect(_set_ctl.bind(p, str(s[1]), false))
			group.add_child(b)
		row.add_child(group)
	_pause_btn = UI.button(Loc.t("hl_pause"), _toggle_pause, Vector2(110, 64))
	row.add_child(_pause_btn)
	row.add_child(UI.button(Loc.t("hl_quit"), _quit_round, Vector2(90, 64)))
	return row


func _set_ctl(p: int, act: String, down: bool) -> void:
	if p < 0 or p > 1:
		return
	_held[p][act] = down
	if down:
		_edge[p][act] = true


## Map a key / gamepad event to [player, action], or [] when it is not ours.
func _map_event(event: InputEvent) -> Array:
	var solo := _mode != "two"
	if event is InputEventKey:
		var k := (event as InputEventKey).keycode
		match k:
			KEY_A: return [0, "l"]
			KEY_D: return [0, "r"]
			KEY_W: return [0, "u"]
			KEY_S: return [0, "d"]
			KEY_F: return [0, "act"]
			KEY_LEFT: return [0 if solo else 1, "l"]
			KEY_RIGHT: return [0 if solo else 1, "r"]
			KEY_UP: return [0 if solo else 1, "u"]
			KEY_DOWN: return [0 if solo else 1, "d"]
			KEY_L: return [0 if solo else 1, "act"]
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				if solo:
					return [0, "act"]
		return []
	if event is InputEventJoypadButton:
		var p := 0 if solo else (event as InputEventJoypadButton).device
		if p > 1:
			return []
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y: return [p, "act"]
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER: return [p, "l"]
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER: return [p, "r"]
			JOY_BUTTON_DPAD_UP: return [p, "u"]
			JOY_BUTTON_DPAD_DOWN: return [p, "d"]
		return []
	return []


func _input(event: InputEvent) -> void:
	if _scr != S.PLAY:
		return
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_P and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_toggle_pause()
		return
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START and event.is_pressed():
		get_viewport().set_input_as_handled()
		_toggle_pause()
		return
	if event is InputEventJoypadMotion:
		var jm := event as InputEventJoypadMotion
		var p := 0 if _mode != "two" else jm.device
		if p > 1 or (jm.axis != JOY_AXIS_LEFT_X and jm.axis != JOY_AXIS_LEFT_Y):
			return
		var neg := "l" if jm.axis == JOY_AXIS_LEFT_X else "u"
		var pos := "r" if jm.axis == JOY_AXIS_LEFT_X else "d"
		var a := jm.axis_value
		for pair: Array in [[neg, a < -0.5], [pos, a > 0.5]]:
			var was := bool((_axis[p] as Dictionary).get(pair[0], false))
			if bool(pair[1]) != was:
				_axis[p][pair[0]] = bool(pair[1])
				_set_ctl(p, str(pair[0]), bool(pair[1]))
		get_viewport().set_input_as_handled()
		return
	var m := _map_event(event)
	if m.is_empty():
		return
	get_viewport().set_input_as_handled()
	if event.is_echo():
		return
	_set_ctl(int(m[0]), str(m[1]), event.is_pressed())


func _human_input(p: int) -> Dictionary:
	var e: Dictionary = _edge[p]
	var h: Dictionary = _held[p]
	var i: Dictionary = Logic.no_input()
	var act := bool(e.get("act", false))
	match _game:
		"keo_co":
			i["a"] = act or bool(e.get("l", false)) or bool(e.get("r", false))
		"dap_nieu":
			i["dx"] = int(bool(h.get("r", false))) - int(bool(h.get("l", false)))
			i["dy"] = int(bool(h.get("u", false))) - int(bool(h.get("d", false)))
			i["a"] = act
		"dua_ghe":
			i["a"] = bool(e.get("l", false))
			i["b"] = bool(e.get("r", false))
			if act and not i["a"] and not i["b"]:
				# one-button paddling alternates the sides for you (the timing is still yours)
				if int(_st["side"][p]) == 0:
					i["b"] = true
				else:
					i["a"] = true
		"tha_dieu":
			i["dy"] = int(bool(h.get("u", false)) or bool(h.get("act", false))) - int(bool(h.get("d", false)))
		"nem_con":
			i["a"] = act or bool(e.get("l", false)) or bool(e.get("r", false))
	return i


func _process(delta: float) -> void:
	if _scr != S.PLAY or _paused or _st.is_empty():
		return
	_acc = minf(_acc + delta, 0.25)
	var dt := 1.0 / float(Logic.HZ)
	while _acc >= dt and _scr == S.PLAY:
		_acc -= dt
		_tick()
	if _canvas:
		_canvas.queue_redraw()


func _tick() -> void:
	if _count > 0:
		_count -= 1
		for p in 2:
			_edge[p] = {}
		return
	var inputs: Array = []
	for p in 2:
		if p == 1 and _mode != "two":
			inputs.append(Logic.ai_input(_st, 1, _skill()) if _mode == "ai" else Logic.no_input())
		else:
			inputs.append(_human_input(p))
	for p in 2:
		_edge[p] = {}
	Logic.step(_st, inputs)
	_events()
	for p in 2:
		if int(_fx[p]["left"]) > 0:
			_fx[p]["left"] = int(_fx[p]["left"]) - 1
	_update_status()
	if bool(_st["done"]):
		_finish_round()


## Counters of the state, used to turn changes into sounds and short on-screen words.
func _snapshot() -> void:
	_prev = {}
	for k: String in ["hits", "slips", "good", "crashes", "misses", "results"]:
		if _st.has(k):
			_prev[k] = (_st[k] as Array).duplicate(true)
	_prev["hit"] = (_st.get("hit", [false, false]) as Array).duplicate()


func _say(p: int, key: String) -> void:
	_fx[p]["t"] = Loc.t(key)
	_fx[p]["left"] = 24


func _events() -> void:
	for p in 2:
		match _game:
			"keo_co":
				if int(_st["hits"][p]) > int(_prev["hits"][p]):
					_say(p, "hl_fx_good")
					if p == 0 or _mode == "two":
						Sfx.play("swing", 0.35)
				if int(_st["slips"][p]) > int(_prev["slips"][p]):
					_say(p, "hl_fx_slip")
					if p == 0 or _mode == "two":
						Sfx.play("bad", 0.4)
			"dap_nieu":
				if bool(_st["hit"][p]) and not bool(_prev["hit"][p]):
					_say(p, "hl_fx_pot")
					Sfx.play("crack", 0.8)
				if int(_st["misses"][p]) > int(_prev["misses"][p]):
					_say(p, "hl_fx_miss")
					Sfx.play("bad", 0.5)
			"dua_ghe":
				if int(_st["good"][p]) > int(_prev["good"][p]):
					_say(p, "hl_fx_good")
					if p == 0 or _mode == "two":
						Sfx.play("splash", 0.3)
			"tha_dieu":
				if int(_st["crashes"][p]) > int(_prev["crashes"][p]):
					_say(p, "hl_fx_crash")
					Sfx.play("hurt", 0.5)
			"nem_con":
				var n: int = (_st["results"][p] as Array).size()
				if n > (_prev["results"][p] as Array).size():
					var kind := str(_st["results"][p][n - 1])
					_say(p, "hl_fx_" + kind)
					Sfx.play("good" if kind == "hoop" else ("click" if kind == "rim" else "bad"), 0.7)
	_snapshot()


func _update_status() -> void:
	var s := Loc.t("hl_status_game") % _gt(_game, "name")
	if _mode != "practice":
		s += "   " + Loc.t("hl_status_round") % [int(_match.get("played", 0)) + 1, int(_match.get("rounds", 1))]
		s += "   " + Loc.t("hl_status_wins") % [int(_match["wins"][0]), int(_match["wins"][1])]
	_status_text = s


# ================================================================ round / match flow

func _finish_round() -> void:
	var res: Dictionary = Logic.result(_st)
	var scores: Array = res["scores"]
	var w: int = res["winner"]
	if _mode != "two":
		var bkey := "hl_best_light" if _light() else "hl_best"
		var best: Dictionary = (Save.get_v(bkey, {}) as Dictionary).duplicate()
		if int(scores[0]) > int(best.get(_game, 0)):
			best[_game] = int(scores[0])
			Save.set_v(bkey, best)
			Save.save()
	Sfx.play("win" if (w == 0 and _mode != "two") or _mode == "two" and w >= 0 else "lose", 0.7)
	if _mode == "practice":
		_show_round_result(res, -1)
		return
	Logic.record_round(_match, w)
	_show_round_result(res, Logic.match_winner(_match))


func _score_text(res: Dictionary) -> String:
	var s: Array = res["scores"]
	match _game:
		"tha_dieu":
			return Loc.t("hl_score_kite") % [float(s[0]) / Logic.HZ, float(s[1]) / Logic.HZ]
		"dua_ghe":
			return Loc.t("hl_score_boat") % [s[0], s[1]]
	return Loc.t("hl_score_pts") % [s[0], s[1]]


func _name_of(p: int) -> String:
	if _mode == "two":
		return Loc.t("hl_player") % (p + 1)
	return Loc.t("hl_you") if p == 0 else Loc.t("hl_ai_name")


func _show_round_result(res: Dictionary, match_w: int) -> void:
	_scr = S.ROUND
	_clear()
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	_body.add_child(vb)
	vb.add_child(UI.label(_gt(_game, "name"), 28, UI.RED))
	var w: int = res["winner"]
	var head := Loc.t("hl_draw") if w < 0 else (Loc.t("hl_round_win") % _name_of(w))
	if _mode == "practice":
		head = Loc.t("hl_practice_done")
	vb.add_child(UI.label(head, 30, UI.INDIGO))
	vb.add_child(UI.label(_score_text(res), 24, UI.INK))
	if _mode == "practice":
		vb.add_child(UI.label(Loc.t("hl_practice_note"), 18, UI.INK))
	else:
		vb.add_child(UI.label(Loc.t("hl_match_now") % [_name_of(0), _match["wins"][0], _match["wins"][1], _name_of(1)], 20, UI.INK))
	vb.add_child(UI.label(Loc.t("hl_note_num"), 15, UI.INK))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	vb.add_child(row)
	var first: Button
	if _mode == "practice":
		first = UI.primary(UI.button(Loc.t("hl_again"), _begin, Vector2(220, 60)))
		row.add_child(first)
		row.add_child(UI.button(Loc.t("hl_about"), _show_culture.bind(_game), Vector2(200, 56)))
		row.add_child(UI.button(Loc.t("hl_to_home"), _show_home, Vector2(200, 56)))
	elif match_w == -1:
		first = UI.primary(UI.button(Loc.t("hl_next_round"), _start_round, Vector2(240, 60)))
		row.add_child(first)
		row.add_child(UI.button(Loc.t("hl_to_home"), _show_home, Vector2(200, 56)))
	else:
		first = UI.primary(UI.button(Loc.t("hl_see_match"), _show_match_end.bind(match_w), Vector2(240, 60)))
		row.add_child(first)
	_focus.call_deferred(first)


func _show_match_end(match_w: int) -> void:
	_scr = S.MATCH
	_clear()
	if _mode == "two":
		var h: Dictionary = (Save.get_v("hl_h2h", {}) as Dictionary).duplicate(true)
		var cur: Array = h.get(_game, [0, 0])
		if match_w == 0 or match_w == 1:
			cur[match_w] = int(cur[match_w]) + 1
		h[_game] = cur
		Save.set_v("hl_h2h", h)
		Save.save()
	elif _mode == "ai":
		var v: Dictionary = (Save.get_v("hl_vs", {}) as Dictionary).duplicate(true)
		var cur2: Array = v.get(_game, [0, 0])
		cur2[1] = int(cur2[1]) + 1
		if match_w == 0:
			cur2[0] = int(cur2[0]) + 1
		v[_game] = cur2
		Save.set_v("hl_vs", v)
		Save.save()
	if _in_tour and (match_w == 0 or match_w == 1):
		_tour_wins[match_w] = int(_tour_wins[match_w]) + 1
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	_body.add_child(vb)
	vb.add_child(UI.label(_gt(_game, "name"), 28, UI.RED))
	var head := Loc.t("hl_match_shared") if match_w == 2 else (Loc.t("hl_match_win") % _name_of(match_w))
	vb.add_child(UI.label(head, 32, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("hl_match_now") % [_name_of(0), _match["wins"][0], _match["wins"][1], _name_of(1)], 22, UI.INK))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	vb.add_child(row)
	var first: Button
	if _in_tour:
		first = UI.primary(UI.button(Loc.t("hl_tour_next") if not _tour.is_empty() else Loc.t("hl_tour_result"), _next_tour_game, Vector2(260, 60)))
		row.add_child(first)
	else:
		first = UI.primary(UI.button(Loc.t("hl_again"), _begin, Vector2(220, 60)))
		row.add_child(first)
		row.add_child(UI.button(Loc.t("hl_about"), _show_culture.bind(_game), Vector2(200, 56)))
		row.add_child(UI.button(Loc.t("hl_to_home"), _show_home, Vector2(200, 56)))
	_focus.call_deferred(first)


func _show_tour_end() -> void:
	_scr = S.TOUR
	_clear()
	Save.set_v("hl_tours", int(Save.get_v("hl_tours", 0)) + 1)
	if _mode == "ai" and int(_tour_wins[0]) > int(Save.get_v("hl_tour_best", 0)):
		Save.set_v("hl_tour_best", int(_tour_wins[0]))
	Save.save()
	var vb := VBoxContainer.new()
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	_body.add_child(vb)
	vb.add_child(UI.label(Loc.t("hl_tour_done"), 32, UI.RED))
	var w0: int = _tour_wins[0]
	var w1: int = _tour_wins[1]
	var head := Loc.t("hl_tour_tie") if w0 == w1 else (Loc.t("hl_tour_champ") % _name_of(0 if w0 > w1 else 1))
	vb.add_child(UI.label(head, 28, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("hl_match_now") % [_name_of(0), w0, w1, _name_of(1)], 22, UI.INK))
	vb.add_child(UI.label(Loc.t("hl_note_num"), 15, UI.INK))
	var b := UI.primary(UI.button(Loc.t("hl_to_home"), _show_home, Vector2(240, 60)))
	vb.add_child(b)
	_focus.call_deferred(b)


# ================================================================ drawing

func _txt(pos: Vector2, text: String, size: int, color: Color, width: float = -1.0, center: bool = false) -> void:
	_canvas.draw_string(UI.FONT_STRONG, pos, text, HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,
		width, UI.fs(size), color)


## Plain-ink text with a paper outline so it reads on grass, sky and water alike.
func _label(pos: Vector2, text: String, size: int, color: Color, width: float = -1.0, center: bool = false) -> void:
	_canvas.draw_string_outline(UI.FONT_STRONG, pos, text, HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,
		width, UI.fs(size), 6, UI.PAPER)
	_txt(pos, text, size, color, width, center)


func _draw_game() -> void:
	if _canvas == null or _st.is_empty():
		return
	var full := Rect2(Vector2.ZERO, _canvas.size)
	_canvas.draw_rect(full, UI.PAPER_DARK)
	_txt(Vector2(6, 17), _status_text, 14, UI.INK, full.size.x - 12.0)
	var r := Rect2(Vector2.ZERO, Vector2(full.size.x, full.size.y - 24.0))
	_canvas.draw_set_transform(Vector2(0, 24))
	match _game:
		"keo_co": _draw_tug(r)
		"dap_nieu": _draw_pot(r)
		"dua_ghe": _draw_boat(r)
		"tha_dieu": _draw_kite(r)
		"nem_con": _draw_con(r)
	_canvas.draw_set_transform(Vector2.ZERO)
	r = full
	if _count > 0:
		var n := int(ceil(float(_count) / Logic.HZ))
		_canvas.draw_rect(r, Color(UI.INK, 0.35))
		_label(Vector2(0, r.size.y * 0.5 + 30), str(n), 96, UI.RED, r.size.x, true)
	elif _paused:
		_canvas.draw_rect(r, Color(UI.INK, 0.45))
		_label(Vector2(0, r.size.y * 0.5 + 12), Loc.t("hl_paused"), 48, UI.INDIGO, r.size.x, true)


func _scores() -> Array:
	return Logic.result(_st)["scores"]


## Ring that closes on the beat: the drum of the tug of war and the boat race.
func _draw_beat(centre: Vector2, radius: float) -> void:
	var P: int = _st["P"]
	var tick: int = _st["tick"]
	var to_next := (P - tick % P) % P
	var near := Logic.beat_dist(tick, P) <= int(_st["W"])
	var calm := Access.reduce_motion()
	var grow := radius + (0.0 if calm else float(to_next) / float(P) * radius * 1.6)
	_canvas.draw_circle(centre, radius + 4.0, UI.INK)
	_canvas.draw_circle(centre, radius, UI.GREEN if near else UI.PAPER)
	_canvas.draw_arc(centre, grow, 0.0, TAU, 48, UI.RED, 5.0, true)
	_txt(Vector2(centre.x - radius, centre.y + 7), Loc.t("hl_beat_now") if near else Loc.t("hl_beat_wait"), 17, UI.INK, radius * 2.0, true)


func _draw_tug(r: Rect2) -> void:
	var sc := _scores()
	var mid := r.size.x * 0.5
	var ry := r.size.y * 0.40
	var reach := r.size.x * 0.28
	var cx := mid + float(_st["pos"]) / 100.0 * reach
	_canvas.draw_rect(Rect2(0, ry + 26, r.size.x, r.size.y - ry - 26), GRASS)
	# winning lines
	for s in [-1.0, 1.0]:
		var lx: float = mid + s * reach
		_canvas.draw_line(Vector2(lx, ry - 50), Vector2(lx, ry + 70), UI.INK, 3.0)
	_canvas.draw_line(Vector2(mid, ry - 40), Vector2(mid, ry + 60), UI.GOLD, 2.0)
	# rope with a red flag at the knot
	var left := Vector2(cx - reach * 0.95, ry)
	var right := Vector2(cx + reach * 0.95, ry)
	_canvas.draw_line(left, right, EARTH.darkened(0.3), 8.0)
	_canvas.draw_polygon(PackedVector2Array([Vector2(cx, ry - 34), Vector2(cx + 26, ry - 24), Vector2(cx, ry - 14)]), PackedColorArray([UI.RED]))
	_canvas.draw_line(Vector2(cx, ry - 34), Vector2(cx, ry), UI.INK, 3.0)
	for p in 2:
		var dir := -1.0 if p == 0 else 1.0
		for k in 3:
			var pc := Vector2(cx + dir * (reach * 0.35 + k * 40.0 + 20.0), ry + 6)
			_canvas.draw_circle(pc, 17.0, PCOL[p])
			_canvas.draw_circle(pc + Vector2(0, -26), 10.0, UI.PAPER)
			_canvas.draw_line(pc, Vector2(cx + dir * 4.0 * k, ry), UI.INK, 3.0)
		var tx := 12.0 if p == 0 else r.size.x - 12.0
		_label(Vector2(tx - (0.0 if p == 0 else 260.0), 26), "%s  %d" % [_name_of(p), sc[p]], 20, PCOL[p], 260.0, p == 1 and false)
		if int(_fx[p]["left"]) > 0:
			var fx := Vector2(cx + dir * reach * 0.8, ry - 64)
			_label(fx, str(_fx[p]["t"]), 22, PCOL[p], 160.0, true)
	_draw_beat(Vector2(mid, r.size.y - 52), minf(40.0, r.size.y * 0.13))


func _lane_rect(r: Rect2, p: int, vertical_split: bool) -> Rect2:
	if _mode == "practice":
		return r
	if vertical_split:   # two columns
		var w := r.size.x * 0.5 - 4.0
		return Rect2(p * (w + 8.0), 0, w, r.size.y)
	var h := r.size.y * 0.5 - 4.0
	return Rect2(0, p * (h + 8.0), r.size.x, h)


func _draw_pot(r: Rect2) -> void:
	var sc := _scores()
	for p in (1 if _mode == "practice" else 2):
		var lane := _lane_rect(r, p, true)
		_canvas.draw_rect(lane, GRASS)
		_canvas.draw_rect(lane, PCOL[p], false, 3.0)
		var field := Rect2(lane.position + Vector2(10, 62), Vector2(lane.size.x - 20, lane.size.y - 72))
		var k := minf(field.size.x, field.size.y) / Logic.POT_FIELD
		var org := field.position + Vector2((field.size.x - Logic.POT_FIELD * k) * 0.5, field.size.y)
		var at := org + Vector2(float(_st["x"][p]) * k, -float(_st["y"][p]) * k)
		var over := bool(_st["hit"][p]) or int(_st["finish"][p]) >= 0
		if over:
			var pot := org + Vector2(float(_st["tx"]) * k, -float(_st["ty"]) * k)
			var col := EARTH if not bool(_st["hit"][p]) else EARTH.darkened(0.2)
			_canvas.draw_circle(pot, 10.0, col)
			if bool(_st["hit"][p]):
				for j in 6:
					_canvas.draw_line(pot, pot + Vector2.from_angle(j * 1.05) * 20.0, EARTH, 3.0)
		_canvas.draw_circle(at, 14.0, PCOL[p])
		_canvas.draw_rect(Rect2(at + Vector2(-14, -6), Vector2(28, 8)), UI.INK)   # blindfold
		_canvas.draw_line(at, at + Vector2(18, -22), EARTH.darkened(0.4), 4.0)     # stick
		var hint := str(_st["hint"][p])
		var shout := Loc.t("hl_hint_" + hint) if not over else (Loc.t("hl_fx_pot") if bool(_st["hit"][p]) else Loc.t("hl_out"))
		_label(Vector2(lane.position.x, lane.position.y + 30), shout, 30, PCOL[p], lane.size.x, true)
		var tries := Logic.POT_TRIES - int(_st["misses"][p])
		_label(Vector2(lane.position.x + 8, lane.position.y + 52), "%s  %s: %d   %s: %d" % [_name_of(p), Loc.t("hl_tries"), maxi(tries, 0), Loc.t("hl_score_short"), sc[p]], 14, UI.INK)
		if int(_st["stun"][p]) > 0:
			_label(at + Vector2(-40, -26), Loc.t("hl_dizzy"), 18, UI.RED, 80.0, true)


func _draw_boat(r: Rect2) -> void:
	var sc := _scores()
	for p in (1 if _mode == "practice" else 2):
		var lane := _lane_rect(r, p, false)
		_canvas.draw_rect(lane, WATER)
		_canvas.draw_rect(lane, PCOL[p], false, 3.0)
		var x0 := lane.position.x + 40.0
		var x1 := lane.end.x - 40.0
		_canvas.draw_line(Vector2(x1, lane.position.y + 4), Vector2(x1, lane.end.y - 4), UI.PAPER, 6.0)
		var frac := clampf(float(_st["pos"][p]) / Logic.BOAT_LEN, 0.0, 1.0)
		var bx := x0 + (x1 - x0 - 90.0) * frac
		var by := lane.position.y + lane.size.y * 0.55
		var drift := float(_st["drift"][p])
		by += clampf(drift * 2.0, 0.0, 12.0)
		var hull := PackedVector2Array([Vector2(bx, by), Vector2(bx + 80, by), Vector2(bx + 104, by - 16), Vector2(bx + 80, by + 14), Vector2(bx + 6, by + 14)])
		_canvas.draw_colored_polygon(hull, PCOL[p])
		_canvas.draw_polyline(PackedVector2Array([hull[0], hull[1], hull[2], hull[3], hull[4], hull[0]]), UI.INK, 3.0)
		var last := int(_st["side"][p])
		for j in 4:   # paddles; the side last used dips
			var px := bx + 16.0 + j * 17.0
			var dip := 12.0 if last >= 0 else 0.0
			_canvas.draw_line(Vector2(px, by + 4), Vector2(px - 8, by - 20 - (0.0 if last == 0 else dip * 0.0)), UI.INK, 3.0)
		var want := Loc.t("hl_btn_right") if last == 0 else Loc.t("hl_btn_left")
		if last < 0:
			want = Loc.t("hl_btn_left")
		_label(Vector2(lane.position.x + 8, lane.position.y + 24), "%s   %d / %d" % [_name_of(p), sc[p], int(Logic.BOAT_LEN)], 18, PCOL[p])
		_label(Vector2(lane.position.x + 8, lane.end.y - 10), Loc.t("hl_next_stroke") % want, 14, UI.INK)
		if int(_fx[p]["left"]) > 0:
			_label(Vector2(bx, by - 30), str(_fx[p]["t"]), 20, PCOL[p], 110.0, true)
	_draw_beat(Vector2(r.size.x * 0.5, r.size.y * 0.5), minf(34.0, r.size.y * 0.11))


func _draw_kite(r: Rect2) -> void:
	var t := float(_st["tick"])
	var c := Logic.kite_center(_st, t)
	var hw: float = _st["hw"]
	for p in (1 if _mode == "practice" else 2):
		var lane := _lane_rect(r, p, true)
		_canvas.draw_rect(lane, SKY)
		_canvas.draw_rect(lane, PCOL[p], false, 3.0)
		var top := lane.position.y + 36.0
		var ground := lane.end.y - 14.0
		var k := (ground - top) / 100.0
		var by := func(v: float) -> float: return ground - v * k
		var band := Rect2(lane.position.x + 4, by.call(minf(c + hw, 100.0)), lane.size.x - 8, (minf(c + hw, 100.0) - maxf(c - hw, 0.0)) * k)
		_canvas.draw_rect(band, Color(UI.GOLD, 0.45))
		_canvas.draw_rect(band, UI.GOLD, false, 2.0)
		_canvas.draw_rect(Rect2(lane.position.x, ground, lane.size.x, 14), GRASS)
		var kx := lane.position.x + lane.size.x * 0.5
		var ky: float = by.call(float(_st["y"][p]))
		var grounded := int(_st["down"][p]) > 0
		if grounded:
			_label(Vector2(lane.position.x, ground - 40), Loc.t("hl_relaunch"), 20, UI.RED, lane.size.x, true)
		else:
			_canvas.draw_line(Vector2(kx, ground), Vector2(kx, ky), UI.INK, 2.0)
			var d := 26.0
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(kx, ky - d), Vector2(kx + d * 0.7, ky), Vector2(kx, ky + d * 1.1), Vector2(kx - d * 0.7, ky)]), PCOL[p])
			_canvas.draw_line(Vector2(kx, ky - d), Vector2(kx, ky + d * 1.1), UI.PAPER, 2.0)
			_canvas.draw_line(Vector2(kx - d * 0.7, ky), Vector2(kx + d * 0.7, ky), UI.PAPER, 2.0)
			for j in 4:
				_canvas.draw_circle(Vector2(kx + sin(t * 0.08 + j) * 6.0, ky + d * 1.2 + j * 10.0), 3.5, PCOL[p])
		var inside := absf(float(_st["y"][p]) - c) <= hw and not grounded
		_label(Vector2(lane.position.x + 8, lane.position.y + 24), "%s   %s %.1f" % [_name_of(p), Loc.t("hl_in_wind"), float(_st["inband"][p]) / Logic.HZ], 17, PCOL[p])
		if inside:
			_label(Vector2(lane.position.x, lane.position.y + 50), Loc.t("hl_wind_good"), 16, UI.GREEN, lane.size.x, true)
		if int(_fx[p]["left"]) > 0:
			_label(Vector2(lane.position.x, ground - 70), str(_fx[p]["t"]), 20, PCOL[p], lane.size.x, true)


func _draw_meter(x: float, y: float, w: float, label: String, value: float, target: float, tol: float, locked: bool, active: bool, col: Color) -> void:
	_label(Vector2(x, y - 6), label, 15, UI.INK)
	var bar := Rect2(x, y, w, 22)
	_canvas.draw_rect(bar, UI.PAPER)
	_canvas.draw_rect(Rect2(x + (target - tol * 2.0) / 100.0 * w, y, tol * 4.0 / 100.0 * w, 22), Color(UI.GOLD, 0.55))
	_canvas.draw_rect(Rect2(x + (target - tol) / 100.0 * w, y, tol * 2.0 / 100.0 * w, 22), Color(UI.GREEN, 0.75))
	_canvas.draw_rect(bar, UI.INK, false, 2.0)
	if active or locked:
		var px := x + clampf(value, 0.0, 100.0) / 100.0 * w
		_canvas.draw_rect(Rect2(px - 3, y - 5, 6, 32), col if not locked else UI.INK)


func _draw_con(r: Rect2) -> void:
	var sc := _scores()
	for p in (1 if _mode == "practice" else 2):
		var lane := _lane_rect(r, p, true)
		var f := clampf(lane.size.y / 150.0, 1.0, 2.2)
		_canvas.draw_rect(lane, SKY)
		_canvas.draw_rect(lane, PCOL[p], false, 3.0)
		_canvas.draw_rect(Rect2(lane.position.x, lane.end.y - 10, lane.size.x, 10), GRASS)
		# the pole and ring (a simple drawing)
		var px := lane.end.x - 26.0
		_canvas.draw_line(Vector2(px, lane.end.y - 10), Vector2(px, lane.position.y + 26), Color("8a6a3a"), 6.0)
		_canvas.draw_arc(Vector2(px - 10, lane.position.y + 30), 12.0, 0.0, TAU, 24, UI.RED, 4.0, true)
		var idx: int = _st["idx"][p]
		var done := bool(_st["pdone"][p])
		_label(Vector2(lane.position.x + 8, lane.position.y + 18), "%s   %s %d" % [_name_of(p), Loc.t("hl_score_short"), sc[p]], 16, PCOL[p])
		var w := lane.size.x - 70.0
		var x := lane.position.x + 10.0
		if not done:
			var th: Dictionary = _st["throws"][idx]
			var m: Array = Logic.con_meters(_st, p)
			var stage: int = _st["stage"][p]
			var tol: float = _st["tol"]
			var shown_p: float = m[0] if stage == 0 else float(_st["lock_p"][p])
			var shown_a: float = m[1] if stage == 1 else (float(_st["lock_a"][p]) if float(_st["lock_a"][p]) >= 0.0 else m[1])
			_draw_meter(x, lane.position.y + 56.0 * f, w, Loc.t("hl_power"), shown_p, float(th["tp"]), tol, stage == 1, stage == 0, PCOL[p])
			_draw_meter(x, lane.position.y + 100.0 * f, w, Loc.t("hl_angle"), shown_a, float(th["ta"]), tol, false, stage == 1, PCOL[p])
			var left_t := int(_st["timeout"]) - int(_st["t"][p])
			_label(Vector2(lane.position.x + 8, lane.position.y + 36), "%s   %.0f s" % [Loc.t("hl_throw_n") % [idx + 1, Logic.CON_THROWS], float(left_t) / Logic.HZ], 14, UI.INK)
		else:
			_label(Vector2(lane.position.x, lane.position.y + 80.0 * f), Loc.t("hl_done"), 24, PCOL[p], lane.size.x, true)
		var res_list: Array = _st["results"][p]
		for j in res_list.size():
			var kind := str(res_list[j])
			var c := UI.GREEN if kind == "hoop" else (UI.GOLD if kind == "rim" else Color("8a8a8a"))
			_canvas.draw_circle(Vector2(lane.position.x + 16 + j * 20, lane.end.y - 20), 7.0, c)
		if int(_fx[p]["left"]) > 0:
			_label(Vector2(lane.position.x, lane.end.y - 36), str(_fx[p]["t"]), 18, PCOL[p], lane.size.x - 40.0, true)


## Platform: nothing animates unless a round is being played (see Platform.screen_busy).
func platform_idle() -> bool:
	return _scr != S.PLAY or _paused or _st.is_empty()
