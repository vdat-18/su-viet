extends Control
## "Tro choi dan gian" (folk games): O an quan against an AI, on one screen for two players, or a step-by-step lesson.
## Logic: src/core/oan_quan_logic.gd. Strings: src/data/ui/folk_games.json (prefix oq_).
## Screens: home (modes, level, assist, stats) -> how to play -> game. Sowing is animated; "Skip" finishes it.
## Keys: Left/Right move over your squares, Enter picks a square; then Left/Right = sow to that side
## (Enter again cancels). Mouse/touch: tap a square, then one of the two big side buttons.
## Save: oq_games (int), oq_wins {easy|medium|hard: n}, oq_streak / oq_best_streak {level: n}, oq_assist (bool),
## oq_seen_help (bool), oq_local_games (int).
## Args: back (scene to return to, default "menu"), mode ("ai"|"local"|"lesson"), level (0..2), fast (tests: no delays).

const OQ := preload("res://src/core/oan_quan_logic.gd")
const Shell := preload("res://src/ui/game_shell.gd")

const LEVEL_KEYS: Array[String] = ["easy", "medium", "hard"]
const C_BOARD := Color("c9a66b")
const C_SQUARE := Color("e6cf9a")
const C_BIG := Color("d8b878")
const C_DAN := Color("f4efe2")
const C_QUAN := Color("b8321f")
const C_HINT := Color("d9a12b")

## Step-by-step lessons. cells/quans: 12-cell positions (player 0 = you, cells 1..5 at the bottom).
## hint = [cell, dir] (null: any move); expect = what the move shows (checked by the tests).
const LESSONS: Array = [
	{"cells": [0, 5, 5, 5, 5, 5, 0, 5, 5, 5, 5, 5], "quans": [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0],
		"hint": null, "expect": "any", "t": "oq_les1", "d": "oq_les1_done"},
	{"cells": [0, 2, 2, 0, 1, 0, 0, 5, 5, 5, 5, 5], "quans": [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0],
		"hint": [1, 1], "expect": "continue", "t": "oq_les2", "d": "oq_les2_done"},
	{"cells": [0, 1, 0, 0, 0, 3, 0, 5, 5, 5, 5, 5], "quans": [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0],
		"hint": [1, 1], "expect": "lose", "t": "oq_les3", "d": "oq_les3_done"},
	{"cells": [0, 1, 0, 0, 4, 1, 0, 2, 2, 2, 2, 2], "quans": [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0],
		"hint": [1, 1], "expect": "capture", "t": "oq_les4", "d": "oq_les4_done"},
	{"cells": [0, 0, 0, 1, 0, 2, 0, 3, 3, 3, 3, 3], "quans": [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0],
		"hint": [3, -1], "expect": "quan", "t": "oq_les5", "d": "oq_les5_done"},
]


