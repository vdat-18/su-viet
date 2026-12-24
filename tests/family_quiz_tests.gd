extends SceneTree
## Headless tests for "Ca nha cung doan" (src/core/family_quiz.gd, src/ui/family_quiz.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/family_quiz_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

const Wait := preload("res://tests/support/wait.gd")

var FQ: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _data: Node


func _initialize() -> void:
	await process_frame
	FQ = load("res://src/core/family_quiz.gd")
	_save = root.get_node("Save")
	_data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_family_quiz_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_round_shape, test_deterministic, test_alternation, test_topics_spread, test_difficulty_handicap,
		test_hint, test_points_summary, test_ui_keys, test_screen_flow, test_screen_hint_and_misses,
		test_hint_no_leak, test_double_tap_guard,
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


func test_round_shape() -> Array:
	var e: Array = []
	var r: Array = FQ.make_round(_data.quiz, 5, 10)
	if r.size() != 10:
		e.append("round size %d" % r.size())
	var ids := {}
	for t in r:
		ids[str(t["q"]["id"])] = true
		var n: int = (t["q"]["choices"] as Array).size()
		var ord: Array = t["order"].duplicate()
		ord.sort()
		if ord.size() != n or ord[0] != 0 or ord[n - 1] != n - 1:
			e.append("order is not a permutation")
		if FQ.right_slot(t) < 0:
			e.append("no right slot")
	if ids.size() != 10:
		e.append("questions repeat")
	if FQ.make_round([], 1, 10).size() != 0:
		e.append("empty bank gives empty round")
	return e


func test_deterministic() -> Array:
	var e: Array = []
	var a: Array = FQ.make_round(_data.quiz, 11, 10)
	var b: Array = FQ.make_round(_data.quiz, 11, 10)
	var c: Array = FQ.make_round(_data.quiz, 12, 10)
	var same := true
	var diff := false
	for i in a.size():
		if a[i]["q"]["id"] != b[i]["q"]["id"] or a[i]["order"] != b[i]["order"]:
			same = false
		if a[i]["q"]["id"] != c[i]["q"]["id"]:
			diff = true
	if not same:
		e.append("same seed must give the same round")
	if not diff:
		e.append("another seed should change the round")
	return e


func test_alternation() -> Array:
	var e: Array = []
	var r: Array = FQ.make_round(_data.quiz, 2, 10)
	for i in r.size():
		if int(r[i]["player"]) != i % 2:
			e.append("turn %d should belong to player %d" % [i, i % 2])
	if FQ.has_difficulty(_data.quiz):
		e.append("bank unexpectedly has difficulty tags: revisit the handicap and docs")
	return e


func test_topics_spread() -> Array:
	var e: Array = []
	var r: Array = FQ.make_round(_data.quiz, 8, 10)
	var topics := {}
	for t in r:
		topics[str(t["q"]["topic"])] = true
	if topics.size() < 10:
		e.append("10 questions should come from 10 different topics, got %d" % topics.size())
	return e


func _fake(id: String, diff: int) -> Dictionary:
	return {"id": id, "topic": id, "difficulty": diff, "q": {"vi": "a", "en": "a"}, "answer": 0,
		"choices": [{"vi": "x", "en": "x"}, {"vi": "y", "en": "y"}, {"vi": "z", "en": "z"}],
		"explain": {"vi": "e", "en": "e"}}


func test_difficulty_handicap() -> Array:
	var e: Array = []
	var pool: Array = []
	for i in 10:
		pool.append(_fake("f%d" % i, (i * 7) % 10))
	if not FQ.has_difficulty(pool):
		e.append("has_difficulty should be true")
	var r: Array = FQ.make_round(pool, 3, 10)
	var sum := [0, 0]
	for t in r:
		sum[int(t["player"])] += int(t["q"]["difficulty"])
	if sum[1] <= sum[0]:
		e.append("the adult (player 1) should get the harder questions: %s" % str(sum))
	return e


