extends Control
## "Duc trong dong": cast a Dong Son style bronze drum in five short stages (alloy, mould, furnace, pour, tuning).
## All rules live in src/core/bronze_cast_logic.gd; this screen only draws and gathers input.
## Args: back (scene to return to, default "minigames"). Saves bc_stars, bc_easy, bc_gallery, bc_runs, bc_relaxed.
## Game numbers are for play only. The drawn drum is a game picture, not a copy of any real drum.

const Platform := preload("res://src/core/platform.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const Logic = preload("res://src/core/bronze_cast_logic.gd")
const Access = preload("res://src/core/access.gd")

const BRONZE := Color("9a6a2c")
const BRONZE_DARK := Color("5e3d17")
const BRONZE_LIGHT := Color("d9a95a")
const PATINA := Color("6f8f7a")
const CRACK := Color("2a1a10")

enum Stage { MENU, ALLOY, MOULD, FURNACE, POUR, TUNE, RESULT }

var args: Dictionary = {}
var _stage := Stage.MENU
var _lv_n := 1
var _lv: Dictionary = {}
var _relaxed := false
var _seed := 1
var _scores: Dictionary = {}
var _tin := Logic.DEFAULT_TIN
var _lead := Logic.DEFAULT_LEAD
var _slots: Array = []
var _sel := 0
var _taps: Array = []
var _gclock := 0.0
var _furnace: Logic.Furnace
var _pour: Logic.Pour
var _acc := 0.0
var _running := false
var _blow := false
var _nudge_l := false
var _nudge_r := false
var _clock := 0.0
var _beats: Array[float] = []
var _tune_taps: Array = []
var _beat_click := 0
var _last_err := 9.0
var _stars := 0
var _total := 0.0
var _stage_done := false

var _content: VBoxContainer
var _stage_lbl: Label
var _body: VBoxContainer
var _view: Control
var _cont_btn: Button
var _info: Label
var _slot_btns: Array[Button] = []
var _sliders: Array[HSlider] = []
var _tap_label: Label


func _ready() -> void:
	_relaxed = bool(Save.get_v("bc_relaxed", false))
	_seed = int(Time.get_ticks_msec()) % 100000
	_content = Shell.open(self, Loc.t("bc_title"), str(args.get("back", "minigames")), {"help": _help_steps(), "on_help": _on_help})
	_stage_lbl = Shell.stat(_content, "stage")
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_content.add_child(_body)
	_show_menu()


# ---------------------------------------------------------------- helpers

func _help_steps() -> Array:
	var out: Array = []
	for i in range(1, 6):
		out.append(Loc.t("bc_help_%d" % i).trim_prefix("%d. " % i))  # the shell's coins carry the numbers
	return out


## The rules cover the screen: the fire, the pour and the beat wait.
func _on_help(open: bool) -> void:
	set_process(not open)
	_blow = false
	_nudge_l = false
	_nudge_r = false


func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_view = null
	_cont_btn = null
	_info = null
	_slot_btns.clear()
	_sliders.clear()
	_tap_label = null
	_running = false
	_blow = false
	_nudge_l = false
	_nudge_r = false


func _scroll_box(parent: Control, min_w: float = 300.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.custom_minimum_size = Vector2(min_w, 0)
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	return vb


func _text(vb: Control, key_or_text: String, size: int = 20, color: Color = UI.INK) -> Label:
	var t := Loc.t(key_or_text) if key_or_text.begins_with("bc_") else key_or_text
	var l := UI.label(t, size, color)
	l.custom_minimum_size = Vector2(280, 0)
	vb.add_child(l)
	return l


func _stage_head(idx: int, key: String) -> void:
	_stage_lbl.text = Loc.t("bc_stage_n") % [idx, 5, Loc.t(key)]


func _view_ctl(min_size: Vector2, drawer: Callable) -> Control:
	var c := Control.new()
	c.custom_minimum_size = min_size
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.draw.connect(func() -> void: drawer.call(c))
	_view = c
	return c


func _two_cols(view_min: Vector2, drawer: Callable) -> VBoxContainer:
	var hb := HBoxContainer.new()
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 16)
	_body.add_child(hb)
	hb.add_child(_view_ctl(view_min, drawer))
	return _scroll_box(hb, 300.0)


func _hold_button(text: String, down: Callable, up: Callable, min_size: Vector2) -> Button:
	var b := UI.primary(UI.button(text, func(): pass, min_size))
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	b.button_down.connect(down)
	b.button_up.connect(up)
	return b


func _continue_btn(vb: Control, enabled: bool, cb: Callable) -> void:
	_cont_btn = UI.primary(UI.button(Loc.t("bc_continue"), cb, Vector2(200, 56)))
	_cont_btn.disabled = not enabled
	vb.add_child(_cont_btn)


func _mname(id: String) -> String:
	return Loc.t("bc_m_" + id)


# ---------------------------------------------------------------- menu

func _show_menu() -> void:
	_stage = Stage.MENU
	_clear()
	var stars: Dictionary = Save.get_v("bc_stars", {})
	var easy: Dictionary = Save.get_v("bc_easy", {})
	var levels := VBoxContainer.new()
	levels.custom_minimum_size = Vector2(460, 0)
	levels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	levels.add_theme_constant_override("separation", UI.S2)
	var next: Button = null
	var full := 0
	for n in range(1, Logic.MAX_LEVEL + 1):
		var best := int(stars.get(str(n), 0))
		var eb := int(easy.get(str(n), 0))
		full += int(best >= 3)
		var b := UI.button((Loc.t("bc_level_btn") % [n, Loc.t("bc_size_%d" % n), best, eb]).replace("   (", "\n("), _start_level.bind(n), Vector2(300, 64))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if next == null and maxi(best, eb) == 0:
			next = UI.primary(b)
		levels.add_child(b)
	if next == null:
		next = UI.primary(levels.get_child(0))
	var relax := UI.button(Loc.t("bc_relaxed_on") if _relaxed else Loc.t("bc_relaxed_off"), func(): pass, Vector2(300, 56))
	relax.toggle_mode = true
	relax.button_pressed = _relaxed
	relax.toggled.connect(func(on: bool) -> void:
		_relaxed = on
		Save.set_v("bc_relaxed", on)
		Save.save()
		relax.text = Loc.t("bc_relaxed_on") if on else Loc.t("bc_relaxed_off"))
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", UI.S2)
	side.add_child(relax)
	side.add_child(UI.label(Loc.t("bc_relaxed_hint"), UI.T_CAPTION, UI.INK_SOFT))
	side.add_child(UI.heading(Loc.t("bc_gallery_t"), UI.T_H3))
	var gal: Array = Save.get_v("bc_gallery", [])
	if gal.is_empty():
		side.add_child(UI.label(Loc.t("bc_gallery_empty"), UI.T_CAPTION, UI.INK))
	else:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", UI.S2)
		flow.add_theme_constant_override("v_separation", UI.S2)
		side.add_child(flow)
		for g: Dictionary in gal.slice(maxi(0, gal.size() - 8)):
			var slots: Array = g.get("motifs", [])
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override("separation", UI.S1)
			var thumb := Control.new()
			thumb.custom_minimum_size = Vector2(108, 108)
			thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			thumb.draw.connect(func() -> void: draw_drum(thumb, Vector2(54, 54), 50.0, slots, 1.0))
			cell.add_child(thumb)
			var won := UI.stars(int(g.get("stars", 0)), 22.0, 3)
			won.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cell.add_child(won)
			flow.add_child(cell)
	side.add_child(UI.label(Loc.t("bc_runs_n") % int(Save.get_v("bc_runs", 0)), UI.T_CAPTION, UI.INK_SOFT))
	var steps: Array = Shell.steps([Loc.t("bc_intro")])
	if Save.mark_seen("bc_help"):  # first visit: the rules of all five stages, later they are behind the header's help
		Save.save()
		steps = _help_steps()
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side_px: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side_px[0]), side_px[1])
	room.add_child(levels)
	Shell.intro(_body, {"steps": steps, "extra": room, "aside": side, "wide": true, "note": Loc.t("bc_note"),
		"seal": "best" if full == Logic.MAX_LEVEL else ""})
	next.grab_focus()





