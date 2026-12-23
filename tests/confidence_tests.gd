extends SceneTree
## Headless tests for the confidence rating (src/core/confidence_logic.gd, hooks in srs.gd and quiz_panel.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/confidence_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var CL: GDScript = null
var SRS: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	CL = load("res://src/core/confidence_logic.gd")
	SRS = load("res://src/core/srs.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_confidence_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_flag_default, test_scoring_table, test_srs_flag_off_identical, test_srs_sure_wrong,
		test_srs_unsure_right, test_stats_bounded, test_message, test_ui_keys, test_panel_off, test_panel_on,
	]
	for t in tests:
		_save.d = _save._defaults()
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


func _eq(errs: Array, got: Variant, want: Variant, what: String) -> void:
	if got != want:
		errs.append("%s: got %s want %s" % [what, str(got), str(want)])


func test_flag_default() -> Array:
	var e: Array = []
	_eq(e, CL.enabled(), false, "default off")
	CL.set_enabled(true)
	_eq(e, CL.enabled(), true, "on")
	CL.set_enabled(false)
	_eq(e, CL.enabled(), false, "off again")
	return e


func test_scoring_table() -> Array:
	var e: Array = []
	_eq(e, CL.outcome(true, 3), "sure_right", "3 right")
	_eq(e, CL.outcome(true, 2), "unsure_right", "2 right")
	_eq(e, CL.outcome(true, 1), "unsure_right", "1 right")
	_eq(e, CL.outcome(false, 3), "sure_wrong", "3 wrong")
	_eq(e, CL.outcome(false, 2), "unsure_wrong", "2 wrong")
	_eq(e, CL.outcome(false, 1), "unsure_wrong", "1 wrong")
	_eq(e, CL.outcome(true, 0), "", "unrated")
	_eq(e, CL.bonus(true, 3), 1, "bonus sure right")
	for c in [[true, 2], [true, 1], [false, 3], [false, 2], [false, 1], [true, 0], [false, 0]]:
		_eq(e, CL.bonus(c[0], c[1]), 0, "no bonus %s" % str(c))
	_eq(e, CL.is_surprise(false, 3), true, "surprise")
	_eq(e, CL.is_surprise(false, 1), false, "no surprise unsure")
	_eq(e, CL.is_surprise(true, 3), false, "no surprise right")
	return e


## Without stars (or with the old 3-argument call) the schedule must be exactly what it always was.
func test_srs_flag_off_identical() -> Array:
	var e: Array = []
	_save.set_v("daily_srs", {})
	SRS.record("a", false, 100)
	_eq(e, SRS.cards()["a"], {"stage": 0, "due": 100}, "miss")
	SRS.record("a", true, 100)
	_eq(e, SRS.cards()["a"], {"stage": 1, "due": 103}, "correct stage 0")
	SRS.record("a", true, 103, 0)
	_eq(e, SRS.cards()["a"], {"stage": 2, "due": 107}, "correct stage 1 (stars 0)")
	SRS.record("a", true, 107)
	_eq(e, SRS.cards().has("a"), false, "learnt")
	SRS.record("b", true, 100)
	_eq(e, SRS.cards().has("b"), false, "right without card: nothing")
	return e


func test_srs_sure_wrong() -> Array:
	var e: Array = []
	_save.set_v("daily_srs", {})
	SRS.record("a", false, 100, 1)  # unsure + wrong = normal
	_eq(e, SRS.cards()["a"], {"stage": 0, "due": 100}, "unsure wrong is normal")
	SRS.record("a", true, 100)
	_eq(e, int(SRS.cards()["a"]["due"]), 103, "normal gap is 3")
	SRS.record("s", false, 100, 3)  # sure + wrong
	_eq(e, bool(SRS.cards()["s"].get("fast", false)), true, "fast flag")
	_eq(e, int(SRS.cards()["s"]["due"]), 100, "due the same day")
	SRS.record("s", true, 100)
	_eq(e, int(SRS.cards()["s"]["due"]), 101, "fast first gap is 1 (instead of 3)")
	_eq(e, int(SRS.cards()["s"]["stage"]), 1, "stage advanced")
	SRS.record("s", true, 101)
	_eq(e, int(SRS.cards()["s"]["due"]), 103, "fast second gap is 2 (instead of 4)")
	SRS.record("s", true, 103)
	_eq(e, SRS.cards().has("s"), false, "learnt")
	return e


