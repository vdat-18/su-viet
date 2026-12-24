extends Control
## "Dau chan tren ban do": follow a famous campaign route stop by stop on the sketch map of Vietnam.
## Logic: src/core/map_trail.gd. Data: src/data/map_trail.json (AI draft, needs teacher review).
## The start stop is shown; for each next stop the player picks one of 3 places (tap, or keys 1-3). A right
## answer draws that stretch of road and shows a one-line fact; two wrong taps reveal the answer (no points).
## Static screen: the map layer only redraws when the state changes.
## Progress (Save): mtr_best {route id: best stars}, mtr_runs (int, trails finished).
## Args: back (scene to return to, default "explore"), route (route id to open directly), seed (int, tests).

const MT := preload("res://src/core/map_trail.gd")
const VN := preload("res://src/ui/vnmap.gd")
const Platform := preload("res://src/core/platform.gd")

const COL_TRUE := "#3f6b3a"
const COL_DISPUTED := "#a8761a"
const CAND_R := 15.0
const STOP_R := 11.0

var args: Dictionary = {}
var route_id := ""
var revealed := 1               ## stops shown so far (the start counts)
var wrong_list: Array = []      ## wrong taps per finished question
var cur_wrong := 0
var q: Dictionary = {}
var answered := false
var finished := false
var _seed := 0
var _body: VBoxContainer
var _map: VN.MapView
var _layer: RouteLayer
var _side: VBoxContainer
var _opt_btns: Array[Button] = []
var _cand_state: Array = []     ## per option: "open" | "wrong" | "right"


## Overlay on the map: route so far and the 3 candidate places. Coordinates are [lat, lon].
class RouteLayer extends Control:
	var map: VN.MapView
	var pts: Array = []         ## revealed stops, in order
	var cands: Array = []       ## [{ll: Vector2(lat, lon), text: "1", state: "open"/"wrong"/"right"}]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _at(ll: Vector2) -> Vector2:
		return map.project(ll.x, ll.y)

	func _draw() -> void:
		if map == null:
			return
		for i in range(1, pts.size()):
			draw_line(_at(pts[i - 1]), _at(pts[i]), UI.INK, 8.0, true)
			draw_line(_at(pts[i - 1]), _at(pts[i]), UI.RED, 4.5, true)
		for c: Dictionary in cands:
			var p := _at(c["ll"])
			var fill := UI.INDIGO
			if c["state"] == "wrong":
				fill = Color(UI.INK, 0.45)
			elif c["state"] == "right":
				fill = UI.GREEN
			draw_circle(p, CAND_R, fill)
			draw_arc(p, CAND_R, 0.0, TAU, 24, UI.PAPER, 2.5, true)
			draw_string(UI.FONT_STRONG, p + Vector2(-20, 7), str(c["text"]), HORIZONTAL_ALIGNMENT_CENTER, 40, UI.fs(20), UI.PAPER)
		for i in pts.size():
			var p := _at(pts[i])
			var last := i == pts.size() - 1
			draw_circle(p, STOP_R, UI.GOLD if last else UI.PAPER)
			draw_arc(p, STOP_R, 0.0, TAU, 24, UI.INK, 3.0, true)
			draw_string(UI.FONT_STRONG, p + Vector2(-20, 6), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, UI.fs(16), UI.INK)


func _ready() -> void:
	var content := UI.page(self, Loc.t("mtr_title"), str(args.get("back", "explore")))
	_body = VBoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	content.add_child(_body)
	_seed = int(args.get("seed", int(Time.get_ticks_msec()) + randi()))
	if MT.count() == 0:
		_body.add_child(UI.label(Loc.t("mtr_empty"), 24, UI.RED))
		return
	if args.has("route") and not MT.find(str(args["route"])).is_empty():
		start_route(str(args["route"]))
	else:
		show_home()


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree():
		b.grab_focus()


func _clear() -> void:
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()
	_map = null
	_layer = null
	_side = null
	_opt_btns.clear()


func _btn(text: String, cb: Callable, h: float = 60.0) -> Button:
	var b := UI.button(text, cb, Vector2(0, h))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _wrap(text: String, size: int, col: Color = UI.INK) -> Label:
	var l := UI.label(text, size, col)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _chip(label: String) -> RichTextLabel:
	var col := COL_DISPUTED if label == "disputed" else COL_TRUE
	return UI.rich("[color=%s]%s[/color]" % [col, Loc.t("mtr_label_" + label)], 20)


# ---- progress ------------------------------------------------------------------------------------

func best_map() -> Dictionary:
	var d: Variant = Save.get_v("mtr_best", {})
	return d if d is Dictionary else {}


func best_stars(rid: String) -> int:
	return int(best_map().get(rid, 0))


func done_count() -> int:
	var n := 0
	for rid in MT.route_ids():
		if best_stars(rid) > 0:
			n += 1
	return n


func points() -> int:
	return MT.total_points(wrong_list)


