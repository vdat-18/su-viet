extends Control
## "The World at the Same Time" (Thế giới cùng thời). Logic in src/core/world_time.gd, data in
## src/data/world_time.json (AI draft, needs teacher review). Three parts:
##   timeline  two lanes by century (Vietnam left, world right); tap an event for details and a
##             "why does it matter that these happened together" note
##   quiz      given a Vietnamese event, choose the world event of the same period (3 options)
##   order     which of two events came first
## Keys 1-3 choose an answer, Enter or Space goes on. Progress: Save keys wt_done ({event id: true when
## answered right first time}), wt_seen ({event id: true when its details were opened}),
## wt_order_best (int), wt_runs (int).
## Args: back (scene to return to, default "explore"), mode ("timeline" | "quiz" | "order" | "" = home),
## seed (int, tests), n (rounds).

const WT := preload("res://src/core/world_time.gd")

var args: Dictionary = {}
var mode := ""
var rounds: Array = []
var idx := 0
var clean := 0
var mistakes := 0
var total_mistakes := 0
var answered := false
var finished := false
var detail_id := ""            # id of the event whose details are showing ("" = none)
var _sc: ScrollContainer
var _body: VBoxContainer
var _next_btn: Button
var _opts: Array[Button] = []
var _tl_scroll := 0


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("wt_title"), str(args.get("back", "explore")))
	_sc = ScrollContainer.new()
	_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	_sc.add_child(_body)
	var seed_value := int(args.get("seed", Time.get_ticks_usec()))
	match str(args.get("mode", "")):
		"timeline": show_timeline()
		"quiz": start_quiz(seed_value, int(args.get("n", 6)))
		"order": start_order(seed_value, int(args.get("n", 8)))
		_: _show_home()


func _clear() -> void:
	_opts.clear()
	_next_btn = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _map(key: String) -> Dictionary:
	var d: Variant = Save.get_v(key, {})
	return d if d is Dictionary else {}


func _mark(key: String, id: String) -> void:
	var d: Dictionary = _map(key).duplicate()
	d[id] = true
	Save.set_v(key, d)


func _text_btn(text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, 64))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


func _both(d: Dictionary, lbl_size: int, color: Color = UI.INK) -> Array:
	var out: Array = [UI.label(Loc.pick(d), lbl_size, color)]
	if Loc.bilingual:
		out.append(UI.label(Loc.pick(d, Loc.other()), maxi(lbl_size - 3, 15), Color(UI.INK, 0.65)))
	return out


func _year(y: int, approx: bool) -> String:
	return WT.year_label(y, approx, Loc.lang)


func _label_badge(label: String) -> String:
	if label == "legend":
		return UI.kind_badge("legend")
	return UI.kind_badge("true")


func _episode_name(ep_id: String) -> String:
	for ep in Data.episodes:
		if str(ep.get("id", "")) == ep_id:
			return Loc.pick(ep.get("title", ep_id))
	return ep_id


func _ev_by_id(id: String) -> Dictionary:
	for e in WT.events():
		if str(e["id"]) == id:
			return e
	return {}


func _world_by_id(id: String) -> Dictionary:
	for w in WT.world_events():
		if str(w["id"]) == id:
			return w
	return {}


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	mode = ""
	finished = false
	detail_id = ""
	_body.add_child(UI.label(Loc.t("wt_intro"), 24, UI.INK))
	var ne := WT.events().size()
	if ne == 0:
		_body.add_child(UI.label(Loc.t("wt_empty"), 24, UI.RED))
		return
	_body.add_child(UI.label(Loc.t("wt_progress") % [_map("wt_done").size(), ne, _map("wt_seen").size(), ne], 20, UI.INDIGO))
	var b1 := UI.primary(_text_btn(Loc.t("wt_start_timeline"), func(): show_timeline()))
	_body.add_child(b1)
	_body.add_child(_text_btn(Loc.t("wt_start_quiz"), func(): start_quiz(Time.get_ticks_usec(), 6)))
	_body.add_child(_text_btn(Loc.t("wt_start_order"), func(): start_order(Time.get_ticks_usec(), 8)))
	_body.add_child(UI.label(Loc.t("wt_note"), 18, Color(UI.INK, 0.7)))
	b1.grab_focus()


# ---- timeline ------------------------------------------------------------------------------------

