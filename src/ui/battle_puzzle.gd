extends Control
## "Bay binh bo tran": battle-formation puzzles. A simple top-down map (drawn with code) of a famous battle;
## the player places a limited set of pieces on zones, presses Start and watches a short deterministic
## resolution that says WHY the plan works or fails, then a "what really happened" card with its label,
## disputed details and source. All logic lives in src/core/battle_puzzle.gd, all content in
## src/data/battle_puzzles.json. Stars per puzzle: Save key "bpz_stars" ({id: 0..3}).
## Keys: 1-9 choose a piece. Zones are real buttons (Tab / arrows / gamepad reach them).
## Args: back (scene to return to, default "explore"), puzzle (id: open it straight away).

const BP := preload("res://src/core/battle_puzzle.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const STEP_SEC := 1.7
const MAT := 9.0             # paper edge around the map
const TERRAIN := {
	"sea": Color("8fb8c8"), "water": Color("a9c8d6"), "land": Color("e2d3a4"), "hill": Color("c4a878"),
	"forest": Color("9db87a"), "marsh": Color("a8b890"), "wall": Color("9a8a78"),
}

var args: Dictionary = {}
var puzzle: Dictionary = {}
var plan: Dictionary = {}
var phase := "list"          # list | plan | play | result
var selected := ""           # piece id chosen in the tray
var hints_used := 0
var lost_before := 0
var res: Dictionary = {}
var shown := 0               # steps revealed so far
var last_stars := 0

var _body: VBoxContainer
var _map: Control
var _right: VBoxContainer
var _right_scroll: ScrollContainer
var _bar: HBoxContainer
var _status: Label
var _hint_label: Label
var _tray: Dictionary = {}   # piece id -> Button
var _zone_btns: Dictionary = {}  # zone id -> Button
var _timer: Timer
var _log: VBoxContainer
var _prog_cur := 0.0
var _prog_tgt := 0.0
var _tide := 0.5
var _marks: Dictionary = {}  # zone id -> true / false (step result shown on the map)


func _ready() -> void:
	Sfx.music("story")
	_body = Shell.open(self, Loc.t("bpz_title"), str(args.get("back", "explore")),
		{"help": Shell.steps([Loc.t("bpz_intro")]) + [Loc.t("bpz_pick")] + Shell.steps([Loc.t("bpz_star_rule")]),
			"on_help": func(open: bool): _timer.paused = open})  # the battle report waits
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_reveal_next)
	add_child(_timer)
	set_process(false)
	var id := str(args.get("puzzle", ""))
	if id != "" and not BP.get_puzzle(id).is_empty():
		open(id)
	else:
		show_list()


func _clear_body() -> void:
	Shell.cheer(self, null, "")
	_tray.clear()
	_zone_btns.clear()
	_status = null
	_hint_label = null
	_log = null
	_map = null
	_right = null
	_right_scroll = null
	_bar = null
	_timer.stop()
	set_process(false)
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


# ---------------------------------------------------------------- list of battles

func show_list() -> void:
	phase = "list"
	puzzle = {}
	_clear_body()
	var ps: Array = BP.puzzles()
	if ps.is_empty():
		Shell.intro(_body, {"steps": [Loc.t("bpz_empty")]})
		return
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S2)
	var next: Button = null
	for p in ps:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		vb.add_child(row)
		var pid := str(p["id"])
		var got := BP.stars_of(pid)
		var txt: String = Loc.t("bpz_row") % [Loc.pick(p["title"]), str(p["year"]), Loc.t("bpz_diff_%d" % int(p["diff"]))]
		if Loc.pick(p["title"]).contains(str(p["year"])):  # the title says it already
			txt = txt.replace(" (%s)" % str(p["year"]), "")
		var b := UI.button(txt, open.bind(pid), Vector2(400, 58))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UI.tone(b, ["jade", "gold", "red"][clampi(int(p["diff"]) - 1, 0, 2)])
		row.add_child(b)
		var st := UI.stars(got, 28)
		st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(st)
		if next == null and got == 0:
			next = b
	if next == null:
		next = vb.get_child(0).get_child(0)
	var total := BP.total_stars()
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("bpz_intro")]), "extra": vb, "wide": true, "note": Loc.t("bpz_draft"),
		"best": Loc.t("bpz_total") % [total, ps.size() * 3] if total > 0 else "",
		"seal": "" if total == 0 else ("best" if total >= ps.size() * 3 else "done")})
	next.grab_focus()


# ---------------------------------------------------------------- one puzzle

## Open a puzzle and start with an empty plan.
func open(id: String) -> void:
	puzzle = BP.get_puzzle(id)
	if puzzle.is_empty():
		return
	hints_used = 0
	lost_before = 0
	plan = {}
	_enter_plan()


