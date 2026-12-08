extends SceneTree
## Headless unit tests for the printable test generator (src/core/exam_gen.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/exam_tests.gd --quit-after 3000
## Exit code is non-zero when anything fails. Reads game data only; the save, SRS and quiz log are
## never written (a test checks that the save dictionary is unchanged).

var EG: GDScript = null
var _pass := 0
var _fail := 0
var _data: Node
var _save: Node


func _initialize() -> void:
	await process_frame  # let the autoloads run their _ready
	EG = load("res://src/core/exam_gen.gd")
	_data = root.get_node("Data")
	_save = root.get_node("Save")
	var before := JSON.stringify(_save.d)
	var tests: Array[Callable] = [
		test_deterministic, test_versions_differ, test_seed_differs, test_counts, test_shortage,
		test_mc_answers_valid, test_tf_cards, test_year_questions, test_no_answers_on_paper,
		test_key_has_sources, test_languages, test_no_external_or_fixed, test_empty_inputs,
		test_ids_order_irrelevant, test_ui_keys,
	]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	var after := JSON.stringify(_save.d)
	if before != after:
		_fail += 1
		print("FAIL  save was modified")
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _chk(errs: Array, cond: bool, what: String) -> void:
	if not cond:
		errs.append(what)


func _all_ids() -> Array:
	var ids: Array = []
	for ep in _data.episodes:
		ids.append(str(ep["id"]))
	return ids


func _gen(n: int, seed: int, ver: String = "A", ids: Array = [], types: Array = []) -> Dictionary:
	return EG.generate(ids if not ids.is_empty() else _all_ids(),
		{"nq": n, "types": types if not types.is_empty() else ["mc", "tf", "year"], "seed": seed, "ver": ver})


func test_deterministic() -> Array:
	var e: Array = []
	var a := _gen(20, 42)
	var b := _gen(20, 42)
	_chk(e, JSON.stringify(a) == JSON.stringify(b), "same seed gives the same questions")
	_chk(e, EG.html_paper(a, "vi") == EG.html_paper(b, "vi"), "same paper html")
	_chk(e, EG.html_key(a, "both") == EG.html_key(b, "both"), "same key html")
	_chk(e, EG.text(a, "en") == EG.text(b, "en"), "same text")
	return e


func test_versions_differ() -> Array:
	var e: Array = []
	var a := _gen(20, 7, "A")
	var b := _gen(20, 7, "B")
	_chk(e, JSON.stringify(a["qs"]) != JSON.stringify(b["qs"]), "A and B differ")
	_chk(e, EG.html_paper(a) != EG.html_paper(b), "A and B papers differ")
	return e


func test_seed_differs() -> Array:
	var e: Array = []
	_chk(e, JSON.stringify(_gen(20, 1)["qs"]) != JSON.stringify(_gen(20, 2)["qs"]), "different seed gives a different test")
	return e


func test_counts() -> Array:
	var e: Array = []
	for n in [10, 20]:
		var ex := _gen(n, 3)
		_chk(e, (ex["qs"] as Array).size() == n, "all episodes give %d questions (got %d)" % [n, (ex["qs"] as Array).size()])
	for t in ["mc", "tf", "year"]:
		var ex := _gen(10, 3, "A", [], [t])
		_chk(e, (ex["qs"] as Array).size() == 10, "type %s alone gives 10 (got %d)" % [t, (ex["qs"] as Array).size()])
		for q in ex["qs"]:
			_chk(e, q["type"] == t, "only type " + t)
	var ex3 := _gen(10, 3)
	var c: Dictionary = ex3["counts"]
	_chk(e, int(c["mc"]) + int(c["tf"]) + int(c["year"]) == 10, "counts add up")
	return e