## The drawn board. Emits cell_chosen(i) for a tap / Enter on one of the current player's squares.
class Board extends Control:
	signal cell_chosen(i: int)
	signal key_action(a: String)
	var st: Dictionary = {}
	var movable: Array = []      # cells the current player may pick up
	var hinted: Array = []       # assist / lesson highlight
	var selected := -1
	var cursor := 1
	var flash := -1              # last captured cell
	var human_side := 0          # which side is drawn at the bottom for hit tests (always player 0 at the bottom)

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(460, 190)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	## Rect of a cell. Columns 0..6; bottom row = cells 1..5 left to right, top row = cells 11..7 left to right.
	func rect_of(i: int) -> Rect2:
		var cw := size.x / 7.0
		var ch := size.y / 2.0
		if i == 0:
			return Rect2(0, 0, cw, size.y)
		if i == 6:
			return Rect2(cw * 6.0, 0, cw, size.y)
		if i >= 1 and i <= 5:
			return Rect2(cw * i, ch, cw, ch)
		return Rect2(cw * (12 - i), 0, cw, ch)

	func cell_at(p: Vector2) -> int:
		for i in 12:
			if rect_of(i).has_point(p):
				return i
		return -1

	func _gui_input(e: InputEvent) -> void:
		if st.is_empty():
			return
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var i := cell_at(e.position)
			if i >= 0:
				cursor = i if not OQ.is_big(i) else cursor
				queue_redraw()
				cell_chosen.emit(i)
				accept_event()
		elif e is InputEventKey and e.pressed and not e.echo:
			if e.is_action("ui_left"):
				key_action.emit("left")
				accept_event()
			elif e.is_action("ui_right"):
				key_action.emit("right")
				accept_event()
			elif e.is_action("ui_accept"):
				key_action.emit("accept")
				accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT or what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _stones(r: Rect2, n: int, col: Color, outline: Color) -> void:
		var shown := mini(n, 15)
		var rad := clampf(minf(r.size.x, r.size.y) * 0.075, 3.0, 9.0)
		var cols := 5
		var cx := r.position.x + r.size.x * 0.5
		var cy := r.position.y + r.size.y * 0.52
		for k in shown:
			var gx := k % cols
			var gy := k / cols
			var rows := int(ceil(float(shown) / cols))
			var off := Vector2((gx - (mini(cols, shown) - 1) * 0.5) * rad * 2.5, (gy - (rows - 1) * 0.5) * rad * 2.5)
			draw_circle(Vector2(cx, cy) + off, rad, col)
			draw_arc(Vector2(cx, cy) + off, rad, 0.0, TAU, 12, outline, 1.0)

	func _draw() -> void:
		if st.is_empty():
			return
		draw_rect(Rect2(Vector2.ZERO, size), C_BOARD)
		var font := ThemeDB.fallback_font
		for i in 12:
			var r := rect_of(i).grow(-3.0)
			var big := OQ.is_big(i)
			var col := C_BIG if big else C_SQUARE
			if i == flash:
				col = Color("f0b0a0")
			draw_rect(r, col)
			draw_rect(r, Color(0.25, 0.15, 0.05, 0.6), false, 2.0)
			var n := int(st["c"][i])
			var qn := int(st["q"][i])
			if qn > 0:
				var qr := Rect2(r.position + r.size * Vector2(0.3, 0.12), r.size * Vector2(0.4, 0.3)) if big else r
				draw_circle(qr.get_center(), minf(qr.size.x, qr.size.y) * 0.5, C_QUAN)
				draw_arc(qr.get_center(), minf(qr.size.x, qr.size.y) * 0.5, 0.0, TAU, 20, Color.BLACK, 2.0)
			if n > 0:
				var area := r
				if big:
					area = Rect2(r.position + Vector2(0, r.size.y * 0.45), Vector2(r.size.x, r.size.y * 0.45))
				_stones(area, n, C_DAN, Color(0.3, 0.2, 0.1))
				var fsz := int(clampf(minf(r.size.x, r.size.y) * 0.24, 12.0, 26.0))
				draw_string(font, r.position + Vector2(r.size.x * 0.06, r.size.y * 0.2), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.15, 0.08, 0.04))
			if movable.has(i):
				draw_rect(r.grow(-1.0), Color(0.3, 0.6, 0.3, 0.9), false, 3.0)
			if hinted.has(i):
				draw_rect(r.grow(-5.0), C_HINT, false, 4.0)
			if i == selected:
				draw_rect(r.grow(-1.0), Color(0.1, 0.3, 0.8, 0.28))
				draw_rect(r.grow(-2.0), Color(0.1, 0.3, 0.8), false, 4.0)
		if movable.has(cursor):
			draw_rect(rect_of(cursor).grow(-6.0), Color("d9a12b") if has_focus() else Color(0.85, 0.65, 0.17, 0.5), false, 3.0)


var args: Dictionary = {}
var s: Dictionary = {}            # real game state
var ds: Dictionary = {}           # display state (follows the animation)
var mode := "ai"
var level := 0
var lesson := 0
var fast := false
var rng := RandomNumberGenerator.new()
var queue: Array = []
var busy := false
var ai_wait := 0.0
var step_t := 0.0
var sel := -1
var _body: VBoxContainer
var _board: Board
var _status: Label
var _score: Label             # in the header: your side, then the other
var _score2: Label
var _held_back := false       # the rules are open: no sowing and no move by the computer
var _hand_l: Label
var _btn_l: Button
var _btn_r: Button
var _skip: Button
var _lesson_box: Label
var _next_btn: Button
var _in_game := false
var _over := false
var _lesson_done := false


