extends SceneTree
## Headless unit tests for the team scoring logic (src/core/classquiz_score.gd) and the screen.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/classquiz_tests.gd --quit-after 3000
## Non-zero exit code on failure. Save, SRS and the quiz log must stay untouched.

var CS: GDScript = null
var _pass := 0
var _fail := 0
var _data: Node
var _save: Node


func _initialize() -> void:
	await process_frame
	CS = load("res://src/core/classquiz_score.gd")
	_data = root.get_node("Data")
	_save = root.get_node("Save")
	var before := JSON.stringify(_save.d)
	var tests: Array[Callable] = [
		test_rotation, test_steal_rules, test_points, test_ranking_ties, test_winners, test_summary,
		test_names, test_eras, test_pool, test_ui_keys, test_screen,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	if before != JSON.stringify(_save.d):
		_fail += 1
		print("FAIL  save was modified")
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _eq(errs: Array, got: Variant, want: Variant, what: String) -> void:
	if got != want:
		errs.append("%s: got %s want %s" % [what, str(got), str(want)])


func test_rotation() -> Array:
	var e: Array = []
	var m: Dictionary = CS.new_match(["A", "B", "C"], true)
	for qi in 7:
		_eq(e, CS.owner(m, qi), qi % 3, "owner %d" % qi)
	_eq(e, CS.next_team(m, 2), 0, "wraps")
	_eq(e, CS.team_for_attempt(m, 2, 1), 0, "stealer of last team is team 0")
	return e


func test_steal_rules() -> Array:
	var e: Array = []
	var m: Dictionary = CS.new_match(["A", "B"], true)
	_eq(e, CS.can_steal(m, 0), false, "no steal before a wrong answer")
	_eq(e, CS.can_steal(m, 1), true, "steal after one wrong")
	_eq(e, CS.can_steal(m, 2), false, "only one steal")
	var off: Dictionary = CS.new_match(["A", "B"], false)
	_eq(e, CS.can_steal(off, 1), false, "steal off")
	var solo: Dictionary = CS.new_match(["A"], true)
	_eq(e, CS.can_steal(solo, 1), false, "one team cannot steal")
	return e


func test_points() -> Array:
	var e: Array = []
	var m: Dictionary = CS.new_match(["A", "B"], true)
	_eq(e, CS.answer(m, 0, 0, true), CS.POINTS_OWN, "own points")
	_eq(e, CS.answer(m, 1, 1, true), CS.POINTS_STEAL, "steal points")
	_eq(e, CS.answer(m, 0, 0, false), 0, "wrong gives 0")
	_eq(e, CS.answer(m, 9, 0, true), 0, "bad team ignored")
	_eq(e, m["scores"], [2, 1], "scores")
	_eq(e, m["right"], [1, 1], "right")
	_eq(e, m["steals"], [0, 1], "steals")
	return e


func test_ranking_ties() -> Array:
	var e: Array = []
	var m: Dictionary = CS.new_match(["A", "B", "C", "D"], true)
	m["scores"] = [3, 5, 3, 0]
	var r: Array = CS.ranking(m)
	_eq(e, r.map(func(x): return x["team"]), [1, 0, 2, 3], "order")
	_eq(e, r.map(func(x): return x["rank"]), [1, 2, 2, 4], "ranks share on tie")
	return e


func test_winners() -> Array:
	var e: Array = []
	var m: Dictionary = CS.new_match(["A", "B"], true)
	_eq(e, CS.winners(m), [], "nobody scored")
	m["scores"] = [4, 4]
	_eq(e, CS.winners(m), [0, 1], "tie")
	m["scores"] = [2, 4]
	_eq(e, CS.winners(m), [1], "single")
	return e


func test_summary() -> Array:
	var e: Array = []
	var m: Dictionary = CS.new_match(["Rong", "Lac"], true)
	CS.answer(m, 0, 0, true)
	CS.answer(m, 1, 1, true)
	CS.answer(m, 0, 0, true)
	var L := {"title": "T", "row": "%d. %s: %d (%d/%d)", "steal_row": "%s steals %d", "winner": "Winner %s", "tie": "Tie %s", "nobody": "None"}
	var txt: String = CS.summary(m, L, 3)
	_eq(e, txt, "T\n1. Rong: 4 (2/3)\n2. Lac: 1 (1/3)\nWinner Rong\nLac steals 1", "text")
	_eq(e, CS.summary(CS.new_match(["A", "B"], true), L, 2), "T\n1. A: 0 (0/2)\n1. B: 0 (0/2)\nNone", "nobody")
	return e


func test_names() -> Array:
	var e: Array = []
	_eq(e, CS.clean_name("  Đội   Rồng \n", "x"), "Đội Rồng", "trim and collapse")
	_eq(e, CS.clean_name("[b]hack[/b]", "x"), "bhack/b", "brackets removed")
	_eq(e, CS.clean_name("   ", "Đội 1"), "Đội 1", "fallback")
	_eq(e, CS.clean_name("a".repeat(60), "x").length() <= CS.MAX_NAME, true, "length cap")
	_eq(e, CS.clean_names(["Red", "red", "", ""], ["T1", "T2", "T3", "T3"]), ["Red", "red (2)", "T3", "T3 (2)"], "unique")
	return e


func _fake_eps() -> Array:
	return [
		{"id": "a", "era": {"vi": "X", "en": "Ex"}},
		{"id": "b", "era": {"vi": "Y", "en": "Why"}},
		{"id": "c", "era": {"vi": "X", "en": "Ex2"}},
		{"id": "d"},
	]


func test_eras() -> Array:
	var e: Array = []
	var r: Array = CS.eras(_fake_eps())
	_eq(e, r.size(), 2, "two eras")
	_eq(e, r[0]["ids"], ["a", "c"], "grouped")
	_eq(e, r[0]["en"], "Ex", "first en label")
	_eq(e, CS.all_selected(["a", "c"], {"a": true, "c": true}), true, "all")
	_eq(e, CS.all_selected(["a", "c"], {"a": true}), false, "partial")
	_eq(e, CS.all_selected([], {}), false, "empty")
	var real: Array = CS.eras(_data.episodes)
	var n := 0
	for era: Dictionary in real:
		n += (era["ids"] as Array).size()
	_eq(e, n, _data.episodes.size(), "every real episode in exactly one era")
	return e


func test_pool() -> Array:
	var e: Array = []
	var quiz := [{"episode": "a", "id": 1}, {"episode": "b", "id": 2}, {"episode": "a", "id": 3}]
	_eq(e, CS.pool(quiz, {"a": true}).size(), 2, "filter by episode")
	_eq(e, CS.pool(quiz, {"a": true}, func(q): return q["id"] == 3).size(), 1, "skip callable")
	_eq(e, CS.pool(quiz, {}).size(), 0, "none selected")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/classquiz2.json"))
	if not d is Dictionary:
		return ["classquiz2.json does not parse"]
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/classquiz.json"))
	for k: String in d:
		if not k.begins_with("cq2_"):
			e.append("bad prefix " + k)
		var v: Dictionary = d[k]
		if str(v.get("vi", "")).is_empty() or str(v.get("en", "")).is_empty():
			e.append("missing language " + k)
		if old.has(k):
			e.append("clashes with classquiz.json " + k)
	return e


## Headless instantiate of the screen: both modes build, run and finish.
func test_screen() -> Array:
	var e: Array = []
	var scr: Control = load("res://src/ui/classquiz.gd").new()
	scr.args = {"back": "menu", "eps": [str(_data.episodes[0]["id"])]}
	root.add_child(scr)
	await process_frame
	scr.call("_begin")
	await process_frame
	_eq(e, scr.get("_mode"), "question", "class mode question")
	scr.call("_reveal")
	scr.call("_mark", 1)
	for i in 12:
		if scr.get("_mode") == "end":
			break
		scr.call("_reveal")
	_eq(e, scr.get("_mode"), "end", "class mode ends")
	scr.call("_setup")
	scr.set("_team_n", 3)
	scr.call("_begin")
	await process_frame
	_eq(e, scr.get("_mode"), "question", "team mode question")
	for i in 40:
		if scr.get("_mode") == "end":
			break
		scr.call("_pick_slot", 0)
		await process_frame
		scr.call("_pick_slot", 1)
		scr.call("_reveal")
	_eq(e, scr.get("_mode"), "end", "team mode ends")
	scr.call("_copy_summary")
	# steal flow: team 0 owns question 0; a wrong pick passes the turn to team 1, which scores 1 point
	scr.call("_setup")
	scr.set("_team_n", 2)
	scr.set("_steal", true)
	scr.call("_begin")
	await process_frame
	var order: Array = scr.get("_order")
	var ans := int(scr.get("_qs")[0].get("answer", 0))
	var good := order.find(ans)
	var bad := 0 if good != 0 else 1
	scr.call("_pick_slot", bad)
	_eq(e, scr.get("_attempt"), 1, "wrong pick passes to the stealing team")
	_eq(e, scr.get("_revealed"), false, "still open after the first wrong pick")
	scr.call("_pick_slot", bad)
	_eq(e, scr.get("_attempt"), 1, "same wrong choice cannot be picked twice")
	scr.call("_pick_slot", good)
	_eq(e, scr.get("_match")["scores"], [0, CS.POINTS_STEAL], "steal scored by team 1")
	_eq(e, scr.get("_revealed"), true, "answer shown after a right pick")
	scr.queue_free()
	return e