func test_shortage() -> Array:
	var e: Array = []
	# one episode with no year in its title: at most 1 year question; the quota moves to other types
	var ids: Array = [str(_data.episodes[1]["id"])]
	var ex := _gen(10, 5, "A", ids, ["year", "mc"])
	_chk(e, (ex["qs"] as Array).size() == 9, "shortage filled by mc, 8 mc + 1 year = 9 (got %d)" % (ex["qs"] as Array).size())
	var ex2 := _gen(10, 5, "A", ids, ["year"])
	_chk(e, (ex2["qs"] as Array).size() <= 1, "only one year question possible for one episode")
	_chk(e, int(ex2["asked"]) == 10, "asked is remembered")
	return e


func test_mc_answers_valid() -> Array:
	var e: Array = []
	var ex := _gen(20, 11, "B", [], ["mc"])
	for q in ex["qs"]:
		var found := false
		for bq in _data.quiz:
			if JSON.stringify(bq["q"]) == JSON.stringify(q["q"]):
				found = true
				var want: Dictionary = bq["choices"][int(bq["answer"])]
				_chk(e, JSON.stringify(q["choices"][int(q["answer_idx"])]) == JSON.stringify(want), "shuffled answer index still points at the right choice: " + str(bq["id"]))
				_chk(e, (q["choices"] as Array).size() == (bq["choices"] as Array).size(), "no choice lost")
				_chk(e, JSON.stringify(q["explain"]) == JSON.stringify(bq["explain"]), "explanation is the bank's")
		_chk(e, found, "question comes from the bank")
	return e


func test_tf_cards() -> Array:
	var e: Array = []
	var ex := _gen(20, 13, "A", [], ["tf"])
	var n_true := 0
	var n_false := 0
	for q in ex["qs"]:
		if q["truth"]:
			n_true += 1
		else:
			n_false += 1
			_chk(e, q.has("from"), "a false statement names the card it was borrowed from")
		# every sentence is a real first sentence of a "true" card
		var vi: String = q["q"]["vi"]
		var ok := false
		for ep in _data.episodes:
			for c in EG.cards_of(ep):
				if vi.ends_with(c["s"]["vi"]):
					ok = true
		_chk(e, ok, "statement sentence is taken from a card: " + vi.left(60))
	_chk(e, n_true > 0 and n_false > 0, "both true and false statements (%d/%d)" % [n_true, n_false])
	# true statement = card's own title + sentence; false = other episode's sentence
	for ep in _data.episodes:
		for c in EG.cards_of(ep):
			_chk(e, c["s"]["vi"].length() >= EG.MIN_SENT and c["s"]["en"] != "", "card sentence usable: " + c["id"])
	return e


func test_year_questions() -> Array:
	var e: Array = []
	var ex := _gen(20, 17, "A", [], ["year"])
	_chk(e, (ex["qs"] as Array).size() > 5, "enough year questions")
	var seen := {}
	for q in ex["qs"]:
		var ep := {}
		for x in _data.episodes:
			if x["title"]["vi"] == q["q"]["vi"]:
				ep = x
		_chk(e, not ep.is_empty(), "title belongs to an episode")
		if ep.is_empty():
			continue
		_chk(e, q["answer"]["vi"] == ep["year"]["vi"] and q["answer"]["en"] == ep["year"]["en"], "answer is the episode year field: " + str(ep["id"]))
		_chk(e, not EG._has_year_digits(q["q"]["vi"]) and not EG._has_year_digits(q["q"]["en"]), "title does not give the year away: " + str(ep["id"]))
		_chk(e, not seen.has(ep["id"]), "no duplicate episode")
		seen[ep["id"]] = true
	return e


func test_no_answers_on_paper() -> Array:
	var e: Array = []
	var ex := _gen(20, 19)
	var p: String = EG.html_paper(ex, "both")
	for q in ex["qs"]:
		if q["type"] == "tf" and not q["truth"]:
			_chk(e, not p.contains(str(q["explain"]["vi"]).left(40)), "paper does not carry the explanation")
	for need in ["exm_why", "exm_source"]:
		_chk(e, not p.contains(need), "no raw key " + need)
	_chk(e, not p.contains("class=\"ok\""), "paper has no answer markup")
	_chk(e, p.count("<div class=\"q\">") == 20, "20 questions on the paper (%d)" % p.count("<div class=\"q\">"))
	_chk(e, p.contains("@media print") and p.contains("charset=\"utf-8\""), "print css and charset")
	return e


