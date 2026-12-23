extends SceneTree
## Headless tests for "Dau chan tren ban do" (src/core/map_trail.gd, src/data/map_trail.json, src/ui/map_trail.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/map_trail_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var MT: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	MT = load("res://src/core/map_trail.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_map_trail_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data_valid, test_routes_shape, test_stops_reference_places, test_order_validation,
		test_questions_all_reachable, test_question_options, test_question_deterministic,
		test_disputed_labels, test_scoring, test_badge, test_distance, test_ui_keys,
		test_screen_flow, test_screen_two_wrong, test_screen_home_and_save,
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


func test_data_valid() -> Array:
	return MT.validate()


func test_routes_shape() -> Array:
	var e: Array = []
	if MT.count() < 3:
		e.append("need at least 3 routes, have %d" % MT.count())
	for rid in MT.route_ids():
		if MT.stops(rid).size() < MT.MIN_STOPS:
			e.append("%s too short" % rid)
		if MT.questions(rid) != MT.stops(rid).size() - 1:
			e.append("%s question count" % rid)
	if not MT.find("nope").is_empty():
		e.append("unknown route should be empty")
	return e


func test_stops_reference_places() -> Array:
	var e: Array = []
	for rid in MT.route_ids():
		for id in MT.stop_ids(rid):
			var p: Dictionary = MT.place(id)
			if p.is_empty():
				e.append("%s: place %s missing" % [rid, id])
			elif float(p["lat"]) < 7.0 or float(p["lat"]) > 24.0 or float(p["lon"]) < 101.0 or float(p["lon"]) > 117.0:
				e.append("%s: %s outside Vietnam sketch" % [rid, id])
	return e


func test_order_validation() -> Array:
	var e: Array = []
	var rid := "quangtrung1789"
	var ids: Array = MT.stop_ids(rid)
	if not MT.validate_order(rid, ids):
		e.append("full route in order must be valid")
	if not MT.validate_order(rid, ids.slice(0, 2)):
		e.append("a prefix must be valid")
	var swapped := ids.duplicate()
	var t: Variant = swapped[1]
	swapped[1] = swapped[2]
	swapped[2] = t
	if MT.validate_order(rid, swapped):
		e.append("swapped stops must be invalid")
	if MT.validate_order(rid, ids.slice(1)):
		e.append("a route not starting at the start must be invalid")
	if MT.validate_order(rid, []):
		e.append("empty is not a route")
	if MT.validate_order(rid, ids + ["x"]):
		e.append("too long must be invalid")
	if MT.next_step(rid, 1) != 1 or MT.next_step(rid, ids.size()) != -1:
		e.append("next_step")
	return e


func test_questions_all_reachable() -> Array:
	var e: Array = []
	for rid in MT.route_ids():
		var n: int = MT.stops(rid).size()
		for st in range(1, n):
			for sd in 40:
				var q: Dictionary = MT.make_question(rid, st, sd)
				if q.is_empty():
					e.append("%s step %d seed %d: unreachable" % [rid, st, sd])
					break
				if str(q["options"][q["answer_index"]]["id"]) != str(MT.stop_ids(rid)[st]):
					e.append("%s step %d: answer_index wrong" % [rid, st])
					break
		if not MT.make_question(rid, 0, 1).is_empty() or not MT.make_question(rid, n, 1).is_empty():
			e.append("%s: out-of-range step should give {}" % rid)
	return e


func test_question_options() -> Array:
	var e: Array = []
	for rid in MT.route_ids():
		var ids: Array = MT.stop_ids(rid)
		for st in range(1, ids.size()):
			for sd in 30:
				var q: Dictionary = MT.make_question(rid, st, sd)
				var opts: Array = q["options"]
				if opts.size() != MT.OPTIONS:
					e.append("%s/%d: %d options" % [rid, st, opts.size()])
					continue
				var seen := {}
				var names := {}
				for o in opts:
					if seen.has(o["id"]):
						e.append("%s/%d/%d: duplicate option" % [rid, st, sd])
					seen[o["id"]] = true
					names[str(o["name"]["vi"])] = true
					# a visited stop must not come back as a distractor
					var at: int = ids.find(o["id"])
					if o["id"] != ids[st] and at >= 0 and at < st:
						e.append("%s/%d: visited stop %s used as distractor" % [rid, st, o["id"]])
					if o["id"] != ids[st] and MT.place_km(str(o["id"]), str(ids[st])) < MT.MIN_GAP_KM:
						e.append("%s/%d: distractor %s too close to the answer" % [rid, st, o["id"]])
				if names.size() != MT.OPTIONS:
					e.append("%s/%d/%d: two options share a name" % [rid, st, sd])
				if not MT.is_correct(q, str(ids[st])) or MT.is_correct(q, "no_such_place"):
					e.append("is_correct")
	return e


func test_question_deterministic() -> Array:
	var e: Array = []
	var a: Dictionary = MT.make_question("lamson1427", 2, 7)
	var b: Dictionary = MT.make_question("lamson1427", 2, 7)
	if JSON.stringify(a) != JSON.stringify(b):
		e.append("same seed must give the same question")
	var orders := {}
	for sd in 30:
		orders[int(MT.make_question("lamson1427", 2, sd)["answer_index"])] = true
	if orders.size() < 2:
		e.append("answer position never changes")
	return e


func test_disputed_labels() -> Array:
	var e: Array = []
	var any_disputed := false
	for r in MT.routes():
		if str(r["label"]) == "disputed":
			any_disputed = true
		for s in r["stops"]:
			if bool(s.get("disputed", false)) and str(s.get("note", {}).get("vi", "")) == "":
				e.append("%s/%s: disputed without note" % [r["id"], s["place"]])
	if not any_disputed:
		e.append("expected at least one route labelled disputed")
	return e


