extends Control
## "Ai la trieu phu Su" (history millionaire quiz): 12 multiple-choice questions, harder each time, a ladder of pretend gold,
## safe marks at question 4 and 8, and helplines: 50:50, audience, phone a friend, swap (+ second try in easy mode).
## Home = mode + start. Play = question + 4 answers (tap to pick, tap again to lock) + ladder drawn by one Control.
## Result = title (Tu tai ... Trang nguyen), gold, stars, record, share text and the "You just learned" notes.
## Header, start card and result card: game_shell.gd.
## Logic: src/core/millionaire_logic.gd. Data: src/data/millionaire.json (AI draft, needs a teacher's review).
## Save keys: mil_best {"n": int, "e": int}, mil_stars {"n","e": 0-3}, mil_easy (bool), mil_games (int).
## Keys: A-D or 1-4 pick an answer (press again to lock).
## Args: back (scene to return to, default "explore"), easy (bool), start (bool: skip the home screen), seed (int).

const Shell := preload("res://src/ui/game_shell.gd")
const ML := preload("res://src/core/millionaire_logic.gd")
const WS := preload("res://src/core/webshare.gd")
const BLINK_STEP := 0.18
const BLINK_TICKS := 6
const LL_ICON := {"aud": "people", "phone": "hand", "swap": "replay", "dip": "star"}


## The prize ladder: one drawn Control, 12 rows. Now = gold plate and arrow, won = green with a tick, safe marks = lozenge.
class Ladder extends Control:
	var s: Dictionary = {}
	static var _plate: StyleBoxFlat

	func _init() -> void:
		custom_minimum_size = Vector2(200, 150)
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if s.is_empty():
			return
		if _plate == null:
			_plate = UI.box(UI.LACQUER, UI.GOLD, UI.R_L, 2, 0)
		draw_style_box(_plate, Rect2(Vector2.ZERO, size))
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var rh := (size.y - 12.0) / ML.N
		var fsz := int(clampf(rh * 0.56, 11.0, 22.0))
		var cur := int(s["level"])
		var done := int(s["correct_n"])
		for i in ML.N:
			var row := ML.N - 1 - i
			var y := 6.0 + i * rh
			var safe := ML.SAFE.has(row + 1)
			var is_cur := row == cur and not bool(s["over"])
			var won := row < done
			if is_cur:
				draw_rect(Rect2(5, y + 1, size.x - 10, rh - 2), UI.GOLD)
			elif won:
				draw_rect(Rect2(5, y + 1, size.x - 10, rh - 2), Color(UI.GREEN, 0.8))
			var col := UI.INK if is_cur else (UI.PAPER_LIGHT if won else (UI.GOLD_LIGHT if safe else UI.PAPER_DARK))
			var c := Vector2(18, y + rh * 0.5)
			var k := minf(rh * 0.24, 7.0)
			if is_cur:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-k, -k), c + Vector2(k, 0), c + Vector2(-k, k)]), col)
			elif won:
				draw_polyline(PackedVector2Array([c + Vector2(-k, 0), c + Vector2(-k * 0.2, k * 0.8), c + Vector2(k, -k * 0.8)]), col, 2.5, true)
			elif safe:
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k), c + Vector2(k, 0), c + Vector2(0, k), c + Vector2(-k, 0)]), col)
			var base := y + (rh + font.get_ascent(fsz) - font.get_descent(fsz)) * 0.5
			draw_string(font, Vector2(30, base), str(row + 1), HORIZONTAL_ALIGNMENT_RIGHT, 28, fsz, col)
			var g: int = ML.LADDER[row]
			draw_string(font, Vector2(62, base), _fmt(g), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 76, fsz, col)

	func _fmt(n: int) -> String:
		var sep := "." if Loc.lang == "vi" else ","
		var t := str(n)
		var out := ""
		while t.length() > 3:
			out = sep + t.substr(t.length() - 3) + out
			t = t.substr(0, t.length() - 3)
		return t + out


