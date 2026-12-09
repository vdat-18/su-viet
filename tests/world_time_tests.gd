extends SceneTree
## Headless tests for "The World at the Same Time" (src/core/world_time.gd, src/data/world_time.json, src/ui/world_time.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/world_time_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var WT: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _data: Node


func _initialize() -> void:
	await process_frame
	WT = load("res://src/core/world_time.gd")
	_save = root.get_node("Save")
	_data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_wt_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_events_valid, test_regions_covered, test_year_label, test_century,
		test_ui_keys, test_quiz_session, test_order_session, test_mastered_last,
		test_screen_timeline, test_screen_quiz, test_screen_order,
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


func _ep_ids() -> Array:
	var ids: Array = []
	for ep in _data.episodes:
		ids.append(str(ep["id"]))
	return ids


func test_counts() -> Array:
	var e: Array = []
	if WT.events().size() < 50:
		e.append("only %d Vietnamese events" % WT.events().size())
	if WT.world_events().size() < 90:
		e.append("only %d world events" % WT.world_events().size())
	return e


func test_events_valid() -> Array:
	var e: Array = []
	var ids := _ep_ids()
	var seen := {}
	var wseen := {}
	for ev in WT.events():
		e.append_array(WT.validate_event(ev, ids))
		if seen.has(ev["id"]):
			e.append("duplicate event id %s" % ev["id"])
		seen[ev["id"]] = true
		for w in ev["world"]:
			var key := "%s|%s" % [w["year"], w["vi"]]
			if wseen.has(w["id"]) and wseen[w["id"]] != key:
				e.append("world id %s used for two different events" % w["id"])
			wseen[w["id"]] = key
	return e


func test_regions_covered() -> Array:
	var e: Array = []
	var used := {}
	for w in WT.world_events():
		used[str(w["region"])] = int(used.get(str(w["region"]), 0)) + 1
	for r in WT.REGIONS:
		if int(used.get(r, 0)) < 5:
			e.append("region %s has only %d world events" % [r, int(used.get(r, 0))])
	# not Eurocentric: Europe must not be the majority
	if int(used.get("eu", 0)) * 2 > WT.world_events().size():
		e.append("more than half of the world events are European")
	return e


func test_year_label() -> Array:
	var e: Array = []
	if WT.year_label(-257, false, "vi") != "257 TCN":
		e.append("vi BCE: " + WT.year_label(-257, false, "vi"))
	if WT.year_label(-257, true, "vi") != "khoảng 257 TCN":
		e.append("vi approx BCE")
	if WT.year_label(938, false, "vi") != "938":
		e.append("vi CE")
	if WT.year_label(-500, true, "en") != "c. 500 BCE" or WT.year_label(1235, true, "en") != "c. 1235 CE":
		e.append("en labels")
	return e


