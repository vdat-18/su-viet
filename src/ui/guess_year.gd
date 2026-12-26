extends Control
## "Doan nam" (guess the year). An event is shown (with its episode picture when there is one); the player
## moves a marker on a non-linear timeline (-2879 BCE ... 2025, era bands drawn on it), or types / steps the year,
## then locks in. The answer is revealed with a short explanation and the label true / disputed (a range or "about"
## for disputed dates, scored leniently). Modes: "5" rounds, "endless" (until a miss of more than 100 years) and
## "daily" (same set for everybody on a date, one try; the result can be shared as plain ASCII text).
## Logic, scoring and the event bank live in src/core/guess_year.gd; header, rules and end card in game_shell.gd.
## Save keys: gy_best5 (best 5-round total), gy_best_endless (most rounds survived), gy_daily_day (day number of
## the daily set started), gy_daily_scores (its scores so far).
## Args: back (scene to return to, default "explore").

const GY := preload("res://src/core/guess_year.gd")
const WebShare := preload("res://src/core/webshare.gd")
const Platform := preload("res://src/core/platform.gd")
const SRS := preload("res://src/core/srs.gd")
const Shell := preload("res://src/ui/game_shell.gd")

const K_BEST5 := "gy_best5"
const K_BESTE := "gy_best_endless"
const K_DAY := "gy_daily_day"
const K_DAILY := "gy_daily_scores"

var args: Dictionary = {}
var _body: VBoxContainer     # the page
var _scroll: ScrollContainer  # one round; the cards bring their own
var _col: VBoxContainer
var _pic: Control
var _score_lbl: Label
var _mode := ""
var _set: Array = []
var _round := 0
var _scores: Array = []
var _points := 0
var _survived := 0
var _day := 0
var _ev: Dictionary = {}
var _locked := false
var _guess := 0
var _track: Track
var _edit: LineEdit
var _pill: Label
var _era: Label
var _row: Control
var _ro: Control
var _hint: Control
var _lock_btn: Button
var _next_btn: Button
var _msg: Label
var _rng := RandomNumberGenerator.new()
var no_save := false   # tests: leave the save file alone


