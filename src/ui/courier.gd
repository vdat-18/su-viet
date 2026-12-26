extends Control
## "Giao lien" (courier): top-down stealth. Carry a letter from S to the flag without being seen.
## The rules live in src/core/courier_logic.gd (fixed 20 ticks a second); this screen only reads input,
## draws the map with Control._draw (vision cones included) and shows cards. People and maps are fiction.
## Args: back (scene to return to, default "minigames").
## Save keys: cou_stars {level id: best stars}, cou_time {level id: best seconds}, cou_easy (bool),
## cou_help_seen (bool).

const Platform := preload("res://src/core/platform.gd")
const Logic = preload("res://src/core/courier_logic.gd")

const Shell := preload("res://src/ui/game_shell.gd")

const DATA := "res://src/data/courier.json"
const SAVE_STARS := "cou_stars"
const SAVE_TIME := "cou_time"
const SAVE_EASY := "cou_easy"
const SAVE_HELP := "cou_help_seen"
const SIDE := 176.0
const STICK_R := 56.0
const STEP := 1.0 / float(Logic.TPS)

const SCR_MENU := 0
const SCR_READY := 1
const SCR_PLAY := 2
const SCR_PAUSE := 3
const SCR_RESULT := 4
const SCR_HELP := 5

## Per setting: ground, wall, wall top, water, grass, grass blade, background. 1288 night, forest, village.
const PALETTES: Array[Dictionary] = [
	{"ground": Color("3b4a66"), "wall": Color("1d2433"), "top": Color("56647e"), "water": Color("1f4a7a"), "grass": Color("2f6b4a"), "blade": Color("1b4430"), "bg": Color("141a28")},
	{"ground": Color("6b7a45"), "wall": Color("224a2b"), "top": Color("3c7a44"), "water": Color("3f7fa8"), "grass": Color("8aae4e"), "blade": Color("4f7a2c"), "bg": Color("1c2a1a")},
	{"ground": Color("cdb47c"), "wall": Color("8a4b2a"), "top": Color("5e2f1a"), "water": Color("4a8ab0"), "grass": Color("93c350"), "blade": Color("5f9a3a"), "bg": Color("3a2e1c")},
]
const CONE := Color(1.0, 0.86, 0.2, 0.30)
const CONE_HOT := Color(1.0, 0.3, 0.2, 0.42)

var args: Dictionary = {}
var _levels: Array = []
var _idx := 0
var _scr := SCR_MENU
var _help_return := SCR_READY
var _sim: RefCounted = null
var _acc := 0.0
var _crouch := false
var _stick := Vector2.ZERO
var _stick_on := false
var _result: Dictionary = {}

var _page_root: Control
var _menu: VBoxContainer
var _end: MarginContainer     # holds the shell end card over the map
var _game: Control
var _canvas: Control
var _time_l: Label
var _peb_l: Label
var _bar: Control
var _btn_throw: Button
var _btn_crouch: Button
var _btn_pause: Button
var _card: PanelContainer
var _card_title: Label
var _card_text: Label
var _card_scroll: ScrollContainer
var _card_extra: Control
var _card_btns: GridContainer


func _ready() -> void:
	_levels = _load_levels()
	var help: Array = Array(Loc.t("cou_help_text").split("\n\n"))
	if not Platform.show_keys():
		help.append(Loc.t("cou_touch"))
	_menu = Shell.open(self, Loc.t("cou_title"), str(args.get("back", "minigames")), {"help": help, "keys": Loc.t("cou_keys")})
	_page_root = _menu.get_parent().get_parent() as Control
	_build_game()
	_show_menu()


static func _load_levels() -> Array:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if p is Dictionary and (p as Dictionary).get("levels") is Array:
		return (p as Dictionary)["levels"]
	return []


func _easy() -> bool:
	return bool(Save.get_v(SAVE_EASY, false))


func _stars_of(id: String) -> int:
	var d: Variant = Save.get_v(SAVE_STARS, {})
	return int((d as Dictionary).get(id, 0)) if d is Dictionary else 0


# ---------------------------------------------------------------- menu

