extends SceneTree
## Headless tests for "Ho Chi Minh trong lich su" (src/core/ho_chi_minh.gd, src/data/ho_chi_minh.json,
## src/ui/ho_chi_minh.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/ho_chi_minh_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var HCM: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	HCM = load("res://src/core/ho_chi_minh.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_ho_chi_minh_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_sources_and_notes, test_key_dates, test_names_by_period,
		test_quiz_options, test_quiz_no_leaks, test_quiz_deterministic, test_order_rounds, test_badge,
		test_ui_keys, test_screen_cards, test_screen_quiz, test_screen_order, test_screen_home_progress,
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
	var n: int = HCM.count()
	if n < 15 or n > 20:
		e.append("need 15-20 cards, have %d" % n)
	if HCM.parts().size() != 3:
		e.append("need three parts")
	for p in HCM.parts():
		if HCM.part_cards(int(p["id"])).size() < 3:
			e.append("part %s has too few cards" % p["id"])
	return e


func test_data_valid() -> Array:
	var e: Array = []
	if _episode_ids().is_empty() or _people_ids().is_empty():
		e.append("episode or people list could not be read")
	e.append_array(HCM.problems(_episode_ids(), _people_ids()))
	return e


func test_sources_and_notes() -> Array:
	var e: Array = []
	var labels := {}
	for c in HCM.cards():
		var id := str(c["id"])
		var uniq := {}
		for s in c["sources"]:
			if str(s).strip_edges() == "":
				e.append(id + ": empty source")
			uniq[str(s)] = true
		if uniq.size() < 2:
			e.append(id + ": the sources must be different")
		labels[str(c["label"])] = true
		if str(c["label"]) != "true" and not c.has("note"):
			e.append(id + ": a non-verified label needs a note")
		for lang in ["vi", "en"]:
			var t: String = str(c["what"][lang]) + str(c["why"][lang])
			if t.contains("\u2764") or t.contains("!"):
				e.append("%s: neutral tone, no exclamation marks (%s)" % [id, lang])
	if not labels.has("true") or not labels.has("disputed"):
		e.append("need both labels in use")
	return e


func test_key_dates() -> Array:
	var e: Array = []
	var want := {"saigon_1911": [1911, 6], "versailles_1919": [1919, 6], "tours_1920": [1920, 12], "hongkong_1930": [1930, 2],
		"pacbo_1941": [1941, 1], "independence_1945": [1945, 9], "death_1969": [1969, 9], "birth": [1890, 5], "geneva_1954": [1954, 7]}
	for id in want:
		var c: Dictionary = HCM.find(id)
		if c.is_empty():
			e.append("missing card " + id)
			continue
		if int(c["year"]) != int(want[id][0]) or int(c["month"]) != int(want[id][1]):
			e.append("%s: wrong year or month" % id)
	if not str(HCM.find("saigon_1911")["year_label"]["vi"]).contains("5/6/1911"):
		e.append("departure date 5/6/1911 must be on the card")
	if not str(HCM.find("pacbo_1941")["year_label"]["vi"]).contains("28/1/1941"):
		e.append("return date 28/1/1941 must be on the card")
	if str(HCM.find("birth")["label"]) != "disputed":
		e.append("birth year is debated and must be labelled so")
	if str(HCM.find("hue_1908")["label"]) != "disputed":
		e.append("the 1908 story is debated and must be labelled so")
	return e


func test_names_by_period() -> Array:
	var e: Array = []
	var expect := {"birth": "Nguyễn Sinh Cung", "saigon_1911": "Văn Ba", "versailles_1919": "Nguyễn Ái Quốc",
		"pacbo_1941": "Nguyễn Ái Quốc", "independence_1945": "Hồ Chí Minh", "death_1969": "Hồ Chí Minh"}
	for id in expect:
		if not str(HCM.find(id)["name_used"]["vi"]).contains(str(expect[id])):
			e.append("%s should use the name %s" % [id, expect[id]])
	return e


func _opt_key(q: Dictionary, o: Variant) -> String:
	return str(o) if str(q["kind"]) == "year" else HCM.place_key(str(o))


