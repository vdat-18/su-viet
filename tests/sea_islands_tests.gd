extends SceneTree
## Headless tests for "Bien dao Viet Nam" (src/core/sea_islands.gd, src/data/sea_islands.json, src/ui/sea_islands.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/sea_islands_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).
## The data rules are the point: every statement has two distinct sources and a label, years agree with the text,
## every quiz question has four distinct options backed by a statement, nothing is hostile, other views are present.

var SEA: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	SEA = load("res://src/core/sea_islands.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_sea_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data_valid, test_counts, test_sources, test_years, test_key_facts, test_neutrality, test_quiz_data,
		test_round, test_stars, test_validate_catches, test_ui_keys, test_screen_flow, test_screen_quiz, test_screen_cards,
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


func _stmt_text(id: String, lang: String = "vi") -> String:
	var s: Dictionary = SEA.statement(id)
	if s.is_empty():
		return ""
	return str((s["text"] as Dictionary)[lang])


func test_data_valid() -> Array:
	return SEA.validate()


func test_counts() -> Array:
	var e: Array = []
	if SEA.statements().size() < 30:
		e.append("need 30+ statements, have %d" % SEA.statements().size())
	for t in SEA.TOPICS:
		if SEA.statements_of(t).is_empty():
			e.append("topic %s is empty" % t)
	if SEA.terms().size() < 12:
		e.append("need 12+ term cards")
	if SEA.quiz().size() < SEA.QUIZ_LEN:
		e.append("need at least %d quiz questions" % SEA.QUIZ_LEN)
	if SEA.docs().size() < 6:
		e.append("need 6+ documents")
	if SEA.places().size() < 4:
		e.append("need the schematic places")
	return e


func test_sources() -> Array:
	var e: Array = []
	for s in SEA.statements():
		var u := {}
		for x in s["src"]:
			u[x] = true
		if u.size() < 2:
			e.append("%s has fewer than 2 distinct sources" % s["id"])
		if not SEA.label_ok(str(s["label"])):
			e.append("%s has no valid label" % s["id"])
	for t in SEA.terms():
		if (t["src"] as Array).size() < 2:
			e.append("term %s has fewer than 2 sources" % t["id"])
	for id in ["doc_1816", "doc_1836", "mod_award3", "law_eez"]:
		if (SEA.statement(id)["src"] as Array).size() < 2:
			e.append("%s needs two sources" % id)
	var titles: Array = SEA.source_titles(["no_such_source"])
	if titles != ["no_such_source"]:
		e.append("unknown source ids should fall back to the id")
	return e


func test_years() -> Array:
	var e: Array = []
	# every year is named in both languages, and the key dates are the documented ones
	var want := {"law_unclos": 1982, "law_ratify": 1994, "law_vn1977": 1977, "law_vn2012": 2012, "doc_pbtl": 1776, "doc_1816": 1816,
		"doc_1833": 1833, "doc_1835": 1835, "doc_1836": 1836, "doc_atlas": 1838, "mod_1974": 1974, "mod_1988": 1988,
		"mod_hist": 2016, "her_khaole": 2013, "her_vungtau": 1862, "her_kega": 1897, "doc_chauban": 2014}
	for id in want:
		var s: Dictionary = SEA.statement(id)
		if s.is_empty():
			e.append("missing %s" % id)
			continue
		if int(s["year"]) != int(want[id]):
			e.append("%s year is %s, expected %d" % [id, s["year"], want[id]])
		for l in ["vi", "en"]:
			if not _stmt_text(id, l).contains(str(want[id])):
				e.append("%s %s text does not say %d" % [id, l, want[id]])
	# dates inside the text
	for pair in [["law_unclos", "16/11/1994"], ["law_vn1977", "12/5/1977"], ["law_vn2012", "21/6/2012"], ["law_vn2012", "1/1/2013"],
			["mod_1988", "14/3/1988"], ["mod_hist", "12/7/2016"], ["law_ratify", "25/7/1994"]]:
		if not _stmt_text(pair[0]).contains(pair[1]):
			e.append("%s should contain %s" % pair)
	# the 2016 award statements all agree on the year
	for id in ["mod_hist", "mod_award1", "mod_award2", "mod_award3", "mod_react"]:
		if int(SEA.statement(id).get("year", 0)) != 2016:
			e.append("%s must be dated 2016" % id)
	return e


func test_key_facts() -> Array:
	var e: Array = []
	var checks := {"law_ts": ["12"], "law_cz": ["24"], "law_eez": ["200"], "law_shelf": ["350"], "geo_coast": ["3.260"], "doc_1836": ["10"], "mod_1988": ["64"], "doc_pbtl": ["70"]}
	for id in checks:
		for needle in checks[id]:
			if not _stmt_text(id).contains(needle):
				e.append("%s should mention %s" % [id, needle])
	if _stmt_text("law_eez", "en").find("freedom of navigation") < 0:
		e.append("the EEZ point must say other states keep freedom of navigation")
	return e


func test_neutrality() -> Array:
	var e: Array = []
	# other views are present and attributed
	for id in ["mod_claims", "mod_prc", "mod_vn", "mod_award3", "mod_react"]:
		if SEA.statement(id).is_empty():
			e.append("missing %s" % id)
	if str(SEA.statement("mod_prc")["label"]) != "position":
		e.append("the Chinese view must be labelled as a position")
	if str(SEA.statement("mod_claims")["label"]) != "disputed":
		e.append("the claims point must be labelled disputed")
	if not _stmt_text("mod_prc").contains("quan điểm khác"):
		e.append("the Chinese view must be introduced as a different view")
	if not _stmt_text("mod_award3").contains("không phán quyết về chủ quyền"):
		e.append("the award must be described as not ruling on sovereignty")
	# nothing from the Vietnamese record is presented as a bare fact
	for id in ["doc_pbtl", "doc_1816", "doc_1833", "doc_1835", "doc_1836", "doc_atlas", "doc_dnntc", "mod_1988"]:
		if str(SEA.statement(id)["label"]) != "position":
			e.append("%s should be labelled a position (Vietnamese record)" % id)
	# no hostile wording anywhere, in data or screen strings
	var all := FileAccess.get_file_as_string("res://src/data/sea_islands.json") + FileAccess.get_file_as_string("res://src/data/ui/sea_islands.json")
	if SEA.hostile(all):
		e.append("hostile wording found in the content")
	if not SEA.hostile("xâm lược") or not SEA.hostile("The Enemy") or SEA.hostile("Hoàng Sa"):
		e.append("hostile() does not work")
	# no emoji or private-use symbols
	for i in all.length():
		var c := all.unicode_at(i)
		if c >= 0x1F000 or (c >= 0x2600 and c <= 0x27BF) or (c >= 0xE000 and c <= 0xF8FF):
			e.append("symbol/emoji code point %X in the content" % c)
			break
	# the screen note names the review status
	var note: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/sea_islands.json"))["sea_note"]
	if not str(note["vi"]).begins_with("Bản nháp, cần giáo viên kiểm tra"):
		e.append("sea_note must start with the draft/teacher-review wording")
	return e


func test_quiz_data() -> Array:
	var e: Array = []
	var ids := {}
	for q in SEA.quiz():
		if ids.has(q["id"]):
			e.append("duplicate quiz id %s" % q["id"])
		ids[q["id"]] = true
		for l in ["vi", "en"]:
			var seen := {}
			for o in q["opts"]:
				seen[o[l]] = true
			if seen.size() != 4:
				e.append("%s: options are not 4 distinct (%s)" % [q["id"], l])
		var ans := int(q["ans"])
		if ans < 0 or ans > 3:
			e.append("%s: bad answer" % q["id"])
		if SEA.statement(str(q["stmt"])).is_empty():
			e.append("%s: no backing statement" % q["id"])
	# answers are spread over the positions (not always the same slot)
	var slots := {}
	for q in SEA.quiz():
		slots[int(q["ans"])] = true
	if slots.size() < 3:
		e.append("correct answers sit in too few positions")
	return e


func test_round() -> Array:
	var e: Array = []
	var a: Array = SEA.make_round(10, 123)
	var b: Array = SEA.make_round(10, 123)
	if str(a) != str(b):
		e.append("a round must be deterministic for its seed")
	if str(SEA.make_round(10, 124)) == str(a):
		e.append("another seed should change the round")
	if a.size() != 10:
		e.append("round length %d" % a.size())
	var seen := {}
	for en in a:
		if seen.has(en["q"]):
			e.append("question repeated in a round")
		seen[en["q"]] = true
		var order: Array = en["order"]
		var s := {}
		for x in order:
			s[x] = true
		if s.size() != 4:
			e.append("option order must be a permutation")
		var rp := int(SEA.right_pos(en))
		if rp < 0 or not SEA.is_right(en, rp):
			e.append("right_pos / is_right disagree")
		var wrong := 0
		for p in 4:
			if SEA.is_right(en, p):
				wrong += 1
		if wrong != 1:
			e.append("exactly one position must be right")
	if SEA.make_round(1000, 1).size() != SEA.quiz().size():
		e.append("a round is capped at the number of questions")
	if SEA.is_right(a[0], 9) or SEA.is_right(a[0], -1):
		e.append("out-of-range positions are never right")
	return e


func test_stars() -> Array:
	var e: Array = []
	if SEA.stars(10, 10) != 3 or SEA.stars(8, 10) != 2 or SEA.stars(5, 10) != 1 or SEA.stars(4, 10) != 0 or SEA.stars(0, 0) != 0:
		e.append("star thresholds are wrong")
	return e


func test_validate_catches() -> Array:
	var e: Array = []
	var bak: Dictionary = (SEA._cache as Dictionary).duplicate(true)
	var d: Dictionary = SEA.data()
	# one source only
	(d["statements"][0]["src"] as Array).resize(1)
	if SEA.validate().is_empty():
		e.append("a single-source statement must be reported")
	SEA._cache = bak.duplicate(true)
	d = SEA.data()
	# year not in the text
	d["statements"][3]["year"] = 1111
	if SEA.validate().is_empty():
		e.append("a year missing from the text must be reported")
	SEA._cache = bak.duplicate(true)
	d = SEA.data()
	# duplicate quiz option
	d["quiz"][0]["opts"][1] = (d["quiz"][0]["opts"][0] as Dictionary).duplicate()
	if SEA.validate().is_empty():
		e.append("duplicate options must be reported")
	SEA._cache = bak.duplicate(true)
	d = SEA.data()
	# hostile word
	d["statements"][1]["text"]["vi"] = str(d["statements"][1]["text"]["vi"]) + " kẻ thù"
	if SEA.validate().is_empty():
		e.append("hostile wording must be reported")
	SEA._cache = bak.duplicate(true)
	d = SEA.data()
	# bad label
	d["statements"][2]["label"] = "truth"
	if SEA.validate().is_empty():
		e.append("a bad label must be reported")
	SEA._cache = bak
	if not SEA.validate().is_empty():
		e.append("restored data should validate")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/sea_islands.json"))
	for k in d:
		if not str(k).begins_with("sea_"):
			e.append("key without sea_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/sea_islands.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(sea_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for t in SEA.TOPICS:
		if not d.has("sea_topic_" + t):
			e.append("missing topic title " + t)
	for l in SEA.LABELS:
		if not d.has("sea_label_" + l):
			e.append("missing label text " + l)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key %s clashes with ui.json" % k)
	for key in ["sea_title", "sea_btn"]:
		if not d.has(key):
			e.append("missing " + key)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/sea_islands.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _count_buttons(n: Node) -> int:
	var c := 0
	for ch in n.get_children():
		if ch is Button:
			c += 1
		c += _count_buttons(ch)
	return c


func _min_height_ok(n: Node, e: Array, where: String) -> void:
	for ch in n.get_children():
		if ch is Button and (ch as Button).custom_minimum_size.y < 56.0 and (ch as Button).visible:
			e.append("%s: a button is under 56 px high (%s)" % [where, (ch as Button).text])
		_min_height_ok(ch, e, where)


func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("sea_seen", {})
	var n: Control = await _open({})
	if _count_buttons(n._body) < 5:
		e.append("home needs five buttons")
	_min_height_ok(n._body, e, "home")
	n._topics()
	await process_frame
	if _count_buttons(n._body) < 6:
		e.append("topic list needs 5 topics and a back button")
	for t in SEA.TOPICS:
		n._topic(t)
		await process_frame
		_min_height_ok(n._body, e, "topic " + t)
	var seen: Dictionary = _save.get_v("sea_seen", {})
	if seen.size() != SEA.statements().size():
		e.append("reading every topic should mark all %d points as read (got %d)" % [SEA.statements().size(), seen.size()])
	n._docs()
	await process_frame
	for i in SEA.docs().size():
		n._doc(i)
		await process_frame
	n._diagram()
	await process_frame
	var found_locator := false
	var stack: Array = [n._body]
	while not stack.is_empty():
		var x: Node = stack.pop_back()
		if x is Control and x.get_script() != null and (x as Control).size.x > 100.0:
			found_locator = true
		stack.append_array(x.get_children())
	if not found_locator:
		e.append("diagram controls did not lay out")
	n.queue_free()
	await process_frame
	return e


func test_screen_quiz() -> Array:
	var e: Array = []
	_save.set_v("sea_best", 0)
	_save.set_v("sea_runs", 0)
	var n: Control = await _open({})
	n._quiz_start()
	await process_frame
	var total: int = n._round.size()
	if total != SEA.QUIZ_LEN:
		e.append("round of %d, wanted %d" % [total, SEA.QUIZ_LEN])
	var right := 0
	for i in total:
		var en: Dictionary = n._round[i]
		# answer right on even questions, wrong on odd ones
		var pos: int = SEA.right_pos(en)
		if i % 2 == 1:
			pos = (pos + 1) % 4
		else:
			right += 1
		n._answer(pos)
		await process_frame
		n._answer(0)   # a second tap must be ignored
		if n._right != right:
			e.append("score after question %d is %d, expected %d" % [i + 1, n._right, right])
		n._next_q()
		await process_frame
	if int(_save.get_v("sea_best", 0)) != right:
		e.append("best score should be %d, is %s" % [right, _save.get_v("sea_best", 0)])
	if int(_save.get_v("sea_runs", 0)) != 1:
		e.append("one finished round should be counted")
	n.queue_free()
	await process_frame
	return e


func test_screen_cards() -> Array:
	var e: Array = []
	_save.set_v("sea_known", {})
	var n: Control = await _open({})
	n._cards_start()
	await process_frame
	var tn: int = SEA.terms().size()
	for i in tn:
		n._reveal(n._body.get_child(1).get_child(0), n._cards[i])
		await process_frame
		n._rate(n._cards[i], i % 2 == 0)
		await process_frame
	var known: Dictionary = _save.get_v("sea_known", {})
	if known.size() != (tn + 1) / 2:
		e.append("known cards %d, expected %d" % [known.size(), (tn + 1) / 2])
	n.queue_free()
	await process_frame
	return e
