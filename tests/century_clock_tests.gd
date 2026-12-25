extends SceneTree
## Headless tests for "Dong ho the ky" (src/core/century_clock.gd, src/ui/century_clock.gd, src/data/ui/century_clock.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/century_clock_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var CC: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	CC = load("res://src/core/century_clock.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_century_clock_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_roman, test_century_of, test_distance, test_pool, test_century_rounds, test_ago_rounds, test_ago_never_negative,
		test_span_rounds, test_deterministic, test_ui_keys, test_screen_century, test_screen_ago,
		test_screen_span, test_screen_home, test_exact_and_today, test_boundary_share, test_bar_sizes,
		test_working_text, test_span_same_century, test_result_screen, test_empty_guard, test_sane_year,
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


## Independent reference: century by ceiling division.
func _ref_century(y: int) -> int:
	return int(ceil(absf(float(y)) / 100.0))


func test_roman() -> Array:
	var e: Array = []
	var want := {1: "I", 4: "IV", 9: "IX", 10: "X", 13: "XIII", 14: "XIV", 19: "XIX", 20: "XX", 21: "XXI", 29: "XXIX", 30: "XXX"}
	for k in want:
		if CC.roman(int(k)) != want[k]:
			e.append("roman(%d) = %s, want %s" % [k, CC.roman(int(k)), want[k]])
	return e


func test_century_of() -> Array:
	var e: Array = []
	var cases := [[1, 1, false], [100, 1, false], [101, 2, false], [938, 10, false], [1000, 10, false], [1001, 11, false],
		[1288, 13, false], [1400, 14, false], [1401, 15, false], [1945, 20, false], [2000, 20, false], [2001, 21, false],
		[-1, 1, true], [-100, 1, true], [-101, 2, true], [-111, 2, true], [-196, 2, true], [-200, 2, true], [-201, 3, true], [-2879, 29, true]]
	for c in cases:
		var r: Dictionary = CC.century_of(int(c[0]))
		if int(r["n"]) != int(c[1]) or bool(r["bce"]) != bool(c[2]):
			e.append("century_of(%d) = %s, want %d %s" % [c[0], r, c[1], c[2]])
	if int(CC.century_of(0)["n"]) != 0:
		e.append("there is no year 0")
	var p: Dictionary = CC.century_parts(938)
	if int(p["q"]) != 9 or int(p["r"]) != 38 or bool(p["edge"]):
		e.append("938 = 9 x 100 + 38")
	if not bool(CC.century_parts(1000)["edge"]):
		e.append("1000 is an edge year")
	return e


func test_distance() -> Array:
	var e: Array = []
	if CC.years_between(-1, 1) != 1:
		e.append("1 BCE to 1 CE is 1 year")
	if CC.years_between(-111, 938) != 1048:
		e.append("111 BCE to 938 is 1048")
	if CC.years_between(938, -111) != 1048:
		e.append("order must not matter")
	if CC.years_between(-204, -111) != 93:
		e.append("both BCE: 204 - 111")
	if CC.years_between(938, 1288) != 350:
		e.append("both CE")
	if CC.years_ago(1945) != 80 or CC.years_ago(-111) != 2135:
		e.append("years ago to 2025")
	if not CC.crosses_era(-5, 5) or CC.crosses_era(-5, -2) or CC.crosses_era(3, 9):
		e.append("crosses_era")
	return e


func test_pool() -> Array:
	var e: Array = []
	var normal: Array = CC.pool(false)
	var legend: Array = CC.pool(true)
	if normal.size() < 100:
		e.append("normal pool too small: %d" % normal.size())
	if legend.size() <= normal.size():
		e.append("legend mode must add the disputed dates")
	var bce := 0
	for id in normal:
		var ev: Dictionary = CC.event(str(id))
		if str(ev["label"]) != "true":
			e.append("normal pool has a non-true event " + str(id))
		if int(ev["year"]) == 0:
			e.append("year 0 in " + str(id))
		if int(ev["year"]) < 0:
			bce += 1
		if int(CC.century_of(int(ev["year"]))["n"]) != _ref_century(int(ev["year"])):
			e.append("century mismatch " + str(id))
		if not (ev["text"] is Dictionary) or str(ev["text"].get("vi", "")) == "" or str(ev["text"].get("en", "")) == "":
			e.append("event text missing in " + str(id))
	if bce < 4:
		e.append("need the BCE events, have %d" % bce)
	if normal.has("hongbang_start") or not legend.has("hongbang_start"):
		e.append("Hong Bang start belongs to legend mode only")
	if normal.has("hongbang_end") or normal.has("annex_zhao") or normal.has("namviet_found"):
		e.append("disputed dates must stay out of normal mode")
	if CC.disputed_ids().is_empty():
		e.append("no disputed ids")
	return e


