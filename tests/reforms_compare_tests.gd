extends SceneTree
## Headless tests for "So sanh ba cuoc cai cach" (src/core/reforms_compare.gd, src/data/reforms_compare.json,
## src/ui/reforms_compare.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/reforms_compare_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var RC: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	RC = load("res://src/core/reforms_compare.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_reforms_compare_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_sources_and_languages, test_no_name_in_cells, test_events,
		test_views, test_quiz_options, test_quiz_deterministic, test_order_rounds, test_order_logic,
		test_badge, test_ui_keys, test_screen_table, test_screen_quiz, test_screen_order, test_screen_views,
		test_screen_home_progress,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _episode_ids() -> Array:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/index.json"))
	var out: Array = []
	if p is Array:
		for x in p:
			out.append(str(x["id"]) if x is Dictionary else str(x))
	return out


func _people_ids() -> Array:
	var out: Array = []
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/people.json"))
	if p is Dictionary:
		for x in p.get("people", []):
			out.append(str(x["id"]))
	return out


func test_counts() -> Array:
	var e: Array = []
	if RC.reformers().size() != 3:
		e.append("need three reformers")
	if RC.axis_count() != 7:
		e.append("need 7 axes, have %d" % RC.axis_count())
	if RC.cells().size() != 21:
		e.append("need 21 cells, have %d" % RC.cells().size())
	if RC.events().size() < 10:
		e.append("need at least 10 timeline events")
	return e


func test_data_valid() -> Array:
	var e: Array = []
	if _episode_ids().is_empty() or _people_ids().is_empty():
		e.append("episode or people list could not be read")
	e.append_array(RC.problems(_episode_ids(), _people_ids()))
	return e


func test_sources_and_languages() -> Array:
	var e: Array = []
	var labels := {}
	for c in RC.cells():
		var id := str(c["id"])
		var uniq := {}
		for s in c["sources"]:
			if str(s).strip_edges() == "":
				e.append(id + ": empty source")
			uniq[str(s)] = true
		if uniq.size() < 2:
			e.append(id + ": the sources must be two different ones")
		e.append_array(_vague_sources(id, c["sources"]))
		labels[str(c["label"])] = true
	for l in RC.LABELS:
		if not labels.has(l):
			e.append("no cell with label " + l)
	for ev in RC.events():
		var u := {}
		for s in ev["sources"]:
			u[str(s)] = true
		if u.size() < 2:
			e.append(str(ev["id"]) + ": event needs two different sources")
		e.append_array(_vague_sources(str(ev["id"]), ev["sources"]))
	for v in RC.all_views():
		var w := {}
		for s in v["src"]:
			w[str(s)] = true
		if w.size() < 2:
			e.append(str(v["id"]) + ": view needs two different sources")
		e.append_array(_vague_sources(str(v["id"]), v["src"]))
	return e


## A source that was only seen as a search snippet must not be cited.
func _vague_sources(id: String, srcs: Array) -> Array:
	var e: Array = []
	for s in srcs:
		var t := str(s).to_lower()
		if t.contains("kết quả tìm kiếm") or t.contains("search result") or t.contains("trích)"):
			e.append("%s: source is a search snippet: %s" % [id, s])
	return e


## A quiz statement must not name its reformer, otherwise the question answers itself.
func test_no_name_in_cells() -> Array:
	var e: Array = []
	for c in RC.cells():
		for lang in ["vi", "en"]:
			var t := str(c["text"][lang])
			for nm in RC.NAMES_FORBIDDEN:
				if t.contains(nm):
					e.append("%s: %s text names the reformer (%s)" % [c["id"], lang, nm])
	return e


func test_events() -> Array:
	var e: Array = []
	var by := {}
	for ev in RC.events():
		by[str(ev["who"])] = int(by.get(str(ev["who"]), 0)) + 1
		for lang in ["vi", "en"]:
			var t := str(ev[lang])
			if t.contains(str(ev["y"])):
				e.append("%s: text must not give its year away" % ev["id"])
	for r in RC.reformer_ids():
		if int(by.get(r, 0)) < 3:
			e.append("reformer %s needs at least 3 events" % r)
	return e