func test_century() -> Array:
	var e: Array = []
	var cases := {-500: -5, -257: -3, -101: -2, -100: -1, -1: -1, 1: 1, 100: 1, 101: 2, 938: 10, 1000: 10, 1001: 11, 1975: 20, 2007: 21}
	for y in cases:
		if WT.century_of(int(y)) != int(cases[y]):
			e.append("century_of(%d) = %d, want %d" % [y, WT.century_of(int(y)), cases[y]])
	if WT.century_label(-3, "vi") != "Thế kỷ 3 TCN" or WT.century_label(11, "en") != "11th century CE" or WT.century_label(2, "en") != "2nd century CE":
		e.append("century_label")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/ui/world_time.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	for k in d:
		if not str(k).begins_with("wt_"):
			e.append("key without wt_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/world_time.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(wt_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for r in WT.REGIONS:
		if not d.has("wt_region_" + r):
			e.append("missing region name for %s" % r)
	if not d.has("wt_region_vn"):
		e.append("missing wt_region_vn")
	return e


func test_quiz_session() -> Array:
	var e: Array = []
	var a: Array = WT.quiz_session(5, 6)
	var b: Array = WT.quiz_session(5, 6)
	if a.size() != 6:
		e.append("size %d" % a.size())
	for i in a.size():
		if str(a[i]["ev"]["id"]) != str(b[i]["ev"]["id"]):
			e.append("same seed differs at %d" % i)
	for s in 30:
		for r in WT.quiz_session(s, 10):
			var oks := 0
			var texts := {}
			for o in r["options"]:
				texts[str(o["w"]["vi"])] = true
				if o["ok"]:
					oks += 1
					if not WT.near(r["ev"], o["w"]):
						e.append("right answer not contemporaneous for %s" % r["ev"]["id"])
				elif absi(int(o["w"]["year"]) - int(r["ev"]["year"])) < WT.MIN_QUIZ_GAP:
					e.append("distractor too close in time for %s" % r["ev"]["id"])
			if r["options"].size() != 3 or oks != 1 or texts.size() != 3:
				e.append("need 3 distinct options, 1 right (%s)" % r["ev"]["id"])
	return e


func test_order_session() -> Array:
	var e: Array = []
	var a: Array = WT.order_session(4, 8)
	var b: Array = WT.order_session(4, 8)
	if a.size() != 8:
		e.append("size %d" % a.size())
	for i in a.size():
		if str(a[i]["a"]["id"]) != str(b[i]["a"]["id"]):
			e.append("same seed differs at %d" % i)
	var cross := 0
	for s in 30:
		for r in WT.order_session(s, 8):
			if not WT.pair_ok(r["a"], r["b"]):
				e.append("pair too close to ask")
			var want := "a" if int(r["a"]["year"]) < int(r["b"]["year"]) else "b"
			if r["earlier"] != want:
				e.append("wrong earlier")
			if r["a"]["side"] != r["b"]["side"]:
				cross += 1
	if cross < 30 * 8 / 2:
		e.append("too few cross-lane rounds (%d)" % cross)
	return e


func test_mastered_last() -> Array:
	var e: Array = []
	var done := {}
	var all: Array = WT.events()
	for i in 10:
		done[str(all[i]["id"])] = true
	for s in 10:
		for r in WT.quiz_session(s, 6, done):
			if done.has(str(r["ev"]["id"])):
				e.append("mastered event shown while fresh ones remain")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/world_time.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_timeline() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "timeline"})
	var first: Dictionary = WT.events()[5]
	n.show_detail("vn", str(first["id"]))
	await process_frame
	var seen: Variant = _save.get_v("wt_seen", {})
	if not (seen is Dictionary) or not (seen as Dictionary).has(str(first["id"])):
		e.append("wt_seen not saved")
	var w: Dictionary = first["world"][0]
	n.show_detail("world", str(w["id"]))
	await process_frame
	if str(n.detail_id) != str(w["id"]):
		e.append("world detail not shown")
	n.show_timeline()
	await process_frame
	if str(n.detail_id) != "":
		e.append("timeline did not close the detail view")
	n.queue_free()
	await process_frame
	return e


func test_screen_quiz() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "quiz", "seed": 11, "n": 4})
	var runs0 := int(_save.get_v("wt_runs", 0))
	for i in 4:
		var r: Dictionary = n.rounds[i]
		var wrong := 0
		var good := 0
		for k in r["options"].size():
			if r["options"][k]["ok"]:
				good = k
			else:
				wrong = k
		if i == 0:
			if n.choose(wrong):
				e.append("wrong option accepted")
			if n.choose(good):
				e.append("second answer accepted")
		elif not n.choose(good):
			e.append("right option rejected")
		await process_frame
		await process_frame
		n.advance()
		await process_frame
	if not n.finished:
		e.append("session did not finish")
	if int(_save.get_v("wt_runs", 0)) != runs0 + 1:
		e.append("wt_runs not counted")
	var d: Variant = _save.get_v("wt_done", {})
	if not (d is Dictionary) or (d as Dictionary).size() != 3:
		e.append("wt_done should hold the 3 clean answers")
	n.queue_free()
	await process_frame
	return e


func test_screen_order() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "order", "seed": 3, "n": 3})
	for i in 3:
		var r: Dictionary = n.rounds[i]
		var good := 0 if str(r["earlier"]) == "a" else 1
		if not n.choose(good):
			e.append("right order rejected")
		await process_frame
		await process_frame
		n.advance()
		await process_frame
	if not n.finished:
		e.append("order session did not finish")
	if int(_save.get_v("wt_order_best", 0)) != 3:
		e.append("wt_order_best not saved")
	n.queue_free()
	await process_frame
	return e
