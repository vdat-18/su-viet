extends Control
## "Doan nam" (guess the year). An event is shown (with its episode picture when there is one); the player
## moves a marker on a non-linear timeline (-2879 BCE ... 2025, era bands drawn on it), or types / steps the year,
## then locks in. The answer is revealed with a short explanation and the label true / disputed (a range or "about"
## for disputed dates, scored leniently). Modes: "5" rounds, "endless" (until a miss of more than 100 years) and
## "daily" (same set for everybody on a date, one try; the result can be shared as plain ASCII text).
## Logic, scoring and the event bank live in src/core/guess_year.gd.
## Save keys: gy_best5 (best 5-round total), gy_best_endless (most rounds survived), gy_daily_day (day number of
## the daily set started), gy_daily_scores (its scores so far).
## Args: back (scene to return to, default "explore").

const GY := preload("res://src/core/guess_year.gd")
const WebShare := preload("res://src/core/webshare.gd")
const Platform := preload("res://src/core/platform.gd")
const SRS := preload("res://src/core/srs.gd")

const K_BEST5 := "gy_best5"
const K_BESTE := "gy_best_endless"
const K_DAY := "gy_daily_day"
const K_DAILY := "gy_daily_scores"

var args: Dictionary = {}
var _scroll: ScrollContainer
var _col: VBoxContainer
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
	const PAD := 14.0
	const BAND_H := 38.0
	const AXIS_Y := 54.0
	const TICKS: Array = [-2879, -1000, 0, 500, 1000, 1500, 1802, 2025]
	var year := 0
	var truth: Dictionary = {}
	var locked := false
	var _drag := false
	var _streak := 0
	var _last := 0

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(0, 92)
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

	func _draw() -> void:
		var font := get_theme_default_font()
		var fsz := UI.fs(13)
		var w := size.x
		draw_rect(Rect2(0, 0, w, size.y), Color(UI.PAPER, 0.92))
		var cur: Dictionary = G.band_of(year)
		var i := 0
		for b: Dictionary in G.BANDS:
			var x0 := _x(int(b["from"]))
			var x1 := _x(int(b["to"]) + 1)
			var col := Color(0.45, 0.6, 0.4, 0.34)
			if str(b["kind"]) == "legend":
				col = Color(0.78, 0.66, 0.4, 0.5)
			elif str(b["kind"]) == "disputed":
				col = Color(0.8, 0.52, 0.4, 0.34)
			if i % 2 == 1:
				col.a += 0.16
			draw_rect(Rect2(x0, 0, maxf(x1 - x0, 1.0), BAND_H), col)
			draw_line(Vector2(x0, 0), Vector2(x0, BAND_H), Color(UI.INK, 0.35), 1.0)
			var name := Loc.t("gy_era_" + str(b["id"]))
			var tw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			if tw + 6.0 <= x1 - x0:
				draw_string(font, Vector2(x0, BAND_H * 0.5 + fsz * 0.35), name, HORIZONTAL_ALIGNMENT_CENTER, x1 - x0, fsz, UI.INK)
			if not locked and str(b["id"]) == str(cur["id"]):
				draw_rect(Rect2(x0, 0, maxf(x1 - x0, 2.0), BAND_H), UI.RED, false, 2.0)
			i += 1
		draw_line(Vector2(PAD, AXIS_Y), Vector2(w - PAD, AXIS_Y), UI.INK, 2.0)
		var edge := -1000.0
		for ty: int in TICKS:
			var tx := _x(ty)
			draw_line(Vector2(tx, AXIS_Y - 4), Vector2(tx, AXIS_Y + 6), UI.INK, 1.0)
			var s: String = G.fmt_year(ty)
			var sw := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var lx := clampf(tx - sw * 0.5, 0.0, w - sw)
			if lx > edge + 6.0:
				draw_string(font, Vector2(lx, AXIS_Y + 8.0 + fsz), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(UI.INK, 0.8))
				edge = lx + sw
		if not truth.is_empty():
			var xa := _x(int(truth["a"]))
			var xb := _x(int(truth["b"]))
			if xb > xa:
				draw_rect(Rect2(xa, AXIS_Y - 8, maxf(xb - xa, 4.0), 16), Color(UI.GREEN, 0.85))
			draw_line(Vector2((xa + xb) * 0.5, 0), Vector2((xa + xb) * 0.5, AXIS_Y + 10), UI.GREEN, 3.0)
			draw_circle(Vector2((xa + xb) * 0.5, AXIS_Y), 9.0, UI.GREEN)
		var xg := _x(year)
		draw_line(Vector2(xg, 0), Vector2(xg, AXIS_Y + 10), UI.RED, 3.0)
		draw_circle(Vector2(xg, AXIS_Y), 11.0, UI.RED)
		draw_circle(Vector2(xg, AXIS_Y), 4.0, UI.PAPER)
		if has_focus() and not locked:
			draw_rect(Rect2(1, 1, w - 2, size.y - 2), UI.GOLD, false, 3.0)