## The timeline: era bands, tick years, the guess marker and (after locking in) the true answer.
class Track extends Control:
	signal changed(year: int)
	signal confirmed
	const G := preload("res://src/core/guess_year.gd")
	const PAD := 22.0
	const TOP := 40.0  # lane of the guess flag
	const BAND_H := 48.0
	const AXIS_Y := TOP + BAND_H + 16.0
	const HEIGHT := 146.0
	const TICKS: Array = [-2879, -1000, 0, 500, 1000, 1500, 1802, 2025]
	var year := 0
	var truth: Dictionary = {}
	var locked := false
	var _drag := false
	var _streak := 0
	var _last := 0

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(0, HEIGHT)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_default_cursor_shape = Control.CURSOR_HSIZE

	func set_year(y: int, emit: bool = false) -> void:
		year = clampi(y, G.YEAR_MIN, G.YEAR_MAX)
		queue_redraw()
		if emit:
			changed.emit(year)

	func reveal(t: Dictionary) -> void:
		truth = t
		locked = true
		_drag = false
		queue_redraw()

	func _x(y: int) -> float:
		return PAD + (size.x - 2.0 * PAD) * G.pos_of(y)

	func _pick(x: float) -> void:
		set_year(G.year_at((x - PAD) / maxf(size.x - 2.0 * PAD, 1.0)), true)

	func _gui_input(e: InputEvent) -> void:
		if locked:
			return
		if e is InputEventMouseButton:
			var mb := e as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_drag = mb.pressed
				if mb.pressed:
					grab_focus()
					_pick(mb.position.x)
				accept_event()
			return
		if e is InputEventMouseMotion:
			if _drag:
				_pick((e as InputEventMouseMotion).position.x)
				accept_event()
			return
		if e.is_action_pressed("ui_accept"):
			confirmed.emit()
			accept_event()
			return
		if e.is_action_pressed("ui_home"):
			set_year(G.YEAR_MIN, true)
			accept_event()
			return
		if e.is_action_pressed("ui_end"):
			set_year(G.YEAR_MAX, true)
			accept_event()
			return
		var dir := 0
		var base := 1
		if e.is_action_pressed("ui_left", true):
			dir = -1
		elif e.is_action_pressed("ui_right", true):
			dir = 1
		elif e.is_action_pressed("ui_page_up", true):
			dir = 1
			base = 10
		elif e.is_action_pressed("ui_page_down", true):
			dir = -1
			base = 10
		if dir == 0:
			return
		if e is InputEventKey and (e as InputEventKey).shift_pressed:
			base = 10
		# holding a key (or the stick) speeds up
		var now := Time.get_ticks_msec()
		_streak = _streak + 1 if now - _last < 220 else 0
		_last = now
		var mul := 1
		if _streak >= 40:
			mul = 25
		elif _streak >= 20:
			mul = 10
		elif _streak >= 8:
			mul = 3
		set_year(year + dir * base * mul, true)
		accept_event()

	## Year on a small flag whose stem stands at x; it stays inside the strip.
	func _flag(font: Font, x: float, y: float, words: String, face: Color) -> void:
		var fsz := UI.fs(UI.T_CAPTION)
		var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x + 20.0
		var r := Rect2(clampf(x - w * 0.5, 4.0, maxf(size.x - w - 4.0, 4.0)), y, w, 30.0)
		draw_rect(r.grow(2.0), UI.INK)
		draw_rect(r, face)
		var base := y + 15.0 + (font.get_ascent(fsz) - font.get_descent(fsz)) * 0.5
		draw_string(font, Vector2(r.position.x, base), words, HORIZONTAL_ALIGNMENT_CENTER, w, fsz, UI.PAPER_LIGHT)

	func _draw() -> void:
		var font := UI.FONT_STRONG
		var fsz := UI.fs(UI.T_MICRO)
		var w := size.x
		var focused := has_focus() and not locked
		draw_rect(Rect2(0, 0, w, size.y), UI.INK)
		draw_rect(Rect2(3, 3, w - 6, size.y - 6), UI.PAPER_LIGHT)
		var cur: Dictionary = G.band_of(year)
		var i := 0
		var lit := Rect2()
		for b: Dictionary in G.BANDS:
			var x0 := _x(int(b["from"]))
			var x1 := _x(int(b["to"]) + 1)
			var col := UI.WASH_JADE
			if str(b["kind"]) == "legend":
				col = UI.GOLD_LIGHT
			elif str(b["kind"]) == "disputed":
				col = UI.WASH_RED
			if i % 2 == 1:
				col = col.darkened(0.08)
			var r := Rect2(x0, TOP, maxf(x1 - x0, 2.0), BAND_H)
			draw_rect(r, col)
			draw_line(r.position, Vector2(x0, r.end.y), Color(UI.INK, 0.6), 1.0)
			var name := Loc.t("gy_era_" + str(b["id"]))
			var tw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			if tw + 8.0 <= x1 - x0:
				draw_string(font, Vector2(x0, TOP + BAND_H * 0.5 + fsz * 0.35), name, HORIZONTAL_ALIGNMENT_CENTER, x1 - x0, fsz, UI.INK)
			if not locked and str(b["id"]) == str(cur["id"]):
				lit = r
			i += 1
		draw_rect(Rect2(_x(G.YEAR_MIN), TOP, w - 2.0 * PAD, BAND_H), UI.INK, false, 2.0)
		if lit.size.x > 0.0:
			draw_rect(lit, UI.RED, false, 4.0)
		draw_line(Vector2(PAD, AXIS_Y), Vector2(w - PAD, AXIS_Y), UI.INK, 3.0)
		var edge := -1000.0
		for ty: int in TICKS:
			var tx := _x(ty)
			draw_line(Vector2(tx, AXIS_Y - 5), Vector2(tx, AXIS_Y + 6), UI.INK, 2.0)
			var s: String = G.fmt_year(ty)
			var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var lx := clampf(tx - sw * 0.5, 8.0, w - sw - 8.0)
			if lx > edge + 8.0 and truth.is_empty():
				draw_string(font, Vector2(lx, AXIS_Y + 10.0 + fsz), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, UI.INK_SOFT)
				edge = lx + sw
		var xg := _x(year)
		if not truth.is_empty():
			var xa := _x(int(truth["a"]))
			var xb := _x(int(truth["b"]))
			var xm := (xa + xb) * 0.5
			for k in range(0, int(absf(xm - xg)), 12):  # how far off: a dotted red thread
				var dx := minf(xg, xm) + k
				draw_line(Vector2(dx, AXIS_Y), Vector2(dx + 6.0, AXIS_Y), UI.RED, 5.0)
			if xb > xa:
				draw_rect(Rect2(xa, AXIS_Y - 9, maxf(xb - xa, 4.0), 18), UI.GREEN)
			draw_line(Vector2(xm, TOP), Vector2(xm, AXIS_Y + 14), UI.GREEN, 4.0)
			draw_circle(Vector2(xm, AXIS_Y), 11.0, UI.INK, true, -1.0, true)
			draw_circle(Vector2(xm, AXIS_Y), 9.0, UI.GREEN, true, -1.0, true)
			_flag(font, xm, AXIS_Y + 12.0, str(truth.get("text", "")), UI.GREEN)
		draw_line(Vector2(xg, TOP - 6.0), Vector2(xg, AXIS_Y), UI.RED, 4.0)
		_flag(font, xg, 6.0, G.fmt_year(year), UI.RED)
		draw_circle(Vector2(xg, AXIS_Y), 14.0, UI.INK, true, -1.0, true)
		draw_circle(Vector2(xg, AXIS_Y), 12.0, UI.RED, true, -1.0, true)
		draw_rect(Rect2(xg - 3.5, AXIS_Y - 3.5, 7, 7), UI.PAPER_LIGHT)
		if focused:
			draw_rect(Rect2(2, 2, w - 4, size.y - 4), UI.GOLD, false, 4.0)


