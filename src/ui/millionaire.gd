extends Control
## "Ai la trieu phu Su" (history millionaire quiz): 12 multiple-choice questions, harder each time, a ladder of pretend gold,
## safe marks at question 4 and 8, and helplines: 50:50, audience, phone a friend, swap (+ second try in easy mode).
## Home = mode + start. Play = question + 4 answers (tap to pick, tap again to lock) + ladder drawn by one Control.
## Result = title (Tu tai ... Trang nguyen), gold, stars, record, share text and the "You just learned" notes.
## Logic: src/core/millionaire_logic.gd. Data: src/data/millionaire.json (AI draft, needs a teacher's review).
## Save keys: mil_best {"n": int, "e": int}, mil_stars {"n","e": 0-3}, mil_easy (bool), mil_games (int).
## Keys: A-D or 1-4 pick an answer (press again to lock).
## Args: back (scene to return to, default "explore"), easy (bool), start (bool: skip the home screen), seed (int).

const ML := preload("res://src/core/millionaire_logic.gd")
const WS := preload("res://src/core/webshare.gd")
const BLINK_STEP := 0.18
const BLINK_TICKS := 6

const C_GOLD := Color("d9a12b")
const C_NAVY := Color("2b3a67")
const C_OK := Color("3f6b3a")
const C_BAD := Color("b8321f")


## The prize ladder: one drawn Control, 12 rows, the current one highlighted.
class Ladder extends Control:
	var s: Dictionary = {}

	func _init() -> void:
		custom_minimum_size = Vector2(150, 150)
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if s.is_empty():
			return
		var font := get_theme_default_font()
		var rh := size.y / ML.N
		var fsz := int(clampf(rh * 0.68, 11.0, 19.0))
		var cur := int(s["level"])
		var done := int(s["correct_n"])
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.07, 0.05, 0.9))
		for i in ML.N:
			var row := ML.N - 1 - i
			var y := i * rh
			var safe := ML.SAFE.has(row + 1)
			var is_cur := row == cur and not bool(s["over"])
			if is_cur:
				draw_rect(Rect2(2, y + 1, size.x - 4, rh - 2), C_GOLD)
			elif row < done:
				draw_rect(Rect2(2, y + 1, size.x - 4, rh - 2), Color(0.25, 0.42, 0.22, 0.75))
			var col := Color(0.12, 0.07, 0.03) if is_cur else (Color.WHITE if row < done else (Color("f0c860") if safe else Color(0.85, 0.82, 0.75)))
			var mark := "▶" if is_cur else ("✓" if row < done else ("◆" if safe else " "))
			var txt := "%s %2d" % [mark, row + 1]
			var base := y + (rh + font.get_ascent(fsz) - font.get_descent(fsz)) * 0.5
			draw_string(font, Vector2(8, base), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)
			var g: int = ML.LADDER[row]
			draw_string(font, Vector2(8, base), _fmt(g), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16, fsz, col)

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
		custom_minimum_size = Vector2(0, 118)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if pct.size() != 4:
			return
		var font := get_theme_default_font()
		var w := size.x / 4.0
		var base := size.y - 26.0
		var top := 24.0
		for i in 4:
			var cx := (i + 0.5) * w
			var bw := minf(w * 0.5, 54.0)
			var removed: bool = gone.has(i)
			var hgt := (base - top) * float(pct[i]) / 100.0
			if not removed:
				draw_rect(Rect2(cx - bw * 0.5, base - hgt, bw, hgt), C_NAVY)
				draw_rect(Rect2(cx - bw * 0.5, base - hgt, bw, hgt), C_GOLD, false, 2.0)
			var lab := "✗" if removed else "%d%%" % int(pct[i])
			draw_string(font, Vector2(cx - 40, base - hgt - 6.0), lab, HORIZONTAL_ALIGNMENT_CENTER, 80, 18, Color(0.2, 0.12, 0.05))
			draw_string(font, Vector2(cx - 20, size.y - 4.0), "ABCD".substr(i, 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Color(0.2, 0.12, 0.05))
		draw_line(Vector2(0, base), Vector2(size.x, base), Color(0.2, 0.12, 0.05), 2.0)


var args: Dictionary = {}
var s: Dictionary = {}
var easy := false
var _body: VBoxContainer
var _seed := 0
var _rng := RandomNumberGenerator.new()
var _ladder: Ladder
var _head: Label
var _qlabel: Label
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
	var content := UI.page(self, Loc.t("mil_title"), str(args.get("back", "explore")))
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
		_body.add_child(UI.label(Loc.t("mil_empty"), 26, UI.RED))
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
	_head = null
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


func _scroll_page() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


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
	var vb := _scroll_page()
	vb.add_child(UI.label(Loc.t("mil_intro"), 22, UI.INK))
	vb.add_child(UI.label(Loc.t("mil_intro2"), 20, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("mil_intro3"), 20, Color(UI.INK, 0.85)))
	vb.add_child(UI.label(Loc.t("mil_mode"), 22, UI.INDIGO))
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 10)
	vb.add_child(mrow)
	for m in [true, false]:
		var mode_easy: bool = m
		var sel := easy == mode_easy
		var txt := Loc.t("mil_mode_easy" if mode_easy else "mil_mode_normal")
		var mb := UI.button(("[x] " if sel else "[ ] ") + txt, func(): _set_mode(mode_easy), Vector2(0, 60))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mb.modulate = Color(1.0, 0.88, 0.45) if sel else Color.WHITE
		vb.get_child(vb.get_child_count() - 1).add_child(mb)
	var best := int(_map("mil_best").get(_mk(), 0))
	var st := int(_map("mil_stars").get(_mk(), 0))
	var line := (Loc.t("mil_best_line") % [_fmt(best), st]) if best > 0 else Loc.t("mil_no_best")
	vb.add_child(UI.label(line, 22, UI.INDIGO))
	var go := UI.primary(UI.button(Loc.t("mil_start"), start_game, Vector2(0, 64)))
	vb.add_child(go)
	vb.add_child(UI.label(Loc.t("mil_draft"), 16, Color(UI.INK, 0.7)))
	go.grab_focus()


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
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	_head = UI.label("", 20, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	left.add_child(_head)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	_qlabel = UI.label("", 22, UI.INK)
	vb.add_child(_qlabel)
	_info = VBoxContainer.new()
	_info.add_theme_constant_override("separation", 4)
	vb.add_child(_info)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)
	for p in 4:
		var pos := p
		var b := UI.button("", func(): choose(pos), Vector2(0, 62))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(b)
		_answers.append(b)
	_msg = UI.label("", 20, UI.INDIGO)
	vb.add_child(_msg)
	_learn = VBoxContainer.new()
	_learn.add_theme_constant_override("separation", 4)
	vb.add_child(_learn)
	_bottom = HBoxContainer.new()
	_bottom.add_theme_constant_override("separation", 6)
	left.add_child(_bottom)
	_ladder = Ladder.new()
	_ladder.s = s
	row.add_child(_ladder)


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
	_head.text = Loc.t("mil_q_head") % [lv + 1, _gold(ML.LADDER[lv])]
	if ML.SAFE.has(lv + 1):
		_head.text += "  ◆ " + Loc.t("mil_safe_mark")
	_qlabel.text = Loc.pick(ML.question(s)["q"])
	_clear_children(_info)
	_clear_children(_learn)
	_msg.text = ""
	for p in 4:
		_refresh_answer(p)
	_build_bottom(false)
	_ladder.s = s
	_ladder.queue_redraw()