func _ready() -> void:
	Sfx.music("menu")
	var content := UI.page(self, Loc.t("gy_title"), str(args.get("back", "explore")))
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_scroll)
	_col = VBoxContainer.new()
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.add_theme_constant_override("separation", 10)
	_scroll.add_child(_col)
	_rng.randomize()
	_menu()


func _store(k: String, v: Variant) -> void:
	if not no_save:
		Save.set_v(k, v)


func _flush() -> void:
	if not no_save:
		Save.save()


func _clear() -> void:
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0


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
	var p := UI.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)
	_col.add_child(p)
	vb.add_child(UI.label(Loc.t("gy_intro"), 22, UI.INDIGO))
	if GY.bank().is_empty():
		vb.add_child(UI.label(Loc.t("gy_empty"), 22, UI.RED))
		return
	var modes: Array = [["5", "gy_mode5", "gy_mode5_sub"], ["endless", "gy_modeE", "gy_modeE_sub"], ["daily", "gy_modeD", "gy_modeD_sub"]]
	var first: Button = null
	for m: Array in modes:
		var b := UI.button(Loc.t(m[1]), _start.bind(str(m[0])), Vector2(0, 60))
		vb.add_child(b)
		vb.add_child(UI.label(Loc.t(m[2]), 18, UI.INK))
		if first == null:
			first = UI.primary(b)
	var b5 := int(Save.get_v(K_BEST5, 0))
	if b5 > 0:
		vb.add_child(UI.label(Loc.t("gy_best5") % b5, 20, UI.GOLD_TEXT))
	var be := int(Save.get_v(K_BESTE, 0))
	if be > 0:
		vb.add_child(UI.label(Loc.t("gy_bestE") % be, 20, UI.GOLD_TEXT))
	if _daily_done():
		var tot := 0
		for s in Save.get_v(K_DAILY, []):
			tot += int(s)
		vb.add_child(UI.label(Loc.t("gy_daily_done") % tot, 20, UI.INDIGO))
	first.call_deferred("grab_focus")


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
	_col.add_theme_constant_override("separation", 6 if short else 10)
	var rl := Loc.t("gy_round") % [_round + 1, _set.size()] if _mode != "endless" else Loc.t("gy_round_e") % (_round + 1)
	var status := "%s   %s" % [rl, Loc.t("gy_score") % _points]
	if not short:
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 16)
		_col.add_child(top)
		var l1 := UI.label(rl, 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(l1)
		top.add_child(UI.label(Loc.t("gy_score") % _points, 22, UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, false))
	# the event
	var card := UI.panel()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	card.add_child(hb)
	_col.add_child(card)
	var art := str(Data.episode(str(_ev["ep"])).get("art", {}).get("card", ""))
	if art != "" and Fx.tex(art) != null:
		var pic := UI.tex_rect(art, TextureRect.EXPAND_IGNORE_SIZE, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		pic.custom_minimum_size = Vector2(96, 96) if short else Vector2(170, 120)
		hb.add_child(pic)
	var q := UI.label(Loc.pick(_ev["text"]), 20 if short else 26, UI.INK)
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(q)
	# readout
	var ro := HBoxContainer.new()
	ro.add_theme_constant_override("separation", 14)
	_col.add_child(ro)
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", UI.box(UI.PAPER, UI.RED, 12, 3, 6))
	_pill = UI.label("", 20 if short else 26, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false)
	if short:
		ro.add_child(_pill)
	else:
		pp.add_child(_pill)
		ro.add_child(pp)
	_era = UI.label("", 18 if short else 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	_era.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_era.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_era.clip_text = true
	ro.add_child(_era)
	if short:
		ro.add_child(UI.label(status, 18, UI.RED, HORIZONTAL_ALIGNMENT_RIGHT, false))
	_ro = ro
	# timeline
	_track = Track.new()
	if short:
		_track.custom_minimum_size = Vector2(0, 80)
	_track.changed.connect(_on_track)
	_track.confirmed.connect(_lock)
	_col.add_child(_track)
	# steps, typed year, lock in
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	_col.add_child(row)
	_row = row
	for d: int in [-10, -1]:
		row.add_child(UI.button("%d" % d, _nudge.bind(d), Vector2(64, 56)))
	_edit = LineEdit.new()
	_edit.custom_minimum_size = Vector2(120, 56)
	_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit.placeholder_text = Loc.t("gy_type_hint")
	_edit.tooltip_text = Loc.t("gy_type_hint")
	_edit.add_theme_font_size_override("font_size", UI.fs(22))
	_edit.text_submitted.connect(_on_text)
	_edit.focus_exited.connect(func() -> void: _on_text(_edit.text, false))
	row.add_child(_edit)
	for d: int in [1, 10]:
		row.add_child(UI.button("+%d" % d, _nudge.bind(d), Vector2(64, 56)))
	_lock_btn = UI.primary(UI.button(Loc.t("gy_lock"), _lock, Vector2(170, 56)))
	row.add_child(_lock_btn)
	if Platform.show_keys() and not short:
		var kh := UI.label(Loc.t("gy_keys"), 16, UI.INK)
		_col.add_child(kh)
		_hint = kh
	else:
		_hint = null
	_msg = null
	_track.set_year(_guess)
	_sync()
	_track.call_deferred("grab_focus")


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
	_track.reveal({"a": int(_ev["year"]), "b": int(_ev["year_to"])})
	_row.visible = false
	if _short():
		_ro.visible = false
	if _hint != null:
		_hint.visible = false
	Sfx.play("good" if pts >= 500 else "bad")
	# reveal panel
	var panel := UI.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	_col.add_child(panel)
	vb.add_child(UI.label(Loc.t("gy_answer") % GY.fmt_answer(_ev), 28, UI.RED))
	var verdict := ""
	if d == 0:
		verdict = Loc.t("gy_in_range") if bool(_ev["range"]) else Loc.t("gy_exact")
	else:
		verdict = Loc.t("gy_off1") if d == 1 else Loc.t("gy_off") % d
	vb.add_child(UI.label("%s   %s" % [verdict, Loc.t("gy_pts") % pts], 24, UI.GREEN if pts >= 500 else UI.INDIGO))
	var disputed := str(_ev["label"]) == "disputed"
	vb.add_child(UI.label(Loc.t("gy_lbl_disputed") if disputed else Loc.t("gy_lbl_true"), 18, UI.GOLD_TEXT if disputed else UI.GREEN))
	vb.add_child(UI.label(GY.explain(_ev), 20, UI.INK))
	var ep: Dictionary = Data.episode(str(_ev["ep"]))
	if not ep.is_empty():
		vb.add_child(UI.label(Loc.t("gy_src") % Loc.pick(ep.get("title", "")), 16, UI.INDIGO))
	var over := _mode == "endless" and miss
	if over:
		vb.add_child(UI.label(Loc.t("gy_endless_over"), 20, UI.RED))
	var last := over or (_mode != "endless" and _round + 1 >= _set.size())
	_next_btn = UI.primary(UI.button(Loc.t("gy_finish") if last else Loc.t("gy_next"), _end if last else _advance, Vector2(220, 60)))
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(_next_btn)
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
	var p := UI.panel()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(vb)
	_col.add_child(p)
	if _mode == "endless":
		vb.add_child(UI.label(Loc.t("gy_result_e") % [_survived, _points], 28, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		vb.add_child(UI.label(Loc.t("gy_result") % [_points, _scores.size() * 1000], 30, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
		var txt := GY.share_text(_day, _scores)
		vb.add_child(UI.label(txt, 20, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	if new_best:
		vb.add_child(UI.label(Loc.t("gy_new_best"), 24, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	_msg = UI.label("", 18, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 10)
	vb.add_child(row)
	var first: Button = null
	if _mode != "endless":
		var sb := UI.button(Loc.t("gy_share"), _share, Vector2(220, 60))
		row.add_child(sb)
		first = sb
	if _mode != "daily":
		var ab := UI.primary(UI.button(Loc.t("gy_again"), _start.bind(_mode), Vector2(200, 60)))
		row.add_child(ab)
		first = ab
	row.add_child(UI.button(Loc.t("gy_modes"), _menu, Vector2(240, 60)))
	vb.add_child(_msg)
	if first != null:
		first.call_deferred("grab_focus")


func _share() -> void:
	var text := GY.share_text(_day, _scores)
	var r := WebShare.share(text)
	if r == "":
		DisplayServer.clipboard_set(text)
		r = "copied"
	_msg.text = Loc.t("gy_share_shared") if r == "shared" else Loc.t("gy_share_copied")