func _start_level(n: int) -> void:
	_lv_n = n
	_lv = Logic.level(n, _relaxed)
	_scores = {}
	_tin = Logic.DEFAULT_TIN
	_lead = Logic.DEFAULT_LEAD
	_slots = []
	for i in int(_lv["slots"]):
		_slots.append("")
	_sel = 0
	_taps = []
	_seed += 1
	_show_alloy()


# ---------------------------------------------------------------- stage 1: alloy

func _show_alloy() -> void:
	_stage = Stage.ALLOY
	_clear()
	var vb := _two_cols(Vector2(420, 300), _draw_alloy)
	_stage_head(1, "bc_s1")
	_text(vb, "bc_s1_help", 19)
	_alloy_row(vb, "bc_tin", 0, Logic.TIN_MAX, _tin, func(v: float) -> void:
		_tin = int(v)
		_alloy_changed())
	_alloy_row(vb, "bc_lead", 1, Logic.LEAD_MAX, _lead, func(v: float) -> void:
		_lead = int(v)
		_alloy_changed())
	_info = _text(vb, "", 19, UI.INDIGO)
	_text(vb, "bc_gameonly", 16, UI.RED)
	_continue_btn(vb, true, _alloy_done)
	_alloy_changed()


func _alloy_row(vb: Control, key: String, idx: int, mx: int, val: int, cb: Callable) -> void:
	var l := UI.label(Loc.t(key), 20, UI.INK)
	vb.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = mx
	s.step = 1
	s.value = val
	s.custom_minimum_size = Vector2(160, 48)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(cb)
	_sliders.append(s)
	row.add_child(UI.button("-", func(): s.value = maxf(0.0, s.value - 1.0), Vector2(56, 56)))
	row.add_child(s)
	row.add_child(UI.button("+", func(): s.value = minf(float(mx), s.value + 1.0), Vector2(56, 56)))
	if idx == 0:
		s.grab_focus.call_deferred()


