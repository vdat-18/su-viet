extends SceneTree
## Headless unit tests for the party quiz rules (src/core/party_logic.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/party_tests.gd --quit-after 3000
## Reads game data only; a test checks that the save dictionary is unchanged.

var PL: GDScript = null
var _pass := 0
var _fail := 0
var _data: Node
var _save: Node


func _initialize() -> void:
	await process_frame
	PL = load("res://src/core/party_logic.gd")
	_data = root.get_node("Data")
	_save = root.get_node("Save")
	var before := JSON.stringify(_save.d)
	var tests: Array[Callable] = [
		test_speed_and_streak, test_owner_rotation, test_answer_owner, test_steal, test_powers,
		test_ranks_titles, test_year_of, test_build_shape, test_build_deterministic, test_build_kinds,
		test_order_questions, test_max_rounds, test_names, test_ui_keys,
	]
	for t in tests:
		var errs: Array = t.call()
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


func _q(ans := 1) -> Dictionary:
	return {"kind": "mc", "ep": "x", "q": {"vi": "a", "en": "a"}, "answer": ans, "explain": "",
		"choices": [{"vi": "0", "en": "0"}, {"vi": "1", "en": "1"}, {"vi": "2", "en": "2"}, {"vi": "3", "en": "3"}]}


func test_speed_and_streak() -> Array:
	var e: Array = []
	if PL.speed_bonus(15.0, 15.0) != 50: e.append("full time should give 50")
	if PL.speed_bonus(0.0, 15.0) != 0: e.append("no time left gives 0")
	if PL.speed_bonus(-3.0, 15.0) != 0: e.append("negative clamps to 0")
	if PL.speed_bonus(7.5, 15.0) != 25: e.append("half time gives 25")
	if PL.streak_bonus(1) != 0 or PL.streak_bonus(2) != 20 or PL.streak_bonus(5) != 80 or PL.streak_bonus(50) != 80:
		e.append("streak bonus 0/20/80/capped")
	var a: Dictionary = PL.award(15.0, 15.0, 3)
	if a["total"] != 100 + 50 + 40: e.append("award total %s" % a["total"])
	if PL.steal_points(15.0, 15.0) != 75 or PL.steal_points(0.0, 15.0) != 50: e.append("steal is half of base+speed")
	if PL.timer_for("easy") <= PL.timer_for("normal") or PL.timer_for("normal") <= PL.timer_for("hard"): e.append("timers should shrink with difficulty")
	if PL.timer_for("normal") != 15.0 or PL.timer_for("nonsense") != 15.0: e.append("normal is 15 s and the default")
	return e


func test_owner_rotation() -> Array:
	var e: Array = []
	for n in [2, 3, 4]:
		var per := {}
		for turn in 5 * n:
			var o: int = PL.owner_of(turn, n)
			per[o] = int(per.get(o, 0)) + 1
			if turn % n == 0 and turn > 0 and o != (PL.owner_of(turn - n, n) + 1) % n:
				e.append("first player of a round should rotate (n=%d turn=%d)" % [n, turn])
		for p in n:
			if per.get(p, 0) != 5: e.append("every player owns 5 questions (n=%d)" % n)
		for turn in range(0, 5 * n, n):  # inside a round everybody is asked once
			var seen := {}
			for k in n:
				seen[PL.owner_of(turn + k, n)] = true
			if seen.size() != n: e.append("a round must cover all players")
	if PL.stealer_of(1, 3) != 2 or PL.stealer_of(2, 3) != 0: e.append("stealer is the next seat")
	if PL.stealer_of(0, 1) != -1: e.append("nobody to steal alone")
	return e


func test_answer_owner() -> Array:
	var e: Array = []
	var st: Dictionary = PL.new_state(["A", "B"], 5, "normal")
	var r: Dictionary = PL.answer_owner(st, 0, _q(), 1, 15.0)
	if not r["ok"] or r["pts"] != 150: e.append("fast right answer = 150, got %s" % r["pts"])
	r = PL.answer_owner(st, 0, _q(), 1, 0.0)
	if r["pts"] != 100 + 0 + 20: e.append("second in a row slow = 120, got %s" % r["pts"])
	r = PL.answer_owner(st, 0, _q(), 2, 5.0)
	if r["ok"] or r["pts"] != 0 or st["players"][0]["streak"] != 0: e.append("wrong resets the streak")
	r = PL.answer_owner(st, 0, _q(), -1, 0.0)
	if r["ok"] or not r["timeout"]: e.append("timeout is wrong")
	var p: Dictionary = st["players"][0]
	if p["asked"] != 4 or p["right"] != 2 or p["best_streak"] != 2: e.append("stats %s" % str(p))
	if absf(float(p["fastest"]) - 0.0) > 0.001: e.append("fastest should be the quickest right answer")
	if PL.accuracy(p) != 50: e.append("accuracy 2/4 = 50")
	return e