## Audience bars: four columns with the percentage on top and the letter below.
class Chart extends Control:
	var pct: Array = []
	var gone: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(0, 82)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if pct.size() != 4:
			return
		var font: Font = UI.ACCESS.font(UI.FONT_STRONG, "strong")
		var w := size.x / 4.0
		var base := size.y - 26.0
		var top := 24.0
		for i in 4:
			var cx := (i + 0.5) * w
			var bw := minf(w * 0.5, 64.0)
			var removed: bool = gone.has(i)
			var hgt := (base - top) * float(pct[i]) / 100.0
			if not removed:
				draw_rect(Rect2(cx - bw * 0.5, base - hgt, bw, hgt), UI.INDIGO)
				draw_rect(Rect2(cx - bw * 0.5, base - hgt, bw, hgt), UI.INK, false, 2.0)
				draw_string(font, Vector2(cx - 40, base - hgt - 6.0), "%d%%" % int(pct[i]), HORIZONTAL_ALIGNMENT_CENTER, 80, 18, UI.INK)
			else:
				for lean: float in [-1.0, 1.0]:
					draw_line(Vector2(cx - 7.0 * lean, base - 21.0), Vector2(cx + 7.0 * lean, base - 7.0), UI.RED, 3.0, true)
			draw_string(font, Vector2(cx - 20, size.y - 4.0), "ABCD".substr(i, 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 20, UI.INK)
		draw_line(Vector2(0, base), Vector2(size.x, base), UI.INK, 2.0)


var args: Dictionary = {}
var s: Dictionary = {}
var easy := false
var _body: VBoxContainer
var _seed := 0
var _rng := RandomNumberGenerator.new()
var _ladder: Ladder
var _head: Label               # header plaque: question number, then what it is worth
var _worth: Label
var _safe: Control
var _qlabel: Label
var _scroll: ScrollContainer
var _info: VBoxContainer
var _msg: Label
var _answers: Array[Button] = []
var _bottom: HBoxContainer
var _learn: VBoxContainer
var _ll_btns: Dictionary = {}
var _walk_btn: Button
var _sel := -1
var _locked := false
var _revealed := false
var _walk_armed := false
var _blink: Timer
var _blink_n := 0
var _blink_pos := -1
var _share_msg: Label


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	easy = bool(args["easy"]) if args.has("easy") else bool(Save.get_v("mil_easy", false))
	var content := Shell.open(self, Loc.t("mil_title"), str(args.get("back", "explore")), {
		"help": Shell.steps([Loc.t("mil_intro"), Loc.t("mil_intro2"), Loc.t("mil_intro3")]),
		"on_help": func(open: bool): _blink.paused = open})  # a locked answer is not revealed under the help sheet
	_head = Shell.stat(content, "question")
	_worth = Shell.stat(content, "worth", "coin")
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	_blink = Timer.new()
	_blink.wait_time = BLINK_STEP
	_blink.one_shot = false
	_blink.autostart = false
	_blink.timeout.connect(_blink_tick)
	add_child(_blink)
	if ML.pool_size(Data.quiz) < 24:
		Shell.intro(_body, {"steps": [Loc.t("mil_empty")]})
		return
	if bool(args.get("start", false)):
		start_game()
	else:
		_show_home()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or s.is_empty() or _answers.is_empty():
		return
	var pos := -1
	if k.keycode >= KEY_A and k.keycode <= KEY_D:
		pos = k.keycode - KEY_A
	elif k.keycode >= KEY_1 and k.keycode <= KEY_4:
		pos = k.keycode - KEY_1
	if pos >= 0:
		choose(pos)
		get_viewport().set_input_as_handled()


func _clear() -> void:
	_blink.stop()
	_answers.clear()
	_ll_btns.clear()
	_ladder = null
	_safe = null
	_scroll = null
	_qlabel = null
	_info = null
	_msg = null
	_bottom = null
	_learn = null
	_walk_btn = null
	_share_msg = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _fmt(n: int) -> String:
	var sep := "." if Loc.lang == "vi" else ","
	var t := str(n)
	var out := ""
	while t.length() > 3:
		out = sep + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return t + out


func _gold(n: int) -> String:
	return Loc.t("mil_gold") % _fmt(n)


func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func _mk() -> String:
	return "e" if easy else "n"


## True when every visible button is at least 56 px tall (checked by the tests).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	s = {}
	var modes := VBoxContainer.new()
	modes.add_theme_constant_override("separation", UI.S3)
	for m in [true, false]:
		var mode_easy: bool = m
		var mb := UI.button(Loc.t("mil_mode_easy" if mode_easy else "mil_mode_normal"), func(): _set_mode(mode_easy), Vector2(120, 64))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		modes.add_child(UI.selected(mb, easy == mode_easy))
	var best := int(_map("mil_best").get(_mk(), 0))
	var st := int(_map("mil_stars").get(_mk(), 0))
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("mil_intro"), Loc.t("mil_intro2"), Loc.t("mil_intro3")]), "extra": modes, "wide": true,
		"best": (Loc.t("mil_best_line") % [_fmt(best), st]) if best > 0 else "",
		"seal": Shell.tier(best > 0, false, st, 3), "note": Loc.t("mil_draft"),
		"start_text": Loc.t("mil_start"), "start": start_game})


