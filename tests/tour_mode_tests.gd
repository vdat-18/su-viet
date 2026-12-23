extends SceneTree
## Headless tests for the guided tour (src/core/tour_mode.gd, src/ui/tour_mode.gd, src/data/tour_mode.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/tour_mode_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var TM: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	TM = load("res://src/core/tour_mode.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_tour_mode_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_every_episode, test_stops_reference_data, test_stops_deterministic, test_quiz_distinct, test_quiz_deterministic,
		test_quiz_no_giveaway, test_badge_tier, test_ui_keys, test_screen_tour, test_screen_quiz_and_save, test_screen_damaged_save, test_place_clues_match_period,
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


func _ok(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""


func test_every_episode() -> Array:
	var e: Array = []
	var skipped: Dictionary = TM.skipped()
	var tours: Array = TM.tour_ids()
	if tours.size() + skipped.size() != root.get_node("Data").episodes.size():
		e.append("every episode is either toured or skipped with a reason")
	for id in skipped:
		if str(skipped[id]) == "":
			e.append("skip without a reason: " + str(id))
	if tours.size() < 30:
		e.append("expected most episodes to have a tour, got %d" % tours.size())
	for id in tours:
		var s: Array = TM.stops(str(id))
		if s.size() < TM.MIN_STOPS or s.size() > TM.MAX_STOPS:
			e.append("%s: %d stops" % [id, s.size()])
		if str(s[0]["type"]) != "open" or str(s[s.size() - 1]["type"]) != "why":
			e.append("%s: first stop is the opening, last is why it mattered" % id)
		for st in s:
			for k in ["title", "text"]:
				if not _ok(st[k]):
					e.append("%s: stop %s lacks vi/en %s" % [id, st["ref"], k])
	# grouping by era covers all tours once
	var n := 0
	for g in TM.eras():
		n += (g["ids"] as Array).size()
		if not _ok(g["era"]):
			e.append("era without vi/en")
	if n != tours.size():
		e.append("era groups must cover every tour once")
	return e


func test_stops_reference_data() -> Array:
	var e: Array = []
	for id in TM.tour_ids():
		var ep: Dictionary = root.get_node("Data").episode(str(id))
		var card_ids := {}
		for c in ep["codex"]:
			card_ids[str(c["id"])] = c
		var seen := {}
		for st in TM.stops(str(id)):
			var key := str(st["type"]) + ":" + str(st["ref"])
			if seen.has(key):
				e.append("%s: duplicate stop %s" % [id, key])
			seen[key] = true
			match str(st["type"]):
				"card":
					if not card_ids.has(str(st["ref"])):
						e.append("%s: card %s is not in this episode" % [id, st["ref"]])
					elif str(card_ids[str(st["ref"])].get("kind", "")) == "fiction":
						e.append("%s: fiction card in the tour" % id)
				"person":
					var p: Dictionary = TM.find_person(str(st["ref"]))
					if p.is_empty() or str(p["episode"]) != str(id):
						e.append("%s: person %s missing or from another episode" % [id, st["ref"]])
				"place":
					var pl: Dictionary = TM.find_place(str(st["ref"]))
					if pl.is_empty() or not (pl["episodes"] as Array).has(str(id)):
						e.append("%s: place %s missing or not in this episode" % [id, st["ref"]])
				"open", "why":
					if str(st["ref"]) != str(id):
						e.append("%s: bad ref on %s" % [id, st["type"]])
				_:
					e.append("%s: unknown stop type %s" % [id, st["type"]])
			var art := str(st.get("art", ""))
			if art != "" and not (ResourceLoader.exists("res://assets/art/%s.webp" % art) or ResourceLoader.exists("res://assets/art/%s.png" % art)):
				e.append("%s: art %s does not exist" % [id, art])
	return e


func test_stops_deterministic() -> Array:
	var e: Array = []
	var a := JSON.stringify(TM.stops("ep11_bachdang938"))
	var b := JSON.stringify(TM._build("ep11_bachdang938"))
	if a != b:
		e.append("same input, same stops")
	if TM.stops("no_such_episode") != []:
		e.append("unknown episode has no stops")
	return e


func test_quiz_distinct() -> Array:
	var e: Array = []
	var short := 0
	for id in TM.tour_ids():
		for seed in [1, 2, 3]:
			var qs: Array = TM.make_quiz(str(id), seed, 3)
			if qs.size() < 3:
				short += 1
				e.append("%s seed %d: only %d questions" % [id, seed, qs.size()])
				continue
			var stops_used := {}
			for q in qs:
				if stops_used.has(int(q["stop"])):
					e.append("%s: two questions about one stop" % id)
				stops_used[int(q["stop"])] = true
				var opts: Array = q["options"]
				if opts.size() != 4:
					e.append("%s: %d options" % [id, opts.size()])
				var seen := {}
				for o in opts:
					if not _ok(o):
						e.append("%s: option without vi/en" % id)
					for l in ["vi", "en"]:
						var k: String = str(l) + root.get_node("Loc").fold(str(o[l]))
						if seen.has(k):
							e.append("%s: duplicate option %s" % [id, o[l]])
						seen[k] = true
				var ans: int = int(q["answer"])
				if ans < 0 or ans >= opts.size():
					e.append("%s: answer index out of range" % id)
					continue
				var st: Dictionary = TM.stops(str(id))[int(q["stop"])]
				if str(opts[ans]["vi"]) != str(st["title"]["vi"]):
					e.append("%s: the right option must be the stop's own title" % id)
				if not _ok(q["prompt"]) or not _ok(q["explain"]):
					e.append("%s: question needs vi/en prompt and explanation" % id)
	return e


func test_quiz_deterministic() -> Array:
	var e: Array = []
	if JSON.stringify(TM.make_quiz("ep02_aduongvuong", 7, 3)) != JSON.stringify(TM.make_quiz("ep02_aduongvuong", 7, 3)):
		e.append("same seed, same quiz")
	var differs := false
	for s in range(1, 12):
		if JSON.stringify(TM.make_quiz("ep11_bachdang938", s, 3)) != JSON.stringify(TM.make_quiz("ep11_bachdang938", 1, 3)):
			differs = true
	if not differs:
		e.append("seeds should vary the quiz")
	if not TM.make_quiz("nope", 1, 3).is_empty():
		e.append("unknown episode gives no quiz")
	return e


func test_quiz_no_giveaway() -> Array:
	var e: Array = []
	for id in TM.tour_ids():
		for q in TM.make_quiz(str(id), 5, 3):
			for i in (q["options"] as Array).size():
				if i != int(q["answer"]) and TM.leaks(q["options"][i], q["prompt"]):
					e.append("%s: a wrong option is named in the question" % id)
			if TM.leaks(q["options"][int(q["answer"])], q["prompt"]):
				e.append("%s: the answer is named in the question" % id)
	return e


func test_badge_tier() -> Array:
	var e: Array = []
	if TM.badge_level(0, 40) != 0 or TM.badge_level(3, 40) != 1 or TM.badge_level(20, 40) != 2 or TM.badge_level(40, 40) != 3 or TM.badge_level(39, 40) != 2:
		e.append("badge levels")
	if TM.tier(3, 3) != 2 or TM.tier(2, 3) != 1 or TM.tier(0, 3) != 0:
		e.append("friendly tiers")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/tour_mode.json"))
	for k in d:
		if not str(k).begins_with("tm_"):
			e.append("key without tm_ prefix: %s" % k)
		if not _ok(d[k]):
			e.append("empty text in %s" % k)
	# keys that another feature file already owns (colouring uses tm_title, tm_next, tm_done ...)
	for f in DirAccess.get_files_at("res://src/data/ui"):
		if f == "tour_mode.json" or not f.ends_with(".json"):
			continue
		var other: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
		if other is Dictionary:
			for k in d:
				if (other as Dictionary).has(k):
					e.append("key %s also defined in %s" % [k, f])
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/tour_mode.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(tm_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for t in ["open", "place", "person", "card", "why"]:
		if not d.has("tm_t_type_" + t):
			e.append("missing type label " + t)
	for k in ["tm_btn", "tm_t_badge_0", "tm_t_badge_3", "tm_t_q_person", "tm_t_q_place", "tm_t_q_card", "tm_t_r_t0", "tm_t_r_t2"]:
		if not d.has(k):
			e.append("missing " + k)
	for k in ["tm_t_q_person", "tm_t_q_place", "tm_t_q_card", "tm_t_progress", "tm_t_stop_of"]:
		if str(d[k]["vi"]).count("%") != str(d[k]["en"]).count("%"):
			e.append("placeholder mismatch in " + k)
	# the colouring screen's own strings must still win
	if root.get_node("Loc").t("tm_title") != "Tô màu":
		e.append("tm_title must still belong to colouring")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/tour_mode.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_tour() -> Array:
	var e: Array = []
	_save.set_v("tm_tour_done", {})
	var n: Control = await _open({"seed": 3})
	n.show_home()
	await process_frame
	for id in TM.tour_ids():
		n.start_tour(str(id), 0)
		var total: int = TM.stops(str(id)).size()
		for i in total:
			n.show_stop(i)
			await process_frame
		if n._si != total - 1:
			e.append("%s: walked to the last stop" % id)
		n.show_stop(-4)
		if n._si != 0:
			e.append("stop index is clamped below")
		n.show_stop(999)
		if n._si != total - 1:
			e.append("stop index is clamped above")
	if n.done_count() != 0:
		e.append("walking the stops alone is not a finished tour")
	await _close(n)
	var m: Control = await _open({"ep": "ep04_haibatrung", "stop": 2})
	if m._si != 2 or m._ep != "ep04_haibatrung":
		e.append("direct open on a stop")
	await _close(m)
	var bad: Control = await _open({"ep": "nope"})
	if bad._view != "home":
		e.append("unknown episode opens the picker")
	await _close(bad)
	return e


func test_screen_quiz_and_save() -> Array:
	var e: Array = []
	_save.set_v("tm_tour_done", {})
	_save.set_v("tm_tour_best", {})
	var n: Control = await _open({"ep": "ep11_bachdang938", "seed": 5})
	n.start_quiz()
	if n._quiz.size() != 3:
		e.append("three questions")
		await _close(n)
		return e
	# first: wrong on purpose, then correct; a second press on a locked question does nothing
	var q0: Dictionary = n._quiz[0]
	n._answer((int(q0["answer"]) + 1) % 4)
	n._answer(int(q0["answer"]))
	if n._qcorrect != 0:
		e.append("a wrong answer is allowed and cannot be changed")
	n._next_question()
	n._answer(int(n._quiz[1]["answer"]))
	n._next_question()
	await process_frame
	n._answer(int(n._quiz[2]["answer"]))
	n._next_question()
	await process_frame
	if n._view != "result" or n._qcorrect != 2:
		e.append("result after three answers, got %s %d" % [n._view, n._qcorrect])
	var done: Dictionary = _save.get_v("tm_tour_done", {})
	if not done.has("ep11_bachdang938") or int((_save.get_v("tm_tour_best", {}) as Dictionary).get("ep11_bachdang938", -1)) != 2:
		e.append("finish is saved")
	if n.done_count() != 1:
		e.append("done count 1")
	# a worse run never lowers the best
	n.start_tour("ep11_bachdang938", 0)
	n.start_quiz()
	for i in 3:
		n._answer((int(n._quiz[n._qi]["answer"]) + 1) % 4)
		n._next_question()
	if int((_save.get_v("tm_tour_best", {}) as Dictionary)["ep11_bachdang938"]) != 2:
		e.append("best never goes down")
	n.show_home()
	await process_frame
	await _close(n)
	var q: Control = await _open({"ep": "ep02_aduongvuong", "mode": "quiz", "seed": 1})
	if q._view != "quiz":
		e.append("mode quiz opens the quiz")
	await _close(q)
	return e


func test_place_clues_match_period() -> Array:
	var e: Array = []
	var cfg: Dictionary = TM._cfg
	for key in (cfg.get("place_clues", {}) as Dictionary):
		var parts: PackedStringArray = str(key).split("|")
		var got := false
		for st in TM.stops(parts[0]):
			if str(st["type"]) == "place" and str(st["ref"]) == parts[1]:
				got = true
				if str(st["text"]["vi"]) != str(cfg["place_clues"][key]["vi"]):
					e.append("%s: place clue override not used" % key)
		if not got:
			e.append("%s: override has no matching place stop" % key)
	for key in (cfg.get("skip_places", []) as Array):
		var parts2: PackedStringArray = str(key).split("|")
		for st in TM.stops(parts2[0]):
			if str(st["type"]) == "place" and str(st["ref"]) == parts2[1]:
				e.append("%s: skipped place still shown" % key)
	# the known mismatches must never show the generic clue again
	for st in TM.stops("ep26_thongnhat1975"):
		if str(st["type"]) == "place" and str(st["text"]["vi"]).contains("1911"):
			e.append("ep26 shows the 1911 clue")
	for st in TM.stops("ep13_lehoan981"):
		if str(st["type"]) == "place" and str(st["text"]["vi"]).contains("1427"):
			e.append("ep13 shows the 1427 clue")
	return e


func test_screen_damaged_save() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	_save.set_v("tm_tour_done", "garbage")
	_save.set_v("tm_tour_best", 12)
	if n.done_count() != 0:
		e.append("damaged save value must not count or crash")
	_save.set_v("tm_tour_done", {"ep02_aduongvuong": true, "not_an_episode": true})
	if n.done_count() != 1:
		e.append("unknown ids do not count")
	n.show_home()
	await process_frame
	n.start_tour("ep02_aduongvuong", 0)
	n.start_quiz()
	for i in n._quiz.size():
		n._answer(0)
		n._next_question()
	await process_frame
	await _close(n)
	return e