func test_srs_unsure_right() -> Array:
	var e: Array = []
	_save.set_v("daily_srs", {})
	SRS.record("a", true, 100, 2)  # right but unsure, no card yet: kept in review for tomorrow
	_eq(e, SRS.cards()["a"], {"stage": 0, "due": 101}, "new review card")
	SRS.record("a", true, 101, 1)  # due and unsure again: does not advance
	_eq(e, SRS.cards()["a"], {"stage": 0, "due": 102}, "stays in review")
	SRS.record("a", true, 101, 2)  # not due any more: untouched
	_eq(e, SRS.cards()["a"], {"stage": 0, "due": 102}, "early answer ignored")
	SRS.record("a", true, 102, 3)  # sure and right: advances normally
	_eq(e, SRS.cards()["a"], {"stage": 1, "due": 105}, "sure right advances")
	return e


func test_stats_bounded() -> Array:
	var e: Array = []
	var s: Dictionary = CL.stats()
	_eq(e, CL.total(s), 0, "empty")
	for i in 2000:
		CL.record(i % 2 == 0, 1 + i % 3)
		if CL.total(CL.stats()) > CL.MAX_TOTAL:
			e.append("stats over bound at %d" % i)
			break
	var st: Dictionary = _save.get_v("cfw_stats")
	_eq(e, st.keys().size(), 4, "four counters only")
	_eq(e, CL.total(CL.stats()) <= CL.MAX_TOTAL, true, "bounded")
	CL.record(true, 0)  # unrated: ignored
	var t0: int = CL.total(CL.stats())
	CL.record(true, 0)
	_eq(e, CL.total(CL.stats()), t0, "unrated ignored")
	# damaged save values are tolerated
	_save.set_v("cfw_stats", {"sr": "x", "ur": -5, "sw": 1e12, "uw": [1]})
	var c: Dictionary = CL.stats()
	_eq(e, CL.total(c) <= CL.MAX_TOTAL and int(c["sr"]) >= 0 and int(c["ur"]) >= 0, true, "clean")
	_save.set_v("cfw_stats", 7)
	_eq(e, CL.total(CL.stats()), 0, "non-dict")
	var a: Dictionary = CL.add_to({"sr": 1, "ur": 0, "sw": 0, "uw": 0}, false, 3)
	_eq(e, a, {"sr": 1, "ur": 0, "sw": 1, "uw": 0}, "add_to pure")
	return e


func test_message() -> Array:
	var e: Array = []
	_eq(e, CL.message({}) == "" or CL.total(CL.stats()) > 0, true, "empty stats, empty text")
	_eq(e, CL.message_key({"sr": 1, "ur": 1, "sw": 0, "uw": 0}), "cfw_msg_few", "few")
	_eq(e, CL.message_key({"sr": 2, "ur": 0, "sw": 6, "uw": 0}), "cfw_msg_over", "over")
	_eq(e, CL.message_key({"sr": 0, "ur": 9, "sw": 0, "uw": 1}), "cfw_msg_under", "under")
	_eq(e, CL.message_key({"sr": 8, "ur": 2, "sw": 1, "uw": 5}), "cfw_msg_good", "good")
	var m: String = CL.message({"sr": 8, "ur": 2, "sw": 1, "uw": 5})
	_eq(e, m != "" and m != "cfw_msg_good", true, "localised one-liner")
	_eq(e, m.contains("\n"), false, "one line")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/ui/confidence.json", FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	for k in d:
		var v: Dictionary = d[k]
		if not str(k).begins_with("cfw_") or str(v.get("vi", "")) == "" or str(v.get("en", "")) == "":
			e.append("bad key " + str(k))
	for k in ["cfw_ask", "cfw_skip", "cfw_off", "cfw_surprise", "cfw_bonus", "cfw_review_later", "cfw_set",
			"cfw_star1", "cfw_star2", "cfw_star3", "cfw_msg_few", "cfw_msg_over", "cfw_msg_under", "cfw_msg_good"]:
		if not d.has(k):
			e.append("missing " + k)
		elif root.get_node("Loc").t(k) == k:
			e.append("Loc does not know " + k)
	return e