func _alloy_changed() -> void:
	var st: Dictionary = Logic.alloy_stats(_tin, _lead)
	if _info != null:
		_info.text = Loc.t("bc_mix") % [int(st["copper"]), _tin, _lead]
	if _view != null:
		_view.queue_redraw()


func _alloy_done() -> void:
	_scores["alloy"] = Logic.alloy_score(_tin, _lead, _lv)
	Sfx.play("click")
	_show_mould()


func _draw_alloy(c: Control) -> void:
	var st: Dictionary = Logic.alloy_stats(_tin, _lead)
	var a: Dictionary = _lv["alloy"]
	var w := c.size.x - 40.0
	var rows: Array = [
		["bc_bar_hard", float(st["hardness"]), 45.0, 65.0],
		["bc_bar_ring", float(st["ring"]), float(a["ring_need"]), 100.0],
		["bc_bar_flow", float(st["flow"]), float(a["flow_need"]), 100.0],
	]
	var y := 20.0
	for r: Array in rows:
		c.draw_string(UI.FONT_STRONG, Vector2(20, y + 18), Loc.t(r[0]), HORIZONTAL_ALIGNMENT_LEFT, w, UI.fs(20), UI.INK)
		var bar := Rect2(20, y + 28, w, 30)
		c.draw_rect(bar, UI.PAPER_DARK)
		var good := Rect2(20 + w * float(r[2]) / 100.0, y + 28, w * (float(r[3]) - float(r[2])) / 100.0, 30)
		c.draw_rect(good, Color(UI.GREEN, 0.45))
		c.draw_rect(Rect2(20, y + 28, w * float(r[1]) / 100.0, 30), Color(BRONZE, 0.85))
		c.draw_rect(bar, UI.INK, false, 2.0)
		c.draw_string(UI.FONT_BODY, Vector2(20, y + 82), Loc.t("bc_target_green"), HORIZONTAL_ALIGNMENT_LEFT, w, UI.fs(15), UI.GREEN)
		y += 96.0


# ---------------------------------------------------------------- stage 2: mould

func _show_mould() -> void:
	_stage = Stage.MOULD
	_clear()
	_taps = []
	_gclock = 0.0
	var vb := _two_cols(Vector2(380, 380), _draw_mould)
	_stage_head(2, "bc_s2")
	_text(vb, "bc_s2_help", 18)
	_text(vb, "bc_debate", 16, UI.INDIGO)
	_tap_label = _text(vb, "", 20, UI.RED)
	vb.add_child(_hold_button(Loc.t("bc_press"), _mould_tap, func(): pass, Vector2(280, 64)))
	_text(vb, "bc_slot_pick", 18)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)
	for i in _slots.size():
		var b := UI.button("", _select_slot.bind(i), Vector2(110, 56))
		b.toggle_mode = true
		_slot_btns.append(b)
		flow.add_child(b)
	_text(vb, "bc_motif_pick", 18)
	var pal := HFlowContainer.new()
	pal.add_theme_constant_override("h_separation", 6)
	pal.add_theme_constant_override("v_separation", 6)
	vb.add_child(pal)
	for m: String in Logic.MOTIFS:
		pal.add_child(UI.button(_mname(m), _place.bind(m), Vector2(130, 56)))
	_info = _text(vb, "", 17, UI.INDIGO)
	_continue_btn(vb, false, _mould_done)
	_refresh_slots()
	_mould_status()


func _refresh_slots() -> void:
	for i in _slot_btns.size():
		var name_t := Loc.t("bc_centre") if i == 0 else Loc.t("bc_ring_n") % i
		var m := str(_slots[i])
		_slot_btns[i].text = "%s: %s" % [name_t, _mname(m) if m != "" else "-"]
		_slot_btns[i].set_pressed_no_signal(i == _sel)
	if _info != null:
		var m := str(_slots[_sel])
		_info.text = Loc.t("bc_mh_" + m) if m != "" else Loc.t("bc_mh_none")
	if _view != null:
		_view.queue_redraw()


func _select_slot(i: int) -> void:
	_sel = i
	_refresh_slots()


func _place(m: String) -> void:
	_slots[_sel] = m
	Sfx.play("click")
	if _sel < _slots.size() - 1:
		_sel += 1
	_refresh_slots()


func _mould_tap() -> void:
	var n := int(_lv["gauge"]["taps"])
	if _taps.size() >= n:
		return
	_taps.append(_gclock)
	var s := Logic.gauge_tap_score(_gclock, float(_lv["gauge"]["period"]), float(_lv["gauge"]["half"]))
	Sfx.play("good" if s >= 0.5 else "bad", 0.6)
	_mould_status()


func _mould_status() -> void:
	var n := int(_lv["gauge"]["taps"])
	if _tap_label != null:
		_tap_label.text = Loc.t("bc_taps_left") % [_taps.size(), n]
	if _cont_btn != null:
		_cont_btn.disabled = _taps.size() < n


