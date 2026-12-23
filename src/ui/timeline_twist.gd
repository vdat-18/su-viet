extends Control
## "Dat vao dong thoi gian": Timeline-style card game against a friendly bot, or 2 players on one device.
## Logic: src/core/timeline_twist.gd. Cards: src/data/today.json (events with an exact year, AI draft).
## Tap a gap of the row to place the card (left / right + Enter on a keyboard or gamepad). Static screens:
## nothing animates or redraws while idle. Every step ends with a Continue button, no timers.
## Args: back (scene to return to, default "menu"), mode ("solo" / "duo"), level ("easy" / "normal" / "hard"),
##       seed (int, fixed deck for tests). With mode set the setup screen is skipped.

const TT := preload("res://src/core/timeline_twist.gd")

var args: Dictionary = {}
var _body: VBoxContainer
var _mode := TT.MODE_SOLO
var _level := TT.NORMAL
var _seed := 0
var _s: Dictionary = {}
var _res: Dictionary = {}
var _phase := "setup"     # setup | place | result | summary
var _compact := false
var _gap_btns: Array = []
var _continue_btn: Button


func _ready() -> void:
	var content := UI.page(self, Loc.t("tt_title"), str(args.get("back", "menu")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	content.add_child(_body)
	_compact = get_viewport_rect().size.y < 520.0
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if str(args.get("mode", "")) in [TT.MODE_SOLO, TT.MODE_DUO]:
		_mode = str(args["mode"])
		if str(args.get("level", "")) in TT.LEVELS:
			_level = str(args["level"])
		start_game()
	else:
		show_setup()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	_gap_btns = []
	_continue_btn = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	return vb


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


static func fmt_year(y: int) -> String:
	return (Loc.t("tt_bce") % str(-y)) if y < 0 else (Loc.t("tt_ce") % str(y))


func _name(p: int) -> String:
	if _mode == TT.MODE_SOLO:
		return Loc.t("tt_you") if p == 0 else Loc.t("tt_bot")
	return Loc.t("tt_p1") if p == 0 else Loc.t("tt_p2")


# ---- setup ---------------------------------------------------------------------------------------

func show_setup() -> void:
	_phase = "setup"
	_clear()
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("tt_howto"), 22 if not _compact else 19, UI.INK))
	vb.add_child(UI.label(Loc.t("tt_note_draft"), 17, UI.INDIGO))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	row.add_child(_choice(Loc.t("tt_mode_solo"), _mode == TT.MODE_SOLO, func(): _mode = TT.MODE_SOLO; show_setup()))
	row.add_child(_choice(Loc.t("tt_mode_duo"), _mode == TT.MODE_DUO, func(): _mode = TT.MODE_DUO; show_setup()))
	if _mode == TT.MODE_SOLO:
		vb.add_child(UI.label(Loc.t("tt_level_label"), 21, UI.INDIGO))
		var lr := HBoxContainer.new()
		lr.add_theme_constant_override("separation", 12)
		vb.add_child(lr)
		for lv in TT.LEVELS:
			lr.add_child(_choice(Loc.t("tt_level_" + lv), _level == lv, func(): _level = lv; show_setup()))
		vb.add_child(UI.label(Loc.t("tt_level_help_" + _level), 18, UI.INK))
	vb.add_child(_btn(Loc.t("tt_start"), start_game, 64))


func _choice(text: String, on: bool, cb: Callable) -> Button:
	var b := _btn(("> %s <" % text) if on else text, cb)
	return b


# ---- play ----------------------------------------------------------------------------------------

func start_game() -> void:
	_s = TT.new_game(_seed, _mode, _level)
	_res = {}
	if TT.over(_s):
		show_empty()
		return
	_begin_turn()


func show_empty() -> void:
	_clear()
	_body.add_child(UI.label(Loc.t("tt_empty"), 24, UI.RED))


func _begin_turn() -> void:
	if TT.is_bot_turn(_s):
		var gap := TT.bot_gap(_s)
		_res = TT.place(_s, gap)
		_phase = "result"
	else:
		_phase = "place"
		_res = {}
	_render()


## Called by the player's tap on gap g (also by keyboard / gamepad Enter on a focused gap).
func place_at(gap: int) -> void:
	if _phase != "place":
		return
	var r := TT.place(_s, gap)
	if r.is_empty():
		return
	_res = r
	_phase = "result"
	_render()


func _continue() -> void:
	if _phase != "result":
		return
	if TT.over(_s):
		show_summary()
	else:
		_begin_turn()