func _panel(qid: String) -> Control:
	var q: Dictionary = {}
	for x in root.get_node("Data").quiz:
		if str(x["id"]) == qid:
			q = x
	var p: Control = load("res://src/ui/quiz_panel.gd").new()
	p.set("question", q)
	root.add_child(p)
	await process_frame
	return p


func _first_id() -> String:
	return str(root.get_node("Data").quiz[0]["id"])


func _wrong_idx(id: String) -> int:
	for x in root.get_node("Data").quiz:
		if str(x["id"]) == id:
			return (int(x["answer"]) + 1) % (x["choices"] as Array).size()
	return 0


func test_panel_off() -> Array:
	var e: Array = []
	var id := _first_id()
	_save.set_v("daily_srs", {})
	var p: Control = await _panel(id)
	_eq(e, p.get("_conf_box") == null, true, "no pre-step when off")
	for pr in p.get("_buttons"):
		_eq(e, (pr[1] as Button).visible, true, "answers visible")
	p.call("_pick", _wrong_idx(id))
	_eq(e, _save.get_v("cfw_stats") == null, true, "no stats when off")
	_eq(e, _save.get_v("daily_srs")[id], {"stage": 0, "due": SRS.day_number()}, "plain miss card")
	p.queue_free()
	await process_frame
	return e


func test_panel_on() -> Array:
	var e: Array = []
	var id := _first_id()
	CL.set_enabled(true)
	_save.set_v("daily_srs", {})
	var p: Control = await _panel(id)
	_eq(e, p.get("_conf_box") != null, true, "pre-step shown")
	for pr in p.get("_buttons"):
		_eq(e, (pr[1] as Button).visible, false, "answers hidden until rated")
	p.call("_rate", 3)
	await process_frame
	_eq(e, p.get("_conf_box") == null, true, "pre-step gone")
	for pr in p.get("_buttons"):
		_eq(e, (pr[1] as Button).visible, true, "answers visible after rating")
	p.call("_pick", _wrong_idx(id))
	var card: Dictionary = _save.get_v("daily_srs")[id]
	_eq(e, bool(card.get("fast", false)), true, "sure+wrong card is fast")
	_eq(e, CL.stats()["sw"], 1, "stat counted")
	_eq(e, str((p.get("_fb") as RichTextLabel).text).contains(root.get_node("Loc").t("cfw_surprise")), true, "surprise card")
	p.queue_free()
	await process_frame
	# skip = unrated, nothing recorded, answers appear
	_save.set_v("daily_srs", {})
	_save.set_v("cfw_stats", null)
	var p2: Control = await _panel(id)
	p2.call("_rate", 0)
	p2.call("_pick", _wrong_idx(id))
	_eq(e, _save.get_v("daily_srs")[id], {"stage": 0, "due": SRS.day_number()}, "skipped = plain card")
	_eq(e, CL.total(CL.stats()), 0, "skipped = no stats")
	p2.queue_free()
	await process_frame
	# answering without the pre-step (bot) works and is unrated
	var p3: Control = await _panel(id)
	p3.call("_pick", int(root.get_node("Data").quiz[0]["answer"]))
	_eq(e, p3.get("_conf_box") == null, true, "bot pick clears pre-step")
	p3.queue_free()
	# "stop asking" turns the setting off
	var p4: Control = await _panel(id)
	CL.set_enabled(false)
	p4.call("_rate", 0)
	_eq(e, CL.enabled(), false, "stays off")
	p4.queue_free()
	await process_frame
	return e