func test_steal() -> Array:
	var e: Array = []
	var st: Dictionary = PL.new_state(["A", "B", "C"], 5, "normal")
	var r: Dictionary = PL.answer_steal(st, 1, _q(), 1, 15.0)
	if not r["ok"] or r["pts"] != 75: e.append("steal pays half, got %s" % r["pts"])
	if st["players"][1]["steals"] != 1 or st["players"][1]["streak"] != 0: e.append("steal counted, no streak")
	var before: int = st["players"][2]["score"]
	r = PL.answer_steal(st, 2, _q(), 3, 10.0)
	if r["ok"] or r["pts"] != 0 or st["players"][2]["score"] != before: e.append("wrong steal costs nothing")
	r = PL.answer_steal(st, 2, _q(), -1, 0.0)
	if r["ok"] or not r["timeout"]: e.append("steal timeout")
	return e


func test_powers() -> Array:
	var e: Array = []
	var st: Dictionary = PL.new_state(["A", "B"], 5, "normal")
	if PL.powers_left(st, 0) != 2: e.append("two power-ups per player")
	if not PL.use_power(st, 0, "half") or PL.use_power(st, 0, "half"): e.append("50/50 once")
	if not PL.use_power(st, 0, "skip") or PL.use_power(st, 0, "skip"): e.append("skip once")
	if PL.powers_left(st, 0) != 0 or PL.powers_left(st, 1) != 2: e.append("power-ups are per player")
	if PL.use_power(st, 1, "bogus"): e.append("unknown power")
	var rng := RandomNumberGenerator.new()
	for k in 20:
		rng.seed = k
		var hide: Array = PL.fifty_hidden(_q(2), rng)
		if hide.size() != 2 or hide.has(2): e.append("50/50 hides two wrong choices")
	var q3 := _q(0)
	q3["choices"] = [{}, {}, {}]
	if (PL.fifty_hidden(q3, rng) as Array).size() != 1: e.append("3 choices: hide one")
	var q2 := _q(0)
	q2["choices"] = [{}, {}]
	if not (PL.fifty_hidden(q2, rng) as Array).is_empty(): e.append("2 choices: nothing to hide")
	var spare: Array = [1, 2]
	if PL.take_spare(spare) != 1 or spare.size() != 1: e.append("take_spare")
	spare.clear()
	if PL.take_spare(spare) != null: e.append("empty spare gives null")
	return e


func test_ranks_titles() -> Array:
	var e: Array = []
	var ps: Array = []
	for sc in [300, 500, 500, 100]:
		var p: Dictionary = PL.new_player("x")
		p["score"] = sc
		ps.append(p)
	var rk: Array = PL.ranks(ps)
	if rk != [3, 1, 1, 4]: e.append("ranks with a tie: %s" % str(rk))
	var order: Array = PL.standings(ps)
	if order != [1, 2, 0, 3]: e.append("standings: %s" % str(order))
	for r in range(1, 5):
		if root.get_node("Loc")._ui.get(PL.title_key(r)) == null: e.append("missing title string for rank %d" % r)
	if PL.title_key(1) == PL.title_key(2): e.append("titles differ")
	if PL.title_key(9) != PL.title_key(4): e.append("title clamps")
	return e


func test_year_of() -> Array:
	var e: Array = []
	var cases := {"About 179 BCE": -179, "40-43 CE": 40, "April 1288": 1288, "13 March - 7 May 1954": 1954,
		"c. 965-968": 965, "About 257-179 BCE": -257, "From 192 to 1471": PL.NO_YEAR,
		"c. 1st-7th centuries": PL.NO_YEAR, "The Hung Kings' age (legend)": PL.NO_YEAR}
	for k in cases:
		var got: int = PL.year_of({"year": {"vi": k, "en": k}})
		if got != cases[k]: e.append("year_of('%s') = %d, want %d" % [k, got, cases[k]])
	return e


func _all_ids() -> Array:
	var ids: Array = []
	for ep in _data.episodes:
		ids.append(str(ep["id"]))
	return ids


func _shape_errors(qs: Array, e: Array) -> void:
	for q in qs:
		var ch: Array = q["choices"]
		if ch.size() < 2 or ch.size() > 4: e.append("%s has %d choices" % [q["kind"], ch.size()])
		if int(q["answer"]) < 0 or int(q["answer"]) >= ch.size(): e.append("answer out of range (%s)" % q["kind"])
		if not q["q"] is Dictionary or str(q["q"].get("vi", "")) == "" or str(q["q"].get("en", "")) == "": e.append("empty question text (%s)" % q["kind"])
		for c in ch:
			if str(c.get("vi", "")) == "" or str(c.get("en", "")) == "": e.append("empty choice (%s)" % q["kind"])
		var seen := {}
		for c in ch:
			if seen.has(c["vi"]): e.append("duplicate choice '%s' (%s)" % [c["vi"], q["kind"]])
			seen[c["vi"]] = true


