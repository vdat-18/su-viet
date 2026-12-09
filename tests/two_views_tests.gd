extends SceneTree
## Headless tests for "Hai goc nhin" (src/core/two_views.gd, src/data/two_views.json, src/ui/two_views.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/two_views_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var TV: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	TV = load("res://src/core/two_views.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_tv_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_topics_valid, test_primer_valid, test_ui_keys, test_no_emoji, test_gap_logic,
		test_session, test_steps, test_rank, test_screen_case, test_screen_primer, test_screen_home,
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
	var n: int = TV.topics().size()
	if n < 12 or n > 16:
		e.append("topics %d, want 12-16" % n)
	if TV.primer_cards().size() < 3:
		e.append("primer needs cards")
	if TV.primer_quiz().size() < 3:
		e.append("primer needs quiz")
	return e


func test_topics_valid() -> Array:
	var e: Array = []
	var seen := {}
	for t in TV.topics():
		e.append_array(TV.validate_topic(t))
		if seen.has(t["id"]):
			e.append("duplicate id %s" % t["id"])
		seen[t["id"]] = true
	return e


func test_primer_valid() -> Array:
	var e: Array = []
	for q in TV.primer_quiz():
		e.append_array(TV.validate_quiz(q))
	for c in TV.primer_cards():
		for k in ["title", "body"]:
			if str(c[k].get("vi", "")) == "" or str(c[k].get("en", "")) == "":
				e.append("primer card %s empty" % k)
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/ui/two_views.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	for k in d:
		if not str(k).begins_with("tv_"):
			e.append("key without tv_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/two_views.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(tv_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for i in 5:
		if not d.has("tv_rank_%d" % i):
			e.append("rank key %d missing" % i)
	for k in ["chronicle", "legend", "archaeology", "modern"]:
		if not d.has("tv_kind_" + k):
			e.append("kind key %s missing" % k)
	for k in ["true", "disputed", "legend"]:
		if not d.has("tv_label_" + k):
			e.append("label key %s missing" % k)
	for k in ["near", "later", "far"]:
		if not d.has("tv_gap_" + k):
			e.append("gap key %s missing" % k)
	# keys must not clash with the shared ui table
	var shared := FileAccess.get_file_as_string("res://src/data/ui.json")
	if shared.contains("\"tv_"):
		e.append("tv_ key also present in ui.json")
	return e


func test_no_emoji() -> Array:
	var e: Array = []
	for path in ["res://src/data/two_views.json", "res://src/data/ui/two_views.json"]:
		var s := FileAccess.get_file_as_string(path)
		for i in s.length():
			if s.unicode_at(i) >= 0x2190 and s.unicode_at(i) <= 0x2BFF or s.unicode_at(i) >= 0x1F000:
				e.append("symbol/emoji U+%X in %s" % [s.unicode_at(i), path])
				break
	return e


func test_gap_logic() -> Array:
	var e: Array = []
	var t: Dictionary = TV.topic("bd938_end")
	var a: Dictionary = t["accounts"][0]
	if int(TV.gap(t, a)) != 1084 - 938:
		e.append("gap wrong %d" % TV.gap(t, a))
	var und := {"year": 0}
	if TV.gap(t, und) != -1 or TV.metric(t, und) < 1000000:
		e.append("undated account must have no gap")
	if TV.gap_band(10) != "near" or TV.gap_band(200) != "later" or TV.gap_band(900) != "far" or TV.gap_band(-1) != "":
		e.append("gap bands wrong")
	# BC year arithmetic
	var ts: Dictionary = TV.topic("thucphan")
	if TV.gap(ts, ts["accounts"][0]) <= 0 or TV.gap(ts, ts["accounts"][0]) > 200:
		e.append("Shiji gap should be about 90 years")
	return e


func test_session() -> Array:
	var e: Array = []
	var a: Array = TV.session(5, 5)
	var b: Array = TV.session(5, 5)
	if a.size() != 5:
		e.append("session size %d" % a.size())
	var ids := {}
	for i in a.size():
		ids[str(a[i]["id"])] = true
		if str(a[i]["id"]) != str(b[i]["id"]):
			e.append("same seed differs")
	if ids.size() != a.size():
		e.append("duplicate case in a session")
	var done := {}
	var all: Array = TV.topics()
	for i in 8:
		done[str(all[i]["id"])] = 3
	for s in 10:
		for t in TV.session(s, 4, done):
			if int(done.get(str(t["id"]), 0)) >= 3:
				e.append("perfect case shown while others remain")
	return e


func test_steps() -> Array:
	var e: Array = []
	for t in TV.topics():
		for s in 5:
			var st: Array = TV.steps(t, s)
			if st.size() != 3:
				e.append("%s: %d steps" % [t["id"], st.size()])
				continue
			for k in 3:
				var oks := 0
				for o in st[k]["options"]:
					if o["ok"]:
						oks += 1
				if oks != 1:
					e.append("%s step %d has %d right answers" % [t["id"], k, oks])
			if st[0]["options"].size() != t["accounts"].size():
				e.append("%s: earliest options" % t["id"])
			if st[1]["options"].size() != 3 or st[2]["options"].size() != 3:
				e.append("%s: need 3 options" % t["id"])
		if TV.steps(t, 7) != TV.steps(t, 7):
			e.append("steps not deterministic")
	return e


func test_rank() -> Array:
	var e: Array = []
	if TV.rank_index({}) != 0:
		e.append("empty progress should be rank 0")
	var full := {}
	for t in TV.topics():
		full[str(t["id"])] = 3
	if TV.rank_index(full) != 4 or TV.points_total(full) != TV.points_max():
		e.append("full progress should be top rank")
	if TV.points_total({"nope": 3}) != 0:
		e.append("unknown ids must not count")
	if TV.points_total({TV.topics()[0]["id"]: 99}) != 3:
		e.append("points must be capped at 3")
	var last := -1
	var d := {}
	for i in TV.topics().size():
		d[str(TV.topics()[i]["id"])] = 3
		var r: int = TV.rank_index(d)
		if r < last:
			e.append("rank must not decrease")
		last = r
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/two_views.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_case() -> Array:
	var e: Array = []
	var n: Control = await _open({"case": "hbt_death", "seed": 3})
	var runs0 := int(_save.get_v("tv_runs", 0))
	# wrong answer on step 1, right on 2 and 3 -> 2 points
	var st: Array = n.steps
	var wrong := 0
	for k in st[0]["options"].size():
		if not st[0]["options"][k]["ok"]:
			wrong = k
	if n.choose(wrong):
		e.append("wrong option accepted")
	if n.choose(0):
		e.append("second answer accepted")
	n.advance()
	for step in [1, 2]:
		var good := 0
		for k in st[step]["options"].size():
			if st[step]["options"][k]["ok"]:
				good = k
		if not n.choose(good):
			e.append("right option rejected in step %d" % step)
		n.advance()
	if n.phase != "reveal":
		e.append("reveal not reached (%s)" % n.phase)
	if n.case_points != 2:
		e.append("points %d, want 2" % n.case_points)
	var d: Variant = _save.get_v("tv_done", {})
	if not (d is Dictionary) or int((d as Dictionary).get("hbt_death", -1)) != 2:
		e.append("tv_done not saved")
	await process_frame
	n.advance()
	if not n.finished:
		e.append("single case did not finish")
	if int(_save.get_v("tv_runs", 0)) != runs0 + 1:
		e.append("tv_runs not counted")
	n.queue_free()
	await process_frame
	# best score is kept: a worse replay must not lower it
	var n2: Control = await _open({"case": "hbt_death", "seed": 4})
	var st2: Array = n2.steps
	for step in 3:
		var bad := 0
		for k in st2[step]["options"].size():
			if not st2[step]["options"][k]["ok"]:
				bad = k
		n2.choose(bad)
		n2.advance()
	var d2: Variant = _save.get_v("tv_done", {})
	if int((d2 as Dictionary).get("hbt_death", -1)) != 2:
		e.append("best score lowered by a worse replay")
	n2.queue_free()
	await process_frame
	return e


func test_screen_primer() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "primer", "seed": 1})
	for i in TV.primer_cards().size():
		n.primer_next()
		await process_frame
	var total: int = TV.primer_quiz().size()
	for i in total:
		var opts: Array = n._pq_opts
		var good := 0
		for k in opts.size():
			if opts[k]["ok"]:
				good = k
		if not n.primer_choose(good):
			e.append("right primer option rejected")
		if n.primer_choose(good):
			e.append("second primer answer accepted")
		n.primer_advance()
		await process_frame
	if int(_save.get_v("tv_primer", 0)) != total:
		e.append("tv_primer not saved")
	n.queue_free()
	await process_frame
	return e


func test_screen_home() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	if n.mode != "":
		e.append("home expected")
	n.queue_free()
	await process_frame
	var n2: Control = await _open({"mode": "session", "seed": 9, "n": 3})
	if n2.cases.size() != 3:
		e.append("session size %d" % n2.cases.size())
	n2.queue_free()
	await process_frame
	return e
