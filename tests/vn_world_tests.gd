extends SceneTree
## Headless tests for "Viet Nam va the gioi" (src/core/vn_world.gd, src/data/vn_world.json, src/ui/vn_world.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/vn_world_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var VW: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	VW = load("res://src/core/vn_world.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_vn_world_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_sources_and_languages, test_key_events, test_order_after_sort,
		test_org_clues, test_order_quiz, test_org_quiz, test_deterministic, test_badge, test_ui_keys,
		test_screen_events, test_screen_order_quiz, test_screen_org_quiz, test_screen_cards, test_screen_home,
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
	var n: int = VW.count()
	if n < 20 or n > 30:
		e.append("need 20-30 events, have %d" % n)
	if VW.periods().size() < 4:
		e.append("need several periods")
	for p in VW.periods():
		if VW.period_events(str(p["id"])).is_empty():
			e.append("empty period " + str(p["id"]))
	if VW.orgs().size() < 8:
		e.append("need at least 8 organisations")
	if VW.terms().size() < 12:
		e.append("need at least 12 terms")
	return e


func test_data_valid() -> Array:
	var e: Array = []
	if _episode_ids().is_empty() or _people_ids().is_empty():
		e.append("episode or people list could not be read")
	e.append_array(VW.problems(_episode_ids(), _people_ids()))
	return e


func test_sources_and_languages() -> Array:
	var e: Array = []
	var lists: Array = []
	for ev in VW.events():
		lists.append([str(ev["id"]), ev["sources"]])
	for o in VW.orgs():
		lists.append(["org " + str(o["id"]), o["sources"]])
	for t in VW.terms():
		lists.append(["term " + str(t["id"]), t["sources"]])
	for x in lists:
		var uniq := {}
		for s in x[1]:
			if str(s).strip_edges() == "":
				e.append(str(x[0]) + ": empty source")
			uniq[str(s)] = true
		if uniq.size() < 2:
			e.append(str(x[0]) + ": two different sources needed")
	var labels := {}
	for ev in VW.events():
		labels[str(ev["label"])] = true
		# English text must not contain Vietnamese letters
		for k in ["title", "what", "why", "date"]:
			if _has_viet(str(ev[k]["en"])):
				e.append("%s: en %s contains Vietnamese letters" % [ev["id"], k])
	for l in ["true", "note"]:
		if not labels.has(l):
			e.append("no entry with label " + l)
	return e


func _has_viet(s: String) -> bool:
	var rx := RegEx.new()
	rx.compile("[àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ]")
	return rx.search(s.to_lower()) != null


## The curriculum dates the brief asks for must be present and exact.
func test_key_events() -> Array:
	var e: Array = []
	var want := {
		"independence_1945": 1945, "geneva_1954": 1954, "paris_1973": 1973, "un_1977": 1977,
		"doimoi_1986": 1986, "asean_1995": 1995, "us_1995": 1995, "apec_1998": 1998, "wto_2007": 2007,
		"unsc_2008": 2008, "unsc_2020": 2020, "cptpp_2019": 2019, "evfta_2020": 2020,
	}
	for id in want:
		var ev: Dictionary = VW.find(id)
		if ev.is_empty():
			e.append("missing event " + id)
		elif int(ev["year"]) != int(want[id]):
			e.append("%s: year %s, expected %s" % [id, ev["year"], want[id]])
	if str(VW.find("un_1977")["date"]["vi"]) != "20/9/1977":
		e.append("UN admission date")
	if str(VW.find("asean_1995")["date"]["vi"]) != "28/7/1995":
		e.append("ASEAN date")
	if str(VW.find("wto_2007")["date"]["vi"]) != "11/1/2007":
		e.append("WTO date")
	if int(VW.find("doimoi_1986")["sort"]) != 19861215:
		e.append("Doi moi sort key")
	return e


func test_order_after_sort() -> Array:
	var e: Array = []
	var prev := 0
	for ev in VW.events():
		if int(ev["sort"]) < prev:
			e.append("events are not in time order at " + str(ev["id"]))
		prev = int(ev["sort"])
	# periods are in time order too: no event of an earlier period after a later period
	var pidx := {}
	for i in VW.periods().size():
		pidx[str(VW.periods()[i]["id"])] = i
	var last := 0
	for ev in VW.events():
		var pi: int = pidx[str(ev["period"])]
		if pi < last:
			e.append("period order broken at " + str(ev["id"]))
		last = pi
	return e


