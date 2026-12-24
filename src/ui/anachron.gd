extends Control
## "Tim diem sai thoi dai" (anachronism hunt). A short scene lists 7-9 things; 2-3 do not belong to the era.
## The player taps the out-of-place ones, presses Check, and every item is explained with its real dating.
## Logic: src/core/anachron.gd. Modes: random (6 scenes), era (one period), streak (stops at the first
## imperfect scene). Keys 1-9 toggle an item, Enter / Space goes on after the feedback card.
## Save keys: an_done ({scene id: true when solved perfectly}), an_best_streak, an_best_random, an_runs.
## Args: back (scene to return to, default "explore"), mode ("random" | "era" | "streak" | "" = home),
## era (era id), seed (int, tests), n (scenes in random mode).

const AN := preload("res://src/core/anachron.gd")

var args: Dictionary = {}
var mode := ""
var scene_ids: Array = []
var idx := 0
var scene: Dictionary = {}
var order: Array = []          # display position -> item index
var picked: Dictionary = {}    # item index -> true
var answered := false
var finished := false
var perfect_count := 0
var streak := 0
var score := 0
var last_result: Dictionary = {}
var _seed := 1
var _body: VBoxContainer
var _btns: Array[Button] = []
var _status: Label
var _next_btn: Button


func _ready() -> void:
	Sfx.music("story")
	var content := UI.page(self, Loc.t("an_title"), str(args.get("back", "explore")))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	sc.add_child(_body)
	var m := str(args.get("mode", ""))
	var sd := int(args.get("seed", Time.get_ticks_usec()))
	if m == "random":
		start_random(sd, int(args.get("n", 6)))
	elif m == "era":
		start_era(str(args.get("era", "")), sd)
	elif m == "streak":
		start_streak(sd)
	else:
		_show_home()


func _clear() -> void:
	_btns.clear()
	_status = null
	_next_btn = null
	for ch in _body.get_children():
		_body.remove_child(ch)
		ch.queue_free()


func _done_map() -> Dictionary:
	var d: Variant = Save.get_v("an_done", {})
	return d if d is Dictionary else {}


func _text_btn(text: String, cb: Callable) -> Button:
	var b := UI.button(text, cb, Vector2(0, 64))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	mode = ""
	finished = false
	_body.add_child(UI.label(Loc.t("an_intro"), 24, UI.INK))
	if AN.scenes().is_empty():
		_body.add_child(UI.label(Loc.t("an_empty"), 24, UI.RED))
		return
	var prog := Loc.t("an_progress") % [_done_map().size(), AN.scenes().size(),
		int(Save.get_v("an_best_streak", 0)), int(Save.get_v("an_best_random", 0))]
	_body.add_child(UI.label(prog, 20, UI.INDIGO))
	var b1 := UI.primary(_text_btn(Loc.t("an_mode_random"), func(): start_random(Time.get_ticks_usec(), 6)))
	_body.add_child(b1)
	_body.add_child(_text_btn(Loc.t("an_mode_era"), func(): _show_eras()))
	_body.add_child(_text_btn(Loc.t("an_mode_streak"), func(): start_streak(Time.get_ticks_usec())))
	_body.add_child(UI.label(Loc.t("an_note"), 18, Color(UI.INK, 0.7)))
	b1.grab_focus()


func _show_eras() -> void:
	_clear()
	mode = ""
	_body.add_child(UI.label(Loc.t("an_pick_era"), 24, UI.INK))
	var first: Button = null
	for e in AN.eras():
		var eid := str(e["id"])
		var ss := AN.era_scenes(eid)
		if ss.is_empty():
			continue
		var done := true
		for s in ss:
			if not _done_map().get(str(s["id"]), false):
				done = false
		var txt := Loc.pick(e["name"]) + ("  " + Loc.t("an_era_done") if done else "")
		var b := _text_btn(txt, func(): start_era(eid, Time.get_ticks_usec()))
		_body.add_child(b)
		if first == null:
			first = b
	_body.add_child(_text_btn(Loc.t("an_home"), func(): _show_home()))
	if first:
		first.grab_focus()


# ---- sessions ------------------------------------------------------------------------------------

func start_random(seed_value: int, n: int = 6) -> void:
	mode = "random"
	_seed = seed_value
	scene_ids = AN.session(seed_value, n, _done_map())
	_begin()