func show_timeline() -> void:
	_clear()
	mode = "timeline"
	detail_id = ""
	finished = false
	_body.add_child(UI.label(Loc.t("wt_tl_help"), 20, Color(UI.INK, 0.85)))
	var heads := HBoxContainer.new()
	heads.add_theme_constant_override("separation", 14)
	_body.add_child(heads)
	var h1 := UI.label(Loc.t("wt_lane_vn"), 24, UI.RED, HORIZONTAL_ALIGNMENT_CENTER)
	h1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heads.add_child(h1)
	var h2 := UI.label(Loc.t("wt_lane_world"), 24, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER)
	h2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heads.add_child(h2)
	var evs := WT.events()
	var ws := WT.world_events()
	var first: Button = null
	for c in WT.centuries():
		_body.add_child(UI.label(WT.century_label(c, Loc.lang), 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
		var cols := HBoxContainer.new()
		cols.add_theme_constant_override("separation", 14)
		_body.add_child(cols)
		var left := _lane(cols)
		var right := _lane(cols)
		var lv := WT.in_century(evs, c)
		var lw := WT.in_century(ws, c)
		for e in lv:
			var id := str(e["id"])
			var b := _text_btn("%s\n%s" % [_year(int(e["year"]), bool(e["approx"])), Loc.pick(e)], func(): show_detail("vn", id))
			left.add_child(b)
			if first == null:
				first = b
		for w in lw:
			var id := str(w["id"])
			right.add_child(_text_btn("%s\n%s" % [_year(int(w["year"]), bool(w["approx"])), Loc.pick(w)], func(): show_detail("world", id)))
		if lv.is_empty():
			left.add_child(UI.label(Loc.t("wt_lane_none"), 17, Color(UI.INK, 0.5), HORIZONTAL_ALIGNMENT_CENTER))
		if lw.is_empty():
			right.add_child(UI.label(Loc.t("wt_lane_none"), 17, Color(UI.INK, 0.5), HORIZONTAL_ALIGNMENT_CENTER))
	_restore_scroll.call_deferred()
	if first:
		first.grab_focus()


func _lane(cols: HBoxContainer) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.0
	v.add_theme_constant_override("separation", 8)
	cols.add_child(v)
	return v


func _restore_scroll() -> void:
	await get_tree().process_frame
	if is_inside_tree() and _sc and mode == "timeline":
		_sc.scroll_vertical = _tl_scroll


## Details of one event. kind "vn" or "world"; id = event id. Tapping a linked event opens that one.
func show_detail(kind: String, id: String) -> void:
	var e: Dictionary = _ev_by_id(id) if kind == "vn" else _world_by_id(id)
	if e.is_empty():
		return
	if mode == "timeline" and detail_id == "":
		_tl_scroll = _sc.scroll_vertical
	_clear()
	mode = "timeline"
	detail_id = id
	if kind == "vn":
		_mark("wt_seen", id)
		Save.save()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	var lane := Loc.t("wt_lane_vn") if kind == "vn" else Loc.t("wt_region_" + str(e["region"]))
	vb.add_child(UI.label(lane, 20, UI.GOLD_TEXT))
	vb.add_child(UI.label(_year(int(e["year"]), bool(e["approx"])), 30, UI.RED))
	for l in _both(e, 24):
		vb.add_child(l)
	if kind == "vn":
		vb.add_child(UI.rich(_label_badge(str(e["label"])), 20))
		vb.add_child(UI.label(Loc.t("wt_detail_why"), 22, UI.INDIGO))
		for l in _both(e["why"], 21):
			vb.add_child(l)
		vb.add_child(UI.label(Loc.t("wt_episode") % _episode_name(str(e["episode"])), 17, Color(UI.INK, 0.7)))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var also := Loc.t("wt_also_world") if kind == "vn" else Loc.t("wt_also_vn")
	_body.add_child(UI.label(also, 22, UI.INDIGO))
	var first: Button = null
	if kind == "vn":
		for w in e["world"]:
			var wid := str(w["id"])
			var b := _text_btn("%s\n%s" % [_year(int(w["year"]), bool(w["approx"])), Loc.pick(w)], func(): show_detail("world", wid))
			_body.add_child(b)
			if first == null:
				first = b
	else:
		for vid in e["via"]:
			var ve := _ev_by_id(str(vid))
			if ve.is_empty():
				continue
			var vid_s := str(vid)
			var b := _text_btn("%s\n%s" % [_year(int(ve["year"]), bool(ve["approx"])), Loc.pick(ve)], func(): show_detail("vn", vid_s))
			_body.add_child(b)
			if first == null:
				first = b
	var back := UI.primary(UI.button("< " + Loc.t("wt_start_timeline"), func(): _back_to_timeline(), Vector2(300, 64)))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(back)
	back.grab_focus()
	_sc.scroll_vertical = 0


func _back_to_timeline() -> void:
	show_timeline()


# ---- sessions ------------------------------------------------------------------------------------

func start_quiz(seed_value: int, n: int = 6) -> void:
	mode = "quiz"
	rounds = WT.quiz_session(seed_value, n, _map("wt_done"))
	_begin()


func start_order(seed_value: int, n: int = 8) -> void:
	mode = "order"
	rounds = WT.order_session(seed_value, n)
	_begin()


func _begin() -> void:
	idx = 0
	clean = 0
	total_mistakes = 0
	finished = false
	answered = false
	detail_id = ""
	if rounds.is_empty():
		_clear()
		_body.add_child(UI.label(Loc.t("wt_empty"), 26, UI.INK))
		return
	_show_round()


func _head() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	_body.add_child(head)
	var l1 := UI.label(Loc.t("wt_round") % [idx + 1, rounds.size()], 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l1)
	head.add_child(UI.label(Loc.t("wt_mistakes") % (total_mistakes + mistakes), 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, false))


func _show_round() -> void:
	_clear()
	answered = false
	mistakes = 0
	var r: Dictionary = rounds[idx]
	_head()
	if str(r["type"]) == "quiz":
		_build_quiz(r)
	else:
		_build_order(r)
	_sc.scroll_vertical = 0


func _add_opt(text: String, n: int) -> void:
	var b := _text_btn("%d. %s" % [n + 1, text], func(): choose(n))
	_body.add_child(b)
	_opts.append(b)


func _build_quiz(r: Dictionary) -> void:
	var ev: Dictionary = r["ev"]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.add_child(UI.label(Loc.t("wt_lane_vn"), 20, UI.GOLD_TEXT))
	vb.add_child(UI.label(_year(int(ev["year"]), bool(ev["approx"])), 28, UI.RED))
	for l in _both(ev, 23):
		vb.add_child(l)
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	_body.add_child(UI.label(Loc.t("wt_quiz_q"), 20, Color(UI.INK, 0.85)))
	var opts: Array = r["options"]
	for i in opts.size():
		_add_opt(Loc.pick(opts[i]["w"]), i)
	if not _opts.is_empty():
		_opts[0].grab_focus()


func _build_order(r: Dictionary) -> void:
	_body.add_child(UI.label(Loc.t("wt_order_q"), 22, UI.INK))
	_add_opt(Loc.pick(r["a"]), 0)
	_add_opt(Loc.pick(r["b"]), 1)
	_opts[0].grab_focus()


## Player picks option n (0-2 in a quiz round, 0-1 in an order round). Returns true when correct.
func choose(n: int) -> bool:
	if answered or finished or rounds.is_empty():
		return false
	var r: Dictionary = rounds[idx]
	var ok := false
	if str(r["type"]) == "quiz":
		var opts: Array = r["options"]
		if n < 0 or n >= opts.size():
			return false
		ok = bool(opts[n]["ok"])
		for i in _opts.size():
			_opts[i].disabled = true
			if opts[i]["ok"]:
				_opts[i].modulate = Color(0.55, 0.9, 0.55)
			elif i == n:
				_opts[i].modulate = Color(1.0, 0.6, 0.55)
	else:
		if n < 0 or n > 1:
			return false
		var want := 0 if str(r["earlier"]) == "a" else 1
		ok = n == want
		for i in _opts.size():
			_opts[i].disabled = true
			if i == want:
				_opts[i].modulate = Color(0.55, 0.9, 0.55)
			elif i == n:
				_opts[i].modulate = Color(1.0, 0.6, 0.55)
	if not ok:
		mistakes += 1
	Sfx.play("good" if ok else "bad")
	_round_done(ok)
	return ok


func _round_done(ok: bool) -> void:
	answered = true
	if ok:
		clean += 1
		var r: Dictionary = rounds[idx]
		if str(r["type"]) == "quiz":
			_mark("wt_done", str(r["ev"]["id"]))
	total_mistakes += mistakes
	_show_card(rounds[idx], ok)


func _item_line(it: Dictionary) -> String:
	var where := Loc.t("wt_region_" + str(it["region"])) if it.has("region") else ""
	return "%s: %s (%s)" % [_year(int(it["year"]), bool(it["approx"])), Loc.pick(it), where]


func _show_card(r: Dictionary, ok: bool) -> void:
	await get_tree().process_frame
	if not is_inside_tree() or finished or idx >= rounds.size() or rounds[idx] != r:
		return
	_clear()
	_head()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.add_child(UI.label(Loc.t("wt_right") if ok else Loc.t("wt_wrong"), 28, UI.GREEN if ok else UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if str(r["type"]) == "quiz":
		var ev: Dictionary = r["ev"]
		vb.add_child(UI.label(_year(int(ev["year"]), bool(ev["approx"])) + ": " + Loc.pick(ev), 21, UI.RED))
		vb.add_child(UI.label(Loc.t("wt_also_world"), 20, UI.INDIGO))
		for w in ev["world"]:
			vb.add_child(UI.label(_item_line(w), 20, UI.INK))
		vb.add_child(UI.label(Loc.t("wt_card_title"), 22, UI.INDIGO))
		vb.add_child(UI.rich(_label_badge(str(ev["label"])), 20))
		for l in _both(ev["why"], 21):
			vb.add_child(l)
		vb.add_child(UI.label(Loc.t("wt_episode") % _episode_name(str(ev["episode"])), 17, Color(UI.INK, 0.7)))
	else:
		var first: Dictionary = r["a"] if str(r["earlier"]) == "a" else r["b"]
		var second: Dictionary = r["b"] if str(r["earlier"]) == "a" else r["a"]
		vb.add_child(UI.label(Loc.t("wt_answer_order") % Loc.pick(first), 21, UI.GREEN))
		vb.add_child(UI.label(_item_line(first), 20, UI.INK))
		vb.add_child(UI.label(_item_line(second), 20, UI.INK))
		vb.add_child(UI.label(Loc.t("wt_gap") % absi(int(first["year"]) - int(second["year"])), 20, UI.INDIGO))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var last := idx >= rounds.size() - 1
	_next_btn = UI.primary(UI.button(Loc.t("wt_finish") if last else Loc.t("wt_next"), advance, Vector2(300, 64)))
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(_next_btn)
	_sc.scroll_vertical = 0
	_next_btn.grab_focus()


## Next round, or the results after the last one. Ignored before the round is answered.
func advance() -> void:
	if not answered or finished:
		return
	idx += 1
	if idx >= rounds.size():
		_show_results()
	else:
		_show_round()


func _show_results() -> void:
	finished = true
	answered = false
	Save.set_v("wt_runs", int(Save.get_v("wt_runs", 0)) + 1)
	if mode == "order" and clean > int(Save.get_v("wt_order_best", 0)):
		Save.set_v("wt_order_best", clean)
	Save.save()
	_clear()
	Sfx.play("win" if clean * 2 >= rounds.size() else "lose")
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.add_child(UI.label(Loc.t("wt_done") % [clean, rounds.size()], 34, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	var msg := Loc.t("wt_all_clean") if clean == rounds.size() else Loc.t("wt_some_missed")
	vb.add_child(UI.label(msg, 22, UI.GREEN if clean == rounds.size() else UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("wt_closing"), 20, UI.INK))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("wt_again"), func(): _restart(), Vector2(240, 60)))
	hb.add_child(again)
	hb.add_child(UI.button(Loc.t("wt_home"), func(): _show_home(), Vector2(240, 60)))
	again.grab_focus()


func _restart() -> void:
	if mode == "order":
		start_order(Time.get_ticks_usec(), rounds.size())
	else:
		start_quiz(Time.get_ticks_usec(), rounds.size())


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	if not answered and not finished and not _opts.is_empty():
		var n := -1
		if k >= KEY_1 and k <= KEY_3:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_3:
			n = k - KEY_KP_1
		if n >= 0:
			choose(n)
			get_viewport().set_input_as_handled()
	elif answered and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
		advance()
		get_viewport().set_input_as_handled()
