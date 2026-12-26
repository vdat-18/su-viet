extends Control
## "Doan chu Su Viet" (history word guess), a Wordle-style game with one secret word a day.
## Home = Today (once a day, saved) / Play more (random) / Easy (4-5 letters, 7 guesses, first letter given).
## Play = one drawn board (Board, redrawn only when something changes: no _process) and a 3-row on-screen keyboard.
## Header, help, home card and result card come from game_shell.gd; the finished board stays beside the result.
## Every result tile has a shape as well as a colour: tick = right place, dot = wrong place, X = not in the word.
## Logic: src/core/word_guess_logic.gd. Data: src/data/word_guess.json (AI draft, needs a teacher's review).
## Save keys: wg_streak (int), wg_last_day (int), wg_stats (Dictionary), wg_daily ({day, guesses[]}: today's game, so it cannot be replayed).
## Keys: letters a-z, Enter, Backspace. Args: back (scene, default "explore"), mode ("daily" | "free" | "easy"), idx (int: that word).

const WG := preload("res://src/core/word_guess_logic.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const WEBSHARE := preload("res://src/core/webshare.gd")

## Tile and key faces by result: 2 right place, 1 wrong place, 0 not in the word; -1 empty, -2 typed, -3 next to type.
const FACE := {2: UI.GREEN, 1: UI.GOLD, 0: Color("6b645d"), -1: UI.PAPER, -2: UI.PAPER_LIGHT, -3: UI.PAPER_LIGHT}
const INKS := {2: UI.PAPER_LIGHT, 1: UI.INK, 0: UI.PAPER_LIGHT, -1: UI.INK, -2: UI.INK, -3: UI.INK}
const BOARD_MIN := 240.0  # the result card stands alone where the board would get less than this

const ROWS_KB: Array[String] = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]