func _enter_plan() -> void:
	phase = "plan"
	res = {}
	shown = 0
	_marks.clear()
	_prog_cur = 0.0
	_prog_tgt = 0.0
	_tide = 0.5
	_clear_body()
	_tally()
	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", UI.S4)
	_body.add_child(main)
	_map = Control.new()
	_map.custom_minimum_size = Vector2(300, 190)
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.size_flags_stretch_ratio = 3.0
	_map.clip_contents = true
	_map.draw.connect(_draw_map)
	_map.resized.connect(_layout_zones)
	main.add_child(_map)
	for z in puzzle["zones"]:
		var zid := str(z["id"])
		var b := UI.button("", _on_zone.bind(zid), Vector2(90, 56))
		b.add_theme_font_size_override("font_size", UI.fs(UI.T_MICRO))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_entered.connect(_zone_info.bind(zid))
		b.mouse_entered.connect(_zone_info.bind(zid))
		_map.add_child(b)
		b.draw.connect(_draw_zone.bind(b, zid))
		_zone_btns[zid] = b
	_right_scroll = ScrollContainer.new()
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right_scroll.follow_focus = true
	_right = VBoxContainer.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", UI.S3)
	var room := MarginContainer.new()  # focus rings and lower edges
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 5], ["right", 7], ["top", 4], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(_right)
	_right_scroll.add_child(room)
	var sheet := UI.panel(_right_scroll)
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheet.size_flags_stretch_ratio = 2.0
	sheet.custom_minimum_size = Vector2(300, 0)
	main.add_child(sheet)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", UI.S3)
	_body.add_child(_bar)
	_build_plan_panel()
	_build_plan_bar()
	if selected == "" or int(BP.remaining(puzzle, plan).get(selected, 0)) <= 0:
		_auto_select()
	_refresh_plan()
	var first_btn: Button = _tray.get(selected) if _tray.has(selected) else null
	if first_btn == null and not _tray.is_empty():
		first_btn = _tray.values()[0]
	if first_btn:
		first_btn.grab_focus()
	await get_tree().process_frame
	if is_instance_valid(_right_scroll):  # the first focus must not scroll the title away
		_right_scroll.scroll_vertical = 0


func _bi_label(d: Variant, size: int, color: Color = UI.INK) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.add_child(UI.label(Loc.pick(d), size, color))
	if Loc.bilingual:
		var other := Loc.pick(d, Loc.other())
		if other != "" and other != Loc.pick(d):
			vb.add_child(UI.label(other, maxi(size - 3, 14), UI.INK_SOFT))
	return vb


## Header readout: stars of this battle.
func _tally() -> void:
	Shell.stat(_body, "stars", "star").text = "%d/3" % BP.stars_of(str(puzzle["id"]))


