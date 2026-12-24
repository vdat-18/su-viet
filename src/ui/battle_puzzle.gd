extends Control
## "Bay binh bo tran": battle-formation puzzles. A simple top-down map (drawn with code) of a famous battle;
## the player places a limited set of pieces on zones, presses Start and watches a short deterministic
## resolution that says WHY the plan works or fails, then a "what really happened" card with its label,
## disputed details and source. All logic lives in src/core/battle_puzzle.gd, all content in
## src/data/battle_puzzles.json. Stars per puzzle: Save key "bpz_stars" ({id: 0..3}).
## Keys: 1-9 choose a piece. Zones are real buttons (Tab / arrows / gamepad reach them).
## Args: back (scene to return to, default "explore"), puzzle (id: open it straight away).

const BP := preload("res://src/core/battle_puzzle.gd")
const STEP_SEC := 1.7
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
var _bar: HFlowContainer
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
	var content := UI.page(self, Loc.t("bpz_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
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
		_body.add_child(UI.label(Loc.t("bpz_empty"), 24, UI.INK))
		return
	_body.add_child(UI.label(Loc.t("bpz_intro"), 20, Color(UI.INK, 0.85)))
	_body.add_child(UI.label(Loc.t("bpz_total") % [BP.total_stars(), ps.size() * 3], 20, UI.GOLD_TEXT))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	var first: Button = null
	for p in ps:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vb.add_child(row)
		var pid := str(p["id"])
		var txt: String = Loc.t("bpz_row") % [Loc.pick(p["title"]), str(p["year"]), Loc.t("bpz_diff_%d" % int(p["diff"]))]
		var b := UI.button(txt, open.bind(pid), Vector2(0, 64))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(b)
		row.add_child(UI.stars(BP.stars_of(pid), 26))
		if first == null:
			first = b
	if first:
		first.grab_focus()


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
	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 12)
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
		b.add_theme_font_size_override("font_size", 15)
		b.focus_entered.connect(_zone_info.bind(zid))
		b.mouse_entered.connect(_zone_info.bind(zid))
		_map.add_child(b)
		_zone_btns[zid] = b
	_right_scroll = ScrollContainer.new()
	_right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_right_scroll.size_flags_stretch_ratio = 2.0
	_right_scroll.custom_minimum_size = Vector2(250, 0)
	_right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_right_scroll.follow_focus = true
	main.add_child(_right_scroll)
	_right = VBoxContainer.new()
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_theme_constant_override("separation", 8)
	_right_scroll.add_child(_right)
	_bar = HFlowContainer.new()
	_bar.add_theme_constant_override("h_separation", 10)
	_bar.add_theme_constant_override("v_separation", 6)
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


func _bi_label(d: Variant, size: int, color: Color = UI.INK) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.add_child(UI.label(Loc.pick(d), size, color))
	if Loc.bilingual:
		var other := Loc.pick(d, Loc.other())
		if other != "" and other != Loc.pick(d):
			vb.add_child(UI.label(other, maxi(size - 3, 14), Color(color, 0.65)))
	return vb


func _head(parent: Control) -> void:
	parent.add_child(UI.label(Loc.pick(puzzle["title"]) + " (" + str(puzzle["year"]) + ")", 24, UI.RED))
	parent.add_child(UI.rich(UI.kind_badge(str(puzzle["label"])), 18))
	if bool(puzzle.get("draft", false)):
		parent.add_child(UI.label(Loc.t("bpz_draft_tag"), 15, Color(UI.INK, 0.7)))


func _build_plan_panel() -> void:
	_head(_right)
	_status = UI.label("", 17, UI.INDIGO)
	_right.add_child(_status)
	_right.add_child(UI.label(Loc.t("bpz_pick"), 16, Color(UI.INK, 0.8)))
	var tray := HFlowContainer.new()
	tray.add_theme_constant_override("h_separation", 8)
	tray.add_theme_constant_override("v_separation", 6)
	_right.add_child(tray)
	var defs: Dictionary = BP.piece_defs()
	for t in BP.supply(puzzle):
		var b := UI.button("", _select.bind(str(t)), Vector2(110, 56))
		b.add_theme_font_size_override("font_size", 17)
		b.tooltip_text = Loc.pick(defs[t]["name"])
		tray.add_child(b)
		_tray[str(t)] = b
	_hint_label = UI.label("", 17, UI.GREEN)
	_hint_label.visible = false
	_right.add_child(_hint_label)
	_right.add_child(UI.label(Loc.t("bpz_goal") % Loc.pick(puzzle["goal"]), 17, UI.INK))
	if Loc.bilingual:
		_right.add_child(UI.label(Loc.pick(puzzle["goal"], Loc.other()), 15, Color(UI.INK, 0.65)))
	_right.add_child(UI.label(Loc.t("bpz_enemy") % Loc.pick(puzzle["map"]["enemy"]), 16, Color(UI.INK, 0.75)))
	_right.add_child(UI.label(Loc.t("bpz_draft"), 14, Color(UI.INK, 0.65)))


func _build_plan_bar() -> void:
	var go := UI.primary(UI.button(Loc.t("bpz_start"), start, Vector2(190, 60)))
	_bar.add_child(go)
	_bar.add_child(UI.button(Loc.t("bpz_hint"), show_hint, Vector2(140, 60)))
	_bar.add_child(UI.button(Loc.t("bpz_reset"), reset_plan, Vector2(140, 60)))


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
		var mark := "> " if t == selected else ""
		b.text = "%d. %s%s\n%s" % [i, mark, _piece_name(t), Loc.t("bpz_left") % int(left.get(t, 0))]
		b.disabled = phase != "plan"
		b.modulate = Color(1, 1, 1, 1.0 if int(left.get(t, 0)) > 0 else 0.55)
	for z in puzzle["zones"]:
		var zid := str(z["id"])
		var b: Button = _zone_btns[zid]
		var held := str(plan.get(zid, ""))
		var line2 := _piece_name(held) if held != "" else "-"
		var m := ""
		if _marks.has(zid):
			m = " [v]" if bool(_marks[zid]) else " [x]"
		b.text = Loc.pick(z["name"]) + "\n" + line2 + m
		if _marks.has(zid):
			b.self_modulate = Color("9fd49a") if bool(_marks[zid]) else Color("e89a8f")
		elif held != "":
			b.self_modulate = _piece_color(held).lerp(Color.WHITE, 0.5)
		else:
			b.self_modulate = Color.WHITE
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
	_hint_label.visible = true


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
	_right.add_child(UI.label(Loc.t("bpz_playing"), 20, UI.INDIGO))
	_log = VBoxContainer.new()
	_log.add_theme_constant_override("separation", 8)
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(_log)
	for ch in _bar.get_children():
		_bar.remove_child(ch)
		ch.queue_free()
	var skip := UI.primary(UI.button(Loc.t("bpz_skip"), skip_playback, Vector2(260, 60)))
	_bar.add_child(skip)
	skip.grab_focus()
	_reveal_next()


func _step_row(s: Dictionary) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	var head := "[v] " if bool(s["ok"]) else "[x] "
	var word := Loc.t("bpz_ok") if bool(s["ok"]) else Loc.t("bpz_bad")
	if not bool(s["critical"]):
		word = Loc.t("bpz_bonus") + ": " + word
	vb.add_child(UI.label(head + word, 16, UI.GREEN if bool(s["ok"]) else UI.RED))
	vb.add_child(_bi_label(s["text"], 17))
	return vb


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
	if win:
		best = BP.record(str(puzzle["id"]), last_stars)
	else:
		lost_before += 1
	Sfx.play("win" if win else "lose")
	_refresh_plan()
	_build_result(win, best)


func _build_result(win: bool, best: int) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(box)
	box.add_child(UI.label(Loc.t("bpz_win") if win else Loc.t("bpz_lose"), 26, UI.GREEN if win else UI.RED))
	if win:
		box.add_child(UI.stars(last_stars, 30))
		box.add_child(UI.label(Loc.t("bpz_stars_got") % [last_stars, best], 17, UI.GOLD_TEXT))
		box.add_child(UI.label(Loc.t("bpz_star_rule"), 14, Color(UI.INK, 0.7)))
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 6)
	card.add_child(UI.label(Loc.t("bpz_real"), 22, UI.INDIGO))
	card.add_child(UI.rich(UI.kind_badge(str(puzzle["label"])), 18))
	card.add_child(_bi_label(puzzle["history"], 17))
	card.add_child(UI.label(Loc.t("bpz_disputed"), 19, Color("a8761a")))
	card.add_child(_bi_label(puzzle["disputed"], 16))
	card.add_child(UI.label(Loc.t("bpz_source") % str(puzzle["source"]), 14, Color(UI.INK, 0.7)))
	card.add_child(UI.label(Loc.t("bpz_game_note"), 14, Color(UI.INK, 0.7)))
	card.add_child(UI.label(Loc.t("bpz_draft"), 14, Color(UI.INK, 0.7)))
	var pn := UI.panel(card)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(pn)
	for ch in _bar.get_children():
		_bar.remove_child(ch)
		ch.queue_free()
	var primary: Button
	if win:
		primary = UI.primary(UI.button(Loc.t("bpz_next"), next_puzzle, Vector2(200, 60)))
		_bar.add_child(primary)
		_bar.add_child(UI.button(Loc.t("bpz_again"), play_again, Vector2(160, 60)))
	else:
		primary = UI.primary(UI.button(Loc.t("bpz_edit"), edit_plan, Vector2(220, 60)))
		_bar.add_child(primary)
		_bar.add_child(UI.button(Loc.t("bpz_again"), play_again, Vector2(160, 60)))
	_bar.add_child(UI.button(Loc.t("bpz_list"), show_list, Vector2(200, 60)))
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

