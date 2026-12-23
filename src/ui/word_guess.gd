extends Control
## "Doan chu Su Viet" (history word guess), a Wordle-style game with one secret word a day.
## Home = Today (once a day, saved) / Play more (random) / Easy (4-5 letters, 7 guesses, first letter given).
## Play = one drawn board (Board, redrawn only when something changes: no _process) and a 3-row on-screen keyboard.
## Every result tile has a shape as well as a colour: tick = right place, dot = wrong place, X = not in the word.
## Logic: src/core/word_guess_logic.gd. Data: src/data/word_guess.json (AI draft, needs a teacher's review).
## Save keys: wg_streak (int), wg_last_day (int), wg_stats (Dictionary), wg_daily ({day, guesses[]}: today's game, so it cannot be replayed).
## Keys: letters a-z, Enter, Backspace. Args: back (scene, default "explore"), mode ("daily" | "free" | "easy"), idx (int: that word).

const WG := preload("res://src/core/word_guess_logic.gd")
const WEBSHARE := preload("res://src/core/webshare.gd")

const C_OK := Color("3f8f4f")
const C_NEAR := Color("d9a12b")
const C_NO := Color("8a8a8a")
const C_TILE := Color("fbf4e2")
const C_LINE := Color("5a4a36")

const ROWS_KB: Array[String] = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]