func _set_mode(mode_easy: bool) -> void:
	easy = mode_easy
	Save.set_v("mil_easy", easy)
	_show_home()


# ---- play ----------------------------------------------------------------------------------------

func start_game() -> void:
	_seed = int(args["seed"]) if args.has("seed") else _rng.randi()
	args.erase("seed")
	s = ML.new_game(Data.quiz, easy, _seed)
	_build_play()
	_show_question()


func _build_play() -> void:
	_clear()
	var low := get_viewport_rect().size.y < 600.0
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S4)
	_body.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", UI.S2 if low else UI.S3)
	row.add_child(left)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	left.add_child(_scroll)
	var room := MarginContainer.new()  # for focus rings and the lower edge of blocks
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for m: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(m[0]), m[1])
	_scroll.add_child(room)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	room.add_child(vb)
	var sheet := VBoxContainer.new()
	sheet.add_theme_constant_override("separation", UI.S2)
	_safe = UI.badge(Loc.t("mil_safe_mark"), "gold")
	_safe.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sheet.add_child(_safe)
	_qlabel = UI.heading("", UI.T_H3, UI.INK)
	_qlabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qlabel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_qlabel.custom_minimum_size.y = 40 if low else 72
	sheet.add_child(_qlabel)
	var inset := MarginContainer.new()
	for m: Array in [["left", 12], ["right", 12], ["top", 0], ["bottom", 0]]:
		inset.add_theme_constant_override("margin_" + str(m[0]), m[1])
	inset.add_child(sheet)
	vb.add_child(UI.panel(inset))
	_info = VBoxContainer.new()
	_info.visible = false
	vb.add_child(_info)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)
	for p in 4:
		var pos := p
		var b := UI.button("", func(): choose(pos), Vector2(0, 62 if low else 76))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(b)
		_answers.append(b)
	_msg = UI.heading("", UI.T_BODY, UI.INDIGO)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_learn = VBoxContainer.new()
	vb.add_child(_learn)
	_bottom = HBoxContainer.new()
	_bottom.add_theme_constant_override("separation", UI.S2)
	_msg.custom_minimum_size.y = 32
	left.add_child(_msg)  # outside the scroller: always in view
	left.add_child(_bottom)
	_ladder = Ladder.new()
	_ladder.s = s
	row.add_child(_ladder)


func _say(text: String, ink: Color = UI.INDIGO) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", ink)


func _clear_children(n: Node) -> void:
	for ch in n.get_children():
		n.remove_child(ch)
		ch.queue_free()