func _head(parent: Control) -> void:
	parent.add_child(UI.heading(Loc.pick(puzzle["title"]) + ("" if Loc.pick(puzzle["title"]).contains(str(puzzle["year"])) else " (%s)" % str(puzzle["year"])), UI.T_H3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	parent.add_child(row)
	var kind := UI.rich(UI.kind_badge(str(puzzle["label"])), UI.T_CAPTION)
	kind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(kind)
	if bool(puzzle.get("draft", false)):
		var tag := UI.label(Loc.t("bpz_draft_tag"), UI.T_MICRO, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
		tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag.size_flags_stretch_ratio = 2.0
		row.add_child(tag)


func _build_plan_panel() -> void:
	_head(_right)
	_right.add_child(UI.label(Loc.t("bpz_goal") % Loc.pick(puzzle["goal"]), UI.T_CAPTION, UI.INK))
	if Loc.bilingual:
		_right.add_child(UI.label(Loc.pick(puzzle["goal"], Loc.other()), UI.T_MICRO, UI.INK_SOFT))
	_hint_label = UI.heading("", UI.T_CAPTION, UI.GREEN)
	var tip := UI.card(_hint_label, "gold")
	tip.visible = false
	_right.add_child(tip)
	var tray := GridContainer.new()
	tray.columns = 2
	tray.add_theme_constant_override("h_separation", UI.S2)
	tray.add_theme_constant_override("v_separation", UI.S2)
	_right.add_child(tray)
	var defs: Dictionary = BP.piece_defs()
	for t in BP.supply(puzzle):
		var b := UI.button("", _select.bind(str(t)), Vector2(130, 64))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", UI.fs(17))
		b.tooltip_text = Loc.pick(defs[t]["name"])
		b.draw.connect(_draw_tray.bind(b, str(t)))
		tray.add_child(b)
		_tray[str(t)] = b
	_right.add_child(UI.label(Loc.t("bpz_enemy") % Loc.pick(puzzle["map"]["enemy"]), UI.T_CAPTION, UI.RED))
	_right.add_child(UI.label(Loc.t("bpz_draft"), UI.T_MICRO, UI.INK_SOFT))


## The strip under the map: a line of text at the left, the buttons at the right, the red one last.
func _fill_bar(words: String, buttons: Array[Button]) -> Label:
	for ch in _bar.get_children():
		_bar.remove_child(ch)
		ch.queue_free()
	var l := UI.heading(words, UI.T_CAPTION, UI.INDIGO)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.max_lines_visible = 3
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var well := UI.card(l)
	well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.add_child(well)
	for b in buttons:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_bar.add_child(b)
	return l


func _build_plan_bar() -> void:
	_status = _fill_bar(Loc.t("bpz_pick"), [
		UI.quiet(UI.button_icon("replay", Loc.t("bpz_reset"), reset_plan, Vector2(140, 64))),
		UI.button_icon("lantern", Loc.t("bpz_hint"), show_hint, Vector2(140, 64)),
		UI.primary(UI.button_icon("play", Loc.t("bpz_start"), start, Vector2(190, 64)))])


func _piece_name(t: String, key: String = "short") -> String:
	return Loc.pick(BP.piece_defs()[t][key])


func _piece_color(t: String) -> Color:
	return Color(str(BP.piece_defs()[t]["color"]))


## Refresh zone buttons, tray buttons and the map after any change of the plan.
func _refresh_plan() -> void:
	var left: Dictionary = BP.remaining(puzzle, plan)
	var i := 0
	for t in _tray:
		i += 1
		var b: Button = _tray[t]
		b.text = "%d. %s\n%s" % [i, _piece_name(t), Loc.t("bpz_left") % int(left.get(t, 0))]
		b.disabled = phase != "plan"
		UI.selected(b, t == selected)
		if t == selected:
			b.icon = null  # the tick sits on the piece, see _draw_tray()
		b.queue_redraw()
	for z in puzzle["zones"]:
		var zid := str(z["id"])
		var b: Button = _zone_btns[zid]
		var held := str(plan.get(zid, ""))
		b.text = Loc.pick(z["name"]) + "\n" + (_piece_name(held) if held != "" else "-")
		var face := UI.PAPER_LIGHT
		var edge := UI.INK
		if _marks.has(zid):
			face = UI.WASH_JADE if bool(_marks[zid]) else UI.WASH_RED
			edge = UI.GREEN_DEEP if bool(_marks[zid]) else UI.RED
		elif held != "":
			face = UI.GOLD_LIGHT
		var key := [face, edge]
		if b.get_meta("face", []) != key:
			b.set_meta("face", key)
			var sb := UI.box(face, edge, UI.R_M, 4 if _marks.has(zid) else 3, 6)
			for state: String in ["normal", "disabled"]:
				b.add_theme_stylebox_override(state, sb)
			b.add_theme_color_override("font_disabled_color", UI.INK)
		b.queue_redraw()
	if _map:
		_map.queue_redraw()


func _say(key: String, color: Color = UI.INDIGO) -> void:
	if _status:
		_status.text = Loc.t(key)
		_status.add_theme_color_override("font_color", color)


func _zone_info(zid: String) -> void:
	if phase != "plan" or _status == null:
		return
	var z: Dictionary = BP.zone_of(puzzle, zid)
	if z.is_empty():
		return
	var names: PackedStringArray = []
	for t in z["allow"]:
		names.append(_piece_name(str(t)))
	var nm := Loc.pick(z.get("full", z["name"]))
	_status.text = Loc.t("bpz_zone_info") % [nm, ", ".join(names)]
	_status.add_theme_color_override("font_color", UI.INDIGO)


## Choose a piece type in the tray (ignored when none is left).
func _select(t: String) -> void:
	if phase != "plan":
		return
	selected = t
	_refresh_plan()
	if _status:
		_status.text = Loc.t("bpz_sel") % _piece_name(t, "name")
		_status.add_theme_color_override("font_color", UI.INDIGO)


func select_piece(t: String) -> void:
	_select(t)


func _auto_select() -> void:
	var left: Dictionary = BP.remaining(puzzle, plan)
	selected = ""
	for t in BP.supply(puzzle):
		if int(left.get(t, 0)) > 0:
			selected = str(t)
			return


## Tap a zone: pick up the piece that is there, or place the selected piece. Returns "placed", "picked" or
## a short reason ("allow", "none_left", "no_selection").
func tap_zone(zid: String) -> String:
	if phase != "plan" or BP.zone_of(puzzle, zid).is_empty():
		return "zone"
	if plan.has(zid):
		var t := str(plan[zid])
		plan = BP.remove(plan, zid)
		selected = t
		_refresh_plan()
		if _status:
			_status.text = Loc.t("bpz_picked") % [_piece_name(t), Loc.pick(BP.zone_of(puzzle, zid)["name"])]
		Sfx.play("click")
		return "picked"
	if selected == "":
		_say("bpz_pick_first", UI.RED)
		return "no_selection"
	var np := BP.place(puzzle, plan, zid, selected)
	if np.has("error"):
		var why := str(np["error"])
		_say("bpz_no_left" if why == "none_left" else "bpz_no_allow", UI.RED)
		Sfx.play("bad")
		return why
	plan = np
	var placed := selected
	if int(BP.remaining(puzzle, plan).get(selected, 0)) <= 0:
		_auto_select()
	_refresh_plan()
	if _status:
		_status.text = Loc.t("bpz_placed") % [_piece_name(placed), Loc.pick(BP.zone_of(puzzle, zid)["name"])]
		_status.add_theme_color_override("font_color", UI.GREEN)
	Sfx.play("click")
	return "placed"


func _on_zone(zid: String) -> void:
	tap_zone(zid)


func show_hint() -> void:
	if phase != "plan" or _hint_label == null:
		return
	hints_used += 1
	_hint_label.text = Loc.t("bpz_hint_title") + " " + Loc.pick(puzzle["hint"])
	if Loc.bilingual:
		_hint_label.text += "\n" + Loc.pick(puzzle["hint"], Loc.other())
	var tip := _hint_label.get_parent()
	while not tip is PanelContainer:
		tip = tip.get_parent()
	(tip as Control).visible = true


func reset_plan() -> void:
	if phase != "plan":
		return
	plan = {}
	_marks.clear()
	_auto_select()
	_refresh_plan()
	_say("bpz_pick_first")


# ---------------------------------------------------------------- the battle plays out

## Press Start: resolve the plan, then reveal the steps one by one (or all at once with skip()).
func start() -> void:
	if phase != "plan":
		return
	if plan.is_empty():
		_say("bpz_need_one", UI.RED)
		Sfx.play("bad")
		return
	res = BP.resolve(puzzle, plan)
	phase = "play"
	shown = 0
	_marks.clear()
	_prog_cur = 0.0
	_prog_tgt = 0.0
	_tray.clear()
	for b in _zone_btns.values():
		b.disabled = true
	for ch in _right.get_children():
		_right.remove_child(ch)
		ch.queue_free()
	_hint_label = null
	_status = null
	_head(_right)
	_right.add_child(UI.heading(Loc.t("bpz_playing"), UI.T_BODY, UI.INDIGO))
	_log = VBoxContainer.new()
	_log.add_theme_constant_override("separation", 8)
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(_log)
	var skip := UI.primary(UI.button_icon("next", Loc.t("bpz_skip"), skip_playback, Vector2(280, 64)))
	_fill_bar(Loc.t("bpz_enemy") % Loc.pick(puzzle["map"]["enemy"]), [skip])
	skip.grab_focus()
	_reveal_next()


func _step_row(s: Dictionary) -> Control:
	var ok := bool(s["ok"])
	var word := Loc.t("bpz_ok") if ok else Loc.t("bpz_bad")
	if not bool(s["critical"]):
		word = Loc.t("bpz_bonus") + ": " + word
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	vb.add_child(UI.heading(word, UI.T_CAPTION, UI.GREEN if ok else UI.RED))
	vb.add_child(_bi_label(s["text"], UI.T_CAPTION))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UI.S3)
	var m := UI.mark("ok" if ok else "bad", 28.0)
	m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(m)
	row.add_child(vb)
	var card := UI.card(row, "jade" if ok else "red")
	UI.enter(card)
	return card


func _reveal_next() -> void:
	if phase != "play":
		return
	var steps: Array = res["steps"]
	if shown >= steps.size():
		_finish()
		return
	var s: Dictionary = steps[shown]
	shown += 1
	_log.add_child(_step_row(s))
	if str(s["at"]) != "":
		_marks[str(s["at"])] = bool(s["ok"])
	_prog_tgt = float(s["prog"])
	if float(s["tide"]) >= 0.0:
		_tide = float(s["tide"])
	set_process(true)
	Sfx.play("good" if bool(s["ok"]) else "bad")
	_refresh_plan()
	await get_tree().process_frame
	if _right_scroll and is_instance_valid(_right_scroll):
		_right_scroll.scroll_vertical = int(_right_scroll.get_v_scroll_bar().max_value)
	_timer.start(STEP_SEC)


## Show every remaining step at once and go to the result.
func skip_playback() -> void:
	if phase != "play":
		return
	_timer.stop()
	var steps: Array = res["steps"]
	while shown < steps.size():
		var s: Dictionary = steps[shown]
		shown += 1
		_log.add_child(_step_row(s))
		if str(s["at"]) != "":
			_marks[str(s["at"])] = bool(s["ok"])
		_prog_tgt = float(s["prog"])
		if float(s["tide"]) >= 0.0:
			_tide = float(s["tide"])
	_finish()


func _finish() -> void:
	if phase != "play":
		return
	_timer.stop()
	phase = "result"
	var win: bool = bool(res["win"])
	last_stars = BP.stars_for(res, hints_used, lost_before)
	var best := BP.stars_of(str(puzzle["id"]))
	var improved := last_stars > best
	if win:
		best = BP.record(str(puzzle["id"]), last_stars)
	else:
		lost_before += 1
	Sfx.play("win" if win else "lose")
	_refresh_plan()
	_tally()
	_build_result(win, best)
	Shell.cheer(self, _map, Shell.tier(win, improved, last_stars, 3))
	if win and improved:
		Shell.bump(Shell.stat(_body, "stars", "star"))


## The map stays in view with its seal; verdict, what happened and the real history stand beside it.
func _build_result(win: bool, best: int) -> void:
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", UI.S2)
	top.add_child(UI.heading(Loc.t("bpz_win") if win else Loc.t("bpz_lose"), UI.T_H2 if win else UI.T_H3, UI.GREEN if win else UI.RED))
	if win:
		top.add_child(UI.stars(last_stars, 44))
		top.add_child(UI.heading(Loc.t("bpz_stars_got") % [last_stars, best], UI.T_CAPTION, UI.GOLD_TEXT))
	var verdict := UI.card(top, "gold" if win else "")
	_right.add_child(verdict)
	_right.move_child(verdict, 0)
	UI.enter(verdict)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", UI.S2)
	card.add_child(UI.heading(Loc.t("bpz_real"), UI.T_H3, UI.INDIGO))
	card.add_child(UI.rich(UI.kind_badge(str(puzzle["label"])), UI.T_CAPTION))
	card.add_child(_bi_label(puzzle["history"], UI.T_CAPTION))
	card.add_child(UI.heading(Loc.t("bpz_disputed"), UI.T_BODY, UI.GOLD_TEXT))
	card.add_child(_bi_label(puzzle["disputed"], UI.T_CAPTION))
	card.add_child(UI.label(Loc.t("bpz_source") % str(puzzle["source"]), UI.T_MICRO, UI.INK_SOFT))
	card.add_child(UI.label(Loc.t("bpz_game_note"), UI.T_MICRO, UI.INK_SOFT))
	card.add_child(UI.label(Loc.t("bpz_draft"), UI.T_MICRO, UI.INK_SOFT))
	var history := UI.card(card)
	_right.add_child(history)
	if win:  # after a win the true story comes first, after a loss the step that failed
		_right.move_child(history, 1)
	var primary := UI.primary(UI.button_icon("next", Loc.t("bpz_next"), next_puzzle, Vector2(220, 64)) if win \
		else UI.button_icon("map", Loc.t("bpz_edit"), edit_plan, Vector2(230, 64)))
	_fill_bar(Loc.t("bpz_star_rule"), [UI.quiet(UI.button(Loc.t("bpz_list"), show_list, Vector2(180, 64))),
		UI.button_icon("replay", Loc.t("bpz_again"), play_again, Vector2(150, 64)), primary])
	primary.grab_focus()
	await get_tree().process_frame
	if _right_scroll and is_instance_valid(_right_scroll):
		_right_scroll.scroll_vertical = 0


## Back to placing pieces with the same plan (after a lost attempt).
func edit_plan() -> void:
	if phase != "result":
		return
	_enter_plan()


## Same puzzle, empty plan, a fresh star count.
func play_again() -> void:
	if phase != "result":
		return
	plan = {}
	selected = ""
	hints_used = 0
	lost_before = 0
	_enter_plan()


func next_puzzle() -> void:
	var nid := BP.next_id(str(puzzle.get("id", "")))
	if nid != "":
		selected = ""
		open(nid)


# ---------------------------------------------------------------- map drawing

## The printed part of the map, inside its paper edge.
func _area() -> Rect2:
	return Rect2(Vector2(MAT, MAT), _map.size - Vector2(MAT, MAT) * 2.0)


func _layout_zones() -> void:
	if _map == null:
		return
	var a := _area()
	var cw := a.size.x / BP.COLS
	var ch := a.size.y / BP.ROWS
	for z in puzzle.get("zones", []):
		var b: Button = _zone_btns.get(str(z["id"]))
		if b == null:
			continue
		var sz := Vector2(clampf(cw - 16.0, 86.0, 170.0), clampf(ch - 10.0, 56.0, 84.0))
		b.size = sz
		b.position = a.position + Vector2((int(z["c"]) + 0.5) * cw, (int(z["r"]) + 0.5) * ch) - sz * 0.5


func _process(delta: float) -> void:
	if is_equal_approx(_prog_cur, _prog_tgt):
		set_process(false)
		return
	_prog_cur = move_toward(_prog_cur, _prog_tgt, delta * 0.55)
	if _map:
		_map.queue_redraw()


func _path_pos(pts: Array, t: float, size: Vector2) -> Vector2:
	var total := 0.0
	for i in range(1, pts.size()):
		total += (Vector2(pts[i][0], pts[i][1]) - Vector2(pts[i - 1][0], pts[i - 1][1])).length()
	var want := total * clampf(t, 0.0, 1.0)
	for i in range(1, pts.size()):
		var a := Vector2(pts[i - 1][0], pts[i - 1][1])
		var b := Vector2(pts[i][0], pts[i][1])
		var l := (b - a).length()
		if want <= l or i == pts.size() - 1:
			return (a + (b - a) * (want / maxf(l, 0.0001))) * size
		want -= l
	return Vector2.ZERO


func _draw_map() -> void:
	if _map == null or puzzle.is_empty():
		return
	var c := _map
	var a := _area()
	var sz := a.size
	c.draw_rect(Rect2(Vector2.ZERO, c.size), UI.INK)  # a print on its paper edge
	c.draw_rect(Rect2(Vector2(3, 3), c.size - Vector2(6, 6)), UI.PAPER_LIGHT)
	c.draw_set_transform(a.position)
	c.draw_rect(Rect2(Vector2.ZERO, sz), UI.PAPER_DARK)
	var m: Dictionary = puzzle["map"]
	var tide_on: bool = bool(m.get("tide", false))
	for r in m["rects"]:
		var kind := str(r[4])
		var rc := Rect2(float(r[0]) * sz.x, float(r[1]) * sz.y, float(r[2]) * sz.x, float(r[3]) * sz.y)
		var col: Color = TERRAIN.get(kind, UI.PAPER)
		if tide_on and (kind == "water" or kind == "sea"):
			col = col.lerp(Color("5f8fae"), _tide * 0.6)
		c.draw_rect(rc, col)
		c.draw_rect(rc, Color(UI.INK, 0.45), false, 2.0)
		_draw_texture(c, rc, kind)
	c.draw_rect(Rect2(Vector2.ZERO, sz), UI.INK, false, 3.0)
	var pts: Array = m["path"]
	var scaled := PackedVector2Array()
	for p in pts:
		scaled.append(Vector2(p[0], p[1]) * sz)
	for i in range(1, scaled.size()):
		c.draw_dashed_line(scaled[i - 1], scaled[i], UI.PAPER_LIGHT, 8.0, 12.0)
		c.draw_dashed_line(scaled[i - 1], scaled[i], UI.RED, 4.0, 12.0)
	if scaled.size() >= 2:
		var tip := scaled[scaled.size() - 1]
		var dir := (tip - scaled[scaled.size() - 2]).normalized()
		var side := Vector2(-dir.y, dir.x)
		c.draw_colored_polygon(PackedVector2Array([tip + dir * 5.0, tip - dir * 22.0 + side * 14.0, tip - dir * 22.0 - side * 14.0]), UI.PAPER_LIGHT)
		c.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 18.0 + side * 10.0, tip - dir * 18.0 - side * 10.0]), UI.RED)
	var font: Font = UI.FONT_STRONG
	var fsz := UI.fs(17)
	for lb in m["labels"]:
		var half := font.get_string_size(Loc.pick(lb[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x * 0.5 + 8.0
		var at_l := Vector2(clampf(float(lb[0]) * sz.x, half, maxf(sz.x - half, half)) - 90.0, float(lb[1]) * sz.y)
		c.draw_style_box(UI.box(UI.PAPER_LIGHT, Color(UI.INK, 0.5), UI.R_S, 1, 0), Rect2(at_l + Vector2(98.0 - half, -fsz - 1.0), Vector2(half * 2.0 - 16.0, fsz + 8.0)).grow_individual(5, 0, 5, 0))
		c.draw_string(font, at_l, Loc.pick(lb[2]), HORIZONTAL_ALIGNMENT_CENTER, 180.0, fsz, UI.INK)
	# the enemy: a red war banner on a round base
	var at := _path_pos(pts, _prog_cur, sz)
	var beaten := phase == "result" and bool(res.get("win", false))
	c.draw_circle(at, 19.0, UI.INK, true, -1.0, true)
	c.draw_circle(at, 16.0, UI.INK_SOFT if beaten else UI.RED, true, -1.0, true)
	c.draw_line(at + Vector2(-6, 11), at + Vector2(-6, -11), UI.PAPER_LIGHT, 3.0, true)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -11), at + Vector2(11, -6), at + Vector2(-5, 0)]), UI.PAPER_LIGHT)
	if beaten:
		for d: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
			c.draw_line(at - d * 15.0, at + d * 15.0, UI.INK, 8.0, true)
			c.draw_line(at - d * 14.0, at + d * 14.0, UI.GOLD, 4.0, true)
	c.draw_set_transform(Vector2.ZERO)