func _ready() -> void:
	Sfx.music("story")
	rng.randomize()
	fast = bool(args.get("fast", false))
	_body = Shell.open(self, Loc.t("oq_title"), str(args.get("back", "menu")), {"help": _rules(), "on_help": func(open: bool): _held_back = open})
	if args.has("mode"):
		mode = str(args["mode"])
		level = clampi(int(args.get("level", 0)), 0, 2)
		if mode == "lesson":
			start_lesson(0)
		else:
			start_game(mode, level)
	else:
		_show_home()


func _rules() -> Array:
	var out: Array = []
	for i in range(1, 10):
		out.append(Loc.t("oq_rule%d" % i))
	return out


func _clear() -> void:
	_in_game = false
	_board = null
	busy = false
	queue.clear()
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func assist() -> bool:
	return bool(Save.get_v("oq_assist", false))


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	var wins := _map("oq_wins")
	var streak := _map("oq_streak")
	var best := _map("oq_best_streak")
	var modes := VBoxContainer.new()
	modes.custom_minimum_size.x = 560
	modes.add_theme_constant_override("separation", UI.S3)
	modes.add_child(UI.primary(UI.button(Loc.t("oq_mode_lesson"), func(): start_lesson(0), Vector2(0, 68))))
	for lv in 3:
		var k: String = LEVEL_KEYS[lv]
		var txt := Loc.t("oq_mode_ai") % [Loc.t("oq_level_" + k), int(wins.get(k, 0)), int(streak.get(k, 0)), int(best.get(k, 0))]
		var b := UI.button(txt, func(): start_game("ai", lv), Vector2(0, 68))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		modes.add_child(b)
	modes.add_child(UI.button(Loc.t("oq_mode_local"), func(): start_game("local", 0), Vector2(0, 68)))
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(modes)
	var aside := VBoxContainer.new()
	aside.add_theme_constant_override("separation", UI.S3)
	if not bool(Save.get_v("oq_seen_help", false)):
		var tip := VBoxContainer.new()
		tip.add_theme_constant_override("separation", UI.S2)
		tip.add_child(UI.label(Loc.t("oq_help_first"), UI.T_CAPTION, UI.INDIGO))
		tip.add_child(UI.button(Loc.t("oq_help_ok"), func():
			Save.set_v("oq_seen_help", true)
			Save.save()
			_show_home(), Vector2(0, 56)))
		aside.add_child(UI.card(tip))
	var ba := UI.button(Loc.t("oq_assist_on") if assist() else Loc.t("oq_assist_off"), func():
		Save.set_v("oq_assist", not assist())
		Save.save()
		_show_home(), Vector2(0, 56))
	ba.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aside.add_child(UI.selected(ba, assist()))
	aside.add_child(UI.button(Loc.t("oq_howto_btn"), func(): _show_howto(), Vector2(0, 56)))
	Shell.intro(_body, {"lead": Loc.t("oq_btn"), "steps": Shell.steps([Loc.t("oq_intro")]), "extra": room, "aside": aside,
		"wide": true, "note": Loc.t("oq_ai_note")})
	(modes.get_child(0) as Button).grab_focus()


func _show_howto() -> void:
	_clear()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	for part: String in ["oq_variants", "oq_culture"]:
		var one := VBoxContainer.new()
		one.add_theme_constant_override("separation", UI.S2)
		one.add_child(UI.heading(Loc.t(part + "_title"), UI.T_H3, UI.INDIGO))
		one.add_child(UI.label(Loc.t(part), 20, UI.INK))
		vb.add_child(UI.card(one))
	Shell.intro(_body, {"lead": Loc.t("oq_rules_title"), "steps": _rules(), "body": vb, "note": Loc.t("oq_note"),
		"start_text": Loc.t("oq_menu"), "start": _show_home})


# ---- game ----------------------------------------------------------------------------------------

func start_game(m: String, lv: int) -> void:
	mode = m
	level = lv
	s = OQ.new_game()
	_begin_play()
	_set_status(Loc.t("oq_your_turn") if mode == "ai" else Loc.t("oq_turn_p") % 1)