# ---- home ----------------------------------------------------------------------------------------

func show_home() -> void:
	_clear()
	finished = false
	route_id = ""
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(_wrap(Loc.t("mtr_intro"), 22))
	vb.add_child(_wrap(Loc.t("mtr_progress") % [done_count(), MT.count()], 21, UI.INDIGO))
	vb.add_child(_wrap(Loc.t("mtr_badge_line") % Loc.t("mtr_badge_%d" % MT.badge_level(best_map())), 20, UI.GOLD_TEXT))
	var first: Button = null
	for r: Dictionary in MT.routes():
		var rid := str(r["id"])
		var box := PanelContainer.new()
		vb.add_child(box)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		box.add_child(v)
		v.add_child(_wrap(Loc.pick(r["title"]), 26, UI.RED))
		v.add_child(_chip(str(r["label"])))
		v.add_child(_wrap(Loc.pick(r["intro"]), 20))
		var bs := best_stars(rid)
		var info := Loc.t("mtr_stops") % (r["stops"] as Array).size()
		info += "   " + (Loc.t("mtr_best") % bs if bs > 0 else Loc.t("mtr_not_done"))
		v.add_child(_wrap(info, 19, Color(UI.INK, 0.8)))
		var b := _btn(Loc.t("mtr_start"), func(): start_route(rid))
		v.add_child(b)
		if first == null:
			first = b
	vb.add_child(_wrap(Loc.t("mtr_note"), 17, Color(UI.INK, 0.7)))
	_focus.call_deferred(first)


# ---- play ----------------------------------------------------------------------------------------

## Open a route from its start stop. False for an unknown route id.
func start_route(rid: String, seed: int = -1) -> bool:
	if MT.find(rid).is_empty():
		return false
	if seed >= 0:
		_seed = seed
	route_id = rid
	revealed = 1
	wrong_list.clear()
	cur_wrong = 0
	answered = false
	finished = false
	_build_play()
	_open_question()
	return true


func _build_play() -> void:
	_clear()
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	_body.add_child(row)
	_map = VN.MapView.new()
	_map.view = str(MT.find(route_id).get("view", "all"))
	_map.custom_minimum_size = Vector2(430, 430)
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_map)
	_layer = RouteLayer.new()
	_layer.map = _map
	_map.add_child(_layer)
	_map.resized.connect(_layer.queue_redraw)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(400, 0)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(sc)
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(380, 0)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 8)
	sc.add_child(_side)


func _open_question() -> void:
	answered = false
	cur_wrong = 0
	q = MT.make_question(route_id, revealed, _seed + revealed)
	_cand_state.clear()
	for i in (q.get("options", []) as Array).size():
		_cand_state.append("open")
	_refresh()


## Rebuild the side panel and the map layer from the current state.
func _refresh() -> void:
	if _side == null:
		return
	for ch in _side.get_children():
		_side.remove_child(ch)
		ch.queue_free()
	_opt_btns.clear()
	var r := MT.find(route_id)
	var stops: Array = r["stops"]
	_side.add_child(_wrap(Loc.pick(r["title"]), 24, UI.RED))
	_side.add_child(_chip(str(r["label"])))
	var head := HBoxContainer.new()
	_side.add_child(head)
	var shown := mini(revealed, stops.size())
	var l1 := UI.label(Loc.t("mtr_step") % [shown, stops.size()], 21, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l1)
	head.add_child(UI.label(Loc.t("mtr_score") % points(), 21, UI.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT, false))
	var focus_btn: Control = null
	if finished:
		pass
	elif not answered:
		_side.add_child(_wrap(Loc.t("mtr_ask"), 24, UI.INK))
		var stop: Dictionary = stops[revealed]
		_side.add_child(_wrap(Loc.t("mtr_clue") % Loc.pick(stop["hint"]), 20, UI.INDIGO))
		var opts: Array = q["options"]
		for i in opts.size():
			var idx := i
			var b := _btn(Loc.t("mtr_option") % [str(i + 1), Loc.pick(opts[i]["name"])], func(): pick(idx), 64.0)
			b.disabled = _cand_state[i] == "wrong"
			_side.add_child(b)
			_opt_btns.append(b)
			if focus_btn == null and not b.disabled:
				focus_btn = b
		if cur_wrong > 0:
			_side.add_child(_wrap(Loc.t("mtr_wrong_1"), 20, UI.RED))
		if Platform.show_keys():
			_side.add_child(_wrap(Loc.t("mtr_keys"), 16, Color(UI.INK, 0.65)))
	else:
		var msg := "mtr_right_1" if cur_wrong == 0 else ("mtr_right_2" if cur_wrong < MT.MAX_WRONG else "mtr_wrong_2")
		_side.add_child(_wrap(Loc.t(msg), 22, UI.GREEN if cur_wrong < MT.MAX_WRONG else UI.RED))
		if cur_wrong >= MT.MAX_WRONG:
			_side.add_child(_wrap(Loc.t("mtr_missed"), 18, Color(UI.INK, 0.75)))
		var last := revealed >= stops.size()
		var nb := UI.primary(_btn(Loc.t("mtr_finish") if last else Loc.t("mtr_next"), next_stop, 64.0))
		_side.add_child(nb)
		focus_btn = nb
	_side.add_child(UI.label(Loc.t("mtr_so_far"), 22, UI.INDIGO))
	for i in range(shown - 1, -1, -1):
		_stop_block(_side, i, stops[i])
	_side.add_child(_wrap(Loc.t("mtr_note"), 16, Color(UI.INK, 0.7)))
	_update_layer()
	if focus_btn:
		_focus.call_deferred(focus_btn)


