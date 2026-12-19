extends Control
## "Noi chu lich su" (history word chain): you and the machine take turns saying a history name; the first word of
## your name must be the last word of the name before it. Home = rules + level (easy / normal / hard).
## Play = one drawn strip (_draw: last names, the word to link with, the time bar), 4-6 answer buttons or a text box,
## and a side column (Type / Quit). The clock is a Timer (0.25 s); there is no _process. Result: stars, longest chain, notes.
## Logic: src/core/word_chain_logic.gd. Data: src/data/word_chain.json (AI draft, needs a teacher's review).
## Save keys: wc_best {"easy|normal|hard": names chained}, wc_stars {same keys: 0-3}, wc_mode (0-2).
## Keys: 1-6 pick the answer buttons, Enter sends typed text.
## Args: back (scene to return to, default "explore"), mode (int 0-2: start a game at once).

const WC := preload("res://src/core/word_chain_logic.gd")
const TICK := 0.25

const C_CARD := Color("fbf3dc")
const C_CARD_ME := Color("e3efd6")
const C_BAR := Color("3f6b3a")
const C_BAR_LOW := Color("b8321f")


## The drawn strip. Shows the last three names (the newest in the middle of the eye), the word to link with and the time.
class Strip extends Control:
	var s: Dictionary = {}
	var msg := ""
	var msg_bad := false

	func _init() -> void:
		custom_minimum_size = Vector2(260, 118)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _fit(font: Font, text: String, max_w: float, start: int) -> int:
		var fsz := start
		while fsz > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > max_w:
			fsz -= 1
		return fsz

	func _draw() -> void:
		if s.is_empty():
			return
		var font := get_theme_default_font()
		var w := size.x
		var chain: Array = s["chain"]
		var who: Array = s["who"]
		var show_n := mini(3, chain.size())
		var gap := 8.0
		var cw := (w - gap * (show_n - 1)) / show_n
		var ch := 56.0
		for k in show_n:
			var at := chain.size() - show_n + k
			var mine: bool = who[at] == "p"
			var r := Rect2(k * (cw + gap), 0, cw, ch)
			var newest := k == show_n - 1
			draw_rect(r, C_CARD_ME if mine else C_CARD)
			draw_rect(r, UI.INK if newest else Color(UI.INK, 0.35), false, 3.0 if newest else 1.5)
			var tag := Loc.t("wc_you" if mine else "wc_machine")
			draw_string(font, Vector2(r.position.x + 8, r.position.y + 15), tag, HORIZONTAL_ALIGNMENT_LEFT, cw - 16, 13, Color(UI.INK, 0.7))
			var text := WC.name_of(chain[at])
			var fsz := _fit(font, text, cw - 16, 20)
			var ps := text.rfind(" ")
			var head := text.substr(0, ps + 1) if ps >= 0 else ""
			var tail := text.substr(ps + 1) if ps >= 0 else text
			var base := Vector2(r.position.x + 8, r.position.y + 42)
			var col := Color(UI.INK, 1.0 if newest else 0.6)
			draw_string(font, base, head, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)
			var hw := font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var tw := font.get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			draw_string(font, base + Vector2(hw, 0), tail, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, UI.RED if newest else Color(UI.RED, 0.6))
			draw_line(base + Vector2(hw, 4), base + Vector2(hw + tw, 4), UI.RED if newest else Color(UI.RED, 0.6), 2.0)
		# the line below: what to do now (or the last message)
		var line_y := ch + 28.0
		var need := WC.name_of(chain.back())
		var text2: String
		var col2 := UI.INDIGO
		if msg != "":
			text2 = msg
			col2 = UI.RED if msg_bad else UI.GREEN
		elif bool(s["over"]):
			text2 = ""
		elif str(s["turn"]) == "p":
			var lk := need.substr(need.rfind(" ") + 1)
			text2 = Loc.t("wc_need") % lk
		else:
			text2 = Loc.t("wc_thinking")
		var f2 := _fit(font, text2, w, 22)
		draw_string(font, Vector2(0, line_y), text2, HORIZONTAL_ALIGNMENT_LEFT, w, f2, col2)
		# time bar (numbers too, not only colour)
		var total := float(WC.SECONDS[int(s["mode"])] * WC.TICKS_PER_SEC)
		var frac := clampf(float(s["left"]) / total, 0.0, 1.0) if str(s["turn"]) == "p" else 1.0
		var by := line_y + 12.0
		var label_w := 64.0
		var bar := Rect2(0, by, w - label_w, 16)
		draw_rect(bar, Color(UI.INK, 0.12))
		var low := frac < 0.34 and str(s["turn"]) == "p"
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), C_BAR_LOW if low else C_BAR)
		draw_rect(bar, Color(UI.INK, 0.6), false, 2.0)
		if str(s["turn"]) == "p":
			draw_string(font, Vector2(w - label_w + 8, by + 14), Loc.t("wc_secs") % WC.seconds_left(s), HORIZONTAL_ALIGNMENT_LEFT, label_w - 8, 16, UI.RED if low else UI.INK)