func test_views() -> Array:
	var e: Array = []
	for r in RC.reformer_ids():
		if RC.views(r).size() < 2:
			e.append("reformer %s needs at least 2 attributed views" % r)
	return e


func test_quiz_options() -> Array:
	var e: Array = []
	for seed in 400:
		var qs: Array = RC.make_quiz(seed, 8)
		if qs.size() != 8:
			e.append("seed %d: expected 8 questions" % seed)
			continue
		var answers := {}
		var counts := {}
		for q in qs:
			var opts: Array = q["options"]
			var uniq := {}
			for o in opts:
				uniq[str(o)] = true
				if RC.reformer(str(o)).is_empty():
					e.append("seed %d: unknown option %s" % [seed, o])
			if opts.size() != 3 or uniq.size() != 3:
				e.append("seed %d: options are not 3 distinct (%s)" % [seed, opts])
			var who := str(opts[int(q["answer"])])
			if who != str(RC.cell_by_id(str(q["id"]))["who"]):
				e.append("seed %d: answer index is wrong for %s" % [seed, q["id"]])
			answers[str(q["id"])] = true
			counts[who] = int(counts.get(who, 0)) + 1
		if answers.size() != 8:
			e.append("seed %d: questions repeat inside one round" % seed)
		for r in RC.reformer_ids():
			if int(counts.get(r, 0)) < 2:
				e.append("seed %d: answers should cover every reformer (%s)" % [seed, r])
		if e.size() > 12:
			break
	return e


func test_quiz_deterministic() -> Array:
	var e: Array = []
	if var_to_str(RC.make_quiz(7, 8)) != var_to_str(RC.make_quiz(7, 8)):
		e.append("the same seed must give the same quiz")
	var differs := false
	for s in range(1, 20):
		if var_to_str(RC.make_quiz(s, 8)) != var_to_str(RC.make_quiz(s + 1, 8)):
			differs = true
	if not differs:
		e.append("different seeds should give different quizzes")
	if var_to_str(RC.make_order(5, 5)) != var_to_str(RC.make_order(5, 5)):
		e.append("the same seed must give the same timeline round")
	return e


func test_order_rounds() -> Array:
	var e: Array = []
	for seed in 300:
		var m: Dictionary = RC.make_order(seed, 5)
		var ids: Array = m["ids"]
		var sol: Array = m["solution"]
		var u := {}
		var yrs := {}
		var who := {}
		for id in ids:
			u[str(id)] = true
			yrs[int(RC.event(str(id))["y"])] = true
			who[str(RC.event(str(id))["who"])] = true
		if ids.size() != 5 or u.size() != 5 or yrs.size() != 5:
			e.append("seed %d: need 5 distinct events with distinct years" % seed)
		if who.size() != 3:
			e.append("seed %d: events should come from all three reformers" % seed)
		var a := ids.duplicate()
		var b := sol.duplicate()
		a.sort()
		b.sort()
		if a != b:
			e.append("seed %d: solution must be the same events" % seed)
		if ids == sol:
			e.append("seed %d: the shown order must not be the solution" % seed)
		for i in range(1, sol.size()):
			if int(RC.event(str(sol[i - 1]))["y"]) >= int(RC.event(str(sol[i]))["y"]):
				e.append("seed %d: solution is not in year order" % seed)
		if e.size() > 10:
			break
	return e


func test_order_logic() -> Array:
	var e: Array = []
	var m: Dictionary = RC.make_order(3, 5)
	var rem: Array = (m["ids"] as Array).duplicate()
	var sol: Array = m["solution"]
	for i in sol.size():
		var wrong := ""
		for id in rem:
			if str(id) != str(sol[i]):
				wrong = str(id)
		if wrong != "" and RC.order_ok(wrong, rem):
			e.append("a later event must not be accepted first")
		if not RC.order_ok(str(sol[i]), rem):
			e.append("the earliest event must be accepted")
		rem.erase(sol[i])
	return e