func _show_question() -> void:
	_sel = -1
	_locked = false
	_revealed = false
	_walk_armed = false
	_blink.stop()
	var lv := int(s["level"])
	var words := (Loc.t("mil_q_head") % [lv + 1, _gold(ML.LADDER[lv])]).split(" · ")
	_head.text = words[0]
	_worth.text = words[1]
	_safe.visible = ML.SAFE.has(lv + 1)
	_qlabel.text = Loc.pick(ML.question(s)["q"])
	_clear_children(_info)
	_info.visible = false
	_clear_children(_learn)
	_say("")
	_scroll.scroll_vertical = 0
	for p in 4:
		_refresh_answer(p)
	_build_bottom(false)
	_ladder.s = s
	_ladder.queue_redraw()


func _refresh_answer(p: int, mark: String = "") -> void:
	var b := _answers[p]
	var gone := ML.is_removed(s, p)
	var txt := "%s. %s" % [ML.letter(p), Loc.pick(ML.choice(s, p))]
	b.text = ("✗ " + txt) if gone else ((mark + " " + txt) if mark in ["✓", "✗"] else txt)
	b.disabled = gone
	UI.selected(b, mark == "▶")
	_paint(b, {"✓": "jade", "✗": "red"}.get(mark, ""))


## Green or red face that also shows on a button that can no longer be pressed; "" takes it off.
func _paint(b: Button, tone_name: String) -> void:
	if b.has_meta("plain"):
		var plain: Array = b.get_meta("plain")
		b.remove_meta("plain")
		for i in 2:
			var face: String = ["normal", "disabled"][i]
			if plain[i] == null:
				b.remove_theme_stylebox_override(face)
			else:
				b.add_theme_stylebox_override(face, plain[i])
		b.remove_theme_color_override("font_disabled_color")
	if tone_name == "":
		return
	var was: Array = []
	for face: String in ["normal", "disabled"]:
		was.append(b.get_theme_stylebox(face) if b.has_theme_stylebox_override(face) else null)
	b.set_meta("plain", was)
	UI.tone(b, tone_name)
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	b.add_theme_color_override("font_disabled_color", UI.INK)