func test_scoring() -> Array:
	var e: Array = []
	if MT.points_for(0) != 10 or MT.points_for(1) != 5 or MT.points_for(2) != 0 or MT.points_for(5) != 0:
		e.append("points_for")
	if MT.total_points([0, 1, 2, 0]) != 25:
		e.append("total_points")
	if MT.max_points("quangtrung1789") != 40:
		e.append("max_points %d" % MT.max_points("quangtrung1789"))
	if MT.stars(40, 40) != 3 or MT.stars(36, 40) != 3 or MT.stars(35, 40) != 2 or MT.stars(24, 40) != 2 or MT.stars(23, 40) != 1 or MT.stars(0, 40) != 1:
		e.append("stars thresholds")
	if MT.stars(5, 0) != 0:
		e.append("stars with no questions")
	return e


func test_badge() -> Array:
	var e: Array = []
	var best := {}
	if MT.badge_level(best) != 0:
		e.append("none -> 0")
	best["lamson1427"] = 1
	if MT.badge_level(best) != 1:
		e.append("one -> 1")
	for rid in MT.route_ids():
		best[rid] = 2
	if MT.badge_level(best) != 2:
		e.append("all done -> 2")
	for rid in MT.route_ids():
		best[rid] = 3
	if MT.badge_level(best) != 3:
		e.append("all 3 stars -> 3")
	return e


func test_distance() -> Array:
	var e: Array = []
	var d: float = MT.place_km("thang_long", "sai_gon")
	if d < 1100.0 or d > 1200.0:
		e.append("Hanoi - Saigon should be about 1150 km, got %f" % d)
	if MT.place_km("hue", "hue") != 0.0:
		e.append("same place is 0")
	if MT.place_km("hue", "zzz") >= 0.0:
		e.append("unknown place gives -1")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/map_trail.json"))
	for k in d:
		if not str(k).begins_with("mtr_"):
			e.append("key without mtr_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/map_trail.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(mtr_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	var rx2 := RegEx.new()
	rx2.compile("\"(mtr_[a-z_0-9]+)\"")
	for m in rx2.search_all(src):
		var key2: String = m.get_string(1)
		if not key2.ends_with("_") and not ["mtr_best", "mtr_runs"].has(key2) and not d.has(key2):
			e.append("screen names missing key %s" % key2)
	for k in ["mtr_btn", "mtr_title", "mtr_badge_0", "mtr_badge_3", "mtr_label_true", "mtr_label_disputed", "mtr_right_1", "mtr_wrong_2"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/map_trail.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("mtr_best", {})
	_save.set_v("mtr_runs", 0)
	for rid in MT.route_ids():
		var n: Control = await _open({"route": rid, "seed": 4})
		await process_frame
		var total: int = MT.stops(rid).size()
		if int(n.revealed) != 1:
			e.append("%s: should start with 1 stop shown" % rid)
		for st in range(1, total):
			var q: Dictionary = n.q
			if q.is_empty():
				e.append("%s: no question at step %d" % [rid, st])
				break
			if not n.pick(int(q["answer_index"])):
				e.append("%s: right option rejected at step %d" % [rid, st])
			if not bool(n.answered):
				e.append("%s: should be answered" % rid)
			# a second tap after the answer does nothing
			if n.pick(0) or int(n.revealed) != st + 1:
				e.append("%s: tap after answer must be ignored" % rid)
			n.next_stop()
			await process_frame
		if not bool(n.finished):
			e.append("%s: should be finished after last stop" % rid)
		if n.points() != MT.max_points(rid):
			e.append("%s: perfect run should give max points, got %d" % [rid, n.points()])
		if n.best_stars(rid) != 3:
			e.append("%s: perfect run should save 3 stars" % rid)
		await _close(n)
	if int(_save.get_v("mtr_runs", 0)) != MT.count():
		e.append("runs counter should be %d" % MT.count())
	return e


func test_screen_two_wrong() -> Array:
	var e: Array = []
	_save.set_v("mtr_best", {})
	var n: Control = await _open({"route": "bachdang1288", "seed": 9})
	var q: Dictionary = n.q
	var ai: int = q["answer_index"]
	var wrongs: Array = []
	for i in 3:
		if i != ai:
			wrongs.append(i)
	if n.pick(wrongs[0]):
		e.append("a wrong option must return false")
	if bool(n.answered):
		e.append("one wrong tap must not end the question")
	if n.pick(wrongs[0]):
		e.append("an already-wrong option stays disabled")
	await process_frame
	n.pick(wrongs[1])
	if not bool(n.answered) or int(n.revealed) != 2:
		e.append("two wrong taps reveal the answer")
	if n.points() != 0:
		e.append("revealed answer scores 0, got %d" % n.points())
	n.next_stop()
	await process_frame
	# one wrong then right = 5 points
	var q2: Dictionary = n.q
	var ai2: int = q2["answer_index"]
	var w2 := 0 if ai2 != 0 else 1
	n.pick(w2)
	n.pick(ai2)
	if n.points() != 5:
		e.append("wrong then right = 5 points, got %d" % n.points())
	n.next_stop()
	await process_frame
	if not bool(n.finished):
		e.append("3-stop route finishes after 2 questions")
	if n.best_stars("bachdang1288") != 1:
		e.append("5 of 20 points should be 1 star")
	await _close(n)
	return e


func test_screen_home_and_save() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	n.show_home()
	await process_frame
	if n.done_count() != 1:
		e.append("progress (1 trail, set by the previous test) should survive a new screen, got %d" % n.done_count())
	if n.start_route("nope"):
		e.append("unknown route must be refused")
	n.start_route("hcm1975", 2)
	await process_frame
	n.show_home()
	await process_frame
	await _close(n)
	return e