func test_quiz_options() -> Array:
	var e: Array = []
	for seed in 300:
		var qs: Array = HCM.make_quiz(seed, 8)
		if qs.size() != 8:
			e.append("seed %d: expected 8 questions" % seed)
			continue
		var answers := {}
		var kinds := {}
		for q in qs:
			var opts: Array = q["options"]
			var uniq := {}
			for o in opts:
				uniq[_opt_key(q, o)] = true
			if opts.size() != 4 or uniq.size() != 4:
				e.append("seed %d: options are not 4 distinct (%s)" % [seed, opts])
			if int(q["answer"]) < 0 or int(q["answer"]) >= opts.size():
				e.append("seed %d: no answer index" % seed)
				continue
			var c: Dictionary = HCM.find(str(q["id"]))
			var right: String = str(int(c["year"])) if str(q["kind"]) == "year" else HCM.place_key(str(q["id"]))
			if _opt_key(q, opts[int(q["answer"])]) != right:
				e.append("seed %d: answer index is wrong" % seed)
			if str(q["kind"]) == "year" and not bool(c["quiz_year"]):
				e.append("%s is not allowed in a year question" % q["id"])
			if str(q["kind"]) == "place" and not bool(c["quiz_place"]):
				e.append("%s is not allowed in a place question" % q["id"])
			answers[str(q["id"])] = true
			kinds[str(q["kind"])] = true
		if answers.size() != 8:
			e.append("seed %d: cards repeat inside one round" % seed)
		if e.size() > 12:
			break
	var seen_kinds := {}
	for seed in 20:
		for q in HCM.make_quiz(seed, 8):
			seen_kinds[str(q["kind"])] = true
	if seen_kinds.size() != 2:
		e.append("rounds should mix year and place questions")
	return e


## A question's wording must not give the answer away.
func test_quiz_no_leaks() -> Array:
	var e: Array = []
	for c in HCM.cards():
		var qt: Variant = c["qtitle"] if c.has("qtitle") else c["title"]
		for lang in ["vi", "en"]:
			var t := str(qt[lang]).to_lower()
			if bool(c["quiz_year"]) and t.contains(str(int(c["year"]))):
				e.append("%s: question text contains the year" % c["id"])
			if bool(c["quiz_place"]):
				var pl := str(c["place_short"][lang]).to_lower()
				if pl != "" and t.contains(pl):
					e.append("%s: question text contains the place (%s)" % [c["id"], lang])
	return e


func test_quiz_deterministic() -> Array:
	var e: Array = []
	if var_to_str(HCM.make_quiz(7, 8)) != var_to_str(HCM.make_quiz(7, 8)):
		e.append("the same seed must give the same quiz")
	var differs := false
	for s in range(1, 20):
		if var_to_str(HCM.make_quiz(s, 8)) != var_to_str(HCM.make_quiz(s + 1, 8)):
			differs = true
	if not differs:
		e.append("different seeds should give different quizzes")
	if var_to_str(HCM.make_order(5, 5)) != var_to_str(HCM.make_order(5, 5)):
		e.append("the same seed must give the same order round")
	return e


func test_order_rounds() -> Array:
	var e: Array = []
	for seed in 300:
		var o: Dictionary = HCM.make_order(seed, 5)
		var shown: Array = o["ids"]
		var srt: Array = o["sorted"]
		var years := {}
		for id in shown:
			years[int(HCM.find(str(id))["year"])] = true
			if not bool(HCM.find(str(id)).get("order", true)):
				e.append("seed %d: %s is not allowed in the order game" % [seed, id])
		if shown.size() != 5 or years.size() != 5:
			e.append("seed %d: need 5 cards from 5 different years" % seed)
		var a := shown.duplicate()
		var b := srt.duplicate()
		a.sort()
		b.sort()
		if a != b:
			e.append("seed %d: same cards, different order expected" % seed)
		if shown == srt:
			e.append("seed %d: the shown order must differ from the answer" % seed)
		for i in range(1, srt.size()):
			if HCM.key_of(str(srt[i - 1])) >= HCM.key_of(str(srt[i])):
				e.append("seed %d: sorted list is not chronological" % seed)
		if e.size() > 10:
			break
	var o2: Dictionary = HCM.make_order(1, 5)
	if not HCM.order_ok(o2["sorted"], 0, str(o2["sorted"][0])) or HCM.order_ok(o2["sorted"], 0, str(o2["sorted"][1])):
		e.append("order_ok should accept only the earliest remaining card")
	return e