func _show_menu() -> void:
	_scr = SCR_MENU
	_card.visible = false
	_drop_end()
	_game.visible = false
	_page_root.visible = true
	_fill_menu()


func _fill_menu() -> void:
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 600
	list.add_theme_constant_override("separation", UI.S3)
	var total := 0
	var best_t: Dictionary = {}
	var bt: Variant = Save.get_v(SAVE_TIME, {})
	if bt is Dictionary:
		best_t = bt
	var next: Button = null   # the first level without a star
	var first: Button = null
	for setting in range(1, 4):
		list.add_child(UI.heading(Loc.t("cou_s%d_name" % setting)))
		list.add_child(UI.label(Loc.t("cou_s%d_text" % setting), UI.T_CAPTION, UI.INK_SOFT))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", UI.S3)
		grid.add_theme_constant_override("v_separation", UI.S3)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(grid)
		for i in _levels.size():
			var lv: Dictionary = _levels[i]
			if int(lv["setting"]) != setting:
				continue
			var id := str(lv["id"])
			var stars := _stars_of(id)
			total += stars
			var sub := Loc.t("cou_best") % [stars, int(best_t.get(id, 0))] if stars > 0 else Loc.t("cou_new")
			var b := UI.button(Loc.t("cou_level") % [i + 1, Loc.t("cou_l%d_name" % (i + 1))] + "\n" + sub, _begin.bind(i), Vector2(0, 72))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if stars > 0:
				UI.tone(b, "gold" if stars >= 3 else "jade")
			grid.add_child(b)
			if first == null:
				first = b
			if next == null and stars == 0:
				next = b
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(list)
	var aside := VBoxContainer.new()
	aside.add_theme_constant_override("separation", UI.S3)
	var easy_btn := UI.button(Loc.t("cou_easy_on") if _easy() else Loc.t("cou_easy_off"), func(): pass, Vector2(0, 56))
	easy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	easy_btn.pressed.connect(_toggle_easy.bind(easy_btn))
	aside.add_child(UI.selected(easy_btn, _easy()))
	aside.add_child(UI.label(Loc.t("cou_legend"), UI.T_CAPTION, UI.INK_SOFT))
	var most := _levels.size() * 3
	Shell.intro(_menu, {"lead": Loc.t("cou_stars_total") % [total, most], "steps": Shell.steps([Loc.t("cou_intro")]), "extra": room,
		"aside": aside, "wide": true, "note": Loc.t("cou_fiction"), "seal": "best" if total >= most and most > 0 else ""})
	if next == null:
		next = first
	if next != null and next.is_visible_in_tree():
		next.grab_focus()


func _toggle_easy(b: Button) -> void:
	Save.set_v(SAVE_EASY, not _easy())
	Save.save()
	b.text = Loc.t("cou_easy_on") if _easy() else Loc.t("cou_easy_off")
	UI.selected(b, _easy())


# ---------------------------------------------------------------- game layer

func _build_game() -> void:
	_game = Control.new()
	UI.full(_game)
	_game.visible = false
	add_child(_game)
	_canvas = Control.new()
	UI.full(_canvas)
	_canvas.clip_contents = true
	_canvas.draw.connect(_draw_canvas)
	_canvas.gui_input.connect(_on_canvas_input)
	_game.add_child(_canvas)

	var side := VBoxContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -SIDE
	side.offset_right = -8
	side.offset_top = 6
	side.offset_bottom = -6
	side.add_theme_constant_override("separation", 6)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game.add_child(side)
	_time_l = UI.label("", 18, UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false)
	_peb_l = UI.label("", 18, UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false)
	side.add_child(_time_l)
	side.add_child(_peb_l)
	side.add_child(UI.label(Loc.t("cou_susp"), 17, UI.PAPER, HORIZONTAL_ALIGNMENT_LEFT, false))
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, 22)
	_bar.draw.connect(_draw_bar)
	side.add_child(_bar)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(gap)
	_btn_throw = _hud_button(Loc.t("cou_throw"), _throw_ahead)
	_btn_crouch = _hud_button(Loc.t("cou_crouch"), _toggle_crouch)
	_btn_pause = _hud_button(Loc.t("cou_pause"), _pause)
	side.add_child(_btn_throw)
	side.add_child(_btn_crouch)
	side.add_child(_btn_pause)
	_build_card()
	_canvas.resized.connect(_canvas.queue_redraw)