func test_century_rounds() -> Array:
	var e: Array = []
	for legend in [false, true]:
		for seed in 150:
			var r: Array = CC.make_century(seed, 8, legend)
			if r.size() != 8:
				e.append("seed %d: need 8 questions, got %d" % [seed, r.size()])
				continue
			var years := {}
			var has_bce := false
			var dis := 0
			for q in r:
				var y := int(q["year"])
				if years.has(y):
					e.append("seed %d: repeated year %d" % [seed, y])
				years[y] = true
				if int(q["answer"]) != _ref_century(y) or bool(q["bce"]) != (y < 0):
					e.append("seed %d: wrong century for %d" % [seed, y])
				has_bce = has_bce or y < 0
				if str(CC.event(str(q["ev"]))["label"]) != "true":
					dis += 1
			if not legend and (dis > 0 or not has_bce):
				e.append("seed %d: normal round must be verified and hold a BCE year" % seed)
			if legend and dis < 3:
				e.append("seed %d: legend round should hold disputed dates" % seed)
			if e.size() > 10:
				return e
	# the boundary years of the data (1400 / 1401) show up as trap questions
	var traps := 0
	for seed in 60:
		for q in CC.make_century(seed, 8, false):
			var m := absi(int(q["year"])) % 100
			if m == 0 or m == 1:
				traps += 1
	if traps < 20 or traps > 54:
		e.append("boundary-year traps should show in about half of the rounds, got %d in 480 questions" % traps)
	return e


func test_ago_rounds() -> Array:
	var e: Array = []
	var cross := 0
	var between := 0
	for legend in [false, true]:
		for seed in 150:
			var r: Array = CC.make_ago(seed, 8, legend)
			if r.size() != 8:
				e.append("seed %d: need 8 questions, got %d" % [seed, r.size()])
				continue
			for q in r:
				var opts: Array = q["options"]
				var u := {}
				for o in opts:
					u[int(o)] = true
					if int(o) <= 0:
						e.append("seed %d: option not positive" % seed)
				if opts.size() != 3 or u.size() != 3:
					e.append("seed %d: need 3 distinct options %s" % [seed, opts])
				if int(opts[int(q["answer"])]) != int(q["value"]):
					e.append("seed %d: answer index wrong" % seed)
				var want := 0
				if str(q["form"]) == "between":
					between += 1
					var ya := int(q["ya"])
					var yb := int(q["yb"])
					if ya >= yb:
						e.append("seed %d: events must be ordered" % seed)
					want = yb - ya - (1 if ya < 0 and yb > 0 else 0)
					if ya < 0 and yb > 0:
						cross += 1
				else:
					var y := int(q["year"])
					want = 2025 - y - (1 if y < 0 else 0)
				if want != int(q["value"]):
					e.append("seed %d: value %d, want %d" % [seed, q["value"], want])
			if e.size() > 10:
				return e
	if between < 100 or cross < 20:
		e.append("need 'between' questions and era crossings: %d, %d" % [between, cross])
	return e


func test_span_rounds() -> Array:
	var e: Array = []
	var cls := [0, 0]
	for legend in [false, true]:
		for seed in 150:
			var r: Array = CC.make_span(seed, 8, legend)
			if r.size() != 8:
				e.append("seed %d: need 8 questions" % seed)
				continue
			var ones := 0
			for q in r:
				var ya := int(q["ya"])
				var yb := int(q["yb"])
				if ya >= yb:
					e.append("seed %d: events must be ordered by year" % seed)
				var want := yb - ya - (1 if ya < 0 and yb > 0 else 0)
				if want != int(q["span"]) or int(q["answer"]) != int(want >= 100):
					e.append("seed %d: span %d wrong" % [seed, q["span"]])
				cls[int(q["answer"])] += 1
				ones += int(q["answer"])
				if not legend and (str(CC.event(str(q["a"]))["label"]) != "true" or str(CC.event(str(q["b"]))["label"]) != "true"):
					e.append("seed %d: disputed date in normal mode" % seed)
			if ones < 2 or ones > 6:
				e.append("seed %d: groups unbalanced (%d of 8 over 100)" % [seed, ones])
			if e.size() > 10:
				return e
	if cls[0] < 200 or cls[1] < 200:
		e.append("both groups must appear often %s" % [cls])
	return e


