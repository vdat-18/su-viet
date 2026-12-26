extends Control
## "Dat vao dong thoi gian": Timeline-style card game against a friendly bot, or 2 players on one device.
## Logic: src/core/timeline_twist.gd. Cards: src/data/today.json (events with an exact year, AI draft).
## Tap a gap of the row to place the card (left / right + Enter on a keyboard or gamepad). Static screens:
## nothing animates or redraws while idle. Every step ends with a Continue button, no timers.
## Args: back (scene to return to, default "menu"), mode ("solo" / "duo"), level ("easy" / "normal" / "hard"),
##       seed (int, fixed deck for tests). With mode set the setup screen is skipped.

const Shell := preload("res://src/ui/game_shell.gd")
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
	_body = Shell.open(self, Loc.t("tt_title"), str(args.get("back", "menu")), {"help": Shell.steps([Loc.t("tt_howto"), Loc.t("tt_note_draft")])})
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
	var opts := VBoxContainer.new()
	opts.add_theme_constant_override("separation", UI.S4)
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", UI.S3)
	opts.add_child(modes)
	var levels := VBoxContainer.new()   # only against the bot
	levels.add_theme_constant_override("separation", UI.S3)
	opts.add_child(levels)
	levels.add_child(UI.label(Loc.t("tt_level_label"), UI.T_BODY, UI.INDIGO))
	var lr := HFlowContainer.new()   # narrow column with large text: wrap the row, not the words
	lr.add_theme_constant_override("h_separation", UI.S2)
	lr.add_theme_constant_override("v_separation", UI.S2)
	levels.add_child(lr)
	var about := UI.label("", UI.T_CAPTION, UI.INK_SOFT)
	levels.add_child(about)
	var picks: Dictionary = {}   # mode or level -> button
	var sync := func():
		for k: String in picks:
			UI.selected(picks[k], k == _mode or k == _level)
		levels.visible = _mode == TT.MODE_SOLO
		about.text = Loc.t("tt_level_help_" + _level)
	for m: String in [TT.MODE_SOLO, TT.MODE_DUO]:
		picks[m] = _btn(Loc.t("tt_mode_" + m), func(): _mode = m; sync.call(), 64)
		modes.add_child(picks[m])
	for lv: String in TT.LEVELS:
		picks[lv] = _btn(Loc.t("tt_level_" + lv), func(): _level = lv; sync.call(), 64)
		(picks[lv] as Button).autowrap_mode = TextServer.AUTOWRAP_OFF
		lr.add_child(picks[lv])
	sync.call()
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("tt_howto")]), "extra": opts, "wide": true, "note": Loc.t("tt_note_draft"),
		"start_text": Loc.t("tt_start"), "start": start_game})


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
	Shell.intro(_body, {"steps": [Loc.t("tt_empty")]})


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
	var who := Loc.t("tt_turn_you") if _mode == TT.MODE_SOLO and cur == 0 else Loc.t("tt_turn") % _name(cur)
	var l1 := UI.label(who, 24 if not _compact else 20, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
	st.add_child(l1)
	var counts := (Loc.t("tt_counts") % [_name(0), TT.hand_size(_s, 0), _name(1), TT.hand_size(_s, 1), (_s["deck"] as Array).size()]).split(" | ")
	var l2 := UI.label(counts[2], 19 if not _compact else 16, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st.add_child(l2)
	for p in 2:   # cards left in each hand
		Shell.stat(_body, "p%d" % p, "").text = counts[p]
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
		_continue_btn = UI.primary(UI.button(Loc.t("tt_continue"), _continue, Vector2(190, 64)))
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
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(hb)
	var row: Array = _s["row"]
	var placed := -1
	if _phase == "result" and bool(_res["ok"]):
		placed = int(_res["gap"])
	var h := 104.0 if _compact else 240.0
	for i in row.size() + 1:
		if _phase == "place":
			var gb := UI.button("+", place_at.bind(i), Vector2(60, h))
			gb.tooltip_text = Loc.t("tt_gap_here")
			gb.add_theme_font_size_override("font_size", UI.fs(34))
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
	p.custom_minimum_size = Vector2(170 if _compact else 210, h)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", UI.box(UI.PAPER_DARK if not hot else UI.PAPER, UI.GOLD if hot else UI.INK, 10, 4 if hot else 2, 8))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2 if _compact else UI.S3)
	p.add_child(v)
	v.add_child(UI.label(fmt_year(int(c["year"])), 26 if not _compact else 18, UI.RED, HORIZONTAL_ALIGNMENT_CENTER, false))
	var t := UI.label(Loc.pick(c["title"]), 20 if not _compact else 14, UI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	t.custom_minimum_size = Vector2(150 if _compact else 186, 0)
	v.add_child(t)
	return p


# ---- summary -------------------------------------------------------------------------------------

func show_summary() -> void:
	_phase = "summary"
	_clear()
	var w := TT.winner(_s)
	var solo := _mode == TT.MODE_SOLO
	var msg := Loc.t("tt_draw") if w < 0 else (Loc.t("tt_win") % _name(w))
	if solo and w == 0:
		msg = Loc.t("tt_win_you")
	var learn: Array = []
	for c in TT.revealed(_s):
		learn.append("[color=#%s]%s - %s[/color]\n%s %s" % [UI.RED.to_html(false), fmt_year(int(c["year"])), Loc.pick(c["title"]).replace("[", "[lb]"),
			Loc.t("tt_why"), Loc.pick(c["why"]).replace("[", "[lb]")])
	Shell.finish(_body, {"won": w == 0 if solo else w >= 0, "head": msg, "learn_title": Loc.t("tt_summary_intro"), "learn": learn,
		"note": Loc.t("tt_note_draft"),
		"buttons": [[Loc.t("tt_menu"), func(): Fx.goto(str(args.get("back", "menu")), {}), "quiet"],
			[Loc.t("tt_again"), func(): _seed = int(Time.get_ticks_msec()) + randi(); show_setup(), "primary"]]})