func _hud_button(text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, 56))
	b.focus_mode = Control.FOCUS_NONE  # keys steer the courier
	return b


func _build_card() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_card = UI.panel(v)
	_card_title = UI.label("", 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_card_title)
	_card_extra = Control.new()
	_card_extra.custom_minimum_size = Vector2(0, 0)
	v.add_child(_card_extra)
	_card_scroll = ScrollContainer.new()
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var small := get_viewport_rect().size.y < 500.0
	_card_scroll.custom_minimum_size = Vector2(520 if small else 620, 100 if small else 150)
	_card_text = UI.label("", 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_card_text.custom_minimum_size = Vector2(500 if small else 600, 0)
	_card_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_scroll.add_child(_card_text)
	v.add_child(_card_scroll)
	_card_btns = GridContainer.new()
	_card_btns.columns = 2
	_card_btns.add_theme_constant_override("h_separation", 10)
	_card_btns.add_theme_constant_override("v_separation", 8)
	_card_btns.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(_card_btns)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(center)
	center.add_child(_card)
	_game.add_child(center)
	_card.visible = false


## buttons: Array of [text, Callable]; the first one is the main (red) button and takes focus.
func _show_card(title: String, text: String, buttons: Array, stars: int = -1) -> void:
	_card_title.text = title
	_card_text.text = text
	for c in _card_extra.get_children():
		c.queue_free()
	_card_extra.custom_minimum_size = Vector2(0, 0)
	if stars >= 0:
		var s := UI.stars(stars, 34.0)
		s.position = Vector2.ZERO
		_card_extra.add_child(s)
		_card_extra.custom_minimum_size = Vector2(0, 40)
	for c in _card_btns.get_children():
		c.queue_free()
		_card_btns.remove_child(c)
	_card_btns.columns = 2 if buttons.size() > 2 else maxi(1, buttons.size())
	var first := true
	for bt: Array in buttons:
		var b := UI.button(str(bt[0]), bt[1], Vector2(230, 56))
		if first:
			UI.primary(b)
			_focus_later.call_deferred(b)
			first = false
		_card_btns.add_child(b)
	_card.visible = true
	_set_hud_enabled(false)


func _focus_later(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree():
		b.grab_focus()


func _hide_card() -> void:
	_card.visible = false
	_set_hud_enabled(true)


func _drop_end() -> void:
	if _end != null:
		_game.remove_child(_end)
		_end.queue_free()
		_end = null


func _set_hud_enabled(on: bool) -> void:
	for b: Button in [_btn_throw, _btn_crouch, _btn_pause]:
		b.disabled = not on
	if on and _sim != null:
		_btn_throw.disabled = _sim.pebbles <= 0


# ---------------------------------------------------------------- flow

func _begin(i: int) -> void:
	_idx = i
	_page_root.visible = false
	_game.visible = true
	if not bool(Save.get_v(SAVE_HELP, false)):
		_new_attempt()
		_help_return = SCR_READY
		_show_help()
		return
	_new_attempt()


func _new_attempt() -> void:
	_drop_end()
	var lv: Dictionary = _levels[_idx]
	_sim = Logic.new_sim(lv, _easy())
	_acc = 0.0
	_crouch = false
	_stick = Vector2.ZERO
	_stick_on = false
	_scr = SCR_READY
	_update_hud()
	_show_card(Loc.t("cou_level") % [_idx + 1, Loc.t("cou_l%d_name" % (_idx + 1))],
		Loc.t("cou_l%d_hint" % (_idx + 1)),
		[[Loc.t("cou_play"), _start_play], [Loc.t("cou_howto"), _help_from_ready], [Loc.t("cou_to_menu"), _show_menu]])
	_canvas.queue_redraw()


func _help_from_ready() -> void:
	_help_return = SCR_READY
	_show_help()


func _show_help() -> void:
	_scr = SCR_HELP
	var txt := Loc.t("cou_help_text") + "\n\n" + (Loc.t("cou_keys") if Platform.show_keys() else Loc.t("cou_touch"))
	_show_card(Loc.t("cou_help_title"), txt, [[Loc.t("cou_help_ok"), _close_help]])


func _close_help() -> void:
	Save.set_v(SAVE_HELP, true)
	Save.save()
	if _help_return == SCR_PAUSE:
		_pause()
	else:
		_new_attempt()


func _start_play() -> void:
	_hide_card()
	_scr = SCR_PLAY
	get_viewport().gui_release_focus()


func _pause() -> void:
	if _scr != SCR_PLAY and _scr != SCR_PAUSE:
		return
	_scr = SCR_PAUSE
	_stick_on = false
	_stick = Vector2.ZERO
	_show_card(Loc.t("cou_paused"), Loc.t("cou_paused_text"),
		[[Loc.t("cou_resume"), _resume], [Loc.t("cou_retry"), _new_attempt], [Loc.t("cou_howto"), _help_from_pause], [Loc.t("cou_to_menu"), _show_menu]])


func _help_from_pause() -> void:
	_help_return = SCR_PAUSE
	_show_help()


func _resume() -> void:
	_hide_card()
	_scr = SCR_PLAY
	get_viewport().gui_release_focus()


func _finish() -> void:
	_scr = SCR_RESULT
	var lv: Dictionary = _levels[_idx]
	var st: int = _sim.state
	var secs := int(ceil(float(_sim.tick) / float(Logic.TPS)))
	var par: int = int(lv.get("par", 60))
	var end := {}
	if st == Logic.WON:
		var stars := Logic.stars_for(true, _sim.peak, _sim.tick, par * Logic.TPS)
		var record := stars > _stars_of(str(lv["id"]))
		_save_result(str(lv["id"]), stars, secs)
		Sfx.play("good")
		var lines: Array = [Loc.t("cou_won_text") % secs, "- " + Loc.t("cou_star1")]
		if stars >= 2:
			lines.append("- " + Loc.t("cou_star2"))
		if stars >= 3:
			lines.append("- " + Loc.t("cou_star3") % par)
		var btns: Array = [[Loc.t("cou_to_menu"), _show_menu, "quiet"], [Loc.t("cou_retry"), _new_attempt, ""]]
		if _idx + 1 < _levels.size():
			btns.append([Loc.t("cou_next"), _next_level, "primary", "Next"])
		else:
			lines.append(Loc.t("cou_last"))
		end = {"won": true, "head": Loc.t("cou_won"), "stars": stars, "new_best": record, "stats": lines, "buttons": btns}
	else:
		Sfx.play("bad", 0.6)
		var key := "cou_caught" if st == Logic.CAUGHT else "cou_timeout"
		end = {"won": false, "head": Loc.t(key), "stats": [Loc.t(key + "_text")],
			"buttons": [[Loc.t("cou_to_menu"), _show_menu, "quiet"], [Loc.t("cou_retry"), _new_attempt, "primary"]]}
	_card.visible = false
	_set_hud_enabled(false)
	_drop_end()
	_end = MarginContainer.new()
	_end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(_end)
	for m: String in ["left", "right", "top", "bottom"]:
		_end.add_theme_constant_override("margin_" + m, 40 if m == "left" or m == "right" else UI.S5)
	_game.add_child(_end)
	Shell.finish(_end, end)
	_canvas.queue_redraw()


func _next_level() -> void:
	_idx = mini(_idx + 1, _levels.size() - 1)
	_new_attempt()


func _save_result(id: String, stars: int, secs: int) -> void:
	var sd: Dictionary = {}
	var td: Dictionary = {}
	var a: Variant = Save.get_v(SAVE_STARS, {})
	if a is Dictionary:
		sd = (a as Dictionary).duplicate()
	var b: Variant = Save.get_v(SAVE_TIME, {})
	if b is Dictionary:
		td = (b as Dictionary).duplicate()
	sd[id] = maxi(int(sd.get(id, 0)), stars)
	td[id] = mini(int(td.get(id, 9999)), secs)
	Save.set_v(SAVE_STARS, sd)
	Save.set_v(SAVE_TIME, td)
	Save.save()


# ---------------------------------------------------------------- input and the clock

func _process(delta: float) -> void:
	if _scr != SCR_PLAY or _sim == null:
		return
	_acc += minf(delta, 0.1)
	while _acc >= STEP and _scr == SCR_PLAY:
		_acc -= STEP
		var inp := _read_input()
		_sim.step(inp.x, inp.y, inp.z)
		for e: String in _sim.events:
			_on_event(e)
		if _sim.state != Logic.PLAY:
			_finish()
	_update_hud()
	_canvas.queue_redraw()


func _on_event(e: String) -> void:
	match e:
		"spot":
			Sfx.play("bad", 0.4)
		"throw":
			Sfx.play("click")


func _read_input() -> Vector3i:
	var dx := 0
	var dy := 0
	var mode := 1
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _stick.length() > 0.2:
		v = _stick
		mode = 0 if _stick.length() < 0.45 else (1 if _stick.length() < 0.85 else 2)
	elif Input.is_action_pressed("dash"):
		mode = 2
	if v.length() > 0.3:
		dx = 1 if v.x > 0.38 else (-1 if v.x < -0.38 else 0)
		dy = 1 if v.y > 0.38 else (-1 if v.y < -0.38 else 0)
	if _crouch:
		mode = 0
	return Vector3i(dx, dy, mode)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action("pause"):
		match _scr:
			SCR_PLAY:
				get_viewport().set_input_as_handled()
				_pause()
			SCR_PAUSE:
				get_viewport().set_input_as_handled()
				_resume()
			SCR_READY, SCR_RESULT:
				get_viewport().set_input_as_handled()
				_show_menu()
			SCR_HELP:
				get_viewport().set_input_as_handled()
				_close_help()
		return
	if _scr != SCR_PLAY:
		return
	# never Ctrl: with WASD, Ctrl+W closes the browser tab. Ctrl+C stays the browser's own copy key.
	var crouch_key: bool = event is InputEventKey and (event as InputEventKey).keycode == KEY_C and not (event as InputEventKey).ctrl_pressed
	var crouch_pad: bool = event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X
	if crouch_key or crouch_pad:
		get_viewport().set_input_as_handled()
		_toggle_crouch()
	elif event.is_action("stake"):
		get_viewport().set_input_as_handled()
		_throw_ahead()


func _toggle_crouch() -> void:
	if _scr != SCR_PLAY:
		return
	_crouch = not _crouch
	_update_hud()


func _throw_ahead() -> void:
	if _scr != SCR_PLAY or _sim == null:
		return
	var t: Vector2i = _sim.ahead_target(4)
	if t != _sim.player_tile():
		_try_throw(t)


func _try_throw(t: Vector2i) -> void:
	if _sim.throw_at(t.x, t.y):
		Sfx.play("click")
		_update_hud()


func _stick_center() -> Vector2:
	return Vector2(STICK_R + 24.0, _canvas.size.y - STICK_R - 24.0)


func _on_canvas_input(event: InputEvent) -> void:
	if _scr != SCR_PLAY:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.position.distance_to(_stick_center()) <= STICK_R * 1.7:
				_stick_on = true
				_update_stick(mb.position)
			else:
				var t := _tile_at(mb.position)
				if t.x >= 0:
					_try_throw(t)
		else:
			_stick_on = false
			_stick = Vector2.ZERO
	elif event is InputEventMouseMotion and _stick_on:
		_update_stick((event as InputEventMouseMotion).position)


func _update_stick(pos: Vector2) -> void:
	_stick = ((pos - _stick_center()) / STICK_R).limit_length(1.0)


func _tile_at(pos: Vector2) -> Vector2i:
	var r := _map_rect()
	if _sim == null or not r.has_point(pos):
		return Vector2i(-1, -1)
	var ts := r.size.x / float(_sim.w)
	return Vector2i(int((pos.x - r.position.x) / ts), int((pos.y - r.position.y) / ts))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		_pause()


func _update_hud() -> void:
	if _sim == null:
		return
	var secs_left := int(ceil(float(_sim.limit - _sim.tick) / float(Logic.TPS)))
	_time_l.text = Loc.t("cou_time") % [maxi(0, secs_left), _sim.limit / Logic.TPS]
	_peb_l.text = Loc.t("cou_pebbles") % _sim.pebbles
	_btn_crouch.text = Loc.t("cou_crouch_on") if _crouch else Loc.t("cou_crouch")
	if _scr == SCR_PLAY:
		_btn_throw.disabled = _sim.pebbles <= 0
	_bar.queue_redraw()


# ---------------------------------------------------------------- drawing

func _map_rect() -> Rect2:
	if _sim == null:
		return Rect2()
	var avail := Vector2(maxf(100.0, _canvas.size.x - SIDE), _canvas.size.y)
	var ts := minf(avail.x / float(_sim.w), avail.y / float(_sim.h))
	var sz := Vector2(_sim.w, _sim.h) * ts
	return Rect2(((avail - sz) * 0.5).floor(), sz)


func _draw_bar() -> void:
	var s := _bar.size
	_bar.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.55))
	var f := 0.0 if _sim == null else float(_sim.susp) / float(Logic.MAX_SUSP)
	var col := Color("e0b020").lerp(Color("c0301f"), clampf(f * 1.4 - 0.2, 0.0, 1.0))
	_bar.draw_rect(Rect2(2, 2, (s.x - 4) * f, s.y - 4), col)
	_bar.draw_rect(Rect2(Vector2.ZERO, s), UI.PAPER, false, 2.0)