func _render() -> void:
	_clear()
	var cur: int = int(_res["player"]) if _phase == "result" else int(_s["turn"])
	# status line
	var st := HBoxContainer.new()
	st.add_theme_constant_override("separation", 14)
	_body.add_child(st)
	var who := Loc.t("tt_turn") % _name(cur)
	var l1 := UI.label(who, 24 if not _compact else 20, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	st.add_child(l1)
	var l2 := UI.label(Loc.t("tt_counts") % [_name(0), TT.hand_size(_s, 0), _name(1), TT.hand_size(_s, 1), (_s["deck"] as Array).size()],
		19 if not _compact else 16, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st.add_child(l2)
	# card / result panel
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_body.add_child(top)
	var pp := PanelContainer.new()
	pp.add_theme_stylebox_override("panel", UI.box(UI.PAPER, UI.GOLD if _phase == "result" else UI.RED, 12, 4, 10))
	pp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(pp)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	pp.add_child(pv)
	if _phase == "place":
		var c := TT.current_card(_s)
		pv.add_child(UI.label(Loc.t("tt_year_hidden") + "  " + Loc.pick(c["title"]), 26 if not _compact else 20, UI.INK))
		pv.add_child(UI.label(Loc.t("tt_prompt"), 18 if not _compact else 15, UI.INDIGO))
	else:
		var c: Dictionary = _res["card"]
		var head := Loc.t("tt_right") if bool(_res["ok"]) else Loc.t("tt_wrong")
		pv.add_child(UI.label(head, 24 if not _compact else 20, UI.GREEN if bool(_res["ok"]) else UI.RED))
		pv.add_child(UI.label("%s: %s" % [Loc.pick(c["title"]), fmt_year(int(_res["year"]))], 22 if not _compact else 18, UI.INK))
		if not bool(_res["ok"]):
			pv.add_child(UI.label(Loc.t("tt_back_to_deck"), 17 if not _compact else 15, UI.INDIGO))
		_continue_btn = UI.button(Loc.t("tt_continue"), _continue, Vector2(190, 64))
		top.add_child(_continue_btn)
	_body.add_child(_row_scroll())
	if _phase == "result":
		_focus.call_deferred(_continue_btn)
	elif not _gap_btns.is_empty():
		_focus.call_deferred(_gap_btns[_gap_btns.size() / 2])


func _row_scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.follow_focus = true
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	sc.add_child(hb)
	var row: Array = _s["row"]
	var placed := -1
	if _phase == "result" and bool(_res["ok"]):
		placed = int(_res["gap"])
	var h := 104.0 if _compact else 150.0
	for i in row.size() + 1:
		if _phase == "place":
			var gb := UI.button("+", place_at.bind(i), Vector2(60, h))
			gb.tooltip_text = Loc.t("tt_gap_here")
			gb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hb.add_child(gb)
			_gap_btns.append(gb)
		else:
			var sp := Control.new()
			sp.custom_minimum_size = Vector2(16, 0)
			hb.add_child(sp)
		if i < row.size():
			hb.add_child(_card_view(row[i], i == placed, h))
	return sc


func _card_view(c: Dictionary, hot: bool, h: float) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(170, h)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", UI.box(UI.PAPER_DARK if not hot else UI.PAPER, UI.GOLD if hot else UI.INK, 10, 4 if hot else 2, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	v.add_child(UI.label(fmt_year(int(c["year"])), 22 if not _compact else 18, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false))
	var t := UI.label(Loc.pick(c["title"]), 17 if not _compact else 14, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	t.custom_minimum_size = Vector2(150, 0)
	v.add_child(t)
	return p


# ---- summary -------------------------------------------------------------------------------------

func show_summary() -> void:
	_phase = "summary"
	_clear()
	var w := TT.winner(_s)
	var msg := Loc.t("tt_draw") if w < 0 else (Loc.t("tt_win") % _name(w))
	if _mode == TT.MODE_SOLO and w == 0:
		msg = Loc.t("tt_win_you")
	_body.add_child(UI.label(msg, 30 if not _compact else 24, UI.RED))
	var vb := _scroll()
	vb.add_child(UI.label(Loc.t("tt_summary_intro"), 20 if not _compact else 17, UI.INDIGO))
	for c in TT.revealed(_s):
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(UI.PAPER_DARK, UI.INK, 10, 2, 8))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		p.add_child(v)
		v.add_child(UI.label("%s - %s" % [fmt_year(int(c["year"])), Loc.pick(c["title"])], 22 if not _compact else 18, UI.RED))
		v.add_child(UI.label(Loc.t("tt_why") + " " + Loc.pick(c["why"]), 18 if not _compact else 15, UI.INK))
		vb.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	row.add_child(_btn(Loc.t("tt_again"), func(): _seed = int(Time.get_ticks_msec()) + randi(); show_setup()))
	row.add_child(_btn(Loc.t("tt_menu"), func(): Fx.goto(str(args.get("back", "menu")), {})))