func test_deterministic() -> Array:
	var e: Array = []
	for t in CC.TYPES:
		if var_to_str(CC.make_round(t, 7, 8, false)) != var_to_str(CC.make_round(t, 7, 8, false)):
			e.append("the same seed must give the same round: " + t)
		var differs := false
		for s in range(1, 15):
			if var_to_str(CC.make_round(t, s, 8, false)) != var_to_str(CC.make_round(t, s + 1, 8, false)):
				differs = true
		if not differs:
			e.append("different seeds should differ: " + t)
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/century_clock.json"))
	for k in d:
		if not str(k).begins_with("tky_"):
			e.append("key without tky_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/century_clock.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(tky_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for t in CC.TYPES:
		for pre in ["tky_h_", "tky_d_"]:
			if not d.has(pre + str(t)):
				e.append("missing " + pre + str(t))
	for k in ["tky_btn", "tky_title", "tky_menu_title", "tky_blurb", "tky_note"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	# no clash with any other file in src/data/ui
	for f in DirAccess.get_files_at("res://src/data/ui"):
		if f == "century_clock.json" or not f.ends_with(".json"):
			continue
		var other: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
		if other is Dictionary:
			for k in d:
				if (other as Dictionary).has(k):
					e.append("key also in ui/%s: %s" % [f, k])
	# no unused key (the four registry keys are read by the menu code)
	var used := {}
	for m in rx.search_all(src):
		used[m.get_string(1)] = true
	var rx2 := RegEx.new()
	rx2.compile("\"(tky_[a-z_0-9]+)\"")
	for m in rx2.search_all(src):
		used[m.get_string(1)] = true
	for k in d:
		if used.has(k) or ["tky_btn", "tky_title", "tky_menu_title", "tky_blurb"].has(k):
			continue
		var pref := false
		for u in used:
			if str(u).ends_with("_") and str(k).begins_with(str(u)):
				pref = true
		if not pref:
			e.append("unused key %s" % k)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/century_clock.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_century() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 4, "mode": "century"})
	for i in 8:
		var q: Dictionary = n._round[n._qi]
		if i == 1:   # a wrong cell scores nothing, and the question locks
			var wrong_n := 2 if int(q["answer"]) == 1 else 1   # a cell that exists in both bars
			var before: int = n._score
			n.answer_century(wrong_n, bool(q["bce"]))
			n.answer_century(int(q["answer"]), bool(q["bce"]))
			if n._score != before or n._last_right:
				e.append("a wrong answer scores nothing and cannot be corrected")
		else:
			n.answer_century(int(q["answer"]), bool(q["bce"]))
		await process_frame
		n._next()
		await process_frame
	if n._score != 7:
		e.append("score %d, expected 7" % n._score)
	if int(_save.get_v("tky_runs", 0)) != 1 or int(n.best_score()) != 7:
		e.append("result is not saved")
	# the right number in the wrong era is wrong
	var m: Control = await _open({"seed": 8, "mode": "century"})
	var q0: Dictionary = m._round[0]
	m.answer_century(int(q0["answer"]), not bool(q0["bce"]))
	if m._last_right:
		e.append("the right numeral on the wrong side of the bar is wrong")
	await _close(m)
	await _close(n)
	return e


func test_screen_ago() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 5, "mode": "ago", "now": 2025})
	for i in 8:
		var q: Dictionary = n._round[n._qi]
		n.answer_option(int(q["answer"]))
		await process_frame
		n._next()
		await process_frame
	if n._score != 8:
		e.append("score %d, expected 8" % n._score)
	await _close(n)
	return e


func test_screen_span() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 6, "mode": "span", "legend": true})
	for i in 8:
		var q: Dictionary = n._round[n._qi]
		n.answer_group(int(q["answer"]))
		await process_frame
		n._next()
		await process_frame
	if n._score != 8:
		e.append("score %d, expected 8" % n._score)
	if int(n.best_score()) != 8:
		e.append("best of legend span should be saved separately")
	await _close(n)
	return e


func test_screen_home() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	n.show_home()
	await process_frame
	n._toggle_legend()
	await process_frame
	if not n._legend:
		e.append("legend toggle")
	# targets of at least 56 px on the home screen
	for b in _buttons(n):
		if b.custom_minimum_size.y < 56.0:
			e.append("small touch target: %s" % b.text)
	n.start("century")
	await process_frame
	for b in _buttons(n):
		if b.custom_minimum_size.y < 56.0:
			e.append("small touch target in a round: %s" % b.text)
	await _close(n)
	return e