## The drawn guess grid.
class Board extends Control:
	var s: Dictionary = {}
	static var _faces := {}

	static func face(state: int) -> StyleBoxFlat:
		if not _faces.has(state):
			var b := UI.box(FACE[state], UI.RED if state == -3 else (UI.INK if state != -1 else Color(UI.INK, 0.35)), UI.R_S, 3 if state == -3 else 2, 2)
			if state >= 0 or state == -2:  # printed tiles stand off the paper
				b.shadow_color = (FACE[state] as Color).darkened(0.45) if state >= 0 else UI.PAPER_SHADE
				b.shadow_size = 1
				b.shadow_offset = Vector2(0, 3)
			_faces[state] = b
		return _faces[state]

	## Tick, dot or X: the result never rests on colour alone.
	static func draw_mark(on: CanvasItem, kind: int, c: Vector2, r: float) -> void:
		var col: Color = INKS[kind]
		var w := maxf(2.0, r * 0.45)
		if kind == 2:
			on.draw_polyline(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(-r * 0.3, r * 0.7), c + Vector2(r, -r * 0.7)]), col, w, true)
		elif kind == 1:
			on.draw_circle(c, r * 0.65, col, true, -1.0, true)
		elif kind == 0:
			on.draw_line(c + Vector2(-r * 0.8, -r * 0.8), c + Vector2(r * 0.8, r * 0.8), col, w, true)
			on.draw_line(c + Vector2(r * 0.8, -r * 0.8), c + Vector2(-r * 0.8, r * 0.8), col, w, true)

	static func draw_tile(on: CanvasItem, rect: Rect2, ch: String, state: int) -> void:
		on.draw_style_box(face(state), rect)
		var t := rect.size.x
		if state >= 0:
			draw_mark(on, state, rect.position + Vector2(t * 0.82, t * 0.2), t * 0.1)
		if ch != "":
			var font := UI.title_font()
			var px := int(t * 0.58)
			var up := ch.to_upper()
			var w := font.get_string_size(up, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			on.draw_string(font, rect.position + Vector2((t - w) * 0.5, (rect.size.y + font.get_ascent(px) - font.get_descent(px)) * 0.5), up,
				HORIZONTAL_ALIGNMENT_LEFT, -1, px, INKS[state])

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(180, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if s.is_empty():
			return
		var n := WG.word_len(s)
		var rows := int(s["max"])
		var gap := 6.0
		var t := minf((size.x - gap * (n - 1)) / n, (size.y - 4.0 - gap * (rows - 1)) / rows)
		t = clampf(t, 8.0, 84.0)
		var at := Vector2(size.x - t * n - gap * (n - 1), size.y - 4.0 - t * rows - gap * (rows - 1)) * 0.5
		var guesses: Array = s["guesses"]
		var results: Array = s["results"]
		var cur := str(s["cur"])
		var playing := str(s["status"]) == "play"
		for r in rows:
			for c in n:
				var rect := Rect2(at + Vector2(c, r) * (t + gap), Vector2(t, t))
				var ch := ""
				var state := -1
				if r < guesses.size():
					ch = str(guesses[r])[c]
					state = int((results[r] as Array)[c])
				elif r == guesses.size() and playing:
					if c < cur.length():
						ch = cur[c]
						state = -2
					elif c == cur.length():
						state = -3
				draw_tile(self, rect, ch, state)


var args: Dictionary = {}
var s: Dictionary = {}
var _body: VBoxContainer
var _board: Board
var _status: Label
var _row_line: Label
var _hint: Label
var _msg: Label
var _left_lbl: Label          # guesses left, in the header
var _keys: Dictionary = {}
var _key_state: Dictionary = {}  # letter -> 2 / 1 / 0
var _slims: Dictionary = {}   # style box -> the same with less side padding
var _rng := RandomNumberGenerator.new()
var _today := 0
var _used_card := false
var _record := false          # the day streak just became the longest one
var _compact := false


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	_today = WG.today_days()
	_compact = get_viewport_rect().size.y < 560.0
	_body = Shell.open(self, Loc.t("wgs_title_short" if get_viewport_rect().size.x < 600.0 else "wgs_title"), str(args.get("back", "explore")),
		{"help": Shell.steps([Loc.t("wgs_intro")]) + Array(Loc.t("wgs_legend").split(" · "))})
	_body.add_theme_constant_override("separation", UI.S2)
	if WG.word_count() == 0:
		Shell.intro(_body, {"steps": [Loc.t("wgs_empty")]})
		return
	if args.has("mode"):
		_start(str(args["mode"]), int(args.get("idx", -1)))
	else:
		_show_home()


func _clear() -> void:
	_board = null
	_status = null
	_row_line = null
	_hint = null
	_msg = null
	_keys = {}
	_key_state = {}
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- save --------------------------------------------------------------------------------------

func _stats() -> Dictionary:
	var d: Variant = Save.get_v("wg_stats", {})
	var st: Dictionary = (d as Dictionary).duplicate(true) if d is Dictionary else {}
	if not st.has("played"):
		st = WG.new_stats()
	return st


func _streak_now() -> int:
	return WG.live_streak(int(Save.get_v("wg_streak", 0)), int(Save.get_v("wg_last_day", -1)), _today, _stats())


func _daily_save() -> Dictionary:
	var d: Variant = Save.get_v("wg_daily", {})
	return d if d is Dictionary else {}


func daily_done() -> bool:
	return int(Save.get_v("wg_last_day", -1)) == _today and int(_daily_save().get("day", -1)) == _today


# ---- home --------------------------------------------------------------------------------------

func _mode_button(parent: Control, icon: String, title: String, sub: String, cb: Callable) -> Button:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	var b := UI.button_icon(icon, title, cb, Vector2(0, 64))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(b)
	vb.add_child(UI.label(sub, UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	parent.add_child(vb)
	return b


## The three kinds of result tile, each with its words.
func _legend() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	var words := Loc.t("wgs_legend").split(" · ")
	for i in words.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		var tile := Control.new()
		tile.custom_minimum_size = Vector2(40, 43)
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.draw.connect(func(): Board.draw_tile(tile, Rect2(0, 0, 40, 40), "SVN"[mini(i, 2)], maxi(2 - i, 0)))
		row.add_child(tile)
		var l := UI.label(words[i].rstrip("."), UI.T_CAPTION, UI.INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		vb.add_child(row)
	return UI.well(vb)


func _show_home() -> void:
	_clear()
	s = {}
	var st := _stats()
	var cur := _streak_now()
	var modes := VBoxContainer.new()
	modes.add_theme_constant_override("separation", UI.S3)
	var first: Button
	if daily_done():
		first = _mode_button(modes, "check", Loc.t("wgs_mode_daily_done"), Loc.t("wgs_streak_now") % cur, func(): _start("daily"))
	else:
		first = _mode_button(modes, "star", Loc.t("wgs_mode_daily"), Loc.t("wgs_mode_daily_sub"), func(): _start("daily"))
	UI.primary(first)
	_mode_button(modes, "replay", Loc.t("wgs_mode_free"), Loc.t("wgs_mode_free_sub"), func(): _start("free"))
	_mode_button(modes, "kite", Loc.t("wgs_mode_easy"), Loc.t("wgs_mode_easy_sub"), func(): _start("easy"))
	var room := MarginContainer.new()  # focus rings
	for side in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + str(side), 6)
	room.custom_minimum_size.x = minf(480.0, get_viewport_rect().size.x - 170.0)
	room.add_child(modes)
	var aside := VBoxContainer.new()
	aside.add_theme_constant_override("separation", UI.S2)
	aside.add_child(_legend())
	aside.add_child(UI.label(Loc.t("wgs_card_ready" if WG.card_free(st, _today - 1) else "wgs_card_used"), UI.T_CAPTION, UI.INK_SOFT))
	if int(st.get("played", 0)) > 0:
		aside.add_child(UI.label(Loc.t("wgs_stats") % [int(st["played"]), int(st.get("won", 0))], UI.T_CAPTION, UI.INK_SOFT))
	var best := int(st.get("best", 0))
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("wgs_intro")]), "extra": room, "aside": aside, "wide": true, "note": Loc.t("wgs_draft"),
		"best": Loc.t("wgs_streak") % [cur, best] if best > 0 else "", "seal": "done" if daily_done() else ""})
	first.grab_focus()