func test_hint() -> Array:
	var e: Array = []
	var q := {"choices": [{"vi": "Thanh Hóa", "en": "Thanh Hoa"}, {"vi": "b", "en": "b"}, {"vi": "c", "en": "c"}], "answer": 0,
		"explain": {"vi": "Núi Đọ nằm ở Thanh Hóa. Câu hai không hiện.", "en": "Nui Do is in Thanh Hoa. Second."}}
	var h: String = FQ.hint_for(q, "vi")
	if h != "Núi Đọ nằm ở ___.":
		e.append("hint was: " + h)
	if FQ.hint_for(q, "en") != "Nui Do is in ___.":
		e.append("english hint: " + FQ.hint_for(q, "en"))
	q["explain"]["vi"] = "x ".repeat(200)
	if FQ.hint_for(q, "vi").length() > FQ.HINT_MAX + 3:
		e.append("long hint not cut")
	# every real question: non-empty hint that does not contain the answer text
	for qq in _data.quiz:
		var hh: String = FQ.hint_for(qq, "vi")
		if hh == "":
			e.append("empty hint for " + str(qq["id"]))
			break
		var ans := str(qq["choices"][qq["answer"]]["vi"]).replace("[i]", "").replace("[/i]", "")
		if ans.length() >= 2 and hh.contains(ans):
			e.append("hint leaks answer for " + str(qq["id"]))
			break
	return e


func test_hint_no_leak() -> Array:
	var e: Array = []
	# case differs between the explanation and the choice
	var q := {"choices": [{"vi": "Bờ nam", "en": "South bank"}, {"vi": "b", "en": "b"}, {"vi": "c", "en": "c"}], "answer": 0,
		"explain": {"vi": "Quân đóng ở bờ nam sông. Hai.", "en": "Troops sat on the south bank of the river. Two."}}
	if FQ.hint_for(q, "vi") != "Quân đóng ở ___ sông.":
		e.append("case-insensitive blank: " + FQ.hint_for(q, "vi"))
	if FQ.hint_for(q, "en").to_lower().contains("south bank"):
		e.append("en leak: " + FQ.hint_for(q, "en"))
	# a short number is replaced as a whole number only
	var n := {"choices": [{"vi": "5", "en": "5"}, {"vi": "b", "en": "b"}, {"vi": "c", "en": "c"}], "answer": 0,
		"explain": {"vi": "Năm 1500 có 5 người.", "en": "In 1500 there were 5 men."}}
	if FQ.hint_for(n, "vi") != "Năm 1500 có ___ người.":
		e.append("number blank: " + FQ.hint_for(n, "vi"))
	# a leak that blanking cannot remove falls back to a generic hint
	var g := {"choices": [{"vi": "Trần Hưng Đạo", "en": "x"}, {"vi": "b", "en": "b"}, {"vi": "c", "en": "c"}], "answer": 0,
		"explain": {"vi": "Ông là TRẦN hưng đạo vương.", "en": "x"}}
	if FQ.hint_for(g, "vi").to_lower().contains("hưng"):
		e.append("leak left: " + FQ.hint_for(g, "vi"))
	# every question, both languages: no hint contains the answer (whole or any word >= 4 chars), ignoring case
	for qq in _data.quiz:
		for lang in ["vi", "en"]:
			var hh: String = FQ.hint_for(qq, lang).to_lower()
			var cd: Dictionary = qq["choices"][qq["answer"]]
			var ans := str(cd.get(lang, cd["vi"])).replace("[i]", "").replace("[/i]", "").strip_edges().to_lower()
			if hh == "":
				e.append("empty hint %s %s" % [qq["id"], lang])
			if ans.length() >= 2 and not ans.is_valid_int() and hh.contains(ans):
				e.append("hint leaks answer %s %s" % [qq["id"], lang])
			for w in ans.split(" ", false):
				if w.length() >= 4 and not w.is_valid_int() and hh.contains(w):
					e.append("hint leaks word '%s' %s %s" % [w, qq["id"], lang])
	return e


