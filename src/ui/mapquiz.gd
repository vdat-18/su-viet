extends Control
## "Dat dia danh len ban do": the sketch map of Vietnam without labels. A place name and a one-line clue are
## shown; the player taps (mouse / touch) or moves the pin with the arrow keys (Shift = faster) and confirms
## with Enter. Scored by distance with a generous tolerance (src/core/mapquiz_gen.gd), then the right spot,
## the tolerance circle and the episode links are shown. Misses put a related quiz question of the place's
## episode on the review list (SRS.record, the same call review.gd and quiz_panel.gd use).
## Header, era card and end card come from game_shell.gd.
## Args: back (scene, default "menu"), era (era id = Vietnamese era name; "" = all, skips the picker),
##       seed (int, for tests), n (rounds, default 10).

const Platform := preload("res://src/core/platform.gd")
const Shell := preload("res://src/ui/game_shell.gd")
const MG := preload("res://src/core/mapquiz_gen.gd")
const SRS := preload("res://src/core/srs.gd")
const VN := preload("res://src/ui/vnmap.gd")
const STEP := 6.0

var args: Dictionary = {}
var rounds: Array = []
var idx := 0
var total_points := 0
var close_count := 0           # rounds with at least one star
var answered := false
var finished := false
var missed: Array = []         # rounds scored 0
var review_ids: Array = []
var results: Array = []        # per round {id, km, stars, points}
var pin := Vector2(-1, -1)     # pixel in the map layer; (-1, -1) = not placed
var _era := ""
var _n := 10
var _seed := 0
var _body: VBoxContainer
var _score_lbl: Label
var _round_lbl: Label
var _map: VN.MapView
var _layer: Control
var _confirm: Button
var _next_btn: Button
var _hint: Label
var _side: VBoxContainer       # place card and feedback; scrolls when a long text needs it
var _foot: VBoxContainer       # the one button, always in reach


func _ready() -> void:
	Sfx.music("story")
	_body = Shell.open(self, Loc.t("mq_title"), str(args.get("back", "menu")),
		{"help": Shell.steps([Loc.t("mq_intro")]), "keys": Loc.t("mq_keys")})
	_score_lbl = Shell.stat(_body, "score", "coin")
	_round_lbl = Shell.stat(_body, "round", "map")
	_seed = int(args.get("seed", Time.get_ticks_usec()))
	_n = int(args.get("n", 10))
	if args.has("era"):
		start(str(args["era"]))
	else:
		show_picker()


func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_map = null
	_layer = null
	_confirm = null
	_next_btn = null
	_side = null
	_foot = null