# ---- starting a game ----------------------------------------------------------------------------

## mode "daily" | "free" | "easy"; idx >= 0 forces that word (tests, and the daily word itself).
func _start(mode: String, idx: int = -1) -> void:
	_used_card = false
	_record = false
	if mode == "daily":
		var d := _daily_save()
		var di := WG.daily_index(_today)
		if int(d.get("day", -1)) == _today:
			s = WG.new_game(di, false, "daily")
			for g in d.get("guesses", []):
				if str(s["status"]) != "play":
					break
				s["cur"] = str(g)
				WG.submit(s)
		else:
			s = WG.new_game(di, false, "daily")
		if idx >= 0 and int(d.get("day", -1)) != _today:
			s = WG.new_game(idx, false, "daily")
	else:
		var i := idx if idx >= 0 else _rng.randi_range(0, WG.word_count() - 1)
		s = WG.new_game(i, mode == "easy", mode)
	if str(s["status"]) == "play":
		_build_play()
	else:
		_show_result()


func _build_play() -> void:
	_clear()
	var vs := get_viewport_rect().size
	var wide := vs.x >= vs.y * 1.15
	_left_lbl = Shell.stat(_body, "left", "heart", 28)
	var root_box: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", UI.S3 if _compact else UI.S5)
	_body.add_child(root_box)
	var left := _column(root_box)
	var right := _column(root_box)
	_status = UI.heading("", UI.T_CAPTION if _compact else UI.T_H3, UI.INDIGO)
	_row_line = UI.label("", UI.T_MICRO if _compact else UI.T_CAPTION, UI.INK_SOFT)
	_hint = UI.label("", UI.T_MICRO if _compact else UI.T_BODY, UI.INK)
	_board = Board.new()
	if _compact or not wide:  # a low screen: words stay with the board, the keys get their own side
		left.add_child(_status)
		left.add_child(_board)
		left.add_child(_row_line)
		left.add_child(_hint)
	else:
		left.add_child(_board)
		right.add_child(_status)
		right.add_child(_row_line)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		var pic := TextureRect.new()
		pic.texture = UI.icon_tex("lantern", 32, UI.RED)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(32, 32)
		row.add_child(pic)
		_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_hint)
		right.add_child(UI.card(row))
	_build_keyboard(right)
	_board.s = s
	_refresh()


func _column(parent: Control) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", UI.S1 if _compact else UI.S2)
	parent.add_child(vb)
	return vb


func _key_height() -> float:
	return 44.0 if _compact else 56.0