func test_org_clues() -> Array:
	var e: Array = []
	for o in VW.orgs():
		for lang in ["vi", "en"]:
			var full := str(o["name"][lang])
			var main := full.get_slice(" (", 0).strip_edges().to_lower()
			var clue := str(o["clue"][lang]).to_lower()
			if clue.contains(main):
				e.append("%s: %s clue contains the name" % [o["id"], lang])
			if full.contains("("):
				var abbr := full.get_slice("(", 1).trim_suffix(")").strip_edges().to_lower()
				if abbr != "" and _has_word(clue, abbr):
					e.append("%s: %s clue contains the abbreviation %s" % [o["id"], lang, abbr])
		if _has_viet(str(o["name"]["en"])) or _has_viet(str(o["clue"]["en"])):
			e.append("%s: en text has Vietnamese letters" % o["id"])
	return e


func _has_word(hay: String, needle: String) -> bool:
	var from := 0
	while true:
		var i := hay.find(needle, from)
		if i < 0:
			return false
		var before_ok := i == 0 or not (hay[i - 1].is_valid_identifier() or hay[i - 1].to_upper() != hay[i - 1].to_lower())
		var j := i + needle.length()
		var after_ok := j >= hay.length() or not (hay[j].is_valid_identifier() or hay[j].to_upper() != hay[j].to_lower())
		if before_ok and after_ok:
			return true
		from = i + 1
	return false


func test_order_quiz() -> Array:
	var e: Array = []
	for seed in 400:
		var qs: Array = VW.make_order_quiz(seed, 8)
		if qs.size() != 8:
			e.append("seed %d: expected 8 questions, got %d" % [seed, qs.size()])
			continue
		var answers := {}
		for q in qs:
			var opts: Array = q["options"]
			var uniq := {}
			var years := {}
			for o in opts:
				uniq[str(o)] = true
				var ev: Dictionary = VW.find(str(o))
				if ev.is_empty():
					e.append("seed %d: unknown option %s" % [seed, o])
					continue
				years[int(ev["year"])] = true
			if opts.size() != 4 or uniq.size() != 4:
				e.append("seed %d: options are not 4 distinct (%s)" % [seed, opts])
			if years.size() != 4:
				e.append("seed %d: options must have 4 different years (%s)" % [seed, opts])
			if str(opts[int(q["answer"])]) != str(q["id"]):
				e.append("seed %d: answer index is wrong" % seed)
			var ay := int(VW.find(str(q["id"]))["year"])
			for o in opts:
				if str(o) != str(q["id"]) and int(VW.find(str(o))["year"]) <= ay:
					e.append("seed %d: %s is not the earliest option" % [seed, q["id"]])
			if str(VW.in_time_order(opts)[0]) != str(q["id"]):
				e.append("seed %d: in_time_order disagrees with the answer" % seed)
			answers[str(q["id"])] = true
		if answers.size() != 8:
			e.append("seed %d: answers repeat inside one round" % seed)
		if e.size() > 12:
			break
	return e


func test_org_quiz() -> Array:
	var e: Array = []
	for seed in 400:
		var qs: Array = VW.make_org_quiz(seed, 8)
		if qs.size() != 8:
			e.append("seed %d: expected 8 questions" % seed)
			continue
		var answers := {}
		for q in qs:
			var opts: Array = q["options"]
			var uniq := {}
			for o in opts:
				uniq[str(o)] = true
				if VW.find_org(str(o)).is_empty():
					e.append("seed %d: unknown org option %s" % [seed, o])
			if opts.size() != 4 or uniq.size() != 4:
				e.append("seed %d: options are not 4 distinct (%s)" % [seed, opts])
			if str(opts[int(q["answer"])]) != str(q["id"]):
				e.append("seed %d: answer index is wrong" % seed)
			answers[str(q["id"])] = true
		if answers.size() != 8:
			e.append("seed %d: answers repeat inside one round" % seed)
		if e.size() > 12:
			break
	return e


func test_deterministic() -> Array:
	var e: Array = []
	if var_to_str(VW.make_order_quiz(7, 8)) != var_to_str(VW.make_order_quiz(7, 8)):
		e.append("the same seed must give the same order quiz")
	if var_to_str(VW.make_org_quiz(7, 8)) != var_to_str(VW.make_org_quiz(7, 8)):
		e.append("the same seed must give the same org quiz")
	if var_to_str(VW.card_order(7)) != var_to_str(VW.card_order(7)):
		e.append("the same seed must give the same card order")
	var d1 := false
	var d2 := false
	for s in range(1, 20):
		if var_to_str(VW.make_order_quiz(s, 8)) != var_to_str(VW.make_order_quiz(s + 1, 8)):
			d1 = true
		if var_to_str(VW.make_org_quiz(s, 8)) != var_to_str(VW.make_org_quiz(s + 1, 8)):
			d2 = true
	if not d1 or not d2:
		e.append("different seeds should give different quizzes")
	var co: Array = VW.card_order(3)
	if co.size() != VW.terms().size():
		e.append("the deck must hold every term once")
	return e