func test_badge() -> Array:
	var e: Array = []
	var n: int = HCM.count()
	if HCM.badge_level(0, n) != 0 or HCM.badge_level(4, n) != 0:
		e.append("no badge before 5 cards")
	if HCM.badge_level(5, n) != 1:
		e.append("level 1 at 5 cards")
	if HCM.badge_level((n + 1) / 2, n) != 2:
		e.append("level 2 at half")
	if HCM.badge_level(n, n) != 3 or HCM.badge_level(n - 1, n) != 2:
		e.append("level 3 only when all are read")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/ho_chi_minh.json"))
	for k in d:
		if not str(k).begins_with("hcm_"):
			e.append("key without hcm_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/ho_chi_minh.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(hcm_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["hcm_badge_0", "hcm_badge_1", "hcm_badge_2", "hcm_badge_3", "hcm_label_true", "hcm_label_disputed", "hcm_btn", "hcm_q_year", "hcm_q_place"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/ho_chi_minh.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_cards() -> Array:
	var e: Array = []
	_save.set_v("hcm_seen", {})
	var n: Control = await _open({})
	for c in HCM.cards():
		n.show_card(str(c["id"]))
		await process_frame
	if n.seen_count() != HCM.count():
		e.append("opening every card should mark all as read, got %d" % n.seen_count())
	n.show_home()
	await process_frame
	await _close(n)
	var m: Control = await _open({"id": "tours_1920"})
	if int(m.seen_count()) != HCM.count():
		e.append("seen count survives a new screen")
	await _close(m)
	return e


func test_screen_quiz() -> Array:
	var e: Array = []
	_save.set_v("hcm_quiz_best", 0)
	_save.set_v("hcm_quiz_runs", 0)
	var n: Control = await _open({"seed": 3})
	n.start_quiz()
	for i in 8:
		var q: Dictionary = n._quiz[n._qi]
		n._answer(int(q["answer"]) if i != 2 else (int(q["answer"]) + 1) % 4)
		n._answer(int(q["answer"]))   # a second answer is ignored
		n._next_question()
		await process_frame
	if n._qscore != 7:
		e.append("score %d (expected 7)" % n._qscore)
	if int(_save.get_v("hcm_quiz_best", 0)) != 7 or int(_save.get_v("hcm_quiz_runs", 0)) != 1:
		e.append("quiz result is not saved")
	await _close(n)
	return e


func test_screen_order() -> Array:
	var e: Array = []
	_save.set_v("hcm_order_best", -1)
	var n: Control = await _open({"seed": 9})
	n.start_order()
	var srt: Array = n._order["sorted"]
	n._pick_order(str(srt[1]))   # not the earliest
	if n._owrong != 1 or n._placed != 0:
		e.append("a wrong pick counts as a mistake and places nothing")
	for id in srt:
		n._pick_order(str(id))
		await process_frame
	if n._placed != srt.size():
		e.append("all cards should be placed")
	if int(_save.get_v("hcm_order_best", -1)) != 1:
		e.append("fewest mistakes should be saved as 1, got %s" % _save.get_v("hcm_order_best", -1))
	await _close(n)
	return e


func test_screen_home_progress() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	_save.set_v("hcm_seen", {"birth": true, "not_a_card": true})
	if n.seen_count() != 1:
		e.append("unknown ids in a save must not count")
	_save.set_v("hcm_seen", "garbage")
	if n.seen_count() != 0:
		e.append("a damaged save value must not crash")
	n.show_home()
	await process_frame
	await _close(n)
	return e
