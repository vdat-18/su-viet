extends Control
## "Dat dia danh len ban do": the sketch map of Vietnam without labels. A place name and a one-line clue are
## shown; the player taps (mouse / touch) or moves the pin with the arrow keys (Shift = faster) and confirms
## with Enter. Scored by distance with a generous tolerance (src/core/mapquiz_gen.gd), then the right spot,
## the tolerance circle and the episode links are shown. Misses put a related quiz question of the place's
## episode on the review list (SRS.record, the same call review.gd and quiz_panel.gd use).
## Args: back (scene, default "menu"), era (era id = Vietnamese era name; "" = all, skips the picker),
##       seed (int, for tests), n (rounds, default 10).

const Platform := preload("res://src/core/platform.gd")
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
var _content: VBoxContainer
var _body: VBoxContainer
var _map: VN.MapView
var _layer: Control
var _confirm: Button
var _next_btn: Button
var _hint: Label
var _side: VBoxContainer


func _ready() -> void:
	Sfx.music("story")
	_content = UI.page(self, Loc.t("mq_title"), str(args.get("back", "menu")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 8)
	_content.add_child(_body)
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


func show_picker() -> void:
	_clear()
	finished = false
	_body.add_child(_wrap(Loc.t("mq_intro"), 22))
	if Platform.show_keys():
		_body.add_child(_wrap(Loc.t("mq_keys"), 18, Color(UI.INK, 0.75)))
	_body.add_child(UI.label(Loc.t("mq_pick_era"), 24, UI.INDIGO))
	var all := MG.pool().size()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	_body.add_child(grid)
	var first := UI.button(Loc.t("mq_all_eras") % all, func(): start(""), Vector2(0, 56))
	first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(first)
	for e: Dictionary in MG.eras():
		var id: String = e["id"]
		var b := UI.button(Loc.t("mq_era_btn") % [Loc.pick(e["name"]), e["count"]], func(): start(id), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	_body.add_child(_wrap(Loc.t("mq_approx"), 17, Color(UI.INK, 0.65)))


func _wrap(text: String, size: int, color: Color = UI.INK) -> Label:
	var l := UI.label(text, size, color)
	l.custom_minimum_size = Vector2(700, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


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
		_body.add_child(_wrap(Loc.t("mq_empty"), 24))
		_body.add_child(UI.button(Loc.t("mq_other_era"), show_picker))
		return
	_show_round()


func _show_round() -> void:
	_clear()
	answered = false
	pin = Vector2(-1, -1)
	var r: Dictionary = rounds[idx]
	var head := HBoxContainer.new()
	_body.add_child(head)
	var l1 := UI.label(Loc.t("mq_round") % [idx + 1, rounds.size()], 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l1)
	head.add_child(UI.label(Loc.t("mq_score") % total_points, 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	_body.add_child(row)
	_map = VN.MapView.new()
	_map.view = "all"
	_map.custom_minimum_size = Vector2(430, 430)
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_map)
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
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(380, 0)
	_side.add_theme_constant_override("separation", 10)
	row.add_child(_side)
	var sp := PanelContainer.new()
	_side.add_child(sp)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	sp.add_child(sv)
	var name_l := UI.label(Loc.t("mq_find") % Loc.pick(r["name"]), 30, UI.RED)
	name_l.custom_minimum_size = Vector2(340, 0)
	sv.add_child(name_l)
	var clue := UI.label(Loc.t("mq_clue") % Loc.pick(r["clue"]), 21)
	clue.custom_minimum_size = Vector2(340, 0)
	sv.add_child(clue)
	_hint = UI.label(Loc.t("mq_tap"), 19, Color(UI.INK, 0.75))
	_hint.custom_minimum_size = Vector2(340, 0)
	_side.add_child(_hint)
	_confirm = UI.primary(UI.button(Loc.t("mq_confirm"), confirm, Vector2(0, 56)))
	_confirm.disabled = true
	_side.add_child(_confirm)
	var keys := UI.label(Loc.t("mq_keys"), 16, Color(UI.INK, 0.65))
	keys.visible = Platform.show_keys()
	keys.custom_minimum_size = Vector2(340, 0)
	_side.add_child(keys)
	_focus.call_deferred(_layer)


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
func _focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree():
		c.grab_focus()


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
	return res


func _show_feedback(r: Dictionary, res: Dictionary) -> void:
	_layer.queue_redraw()
	_confirm.visible = false
	_hint.visible = false
	var st: int = res["stars"]
	var key := "mq_great" if st == 3 else ("mq_good" if st == 2 else ("mq_ok" if st == 1 else "mq_miss"))
	var panel := PanelContainer.new()
	_side.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	v.add_child(UI.stars(st, 30))
	var msg := UI.label(Loc.t(key) % int(round(res["km"])), 22, UI.GREEN if st > 0 else UI.RED)
	msg.custom_minimum_size = Vector2(340, 0)
	v.add_child(msg)
	var where := UI.label(Loc.t("mq_where") % Loc.pick(r["name"]), 19)
	where.custom_minimum_size = Vector2(340, 0)
	v.add_child(where)
	if r["uncertain"]:
		var u := UI.label(Loc.t("mq_uncertain"), 17, Color(UI.INK, 0.75))
		u.custom_minimum_size = Vector2(340, 0)
		v.add_child(u)
	if st == 0 and not r["qids"].is_empty():
		var rn := UI.label(Loc.t("mq_review_note"), 17, UI.INDIGO)
		rn.custom_minimum_size = Vector2(340, 0)
		v.add_child(rn)
	VN.episode_links(v, str(r["ep"]), "mapquiz")
	var last := idx + 1 >= rounds.size()
	_next_btn = UI.primary(UI.button(Loc.t("mq_finish") if last else Loc.t("mq_next"), next, Vector2(0, 56)))
	_side.add_child(_next_btn)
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
	_body.add_child(UI.label(Loc.t("mq_done"), 34, UI.RED))
	_body.add_child(_wrap(Loc.t("mq_total") % [total_points, rounds.size() * 100, close_count, rounds.size()], 24, UI.INDIGO))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	if missed.is_empty():
		list.add_child(UI.label(Loc.t("mq_none_missed"), 24, UI.GREEN))
	else:
		list.add_child(UI.label(Loc.t("mq_missed"), 24, UI.INDIGO))
		for r: Dictionary in missed:
			var l := UI.label("%s: %s" % [Loc.pick(r["name"]), Loc.pick(r["clue"])], 20)
			l.custom_minimum_size = Vector2(700, 0)
			list.add_child(l)
		list.add_child(UI.button(Loc.t("mq_review_btn"), func(): Fx.goto("review", {"back": "mapquiz"}), Vector2(0, 52)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	var again := UI.primary(UI.button(Loc.t("mq_again"), func():
		_seed += 1
		start(_era), Vector2(0, 56)))
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(again)
	var other := UI.button(Loc.t("mq_other_era"), show_picker, Vector2(0, 56))
	other.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(other)
	_focus.call_deferred(again)


# ---- drawing --------------------------------------------------------------------------------------------

func _draw_layer() -> void:
	if _layer == null or idx >= rounds.size():
		return
	var sz := _layer.size
	if _layer.has_focus():
		_layer.draw_rect(Rect2(Vector2.ZERO, sz).grow(-3), UI.GOLD, false, 3.0)
	var r: Dictionary = rounds[idx]
	if answered:
		var at := MG.project(r["lat"], r["lon"], sz)
		var mul := MG.UNCERTAIN_MUL if r["uncertain"] else 1.0
		var rad := MG.TOL[0] * mul * MG.px_per_km(sz)
		_layer.draw_circle(at, rad, Color(UI.GREEN, 0.25))
		_layer.draw_arc(at, rad, 0.0, TAU, 48, UI.GREEN, 2.0, true)
		if pin.x >= 0.0:
			_layer.draw_line(pin, at, UI.INK, 2.0, true)
		_layer.draw_circle(at, 8.0, UI.RED)
		_layer.draw_arc(at, 8.0, 0.0, TAU, 20, UI.INK, 2.0, true)
	if pin.x >= 0.0:
		_layer.draw_circle(pin + Vector2(2, 2), 10.0, Color(0, 0, 0, 0.25))
		_layer.draw_circle(pin, 10.0, UI.INDIGO)
		_layer.draw_arc(pin, 10.0, 0.0, TAU, 20, UI.PAPER, 2.5, true)
		_layer.draw_line(pin - Vector2(16, 0), pin + Vector2(16, 0), UI.INK, 1.5)
		_layer.draw_line(pin - Vector2(0, 16), pin + Vector2(0, 16), UI.INK, 1.5)
