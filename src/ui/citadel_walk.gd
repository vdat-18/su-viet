extends Control
## "Dao Hoang thanh" (Citadel walk): a light top-down walk. Tap a cell (or arrows / WASD / swipe) to move around a small
## 14 x 9 map of the Thang Long citadel (an approximate illustration, not an archaeological plan), meet six fictional
## villagers, finish their small quests and collect six "history pieces" for the "Thang Long file".
## The map is ONE Control drawn in _draw (no node per cell). Nothing runs while the player stands still: a Timer runs
## only while the walker moves along a BFS path.
## Logic: src/core/citadel_logic.gd. Data: src/data/citadel_walk.json (AI draft, needs a teacher's review).
## Save keys: cwk_state (quest state), cwk_stars {"n": 0-3, "e": 0-3}, cwk_best {"n": fewest steps, "e": ...}, cwk_easy (bool).
## Args: back (scene to return to, default "explore"), easy (bool).

const CW := preload("res://src/core/citadel_logic.gd")
const STEP_TIME := 0.13

const C_FLOOR := Color("e3d3a8")
const C_GRASS := Color("8db85a")
const C_MARKET := Color("e8c98a")
const C_WALL := Color("6b4a2e")
const C_HALL := Color("a8402c")
const C_WATER := Color("5aa0d8")
const C_GATE := Color("d9b26a")
const C_INK := Color("2b1a0c")
const C_GOLD := Color("d9a12b")