## The drawn guess grid.
class Board extends Control:
	var s: Dictionary = {}

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(180, 150)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _mark(kind: int, c: Vector2, r: float) -> void:
		var col := Color.WHITE
		if kind == 2:   # tick
			draw_polyline(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(-r * 0.3, r * 0.7), c + Vector2(r, -r * 0.7)]), col, 2.5)
		elif kind == 1:   # dot
			draw_circle(c, r * 0.65, col)
		else:   # X
			draw_line(c + Vector2(-r * 0.8, -r * 0.8), c + Vector2(r * 0.8, r * 0.8), col, 2.5)
			draw_line(c + Vector2(r * 0.8, -r * 0.8), c + Vector2(-r * 0.8, r * 0.8), col, 2.5)

	func _draw() -> void:
		if s.is_empty():
			return
		var n := WG.word_len(s)
		var rows := int(s["max"])
		var gap := 4.0
		var t := minf((size.x - gap * (n - 1)) / n, (size.y - gap * (rows - 1)) / rows)
		t = maxf(t, 8.0)
		var gw := t * n + gap * (n - 1)
		var gh := t * rows + gap * (rows - 1)
		var ox := (size.x - gw) * 0.5
		var oy := (size.y - gh) * 0.5
		var font := get_theme_default_font()
		var fsz := int(t * 0.55)
		var guesses: Array = s["guesses"]
		var results: Array = s["results"]
		var cur := str(s["cur"])
		for r in rows:
			for c in n:
				var rect := Rect2(ox + c * (t + gap), oy + r * (t + gap), t, t)
				var ch := ""
				var state := -1
				if r < guesses.size():
					ch = str(guesses[r])[c]
					state = int((results[r] as Array)[c])
				elif r == guesses.size() and str(s["status"]) == "play" and c < cur.length():
					ch = cur[c]
				if state >= 0:
					draw_rect(rect, C_OK if state == 2 else (C_NEAR if state == 1 else C_NO))
					_mark(state, rect.position + Vector2(t * 0.82, t * 0.2), t * 0.1)
				else:
					draw_rect(rect, C_TILE)
					draw_rect(rect, C_LINE if ch != "" else Color(C_LINE, 0.35), false, 2.0 if ch != "" else 1.5)
				if ch != "":
					var up := ch.to_upper()
					var tw := font.get_string_size(up, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
					var col := Color.WHITE if state >= 0 else Color("2a1d10")
					draw_string(font, Vector2(rect.position.x + (t - tw.x) * 0.5, rect.position.y + (t + font.get_ascent(fsz) - font.get_descent(fsz)) * 0.5), up, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)


var args: Dictionary = {}
var s: Dictionary = {}
var _body: Control
var _board: Board
var _status: Label
var _row_line: Label
var _hint: Label
var _msg: Label
var _right: VBoxContainer
var _keys: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _today := 0
var _used_card := false
var _share := ""
var _compact := false


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	_today = WG.today_days()
	_compact = get_viewport_rect().size.y < 560.0
	var content := UI.page(self, Loc.t("wgs_title_short" if get_viewport_rect().size.x < 600.0 else "wgs_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(_body as VBoxContainer).add_theme_constant_override("separation", 8)
	content.add_child(_body)
	if WG.word_count() == 0:
		_body.add_child(UI.label(Loc.t("wgs_empty"), 26, UI.RED))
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
	_right = null
	_keys = {}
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

func _mode_button(parent: Control, title: String, sub: String, cb: Callable) -> Button:
	var b := UI.button(title + "\n" + sub, cb, Vector2(0, 72))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(b)
	return b


func _show_home() -> void:
	_clear()
	s = {}
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("wgs_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("wgs_legend"), 18, Color(UI.INK, 0.85)))
	var st := _stats()
	var cur := _streak_now()
	vb.add_child(UI.label(Loc.t("wgs_streak") % [cur, int(st.get("best", 0))], 22, UI.INDIGO))
	var card_ok := WG.card_free(st, _today - 1)
	vb.add_child(UI.label(Loc.t("wgs_card_ready" if card_ok else "wgs_card_used"), 18, Color(UI.INK, 0.85)))
	if int(st.get("played", 0)) > 0:
		vb.add_child(UI.label(Loc.t("wgs_stats") % [int(st["played"]), int(st.get("won", 0))], 18, Color(UI.INK, 0.85)))
	var first: Button
	if daily_done():
		first = _mode_button(vb, Loc.t("wgs_mode_daily_done"), Loc.t("wgs_streak_now") % cur, func(): _start("daily"))
	else:
		first = _mode_button(vb, Loc.t("wgs_mode_daily"), Loc.t("wgs_mode_daily_sub"), func(): _start("daily"))
	UI.primary(first)
	_mode_button(vb, Loc.t("wgs_mode_free"), Loc.t("wgs_mode_free_sub"), func(): _start("free"))
	_mode_button(vb, Loc.t("wgs_mode_easy"), Loc.t("wgs_mode_easy_sub"), func(): _start("easy"))
	vb.add_child(UI.label(Loc.t("wgs_draft"), 16, Color(UI.INK, 0.7)))
	first.grab_focus()


# ---- starting a game ----------------------------------------------------------------------------

## mode "daily" | "free" | "easy"; idx >= 0 forces that word (tests, and the daily word itself).
func _start(mode: String, idx: int = -1) -> void:
	_used_card = false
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
	_build_play()
	if str(s["status"]) != "play":
		_show_result()


func _build_play() -> void:
	_clear()
	var vs := get_viewport_rect().size
	var wide := vs.x >= vs.y * 1.15
	var root_box: BoxContainer = HBoxContainer.new() if wide else VBoxContainer.new()
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_theme_constant_override("separation", 12)
	_body.add_child(root_box)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 4)
	root_box.add_child(left)
	_status = UI.label("", 20 if not _compact else 18, UI.INDIGO)
	left.add_child(_status)
	_board = Board.new()
	left.add_child(_board)
	_row_line = UI.label("", 16, Color(UI.INK, 0.85))
	left.add_child(_row_line)
	_hint = UI.label("", 16 if _compact else 18, UI.INK)
	left.add_child(_hint)
	_right = VBoxContainer.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 6)
	root_box.add_child(_right)
	_build_keyboard()
	_board.s = s
	_refresh()


func _key_height() -> float:
	return 44.0 if _compact else 56.0


func _build_keyboard() -> void:
	_keys = {}
	var kh := _key_height()
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right.add_child(sp)
	_msg = UI.label("", 18, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	_right.add_child(_msg)
	for ri in ROWS_KB.size():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 3)
		_right.add_child(row)
		if ri == 2:
			row.add_child(_action_key(Loc.t("wgs_enter"), kh, func(): enter()))
		for ch in ROWS_KB[ri]:
			var l: String = ch
			var b := UI.button(l.to_upper(), func(): press(l), Vector2(0, kh))
			b.custom_minimum_size = Vector2(24, kh)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 20)
			_slim(b)
			row.add_child(b)
			_keys[l] = b
		if ri == 2:
			row.add_child(_action_key(Loc.t("wgs_del"), kh, func(): erase()))


func _action_key(text: String, kh: float, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, kh))
	b.custom_minimum_size = Vector2(48, kh)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = 1.6
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 18)
	_slim(b)
	return b