func _build_bottom(reveal: bool, can_next: bool = false) -> void:
	_clear_children(_bottom)
	_ll_btns.clear()
	_walk_btn = null
	if reveal:
		var nb := UI.primary(UI.button(Loc.t("mil_next" if can_next else "mil_see_result"), _after_reveal, Vector2(0, 60)))
		nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_bottom.add_child(nb)
		nb.grab_focus()
		return
	for ll: String in ML.lifelines(easy):
		var key := ll
		var avail := ML.available(s, ll)
		var lname := Loc.t("mil_ll_" + ll)
		var b := UI.button_icon(str(LL_ICON.get(ll, "")), lname if avail else Loc.t("mil_ll_used") % lname, func(): use_helpline(key), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
		b.tooltip_text = Loc.t("mil_ll_hint_" + ll)
		b.disabled = not avail
		_bottom.add_child(b)
		_ll_btns[ll] = b
	_walk_btn = UI.tone(UI.button(Loc.t("mil_walk"), walk_now, Vector2(0, 60)), "gold")
	_walk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_walk_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_walk_btn.add_theme_font_size_override("font_size", UI.fs(UI.T_CAPTION))
	_bottom.add_child(_walk_btn)


## Pick (first tap) / lock (second tap) the answer at position pos. `instant` skips the blink (tests).
func choose(pos: int, instant: bool = false) -> void:
	if s.is_empty() or bool(s["over"]) or _locked or _revealed or pos < 0 or pos > 3 or ML.is_removed(s, pos):
		return
	_walk_armed = false
	if _sel != pos and not instant:
		if _sel >= 0:
			_refresh_answer(_sel)
		_sel = pos
		_refresh_answer(pos, "▶")
		_say(Loc.t("mil_tap_again") % ML.letter(pos))
		Sfx.play("click")
		return
	_sel = pos
	_locked = true
	_say(Loc.t("mil_locked") % ML.letter(pos))
	if instant:
		_resolve(pos)
		return
	_blink_pos = pos
	_blink_n = 0
	_blink.start()


func _blink_tick() -> void:
	_blink_n += 1
	if _blink_pos < 0 or _blink_pos > 3:
		_blink.stop()
		return
	if not UI.ACCESS.reduce_motion():
		UI.selected(_answers[_blink_pos], _blink_n % 2 == 0)
	if _blink_n >= BLINK_TICKS:
		_blink.stop()
		_resolve(_blink_pos)


func _resolve(pos: int) -> void:
	var cpos := ML.correct_pos(s)
	var r := ML.answer(s, pos)
	_locked = false
	if r == "retry":
		_sel = -1
		Sfx.play("bad")
		_refresh_answer(pos, "✗")
		_answers[pos].disabled = true
		_say(Loc.t("mil_retry"), UI.RED)
		_build_bottom(false)
		return
	_revealed = true
	_sel = -1
	_refresh_answer(cpos, "✓")
	for b in _answers:
		b.disabled = true
	var ex: Dictionary = ML.question(s)["explain"]
	_clear_children(_learn)
	if r == "correct" or r == "won":
		Sfx.play("win")
		var pz := ML.prize_now(s)
		var words := Loc.t("mil_ok") % _fmt(pz)
		if ML.SAFE.has(int(s["correct_n"])):
			words += "\n" + Loc.t("mil_safe_got") % _gold(pz)
		_say(words, UI.GREEN)
		Shell.bump(_worth)
	else:
		Sfx.play("lose")
		_refresh_answer(pos, "✗")
		_answers[pos].disabled = true
		_say(Loc.t("mil_bad") % ("%s. %s" % [ML.letter(cpos), Loc.pick(ML.choice(s, cpos))]), UI.RED)
	var pn := VBoxContainer.new()
	pn.add_theme_constant_override("separation", UI.S1)
	pn.add_child(UI.heading(Loc.t("mil_learned"), UI.T_BODY))
	pn.add_child(UI.label(Loc.pick(ex), UI.T_BODY, UI.INK))
	var card := UI.card(pn)
	_learn.add_child(card)
	UI.enter(card)
	_build_bottom(true, r == "correct")
	_ladder.queue_redraw()
	_show_learn.call_deferred()
	if r == "wrong" or r == "won":
		_finish_save()


## Short screens: bring the answer and the note into view.
func _show_learn() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if _scroll != null and _learn.get_child_count() > 0:
		_scroll.ensure_control_visible(_learn)


func _after_reveal() -> void:
	if bool(s["over"]):
		_show_result()
		return
	ML.next(s)
	_show_question()


func walk_now() -> void:
	if s.is_empty() or bool(s["over"]) or _locked or _revealed:
		return
	if not _walk_armed:
		_walk_armed = true
		_say(Loc.t("mil_walk_ask") % _fmt(ML.prize_now(s)))
		return
	ML.walk(s)
	_finish_save()
	_show_result()


func use_helpline(ll: String) -> void:
	if s.is_empty() or bool(s["over"]) or _locked or _revealed or not ML.available(s, ll):
		return
	_walk_armed = false
	if _sel >= 0:
		_refresh_answer(_sel)
	_sel = -1
	match ll:
		"fifty":
			ML.fifty(s)
			for p in 4:
				_refresh_answer(p)
		"aud":
			var pct := ML.audience(s)
			var ch := Chart.new()
			ch.pct = pct
			ch.gone = (s["removed"] as Array).duplicate()
			_tell(Loc.t("mil_aud_title"), ch)
		"phone":
			var r := ML.phone(s)
			var fr := _friend(str(r["who"]))
			var line: Dictionary = fr.get("sure" if bool(r["sure"]) else "unsure", {})
			_tell(Loc.t("mil_phone_title") % [Loc.pick(fr.get("name", "")), Loc.pick(fr.get("role", ""))],
				UI.label(Loc.pick(line) % ML.letter(int(r["pick"])), UI.T_BODY, UI.INK))
		"swap":
			ML.swap(s)
			_show_question()
			_say(Loc.t("mil_swapped"))
			return
		"dip":
			ML.dip(s)
			_say(Loc.t("mil_dip_on"))
	Sfx.play("click")
	_build_bottom(false)


## What a helpline says, between the question and the answers.
func _tell(title: String, what: Control) -> void:
	_clear_children(_info)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S1)
	vb.add_child(UI.label(title, UI.T_CAPTION, UI.INDIGO))
	vb.add_child(what)
	var card := UI.card(vb, "indigo")
	_info.add_child(card)
	_info.visible = true
	UI.enter(card)