var args: Dictionary = {}
var s: Dictionary = {}
var mode := 1
var _body: VBoxContainer
var _strip: Strip
var _timer: Timer
var _holder: VBoxContainer          # the answer grid or the text box
var _type_btn: Button
var _edit: LineEdit
var _typing := false
var _shown := 0                      # chain length the answer buttons were built for
var _msg_ticks := 0
var _over := false
var _seed := 0
var _rng := RandomNumberGenerator.new()
var _btns: Array = []


func _ready() -> void:
	Sfx.music("story")
	_rng.randomize()
	mode = clampi(int(args["mode"]) if args.has("mode") else int(Save.get_v("wc_mode", 1)), 0, 2)
	var content := UI.page(self, Loc.t("wc_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	_timer = Timer.new()
	_timer.wait_time = TICK
	_timer.one_shot = false
	_timer.autostart = false
	_timer.timeout.connect(_tick)
	add_child(_timer)
	if WC.size() < 20:
		_body.add_child(UI.label(Loc.t("wc_empty"), 26, UI.RED))
		return
	if args.has("mode"):
		start(mode)
	else:
		_show_home()


func _notification(what: int) -> void:
	if _timer == null:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_timer.stop()   # the clock never runs while the tab or app is in the background
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and _strip != null and not _over and not s.is_empty():
		_timer.start()


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or _strip == null or _over or _typing:
		return
	var n := k.keycode - KEY_1
	if n >= 0 and n < _btns.size():
		var b: Button = _btns[n]
		if not b.disabled:
			b.pressed.emit()
			get_viewport().set_input_as_handled()


func _clear() -> void:
	_timer.stop()
	_strip = null
	_holder = null
	_type_btn = null
	_edit = null
	_btns = []
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---- progress ------------------------------------------------------------------------------------

func _map(k: String) -> Dictionary:
	var d: Variant = Save.get_v(k, {})
	return d if d is Dictionary else {}


func best_of(m: int) -> int:
	return int(_map("wc_best").get(WC.key(m), 0))


func stars_of(m: int) -> int:
	return int(_map("wc_stars").get(WC.key(m), 0))


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	_over = false
	s = {}
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(UI.label(Loc.t("wc_intro"), 22, UI.INK))
	var rules := VBoxContainer.new()
	rules.add_theme_constant_override("separation", 6)
	rules.add_child(UI.label(Loc.t("wc_rules_title"), 24, UI.RED))
	for k in ["wc_rule1", "wc_rule2", "wc_rule3", "wc_rule4"]:
		rules.add_child(UI.label(Loc.t(k), 19, UI.INK))
	vb.add_child(UI.panel(rules))
	vb.add_child(UI.label(Loc.t("wc_mode"), 22, UI.INDIGO))
	for m in 3:
		var mm: int = m
		var sel := mode == mm
		var txt := Loc.t("wc_mode_" + WC.MODES[mm])
		var mb := UI.button(("[x] " if sel else "[ ] ") + txt, func(): _set_mode(mm), Vector2(0, 56))
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mb.modulate = Color(1.0, 0.88, 0.45) if sel else Color.WHITE
		vb.add_child(mb)
	vb.add_child(UI.label(Loc.t("wc_progress") % [best_of(0), best_of(1), best_of(2)], 19, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("wc_stars_line") % [stars_of(0), stars_of(1), stars_of(2)], 19, UI.INDIGO))
	vb.add_child(UI.label(Loc.t("wc_bank_line") % WC.size(), 17, Color(UI.INK, 0.75)))
	vb.add_child(UI.label(Loc.t("wc_draft"), 15, Color(UI.INK, 0.7)))
	var go := UI.primary(UI.button(Loc.t("wc_start"), func(): start(mode), Vector2(0, 56)))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(go)
	go.grab_focus()


func _set_mode(m: int) -> void:
	mode = m
	Save.set_v("wc_mode", mode)
	_show_home()


## True when every visible button is at least 56 px tall (checked by the tests at both screen sizes).
func _buttons_ok() -> bool:
	for b in find_children("*", "Button", true, false):
		if (b as Button).visible and (b as Button).size.y < 55.0:
			return false
	return true


# ---- play ----------------------------------------------------------------------------------------

## Start a new game at difficulty m.
func start(m: int) -> void:
	mode = clampi(m, 0, 2)
	Save.set_v("wc_mode", mode)
	_seed = _rng.randi()
	_build_play()
	_new_game()


func restart() -> void:
	start(mode)


func _build_play() -> void:
	_clear()
	_typing = false
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	row.add_child(left)
	_strip = Strip.new()
	left.add_child(_strip)
	_holder = VBoxContainer.new()
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_holder)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(150, 0)
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	_type_btn = UI.button(Loc.t("wc_type"), toggle_typing, Vector2(0, 56))
	side.add_child(_type_btn)
	side.add_child(UI.button(Loc.t("wc_quit"), _show_home, Vector2(0, 56)))


func _new_game() -> void:
	s = WC.new_game(mode, _seed)
	_over = false
	_msg_ticks = 0
	_typing = false
	_type_btn.text = Loc.t("wc_type")
	_strip.s = s
	_strip.msg = ""
	_rebuild_choices()
	_strip.queue_redraw()
	_timer.start()


func toggle_typing() -> void:
	if s.is_empty() or _over:
		return
	_typing = not _typing
	_type_btn.text = Loc.t("wc_choose" if _typing else "wc_type")
	_rebuild_choices()


## Rebuild the area under the strip: the answer buttons or the text box.
func _rebuild_choices() -> void:
	for ch in _holder.get_children():
		_holder.remove_child(ch)
		ch.queue_free()
	_btns = []
	_edit = null
	_shown = (s["chain"] as Array).size()
	if _over:
		return
	if _typing:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		_holder.add_child(hb)
		_edit = LineEdit.new()
		_edit.placeholder_text = Loc.t("wc_placeholder")
		_edit.custom_minimum_size = Vector2(0, 56)
		_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_edit.add_theme_font_size_override("font_size", UI.fs(22))
		_edit.text_submitted.connect(func(t: String): submit_text(t))
		hb.add_child(_edit)
		var send := UI.primary(UI.button(Loc.t("wc_send"), func(): submit_text(_edit.text), Vector2(110, 56)))
		hb.add_child(send)
		_edit.grab_focus()
		return
	var choices: Array = s["choices"]
	var grid := GridContainer.new()
	grid.columns = 2 if choices.size() <= 4 else 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holder.add_child(grid)
	for k in choices.size():
		var idx: int = choices[k]
		var b := UI.button(WC.name_of(idx), func(): choose(idx), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UI.fs(18))
		grid.add_child(b)
		_btns.append(b)
	if not _btns.is_empty():
		(_btns[0] as Button).grab_focus()


## Say name idx (an answer button). Returns "" when accepted, else the refusal code.
func choose(idx: int) -> String:
	var why := _say_name(idx)
	if why == "nomatch":
		# disable the wrong button so the same mistake is not repeated, and mark it with words, not only colour
		for b: Button in _btns:
			if b.text == WC.name_of(idx):
				b.disabled = true
				b.text = WC.name_of(idx) + " " + Loc.t("wc_wrong_btn")
	return why


## Typed name. Returns "" when accepted, else "empty" / "unknown" / the refusal code.
func submit_text(text: String) -> String:
	if s.is_empty() or _over:
		return "over"
	if text.strip_edges() == "":
		_flash(Loc.t("wc_err_empty"), true)
		return "empty"
	var idx := WC.find(text)
	if idx < 0:
		_flash(Loc.t("wc_err_unknown"), true)
		Sfx.play("bad")
		return "unknown"
	var why := _say_name(idx)
	if why == "" and _edit != null:
		_edit.text = ""
	return why


func _say_name(idx: int) -> String:
	if s.is_empty():
		return "over"
	var why := WC.player_move(s, idx)
	if why != "":
		var shown_need := WC.name_of(WC.last_index(s))
		shown_need = shown_need.substr(shown_need.rfind(" ") + 1)
		if why == "nomatch":
			_flash(Loc.t("wc_err_nomatch") % shown_need, true)
		else:
			_flash(Loc.t("wc_err_" + why) if why in ["used", "turn"] else Loc.t("wc_err_unknown"), true)
		Sfx.play("bad")
		return why
	Sfx.play("good")
	_flash(Loc.t("wc_ok"), false)
	_after_change()
	return ""


func _flash(text: String, bad: bool) -> void:
	_msg_ticks = 10
	if _strip:
		_strip.msg = text
		_strip.msg_bad = bad
		_strip.queue_redraw()


## One logic step (4 per second, from the Timer).
func _tick() -> void:
	if s.is_empty() or _over or _strip == null:
		return
	var ev := WC.tick(s)
	if ev == "machine":
		Sfx.play("click")
	if _msg_ticks > 0:
		_msg_ticks -= 1
		if _msg_ticks == 0:
			_strip.msg = ""
	_after_change()


func _after_change() -> void:
	if _strip == null:
		return
	if bool(s["over"]):
		_finish()
		return
	if (s["chain"] as Array).size() != _shown or (str(s["turn"]) == "p" and _holder.get_child_count() == 0):
		_rebuild_choices()
	_strip.queue_redraw()


# ---- result --------------------------------------------------------------------------------------

func _finish() -> void:
	_over = true
	_timer.stop()
	var k := WC.key(mode)
	var st := WC.stars(s)
	var mine := int(s["mine"])
	var stars := _map("wc_stars").duplicate()
	var best := _map("wc_best").duplicate()
	var new_best := mine > int(best.get(k, 0))
	if int(stars.get(k, 0)) < st:
		stars[k] = st
	if new_best:
		best[k] = mine
	Save.set_v("wc_stars", stars)
	Save.set_v("wc_best", best)
	Sfx.play("win" if st >= 1 or bool(s["won"]) else "lose")
	_show_result(new_best and mine > 0)


func _show_result(new_best: bool) -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_strip = null
	_holder = null
	_btns = []
	var won := bool(s["won"])
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	var why := str(s["why"])
	vb.add_child(UI.label(Loc.t(("wc_win_" if won else "wc_lose_") + (why.trim_prefix("machine_").trim_prefix("player_") if won else ("time" if why == "time" else "stuck"))), 32, UI.GREEN if won else UI.RED))
	var star_row := UI.stars(WC.stars(s), 36.0)
	star_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(star_row)
	var line := Loc.t("wc_result_line") % [int(s["mine"]), (s["chain"] as Array).size()]
	vb.add_child(UI.label(line, 22, UI.INDIGO))
	var bl := Loc.t("wc_best_line") % int(_map("wc_best").get(WC.key(mode), 0))
	if new_best:
		bl += " · " + Loc.t("wc_new_best")
	vb.add_child(UI.label(bl, 22, UI.INDIGO))
	var steps: Array = WC.STAR_STEPS[mode]
	vb.add_child(UI.label(Loc.t("wc_steps") % [steps[0], steps[1], steps[2]], 17, Color(UI.INK, 0.8)))
	var chain_box := VBoxContainer.new()
	chain_box.add_theme_constant_override("separation", 4)
	chain_box.add_child(UI.label(Loc.t("wc_chain_list"), 22, UI.RED))
	var chain: Array = s["chain"]
	var who: Array = s["who"]
	var shown := 0
	var total_mine := 0
	for k in chain.size():
		if who[k] != "p":
			continue
		total_mine += 1
		if shown >= 8:
			continue
		shown += 1
		var i: int = chain[k]
		var nt := WC.note(i, Loc.lang)
		chain_box.add_child(UI.label(WC.name_of(i) + (": " + nt if nt != "" else ""), 18, UI.INK))
	if total_mine == 0:
		chain_box.add_child(UI.label(Loc.t("wc_none"), 18, UI.INK))
	elif total_mine > shown:
		chain_box.add_child(UI.label(Loc.t("wc_more") % (total_mine - shown), 17, Color(UI.INK, 0.75)))
	vb.add_child(UI.panel(chain_box))
	var learn := VBoxContainer.new()
	learn.add_theme_constant_override("separation", 6)
	learn.add_child(UI.label(Loc.t("wc_learned"), 24, UI.RED))
	for i: int in WC.learned(s, 2):
		learn.add_child(UI.label("%s: %s" % [WC.name_of(i), WC.note(i, Loc.lang)], 20, UI.INK))
	learn.add_child(UI.label(Loc.t("wc_draft"), 15, Color(UI.INK, 0.65)))
	vb.add_child(UI.panel(learn))
	# buttons stay outside the scroll area: they are always on screen
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("wc_again"), restart, Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(again)
	var ch2 := UI.button(Loc.t("wc_change"), _show_home, Vector2(0, 56))
	ch2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(ch2)
	again.grab_focus()