func _draw_canvas() -> void:
	var size_v := _canvas.size
	if _sim == null:
		return
	var pal: Dictionary = PALETTES[clampi(int((_levels[_idx] as Dictionary)["setting"]) - 1, 0, 2)]
	_canvas.draw_rect(Rect2(Vector2.ZERO, size_v), pal["bg"])
	_canvas.draw_rect(Rect2(size_v.x - SIDE - 4.0, 0, SIDE + 4.0, size_v.y), Color(0.06, 0.06, 0.08, 0.92))
	var r := _map_rect()
	var ts := r.size.x / float(_sim.w)
	var o := r.position
	var font := _canvas.get_theme_default_font()
	for y in _sim.h:
		for x in _sim.w:
			_draw_tile(pal, o + Vector2(x, y) * ts, ts, _sim.cell(x, y), x + y * 3, int((_levels[_idx] as Dictionary)["setting"]))
	# start and goal
	var sp: Vector2 = o + (Vector2(_sim.start) + Vector2(0.5, 0.5)) * ts
	_canvas.draw_arc(sp, ts * 0.38, 0, TAU, 20, Color(1, 1, 1, 0.6), 2.0)
	var gp: Vector2 = o + Vector2(_sim.goal) * ts
	_canvas.draw_rect(Rect2(gp + Vector2(0.1, 0.1) * ts, Vector2(0.8, 0.8) * ts), Color(1, 1, 1, 0.18))
	_canvas.draw_line(gp + Vector2(0.3, 0.88) * ts, gp + Vector2(0.3, 0.12) * ts, Color("2a1a0a"), maxf(2.0, ts * 0.07))
	_canvas.draw_colored_polygon(PackedVector2Array([gp + Vector2(0.3, 0.12) * ts, gp + Vector2(0.82, 0.3) * ts, gp + Vector2(0.3, 0.48) * ts]), Color("c0301f"))
	# vision cones
	for g: Dictionary in _sim.guards:
		var pts: PackedVector2Array = _sim.cone(g)
		var col := CONE_HOT if int(g["st"]) == Logic.G_WATCH else CONE
		for i in range(1, pts.size() - 1):
			_canvas.draw_colored_polygon(PackedVector2Array([o + pts[0] * ts, o + pts[i] * ts, o + pts[i + 1] * ts]), col)
	# noise rings
	for n: Dictionary in _sim.noises:
		var a := float(n["age"]) / 12.0
		var c: Vector2 = o + Vector2(float(n["x"]), float(n["y"])) / float(Logic.U) * ts
		var rr := float(n["r"]) / float(Logic.U) * ts * (0.25 + 0.75 * a)
		_canvas.draw_arc(c, rr, 0, TAU, 28, Color(1, 1, 1, 0.5 * (1.0 - a)), 2.0)
	# guards
	for g: Dictionary in _sim.guards:
		var c: Vector2 = o + Vector2(float(g["x"]), float(g["y"])) / float(Logic.U) * ts
		var ang := deg_to_rad(float(g["ang"]))
		_canvas.draw_circle(c, ts * 0.32, Color("8e2417"))
		_canvas.draw_arc(c, ts * 0.32, 0, TAU, 20, Color("1a0a08"), 2.0)
		_canvas.draw_line(c, c + Vector2(cos(ang), sin(ang)) * ts * 0.5, Color("f5e9c8"), 3.0)
		var mark := ""
		if int(g["st"]) == Logic.G_WATCH:
			mark = "!"
		elif int(g["st"]) == Logic.G_INVEST or int(g["st"]) == Logic.G_LOOK:
			mark = "?"
		if mark != "":
			_canvas.draw_string(font, c + Vector2(-ts * 0.12, -ts * 0.42), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, int(ts * 0.6), Color("fff3b0"))
	# the courier
	var pc: Vector2 = o + Vector2(float(_sim.px), float(_sim.py)) / float(Logic.U) * ts
	var hidden: bool = _sim.in_grass()
	var rad := ts * (0.2 if _sim.mode == 0 else 0.28)
	var body := Color("f2e6c8", 0.6 if hidden else 1.0)
	_canvas.draw_circle(pc, rad, body)
	_canvas.draw_arc(pc, rad, 0, TAU, 20, Color("0f0f10"), 2.0)
	_canvas.draw_circle(pc + Vector2(float(_sim.fdx), float(_sim.fdy)).normalized() * rad * 0.5, rad * 0.3, Color("c0301f"))
	# touch stick
	var sc := _stick_center()
	_canvas.draw_arc(sc, STICK_R, 0, TAU, 32, Color(1, 1, 1, 0.35), 3.0)
	_canvas.draw_circle(sc + _stick * STICK_R * 0.8, STICK_R * 0.35, Color(1, 1, 1, 0.3))