func _refresh_answer(p: int, mark: String = "") -> void:
	var b := _answers[p]
	var gone := ML.is_removed(s, p)
	var txt := "%s. %s" % [ML.letter(p), Loc.pick(ML.choice(s, p))]
	b.text = ("✗ " + txt) if gone else ((mark + " " + txt) if mark != "" else txt)
	b.disabled = gone
	b.modulate = Color.WHITE
	if mark == "✓":
		b.modulate = Color(0.6, 1.0, 0.6)
	elif mark == "✗":
		b.modulate = Color(1.0, 0.65, 0.6)
	elif mark == "▶":
		b.modulate = Color(1.0, 0.88, 0.45)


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
		var b := UI.button(lname if avail else Loc.t("mil_ll_used") % lname, func(): use_helpline(key), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.tooltip_text = Loc.t("mil_ll_hint_" + ll)
		b.disabled = not avail
		_bottom.add_child(b)
		_ll_btns[ll] = b
	_walk_btn = UI.button(Loc.t("mil_walk"), walk_now, Vector2(0, 56))
	_walk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_walk_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
		_msg.text = Loc.t("mil_tap_again") % ML.letter(pos)
		Sfx.play("click")
		return
	_sel = pos
	_locked = true
	_msg.text = Loc.t("mil_locked") % ML.letter(pos)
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
	_answers[_blink_pos].modulate = Color(1.0, 0.88, 0.45) if _blink_n % 2 == 1 else Color(1.0, 1.0, 1.0)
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
		_msg.text = Loc.t("mil_retry")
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
		_msg.text = Loc.t("mil_ok") % _fmt(pz)
		if ML.SAFE.has(int(s["correct_n"])):
			_msg.text += "\n" + Loc.t("mil_safe_got") % _gold(pz)
	else:
		Sfx.play("lose")
		_refresh_answer(pos, "✗")
		_answers[pos].disabled = true
		_msg.text = Loc.t("mil_bad") % ("%s. %s" % [ML.letter(cpos), Loc.pick(ML.choice(s, cpos))])
	var pn := VBoxContainer.new()
	pn.add_theme_constant_override("separation", 4)
	pn.add_child(UI.label(Loc.t("mil_learned"), 22, UI.RED))
	pn.add_child(UI.label(Loc.pick(ex), 20, UI.INK))
	_learn.add_child(UI.panel(pn))
	_build_bottom(true, r == "correct")
	_ladder.queue_redraw()
	if r == "wrong" or r == "won":
		_finish_save()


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
		_msg.text = Loc.t("mil_walk_ask") % _fmt(ML.prize_now(s))
		return
	ML.walk(s)
	_finish_save()
	_show_result()


func use_helpline(ll: String) -> void:
	if s.is_empty() or bool(s["over"]) or _locked or _revealed or not ML.available(s, ll):
		return
	_walk_armed = false
	_sel = -1
	match ll:
		"fifty":
			ML.fifty(s)
			for p in 4:
				_refresh_answer(p)
		"aud":
			var pct := ML.audience(s)
			_clear_children(_info)
			var ch := Chart.new()
			ch.pct = pct
			ch.gone = (s["removed"] as Array).duplicate()
			var pn := VBoxContainer.new()
			pn.add_child(UI.label(Loc.t("mil_aud_title"), 20, UI.INDIGO))
			pn.add_child(ch)
			_info.add_child(UI.panel(pn))
		"phone":
			var r := ML.phone(s)
			var fr := _friend(str(r["who"]))
			_clear_children(_info)
			var pn2 := VBoxContainer.new()
			pn2.add_theme_constant_override("separation", 4)
			pn2.add_child(UI.label(Loc.t("mil_phone_title") % [Loc.pick(fr.get("name", "")), Loc.pick(fr.get("role", ""))], 18, UI.INDIGO))
			var line: Dictionary = fr.get("sure" if bool(r["sure"]) else "unsure", {})
			pn2.add_child(UI.label(Loc.pick(line) % ML.letter(int(r["pick"])), 22, UI.INK))
			_info.add_child(UI.panel(pn2))
		"swap":
			ML.swap(s)
			_show_question()
			_msg.text = Loc.t("mil_swapped")
			return
		"dip":
			ML.dip(s)
			_msg.text = Loc.t("mil_dip_on")
	Sfx.play("click")
	_build_bottom(false)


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
	var vb := _scroll_page()
	vb.add_theme_constant_override("separation", 8)
	var title_key := "mil_res_won" if reason == "won" else ("mil_res_walk" if reason == "walk" else "mil_res_wrong")
	vb.add_child(UI.label(Loc.t(title_key), 32, UI.GREEN if reason != "wrong" else UI.RED))
	var star_row := UI.stars(ML.stars(s), 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	var rk := ML.rank_key(s)
	vb.add_child(UI.label(Loc.t("mil_rank_line") % Loc.t("mil_rank_%d" % rk), 28, UI.INDIGO))
	var line := Loc.t("mil_res_prize") % _fmt(ML.final_prize(s))
	if _saved_new_best and ML.final_prize(s) > 0:
		line += " · " + Loc.t("mil_new_best")
	vb.add_child(UI.label(line, 24, UI.INK))
	var cn := int(s["correct_n"])
	vb.add_child(UI.label(Loc.t("mil_res_count") % cn, 20, Color(UI.INK, 0.85)))
	if reason == "wrong":
		var fl := ML.floor_n(cn)
		vb.add_child(UI.label((Loc.t("mil_res_floor") % _gold(ML.prize_of(fl))) if fl > 0 else Loc.t("mil_res_floor0"), 20, UI.INK))
	var best := int(_map("mil_best").get(_mk(), 0))
	vb.add_child(UI.label(Loc.t("mil_best_line") % [_fmt(best), int(_map("mil_stars").get(_mk(), 0))], 20, UI.INDIGO))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("mil_learned"), 24, UI.RED))
	var notes: Array = []
	if reason == "wrong":
		notes.append((s["missed"] as Dictionary)["explain"])
	for ex in (s["learned"] as Array):
		if notes.size() < 2 and not notes.has(ex):
			notes.append(ex)
	for ex in notes:
		learn.add_child(UI.label(Loc.pick(ex), 22, UI.INK))
	learn.add_child(UI.label(Loc.t("mil_rank_note"), 18, Color(UI.INK, 0.85)))
	learn.add_child(UI.label(Loc.t("mil_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	_share_msg = UI.label("", 18, UI.INDIGO)
	vb.add_child(_share_msg)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("mil_again"), start_game, Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	var sh := UI.button(Loc.t("mil_share"), share_result, Vector2(0, 56))
	sh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sh)
	var ex2 := UI.button(Loc.t("mil_menu"), _show_home, Vector2(0, 56))
	ex2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ex2)
	again.grab_focus()


func share_result() -> void:
	if s.is_empty():
		return
	var r := WS.share(_share_text())
	if _share_msg == null:
		return
	if r == "shared":
		_share_msg.text = Loc.t("mil_shared")
	elif r == "copied":
		_share_msg.text = Loc.t("mil_copied")
	else:
		_share_msg.text = Loc.t("mil_share_note")