func _mould_done() -> void:
	_scores["mould"] = Logic.mould_score(_taps, _slots, _lv)
	_show_stage_intro(Stage.FURNACE)


func _draw_mould(c: Control) -> void:
	var w := c.size.x
	var g: Dictionary = _lv["gauge"]
	# smoothing gauge
	var bar := Rect2(20, 14, w - 40, 36)
	c.draw_rect(bar, UI.PAPER_DARK)
	var half := float(g["half"])
	c.draw_rect(Rect2(bar.position.x + bar.size.x * (0.5 - half), bar.position.y, bar.size.x * half * 2.0, bar.size.y), Color(UI.GREEN, 0.55))
	c.draw_rect(bar, UI.INK, false, 2.0)
	var pos := Logic.gauge_pos(_gclock, float(g["period"]))
	var mx := bar.position.x + bar.size.x * pos
	c.draw_line(Vector2(mx, bar.position.y - 6), Vector2(mx, bar.end.y + 6), UI.RED, 6.0)
	for t in _taps:
		var tx := bar.position.x + bar.size.x * Logic.gauge_pos(float(t), float(g["period"]))
		c.draw_circle(Vector2(tx, bar.end.y + 10), 5.0, UI.INDIGO)
	# the mould drawing: sand-coloured clay with the chosen motifs
	var ctr := Vector2(w * 0.5, 62.0 + (c.size.y - 62.0) * 0.5)
	var r := minf(w * 0.46, (c.size.y - 70.0) * 0.5) * (0.6 + 0.4 * float(_lv["drum_r"]))
	draw_drum(c, ctr, r, _slots, 1.0, Color("c8a878"), _sel)


func _process(delta: float) -> void:
	match _stage:
		Stage.MOULD:
			if _taps.size() < int(_lv["gauge"]["taps"]):
				_gclock += delta
				if _view != null:
					_view.queue_redraw()
		Stage.FURNACE:
			if _running:
				_acc += delta
				var guard := 0
				while _acc >= Logic.TICK and guard < 8 and not _furnace.done:
					_acc -= Logic.TICK
					_furnace.tick(Logic.TICK, _blow)
					guard += 1
				if _view != null:
					_view.queue_redraw()
				if _furnace.done:
					_stage_end(_furnace.score())
		Stage.POUR:
			if _running:
				_acc += delta
				var guard2 := 0
				var inp := (1 if (_nudge_r or Input.is_action_pressed("ui_right")) else 0) - (1 if (_nudge_l or Input.is_action_pressed("ui_left")) else 0)
				while _acc >= Logic.TICK and guard2 < 8 and not _pour.done:
					_acc -= Logic.TICK
					_pour.tick(Logic.TICK, inp)
					guard2 += 1
				if _view != null:
					_view.queue_redraw()
				if _pour.done:
					_stage_end(_pour.score())
		Stage.TUNE:
			if _running:
				_clock += delta
				if _beat_click < _beats.size() and _clock >= _beats[_beat_click]:
					Sfx.play("click", 0.5, 0.7)
					_beat_click += 1
				if _view != null:
					_view.queue_redraw()
				if _clock > _beats[_beats.size() - 1] + float(_lv["tune"]["tol"]) + 0.8:
					_stage_end(Logic.tune_score(_beats, _tune_taps, float(_lv["tune"]["tol"])))


# ---------------------------------------------------------------- stages 3-5: intro, run, end

func _show_stage_intro(st: Stage) -> void:
	_stage = st
	_clear()
	_stage_done = false
	_acc = 0.0
	_clock = 0.0
	var idx := int(st)
	var keys := {Stage.FURNACE: "furnace", Stage.POUR: "pour", Stage.TUNE: "tune"}
	var k: String = keys[st]
	var drawer: Callable = {Stage.FURNACE: _draw_furnace, Stage.POUR: _draw_pour, Stage.TUNE: _draw_tune}[st]
	var vb := _two_cols(Vector2(420, 360), drawer)
	_stage_head(idx, "bc_s%d" % idx)
	_text(vb, "bc_%s_help" % k, 19)
	_info = _text(vb, "", 20, UI.INDIGO)
	var start := UI.primary(UI.button(Loc.t("bc_start"), _begin_stage, Vector2(220, 60)))
	start.name = "StartBtn"
	vb.add_child(start)
	start.grab_focus.call_deferred()
	match st:
		Stage.FURNACE:
			_furnace = Logic.Furnace.new(_lv, _seed)
		Stage.POUR:
			var flow := float(Logic.alloy_stats(_tin, _lead)["flow"])
			_pour = Logic.Pour.new(_lv, flow, _seed)
		Stage.TUNE:
			_beats = Logic.tune_beats(_lv)
			_tune_taps = []
			_beat_click = 0
			_last_err = 9.0
	_view.queue_redraw()