func test_key_has_sources() -> Array:
	var e: Array = []
	var ex := _gen(20, 23)
	var k: String = EG.html_key(ex, "vi")
	_chk(e, k.count("class=\"keyrow\"") == 20, "20 key rows (%d)" % k.count("class=\"keyrow\""))
	for q in ex["qs"]:
		_chk(e, str(q["source"]["vi"]) != "" and str(q["source"]["en"]) != "", "source set")
	var t: String = EG.text(ex, "vi")
	_chk(e, t.contains("====="), "text has a key part")
	_chk(e, t.count("Nguồn:") == 20, "text lists 20 sources (%d)" % t.count("Nguồn:"))
	return e


func test_languages() -> Array:
	var e: Array = []
	var ex := _gen(20, 29)
	for lang in ["vi", "en", "both"]:
		for s in [EG.html_paper(ex, lang), EG.html_key(ex, lang), EG.text(ex, lang)]:
			_chk(e, not (s as String).contains("exm_"), "%s: no untranslated key" % lang)
			_chk(e, not (s as String).contains("%s") and not (s as String).contains("%d"), "%s: no unfilled placeholder" % lang)
	_chk(e, EG.html_paper(ex, "en").contains("lang=\"en\""), "en lang attribute")
	_chk(e, EG.html_paper(ex, "en").contains("Name:"), "english name line")
	return e


func test_no_external_or_fixed() -> Array:
	var e: Array = []
	var ex := _gen(20, 31)
	for s in [EG.html_paper(ex, "both"), EG.html_key(ex, "both")]:
		_chk(e, not (s as String).contains("http://") and not (s as String).contains("https://"), "no external url")
		_chk(e, not (s as String).contains("position:fixed"), "no position:fixed")
		_chk(e, (s as String).contains("<footer>") and (s as String).contains("CC BY 4.0"), "footer and licence")
	return e


func test_empty_inputs() -> Array:
	var e: Array = []
	_chk(e, (EG.generate([], {"nq": 10})["qs"] as Array).is_empty(), "no episodes -> no questions")
	_chk(e, (EG.generate(_all_ids(), {"nq": 10, "types": []})["qs"] as Array).is_empty(), "no types -> no questions")
	_chk(e, (EG.generate(["nope"], {"nq": 10})["qs"] as Array).is_empty(), "unknown id -> no questions")
	_chk(e, (EG.generate(_all_ids(), {"nq": 0})["qs"] as Array).is_empty(), "zero questions")
	var ex: Dictionary = EG.generate([], {})
	_chk(e, EG.html_paper(ex).contains("</html>") and EG.html_key(ex).contains("</html>"), "empty test still renders")
	return e


func test_ids_order_irrelevant() -> Array:
	var e: Array = []
	var ids := _all_ids().slice(0, 5)
	var rev := ids.duplicate()
	rev.reverse()
	_chk(e, JSON.stringify(_gen(10, 9, "A", ids)["qs"]) == JSON.stringify(_gen(10, 9, "A", rev)["qs"]), "id order does not change the test")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.get_file_as_string("res://src/data/ui/exam.json")
	var d: Variant = JSON.parse_string(f)
	_chk(e, d is Dictionary, "exam.json parses")
	if d is Dictionary:
		_chk(e, (d as Dictionary).has("exm_title"), "exm_title defined")
		for k in d:
			_chk(e, str(k).begins_with("exm_"), "prefix: " + str(k))
			_chk(e, d[k] is Dictionary and str(d[k].get("vi", "")) != "" and str(d[k].get("en", "")) != "", "bilingual: " + str(k))
	return e