## The piece standing on a zone, and the sign of its step once the battle has reached it.
func _draw_zone(b: Button, zid: String) -> void:
	var held := str(plan.get(zid, ""))
	if held != "":
		_token(b, Vector2(4, b.size.y * 0.5), 20.0, held)
	if _marks.has(zid):
		var ok := bool(_marks[zid])
		var at := Vector2(b.size.x - 6.0, 6.0)
		b.draw_circle(at, 15.0, UI.PAPER_LIGHT, true, -1.0, true)
		b.draw_circle(at, 13.0, UI.GREEN if ok else UI.RED, true, -1.0, true)
		if ok:
			b.draw_polyline(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(-2, 5), at + Vector2(6, -5)]), UI.PAPER_LIGHT, 3.0, true)
		else:
			b.draw_line(at + Vector2(-5, -5), at + Vector2(5, 5), UI.PAPER_LIGHT, 3.0, true)
			b.draw_line(at + Vector2(-5, 5), at + Vector2(5, -5), UI.PAPER_LIGHT, 3.0, true)


func _draw_tray(b: Button, t: String) -> void:
	var at := Vector2(b.size.x - 32.0, b.size.y * 0.5)
	_token(b, at, 20.0, t, int(BP.remaining(puzzle, plan).get(t, 0)) <= 0)
	if t == selected:
		at += Vector2(15, -15)
		b.draw_circle(at, 11.0, UI.INK, true, -1.0, true)
		b.draw_circle(at, 9.0, UI.GOLD, true, -1.0, true)
		b.draw_polyline(PackedVector2Array([at + Vector2(-5, 0), at + Vector2(-1, 4), at + Vector2(5, -4)]), UI.INK, 2.5, true)