func _buttons(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button and not load("res://src/ui/ui.gd").is_back(c):
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _texts(n: Node) -> Array:
	var out: Array = []
	if n is Label:
		out.append((n as Label).text)
	elif n is Button:
		out.append((n as Button).text)
	for c in n.get_children():
		out.append_array(_texts(c))
	return out


func _has_text(n: Node, part: String) -> bool:
	for t in _texts(n):
		if str(t).contains(part):
			return true
	return false


func test_exact_and_today() -> Array:
	var e: Array = []
	for legend in [false, true]:
		for seed in 60:
			for q in CC.make_century(seed, 8, legend):
				if str(CC.event(str(q["ev"]))["src"]) == "today":
					e.append("century question from today.json (its text already holds the date)")
			for t in ["ago", "span"]:
				for q in CC.make_round(t, seed, 8, legend):
					for k in ["ev", "a", "b"]:
						if q.has(k) and CC.has_range(str(q[k])):
							e.append("%s round uses a ranged date %s" % [t, q[k]])
			if e.size() > 6:
				return e
	if not CC.has_range("mai_thuc_loan") or CC.has_range("hat_mon"):
		e.append("has_range")
	if not CC.playable(false) or not CC.playable(true):
		e.append("playable")
	return e


func test_boundary_share() -> Array:
	var e: Array = []
	var with := 0
	for seed in 100:
		var has := false
		for q in CC.make_century(seed, 8, false):
			var m := absi(int(q["year"])) % 100
			has = has or m == 0 or m == 1
		with += int(has)
	if with < 30 or with > 85:
		e.append("a boundary year in %d of 100 rounds, want about half" % with)
	return e


func test_bar_sizes() -> Array:
	var e: Array = []
	if int(CC.bar_sizes(false)["bce"]) != 2:
		e.append("normal BCE row must stop at II (the verified BCE events are all in II BCE), got %s" % CC.bar_sizes(false))
	if int(CC.bar_sizes(true)["bce"]) != 29:
		e.append("legend BCE row reaches XXIX")
	return e


func test_working_text() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 1, "mode": "ago", "now": 2025})
	n._round = [{"type": "ago", "form": "now", "ev": "han_destroys", "year": -111, "value": 2135, "cross": true, "now": 2025,
		"options": [2135, 2134, 2136], "answer": 0}]
	n._qi = 0
	n._render()
	n.answer_option(0)
	await process_frame
	if not _has_text(n, "111 + 2025 - 1 = 2135"):
		e.append("the era-crossing working must show 111 + 2025 - 1 = 2135: %s" % [_texts(n)])
	var sc: ScrollContainer = _find_scroll(n)
	if sc == null or not sc.follow_focus:
		e.append("the scroll container must follow focus")
	# a century question in the BCE row shows the tick and the cross
	var m: Control = await _open({"seed": 2, "mode": "century"})
	var q: Dictionary = m._round[m._qi]
	m._round[m._qi] = {"type": "century", "ev": "han_destroys", "year": -111, "answer": 2, "bce": true, "parts": CC.century_parts(-111)}
	m._render()
	m.answer_century(1, true)
	await process_frame
	if not _has_text(m, "✓ II") or not _has_text(m, "✗ I"):
		e.append("right and wrong cells need a tick and a cross")
	if not _has_text(m, "Năm đã cho"):
		e.append("the year line must say the year is given")
	await _close(m)
	await _close(n)
	return e


func _find_scroll(n: Node) -> ScrollContainer:
	if n is ScrollContainer:
		return n
	for c in n.get_children():
		var r := _find_scroll(c)
		if r != null:
			return r
	return null


func test_span_same_century() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 3, "mode": "span"})
	n._round = [{"type": "span", "a": "dongbodau", "b": "chuongduong", "ya": 1258, "yb": 1285, "span": 27, "cross": false, "answer": 0}]
	n._qi = 0
	n._render()
	n.answer_group(0)
	await process_frame
	if not _has_text(n, "A+B XIII"):
		e.append("two events in one century must share one cell labelled A+B")
	await _close(n)
	return e


func test_result_screen() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 9, "mode": "ago", "now": 2025, "legend": true})
	for i in 8:
		n.answer_option(int(n._round[n._qi]["answer"]))
		await process_frame
		n._next()
		await process_frame
	var hits := 0
	for t in _texts(n):
		if str(t).contains("8/8"):
			hits += 1
	if hits < 2:
		e.append("the result screen must show the score and the best score (8/8), found %d" % hits)
	await _close(n)
	return e


func test_empty_guard() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 3})
	n._round = []
	n.start("century")   # still produces a round with the real data
	await process_frame
	if n._round.is_empty():
		e.append("start must produce a round from the real data")
	await _close(n)
	return e


func test_sane_year() -> Array:
	var e: Array = []
	var U: GDScript = load("res://src/ui/century_clock.gd")
	if U.sane_year(1970) != 2025 or U.sane_year(2000) != 2025:
		e.append("a clock before 2025 must clamp up to 2025")
	if U.sane_year(2026) != 2026 or U.sane_year(2100) != 2100:
		e.append("a sane year must pass through")
	if U.sane_year(99999) != 2100:
		e.append("an absurd year must clamp to 2100")
	return e


func test_ago_never_negative() -> Array:
	var e: Array = []
	for y in range(-3000, 2026):
		if y == 0:
			continue
		if CC.years_ago(y) < 0 or CC.years_ago(y, 2025) < 0:
			e.append("years_ago(%d) is negative" % y)
			break
	if CC.years_ago(-111, 2025) != 2135:
		e.append("years_ago(-111) must skip year 0: %d" % CC.years_ago(-111, 2025))
	return e
