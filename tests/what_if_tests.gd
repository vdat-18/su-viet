extends SceneTree
## Headless tests for the "What if..." explorer (src/core/what_if.gd, src/data/what_if.json, src/ui/what_if.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/what_if_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var WI: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	WI = load("res://src/core/what_if.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_what_if_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_sources_and_languages, test_hypothesis_wording,
		test_quiz_options, test_quiz_only_real, test_quiz_deterministic, test_badge,
		test_ui_keys, test_screen_points, test_screen_quiz, test_screen_progress,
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
	return p if p is Array else []


func _people_ids() -> Array:
	var out: Array = []
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/people.json"))
	if p is Dictionary:
		for x in p.get("people", []):
			out.append(str(x["id"]))
	return out


func test_counts() -> Array:
	var e: Array = []
	var n: int = WI.count()
	if n < 12 or n > 16:
		e.append("need 12-16 turning points, have %d" % n)
	for er in WI.eras():
		if WI.era_points(str(er["id"])).is_empty():
			e.append("empty era " + str(er["id"]))
	return e


func test_data_valid() -> Array:
	var e: Array = []
	if _episode_ids().is_empty() or _people_ids().is_empty():
		e.append("episode or people list could not be read")
	e.append_array(WI.problems(_episode_ids(), _people_ids()))
	var titles := {}
	for p in WI.points():
		var t := str(p["title"]["vi"])
		if titles.has(t):
			e.append("duplicate title " + t)
		titles[t] = true
	return e


func test_sources_and_languages() -> Array:
	var e: Array = []
	for p in WI.points():
		var id := str(p["id"])
		var uniq := {}
		for s in p["sources"]:
			if str(s).strip_edges() == "":
				e.append(id + ": empty source")
			uniq[str(s)] = true
		if uniq.size() < 2:
			e.append(id + ": the sources must be different (two at least)")
		if str(p["label"]) != "true" and str(p["historian"]["vi"]).length() < 40:
			e.append(id + ": a debated entry needs a real historian note")
	return e


## Branches must read as possibilities: Vietnamese starts with "Co the", English with "Possibly"/"Perhaps".
func test_hypothesis_wording() -> Array:
	var e: Array = []
	for p in WI.points():
		for b in p["branches"]:
			var vi := str(b["text"]["vi"])
			var en := str(b["text"]["en"])
			if not vi.begins_with("Có thể"):
				e.append("%s/%s: vi branch must start with 'Có thể'" % [p["id"], b["id"]])
			if not (en.begins_with("Possibly") or en.begins_with("Perhaps")):
				e.append("%s/%s: en branch must start with 'Possibly'" % [p["id"], b["id"]])
		var h := str(p["historian"]["en"]).to_lower()
		if not (h.contains("conjecture") or h.contains("cannot") or h.contains("nobody") or h.contains("not be known") or h.contains("no record") or h.contains("no document")):
			e.append("%s: the historian note should say counterfactuals cannot be proven" % p["id"])
	return e


func test_quiz_options() -> Array:
	var e: Array = []
	for seed in 300:
		for id in WI.ids():
			var q: Dictionary = WI.make_question(id, seed)
			var opts: Array = q["options"]
			var texts := {}
			for o in opts:
				var t: Dictionary = WI.option_text(str(o))
				if t.is_empty():
					e.append("seed %d %s: unknown option %s" % [seed, id, o])
					continue
				texts[str(t["vi"])] = true
			if opts.size() != 4 or texts.size() != 4:
				e.append("seed %d %s: options are not 4 distinct" % [seed, id])
			if str(opts[int(q["answer"])]) != id + ":real":
				e.append("seed %d %s: answer index is wrong" % [seed, id])
		if e.size() > 10:
			break
	return e


## Only the real event may be the answer, and no other point's "wrong" text may appear as a distractor.
func test_quiz_only_real() -> Array:
	var e: Array = []
	for seed in 100:
		for id in WI.ids():
			var q: Dictionary = WI.make_question(id, seed)
			for o in q["options"]:
				var s := str(o)
				if s.ends_with(":wrong") and s != id + ":wrong":
					e.append("%s: foreign false option %s" % [id, s])
				if s.ends_with(":real") and s != id + ":real" and s.get_slice(":", 0) == id:
					e.append("%s: duplicated answer" % id)
	for p in WI.points():
		if str(p["short"]["vi"]) == str(p["wrong"]["vi"]):
			e.append("%s: real and false summaries are identical" % p["id"])
	return e