## A wooden game piece: coloured disc with a small white picture. `used`: none left, only an outline.
func _token(c: CanvasItem, at: Vector2, r: float, t: String, used := false) -> void:
	c.draw_circle(at, r, UI.INK, true, -1.0, true)
	c.draw_circle(at, r - 2.0, UI.PAPER_LIGHT, true, -1.0, true)
	c.draw_circle(at, r - 4.0, UI.PAPER_SHADE if used else _piece_color(t).darkened(0.12), true, -1.0, true)
	var ink := UI.INK_SOFT if used else UI.PAPER_LIGHT
	var line := func(list: Array, w := 2.4) -> void:
		var pts := PackedVector2Array()
		for p: Array in list:
			pts.append(at + Vector2(p[0], p[1]) * r / 20.0)
		c.draw_polyline(pts, ink, w, true)
	var dot := func(x: float, y: float, k: float) -> void:
		c.draw_circle(at + Vector2(x, y) * r / 20.0, k * r / 20.0, ink, true, -1.0, true)
	match t:
		"stake":
			for x in [-7, 0, 7]:
				line.call([[x, 9], [x, -5], [x - 2, -5], [x, -10], [x + 2, -5], [x, -5]])
		"bait", "navy":
			line.call([[-11, 3], [-7, 8], [7, 8], [11, 3], [-11, 3]])
			line.call([[0, 3], [0, -10], [8, 0], [0, 0]])
			if t == "navy":
				line.call([[-3, 0], [-3, -8], [-9, 0], [-3, 0]])
		"ambush":
			for p in [[-6, 2], [6, 2], [0, -5]]:
				dot.call(p[0], p[1], 5.5)
			line.call([[-10, 9], [10, 9]])
		"army", "recruit", "porter":
			dot.call(-2 if t == "army" else 0, -6, 4.0)
			line.call([[-8, 9], [-6, 1], [3, 1], [5, 9], [-8, 9]] if t == "army" else [[-6, 9], [-5, 1], [5, 1], [6, 9], [-6, 9]])
			if t == "army":
				line.call([[9, 10], [9, -11]])
			elif t == "porter":
				line.call([[-11, 5], [-11, -1], [11, -1], [11, 5]])
			else:
				line.call([[7, -7], [13, -7]])
				line.call([[10, -10], [10, -4]])
		"rampart":
			for x in [-9, -3, 3, 9]:
				line.call([[x, 9], [x, -8]])
			line.call([[-11, 0], [11, 0]])
		"cannon":
			line.call([[-3, 2], [10, -7]], 6.0)
			dot.call(-4, 5, 5.0)
		"envoy", "peace":
			line.call([[-6, 11], [-6, -10], [9, -5], [-6, 0]])
		"shield":
			line.call([[-8, -9], [8, -9], [8, 2], [0, 11], [-8, 2], [-8, -9]])
			line.call([[0, -9], [0, 10]])
		"elephant":
			dot.call(2, -1, 7.5)
			dot.call(-6, -3, 5.0)
			line.call([[-10, -2], [-11, 5], [-8, 8]], 3.0)
			line.call([[-2, 4], [-2, 10]], 3.5)
			line.call([[7, 4], [7, 10]], 3.5)
		"raid":
			dot.call(0, 0, 9.0)
			c.draw_circle(at + Vector2(4.5, -3) * r / 20.0, 8.0 * r / 20.0, UI.PAPER_SHADE if used else _piece_color(t).darkened(0.12), true, -1.0, true)
		"supply":
			dot.call(0, 3, 7.5)
			line.call([[-4, -9], [0, -4], [4, -9]])
		"go_low", "go_high":
			line.call([[-11, 8], [-6, 5], [-1, 8], [4, 5], [9, 8]])
			line.call([[0, -10], [0, 1]])
			line.call([[-4, -3], [0, 1], [4, -3]] if t == "go_low" else [[-4, -6], [0, -10], [4, -6]])
		"chase", "plan_fast":
			line.call([[-8, -7], [-1, 0], [-8, 7]], 3.0)
			line.call([[1, -7], [8, 0], [1, 7]], 3.0)
		"trench":
			line.call([[-11, -4], [-5, 5], [0, -4], [5, 5], [11, -4]], 3.0)
		"bicycle":
			for x in [-6, 6]:
				c.draw_arc(at + Vector2(x, 4) * r / 20.0, 5.0 * r / 20.0, 0.0, TAU, 20, ink, 2.0, true)
			line.call([[-6, 4], [-2, -4], [5, -4], [6, 4], [0, 4], [-2, -4]], 2.0)
		"plan_steady":
			line.call([[-10, 8], [-4, 8], [-4, 2], [2, 2], [2, -4], [8, -4], [8, -9]], 3.0)
		_:
			line.call([[0, -8], [8, 0], [0, 8], [-8, 0], [0, -8]])