func show_picker() -> void:
	_clear()
	finished = false
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	grid.custom_minimum_size.x = 400.0
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_era_button("map", Loc.t("mq_all_eras") % MG.pool().size(), "", "gold"))
	for e: Dictionary in MG.eras():
		grid.add_child(_era_button("", Loc.t("mq_era_btn") % [Loc.pick(e["name"]), e["count"]], str(e["id"]), ""))
	var room := MarginContainer.new()  # for the focus ring and the lower edge of the buttons
	for side: Array in [["left", 5], ["right", 5], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	room.add_child(grid)
	var tall := get_viewport_rect().size.y >= 600.0
	_body.add_child(_ribbon(tall))
	Shell.intro(_body, {"lead": Loc.t("mq_pick_era"), "steps": Shell.steps([Loc.t("mq_intro")]), "keys": Loc.t("mq_keys"),
		"extra": room, "wide": true})
	var note := UI.label(Loc.t("mq_approx"), UI.T_CAPTION, UI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_body.add_child(note)
	_body.add_child(_ribbon(tall))


func _era_button(kind: String, text: String, era: String, tone: String) -> Button:
	var cut := maxi(text.rfind("("), 0)  # "(6 places)" stays on one line
	text = text.left(cut) + text.substr(cut).replace(" ", "\u00a0")
	var b := UI.button_icon(kind, text, func(): start(era), Vector2(0, 64))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return UI.tone(b, tone)


## Wave border above and below the era card; left out where the screen is short.
func _ribbon(tall: bool) -> Control:
	var r := UI.band("fret", Color(UI.INDIGO, 0.55), 14)
	r.visible = r.visible and tall
	return r


## (Re)start a session for an era id ("" = every era).
func start(era: String) -> void:
	_era = era
	rounds = MG.session(_seed, _n, era)
	idx = 0
	total_points = 0
	close_count = 0
	answered = false
	finished = false
	missed.clear()
	review_ids.clear()
	results.clear()
	if rounds.is_empty():
		_clear()
		Shell.intro(_body, {"lead": Loc.t("mq_title"), "steps": [Loc.t("mq_empty")],
			"start_text": Loc.t("mq_other_era"), "start": show_picker})
		return
	_show_round()


func _show_round() -> void:
	_clear()
	answered = false
	pin = Vector2(-1, -1)
	var r: Dictionary = rounds[idx]
	_hud()
	var wide := get_viewport_rect().size.x >= 1400.0
	var side_w := 480.0 if wide else (400.0 if get_viewport_rect().size.x >= 1100.0 else 340.0)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S5)
	_body.add_child(row)
	var mat := PanelContainer.new()  # the map is a print on its paper mat
	var paper := UI.box(UI.PAPER_LIGHT, UI.INK, 6, 3, 8)
	paper.shadow_color = Color(UI.RED, 0.45)
	paper.shadow_size = 1
	paper.shadow_offset = Vector2(5, 5)
	mat.add_theme_stylebox_override("panel", paper)
	mat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(mat)
	_map = VN.MapView.new()
	_map.view = "all"
	_map.custom_minimum_size = Vector2(300, 220)
	mat.add_child(_map)
	_layer = Control.new()
	_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.focus_mode = Control.FOCUS_ALL
	_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.mouse_default_cursor_shape = Control.CURSOR_CROSS
	_layer.draw.connect(_draw_layer)
	_layer.gui_input.connect(_layer_input)
	_layer.focus_entered.connect(_layer.queue_redraw)
	_layer.focus_exited.connect(_layer.queue_redraw)
	_map.add_child(_layer)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(side_w, 0)
	right.add_theme_constant_override("separation", UI.S3)
	row.add_child(right)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 5], ["right", 8], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	sc.add_child(room)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", UI.S3)
	room.add_child(_side)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", UI.S2)
	sv.add_child(UI.heading(Loc.t("mq_find") % Loc.pick(r["name"]), UI.T_H2))
	sv.add_child(UI.label(Loc.t("mq_clue") % Loc.pick(r["clue"]), UI.T_BODY))
	var card := UI.panel(sv)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_side.add_child(card)
	_hint = UI.label(Loc.t("mq_tap"), UI.T_BODY, UI.INDIGO)
	_side.add_child(_hint)
	var keys := UI.label(Loc.t("mq_keys"), UI.T_CAPTION, UI.INK_SOFT)
	keys.name = "Keys"
	keys.visible = Platform.show_keys()
	_side.add_child(keys)
	_foot = VBoxContainer.new()
	right.add_child(_foot)
	_confirm = UI.primary(UI.button_icon("check", Loc.t("mq_confirm"), confirm, Vector2(0, 72)))
	_confirm.disabled = true
	_foot.add_child(_confirm)
	UI.enter(card)
	_focus.call_deferred(_layer)


func _hud() -> void:
	_score_lbl.text = Loc.t("mq_score") % total_points
	_round_lbl.text = Loc.t("mq_round") % [idx + 1, rounds.size()]


# ---- pin handling ---------------------------------------------------------------------------------------

## Put the pin at a pixel of the map layer (clamped to the map). False when a round is not open for answers.
func place_pin(px: Vector2) -> bool:
	if answered or finished or _layer == null:
		return false
	var sz := _layer.size
	pin = Vector2(clampf(px.x, 0.0, sz.x), clampf(px.y, 0.0, sz.y))
	_confirm.disabled = false
	_hint.text = Loc.t("mq_placed")
	_layer.queue_redraw()
	return true


## Move the pin by `delta` pixels; the first move drops it in the middle of the map.
func nudge(delta: Vector2) -> bool:
	if answered or finished or _layer == null:
		return false
	var at := pin if pin.x >= 0.0 else _layer.size * 0.5
	return place_pin(at + delta)


## Focus a control only if it is still on screen when the deferred call runs.
func _focus(c: Variant) -> void:
	if is_instance_valid(c) and (c as Control).is_inside_tree():
		(c as Control).grab_focus()