func test_double_tap_guard() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 8, "mode": "adult"})
	n._show_question("")
	await process_frame
	var btns: Array = []
	_collect_answer_buttons(n, btns)
	if btns.size() < 3:
		e.append("answer buttons missing")
		await _close(n)
		return e
	if not (btns[0] as Button).disabled:
		e.append("answer buttons should be locked right after the screen is built")
	(btns[0] as Button).emit_signal("pressed")   # simulated second tap of a double tap
	if n._answered:
		e.append("a double tap answered the question unseen")
	await Wait.until(self, func() -> bool: return not (btns[0] as Button).disabled and Time.get_ticks_msec() >= n._lock_until)
	var live: Array = []
	_collect_answer_buttons(n, live)
	if (live[0] as Button).disabled:
		e.append("answer buttons should unlock after the guard time")
	(live[0] as Button).emit_signal("pressed")
	if not n._answered:
		e.append("a tap after the guard time must answer")
	await _close(n)
	return e


func _collect_answer_buttons(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and str((c as Button).text).substr(0, 3) in ["A. ", "B. ", "C. ", "D. "]:
			out.append(c)
		_collect_answer_buttons(c, out)


func test_points_summary() -> Array:
	var e: Array = []
	if FQ.points(true, false) != 2 or FQ.points(true, true) != 1 or FQ.points(false, true) != 0:
		e.append("points")
	var res := [
		{"qid": "a", "player": 0, "picked": 1, "ok": true, "hint": false},
		{"qid": "b", "player": 1, "picked": 0, "ok": true, "hint": true},
		{"qid": "c", "player": 0, "picked": 2, "ok": false, "hint": false},
		{"qid": "d", "player": 1, "picked": 2, "ok": false, "hint": true},
	]
	var s: Dictionary = FQ.summary(res, 2)
	if s["score"] != 3 or s["max"] != 8 or s["correct"] != [1, 1] or s["asked"] != [2, 2] or s["misses"].size() != 2:
		e.append("summary %s" % str(s))
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/family_quiz.json"))
	for k in d:
		if not str(k).begins_with("fam_"):
			e.append("key without fam_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/family_quiz.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(fam_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		if not d.has(m.get_string(1)):
			e.append("screen uses missing key %s" % m.get_string(1))
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	if not d.has("fam_btn") or not d.has("fam_title"):
		e.append("missing fam_btn / fam_title")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/family_quiz.gd")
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
	_save.set_v("fam_best", 0)
	_save.set_v("fam_runs", 0)
	var n: Control = await _open({"seed": 4})
	n.start("adult")
	await process_frame
	var expect := 0
	for i in 10:
		var turn: Dictionary = n._round[i]
		# an even turn answers right, an odd turn answers wrong
		var slot: int = FQ.right_slot(turn) if i % 2 == 0 else (FQ.right_slot(turn) + 1) % 3
		n.next_turn()   # no effect before answering
		if n._ti != i:
			e.append("cannot skip an unanswered question")
		n.answer(slot)
		n.answer(FQ.right_slot(turn))   # second tap ignored
		if i % 2 == 0:
			expect += 2
		await process_frame
		n.next_turn()
		await process_frame
	if n._score != expect or expect != 10:
		e.append("score %d expected %d" % [n._score, expect])
	if n._results.size() != 10:
		e.append("results %d" % n._results.size())
	if int(_save.get_v("fam_best", 0)) != 10 or int(_save.get_v("fam_runs", 0)) != 1:
		e.append("result not saved")
	if n.player_name(0) == n.player_name(1):
		e.append("player names must differ")
	await _close(n)
	return e


func test_screen_hint_and_misses() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 6, "mode": "kids"})
	if n._round.size() != 10:
		e.append("mode arg should start the round")
	n.show_hint()
	n.show_hint()
	var turn: Dictionary = n._round[0]
	n.answer(FQ.right_slot(turn))
	if n._score != 1 or not bool(n._results[0]["hint"]):
		e.append("hinted right answer is worth 1, got %d" % n._score)
	n.show_hint()   # ignored after answering
	await process_frame
	await _close(n)
	# end screen with all misses builds without error
	var m: Control = await _open({"seed": 7})
	m.start("adult")
	for i in 10:
		m.answer((FQ.right_slot(m._round[i]) + 1) % 3)
		m.next_turn()
	await process_frame
	if m._score != 0:
		e.append("all wrong scores 0")
	await _close(m)
	return e
