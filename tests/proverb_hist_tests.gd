extends SceneTree
## Headless tests for "Cau noi, cau chuyen" (src/core/proverb_hist.gd, src/data/proverb_hist.json, src/ui/proverb_hist.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/proverb_hist_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var PH: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	PH = load("res://src/core/proverb_hist.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_proverb_hist_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_pairs_unique, test_attribution_required, test_sources_and_labels, test_problems_detects,
		test_session_rounds, test_round_alignment, test_match_and_stars, test_ui_keys,
		test_screen_home_card, test_screen_play,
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
	var n: int = PH.count()
	if n < 9 or n > 24:
		e.append("need 9-24 sayings, have %d" % n)
	if n % PH.ROUND_LEN == 1:
		pass
	return e


func test_pairs_unique() -> Array:
	var e: Array = []
	var ids := {}
	var sayings := {}
	var whos := {}
	for it in PH.items():
		var id := str(it["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		var s := str(it["saying"]["vi"])
		var w := str(it["who"]["vi"])
		if sayings.has(s):
			e.append("duplicate saying " + id)
		if whos.has(w):
			e.append("duplicate attribution " + id)
		sayings[s] = true
		whos[w] = true
	return e


func test_attribution_required() -> Array:
	var e: Array = []
	for it in PH.items():
		for k in ["who", "when", "saying", "context"]:
			var d: Variant = it.get(k, null)
			if not (d is Dictionary) or str(d.get("vi", "")).strip_edges() == "" or str(d.get("en", "")).strip_edges() == "":
				e.append("%s: %s missing vi/en" % [it["id"], k])
	return e


func test_sources_and_labels() -> Array:
	var e: Array = []
	var disputed := 0
	for it in PH.items():
		var src: Array = it.get("sources", [])
		if src.is_empty():
			e.append("%s has no source" % it["id"])
		elif src.size() < 2 and not bool(it.get("single_source", false)):
			e.append("%s: single source not flagged" % it["id"])
		if not PH.label_valid(str(it.get("label", ""))):
			e.append("%s bad label" % it["id"])
		if not PH.CONFIDENCE.has(str(it.get("confidence", ""))):
			e.append("%s bad confidence" % it["id"])
		if str(it["label"]) != "true":
			disputed += 1
			if not (it.get("note", null) is Dictionary):
				e.append("%s: non-verified entry without note" % it["id"])
	if disputed == 0:
		e.append("some entries should be labelled disputed / tradition / legend")
	if not str((PH.data().get("note", {}) as Dictionary).get("vi", "")).contains("Bản nháp, cần giáo viên kiểm tra"):
		e.append("draft note missing")
	e.append_array(PH.problems())
	return e


func test_problems_detects() -> Array:
	var e: Array = []
	var bad: Dictionary = (PH.items()[0] as Dictionary).duplicate(true)
	bad["sources"] = []
	bad["who"] = {"vi": "", "en": ""}
	var saved: Dictionary = PH._cache
	var saved_idx: Dictionary = PH._index
	PH._cache = {"items": [bad]}
	PH._index = {str(bad["id"]): 0}
	var p: Array = PH.problems()
	PH._cache = saved
	PH._index = saved_idx
	if p.size() < 2:
		e.append("problems() should report a missing source and attribution, got %s" % str(p))
	return e


func test_session_rounds() -> Array:
	var e: Array = []
	for seed in [1, 2, 3, 77]:
		var s: Array = PH.make_session(seed)
		var seen := {}
		for r in s:
			var sy: Array = r["sayings"]
			var wh: Array = r["whos"]
			if sy.size() < 2 or sy.size() > PH.ROUND_LEN + 1:
				e.append("round size %d" % sy.size())
			var a: Array = sy.duplicate()
			var b: Array = wh.duplicate()
			a.sort()
			b.sort()
			if a != b:
				e.append("whos must be the same ids as sayings")
			for id in sy:
				if seen.has(id):
					e.append("saying repeated in a session: %s" % id)
				seen[id] = true
		if seen.size() != PH.count():
			e.append("session should cover every saying once")
	if PH.make_session(5) != PH.make_session(5):
		e.append("same seed must give the same session")
	if PH.make_session(5) == PH.make_session(6):
		e.append("different seeds should differ")
	return e


func test_round_alignment() -> Array:
	var e: Array = []
	for seed in range(1, 30):
		for r in PH.make_session(seed):
			var same := 0
			for i in (r["sayings"] as Array).size():
				if r["sayings"][i] == r["whos"][i]:
					same += 1
			if same == (r["sayings"] as Array).size():
				e.append("seed %d: attributions in the same order as sayings" % seed)
	return e


func test_match_and_stars() -> Array:
	var e: Array = []
	var id: String = PH.ids()[0]
	var other: String = PH.ids()[1]
	if not PH.match_ok(id, id) or PH.match_ok(id, other) or PH.match_ok("", ""):
		e.append("match_ok wrong")
	if PH.match_ok("nope", "nope"):
		e.append("unknown ids never match")
	if PH.stars(0) != 3 or PH.stars(1) != 2 or PH.stars(2) != 2 or PH.stars(3) != 1:
		e.append("stars wrong")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/proverb_hist.json"))
	for k in d:
		if not str(k).begins_with("prh_"):
			e.append("key without prh_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/proverb_hist.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(prh_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["prh_btn", "prh_title", "prh_label_true", "prh_label_disputed", "prh_label_tradition", "prh_label_legend", "prh_conf_high", "prh_conf_medium", "prh_conf_low"]:
		if not d.has(k):
			e.append("missing " + k)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/proverb_hist.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_home_card() -> Array:
	var e: Array = []
	_save.set_v("prh_read", {})
	var n: Control = await _open({})
	for id in PH.ids():
		n.show_card(str(id), "")
		await process_frame
	if n.read_count() != PH.count():
		e.append("opening every card should mark all read, got %d" % n.read_count())
	_save.set_v("prh_read", {"nam_quoc": true, "not_a_saying": true})
	if n.read_count() != 1:
		e.append("unknown ids in a save must not count")
	_save.set_v("prh_read", "garbage")
	if n.read_count() != 0:
		e.append("a damaged save value must not crash")
	n.show_home()
	await process_frame
	await _close(n)
	var m: Control = await _open({"id": "thu_do"})
	await _close(m)
	return e


func test_screen_play() -> Array:
	var e: Array = []
	_save.set_v("prh_read", {})
	_save.set_v("prh_perfect", 0)
	var n: Control = await _open({"seed": 9, "mode": "play"})
	var rounds: int = n._session.size()
	var wrong_total := 0
	for ri in rounds:
		var r: Dictionary = n._session[n._ri]
		var sy: Array = r["sayings"]
		if ri == 0:
			# one wrong attempt in the first round
			n.pick_saying(str(sy[0]))
			n.pick_who(str(sy[1]))
			if n._wrong != 1 or n._matched.size() != 0:
				e.append("a wrong pair counts as a mistake and matches nothing")
			wrong_total = 1
		for id in sy:
			n.pick_saying(str(id))
			n.pick_who(str(id))
			await process_frame
		n._after_round()
		await process_frame
	if n._total_wrong != wrong_total:
		e.append("total wrong should be %d, got %d" % [wrong_total, n._total_wrong])
	if n.read_count() != PH.count():
		e.append("finishing all rounds marks every saying read, got %d" % n.read_count())
	if int(_save.get_v("prh_perfect", 0)) != rounds - 1:
		e.append("perfect rounds should be %d, got %s" % [rounds - 1, _save.get_v("prh_perfect", 0)])
	if int(_save.get_v("prh_runs", 0)) != 1:
		e.append("one finished run should be saved")
	await _close(n)
	return e