## Keys keep the touch height but give up side padding so ten of them fit on a phone held upright.
func _slim(b: Button) -> void:
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := b.get_theme_stylebox(k)
		if sb != null:
			var c := sb.duplicate() as StyleBox
			c.content_margin_left = 2.0
			c.content_margin_right = 2.0
			b.add_theme_stylebox_override(k, c)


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
	_refresh()
	if str(s["status"]) != "play":
		_finish()


func _say(t: String) -> void:
	if _msg:
		_msg.text = t


func _refresh() -> void:
	if s.is_empty() or _board == null:
		return
	_board.queue_redraw()
	var n := (s["guesses"] as Array).size()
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
		var b: Button = _keys[l]
		var v := int(st.get(l, -1))
		match v:
			2:
				b.text = "[%s]" % l.to_upper()
				b.modulate = Color(0.6, 1.0, 0.65)
			1:
				b.text = "(%s)" % l.to_upper()
				b.modulate = Color(1.0, 0.9, 0.5)
			0:
				b.text = l.to_upper()
				b.modulate = Color(0.55, 0.55, 0.55, 0.8)
			_:
				b.text = l.to_upper()
				b.modulate = Color.WHITE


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
		var r := WG.finish_daily(int(Save.get_v("wg_streak", 0)), int(Save.get_v("wg_last_day", -1)), _today, _stats(), won, (s["guesses"] as Array).size())
		Save.set_v("wg_streak", int(r["streak"]))
		Save.set_v("wg_last_day", int(r["last_day"]))
		Save.set_v("wg_stats", r["stats"])
		_used_card = bool(r["used_card"])
	_show_result()


func _label_for_share() -> String:
	if str(s["mode"]) == "daily":
		var t := Time.get_date_dict_from_system()
		return Loc.t("wgs_share_day") % ("%02d/%02d/%d" % [int(t["day"]), int(t["month"]), int(t["year"])])
	return Loc.t("wgs_share_free")


func share_string() -> String:
	return WG.share_text(s, Loc.t("wgs_share_title"), _label_for_share())


func _show_result() -> void:
	if _right == null:
		_build_play()
	for ch in _right.get_children():
		_right.remove_child(ch)
		ch.queue_free()
	_keys = {}
	_hint.text = ""
	_row_line.text = ""
	var won := str(s["status"]) == "won"
	_status.text = Loc.t("wgs_mode_line_" + str(s["mode"]))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("wgs_win" if won else "wgs_lose"), 28, UI.GREEN if won else UI.RED))
	var e := WG.entry(int(s["idx"]))
	vb.add_child(UI.label(Loc.t("wgs_answer") % Loc.pick(e), 24, UI.INDIGO))
	if won:
		vb.add_child(UI.label(Loc.t("wgs_win_in") % (s["guesses"] as Array).size(), 20, UI.INK))
	if str(s["mode"]) == "daily":
		vb.add_child(UI.label(Loc.t("wgs_streak_now") % _streak_now(), 20, UI.INDIGO))
		if _used_card:
			vb.add_child(UI.label(Loc.t("wgs_card_just"), 18, UI.INK))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 4)
	learn.add_child(UI.label(Loc.t("wgs_learned"), 22, UI.RED))
	learn.add_child(UI.label(Loc.pick(WG.learned(s)), 20, UI.INK))
	learn.add_child(UI.label(Loc.t("wgs_draft"), 14, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	_msg = UI.label("", 18, UI.GREEN, HORIZONTAL_ALIGNMENT_LEFT, false)
	vb.add_child(_msg)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	_right.add_child(hb)
	if WEBSHARE.available():
		var sh := UI.button(Loc.t("wgs_share"), do_share, Vector2(0, 56))
		sh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(sh)
	var cp := UI.button(Loc.t("wgs_copy"), do_copy, Vector2(0, 56))
	cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(cp)
	var hb2 := HBoxContainer.new()
	hb2.add_theme_constant_override("separation", 8)
	_right.add_child(hb2)
	var again := UI.primary(UI.button(Loc.t("wgs_again"), func(): _start("free"), Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb2.add_child(again)
	var home := UI.button(Loc.t("wgs_home"), _show_home, Vector2(0, 56))
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb2.add_child(home)
	again.grab_focus()


func do_share() -> void:
	var r := WEBSHARE.share(share_string())
	if r == "":
		do_copy()
	else:
		_say(Loc.t("wgs_shared") if r == "shared" else Loc.t("wgs_copied"))


func do_copy() -> void:
	DisplayServer.clipboard_set(share_string())
	_say(Loc.t("wgs_copied"))