func _layout_zones() -> void:
	if _map == null:
		return
	var cw := _map.size.x / BP.COLS
	var ch := _map.size.y / BP.ROWS
	for z in puzzle.get("zones", []):
		var b: Button = _zone_btns.get(str(z["id"]))
		if b == null:
			continue
		var sz := Vector2(clampf(cw - 12.0, 90.0, 160.0), clampf(ch - 6.0, 56.0, 76.0))
		b.size = sz
		b.position = Vector2((int(z["c"]) + 0.5) * cw, (int(z["r"]) + 0.5) * ch) - sz * 0.5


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
	var sz := c.size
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
		c.draw_rect(rc, Color(UI.INK, 0.25), false, 2.0)
		_draw_texture(c, rc, kind)
	var font: Font = UI.FONT_BODY
	for lb in m["labels"]:
		c.draw_string(font, Vector2(float(lb[0]) * sz.x - 90.0, float(lb[1]) * sz.y), Loc.pick(lb[2]), HORIZONTAL_ALIGNMENT_CENTER, 180.0, 15, Color(UI.INK, 0.8))
	var pts: Array = m["path"]
	var scaled := PackedVector2Array()
	for p in pts:
		scaled.append(Vector2(p[0], p[1]) * sz)
	for i in range(1, scaled.size()):
		c.draw_dashed_line(scaled[i - 1], scaled[i], Color(UI.RED, 0.7), 3.0, 10.0)
	if scaled.size() >= 2:
		var tip := scaled[scaled.size() - 1]
		var dir := (tip - scaled[scaled.size() - 2]).normalized()
		var side := Vector2(-dir.y, dir.x)
		c.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 16.0 + side * 8.0, tip - dir * 16.0 - side * 8.0]), Color(UI.RED, 0.8))
	var at := _path_pos(pts, _prog_cur, sz)
	c.draw_circle(at, 13.0, UI.RED)
	c.draw_arc(at, 13.0, 0.0, TAU, 24, Color.WHITE, 2.0)
	if phase == "result" and bool(res.get("win", false)):
		c.draw_line(at + Vector2(-8, -8), at + Vector2(8, 8), Color.WHITE, 3.0)
		c.draw_line(at + Vector2(-8, 8), at + Vector2(8, -8), Color.WHITE, 3.0)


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
