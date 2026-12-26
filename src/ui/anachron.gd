extends Control
## "Tim diem sai thoi dai" (anachronism hunt). A short scene lists 7-9 things; 2-3 do not belong to the era.
## The player taps the out-of-place ones, presses Check, and every item is explained with its real dating.
## Logic: src/core/anachron.gd. Modes: random (6 scenes), era (one period), streak (stops at the first
## imperfect scene). Keys 1-9 toggle an item, Enter / Space goes on after the feedback card.
## Save keys: an_done ({scene id: true when solved perfectly}), an_best_streak, an_best_random, an_runs.
## Args: back (scene to return to, default "explore"), mode ("random" | "era" | "streak" | "" = home),
## era (era id), seed (int, tests), n (scenes in random mode).

const AN := preload("res://src/core/anachron.gd")
const Shell := preload("res://src/ui/game_shell.gd")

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
var _score_lbl: Label


func _ready() -> void:
	Sfx.music("story")
	_body = Shell.open(self, Loc.t("an_title"), str(args.get("back", "explore")), {"help": Shell.steps([Loc.t("an_intro")])})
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


## A column that scrolls when it must, with room for focus rings.
func _column(into: Control, ratio := 1.0) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_stretch_ratio = ratio
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	into.add_child(sc)
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: Array in [["left", 5], ["right", 7], ["top", 5], ["bottom", 8]]:
		room.add_theme_constant_override("margin_" + str(side[0]), side[1])
	sc.add_child(room)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", UI.S3)
	room.add_child(vb)
	return vb


## The scene on its sheet at the left, the things in it at the right. Returns [left, right, foot of the sheet].
func _two_columns() -> Array:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", UI.S4)
	_body.add_child(row)
	var sheet := VBoxContainer.new()
	sheet.add_theme_constant_override("separation", UI.S3)
	var card := UI.panel(sheet)
	card.custom_minimum_size.x = clampf(get_viewport_rect().size.x * 0.36, 280.0, 480.0)
	row.add_child(card)
	var left := _column(sheet)
	left.add_child(UI.rich(UI.kind_badge(str(scene["kind"])), UI.T_CAPTION))
	left.add_child(UI.heading(Loc.pick(scene["title"]), UI.T_H2))
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", UI.S2)
	sheet.add_child(foot)
	UI.enter(card)
	return [left, _column(row), foot]


# ---- home ----------------------------------------------------------------------------------------

func _show_home() -> void:
	_clear()
	mode = ""
	finished = false
	if AN.scenes().is_empty():
		Shell.intro(_body, {"steps": [Loc.t("an_empty")]})
		return
	var solved := _done_map().size()
	var prog := Loc.t("an_progress") % [solved, AN.scenes().size(),
		int(Save.get_v("an_best_streak", 0)), int(Save.get_v("an_best_random", 0))]
	var row := VBoxContainer.new()  # stands beside the rules
	row.add_theme_constant_override("separation", UI.S3)
	for m: Array in [["play", "an_mode_random", func(): start_random(Time.get_ticks_usec(), 6), ""],
			["scroll", "an_mode_era", func(): _show_eras(), "gold"],
			["replay", "an_mode_streak", func(): start_streak(Time.get_ticks_usec()), "jade"]]:
		var b := UI.button_icon("" if UI.fs(UI.T_BODY) > 26 else m[0], Loc.t(m[1]), m[2], Vector2(300, 84 if m[3] == "" else 68))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if m[3] == "":
			UI.primary(b)
		else:
			UI.tone(b, m[3])
		row.add_child(b)
	var well := UI.well(UI.heading(prog, UI.T_BODY, UI.INDIGO))
	Shell.intro(_body, {"steps": Shell.steps([Loc.t("an_intro")]), "body": well, "extra": row, "note": Loc.t("an_note"),
		"seal": "" if solved == 0 else ("best" if solved >= AN.scenes().size() else "done")})


func _show_eras() -> void:
	_clear()
	mode = ""
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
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
		var b := UI.button_icon("check" if done else "scroll", txt, func(): start_era(eid, Time.get_ticks_usec()), Vector2(250, 72))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UI.tone(b, "jade" if done else "gold")
		grid.add_child(b)
		if first == null:
			first = b
	Shell.intro(_body, {"lead": Loc.t("an_pick_era"), "steps": Shell.steps([Loc.t("an_intro")]), "extra": grid, "wide": true,
		"aside": UI.quiet(_text_btn(Loc.t("an_home"), func(): _show_home()))})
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
		Shell.intro(_body, {"steps": [Loc.t("an_empty")]})
		return
	_show_scene()


## Header readouts: the score, and the scene or the streak.
func _head() -> void:
	_score_lbl = Shell.stat(_body, "score", "coin")
	_score_lbl.text = Loc.t("an_score_n") % score
	var at := Loc.t("an_scene_n") % [idx + 1, scene_ids.size()] if mode != "streak" else (Loc.t("an_streak_n") % [streak, score]).get_slice(" · ", 0)
	Shell.stat(_body, "scene", "scroll").text = at


