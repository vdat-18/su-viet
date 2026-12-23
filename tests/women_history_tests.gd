extends SceneTree
## Headless tests for "Phu nu trong lich su Viet Nam" (src/core/women_history.gd, src/data/women_history.json,
## src/ui/women_history.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/women_history_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var WH: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	WH = load("res://src/core/women_history.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_women_history_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_sources_and_languages, test_no_name_in_clues, test_pairs,
		test_quiz_options, test_quiz_deterministic, test_match_rounds, test_points_and_badge,
		test_ui_keys, test_screen_profiles, test_screen_quiz, test_screen_match, test_screen_home_progress,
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
	var n: int = WH.count()
	if n < 28 or n > 36:
		e.append("need 28-36 women, have %d" % n)
	if WH.eras().size() < 4:
		e.append("need several eras")
	for er in WH.eras():
		if WH.era_women(str(er["id"])).is_empty():
			e.append("empty era " + str(er["id"]))
	return e


func test_data_valid() -> Array:
	var e: Array = []
	if _episode_ids().is_empty() or _people_ids().is_empty():
		e.append("episode or people list could not be read")
	e.append_array(WH.problems(_episode_ids(), _people_ids()))
	var names := {}
	for w in WH.women():
		var nm := str(w["name"]["vi"])
		if names.has(nm):
			e.append("duplicate name " + nm)
		names[nm] = true
	return e


func test_sources_and_languages() -> Array:
	var e: Array = []
	var labels := {}
	for w in WH.women():
		var id := str(w["id"])
		if (w["sources"] as Array).size() < 2:
			e.append(id + ": fewer than two sources")
		var uniq := {}
		for s in w["sources"]:
			if str(s).strip_edges() == "":
				e.append(id + ": empty source")
			uniq[str(s)] = true
		if uniq.size() < 2:
			e.append(id + ": the sources must be different")
		labels[str(w["label"])] = true
		# a contested or legendary entry must say why
		if str(w["label"]) != "true" and not w.has("note"):
			e.append(id + ": a non-verified label needs a note")
		if str(w["name"]["en"]) == str(w["name"]["vi"]) and false:
			e.append(id)
	for l in ["true", "disputed", "tradition", "legend"]:
		if not labels.has(l):
			e.append("no entry with label " + l)
	return e


func test_no_name_in_clues() -> Array:
	var e: Array = []
	for w in WH.women():
		for lang in ["vi", "en"]:
			var forms: Array = []
			var full := str(w["name"][lang])
			var main := full.get_slice(" (", 0).strip_edges()
			forms.append(main)
			if full.contains("("):
				forms.append(full.get_slice("(", 1).trim_suffix(")").strip_edges())
			var words := main.split(" ")
			if words.size() >= 2:
				forms.append(" ".join(words.slice(words.size() - 2)))
			for c in w["clues"]:
				var t := str(c[lang]).to_lower()
				for f in forms:
					if str(f).length() >= 5 and _has_word(t, str(f).to_lower()):
						e.append("%s: a %s clue gives the name away (%s)" % [w["id"], lang, f])
	return e


## True when `needle` appears in `hay` as whole words (so "tu du" is not found inside "tu duc").
func _has_word(hay: String, needle: String) -> bool:
	var from := 0
	while true:
		var i := hay.find(needle, from)
		if i < 0:
			return false
		var j := i + needle.length()
		if j >= hay.length() or not hay[j].is_valid_identifier() and hay[j].to_upper() == hay[j].to_lower():
			return true
		from = i + 1
	return false


func test_pairs() -> Array:
	var e: Array = []
	for w in WH.women():
		var p := str(w.get("pair", ""))
		if p != "" and str(WH.find(p).get("pair", "")) != str(w["id"]):
			e.append("pair of %s is not symmetric" % w["id"])
	if not WH.related("trung_trac", "trung_nhi"):
		e.append("the Trung sisters must be related")
	return e


func test_quiz_options() -> Array:
	var e: Array = []
	for seed in 400:
		var qs: Array = WH.make_quiz(seed, 8)
		if qs.size() != 8:
			e.append("seed %d: expected 8 questions" % seed)
			continue
		var answers := {}
		for q in qs:
			var opts: Array = q["options"]
			var uniq := {}
			for o in opts:
				uniq[str(o)] = true
				if WH.find(str(o)).is_empty():
					e.append("seed %d: unknown option %s" % [seed, o])
			if opts.size() != 4 or uniq.size() != 4:
				e.append("seed %d: options are not 4 distinct (%s)" % [seed, opts])
			if str(opts[int(q["answer"])]) != str(q["id"]):
				e.append("seed %d: answer index is wrong" % seed)
			answers[str(q["id"])] = true
			var eras := {}
			for o in opts:
				if str(o) != str(q["id"]):
					if WH.related(str(o), str(q["id"])):
						e.append("seed %d: a relative is a distractor of %s" % [seed, q["id"]])
					if WH.era_of(str(o)) == WH.era_of(str(q["id"])):
						e.append("seed %d: a distractor from the same era as %s" % [seed, q["id"]])
					eras[WH.era_of(str(o))] = true
			if eras.size() != 3:
				e.append("seed %d: distractors should come from 3 different eras" % seed)
		if answers.size() != 8:
			e.append("seed %d: answers repeat inside one round" % seed)
		if e.size() > 12:
			break
	return e