func _build_keyboard(right: VBoxContainer) -> void:
	_keys = {}
	var kh := _key_height() if _compact else 66.0
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(sp)
	_msg = UI.label("", UI.T_CAPTION, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	right.add_child(_msg)
	for ri in ROWS_KB.size():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 4)
		right.add_child(row)
		if ri == 2:
			_action_key(row, Loc.t("wgs_enter"), kh, enter)
		for ch in ROWS_KB[ri]:
			var l: String = ch
			var b := UI.button(l.to_upper(), func(): press(l), Vector2(0, kh))
			b.custom_minimum_size = Vector2(24, kh)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", UI.T_BODY if _compact else UI.fs(UI.T_BODY))
			row.add_child(b)
			_slim(b)  # in the tree, where the theme is known
			_keys[l] = b
			b.draw.connect(func():
				var v := int(_key_state.get(l, -1))
				if v >= 0:
					Board.draw_mark(b, v, Vector2(b.size.x - 10.0, 11.0), 5.0))
		if ri == 2:
			_action_key(row, Loc.t("wgs_del"), kh, erase)


func _action_key(row: Control, text: String, kh: float, cb: Callable) -> void:
	var b := UI.button(text, cb, Vector2(0, kh))
	b.custom_minimum_size = Vector2(48, kh)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = 1.6
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", UI.T_CAPTION)
	row.add_child(b)
	_slim(b)


## Keys keep the touch height but give up side padding so ten of them fit on a phone held upright.
func _slim(b: Button) -> void:
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := b.get_theme_stylebox(k)
		if sb == null:
			continue
		if not _slims.has(sb):
			var c := sb.duplicate() as StyleBox
			c.content_margin_left = 2.0
			c.content_margin_right = 2.0
			_slims[sb] = c
		b.add_theme_stylebox_override(k, _slims[sb])


# ---- input --------------------------------------------------------------------------------------

## Unhandled, so a focused button (Back, Hint) keeps Enter; letters/Backspace are not used by buttons.
func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or s.is_empty() or _board == null or str(s["status"]) != "play":
		return
	if k.keycode >= KEY_A and k.keycode <= KEY_Z and not k.ctrl_pressed and not k.alt_pressed and not k.meta_pressed:
		press(char(97 + k.keycode - KEY_A))
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		enter()
		get_viewport().set_input_as_handled()
	elif k.keycode == KEY_BACKSPACE:
		erase()
		get_viewport().set_input_as_handled()


func press(ch: String) -> void:
	if s.is_empty() or str(s["status"]) != "play":
		return
	if WG.type_letter(s, ch):
		Sfx.play("click")
		_say("")
		_board.queue_redraw()


func erase() -> void:
	if not s.is_empty() and WG.backspace(s):
		_say("")
		_board.queue_redraw()


func enter() -> void:
	if s.is_empty() or str(s["status"]) != "play":
		return
	var why := WG.submit(s)
	if why != "":
		Sfx.play("bad")
		_say(Loc.t("wgs_err_" + why))
		return
	Sfx.play("click")
	if str(s["mode"]) == "daily":
		Save.set_v("wg_daily", {"day": _today, "guesses": (s["guesses"] as Array).duplicate()})
	_say("")
	if str(s["status"]) != "play":
		_finish()
	else:
		_refresh()
		UI.enter(_row_line)


func _say(t: String) -> void:
	if _msg:
		_msg.text = t


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	_board.queue_redraw()
	var n := (s["guesses"] as Array).size()
	_left_lbl.text = str(int(s["max"]) - n)
	var shown := mini(n + 1, int(s["max"]))
	_status.text = Loc.t("wgs_status") % [shown, int(s["max"]), WG.word_len(s)] + " · " + Loc.t("wgs_mode_line_" + str(s["mode"]))
	if n > 0:
		var r: Array = (s["results"] as Array)[n - 1]
		_row_line.text = Loc.t("wgs_row") % [r.count(2), r.count(1), r.count(0)]
	else:
		_row_line.text = ""
	_hint.text = hint_text()
	var st := WG.letter_states(s["guesses"], s["results"])
	for l: String in _keys:
		var v := int(st.get(l, -1))
		if v < 0 or int(_key_state.get(l, -1)) == v:
			continue
		_key_state[l] = v
		var b: Button = _keys[l]
		for k in ["normal", "hover"]:
			b.add_theme_stylebox_override(k, Board.face(v))
		for k in ["font_color", "font_hover_color"]:
			b.add_theme_color_override(k, INKS[v])
		b.queue_redraw()