func start_lesson(i: int) -> void:
	mode = "lesson"
	lesson = i
	var l: Dictionary = LESSONS[i]
	s = OQ.custom(l["cells"], l["quans"], 0)
	_lesson_done = false
	_begin_play()
	_lesson_box.text = "%s %d/%d: %s" % [Loc.t("oq_lesson"), i + 1, LESSONS.size(), Loc.t(str(l["t"]))]
	_set_status("")


func _begin_play() -> void:
	_clear()
	_in_game = true
	_over = false
	sel = -1
	ds = OQ.clone(s)
	ds["hand"] = 0
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	_board = Board.new()
	_board.cell_chosen.connect(func(c: int): pick_cell(c))
	_board.key_action.connect(func(a: String): _key(a))
	row.add_child(_board)
	var scr := ScrollContainer.new()
	scr.custom_minimum_size = Vector2(260, 0)
	scr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(UI.panel(scr))
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	scr.add_child(side)
	_lesson_box = UI.label("", 19, UI.INDIGO)
	side.add_child(_lesson_box)
	_score = Shell.stat(_body, "me", "coin")
	_score2 = Shell.stat(_body, "foe")
	_score.text = ""
	_score2.text = ""
	_status = UI.label("", 20, UI.INK)
	side.add_child(_status)
	_hand_l = UI.label("", 17, UI.INK_SOFT)
	side.add_child(_hand_l)
	_btn_l = UI.button(Loc.t("oq_sow_left"), func(): choose_dir("left"), Vector2(0, 60))
	_btn_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(_btn_l)
	_btn_r = UI.button(Loc.t("oq_sow_right"), func(): choose_dir("right"), Vector2(0, 60))
	_btn_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(_btn_r)
	_skip = UI.button(Loc.t("oq_skip"), func(): skip_anim(), Vector2(0, 56))
	_skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(_skip)
	_next_btn = UI.primary(UI.button(Loc.t("oq_next"), func(): _lesson_next(), Vector2(0, 60)))
	_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_btn.visible = false
	side.add_child(_next_btn)
	var bm := UI.button(Loc.t("oq_menu"), func(): _show_home(), Vector2(0, 56))
	bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_child(bm)
	if mode == "local":
		side.add_child(UI.label(Loc.t("oq_local_note"), 16, UI.INK_SOFT))
	_lesson_box.visible = mode == "lesson"
	_refresh()
	_board.grab_focus()


func _set_status(t: String) -> void:
	if _status:
		_status.text = t


func human_turn() -> bool:
	if s.is_empty() or bool(s["finished"]):
		return false
	return mode != "ai" or int(s["turn"]) == 0


func game_over() -> bool:
	return _over


func _name_of(p: int) -> String:
	if mode == "ai":
		return Loc.t("oq_you") if p == 0 else Loc.t("oq_ai")
	return Loc.t("oq_player") % (p + 1)


func _refresh() -> void:
	if _board == null:
		return
	_board.st = ds
	var can := human_turn() and not busy and not _over
	var mv: Array = OQ.movable_cells(s) if can else []
	if mode == "lesson" and can and LESSONS[lesson]["hint"] != null:
		mv = [int(LESSONS[lesson]["hint"][0])]
	_board.movable = mv
	_board.hinted = []
	if can and mode == "lesson" and LESSONS[lesson]["hint"] != null:
		_board.hinted = [int(LESSONS[lesson]["hint"][0])]
	elif can and assist():
		_board.hinted = _capturing_cells()
	_board.selected = sel
	if not mv.is_empty() and not mv.has(_board.cursor):
		_board.cursor = mv[0]
	_board.queue_redraw()
	_show_score(OQ.total(ds, 0), OQ.total(ds, 1))
	_hand_l.text = (Loc.t("oq_hand") % int(ds.get("hand", 0))) if busy else ""
	var showdir := can and sel >= 0
	_btn_l.disabled = not showdir
	_btn_r.disabled = not showdir
	var glow: Button = null
	if showdir and mode == "lesson" and LESSONS[lesson]["hint"] != null:
		var d := int(LESSONS[lesson]["hint"][1])
		glow = _btn_l if _dir_of("left") == d else _btn_r
	UI.selected(_btn_l, glow == _btn_l)
	UI.selected(_btn_r, glow == _btn_r)
	_skip.disabled = not busy