func _ready() -> void:
	Sfx.music("menu")
	_body = Shell.open(self, Loc.t("gy_title"), str(args.get("back", "explore")),
		{"help": Shell.steps([Loc.t("gy_intro"), Loc.t("gy_step_note")]), "keys": Loc.t("gy_keys")})
	_rng.randomize()
	_menu()


func _store(k: String, v: Variant) -> void:
	if not no_save:
		Save.set_v(k, v)


func _flush() -> void:
	if not no_save:
		Save.save()


func _clear() -> void:
	_scroll = null
	_col = null
	_msg = null
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


func _short() -> bool:
	return get_viewport_rect().size.y < 500.0


func _daily_done() -> bool:
	if int(Save.get_v(K_DAY, -1)) != SRS.day_number():
		return false
	var sv: Variant = Save.get_v(K_DAILY, [])
	return sv is Array and (sv as Array).size() >= mini(GY.ROUNDS, GY.bank().size())


# ---------------------------------------------------------------- menu

func _menu() -> void:
	_clear()
	if GY.bank().is_empty():
		Shell.intro(_body, {"steps": [Loc.t("gy_empty")]})
		return
	var b5 := int(Save.get_v(K_BEST5, 0))
	var be := int(Save.get_v(K_BESTE, 0))
	var daily := ""
	if int(Save.get_v(K_DAY, -1)) == SRS.day_number() and Save.get_v(K_DAILY, []) is Array:
		var tot := 0
		for s in Save.get_v(K_DAILY, []):
			tot += int(s)
		var n := (Save.get_v(K_DAILY, []) as Array).size()
		if _daily_done():
			daily = Loc.t("gy_daily_done") % tot
		elif n > 0:
			daily = Loc.t("gy_daily_resume") % n
	var modes: Array = [
		["5", "play", "gy_mode5", "gy_mode5_sub", Loc.t("gy_best5") % b5 if b5 > 0 else "", ""],
		["endless", "replay", "gy_modeE", "gy_modeE_sub", Loc.t("gy_bestE") % be if be > 0 else "", "jade"],
		["daily", "star", "gy_modeD", "gy_modeD_sub", daily, "gold"]]
	var row := VBoxContainer.new()  # stands beside the rules
	row.add_theme_constant_override("separation", UI.S4)
	for m: Array in modes:
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", UI.S2)
		vb.custom_minimum_size.x = 300
		var b := UI.button_icon("" if UI.fs(UI.T_BODY) > 26 else m[1], Loc.t(m[2]), _start.bind(str(m[0])), Vector2(0, 76 if m[5] == "" else 64))
		b.name = "Mode_" + str(m[0])
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if m[5] == "":
			UI.primary(b)
		else:
			UI.tone(b, m[5])
		vb.add_child(b)
		vb.add_child(UI.label(Loc.t(m[3]), UI.T_CAPTION, UI.INK_SOFT))
		if m[4] != "":
			var best := UI.label(m[4], UI.T_CAPTION, UI.GOLD_TEXT)
			best.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
			vb.add_child(best)
		row.add_child(vb)
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("gy_intro")]), "keys": Loc.t("gy_keys"), "extra": row,
		"seal": "done" if b5 > 0 or be > 0 else ""})