## The drawn, tappable map. Emits tapped(cell) and moved(dx, dy).
class Board extends Control:
	signal tapped(cell: Vector2i)
	signal moved(dx: int, dy: int)
	var s: Dictionary = {}
	var easy := false
	var hint: Array[Vector2i] = []
	var target := Vector2i(-1, -1)
	var _press := Vector2.ZERO
	var _pressing := false

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(280, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_STOP

	func cell_size() -> float:
		return minf(size.x / CW.W, size.y / CW.H)

	func origin() -> Vector2:
		var cs := cell_size()
		return Vector2((size.x - cs * CW.W) * 0.5, (size.y - cs * CW.H) * 0.5)

	func cell_at(p: Vector2) -> Vector2i:
		var cs := cell_size()
		if cs <= 0.0:
			return Vector2i(-1, -1)
		var q := (p - origin()) / cs
		var c := Vector2i(floori(q.x), floori(q.y))
		return c if CW.in_map(c.x, c.y) else Vector2i(-1, -1)

	func center_of(c: Vector2i) -> Vector2:
		var cs := cell_size()
		return origin() + Vector2((c.x + 0.5) * cs, (c.y + 0.5) * cs)

	func _gui_input(e: InputEvent) -> void:
		if s.is_empty():
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_press = e.position
				_pressing = true
			elif _pressing:
				_pressing = false
				var d: Vector2 = e.position - _press
				if d.length() >= 36.0:
					if absf(d.x) > absf(d.y):
						moved.emit(1 if d.x > 0 else -1, 0)
					else:
						moved.emit(0, 1 if d.y > 0 else -1)
				else:
					var c := cell_at(e.position)
					if c.x >= 0:
						tapped.emit(c)
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			var dx := 0
			var dy := 0
			if e.is_action("ui_left") or e.keycode == KEY_A:
				dx = -1
			elif e.is_action("ui_right") or e.keycode == KEY_D:
				dx = 1
			elif e.is_action("ui_up") or e.keycode == KEY_W:
				dy = -1
			elif e.is_action("ui_down") or e.keycode == KEY_S:
				dy = 1
			else:
				return
			moved.emit(dx, dy)
			accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _label(font: Font, text: String, c: Vector2, fsz: int, col: Color) -> void:
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		draw_string(font, Vector2(c.x - tw.x * 0.5, c.y + fsz * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)

	func _draw() -> void:
		if s.is_empty():
			return
		var cs := cell_size()
		var o := origin()
		var font := get_theme_default_font()
		var fsz := clampi(int(cs * 0.36), 10, 17)
		for y in CW.H:
			for x in CW.W:
				_draw_tile(CW.terrain(x, y), Rect2(o.x + x * cs, o.y + y * cs, cs, cs), cs)
		# landmark labels (bilingual strings)
		_label(font, Loc.t("cwk_lm_hall"), center_of(Vector2i(6, 0)) + Vector2(cs * 0.5, 0), fsz, Color.WHITE)
		_label(font, Loc.t("cwk_lm_gate"), center_of(Vector2i(6, 8)) + Vector2(cs * 0.5, 0), fsz, C_INK)
		_label(font, Loc.t("cwk_lm_market"), center_of(Vector2i(1, 7)) + Vector2(cs * 0.5, 0), fsz, C_INK)
		_label(font, Loc.t("cwk_lm_market"), center_of(Vector2i(11, 7)) + Vector2(cs * 0.5, 0), fsz, C_INK)
		# hint trail
		if hint.size() > 0:
			for c in hint:
				draw_circle(center_of(c), maxf(2.5, cs * 0.1), Color(0.85, 0.2, 0.15, 0.8))
		if target.x >= 0:
			draw_arc(center_of(target), cs * 0.32, 0.0, TAU, 20, Color(0.85, 0.2, 0.15), 2.5)
		# items
		for it: Dictionary in CW.items():
			if CW.item_visible(s, str(it["id"])):
				var c := center_of(Vector2i(int(it["x"]), int(it["y"])))
				var r := cs * 0.26
				var poly := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
				draw_colored_polygon(poly, C_GOLD)
				poly.append(poly[0])
				draw_polyline(poly, C_INK, 2.0)
		# villagers
		for n: Dictionary in CW.npcs():
			_draw_npc(n, cs, font, fsz)
		# player
		var pc := center_of(CW.pos(s))
		draw_circle(pc + Vector2(0, cs * 0.12), cs * 0.3, Color("1f4f8f"))
		draw_arc(pc + Vector2(0, cs * 0.12), cs * 0.3, 0.0, TAU, 20, Color.WHITE, 2.5)
		draw_circle(pc + Vector2(0, -cs * 0.22), cs * 0.17, Color("f2c9a0"))
		draw_rect(Rect2(pc.x - cs * 0.2, pc.y - cs * 0.42, cs * 0.4, cs * 0.1), C_GOLD)
		if has_focus():
			draw_rect(Rect2(o, Vector2(cs * CW.W, cs * CW.H)), C_GOLD, false, 3.0)

	func _draw_tile(t: String, r: Rect2, cs: float) -> void:
		match t:
			"#":
				draw_rect(r, C_WALL)
				draw_line(r.position + Vector2(0, cs * 0.5), r.position + Vector2(cs, cs * 0.5), Color(0, 0, 0, 0.25), 1.0)
			"D":
				draw_rect(r, C_HALL)
				draw_rect(Rect2(r.position.x, r.position.y + cs * 0.7, cs, cs * 0.3), Color(0.35, 0.12, 0.08))
				draw_line(r.position + Vector2(0, cs * 0.35), r.position + Vector2(cs, cs * 0.35), Color(1, 0.8, 0.5, 0.5), 2.0)
			"~":
				draw_rect(r, C_WATER)
				draw_line(r.position + Vector2(cs * 0.2, cs * 0.45), r.position + Vector2(cs * 0.8, cs * 0.45), Color(1, 1, 1, 0.8), 2.0)
				draw_line(r.position + Vector2(cs * 0.3, cs * 0.7), r.position + Vector2(cs * 0.7, cs * 0.7), Color(1, 1, 1, 0.6), 2.0)
			"T":
				draw_rect(r, C_GRASS)
				draw_rect(Rect2(r.position.x + cs * 0.44, r.position.y + cs * 0.6, cs * 0.12, cs * 0.3), Color("5a3b1e"))
				draw_circle(r.position + Vector2(cs * 0.5, cs * 0.4), cs * 0.3, Color("2f6b2a"))
			"b":
				draw_rect(r, C_FLOOR)
				draw_rect(Rect2(r.position.x + cs * 0.3, r.position.y + cs * 0.12, cs * 0.4, cs * 0.6), Color("8a8f94"))
				draw_rect(Rect2(r.position.x + cs * 0.2, r.position.y + cs * 0.72, cs * 0.6, cs * 0.16), Color("5f6368"))
			"g":
				draw_rect(r, C_GRASS)
				draw_circle(r.position + Vector2(cs * 0.3, cs * 0.65), cs * 0.05, Color("e8b4c8"))
			"m":
				draw_rect(r, C_MARKET)
				draw_rect(Rect2(r.position.x + cs * 0.1, r.position.y + cs * 0.1, cs * 0.8, cs * 0.14), Color("c24b3a"))
			"G":
				draw_rect(r, C_GATE)
				draw_rect(Rect2(r.position.x, r.position.y, cs * 0.12, cs), Color("b0301f"))
				draw_rect(Rect2(r.position.x + cs * 0.88, r.position.y, cs * 0.12, cs), Color("b0301f"))
			_:
				draw_rect(r, C_FLOOR)
				draw_rect(r, Color(0.5, 0.4, 0.25, 0.12), false, 1.0)

	func _draw_npc(n: Dictionary, cs: float, font: Font, fsz: int) -> void:
		var id := str(n["id"])
		var c := center_of(Vector2i(int(n["x"]), int(n["y"])))
		var col := Color(str(n["color"]))
		draw_circle(c + Vector2(0, cs * 0.12), cs * 0.3, col)
		draw_arc(c + Vector2(0, cs * 0.12), cs * 0.3, 0.0, TAU, 20, C_INK, 2.0)
		draw_circle(c + Vector2(0, -cs * 0.22), cs * 0.17, Color("f2c9a0"))
		if int(s["q"][id]) == 2:
			# done: a white check mark (not only colour)
			draw_polyline(PackedVector2Array([c + Vector2(-cs * 0.14, cs * 0.12), c + Vector2(-cs * 0.03, cs * 0.24), c + Vector2(cs * 0.16, -cs * 0.02)]), Color.WHITE, 3.0)
		elif easy and CW.has_mark(s, id):
			var tip := c + Vector2(0, -cs * 0.62)
			draw_circle(tip, cs * 0.2, Color("d62f1f"))
			_label(font, "!", tip, maxi(fsz, 12), Color.WHITE)


var args: Dictionary = {}
var s: Dictionary = {}
var easy := false
var _body: VBoxContainer
var _board: Board
var _timer: Timer
var _hud: Label
var _msg: Label
var _walk: Array[Vector2i] = []
var _walk_talk := ""
var _hint_on := false
var _quizzes: Array = []


func _ready() -> void:
	Sfx.music("story")
	_quizzes = Data.quiz
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("cwk_easy", false))
	var content := UI.page(self, Loc.t("cwk_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	_timer = Timer.new()
	_timer.wait_time = STEP_TIME
	_timer.one_shot = false
	_timer.autostart = false
	_timer.timeout.connect(_walk_tick)
	add_child(_timer)
	s = CW.sanitize(Save.get_v("cwk_state", null))
	_show_home()


func _clear() -> void:
	_timer.stop()
	_walk.clear()
	_board = null
	_hud = null
	_msg = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll_column() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _save_state() -> void:
	Save.set_v("cwk_state", s.duplicate(true))


func _in_progress() -> bool:
	return not CW.finished(s) and (CW.pieces(s) > 0 or int(s["steps"]) > 0 or _any_active())


func _any_active() -> bool:
	for id: String in s["q"]:
		if int(s["q"][id]) > 0:
			return true
	return false


func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


## True when every button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	var vb := _scroll_column()
	vb.add_child(UI.label(Loc.t("cwk_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("cwk_intro2"), 20, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("cwk_mode"), 22, UI.INDIGO))
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 10)
	vb.add_child(mrow)
	for m in [true, false]:
		var mode_easy: bool = m
		var sel := easy == mode_easy
		var mb := UI.button(("[x] " if sel else "[ ] ") + Loc.t("cwk_mode_easy" if mode_easy else "cwk_mode_normal"), func(): _set_mode(mode_easy), Vector2(0, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mb.modulate = Color(1.0, 0.88, 0.45) if sel else Color.WHITE
		mrow.add_child(mb)
	var key := "e" if easy else "n"
	var st := int(_map("cwk_stars").get(key, 0))
	var best := int(_map("cwk_best").get(key, 0))
	if st > 0:
		vb.add_child(UI.label(Loc.t("cwk_best_line") % [st, best], 20, UI.INDIGO))
	var first: Button = null
	if _in_progress():
		vb.add_child(UI.label(Loc.t("cwk_progress") % [CW.pieces(s), CW.npcs().size()], 20, UI.INDIGO))
		first = UI.primary(UI.button(Loc.t("cwk_continue"), _play, Vector2(0, 60)))
		vb.add_child(first)
		vb.add_child(UI.button(Loc.t("cwk_restart"), _new_game, Vector2(0, 60)))
	else:
		first = UI.primary(UI.button(Loc.t("cwk_start"), _new_game, Vector2(0, 60)))
		vb.add_child(first)
	vb.add_child(UI.label(Loc.t("cwk_note_fiction"), 17, Color(UI.INK, 0.8)))
	vb.add_child(UI.label(Loc.t("cwk_note_map"), 17, Color(UI.INK, 0.8)))
	vb.add_child(UI.label(Loc.t("cwk_draft"), 16, Color(UI.INK, 0.7)))
	first.grab_focus()


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("cwk_easy", easy)
	_show_home()


func _new_game() -> void:
	s = CW.new_state()
	_save_state()
	_play()


# ---- play ----------------------------------------------------------------------------------------

func _play() -> void:
	_clear()
	_hint_on = false
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_body.add_child(top)
	_hud = UI.label("", 20, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	top.add_child(_hud)
	_msg = UI.label("", 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	_msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg.clip_text = true
	top.add_child(_msg)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	_board = Board.new()
	_board.easy = easy
	_board.s = s
	_board.tapped.connect(tap)
	_board.moved.connect(move_dir)
	row.add_child(_board)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(170, 0)
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	side.add_child(UI.button(Loc.t("cwk_file"), _show_file, Vector2(0, 56)))
	if not easy:
		side.add_child(UI.button(Loc.t("cwk_hint"), show_hint, Vector2(0, 56)))
	side.add_child(UI.button(Loc.t("cwk_exit"), _show_home, Vector2(0, 56)))
	_say(Loc.t("cwk_say_start"))
	_refresh()
	_board.grab_focus()


func _say(t: String) -> void:
	if _msg:
		_msg.text = t


func _refresh() -> void:
	if _board == null:
		return
	_hud.text = Loc.t("cwk_hud") % [CW.pieces(s), CW.npcs().size(), int(s["steps"])]
	_board.hint.clear()
	if easy or _hint_on:
		var g := CW.next_goal(s)
		if str(g["kind"]) != "":
			_board.hint = CW.goal_path(s, g)
	_board.queue_redraw()


func show_hint() -> void:
	if _board == null:
		return
	_hint_on = true
	s["hints"] = int(s["hints"]) + 1
	var g := CW.next_goal(s)
	if str(g["kind"]) == "npc":
		_say(Loc.t("cwk_hint_npc") % Loc.pick(CW.npc(str(g["id"]))["role"]))
	elif str(g["kind"]) == "item":
		_say(Loc.t("cwk_hint_item") % Loc.pick(CW.item(str(g["id"]))))
	_refresh()


## Tap on a map cell: walk there (and talk when it is a villager).
func tap(cell: Vector2i) -> bool:
	if _board == null:
		return false
	_stop_walk()
	var plan := CW.plan_tap(s, cell)
	if not bool(plan["ok"]):
		Sfx.play("bad")
		_say(Loc.t("cwk_cant"))
		return false
	_hint_on = false
	_walk.assign(plan["path"])
	_walk_talk = str(plan["talk"])
	_board.target = cell if CW.npc_at(cell.x, cell.y) == "" else Vector2i(-1, -1)
	if _walk.is_empty():
		_arrived()
	else:
		_timer.start()
	_refresh()
	return true


func move_dir(dx: int, dy: int) -> void:
	if _board == null:
		return
	_stop_walk()
	_hint_on = false
	var r := CW.try_move(s, dx, dy)
	_after_events(r["ev"])
	if str(r["talk"]) != "":
		_talk(str(r["talk"]))
		return
	if not bool(r["moved"]):
		Sfx.play("bad")
	_save_state()
	_refresh()


func _stop_walk() -> void:
	_timer.stop()
	_walk.clear()
	_walk_talk = ""
	if _board:
		_board.target = Vector2i(-1, -1)


func _walk_tick() -> void:
	if _walk.is_empty() or _board == null:
		_timer.stop()
		return
	var c: Vector2i = _walk.pop_front()
	var ev := CW.step_to(s, c)
	if ev.has("bad"):
		_stop_walk()
		return
	_after_events(ev)
	_refresh()
	if _walk.is_empty():
		_timer.stop()
		_arrived()


func _arrived() -> void:
	var id := _walk_talk
	_walk_talk = ""
	if _board:
		_board.target = Vector2i(-1, -1)
	_save_state()
	if id != "":
		_talk(id)
	else:
		_refresh()


func _after_events(ev: Array) -> void:
	for e: String in ev:
		if e.begins_with("pick:"):
			Sfx.play("stake")
			_say(Loc.t("cwk_picked") % Loc.pick(CW.item(e.substr(5))))


# ---- talking -------------------------------------------------------------------------------------

func _talk(id: String) -> void:
	var res := CW.talk(s, id)
	_save_state()
	_show_dialog(id, res)


func _show_dialog(id: String, res: Dictionary, wrong: Array = [], note: String = "") -> void:
	_clear()
	var n := CW.npc(id)
	var vb := _scroll_column()
	vb.add_child(UI.label(Loc.pick(n["role"]) + " " + Loc.t("cwk_fiction_tag"), 28, UI.RED))
	var kind := str(res["kind"])
	var piece_shown := false
	var close_text := Loc.t("cwk_ok")
	match kind:
		"offer":
			vb.add_child(UI.label(Loc.pick(n["hello"]), 24, UI.INK))
			vb.add_child(UI.label(Loc.t("cwk_look_for") % _item_names(CW.needs_items(id)), 20, UI.INDIGO))
		"need":
			vb.add_child(UI.label(Loc.pick(n["need"]), 24, UI.INK))
			vb.add_child(UI.label(Loc.t("cwk_still_need") % _item_names(res["missing"]), 20, UI.INDIGO))
		"deliver":
			vb.add_child(UI.label(Loc.pick(n["thanks"]), 24, UI.GREEN))
			piece_shown = true
		"done":
			vb.add_child(UI.label(Loc.t("cwk_already"), 22, UI.INK))
			piece_shown = true
		"quiz":
			if int(s["q"][id]) == 2:
				vb.add_child(UI.label(Loc.pick(n["thanks"]), 24, UI.GREEN))
				piece_shown = true
			else:
				vb.add_child(UI.label(Loc.pick(n["hello"]), 22, Color(UI.INK, 0.9)))
				_quiz_choices(vb, id, wrong, note)
				close_text = Loc.t("cwk_leave")
	if piece_shown:
		_piece_panel(vb, id)
		var q := CW.quiz_of(id, _quizzes)
		if kind == "quiz" and not q.is_empty() and q.has("explain"):
			vb.add_child(UI.label(Loc.pick(q["explain"]), 20, Color(UI.INK, 0.85)))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var b := UI.primary(UI.button(close_text, _after_dialog, Vector2(0, 56)))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(b)
	if piece_shown and kind != "done":
		Sfx.play("win")
	if b.get_parent():
		b.grab_focus()


func _item_names(ids: Array) -> String:
	var names: Array[String] = []
	for i in ids:
		names.append(Loc.pick(CW.item(str(i))))
	return ", ".join(names)


func _quiz_choices(vb: VBoxContainer, id: String, wrong: Array, note: String) -> void:
	var q := CW.quiz_of(id, _quizzes)
	if q.is_empty():
		vb.add_child(UI.label(Loc.t("cwk_no_quiz"), 20, UI.RED))
		return
	vb.add_child(UI.label(Loc.pick(q["q"]), 26, UI.INK))
	if note != "":
		vb.add_child(UI.label(note, 20, UI.RED))
	var choices: Array = q["choices"]
	for i in choices.size():
		var idx := i
		var bad := wrong.has(i)
		var btn := UI.button(("X  " if bad else "") + Loc.pick(choices[i]), func(): _pick(id, idx, wrong), Vector2(0, 56))
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.disabled = bad
		vb.add_child(btn)


func _pick(id: String, idx: int, wrong: Array) -> void:
	var q := CW.quiz_of(id, _quizzes)
	if CW.answer(s, id, idx, q):
		_save_state()
		_show_dialog(id, {"kind": "quiz"})
	else:
		Sfx.play("bad")
		var w := wrong.duplicate()
		w.append(idx)
		_save_state()
		_show_dialog(id, {"kind": "quiz"}, w, Loc.t("cwk_try_again"))


func _piece_panel(vb: VBoxContainer, id: String) -> void:
	var p: Dictionary = CW.npc(id)["piece"]
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(UI.label(Loc.t("cwk_new_piece"), 22, UI.RED))
	box.add_child(UI.label("[%s] %s" % [Loc.t("cwk_kind_" + str(p["kind"])), Loc.pick(p)], 22, UI.INK))
	vb.add_child(UI.panel(box))


func _after_dialog() -> void:
	if CW.finished(s):
		_finish()
	else:
		_play()


# ---- file, result --------------------------------------------------------------------------------

func _show_file() -> void:
	_clear()
	var vb := _scroll_column()
	vb.add_child(UI.label(Loc.t("cwk_file_title") + "  " + (Loc.t("cwk_hud") % [CW.pieces(s), CW.npcs().size(), int(s["steps"])]), 24, UI.RED))
	for n: Dictionary in CW.npcs():
		var id := str(n["id"])
		var box := VBoxContainer.new()
		if int(s["q"][id]) == 2:
			var p: Dictionary = n["piece"]
			box.add_child(UI.label("[%s] %s" % [Loc.t("cwk_kind_" + str(p["kind"])), Loc.pick(p)], 21, UI.INK))
		else:
			box.add_child(UI.label(Loc.t("cwk_locked") % Loc.pick(n["role"]), 21, Color(UI.INK, 0.65)))
		vb.add_child(UI.panel(box))
	vb.add_child(UI.label(Loc.t("cwk_draft"), 15, Color(UI.INK, 0.65)))
	var b := UI.button(Loc.t("cwk_back_map"), _play, Vector2(0, 56))
	_body.add_child(b)
	b.grab_focus()


func _finish() -> void:
	var key := "e" if easy else "n"
	var st := CW.stars(s)
	var stars := _map("cwk_stars").duplicate()
	var best := _map("cwk_best").duplicate()
	if int(stars.get(key, 0)) < st:
		stars[key] = st
	var steps := int(s["steps"])
	if not best.has(key) or steps < int(best[key]):
		best[key] = steps
	Save.set_v("cwk_stars", stars)
	Save.set_v("cwk_best", best)
	_save_state()
	Sfx.play("win")
	_show_result()


func _show_result() -> void:
	_clear()
	var vb := _scroll_column()
	vb.add_child(UI.label(Loc.t("cwk_win"), 32, UI.GREEN))
	var star_row := UI.stars(CW.stars(s), 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	vb.add_child(UI.label(Loc.t("cwk_stats") % [int(s["steps"]), int(s["wrong"])], 22, UI.INDIGO))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("cwk_learned"), 24, UI.RED))
	for f: Dictionary in CW.data().get("learned", []):
		learn.add_child(UI.label(Loc.pick(f), 21, UI.INK))
	learn.add_child(UI.label(Loc.t("cwk_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("cwk_again"), _new_game, Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	var fb := UI.button(Loc.t("cwk_file"), _show_file, Vector2(0, 56))
	fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(fb)
	var ex := UI.button(Loc.t("cwk_exit"), _show_home, Vector2(0, 56))
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ex)
	again.grab_focus()