func _layer_input(e: InputEvent) -> void:
	var layer := _layer
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if place_pin(e.position):
			layer.accept_event()
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not answered:
		place_pin(e.position)   # dragging fine-tunes the pin
	elif e is InputEventKey and e.pressed:
		var mul := 4.0 if e.shift_pressed else 1.0
		var d := Vector2.ZERO
		if e.is_action("ui_left"):
			d = Vector2.LEFT
		elif e.is_action("ui_right"):
			d = Vector2.RIGHT
		elif e.is_action("ui_up"):
			d = Vector2.UP
		elif e.is_action("ui_down"):
			d = Vector2.DOWN
		if d != Vector2.ZERO:
			nudge(d * STEP * mul)
			layer.accept_event()
		elif e.is_action("ui_accept"):
			if answered:
				next()
			else:
				confirm()
			layer.accept_event()


# ---- scoring --------------------------------------------------------------------------------------------

## Score the pin. Returns the result dictionary, or {} when there is no pin / nothing to answer.
func confirm() -> Dictionary:
	if answered or finished or pin.x < 0.0 or idx >= rounds.size():
		return {}
	answered = true
	var r: Dictionary = rounds[idx]
	var dist := MG.pin_km(pin, _layer.size, r)
	var st := MG.stars(dist, r["uncertain"])
	var pts := MG.points(dist, r["uncertain"])
	total_points += pts
	var res := {"id": r["id"], "km": dist, "stars": st, "points": pts}
	results.append(res)
	if st > 0:
		close_count += 1
		Sfx.play("good")
	else:
		missed.append(r)
		for q in r["qids"]:
			SRS.record(str(q), false)
			if not review_ids.has(str(q)):
				review_ids.append(str(q))
		Sfx.play("bad")
	_show_feedback(r, res)
	_hud()
	if pts > 0:
		Shell.bump(_score_lbl)
	return res


func _show_feedback(r: Dictionary, res: Dictionary) -> void:
	_layer.queue_redraw()
	_confirm.visible = false
	_hint.visible = false
	var st: int = res["stars"]
	var key := "mq_great" if st == 3 else ("mq_good" if st == 2 else ("mq_ok" if st == 1 else "mq_miss"))
	(_side.get_node("Keys") as Control).visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UI.S2)
	var panel := UI.card(v, "jade" if st > 0 else "")
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_side.add_child(panel)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UI.S3)
	top.add_child(UI.mark("ok" if st > 0 else "bad", 32.0))
	top.add_child(UI.stars(st, 36))
	v.add_child(top)
	v.add_child(UI.heading(Loc.t(key) % int(round(res["km"])), UI.T_H3, UI.GREEN_DEEP if st > 0 else UI.INDIGO))
	v.add_child(UI.label(Loc.t("mq_where") % Loc.pick(r["name"]), UI.T_CAPTION))
	if r["uncertain"]:
		v.add_child(UI.label(Loc.t("mq_uncertain"), UI.T_CAPTION, UI.INK_SOFT))
	if st == 0 and not r["qids"].is_empty():
		v.add_child(UI.label(Loc.t("mq_review_note"), UI.T_CAPTION, UI.INDIGO))
	var links := VBoxContainer.new()
	links.add_theme_constant_override("separation", UI.S3)
	_side.add_child(links)
	VN.episode_links(links, str(r["ep"]), "mapquiz")
	var last := idx + 1 >= rounds.size()
	_next_btn = UI.primary(UI.button_icon("next", Loc.t("mq_finish") if last else Loc.t("mq_next"), next, Vector2(0, 72)))
	_foot.add_child(_next_btn)
	UI.enter(panel, "pop")
	_focus.call_deferred(_layer)   # Enter / Space on the map goes on as well


## Go on to the next round, or to the results after the last one.
func next() -> bool:
	if not answered or finished:
		return false
	idx += 1
	if idx >= rounds.size():
		_show_result()
	else:
		_show_round()
	return true


func _show_result() -> void:
	finished = true
	Save.save()
	_clear()
	var won := close_count * 2 >= rounds.size()
	var stats: Array = [Loc.t("mq_total") % [total_points, rounds.size() * 100, close_count, rounds.size()]]
	var learn: Array = []
	var buttons: Array = [[Loc.t("mq_other_era"), show_picker, ""]]
	if missed.is_empty():
		stats.append(Loc.t("mq_none_missed"))
	else:
		for r: Dictionary in missed:
			learn.append("%s: %s" % [Loc.pick(r["name"]), Loc.pick(r["clue"])])
		buttons.append([Loc.t("mq_review_btn"), func(): Fx.goto("review", {"back": "mapquiz"}), ""])
	buttons.append([Loc.t("mq_again"), func():
		_seed += 1
		start(_era), "primary", "Again"])
	Shell.finish(_body, {"won": won, "seal": Shell.tier(won, false, close_count, rounds.size()), "head": Loc.t("mq_done"),
		"score": total_points, "score_fmt": "%d/" + str(rounds.size() * 100), "stats": stats,
		"learn_title": Loc.t("mq_missed"), "learn": learn, "buttons": buttons})