func _draw_tile(pal: Dictionary, p: Vector2, ts: float, kind: int, seed_i: int, setting: int) -> void:
	_canvas.draw_rect(Rect2(p, Vector2(ts, ts)), pal["ground"])
	match kind:
		1:
			if setting == 2:  # tree
				_canvas.draw_circle(p + Vector2(ts, ts) * 0.5, ts * 0.46, pal["wall"])
				_canvas.draw_circle(p + Vector2(ts, ts) * 0.42, ts * 0.3, pal["top"])
			elif setting == 3:  # house
				_canvas.draw_rect(Rect2(p + Vector2(1, 1), Vector2(ts - 2, ts - 2)), pal["wall"])
				_canvas.draw_rect(Rect2(p + Vector2(1, 1), Vector2(ts - 2, ts * 0.4)), pal["top"])
			else:  # rock
				_canvas.draw_rect(Rect2(p + Vector2(1, 1), Vector2(ts - 2, ts - 2)), pal["wall"])
				_canvas.draw_rect(Rect2(p + Vector2(ts * 0.15, ts * 0.12), Vector2(ts * 0.6, ts * 0.3)), pal["top"])
		2:
			_canvas.draw_rect(Rect2(p + Vector2(1, 1), Vector2(ts - 2, ts - 2)), pal["grass"])
			for k in 4:
				var bx := p.x + ts * (0.18 + 0.2 * k + 0.04 * ((seed_i + k) % 3))
				_canvas.draw_line(Vector2(bx, p.y + ts * 0.9), Vector2(bx + ts * 0.06, p.y + ts * (0.25 + 0.1 * ((seed_i + k) % 3))), pal["blade"], 2.0)
		3:
			_canvas.draw_rect(Rect2(p, Vector2(ts, ts)), pal["water"])
			var wl: Color = Color(1, 1, 1, 0.22)
			_canvas.draw_line(p + Vector2(ts * 0.15, ts * 0.35), p + Vector2(ts * 0.5, ts * 0.3), wl, 2.0)
			_canvas.draw_line(p + Vector2(ts * 0.4, ts * 0.7), p + Vector2(ts * 0.85, ts * 0.65), wl, 2.0)


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return _scr != SCR_PLAY