# ---------------------------------------------------------------- game flow

func _start(mode: String) -> void:
	_mode = mode
	_scores = []
	_points = 0
	_survived = 0
	_round = 0
	_day = SRS.day_number()
	match mode:
		"5":
			_set = GY.random_pick(GY.ROUNDS, _rng)
		"endless":
			_set = GY.random_pick(GY.bank().size(), _rng)
		_:
			_set = GY.daily_pick(_day)
			if int(Save.get_v(K_DAY, -1)) == _day:
				var sv: Variant = Save.get_v(K_DAILY, [])
				if sv is Array:
					for s in sv:
						_scores.append(int(s))
						_points += int(s)
				_round = _scores.size()
	if _set.is_empty():
		return
	if _round >= _set.size():
		_end()
		return
	_round_ui()


func _round_ui() -> void:
	_clear()
	if _mode == "endless" and _round >= _set.size():
		_set.append_array(GY.random_pick(GY.bank().size(), _rng))
	_ev = _set[_round]
	_locked = false
	_guess = GY.year_at(0.5)
	var short := _short()
	_score_lbl = Shell.stat(_body, "score", "coin")
	_score_lbl.text = Loc.t("gy_score") % _points
	Shell.stat(_body, "round", "scroll").text = Loc.t("gy_round") % [_round + 1, _set.size()] if _mode != "endless" else Loc.t("gy_round_e") % (_round + 1)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(_scroll)
	var room := MarginContainer.new()  # focus rings and the lower edge of the blocks
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 5], ["right", 6], ["top", 4], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	_scroll.add_child(room)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", UI.S2 if short else UI.S4)
	room.add_child(_col)
	# the event
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UI.S5)
	var card := UI.panel(hb)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(card)
	_pic = null
	var art := str(Data.episode(str(_ev["ep"])).get("art", {}).get("card", ""))
	var tex: Texture2D = Fx.tex_thumb(art, 512) if art != "" else null
	if tex != null:
		_pic = _print(tex)
		_pic.custom_minimum_size = Vector2(120, 80) if short else Vector2(330, 200)
		hb.add_child(_pic)
	var q := UI.heading(Loc.pick(_ev["text"]), UI.T_H3 if short else UI.T_H2, UI.INK)
	q.add_theme_font_override("font", UI.ACCESS.font(UI.FONT_STRONG, "strong"))
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(q)
	# timeline
	_track = Track.new()
	_track.changed.connect(_on_track)
	_track.confirmed.connect(_lock)
	_col.add_child(_track)
	# readout and controls on one card
	var desk := VBoxContainer.new()
	desk.add_theme_constant_override("separation", UI.S2)
	var ro := UI.card(desk)
	_col.add_child(ro)
	var says := HBoxContainer.new()
	says.add_theme_constant_override("separation", UI.S5)
	desk.add_child(says)
	_pill = UI.heading("", UI.T_H3, UI.RED)
	_pill.autowrap_mode = TextServer.AUTOWRAP_OFF
	says.add_child(_pill)
	_era = UI.label("", UI.T_BODY, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false)
	_era.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_era.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_era.clip_text = true
	says.add_child(_era)
	_ro = ro
	# steps, typed year, lock in
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", UI.S3)
	row.add_theme_constant_override("v_separation", UI.S2)
	desk.add_child(row)
	_row = row
	for d: int in [-10, -1]:
		row.add_child(UI.button("%d" % d, _nudge.bind(d), Vector2(76, 60)))
	_edit = LineEdit.new()
	_edit.custom_minimum_size = Vector2(150, 60)
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.placeholder_text = Loc.t("gy_type_hint")
	_edit.tooltip_text = Loc.t("gy_type_hint")
	_edit.add_theme_font_size_override("font_size", UI.fs(UI.T_H3))
	_edit.text_submitted.connect(_on_text)
	_edit.focus_exited.connect(func() -> void: _on_text(_edit.text, false))
	row.add_child(_edit)
	for d: int in [1, 10]:
		row.add_child(UI.button("+%d" % d, _nudge.bind(d), Vector2(76, 60)))
	_lock_btn = UI.primary(UI.button_icon("check", Loc.t("gy_lock"), _lock, Vector2(260, 60)))
	row.add_child(_lock_btn)
	if Platform.show_keys() and not short:
		var kh := UI.label(Loc.t("gy_keys"), UI.T_MICRO, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		desk.add_child(kh)
		_hint = kh
	else:
		_hint = null
	UI.enter(card)
	_track.set_year(_guess)
	_sync()
	_track.call_deferred("grab_focus")


## A picture on its paper mat, cut to the frame it is given.
func _print(tex: Texture2D) -> Control:
	var mat := PanelContainer.new()
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.add_theme_stylebox_override("panel", UI.box(UI.PAPER_LIGHT, UI.INK, 4, 3, 9))
	var pic := TextureRect.new()
	pic.texture = tex
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.add_child(pic)
	return mat


func _sync() -> void:
	_pill.text = Loc.t("gy_guess") % GY.fmt_year(_guess)
	_era.text = Loc.t("gy_era_label") % Loc.t("gy_era_" + str(GY.band_of(_guess)["id"]))
	_edit.text = str(_guess)


func _on_track(y: int) -> void:
	_guess = y
	_sync()


func _nudge(d: int) -> void:
	if _locked:
		return
	_guess = clampi(_guess + d, GY.YEAR_MIN, GY.YEAR_MAX)
	_track.set_year(_guess)
	_sync()


func _on_text(s: String, move_focus: bool = true) -> void:
	if _locked:
		return
	var v := GY.parse_year(s)
	if v != GY.NO_YEAR:
		_guess = v
		_track.set_year(v)
	_sync()
	if move_focus and _lock_btn != null:
		_lock_btn.grab_focus()


func _lock() -> void:
	if _locked:
		return
	_locked = true
	var pts := GY.score(_ev, _guess)
	var miss := GY.is_miss(_ev, _guess)
	var d := GY.distance(_ev, _guess)
	_scores.append(pts)
	_points += pts
	if not miss:
		_survived += 1
	if _mode == "daily":
		_store(K_DAY, _day)
		_store(K_DAILY, _scores.duplicate())
		_flush()
	_track.reveal({"a": int(_ev["year"]), "b": int(_ev["year_to"]), "text": GY.fmt_answer(_ev)})
	_row.visible = false
	_ro.visible = false
	if _hint != null:
		_hint.visible = false
	if _pic != null:
		_pic.custom_minimum_size = Vector2(120, 80) if _short() else Vector2(210, 126)
	_score_lbl.text = Loc.t("gy_score") % _points
	if pts > 0:
		Shell.bump(_score_lbl)
	var good := pts >= 500
	Sfx.play("good" if good else "bad")
	# the answer
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", UI.S5)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", UI.S2)
	hb.add_child(vb)
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", UI.S4)
	vb.add_child(top)
	var ans := UI.misprint(UI.heading(Loc.t("gy_answer") % GY.fmt_answer(_ev), UI.T_H2))
	ans.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(ans)
	var verdict := ""
	if d == 0:
		verdict = Loc.t("gy_in_range") if bool(_ev["range"]) else Loc.t("gy_exact")
	else:
		verdict = Loc.t("gy_off1") if d == 1 else Loc.t("gy_off") % d
	var said := UI.badge("%s   %s" % [verdict, Loc.t("gy_pts") % pts], "green" if good else "indigo")
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(said)
	var disputed := str(_ev["label"]) == "disputed"
	vb.add_child(UI.label(Loc.t("gy_lbl_disputed") if disputed else Loc.t("gy_lbl_true"), UI.T_CAPTION, UI.GOLD_TEXT if disputed else UI.GREEN))
	vb.add_child(UI.label(GY.explain(_ev), UI.T_BODY, UI.INK))
	var ep: Dictionary = Data.episode(str(_ev["ep"]))
	if not ep.is_empty():
		vb.add_child(UI.label(Loc.t("gy_src") % Loc.pick(ep.get("title", "")), UI.T_MICRO, UI.INDIGO))
	var over := _mode == "endless" and miss
	if over:
		vb.add_child(UI.heading(Loc.t("gy_endless_over"), UI.T_BODY))
	var last := over or (_mode != "endless" and _round + 1 >= _set.size())
	_next_btn = UI.primary(UI.button_icon("next", Loc.t("gy_finish") if last else Loc.t("gy_next"), _end if last else _advance, Vector2(230, 72)))
	_next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(_next_btn)
	var card := UI.card(hb, "jade" if good else "")
	_col.add_child(card)
	UI.enter(card)
	_next_btn.call_deferred("grab_focus")
	call_deferred("_show_bottom")