func _show_scene() -> void:
	_clear()
	answered = false
	picked = {}
	scene = AN.scene_by_id(str(scene_ids[idx]))
	order = AN.item_order(scene, _seed + idx * 7919)
	_head()
	var cols := _two_columns()
	var left: VBoxContainer = cols[0]
	left.add_child(UI.label(Loc.pick(scene["desc"]), UI.T_BODY, UI.INK))
	if Loc.bilingual:
		left.add_child(UI.label(Loc.pick(scene["desc"], Loc.other()), UI.T_CAPTION, UI.INK_SOFT))
	var find := UI.heading(Loc.t("an_find") % AN.bad_count(scene), UI.T_CAPTION, UI.INDIGO)
	left.add_child(UI.card(find, "gold"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UI.S3)
	grid.add_theme_constant_override("v_separation", UI.S3)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(cols[1] as VBoxContainer).add_child(grid)
	for pos in order.size():
		var p: int = pos
		var b := _text_btn("", func(): toggle(p))
		b.custom_minimum_size.y = 72
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		grid.add_child(b)
		_btns.append(b)
		_refresh_btn(p)
	var foot: VBoxContainer = cols[2]
	_status = UI.heading(Loc.t("an_selected") % 0, UI.T_BODY, UI.INDIGO)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(_status)
	foot.add_child(UI.primary(UI.button_icon("search", Loc.t("an_submit"), func(): submit(), Vector2(0, 68))))
	if not _btns.is_empty():
		_btns[0].grab_focus()


func _refresh_btn(pos: int) -> void:
	var item: Dictionary = scene["items"][order[pos]]
	var on: bool = picked.has(int(order[pos]))
	_btns[pos].text = "%d. %s" % [pos + 1, Loc.pick(item["text"])]
	UI.selected(_btns[pos], on)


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
		_status.add_theme_color_override("font_color", UI.INDIGO)
	return picked.has(i)


## Check the selection. Returns the grade dictionary, or {} when ignored (nothing selected, already checked).
func submit() -> Dictionary:
	if answered or finished or scene.is_empty():
		return {}
	if picked.is_empty():
		if _status:
			_status.text = Loc.t("an_need_pick")
			_status.add_theme_color_override("font_color", UI.RED)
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
	if int(r["points"]) > 0:
		Shell.bump(_score_lbl)
	var ok: bool = r["perfect"]
	var cols := _two_columns()
	var left: VBoxContainer = cols[0]
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", UI.S3)
	var sign := UI.mark("ok" if ok else "bad", 40.0)
	sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(sign)
	var verdict := UI.heading(Loc.t("an_perfect") if ok else Loc.t("an_not_perfect"), UI.T_H3, UI.GREEN if ok else UI.RED)
	verdict.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(verdict)
	left.add_child(line)
	left.add_child(UI.card(UI.label(Loc.t("an_summary") % [r["hits"], r["wrong"], r["missed"], r["points"]], UI.T_BODY, UI.INDIGO), "jade" if ok else ""))
	left.add_child(UI.label(Loc.pick(scene["desc"]), UI.T_CAPTION, UI.INK_SOFT))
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
		var tapped: bool = picked.has(i)
		var who := Loc.t("an_you") if tapped else Loc.t("an_you_not")
		var right := (bad and tapped) or (not bad and not tapped)
		var top := HFlowContainer.new()
		top.add_theme_constant_override("h_separation", UI.S3)
		top.add_child(UI.badge(Loc.t("an_tag_bad") if bad else Loc.t("an_tag_ok"), "red" if bad else "green"))
		top.add_child(UI.label("(%s)" % who, UI.T_CAPTION, UI.INK_SOFT if right else UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false))
		vb.add_child(top)
		vb.add_child(UI.heading(Loc.pick(item["text"]), UI.T_BODY, UI.INK))
		vb.add_child(UI.label(Loc.pick(item["why"]), UI.T_CAPTION, UI.INK))
		if Loc.bilingual:
			vb.add_child(UI.label(Loc.pick(item["why"], Loc.other()), UI.T_MICRO, UI.INK_SOFT))
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UI.S3)
		var m := UI.mark("ok" if right else "bad", 32.0)
		m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(m)
		row.add_child(vb)
		(cols[1] as VBoxContainer).add_child(UI.card(row, "gold" if bad else ""))
	var stop := mode == "streak" and not ok
	var last := idx >= scene_ids.size() - 1
	var txt := Loc.t("an_finish") if (last or stop) else Loc.t("an_next")
	_next_btn = UI.primary(UI.button_icon("next", txt, advance, Vector2(0, 68)))
	(cols[2] as VBoxContainer).add_child(_next_btn)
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
	var won := perfect_count * 2 >= maxi(1, idx + (0 if mode == "streak" else 1))
	Sfx.play("win" if won else "lose")
	var head := ""
	match mode:
		"streak": head = Loc.t("an_result_streak") % [streak, score]
		"era": head = Loc.t("an_result_era") % score
		_: head = Loc.t("an_result_random") % [perfect_count, scene_ids.size(), score]
	var spec := {"won": won, "head": head.get_slice(" · ", 0), "score": score, "score_fmt": Loc.t("an_score_n"), "new_best": new_best,
		"best": Loc.t("an_new_best") if new_best else "", "learn": [Loc.t("an_closing")],
		"buttons": [[Loc.t("an_home"), func(): _show_home(), "quiet"], [Loc.t("an_again"), func(): _restart(), "primary", "Again"]]}
	if mode == "random":
		spec["stars"] = perfect_count
		spec["stars_total"] = scene_ids.size()
	Shell.finish(_body, spec)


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
