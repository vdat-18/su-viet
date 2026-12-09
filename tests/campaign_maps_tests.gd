extends SceneTree
## Headless tests for "Chien dich tren ban do" (src/core/campaign_maps.gd, src/data/campaign_maps.json, src/ui/campaign_maps.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/campaign_maps_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var CM: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	CM = load("res://src/core/campaign_maps.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_cm_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_valid, test_ui_keys, test_coverage, test_states, test_frame, test_quiz,
		test_screen_view, test_screen_quiz,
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


func test_counts() -> Array:
	var e: Array = []
	if CM.campaigns().size() < 8 or CM.campaigns().size() > 10:
		e.append("expected 8-10 campaigns, has %d" % CM.campaigns().size())
	return e


func test_valid() -> Array:
	var e: Array = []
	var seen := {}
	for c in CM.campaigns():
		e.append_array(CM.validate(c))
		if seen.has(c["id"]):
			e.append("duplicate id %s" % c["id"])
		seen[c["id"]] = true
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/campaign_maps.json"))
	for k in d:
		if not str(k).begins_with("cm_"):
			e.append("key without cm_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/campaign_maps.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(cm_[a-z_]+)\"")
	for m in rx.search_all(src):
		if not d.has(m.get_string(1)):
			e.append("screen uses missing key %s" % m.get_string(1))
	if not d.has("cm_title") or not d.has("cm_schematic"):
		e.append("cm_title / cm_schematic missing")
	return e


func test_coverage() -> Array:
	var e: Array = []
	for id in ["bachdang938", "nhunguyet1077", "bachdang1288", "lamson1427", "rachgam1785", "dongda1789", "dienbienphu1954", "hcm1975"]:
		if CM.get_campaign(id).is_empty():
			e.append("missing campaign %s" % id)
	return e


func test_states() -> Array:
	var e: Array = []
	for c in CM.campaigns():
		var n: int = c["steps"].size()
		var s0: Dictionary = CM.states(c, -1)
		for id in s0:
			if s0[id]["vis"]:
				e.append("%s: unit %s visible before step 0" % [c["id"], id])
		var last: Dictionary = CM.states(c, n - 1)
		var any := false
		for id in last:
			if last[id]["vis"]:
				any = true
		if not any and c["id"] != "dienbienphu1954":
			e.append("%s: no unit visible at the end" % c["id"])
		if CM.states(c, n + 5) != last:
			e.append("%s: step past the end should equal the last" % c["id"])
		if c["steps"][0].get("show", []).is_empty():
			e.append("%s: first step shows nothing" % c["id"])
	return e


func test_frame() -> Array:
	var e: Array = []
	var c: Dictionary = CM.get_campaign("bachdang938")
	var f0: Dictionary = CM.frame(c, 0, 0.0)
	var f1: Dictionary = CM.frame(c, 0, 1.0)
	if f0["han"]["vis"]:
		e.append("han fleet visible at t=0 of its own show step")
	if not f1["han"]["vis"]:
		e.append("han fleet not visible at t=1")
	var mid: Dictionary = CM.frame(c, 0, 0.5)
	var a: Vector2 = mid["han"]["from"]
	var b: Vector2 = mid["han"]["to"]
	var p: Vector2 = mid["han"]["pos"]
	if absf(p.distance_to(a) + p.distance_to(b) - a.distance_to(b)) > 0.01:
		e.append("mid position not between from and to")
	if not (CM.frame(c, 4, 1.0)["han"]["vis"] == false):
		e.append("han fleet still visible after being hidden")
	return e