func _show_bottom() -> void:
	await get_tree().process_frame
	if is_instance_valid(_scroll) and is_instance_valid(_next_btn) and _scroll.is_ancestor_of(_next_btn):
		_scroll.ensure_control_visible(_next_btn)


func _advance() -> void:
	_round += 1
	_round_ui()


# ---------------------------------------------------------------- end

func _end() -> void:
	_clear()
	var new_best := false
	if _mode == "5":
		if _points > int(Save.get_v(K_BEST5, 0)):
			_store(K_BEST5, _points)
			new_best = true
	elif _mode == "endless":
		if _survived > int(Save.get_v(K_BESTE, 0)):
			_store(K_BESTE, _survived)
			new_best = true
	else:
		_store(K_DAY, _day)
		_store(K_DAILY, _scores.duplicate())
	_flush()
	Sfx.play("win")
	var spec := {"won": _points > 0, "score": _points, "new_best": new_best, "stats": [], "body": _rounds_list()}
	var mode_key := "gy_mode5"
	var best := ""
	match _mode:
		"endless":
			mode_key = "gy_modeE"
			spec["stats"] = [Loc.t("gy_result_e") % [_survived, _points]]
			if int(Save.get_v(K_BESTE, 0)) > 0:
				best = Loc.t("gy_bestE") % int(Save.get_v(K_BESTE, 0))
		"daily":
			mode_key = "gy_modeD"
			spec["stats"] = [Loc.t("gy_daily_done") % _points]
		_:
			if int(Save.get_v(K_BEST5, 0)) > 0:
				best = Loc.t("gy_best5") % int(Save.get_v(K_BEST5, 0))
	spec["head"] = "%s: %s" % [Loc.t("gy_title"), Loc.t(mode_key)]
	spec["best"] = Loc.t("gy_new_best") if new_best else best
	if _mode != "endless":
		spec["score_fmt"] = "%d / " + str(_scores.size() * 1000)
	var buttons: Array = [[Loc.t("gy_modes"), _menu, "quiet"]]
	if _mode != "endless":
		buttons.append([Loc.t("gy_share"), _share, "primary" if _mode == "daily" else "", "Share"])
	if _mode != "daily":
		buttons.append([Loc.t("gy_again"), _start.bind(_mode), "primary", "Again"])
	spec["buttons"] = buttons
	Shell.finish(_body, spec)