func _begin_stage() -> void:
	# replace the start button by the action buttons
	var col: Node = _view.get_parent().get_child(1).get_child(0)
	var start: Node = col.get_node_or_null("StartBtn")
	if start != null:
		start.queue_free()
	_running = true
	match _stage:
		Stage.FURNACE:
			var b := _hold_button(Loc.t("bc_blow"), func(): _blow = true, func(): _blow = false, Vector2(300, 100))
			col.add_child(b)
			b.grab_focus.call_deferred()
		Stage.POUR:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			col.add_child(row)
			var bl := _hold_button("< " + Loc.t("bc_tilt_l"), func(): _nudge_l = true, func(): _nudge_l = false, Vector2(190, 100))
			var br := _hold_button(Loc.t("bc_tilt_r") + " >", func(): _nudge_r = true, func(): _nudge_r = false, Vector2(190, 100))
			row.add_child(bl)
			row.add_child(br)
		Stage.TUNE:
			var b2 := UI.primary(UI.button(Loc.t("bc_tap"), _tune_tap, Vector2(300, 100)))
			b2.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
			col.add_child(b2)
			b2.grab_focus.call_deferred()


func _tune_tap() -> void:
	if not _running:
		return
	_tune_taps.append(_clock)
	var best := 9.0
	var signed := 0.0
	for b in _beats:
		if absf(_clock - b) < best:
			best = absf(_clock - b)
			signed = _clock - b
	_last_err = signed
	Sfx.play("good" if best < float(_lv["tune"]["tol"]) * 0.5 else "click", 0.7)


func _stage_end(score: float) -> void:
	if _stage_done:
		return
	_stage_done = true
	_running = false
	var key := {Stage.FURNACE: "furnace", Stage.POUR: "pour", Stage.TUNE: "tune"}[_stage] as String
	_scores[key] = score
	_view.queue_redraw()
	var col: Node = _view.get_parent().get_child(1).get_child(0)
	if _info != null:
		_info.text = Loc.t("bc_stage_score") % int(round(score * 100.0))
	for c in col.get_children():
		if c is Button or c is HBoxContainer:
			c.queue_free()
	var nxt: Callable = _next_after_stage
	var b := UI.primary(UI.button(Loc.t("bc_continue"), nxt, Vector2(220, 60)))
	col.add_child(b)
	b.grab_focus.call_deferred()
	Sfx.play("good" if score >= 0.5 else "bad")


func _next_after_stage() -> void:
	match _stage:
		Stage.FURNACE:
			_show_stage_intro(Stage.POUR)
		Stage.POUR:
			_show_stage_intro(Stage.TUNE)
		_:
			_show_result()


func _input(event: InputEvent) -> void:
	if _stage == Stage.POUR and _running and (event.is_action("ui_left") or event.is_action("ui_right")):
		get_viewport().set_input_as_handled()  # arrows steer the pour, not the focus


# ---------------------------------------------------------------- drawing of stages 3-5

func _draw_furnace(c: Control) -> void:
	var f := _furnace
	var w := c.size.x
	var h := c.size.y
	# clay furnace with fire that grows with the bellows
	var fc := Vector2(w * 0.38, h * 0.62)
	c.draw_circle(fc, minf(w, h) * 0.30, Color("b08a5a"))
	c.draw_circle(fc, minf(w, h) * 0.30, UI.INK, false, 3.0)
	var glow := clampf((f.temp - 20.0) / 100.0, 0.0, 1.0)
	c.draw_circle(fc + Vector2(0, 14), minf(w, h) * (0.10 + 0.12 * glow), Color(1.0, 0.45 + 0.4 * glow, 0.1, 0.9))
	c.draw_rect(Rect2(fc.x - 50, fc.y + minf(w, h) * 0.30 - 4, 100, 10), UI.INK)
	# bellows
	var sq := 1.0 - 0.45 * f.press
	c.draw_rect(Rect2(w * 0.02, fc.y - 24, 70.0 * sq, 48), Color("8a5a2a"))
	c.draw_rect(Rect2(w * 0.02, fc.y - 24, 70.0 * sq, 48), UI.INK, false, 3.0)
	# thermometer
	var tx := w - 70.0
	var top := 20.0
	var bot := h - 90.0
	var span := bot - top
	var ty := func(t: float) -> float: return bot - span * (t - Logic.T_AMBIENT) / (Logic.T_MAX - Logic.T_AMBIENT)
	c.draw_rect(Rect2(tx, top, 36, span), UI.PAPER_DARK)
	c.draw_rect(Rect2(tx, ty.call(f.hi), 36, ty.call(f.lo) - ty.call(f.hi)), Color(UI.GREEN, 0.6))
	c.draw_rect(Rect2(tx, top, 36, span), UI.INK, false, 3.0)
	c.draw_line(Vector2(tx - 12, ty.call(f.temp)), Vector2(tx + 48, ty.call(f.temp)), UI.RED, 6.0)
	c.draw_string(UI.FONT_BODY, Vector2(tx - 60, top + 14), Loc.t("bc_hot"), HORIZONTAL_ALIGNMENT_RIGHT, 56, UI.fs(15), UI.INK)
	c.draw_string(UI.FONT_BODY, Vector2(tx - 60, bot), Loc.t("bc_cold"), HORIZONTAL_ALIGNMENT_RIGHT, 56, UI.fs(15), UI.INK)
	c.draw_string(UI.FONT_STRONG, Vector2(tx - 90, ty.call(f.hi) + 20), Loc.t("bc_window"), HORIZONTAL_ALIGNMENT_RIGHT, 86, UI.fs(15), UI.GREEN)
	# fuel and progress bars
	c.draw_string(UI.FONT_STRONG, Vector2(10, h - 56), Loc.t("bc_fuel"), HORIZONTAL_ALIGNMENT_LEFT, 200, UI.fs(16), UI.INK)
	c.draw_rect(Rect2(10, h - 48, w - 20, 16), UI.PAPER_DARK)
	c.draw_rect(Rect2(10, h - 48, (w - 20) * f.fuel / 100.0, 16), Color("3b2a22"))
	c.draw_rect(Rect2(10, h - 48, w - 20, 16), UI.INK, false, 2.0)
	c.draw_rect(Rect2(10, h - 22, w - 20, 14), UI.PAPER_DARK)
	var prog := clampf(f.timer / f.dur, 0.0, 1.0) if f.warmed else 0.0
	c.draw_rect(Rect2(10, h - 22, (w - 20) * prog, 14), UI.GREEN)
	c.draw_rect(Rect2(10, h - 22, w - 20, 14), UI.INK, false, 2.0)
	if _running and not f.warmed:
		c.draw_string(UI.FONT_STRONG, Vector2(0, 40), Loc.t("bc_warming"), HORIZONTAL_ALIGNMENT_CENTER, w - 120, UI.fs(20), UI.RED)