func test_badge() -> Array:
	var e: Array = []
	var n: int = VW.count()
	if VW.badge_level(0, n) != 0 or VW.badge_level(5, n) != 0:
		e.append("no badge before 6 events")
	if VW.badge_level(6, n) != 1:
		e.append("level 1 at 6 events")
	if VW.badge_level((n + 1) / 2, n) != 2:
		e.append("level 2 at half")
	if VW.badge_level(n, n) != 3 or VW.badge_level(n - 1, n) != 2:
		e.append("level 3 only when all are read")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/vn_world.json"))
	for k in d:
		if not str(k).begins_with("vw_"):
			e.append("key without vw_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/vn_world.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(vw_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	# keys built with the quiz prefix
	for p in ["vw_o_", "vw_g_"]:
		for s in ["title", "num", "score", "ok", "no", "next", "finish", "result", "best", "again"]:
			if not d.has(p + s):
				e.append("missing " + p + s)
	for k in ["vw_badge_0", "vw_badge_1", "vw_badge_2", "vw_badge_3", "vw_label_true", "vw_label_note", "vw_btn", "vw_menu_title", "vw_blurb"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/vn_world.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_events() -> Array:
	var e: Array = []
	_save.set_v("vw_seen", {})
	var n: Control = await _open({})
	for p in VW.periods():
		n.show_period(str(p["id"]))
		await process_frame
	for ev in VW.events():
		n.show_event(str(ev["id"]))
		await process_frame
	if n.seen_count() != VW.count():
		e.append("opening every event should mark all as read, got %d" % n.seen_count())
	n.show_home()
	await process_frame
	await _close(n)
	var m: Control = await _open({"id": "un_1977"})
	if int(m.seen_count()) != VW.count():
		e.append("seen count survives a new screen")
	await _close(m)
	var k: Control = await _open({"period": "p4"})
	await _close(k)
	return e


func test_screen_order_quiz() -> Array:
	var e: Array = []
	_save.set_v("vw_order_best", 0)
	_save.set_v("vw_order_runs", 0)
	var n: Control = await _open({"seed": 3, "mode": "order"})
	var total := 0
	for i in 8:
		var q: Dictionary = n._quiz[n._qi]
		n._answer(int(q["answer"]))
		total += 1
		n._next_question()
		await process_frame
	if n._qscore != total or total != 8:
		e.append("score %d (expected 8)" % n._qscore)
	if int(_save.get_v("vw_order_best", 0)) != 8 or int(_save.get_v("vw_order_runs", 0)) != 1:
		e.append("order quiz result is not saved")
	n.start_quiz("order")
	var q0: Dictionary = n._quiz[0]
	n._answer((int(q0["answer"]) + 1) % 4)
	n._answer(int(q0["answer"]))
	if n._qscore != 0:
		e.append("a wrong answer scores nothing and cannot be corrected")
	await _close(n)
	return e


func test_screen_org_quiz() -> Array:
	var e: Array = []
	_save.set_v("vw_org_best", 0)
	_save.set_v("vw_org_runs", 0)
	var n: Control = await _open({"seed": 5, "mode": "org"})
	for i in 8:
		var q: Dictionary = n._quiz[n._qi]
		if i == 0:
			n._answer((int(q["answer"]) + 1) % 4)   # one mistake
		else:
			n._answer(int(q["answer"]))
		n._next_question()
		await process_frame
	if n._qscore != 7:
		e.append("score %d (expected 7)" % n._qscore)
	if int(_save.get_v("vw_org_best", 0)) != 7 or int(_save.get_v("vw_org_runs", 0)) != 1:
		e.append("org quiz result is not saved")
	await _close(n)
	return e


func test_screen_cards() -> Array:
	var e: Array = []
	_save.set_v("vw_cards_known", {})
	var n: Control = await _open({"seed": 2, "mode": "cards"})
	var total: int = n._deck.size()
	if total != VW.terms().size():
		e.append("deck size")
	# first card: not remembered -> goes to the end of the deck
	n._flip()
	n._rate(false)
	if n._deck.size() != total + 1 or n.known_count() != 0:
		e.append("a card marked 'again' returns to the end of the deck")
	while n._ci < n._deck.size():
		n._flip()
		n._rate(true)
		await process_frame
	if n.known_count() != total:
		e.append("all terms should end up known, got %d" % n.known_count())
	n._reset_cards()
	if n.known_count() != 0:
		e.append("reset clears card progress")
	await _close(n)
	return e


func test_screen_home() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	_save.set_v("vw_seen", {"un_1977": true, "not_an_event": true})
	if n.seen_count() != 1:
		e.append("unknown ids in a save must not count")
	_save.set_v("vw_seen", "garbage")
	if n.seen_count() != 0:
		e.append("a damaged save value must not crash")
	_save.set_v("vw_cards_known", 12)
	if n.known_count() != 0:
		e.append("a damaged card save must not crash")
	n.show_home()
	await process_frame
	await _close(n)
	return e