func test_badge() -> Array:
	var e: Array = []
	if RC.badge_level(0, 7, 0, 12) != 0 or RC.badge_level(1, 7, 0, 12) != 1:
		e.append("badge 0 then 1")
	if RC.badge_level(7, 7, 5, 12) != 2 or RC.badge_level(7, 7, 12, 12) != 3:
		e.append("badge 2 with all axes, 3 with all views too")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/reforms_compare.json"))
	for k in d:
		if not str(k).begins_with("rf_"):
			e.append("key without rf_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/reforms_compare.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(rf_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["rf_btn", "rf_menu_title", "rf_blurb", "rf_badge_0", "rf_badge_1", "rf_badge_2", "rf_badge_3", "rf_label_true", "rf_label_disputed"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/reforms_compare.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_table() -> Array:
	var e: Array = []
	_save.set_v("rf_axes_seen", {})
	var n: Control = await _open({})
	for i in RC.axis_count():
		n.show_table(i)
		await process_frame
	if n.axes_seen() != RC.axis_count():
		e.append("opening every axis should mark all as seen, got %d" % n.axes_seen())
	n.show_table(99)   # out of range is clamped
	await process_frame
	n.show_home()
	await process_frame
	await _close(n)
	var m: Control = await _open({"mode": "table", "axis": 3})
	if int(m.get("_axis")) != 3:
		e.append("direct open with an axis")
	await _close(m)
	return e


func test_screen_quiz() -> Array:
	var e: Array = []
	_save.set_v("rf_quiz_best", 0)
	_save.set_v("rf_quiz_runs", 0)
	var n: Control = await _open({"seed": 3})
	n.start_quiz()
	for i in 8:
		var q: Dictionary = n._quiz[n._qi]
		n._answer(int(q["answer"]))
		n._next_question()
		await process_frame
	if n._qscore != 8:
		e.append("score %d (expected 8)" % n._qscore)
	if int(_save.get_v("rf_quiz_best", 0)) != 8 or int(_save.get_v("rf_quiz_runs", 0)) != 1:
		e.append("quiz result is not saved")
	n.start_quiz()
	var q0: Dictionary = n._quiz[0]
	n._answer((int(q0["answer"]) + 1) % 3)
	n._answer(int(q0["answer"]))
	if n._qscore != 0:
		e.append("a wrong answer scores nothing and cannot be corrected")
	await _close(n)
	return e


func test_screen_order() -> Array:
	var e: Array = []
	_save.set_v("rf_order_best", -1)
	var n: Control = await _open({"seed": 9})
	n.start_order()
	var sol: Array = n._round["solution"]
	var wrong := ""
	for id in n._remaining:
		if str(id) != str(sol[0]):
			wrong = str(id)
	n._pick_event(wrong)
	if n._mistakes != 1 or n._placed.size() != 0:
		e.append("a wrong pick counts as a mistake and places nothing")
	for id in sol:
		n._pick_event(str(id))
		await process_frame
	if n._placed.size() != sol.size():
		e.append("all events should be placed")
	if int(_save.get_v("rf_order_best", -1)) != 1:
		e.append("fewest mistakes should be saved as 1, got %s" % _save.get_v("rf_order_best", -1))
	await _close(n)
	return e


func test_screen_views() -> Array:
	var e: Array = []
	_save.set_v("rf_views_seen", {})
	var n: Control = await _open({})
	for r in RC.reformer_ids():
		n.show_views(r)
		await process_frame
	n.show_views("unknown")   # falls back
	await process_frame
	if n.views_seen() != RC.all_views().size():
		e.append("every view should be marked seen, got %d" % n.views_seen())
	await _close(n)
	return e


func test_screen_home_progress() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	_save.set_v("rf_axes_seen", {"ctx": true, "not_an_axis": true})
	if n.axes_seen() != 1:
		e.append("unknown ids in a save must not count")
	_save.set_v("rf_axes_seen", "garbage")
	_save.set_v("rf_views_seen", [1, 2])
	if n.axes_seen() != 0 or n.views_seen() != 0:
		e.append("a damaged save value must not crash")
	n.show_home()
	await process_frame
	await _close(n)
	return e