func _draw_pour(c: Control) -> void:
	var p := _pour
	var w := c.size.x
	var h := c.size.y
	var cx := w * 0.5
	var sx := cx + p.tilt * w * 0.38        # where the lip of the crucible is
	var lip := Vector2(sx, h * 0.22)
	# crucible
	c.draw_circle(lip + Vector2(30, -26), 40.0, Color("5a5148"))
	c.draw_circle(lip + Vector2(30, -26), 40.0, UI.INK, false, 3.0)
	# stream
	var floor_y := h * 0.62
	c.draw_line(lip, Vector2(sx, floor_y), Color("ffb347"), 8.0)
	# sprue funnel and its zone
	var zhalf := p.zone * w * 0.38
	c.draw_rect(Rect2(cx - zhalf, floor_y, zhalf * 2.0, 10), Color(UI.GREEN, 0.7))
	c.draw_colored_polygon(PackedVector2Array([Vector2(cx - zhalf - 14, floor_y + 10), Vector2(cx + zhalf + 14, floor_y + 10), Vector2(cx + zhalf * 0.4, floor_y + 70), Vector2(cx - zhalf * 0.4, floor_y + 70)]), Color("8a7a60"))
	c.draw_string(UI.FONT_STRONG, Vector2(0, floor_y + 96), Loc.t("bc_sprue"), HORIZONTAL_ALIGNMENT_CENTER, w, UI.fs(16), UI.GREEN)
	# volume bars: clean metal in the mould, spilled metal on the floor
	c.draw_rect(Rect2(10, h - 40, w - 20, 16), UI.PAPER_DARK)
	c.draw_rect(Rect2(10, h - 40, (w - 20) * clampf(p.clean / Logic.POUR_VOLUME, 0.0, 1.0), 16), Color("e08a1e"))
	c.draw_rect(Rect2(10, h - 40, w - 20, 16), UI.INK, false, 2.0)
	c.draw_string(UI.FONT_BODY, Vector2(10, h - 8), Loc.t("bc_spilled") % int(p.spill), HORIZONTAL_ALIGNMENT_LEFT, w - 20, UI.fs(16), UI.RED)