## Every event of the game with its answer and what the guess was worth (endless: the last ones).
func _rounds_list() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	_msg = UI.heading("", UI.T_BODY, UI.GREEN)
	_msg.visible = false
	vb.add_child(_msg)
	var n := mini(_scores.size(), _set.size())
	for i in range(maxi(0, n - 8), n):
		var ev: Dictionary = _set[i]
		var pts := int(_scores[i])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		row.add_child(_cell(UI.mark("ok" if pts >= 500 else "bad", 26.0)))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 0)
		words.add_child(UI.label(Loc.pick(ev["text"]), UI.T_CAPTION, UI.INK))
		words.add_child(UI.heading(GY.fmt_answer(ev), UI.T_CAPTION, UI.RED))
		row.add_child(words)
		var bar := UI.bar("gold", 16)
		bar.custom_minimum_size.x = 120
		bar.max_value = 1000
		bar.value = pts
		row.add_child(_cell(bar))
		var num := UI.heading(str(pts), UI.T_BODY, UI.INDIGO)
		num.autowrap_mode = TextServer.AUTOWRAP_OFF
		num.custom_minimum_size.x = 60
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(_cell(num))
		vb.add_child(row)
	return vb


func _cell(c: Control) -> Control:
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


func _share() -> void:
	var text := GY.share_text(_day, _scores)
	var r := WebShare.share(text)
	if r == "":
		DisplayServer.clipboard_set(text)
		r = "copied"
	if _msg == null:
		return
	_msg.text = Loc.t("gy_share_shared") if r == "shared" else Loc.t("gy_share_copied")
	_msg.visible = true
	await get_tree().process_frame
	var up: Node = _msg
	while up != null and not up is ScrollContainer:
		up = up.get_parent()
	if up != null:
		(up as ScrollContainer).ensure_control_visible(_msg)