func test_quiz_deterministic() -> Array:
	var e: Array = []
	if var_to_str(WH.make_quiz(7, 8)) != var_to_str(WH.make_quiz(7, 8)):
		e.append("the same seed must give the same quiz")
	var differs := false
	for s in range(1, 20):
		if var_to_str(WH.make_quiz(s, 8)) != var_to_str(WH.make_quiz(s + 1, 8)):
			differs = true
	if not differs:
		e.append("different seeds should give different quizzes")
	if var_to_str(WH.make_match(5, 5)) != var_to_str(WH.make_match(5, 5)):
		e.append("the same seed must give the same match round")
	return e


func test_match_rounds() -> Array:
	var e: Array = []
	for seed in 300:
		var m: Dictionary = WH.make_match(seed, 5)
		var ws: Array = m["women"]
		var ds: Array = m["deeds"]
		var u := {}
		var eras := {}
		for w in ws:
			u[str(w)] = true
			eras[WH.era_of(str(w))] = true
		if ws.size() != 5 or u.size() != 5:
			e.append("seed %d: need 5 distinct women" % seed)
		if eras.size() != 5:
			e.append("seed %d: the women should come from 5 different eras" % seed)
		var a := ds.duplicate()
		var b := ws.duplicate()
		a.sort()
		b.sort()
		if a != b:
			e.append("seed %d: deeds must be the same women reordered" % seed)
		if ds == ws:
			e.append("seed %d: deeds must not already be in order" % seed)
		if e.size() > 10:
			break
	return e


func test_points_and_badge() -> Array:
	var e: Array = []
	if WH.clue_points(1) != 3 or WH.clue_points(2) != 2 or WH.clue_points(3) != 1 or WH.clue_points(9) != 1:
		e.append("clue points should be 3, 2, 1")
	var n: int = WH.count()
	if WH.badge_level(0, n) != 0 or WH.badge_level(4, n) != 0:
		e.append("no badge before 5 profiles")
	if WH.badge_level(5, n) != 1:
		e.append("level 1 at 5 profiles")
	if WH.badge_level((n + 1) / 2, n) != 2:
		e.append("level 2 at half")
	if WH.badge_level(n, n) != 3 or WH.badge_level(n - 1, n) != 2:
		e.append("level 3 only when all are read")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/women_history.json"))
	for k in d:
		if not str(k).begins_with("wm_"):
			e.append("key without wm_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/women_history.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(wm_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["wm_badge_0", "wm_badge_1", "wm_badge_2", "wm_badge_3", "wm_label_true", "wm_label_disputed", "wm_label_tradition", "wm_label_legend", "wm_btn"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/women_history.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_profiles() -> Array:
	var e: Array = []
	_save.set_v("wm_seen", {})
	var n: Control = await _open({})
	for w in WH.women():
		n.show_profile(str(w["id"]))
		await process_frame
	if n.seen_count() != WH.count():
		e.append("opening every profile should mark all as read, got %d" % n.seen_count())
	n.show_home()
	await process_frame
	await _close(n)
	# direct open with an id
	var m: Control = await _open({"id": "y_lan"})
	if int(m.seen_count()) != WH.count():
		e.append("seen count survives a new screen")
	await _close(m)
	return e


func test_screen_quiz() -> Array:
	var e: Array = []
	_save.set_v("wm_quiz_best", 0)
	_save.set_v("wm_quiz_runs", 0)
	var n: Control = await _open({"seed": 3})
	n.start_quiz()
	var total := 0
	for i in 8:
		var q: Dictionary = n._quiz[n._qi]
		if i == 1:
			n._more_clue()
			n._more_clue()
			n._more_clue()   # a fourth press does nothing
			if n._clues != 3:
				e.append("three clues at most")
		n._answer(int(q["answer"]))
		total += WH.clue_points(n._clues)
		n._next_question()
		await process_frame
	if n._qscore != total or total != 7 * 3 + 1:
		e.append("score %d (expected %d)" % [n._qscore, total])
	if int(_save.get_v("wm_quiz_best", 0)) != total or int(_save.get_v("wm_quiz_runs", 0)) != 1:
		e.append("quiz result is not saved")
	# a wrong answer scores nothing and locks the question
	n.start_quiz()
	var q0: Dictionary = n._quiz[0]
	var wrong := (int(q0["answer"]) + 1) % 4
	n._answer(wrong)
	n._answer(int(q0["answer"]))
	if n._qscore != 0:
		e.append("a wrong answer gives no points and cannot be corrected")
	await _close(n)
	return e


func test_screen_match() -> Array:
	var e: Array = []
	_save.set_v("wm_match_best", -1)
	var n: Control = await _open({"seed": 9})
	n.start_match()
	var ws: Array = n._match["women"]
	n._pick_woman(str(ws[0]))
	var other := str(ws[1])
	n._pick_deed(other)   # wrong pair
	if n._wrong != 1 or n._matched.size() != 0:
		e.append("a wrong pair counts as a mistake and matches nothing")
	for w in ws:
		n._pick_woman(str(w))
		n._pick_deed(str(w))
		await process_frame
	if n._matched.size() != ws.size():
		e.append("all pairs should be matched")
	if int(_save.get_v("wm_match_best", -1)) != 1:
		e.append("fewest mistakes should be saved as 1, got %s" % _save.get_v("wm_match_best", -1))
	await _close(n)
	return e


func test_screen_home_progress() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	if n.seen_count() != WH.count():
		e.append("progress from earlier tests should persist")
	_save.set_v("wm_seen", {"y_lan": true, "not_a_woman": true})
	if n.seen_count() != 1:
		e.append("unknown ids in a save must not count")
	_save.set_v("wm_seen", "garbage")
	if n.seen_count() != 0:
		e.append("a damaged save value must not crash")
	n.show_home()
	await process_frame
	await _close(n)
	return e