## Runs every frame while the stones are sown: a text is only set when it changes.
func _show_score(a: int, b: int) -> void:
	for it: Array in [[_score, 0, a], [_score2, 1, b]]:
		var l: Label = it[0]
		var t := "%s: %d" % [_name_of(int(it[1])), int(it[2])]
		if l.text != t:
			var rose := l.text != "" and int(it[2]) > int(l.get_meta("n", 0))
			l.text = t
			l.set_meta("n", int(it[2]))
			if rose:
				Shell.bump(l)


## Direction in cell numbering for a visual side ("left"/"right") for the player to move.
func _dir_of(side: String) -> int:
	var p := int(s["turn"])
	var d := -1 if side == "left" else 1   # bottom row: indexes grow to the right
	return d if p == 0 else -d


func _capturing_cells() -> Array:
	var out: Array = []
	var p: int = s["turn"]
	for m in OQ.legal_moves(s):
		var t := OQ.clone(s)
		OQ.apply_move(t, (m as Vector2i).x, (m as Vector2i).y)
		if int(t["pts"][p]) + int(t["qs"][p]) > int(s["pts"][p]) + int(s["qs"][p]) and not out.has((m as Vector2i).x):
			out.append((m as Vector2i).x)
	return out


func pick_cell(c: int) -> void:
	if busy or _over or not human_turn():
		return
	if not OQ.movable_cells(s).has(c) or (mode == "lesson" and LESSONS[lesson]["hint"] != null and c != int(LESSONS[lesson]["hint"][0])):
		Sfx.play("bad")
		_set_status(Loc.t("oq_pick_own") if mode != "lesson" or LESSONS[lesson]["hint"] == null else Loc.t("oq_pick_hint"))
		return
	sel = -1 if sel == c else c
	Sfx.play("click")
	_set_status(Loc.t("oq_choose_dir") if sel >= 0 else "")
	_refresh()


func choose_dir(side: String) -> void:
	if sel < 0:
		return
	human_move(sel, _dir_of(side))


## Play a move for the human whose turn it is. Returns false if it was refused.
func human_move(cell: int, dir: int) -> bool:
	if busy or _over or not human_turn():
		return false
	if mode == "lesson":
		var h: Variant = LESSONS[lesson]["hint"]
		if h != null and (cell != int(h[0]) or dir != int(h[1])):
			Sfx.play("bad")
			_set_status(Loc.t("oq_wrong_dir"))
			return false
	return _play(cell, dir)


func _play(cell: int, dir: int) -> bool:
	var before := OQ.clone(s)
	var ev := OQ.apply_move(s, cell, dir)
	if ev.is_empty():
		return false
	sel = -1
	ds = before
	ds["hand"] = 0
	queue = ev
	busy = true
	step_t = 0.0
	if fast:
		skip_anim()
	else:
		_refresh()
	return true


func skip_anim() -> void:
	while not queue.is_empty():
		_step()
	_finish_anim()


func _step() -> void:
	var e: Dictionary = queue.pop_front()
	match str(e["k"]):
		"drop":
			Sfx.play("click", 0.6)
			OQ.apply_event(ds, e)
		"pick":
			OQ.apply_event(ds, e)
		"cap":
			OQ.apply_event(ds, e)
			Sfx.play("good")
			if _board:
				_board.flash = int(e["i"])
		"refill":
			OQ.apply_event(ds, e)
			_set_status(Loc.t("oq_refill") % [_name_of(int(e["p"])), int(e["borrow"])])
		_:
			pass


func _process(delta: float) -> void:
	if not _in_game or _held_back:
		return
	if busy:
		step_t += delta
		var iv := 0.30 if assist() else 0.17
		while step_t >= iv and not queue.is_empty():
			step_t -= iv
			_step()
		if queue.is_empty():
			_finish_anim()
		else:
			_refresh()
		return
	if _over or s.is_empty() or bool(s["finished"]):
		return
	if mode == "ai" and int(s["turn"]) == 1:
		ai_wait += delta
		if ai_wait >= (0.0 if fast else 0.6):
			ai_wait = 0.0
			var m := OQ.ai_move(s, level, rng)
			if m.x >= 0:
				_play(m.x, m.y)