func _draw_texture(c: Control, rc: Rect2, kind: String) -> void:
	var ink := Color(UI.INK, 0.28)
	match kind:
		"hill":
			var n := maxi(2, int(rc.size.x / 70.0))
			for i in n:
				var bx := rc.position.x + (i + 0.5) * rc.size.x / n
				for j in 3:
					var by := rc.position.y + (j + 0.7) * rc.size.y / 3.0
					c.draw_polyline(PackedVector2Array([Vector2(bx - 16, by), Vector2(bx, by - 18), Vector2(bx + 16, by)]), ink, 2.0)
		"forest":
			var n2 := maxi(2, int(rc.size.x / 28.0))
			for i in n2:
				var cx := rc.position.x + (i + 0.5) * rc.size.x / n2
				c.draw_circle(Vector2(cx, rc.position.y + rc.size.y * (0.35 + 0.3 * float(i % 2))), 9.0, Color("5f8a4a", 0.7))
		"wall":
			var n3 := maxi(3, int(rc.size.x / 26.0))
			for i in n3:
				c.draw_rect(Rect2(rc.position.x + i * rc.size.x / n3 + 3, rc.position.y + 3, rc.size.x / n3 - 6, 10), ink)
		"water", "sea":
			var rows := maxi(1, int(rc.size.y / 40.0))
			for j in rows:
				var wy := rc.position.y + (j + 0.5) * rc.size.y / rows
				var x := rc.position.x + 10.0
				while x + 24.0 < rc.end.x:
					c.draw_polyline(PackedVector2Array([Vector2(x, wy), Vector2(x + 8, wy - 4), Vector2(x + 16, wy), Vector2(x + 24, wy - 4)]), Color(1, 1, 1, 0.45), 2.0)
					x += 70.0
		"marsh":
			var n4 := maxi(2, int(rc.size.x / 24.0))
			for i in n4:
				var mx := rc.position.x + (i + 0.5) * rc.size.x / n4
				c.draw_line(Vector2(mx, rc.end.y - 6), Vector2(mx, rc.end.y - 20), Color("5f7a4a", 0.8), 2.0)


func _unhandled_key_input(e: InputEvent) -> void:
	if phase != "plan" or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	var n := -1
	if k >= KEY_1 and k <= KEY_9:
		n = k - KEY_1
	elif k >= KEY_KP_1 and k <= KEY_KP_9:
		n = k - KEY_KP_1
	if n >= 0 and n < _tray.size():
		_select(str(_tray.keys()[n]))
		get_viewport().set_input_as_handled()


## Platform pace hook: true while nothing animates, so the engine may redraw only on change (web: no busy loop).
func platform_idle() -> bool:
	return not is_processing() and _timer.is_stopped()