func _friend(id: String) -> Dictionary:
	for f: Dictionary in ML.characters():
		if str(f.get("id", "")) == id:
			return f
	return {}


# ---- result --------------------------------------------------------------------------------------

var _saved_new_best := false


func _finish_save() -> void:
	var k := _mk()
	var prize := ML.final_prize(s)
	var best := _map("mil_best").duplicate()
	var stars := _map("mil_stars").duplicate()
	_saved_new_best = prize > int(best.get(k, 0))
	if _saved_new_best:
		best[k] = prize
	stars[k] = maxi(int(stars.get(k, 0)), ML.stars(s))
	Save.set_v("mil_best", best)
	Save.set_v("mil_stars", stars)
	Save.set_v("mil_games", int(Save.get_v("mil_games", 0)) + 1)


func _share_text() -> String:
	var rk := ML.rank_key(s)
	return Loc.t("mil_share_text") % [Loc.t("mil_rank_%d" % rk), ML.banked_n(s), _fmt(ML.final_prize(s))]


func _show_result() -> void:
	_clear()
	var reason := str(s["reason"])
	var prize := ML.final_prize(s)
	var won := reason != "wrong" and prize > 0
	var stats: Array = ["[b]%s[/b]" % (Loc.t("mil_rank_line") % Loc.t("mil_rank_%d" % ML.rank_key(s))), Loc.t("mil_res_count") % int(s["correct_n"])]
	if reason == "wrong":
		var fl := ML.floor_n(int(s["correct_n"]))
		stats.append((Loc.t("mil_res_floor") % _gold(ML.prize_of(fl))) if fl > 0 else Loc.t("mil_res_floor0"))
	var best := int(_map("mil_best").get(_mk(), 0))
	var new_best := _saved_new_best and prize > 0
	var learn: Array = []
	if reason == "wrong":
		learn.append((s["missed"] as Dictionary)["explain"])
	for ex in (s["learned"] as Array):
		if learn.size() < 2 and not learn.has(ex):
			learn.append(ex)
	learn.append(Loc.t("mil_rank_note"))
	_share_msg = UI.label("", UI.T_CAPTION, UI.INDIGO)
	_share_msg.visible = false
	# prizes from 1000 up are whole thousands: those count up in front of ".000"
	var big := prize >= 1000
	Shell.finish(_body, {"won": won, "head": Loc.t("mil_res_won" if reason == "won" else ("mil_res_walk" if reason == "walk" else "mil_res_wrong")),
		"score": prize / 1000 if big else prize, "score_fmt": Loc.t("mil_gold") % ("%d" + _fmt(1000).substr(1) if big else "%d"),
		"stars": ML.stars(s), "new_best": new_best,
		"best": Loc.t("mil_new_best") if new_best else ((Loc.t("mil_best_line") % [_fmt(best), int(_map("mil_stars").get(_mk(), 0))]) if best > 0 else ""),
		"stats": stats, "learn_title": Loc.t("mil_learned"), "learn": learn, "body": _share_msg, "note": Loc.t("mil_draft"),
		"buttons": [[Loc.t("mil_menu"), _show_home, "quiet"], [Loc.t("mil_share"), share_result, ""], [Loc.t("mil_again"), start_game, "primary"]]})


func share_result() -> void:
	if s.is_empty():
		return
	var r := WS.share(_share_text())
	if _share_msg == null:
		return
	_share_msg.visible = true
	if r == "shared":
		_share_msg.text = Loc.t("mil_shared")
	elif r == "copied":
		_share_msg.text = Loc.t("mil_copied")
	else:
		_share_msg.text = Loc.t("mil_share_note")