func _finish_anim() -> void:
	busy = false
	queue.clear()
	ds = OQ.clone(s)
	ds["hand"] = 0
	if _board:
		_board.flash = -1
	if bool(s["finished"]):
		_on_end()
		return
	if mode == "lesson":
		_lesson_done = true
		_set_status(Loc.t(str(LESSONS[lesson]["d"])))
		_next_btn.visible = true
		_next_btn.grab_focus()
		_over = true
	elif mode == "ai":
		_set_status(Loc.t("oq_your_turn") if int(s["turn"]) == 0 else Loc.t("oq_ai_thinks"))
	else:
		_set_status(Loc.t("oq_turn_p") % (int(s["turn"]) + 1))
	_refresh()


func _lesson_next() -> void:
	if bool(s["finished"]):
		start_game(mode, level)
	elif lesson + 1 < LESSONS.size():
		start_lesson(lesson + 1)
	else:
		_show_home()


func _on_end() -> void:
	_over = true
	var w: int = s["winner"]
	var t0 := OQ.total(s, 0)
	var t1 := OQ.total(s, 1)
	var improved := false
	var msg: String
	if w < 0:
		msg = Loc.t("oq_draw")
	elif mode == "ai":
		msg = Loc.t("oq_win") if w == 0 else Loc.t("oq_lose")
	else:
		msg = Loc.t("oq_wins_p") % (w + 1)
	if mode == "ai":
		var k: String = LEVEL_KEYS[level]
		Save.set_v("oq_games", int(Save.get_v("oq_games", 0)) + 1)
		var streak := _map("oq_streak").duplicate()
		var best := _map("oq_best_streak").duplicate()
		var wins := _map("oq_wins").duplicate()
		if w == 0:
			wins[k] = int(wins.get(k, 0)) + 1
			streak[k] = int(streak.get(k, 0)) + 1
			improved = int(streak[k]) > maxi(1, int(best.get(k, 0)))
			best[k] = maxi(int(best.get(k, 0)), int(streak[k]))
		elif w == 1:
			streak[k] = 0
		Save.set_v("oq_wins", wins)
		Save.set_v("oq_streak", streak)
		Save.set_v("oq_best_streak", best)
		Save.save()
	else:
		Save.set_v("oq_local_games", int(Save.get_v("oq_local_games", 0)) + 1)
		Save.set_v("oq_games", int(Save.get_v("oq_games", 0)) + 1)
		Save.save()
	Sfx.play("win" if (w == 0 and mode == "ai") or (w >= 0 and mode == "local") else "lose")
	var why := Loc.t("oq_end_" + str(s["end_reason"]))
	_set_status("%s\n%s\n%s: %d - %d" % [msg, why, Loc.t("oq_final"), t0, t1])
	_hand_l.text = ""
	if _board:
		_board.movable = []
		_board.hinted = []
		_board.st = ds
		_board.queue_redraw()
	_show_score(t0, t1)
	_btn_l.disabled = true
	_btn_r.disabled = true
	_skip.visible = false
	_next_btn.text = Loc.t("oq_again")
	_next_btn.visible = true
	_next_btn.grab_focus()
	Shell.cheer(self, _board, Shell.tier(w == 0 or (w == 1 and mode == "local"), improved, -1, 0))


func _key(a: String) -> void:
	if _board == null or busy or _over or not human_turn():
		return
	if sel >= 0 and (a == "left" or a == "right"):
		choose_dir(a)
	elif a == "accept":
		if _board.movable.has(_board.cursor):
			pick_cell(_board.cursor)
	else:
		var mv: Array = _board.movable
		if mv.is_empty():
			return
		var vis: Array = mv.duplicate()
		var p0 := int(s["turn"]) == 0
		vis.sort_custom(func(x, y): return (x < y) if p0 else (x > y))
		var at := maxi(0, vis.find(_board.cursor))
		at = clampi(at + (1 if a == "right" else -1), 0, vis.size() - 1)
		_board.cursor = vis[at]
		_board.queue_redraw()


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return not busy