func test_quiz_deterministic() -> Array:
	var e: Array = []
	if var_to_str(WI.make_quiz(7, 6)) != var_to_str(WI.make_quiz(7, 6)):
		e.append("the same seed must give the same quiz")
	var differs := false
	for s in range(1, 20):
		if var_to_str(WI.make_quiz(s, 6)) != var_to_str(WI.make_quiz(s + 1, 6)):
			differs = true
	if not differs:
		e.append("different seeds should give different quizzes")
	for s in 50:
		var seen := {}
		for q in WI.make_quiz(s, 6):
			seen[str(q["id"])] = true
		if seen.size() != 6:
			e.append("seed %d: questions should cover 6 different points" % s)
			break
	return e


func test_badge() -> Array:
	var e: Array = []
	var n: int = WI.count()
	if WI.badge_level(0, n) != 0 or WI.badge_level(3, n) != 0:
		e.append("no badge before 4 points")
	if WI.badge_level(4, n) != 1:
		e.append("level 1 at 4 points")
	if WI.badge_level((n + 1) / 2, n) != 2:
		e.append("level 2 at half")
	if WI.badge_level(n, n) != 3 or WI.badge_level(n - 1, n) != 2:
		e.append("level 3 only when all are read")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/what_if.json"))
	for k in d:
		if not str(k).begins_with("wi_"):
			e.append("key without wi_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/what_if.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(wi_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["wi_badge_0", "wi_badge_1", "wi_badge_2", "wi_badge_3", "wi_label_true", "wi_label_disputed", "wi_label_tradition", "wi_label_legend", "wi_btn", "wi_hyp_tag", "wi_hist_h", "wi_note"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	if not str(d["wi_note"]["vi"]).begins_with("Bản nháp, cần giáo viên kiểm tra"):
		e.append("screen note must start with the draft notice")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/what_if.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_points() -> Array:
	var e: Array = []
	_save.set_v("wi_seen", {})
	var n: Control = await _open({})
	for p in WI.points():
		n.show_point(str(p["id"]))
		await process_frame
		for b in p["branches"]:
			n._toggle(str(b["id"]))
			await process_frame
		if (n._open as Dictionary).size() != (p["branches"] as Array).size():
			e.append("%s: every branch should open" % p["id"])
	if n.seen_count() != WI.count():
		e.append("opening every point should mark all as read, got %d" % n.seen_count())
	n._toggle("a")
	n.show_home()
	await process_frame
	await _close(n)
	var m: Control = await _open({"id": "bach_dang_938"})
	if int(m.seen_count()) != WI.count():
		e.append("seen count survives a new screen")
	await _close(m)
	return e


func test_screen_quiz() -> Array:
	var e: Array = []
	_save.set_v("wi_quiz_best", 0)
	_save.set_v("wi_quiz_runs", 0)
	_save.set_v("wi_ok", {})
	var n: Control = await _open({"seed": 3})
	n.start_quiz()
	for i in 6:
		var q: Dictionary = n._quiz[n._qi]
		n._answer(int(q["answer"]))
		n._next_question()
		await process_frame
	if n._qscore != 6:
		e.append("score %d (expected 6)" % n._qscore)
	if int(_save.get_v("wi_quiz_best", 0)) != 6 or int(_save.get_v("wi_quiz_runs", 0)) != 1:
		e.append("quiz result is not saved")
	if n.ok_count() != 6:
		e.append("right answers should be remembered per point")
	# a wrong answer scores nothing and locks the question
	n.start_quiz()
	var q0: Dictionary = n._quiz[0]
	n._answer((int(q0["answer"]) + 1) % 4)
	n._answer(int(q0["answer"]))
	if n._qscore != 0:
		e.append("a wrong answer gives no points and cannot be corrected")
	# single-point quiz does not touch the mixed best score
	n.start_quiz("ly_1010")
	if n._quiz.size() != 1:
		e.append("single quiz has one question")
	n._answer(int(n._quiz[0]["answer"]))
	n._next_question()
	await process_frame
	if int(_save.get_v("wi_quiz_runs", 0)) != 1:
		e.append("single quiz must not count as a full run")
	await _close(n)
	return e


func test_screen_progress() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	_save.set_v("wi_seen", {"ly_1010": true, "not_a_point": true})
	if n.seen_count() != 1:
		e.append("unknown ids in a save must not count")
	_save.set_v("wi_seen", "garbage")
	if n.seen_count() != 0:
		e.append("a damaged save value must not crash")
	n.show_home()
	await process_frame
	await _close(n)
	return e