func start_era(era: String, seed_value: int = 1) -> void:
	mode = "era"
	_seed = seed_value
	scene_ids = []
	for s in AN.era_scenes(era):
		scene_ids.append(str(s["id"]))
	_begin()


func start_streak(seed_value: int) -> void:
	mode = "streak"
	_seed = seed_value
	scene_ids = AN.streak_order(seed_value, 80)
	_begin()


func _begin() -> void:
	idx = 0
	perfect_count = 0
	streak = 0
	score = 0
	finished = false
	answered = false
	if scene_ids.is_empty():
		_clear()
		_body.add_child(UI.label(Loc.t("an_empty"), 26, UI.INK))
		return
	_show_scene()


func _head() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	_body.add_child(head)
	var left := Loc.t("an_scene_n") % [idx + 1, scene_ids.size()] if mode != "streak" else Loc.t("an_streak_n") % [streak, score]
	var l1 := UI.label(left, 22, UI.INDIGO, HORIZONTAL_ALIGNMENT_LEFT, false)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l1)
	if mode != "streak":
		head.add_child(UI.label(Loc.t("an_score_n") % score, 22, UI.GOLD_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, false))


func _show_scene() -> void:
	_clear()
	answered = false
	picked = {}
	scene = AN.scene_by_id(str(scene_ids[idx]))
	order = AN.item_order(scene, _seed + idx * 7919)
	_head()
	_body.add_child(UI.rich(UI.kind_badge(str(scene["kind"])), 20))
	_body.add_child(UI.label(Loc.pick(scene["title"]), 30, UI.RED))
	var d := UI.label(Loc.pick(scene["desc"]), 21, UI.INK)
	_body.add_child(d)
	if Loc.bilingual:
		_body.add_child(UI.label(Loc.pick(scene["desc"], Loc.other()), 18, Color(UI.INK, 0.65)))
	_body.add_child(UI.label(Loc.t("an_find") % AN.bad_count(scene), 20, Color(UI.INK, 0.85)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(grid)
	for pos in order.size():
		var p: int = pos
		var b := _text_btn("", func(): toggle(p))
		grid.add_child(b)
		_btns.append(b)
		_refresh_btn(p)
	_status = UI.label(Loc.t("an_selected") % 0, 20, UI.INDIGO, HORIZONTAL_ALIGNMENT_CENTER)
	_body.add_child(_status)
	var sb := UI.primary(UI.button(Loc.t("an_submit"), func(): submit(), Vector2(300, 64)))
	sb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(sb)
	if not _btns.is_empty():
		_btns[0].grab_focus()


func _refresh_btn(pos: int) -> void:
	var item: Dictionary = scene["items"][order[pos]]
	var on: bool = picked.has(int(order[pos]))
	_btns[pos].text = "%d. %s %s" % [pos + 1, "[x]" if on else "[ ]", Loc.pick(item["text"])]
	_btns[pos].modulate = Color(1.0, 0.85, 0.35) if on else Color.WHITE


## Toggle the item shown at display position pos. Returns the new state (true = selected).
func toggle(pos: int) -> bool:
	if answered or finished or scene.is_empty() or pos < 0 or pos >= order.size():
		return false
	var i: int = int(order[pos])
	if picked.has(i):
		picked.erase(i)
	else:
		picked[i] = true
	_refresh_btn(pos)
	if _status:
		_status.text = Loc.t("an_selected") % picked.size()
	return picked.has(i)


## Check the selection. Returns the grade dictionary, or {} when ignored (nothing selected, already checked).
func submit() -> Dictionary:
	if answered or finished or scene.is_empty():
		return {}
	if picked.is_empty():
		if _status:
			_status.text = Loc.t("an_need_pick")
		return {}
	answered = true
	var r := AN.grade(scene, picked.keys())
	last_result = r
	score += int(r["points"])
	if r["perfect"]:
		perfect_count += 1
		streak += 1
		var d: Dictionary = _done_map().duplicate()
		d[str(scene["id"])] = true
		Save.set_v("an_done", d)
	Sfx.play("good" if r["perfect"] else "bad")
	_show_card(r)
	return r


# ---- feedback ------------------------------------------------------------------------------------

func _show_card(r: Dictionary) -> void:
	_clear()
	_head()
	_body.add_child(UI.label(Loc.pick(scene["title"]), 26, UI.RED))
	var ok: bool = r["perfect"]
	_body.add_child(UI.label(Loc.t("an_perfect") if ok else Loc.t("an_not_perfect"), 24, UI.GREEN if ok else UI.RED))
	_body.add_child(UI.label(Loc.t("an_summary") % [r["hits"], r["wrong"], r["missed"], r["points"]], 20, UI.INDIGO))
	# anachronisms first, then the items that fit
	var rows: Array = []
	for i in (scene["items"] as Array).size():
		if scene["items"][i]["bad"]:
			rows.append(i)
	for i in (scene["items"] as Array).size():
		if not scene["items"][i]["bad"]:
			rows.append(i)
	for i in rows:
		var item: Dictionary = scene["items"][i]
		var bad: bool = item["bad"]
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		var tag := Loc.t("an_tag_bad") if bad else Loc.t("an_tag_ok")
		var tapped: bool = picked.has(i)
		var who := Loc.t("an_you") if tapped else Loc.t("an_you_not")
		var right := (bad and tapped) or (not bad and not tapped)
		vb.add_child(UI.label("%s: %s  (%s)" % [tag, Loc.pick(item["text"]), who], 21, UI.RED if bad else UI.GREEN))
		vb.add_child(UI.label(Loc.pick(item["why"]), 20, UI.INK if right else UI.GOLD_TEXT))
		if Loc.bilingual:
			vb.add_child(UI.label(Loc.pick(item["why"], Loc.other()), 17, Color(UI.INK, 0.65)))
		var pn := UI.panel(vb)
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_body.add_child(pn)
	var stop := mode == "streak" and not ok
	var last := idx >= scene_ids.size() - 1
	var txt := Loc.t("an_finish") if (last or stop) else Loc.t("an_next")
	_next_btn = UI.primary(UI.button(txt, advance, Vector2(300, 64)))
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(_next_btn)
	_next_btn.grab_focus()


## Next scene, or the results (after the last scene, or at the first mistake in streak mode).
func advance() -> void:
	if not answered or finished:
		return
	if mode == "streak" and not bool(last_result.get("perfect", false)):
		_show_results()
		return
	idx += 1
	if idx >= scene_ids.size():
		_show_results()
	else:
		_show_scene()


func _show_results() -> void:
	finished = true
	answered = false
	var new_best := false
	if mode == "random" and score > int(Save.get_v("an_best_random", 0)):
		Save.set_v("an_best_random", score)
		new_best = true
	if mode == "streak" and streak > int(Save.get_v("an_best_streak", 0)):
		Save.set_v("an_best_streak", streak)
		new_best = true
	Save.set_v("an_runs", int(Save.get_v("an_runs", 0)) + 1)
	Save.save()
	_clear()
	Sfx.play("win" if perfect_count * 2 >= maxi(1, idx + (0 if mode == "streak" else 1)) else "lose")
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	var head := ""
	match mode:
		"streak": head = Loc.t("an_result_streak") % [streak, score]
		"era": head = Loc.t("an_result_era") % score
		_: head = Loc.t("an_result_random") % [perfect_count, scene_ids.size(), score]
	vb.add_child(UI.label(head, 32, UI.RED, HORIZONTAL_ALIGNMENT_CENTER))
	if new_best:
		vb.add_child(UI.label(Loc.t("an_new_best"), 24, UI.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UI.label(Loc.t("an_closing"), 20, UI.INK))
	var pn := UI.panel(vb)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(pn)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	_body.add_child(hb)
	var again := UI.primary(UI.button(Loc.t("an_again"), func(): _restart(), Vector2(240, 60)))
	hb.add_child(again)
	hb.add_child(UI.button(Loc.t("an_home"), func(): _show_home(), Vector2(240, 60)))
	again.grab_focus()


func _restart() -> void:
	var era := str(scene.get("era", ""))
	match mode:
		"streak": start_streak(Time.get_ticks_usec())
		"era": start_era(era, Time.get_ticks_usec())
		_: start_random(Time.get_ticks_usec(), 6)


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k := (e as InputEventKey).keycode
	if not answered and not finished and not _btns.is_empty():
		var n := -1
		if k >= KEY_1 and k <= KEY_9:
			n = k - KEY_1
		elif k >= KEY_KP_1 and k <= KEY_KP_9:
			n = k - KEY_KP_1
		if n >= 0 and n < _btns.size():
			toggle(n)
			_btns[n].grab_focus()
			get_viewport().set_input_as_handled()
	elif answered and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
		advance()
		get_viewport().set_input_as_handled()