func _stop_block(box: VBoxContainer, i: int, s: Dictionary) -> void:
	box.add_child(_wrap("%d. %s  (%s)" % [i + 1, Loc.pick(s["name"]), Loc.pick(s["date"])], 20, UI.RED))
	box.add_child(_wrap(Loc.pick(s["fact"]), 19, UI.INK))
	if bool(s.get("disputed", false)):
		box.add_child(_wrap(Loc.t("mtr_debated") % Loc.pick(s["note"]), 17, UI.GOLD_TEXT))


func _update_layer() -> void:
	if _layer == null:
		return
	var stops: Array = MT.stops(route_id)
	_layer.pts.clear()
	for i in mini(revealed, stops.size()):
		var p := MT.place(str(stops[i]["place"]))
		_layer.pts.append(Vector2(float(p["lat"]), float(p["lon"])))
	_layer.cands.clear()
	if not finished and not answered and not q.is_empty():
		var opts: Array = q["options"]
		for i in opts.size():
			_layer.cands.append({"ll": Vector2(float(opts[i]["lat"]), float(opts[i]["lon"])), "text": str(i + 1), "state": _cand_state[i]})
	_layer.queue_redraw()


## Tap option i (0-based). Returns true when it was the right place. False for a wrong tap or when no
## question is open. The second wrong tap reveals the answer with no points.
func pick(i: int) -> bool:
	if answered or finished or q.is_empty():
		return false
	var opts: Array = q["options"]
	if i < 0 or i >= opts.size() or _cand_state[i] != "open":
		return false
	if MT.is_correct(q, str(opts[i]["id"])):
		_reveal(i)
		Sfx.play("good")
		return true
	cur_wrong += 1
	_cand_state[i] = "wrong"
	Sfx.play("bad")
	if cur_wrong >= MT.MAX_WRONG:
		_reveal(int(q["answer_index"]))
	else:
		_refresh()
	return false


func _reveal(i: int) -> void:
	_cand_state[i] = "right"
	answered = true
	wrong_list.append(cur_wrong)
	revealed += 1
	_refresh()


## After an answered question: open the next one, or the result after the last stop.
func next_stop() -> bool:
	if not answered or finished:
		return false
	if revealed >= MT.stops(route_id).size():
		_show_result()
	else:
		_open_question()
	return true


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or finished or answered or route_id == "":
		return
	var k: int = e.keycode
	var i := -1
	if k >= KEY_1 and k <= KEY_3:
		i = k - KEY_1
	elif k >= KEY_KP_1 and k <= KEY_KP_3:
		i = k - KEY_KP_1
	if i >= 0:
		pick(i)
		get_viewport().set_input_as_handled()


# ---- result --------------------------------------------------------------------------------------

func _show_result() -> void:
	finished = true
	var r := MT.find(route_id)
	var st := MT.stars(points(), MT.max_points(route_id))
	var best := best_map()
	best[route_id] = maxi(int(best.get(route_id, 0)), st)
	Save.set_v("mtr_best", best)
	Save.set_v("mtr_runs", int(Save.get_v("mtr_runs", 0)) + 1)
	Save.save()
	_clear()
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	sc.add_child(vb)
	vb.add_child(_wrap(Loc.t("mtr_done"), 34, UI.RED))
	vb.add_child(_wrap(Loc.pick(r["title"]), 24, UI.INDIGO))
	vb.add_child(UI.stars(st, 36))
	vb.add_child(_wrap(Loc.t("mtr_result") % [points(), MT.max_points(route_id)], 24, UI.INDIGO))
	vb.add_child(_chip(str(r["label"])))
	var stops: Array = r["stops"]
	for i in stops.size():
		_stop_block(vb, i, stops[i])
	vb.add_child(_wrap(Loc.t("mtr_sources") % "; ".join(PackedStringArray(r["sources"])), 16, Color(UI.INK, 0.7)))
	vb.add_child(_wrap(Loc.t("mtr_note"), 16, Color(UI.INK, 0.7)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_body.add_child(row)
	var again := UI.primary(_btn(Loc.t("mtr_again"), func(): start_route(route_id, _seed + 1)))
	row.add_child(again)
	row.add_child(_btn(Loc.t("mtr_other"), show_home))
	_focus.call_deferred(again)