# ---- drawing --------------------------------------------------------------------------------------------

func _draw_layer() -> void:
	if _layer == null or idx >= rounds.size():
		return
	var sz := _layer.size
	_draw_sea(sz)
	if _layer.has_focus():
		_layer.draw_rect(Rect2(Vector2.ZERO, sz).grow(-4), UI.INK, false, 6.0)
		_layer.draw_rect(Rect2(Vector2.ZERO, sz).grow(-4), UI.GOLD, false, 3.0)
	var r: Dictionary = rounds[idx]
	if answered:
		var at := MG.project(r["lat"], r["lon"], sz)
		var mul := MG.UNCERTAIN_MUL if r["uncertain"] else 1.0
		var rad := MG.TOL[0] * mul * MG.px_per_km(sz)
		_layer.draw_circle(at, rad, Color(UI.GREEN, 0.25))
		_layer.draw_arc(at, rad, 0.0, TAU, 48, UI.PAPER_LIGHT, 5.0, true)
		_layer.draw_arc(at, rad, 0.0, TAU, 48, UI.GREEN, 2.5, true)
		if pin.x >= 0.0 and pin.distance_to(at) > 4.0:
			_layer.draw_dashed_line(pin, at, UI.PAPER_LIGHT, 6.0, 12.0)
			_layer.draw_dashed_line(pin, at, UI.INK, 3.0, 12.0)
		_layer.draw_circle(at, 11.0, UI.INK, true, -1.0, true)
		_layer.draw_circle(at, 9.0, UI.PAPER_LIGHT, true, -1.0, true)
		_layer.draw_circle(at, 6.5, UI.RED, true, -1.0, true)
	if pin.x >= 0.0:
		_draw_pin(pin)


## A map pin whose tip is the answer, with fine cross lines to aim by.
func _draw_pin(at: Vector2) -> void:
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		_layer.draw_line(at + d * 5.0, at + d * 18.0, UI.PAPER_LIGHT, 4.5)
		_layer.draw_line(at + d * 5.0, at + d * 18.0, UI.INK, 2.0)
	var head := at + Vector2(0, -28)
	for step: Array in [[15.0, 0.0, UI.INK], [12.0, 5.0, UI.INDIGO]]:
		var rad: float = step[0]
		_layer.draw_colored_polygon(PackedVector2Array([head + Vector2(-rad, 3), head + Vector2(rad, 3), at - Vector2(0, step[1])]), step[2])
		_layer.draw_circle(head, rad, step[2], true, -1.0, true)
	_layer.draw_circle(head, 5.0, UI.GOLD_LIGHT, true, -1.0, true)


## Little woodblock waves on the open sea, and a compass rose. No names: the pupil has to find the place.
func _draw_sea(sz: Vector2) -> void:
	var ink := Color(UI.INDIGO, 0.28)
	for ll: Array in [[20.4, 109.6], [18.6, 110.6], [14.6, 112.0], [13.0, 111.2], [9.0, 108.6], [8.6, 102.8], [12.6, 115.2], [19.6, 114.6]]:
		var p := MG.project(ll[0], ll[1], sz)
		for i in 3:
			_layer.draw_arc(p + Vector2(i * 18.0 - 18.0, 0), 9.0, PI, TAU, 10, ink, 2.0, true)
			_layer.draw_arc(p + Vector2(i * 18.0 - 18.0, 0), 4.5, PI, TAU, 8, ink, 1.5, true)
	var c := Vector2(sz.x - 44.0, sz.y - 44.0)
	var dark := Color(UI.INK, 0.75)
	_layer.draw_arc(c, 26.0, 0.0, TAU, 40, dark, 1.5, true)
	for i in 4:
		var d := Vector2.UP.rotated(i * PI * 0.5)
		var side := d.orthogonal() * 6.0
		_layer.draw_colored_polygon(PackedVector2Array([c + d * 32.0, c + side, c]), UI.RED if i == 0 else dark)
		_layer.draw_colored_polygon(PackedVector2Array([c + d * 32.0, c, c - side]), UI.PAPER_LIGHT)
		_layer.draw_polyline(PackedVector2Array([c + side, c + d * 32.0, c - side]), dark, 1.0, true)