func hint_text() -> String:
	var e := WG.entry(int(s["idx"]))
	var lv := WG.hint_level(s)
	var parts := PackedStringArray()
	if lv >= 1:
		parts.append(Loc.t("wgs_hint1") % [Loc.t("wgs_kind_" + str(e["kind"])), Loc.pick(e["era"])])
	if lv >= 2:
		parts.append(Loc.t("wgs_hint2") % Loc.pick(e["hint"]))
	var n := (s["guesses"] as Array).size()
	if lv == 0:
		parts.append(Loc.t("wgs_hint_wait") % WG.hint_wait(s))
	elif lv == 1:
		parts.append(Loc.t("wgs_hint_next") % (WG.HINT2_AFTER - n))
	return "\n".join(parts)


## True when every visible button is tall enough for the screen size (44 px compact, 56 px otherwise).
func buttons_ok() -> bool:
	var need := _key_height() - 0.5
	for b in find_children("*", "Button", true, false):
		var bb := b as Button
		if bb.is_visible_in_tree() and bb.size.y < need:
			return false
	return true


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	Sfx.play("win" if str(s["status"]) == "won" else "lose")
	if str(s["mode"]) == "daily" and int(Save.get_v("wg_last_day", -1)) != _today:
		var won := str(s["status"]) == "won"
		var old_best := int(_stats().get("best", 0))
		var r := WG.finish_daily(int(Save.get_v("wg_streak", 0)), int(Save.get_v("wg_last_day", -1)), _today, _stats(), won, (s["guesses"] as Array).size())
		Save.set_v("wg_streak", int(r["streak"]))
		Save.set_v("wg_last_day", int(r["last_day"]))
		Save.set_v("wg_stats", r["stats"])
		_used_card = bool(r["used_card"])
		_record = int(r["streak"]) > 1 and int(r["streak"]) > old_best
	_show_result()


func _label_for_share() -> String:
	if str(s["mode"]) == "daily":
		var t := Time.get_date_dict_from_system()
		return Loc.t("wgs_share_day") % ("%02d/%02d/%d" % [int(t["day"]), int(t["month"]), int(t["year"])])
	return Loc.t("wgs_share_free")


func share_string() -> String:
	return WG.share_text(s, Loc.t("wgs_share_title"), _label_for_share())


## The result card, with the finished board beside it where there is room.
func _show_result() -> void:
	_clear()
	var won := str(s["status"]) == "won"
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S5)
	_body.add_child(row)
	var room := get_viewport_rect().size.x - 80.0
	var card_w := Shell.CARD_W_WIDE if room + 80.0 >= Shell.WIDE else Shell.CARD_W
	if room - card_w - UI.S5 >= BOARD_MIN:
		_board = Board.new()
		_board.s = s
		_board.size_flags_horizontal = Control.SIZE_FILL
		_board.custom_minimum_size.x = room - card_w - UI.S5
		row.add_child(_board)
	var right := _column(row)
	var stats: Array = [Loc.t("wgs_answer") % Loc.pick(WG.entry(int(s["idx"])))]
	if won:
		stats.append(Loc.t("wgs_win_in") % (s["guesses"] as Array).size())
	if str(s["mode"]) == "daily":
		stats.append(Loc.t("wgs_streak_now") % _streak_now())
		if _used_card:
			stats.append(Loc.t("wgs_card_just"))
	var buttons: Array = [[Loc.t("wgs_home"), _show_home, "quiet"]]
	if WEBSHARE.available():
		buttons.append([Loc.t("wgs_share"), do_share, ""])
	buttons.append([Loc.t("wgs_copy"), do_copy, ""])
	buttons.append([Loc.t("wgs_again"), func(): _start("free"), "primary", "Again"])
	Shell.finish(right, {"won": won, "head": Loc.t("wgs_win" if won else "wgs_lose"), "new_best": _record, "stats": stats,
		"learn_title": Loc.t("wgs_learned"), "learn": [WG.learned(s)], "note": Loc.t("wgs_draft"), "buttons": buttons})
	_msg = UI.label("", UI.T_CAPTION, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	right.add_child(_msg)


func do_share() -> void:
	var r := WEBSHARE.share(share_string())
	if r == "":
		do_copy()
	else:
		_say(Loc.t("wgs_shared") if r == "shared" else Loc.t("wgs_copied"))


func do_copy() -> void:
	DisplayServer.clipboard_set(share_string())
	_say(Loc.t("wgs_copied"))