func test_quiz() -> Array:
	var e: Array = []
	for c in CM.campaigns():
		var a: Array = CM.quiz(c, 7)
		var b: Array = CM.quiz(c, 7)
		if a.size() != 3:
			e.append("%s: quiz size %d" % [c["id"], a.size()])
		for i in a.size():
			var oks := 0
			for o in a[i]["options"]:
				if o["ok"]:
					oks += 1
			if oks != 1 or a[i]["options"].size() != 3:
				e.append("%s: question %d needs 3 options, 1 right" % [c["id"], i])
			if str(a[i]["options"][0]["text"]["vi"]) != str(b[i]["options"][0]["text"]["vi"]):
				e.append("%s: same seed gives a different order" % c["id"])
			var right := ""
			for o in a[i]["options"]:
				if o["ok"]:
					right = str(o["text"]["vi"])
			if right != str(c["quiz"][i]["opts"][int(c["quiz"][i]["ans"])]["vi"]):
				e.append("%s: shuffled right answer differs from data" % c["id"])
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/campaign_maps.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_view() -> Array:
	var e: Array = []
	var n: Control = await _open({"id": "bachdang938", "seed": 3})
	if n.mode != "view":
		e.append("did not open the viewer")
		return e
	var total: int = n.steps_count()
	if n.step != 0 or n.t > 0.3:
		e.append("viewer should start at step 0, t 0")
	n.tick(10.0)
	if n.t < 1.0:
		e.append("animation did not finish")
	n.prev_step()
	if n.step != 0:
		e.append("prev at step 0 moved")
	n.next_step()
	if n.step != 1 or n.t > 0.01:
		e.append("next did not go to step 1 with a fresh animation")
	# autoplay from the start reaches the last step and stops
	n.step = 0
	n.t = 1.0
	n.toggle_play()
	if not n.playing:
		e.append("play did not start")
	for i in 400:
		n.tick(0.1)
	if n.step != total - 1 or n.playing:
		e.append("autoplay should stop at the last step (step %d, playing %s)" % [n.step, n.playing])
	var seen: Variant = _save.get_v("cm_seen", {})
	if not (seen is Dictionary) or not (seen as Dictionary).has("bachdang938"):
		e.append("cm_seen not saved")
	n.toggle_play()  # at the end: replays from step 0
	if n.step != 0 or not n.playing:
		e.append("play at the end should restart")
	n.toggle_play()
	var s0: float = n.speed()
	n.cycle_speed()
	if n.speed() == s0:
		e.append("speed did not change")
	n.queue_free()
	await process_frame
	return e


func test_screen_quiz() -> Array:
	var e: Array = []
	var n: Control = await _open({"id": "hcm1975", "seed": 5})
	var runs0 := int(_save.get_v("cm_runs", 0))
	n.start_quiz()
	if n.mode != "quiz":
		e.append("quiz did not start")
		return e
	for i in 3:
		var q: Dictionary = n.quiz_qs[i]
		var good := 0
		for k in q["options"].size():
			if q["options"][k]["ok"]:
				good = k
		if not n.answer(good):
			e.append("right option rejected")
		if n.answer(good):
			e.append("second answer accepted")
		n.advance()
		await process_frame
	if not n.finished or n.score != 3:
		e.append("quiz should finish with 3/3")
	if int(_save.get_v("cm_runs", 0)) != runs0 + 1:
		e.append("cm_runs not counted")
	var d: Variant = _save.get_v("cm_done", {})
	if not (d is Dictionary) or not (d as Dictionary).has("hcm1975"):
		e.append("cm_done not saved after a perfect quiz")
	# a wrong answer must not mark another campaign done
	n.open("dongda1789")
	n.start_quiz()
	for i in 3:
		var q: Dictionary = n.quiz_qs[i]
		var bad := 0
		for k in q["options"].size():
			if not q["options"][k]["ok"]:
				bad = k
		if n.answer(bad):
			e.append("wrong option accepted")
		n.advance()
		await process_frame
	var d2: Variant = _save.get_v("cm_done", {})
	if d2 is Dictionary and (d2 as Dictionary).has("dongda1789"):
		e.append("wrong answers marked the campaign done")
	n.queue_free()
	await process_frame
	return e