func test_build_shape() -> Array:
	var e: Array = []
	var b: Dictionary = PL.build(_all_ids(), 20, 4, 5)
	if b["qs"].size() != 20 or b["spare"].size() != 4: e.append("sizes %d/%d" % [b["qs"].size(), b["spare"].size()])
	_shape_errors(b["qs"], e)
	_shape_errors(b["spare"], e)
	return e


func test_build_deterministic() -> Array:
	var e: Array = []
	var a: Dictionary = PL.build(_all_ids(), 20, 4, 9)
	var b: Dictionary = PL.build(_all_ids(), 20, 4, 9)
	var c: Dictionary = PL.build(_all_ids(), 20, 4, 10)
	if JSON.stringify(a) != JSON.stringify(b): e.append("same seed, same game")
	if JSON.stringify(a) == JSON.stringify(c): e.append("other seed, other game")
	return e


func test_build_kinds() -> Array:
	var e: Array = []
	var b: Dictionary = PL.build(_all_ids(), 30, 4, 3)
	for k in ["mc", "tf", "fc", "order"]:
		if int(b["counts"].get(k, 0)) < 1: e.append("kind %s missing from a 34-question game: %s" % [k, str(b["counts"])])
	var ids: Array = [str(_data.episodes[0]["id"])]
	var small: Dictionary = PL.build(ids, 6, 1, 1)
	if small["qs"].size() < 1: e.append("one episode gives questions")
	for q in small["qs"]:
		if q["kind"] != "order" and q["kind"] != "fc" and str(q["ep"]) != ids[0]:
			# fc may borrow facts, but mc/tf must stay inside the chosen episodes
			e.append("question from outside the chosen episodes: %s %s" % [q["kind"], q["ep"]])
	return e


func test_order_questions() -> Array:
	var e: Array = []
	var qs: Array = PL.order_questions(_data.episodes, 12, RandomNumberGenerator.new())
	if qs.size() < 3: e.append("expected several order questions, got %d" % qs.size())
	for q in qs:
		var ch: Array = q["choices"]
		var ys: Array = []
		for c in ch:
			for ep in _data.episodes:
				if ep["title"] == c:
					ys.append(PL.year_of(ep))
		if ys.size() != ch.size(): e.append("a choice is not an episode title"); continue
		var ans_y: int = ys[int(q["answer"])]
		for y in ys:
			if y != ans_y and y < ans_y: e.append("answer is not the earliest")
			if y != ans_y and absi(y - ans_y) < PL.ORDER_MIN_GAP: e.append("events too close together")
		if (q["explain"]["vi"] as String).length() < 10: e.append("explanation missing")
	return e


func test_max_rounds() -> Array:
	var e: Array = []
	var all := _all_ids()
	if PL.max_rounds(all, 4) < 15: e.append("all history should allow 15 rounds for 4 players, got %d" % PL.max_rounds(all, 4))
	if PL.max_rounds([], 2) != 0: e.append("no episodes, no rounds")
	if PL.max_rounds(all, 2) < PL.max_rounds(all, 4): e.append("fewer players, more rounds")
	var eras: Array = PL.FG.eras()
	if eras.size() < 3: e.append("eras")
	if PL.ids_for_eras(0, eras.size() - 1).size() != _data.episodes.size(): e.append("all eras = all episodes")
	if PL.ids_for_eras(1, 0).size() != PL.ids_for_eras(0, 1).size(): e.append("reversed range is normalised")
	return e


func test_names() -> Array:
	var e: Array = []
	var n: Array = PL.clean_names(["", "  Binh ", "Binh"], 4, "P%d")
	if n != ["P1", "Binh", "Binh (2)", "P4"]: e.append("names: %s" % str(n))
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.get_file_as_string("res://src/data/ui/party.json")
	var d: Variant = JSON.parse_string(f)
	if not d is Dictionary:
		return ["party.json does not parse"]
	for k in d:
		if not str(k).begins_with("py_"): e.append("key without py_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "": e.append("empty text for %s" % k)
	for src in ["res://src/ui/party.gd", "res://src/core/party_logic.gd"]:
		var code := FileAccess.get_file_as_string(src)
		var rx := RegEx.new()
		rx.compile("\"(py_[a-z0-9_]+)\"")
		for m in rx.search_all(code):
			var k: String = m.get_string(1)
			if not d.has(k) and not k.ends_with("_") and not ["py_games", "py_best"].has(k):
				e.append("%s uses missing key %s" % [src.get_file(), k])
	for k in ["py_kind_mc", "py_kind_tf", "py_kind_fc", "py_kind_order", "py_diff_easy", "py_diff_normal", "py_diff_hard", "py_half", "py_skip"]:
		if not d.has(k): e.append("missing " + k)
	return e