func _draw_tune(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var ctr := Vector2(w * 0.5, h * 0.48)
	var tr := minf(w, h) * 0.16
	draw_drum(c, ctr, tr * 1.6, _slots, 1.0)
	c.draw_arc(ctr, tr, 0.0, TAU, 48, UI.RED, 5.0, true)
	if _running:
		for b in _beats:
			var left := b - _clock
			if left > -0.25 and left < 1.0:
				var k := tr * (1.0 + maxf(left, 0.0) * 1.2)
				c.draw_arc(ctr, k, 0.0, TAU, 48, Color(UI.PAPER, 0.9), 6.0, true)
				c.draw_arc(ctr, k, 0.0, TAU, 48, UI.INK, 2.0, true)
		if _last_err < 8.0:
			var key := "bc_early" if _last_err < -0.03 else ("bc_late" if _last_err > 0.03 else "bc_perfect")
			c.draw_string(UI.FONT_STRONG, Vector2(0, h - 20), Loc.t(key), HORIZONTAL_ALIGNMENT_CENTER, w, UI.fs(24), UI.INDIGO)
		c.draw_string(UI.FONT_BODY, Vector2(0, 28), "%d / %d" % [mini(_beat_click, _beats.size()), _beats.size()], HORIZONTAL_ALIGNMENT_CENTER, w, UI.fs(18), UI.INK)


# ---------------------------------------------------------------- result

func _show_result() -> void:
	_stage = Stage.RESULT
	_clear()
	_total = Logic.total(_scores)
	_stars = Logic.stars(_total, _relaxed)
	var before := int((Save.get_v("bc_easy" if _relaxed else "bc_stars", {}) as Dictionary).get(str(_lv_n), 0))
	var upd: Dictionary = Logic.record({"bc_stars": Save.get_v("bc_stars", {}), "bc_easy": Save.get_v("bc_easy", {}),
		"bc_gallery": Save.get_v("bc_gallery", []), "bc_runs": Save.get_v("bc_runs", 0)}, _lv_n, _stars, _slots, _relaxed)
	for k: String in upd:
		Save.set_v(k, upd[k])
	Save.save()
	Sfx.play("win" if _stars > 0 else "lose")
	var parts: Array[String] = []
	for k: String in ["alloy", "mould", "furnace", "pour", "tune"]:
		parts.append("%s: %d%%" % [Loc.t("bc_sc_" + k), int(round(float(_scores.get(k, 0.0)) * 100.0))])
	var stats: Array = [Loc.t("bc_stars_n") % [_stars, 3], "  ·  ".join(parts)]
	if _stars == 0:
		stats.append(Loc.t("bc_fail_hint"))
	var cards: Array = Logic.data()["cards"]
	var cid := str(cards[(int(Save.get_v("bc_runs", 1)) + _lv_n) % cards.size()])
	var drum := Control.new()
	drum.custom_minimum_size = Vector2(190, 190)
	drum.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	drum.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drum.draw.connect(func() -> void: _draw_result(drum))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", UI.S1)
	words.add_child(UI.heading(Loc.t("bc_card_head"), UI.T_H3))
	words.add_child(UI.label(Loc.t("bc_%s_t" % cid), UI.T_BODY, UI.INDIGO))
	words.add_child(UI.label(Loc.t("bc_%s_b" % cid), UI.T_CAPTION, UI.INK))
	var museum := HBoxContainer.new()  # the drum just cast stands beside a real one's story
	museum.add_theme_constant_override("separation", UI.S4)
	museum.add_child(drum)
	museum.add_child(words)
	var buttons: Array = [[Loc.t("bc_to_menu"), _show_menu, "quiet"], [Loc.t("bc_again"), _start_level.bind(_lv_n), ""]]
	if _stars > 0 and _lv_n < Logic.MAX_LEVEL:
		buttons.append([Loc.t("bc_next"), _start_level.bind(_lv_n + 1), "primary"])
	Shell.finish(_body, {"won": _stars > 0, "head": Loc.t("bc_result_ok") if _stars > 0 else Loc.t("bc_result_fail"), "stars": _stars,
		"new_best": _stars > before, "stats": stats, "body": UI.card(museum), "note": Loc.t("bc_gameonly"), "buttons": buttons})


func _draw_result(c: Control) -> void:
	var r := minf(c.size.x, c.size.y) * 0.46 * (0.6 + 0.4 * float(_lv["drum_r"]))
	draw_drum(c, c.size * 0.5, r, _slots, clampf(_total, 0.0, 1.0))


# ---------------------------------------------------------------- the procedural drum

## Draws a drum face seen from above: a central sun and rings of motifs (slots[0] = centre, then rings
## from inside out). quality < 0.45 shows cracks. A game picture, not a copy of any real drum.
## base: metal colour (clay colour for the mould). hilite: index of the slot to outline, or -1.
static func draw_drum(c: Control, ctr: Vector2, r: float, slots: Array, quality: float = 1.0,
		base: Color = BRONZE, hilite: int = -1) -> void:
	var metal := base
	if base == BRONZE:
		metal = BRONZE.lerp(PATINA, clampf(0.0 + (1.0 - quality) * 0.5, 0.0, 0.5))
	c.draw_circle(ctr, r + maxf(4.0, r * 0.05), BRONZE_DARK)
	c.draw_circle(ctr, r, metal)
	var rings := maxi(slots.size() - 1, 1)
	var core := r * 0.30
	var rw := (r * 0.94 - core) / float(rings)
	c.draw_arc(ctr, core, 0.0, TAU, 64, BRONZE_DARK, 2.0, true)
	for i in rings + 1:
		c.draw_arc(ctr, core + rw * i, 0.0, TAU, 80, BRONZE_DARK, 2.0, true)
	c.draw_arc(ctr, r * 0.97, 0.0, TAU, 96, BRONZE_LIGHT, 2.0, true)
	# centre
	if slots.size() > 0:
		var m0 := str(slots[0])
		if m0 == "sun":
			_sun(c, ctr, core * 0.92)
		elif m0 != "":
			_motif(c, m0, ctr, 0.0, core * 0.55)
	# rings
	for i in range(1, slots.size()):
		var m := str(slots[i])
		var rm := core + rw * (i - 0.5)
		if m == "":
			continue
		var s := rw * 0.40
		var k := clampi(int(TAU * rm / (s * 2.6)), 6, 30)
		for j in k:
			var a := TAU * j / float(k)
			_motif(c, m, ctr + Vector2.from_angle(a) * rm, a, s)
	if hilite >= 0 and hilite < slots.size():
		if hilite == 0:
			c.draw_arc(ctr, core + 2.0, 0.0, TAU, 64, UI.RED, 4.0, true)
		else:
			c.draw_arc(ctr, core + rw * (hilite - 0.5), 0.0, TAU, 80, Color(UI.RED, 0.7), maxf(4.0, rw * 0.9), true)
	if quality < 0.45:
		for k in 4:
			var a0 := 0.7 + k * 1.6
			var p0 := ctr + Vector2.from_angle(a0) * r * 0.25
			var p1 := ctr + Vector2.from_angle(a0 + 0.25) * r * 0.55
			var p2 := ctr + Vector2.from_angle(a0 - 0.1) * r * 0.9
			c.draw_polyline(PackedVector2Array([p0, p1, p2]), CRACK, 3.0, true)


static func _sun(c: Control, ctr: Vector2, rr: float) -> void:
	var star := PackedVector2Array()
	for k in 28:   # 14 rays
		star.append(ctr + Vector2.from_angle(-PI * 0.5 + TAU * k / 28.0) * rr * (1.0 if k % 2 == 0 else 0.45))
	c.draw_colored_polygon(star, BRONZE_LIGHT)
	star.append(star[0])
	c.draw_polyline(star, BRONZE_DARK, 2.0, true)
	c.draw_circle(ctr, rr * 0.22, BRONZE_DARK)


## One small motif. Local axes: x runs along the ring (tangent), y points outward from the centre.
static func _motif(c: Control, id: String, pos: Vector2, ang: float, s: float) -> void:
	var tx := Vector2.from_angle(ang + PI * 0.5)
	var ty := Vector2.from_angle(ang)
	var P := func(x: float, y: float) -> Vector2: return pos + tx * x * s + ty * y * s
	var col := BRONZE_DARK
	var w := maxf(1.5, s * 0.12)
	match id:
		"sun":
			c.draw_circle(pos, s * 0.25, col)
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0)
				c.draw_line(pos + d * s * 0.35, pos + d * s * 0.75, col, w)
		"bird":
			c.draw_line(P.call(-0.9, 0.0), P.call(0.6, 0.0), col, w * 1.4)
			c.draw_line(P.call(-0.2, 0.0), P.call(-0.7, 0.7), col, w)
			c.draw_line(P.call(-0.2, 0.0), P.call(-0.7, -0.7), col, w)
			c.draw_circle(P.call(0.8, 0.0), s * 0.18, col)
		"boat":
			c.draw_polyline(PackedVector2Array([P.call(-1.0, 0.0), P.call(-0.7, -0.4), P.call(0.7, -0.4), P.call(1.0, 0.0)]), col, w * 1.3)
			for x in [-0.4, 0.0, 0.4]:
				c.draw_line(P.call(x, 0.0), P.call(x, 0.6), col, w)
				c.draw_circle(P.call(x, 0.75), s * 0.12, col)
		"people":
			c.draw_circle(P.call(0.0, 0.45), s * 0.17, col)
			for f in [-0.25, 0.0, 0.25]:
				c.draw_line(P.call(f * 0.5, 0.62), P.call(f, 0.98), col, w * 0.8)   # feather crown
			c.draw_line(P.call(0.0, 0.28), P.call(0.0, -0.3), col, w)
			c.draw_line(P.call(-0.4, 0.1), P.call(0.4, 0.1), col, w)
			c.draw_line(P.call(0.0, -0.3), P.call(-0.3, -0.8), col, w)
			c.draw_line(P.call(0.0, -0.3), P.call(0.3, -0.8), col, w)
		"deer":
			c.draw_line(P.call(-0.6, 0.0), P.call(0.4, 0.0), col, w * 1.8)
			for x in [-0.55, -0.25, 0.15, 0.4]:
				c.draw_line(P.call(x, 0.0), P.call(x, -0.6), col, w)
			c.draw_line(P.call(0.4, 0.0), P.call(0.7, 0.5), col, w * 1.2)
			c.draw_line(P.call(0.7, 0.5), P.call(0.55, 0.9), col, w)
			c.draw_line(P.call(0.7, 0.5), P.call(0.85, 0.9), col, w)
		"circles":
			for x in [-0.55, 0.55]:
				c.draw_arc(P.call(x, 0.0), s * 0.5, 0.0, TAU, 20, col, w, true)
				c.draw_circle(P.call(x, 0.0), s * 0.11, col)


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return _stage == Stage.MENU or _stage == Stage.RESULT
