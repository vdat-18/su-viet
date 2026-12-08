extends SceneTree
## Headless check for the "compare" screen and its logic (src/ui/compare.gd, src/core/compare_gen.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/compare_check.gd --quit-after 3000
## The route "compare" may not be registered in src/main.gd yet, so the screen is instantiated by hand
## under a Control. Exit code is non-zero when anything fails. The save is never written.

var CG: GDScript = null
var _pass := 0
var _fail := 0
var _loc: Node
var _save: Node


func _initialize() -> void:
	await process_frame
	CG = load("res://src/core/compare_gen.gd")
	_loc = root.get_node("Loc")
	_save = root.get_node("Save")
	var before := JSON.stringify(_save.d)
	var tests: Array[Callable] = [
		test_data_valid, test_ids_sorted, test_default_pair, test_rows, test_rows_values,
		test_curated_pairs, test_swap_pair, test_uncurated_pair, test_quiz_shape, test_quiz_truth,
		test_quiz_deterministic, test_ui_keys,
	]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	await _screen_test()
	if before != JSON.stringify(_save.d):
		_fail += 1
		print("FAIL  save was modified")
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _chk(errs: Array, cond: bool, what: String) -> void:
	if not cond:
		errs.append(what)


func test_data_valid() -> Array:
	var e: Array = []
	for m in CG.validate():
		e.append(m)
	return e


func test_ids_sorted() -> Array:
	var e: Array = []
	var ids: Array = CG.episode_ids()
	_chk(e, ids.size() >= 9, "at least 9 episodes (got %d)" % ids.size())
	for i in range(1, ids.size()):
		_chk(e, CG.year_sort(ids[i - 1]) <= CG.year_sort(ids[i]), "sorted by year at " + str(ids[i]))
	return e


func test_default_pair() -> Array:
	var e: Array = []
	var dp: Array = CG.default_pair()
	_chk(e, dp == ["ep11_bachdang938", "ep17_bachdang1288"], "default is Bach Dang 938 vs 1288, got %s" % str(dp))
	return e


func test_rows() -> Array:
	var e: Array = []
	var ids: Array = CG.episode_ids()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var rows: Array = CG.rows(ids[i], ids[j])
			_chk(e, rows.size() == 7, "7 rows for %s/%s" % [ids[i], ids[j]])
			for r in rows:
				for side in ["a", "b"]:
					for l in ["vi", "en"]:
						_chk(e, str(r[side][l]).strip_edges() != "", "empty %s %s %s (%s/%s)" % [r["id"], side, l, ids[i], ids[j]])
	return e


func test_rows_values() -> Array:
	var e: Array = []
	var rows: Array = CG.rows("ep11_bachdang938", "ep17_bachdang1288")
	var by := {}
	for r in rows:
		by[r["id"]] = r
	_chk(e, "Ngô Quyền" in str(by["leader"]["a"]["vi"]), "938 leader Ngo Quyen from people.json")
	_chk(e, "Trần Hưng Đạo" in str(by["leader"]["b"]["vi"]), "1288 leader Tran Hung Dao")
	_chk(e, "Bạch Đằng" in str(by["place"]["a"]["vi"]), "place Bach Dang from places.json")
	_chk(e, "Nam Hán" in str(by["opponent"]["a"]["vi"]) and "Nguyên" in str(by["opponent"]["b"]["vi"]), "opponents")
	_chk(e, "938" in str(by["period"]["a"]["vi"]), "period shows the year of the episode json")
	_chk(e, "Hidden stakes" in str(by["sources"]["a"]["en"]) or "hidden stakes" in str(by["sources"]["a"]["en"]).to_lower(), "sources row lists card titles")
	return e


func test_curated_pairs() -> Array:
	var e: Array = []
	var pairs := [
		["ep11_bachdang938", "ep17_bachdang1288"], ["ep04_haibatrung", "ep05_batrieu"],
		["ep13_lehoan981", "ep15_lythuongkiet1077"], ["ep15_lythuongkiet1077", "ep16_diephong_mongnguyen"],
		["ep18_lamson1418", "ep21_quangtrung1789"],
	]
	for p in pairs:
		_chk(e, CG.is_curated(p[0], p[1]), "curated %s/%s" % [p[0], p[1]])
		_chk(e, CG.is_curated(p[1], p[0]), "curated reversed %s/%s" % [p[1], p[0]])
		var t: Dictionary = CG.pair_text(p[0], p[1])
		_chk(e, not (t.get("same", []) as Array).is_empty() and not (t.get("diff", []) as Array).is_empty(), "text for %s" % str(p))
	var n := 0
	for a in CG.episode_ids():
		for b in CG.episode_ids():
			if a < b and CG.is_curated(a, b):
				n += 1
	_chk(e, n >= 8, "at least 8 curated pairs (got %d)" % n)
	return e


func test_swap_pair() -> Array:
	var e: Array = []
	var ab: Dictionary = CG.pair_text("ep11_bachdang938", "ep17_bachdang1288")
	var ba: Dictionary = CG.pair_text("ep17_bachdang1288", "ep11_bachdang938")
	_chk(e, ba["a"] == "ep17_bachdang1288" and ba["b"] == "ep11_bachdang938", "swapped ids")
	for i in (ab["quiz"] as Array).size():
		var x: String = ab["quiz"][i]["answer"]
		var y: String = ba["quiz"][i]["answer"]
		var want: String = {"a": "b", "b": "a", "both": "both"}[x]
		_chk(e, y == want, "quiz answer %d swapped (%s -> %s)" % [i, x, y])
	return e


func test_uncurated_pair() -> Array:
	var e: Array = []
	_chk(e, not CG.is_curated("ep04_haibatrung", "ep21_quangtrung1789"), "04/21 is not curated")
	_chk(e, CG.pair_text("ep04_haibatrung", "ep21_quangtrung1789").is_empty(), "no text for an uncurated pair")
	_chk(e, CG.pair_text("ep11_bachdang938", "ep11_bachdang938").is_empty(), "no text for a pair with itself")
	_chk(e, CG.quiz("ep04_haibatrung", "ep04_haibatrung", 1).is_empty(), "no quiz for a pair with itself")
	_chk(e, CG.quiz("nope", "ep04_haibatrung", 1).is_empty(), "no quiz for an unknown episode")
	return e


func test_quiz_shape() -> Array:
	var e: Array = []
	var ids: Array = CG.episode_ids()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var qs: Array = CG.quiz(ids[i], ids[j], 7)
			_chk(e, qs.size() <= CG.MAX_Q and qs.size() >= 3, "%d questions for %s/%s" % [qs.size(), ids[i], ids[j]])
			if CG.is_curated(ids[i], ids[j]):
				_chk(e, qs.size() == CG.MAX_Q, "curated pair %s/%s has 6 questions (got %d)" % [ids[i], ids[j], qs.size()])
			for q in qs:
				_chk(e, str(q["answer"]) in ["a", "b", "both"], "valid answer")
				_chk(e, str(q["q"]["vi"]).strip_edges() != "" and str(q["q"]["en"]).strip_edges() != "", "bilingual question")
				_chk(e, not ("%" in str(q["q"]["vi"])), "no raw placeholder in question")
	_chk(e, CG.quiz("ep11_bachdang938", "ep17_bachdang1288", 3).size() == 6, "default pair has 6 questions")
	return e


## Row questions must agree with the table data: the answer side is the episode whose own value is asked about.
func test_quiz_truth() -> Array:
	var e: Array = []
	var a := "ep13_lehoan981"
	var b := "ep18_lamson1418"
	var eps: Dictionary = CG.episodes()
	for s in 12:
		for q in CG.quiz(a, b, s):
			if q["kind"] == "order":
				var first: String = "a" if int(eps[a]["y"]) < int(eps[b]["y"]) else "b"
				_chk(e, q["answer"] == first, "order answer")
			elif q["kind"] == "opponent":
				var side: String = q["answer"]
				var ep: Dictionary = eps[a if side == "a" else b]
				_chk(e, str(q["q"]["vi"]).find(str(CG._short(ep["opp"])["vi"])) >= 0, "opponent question names the answer's opponent")
			elif q["kind"] == "tactic":
				var ep2: Dictionary = eps[a if q["answer"] == "a" else b]
				_chk(e, str(q["q"]["en"]).find(str(ep2["tactic"]["en"])) >= 0, "tactic question quotes the answer's tactic")
	# equal rows produce no row question: 938 vs 1288 share place, tactic key and result key
	for q in CG.quiz("ep11_bachdang938", "ep17_bachdang1288", 5):
		_chk(e, not (q["kind"] in ["tactic", "result"]), "no tactic/result question for identical keys (%s)" % q["kind"])
	return e


func test_quiz_deterministic() -> Array:
	var e: Array = []
	var x: Array = CG.quiz("ep04_haibatrung", "ep21_quangtrung1789", 42)
	var y: Array = CG.quiz("ep04_haibatrung", "ep21_quangtrung1789", 42)
	_chk(e, JSON.stringify(x) == JSON.stringify(y), "same seed, same quiz")
	_chk(e, x.size() >= 4, "uncurated pair still gets row questions (got %d)" % x.size())
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var need: Array = ["cmp_title", "cmp_none", "cmp_draft", "cmp_same", "cmp_diff", "cmp_quiz_btn", "cmp_both", "cmp_score"]
	for r in CG.ROW_IDS:
		need.append("cmp_row_" + r)
	for k in need:
		var d: Variant = _loc._ui.get(k)
		_chk(e, d is Dictionary and str(d.get("vi", "")) != "" and str(d.get("en", "")) != "", "string " + k)
	return e


# ---------------------------------------------------------------- the screen

func _screen_test() -> void:
	var errs: Array = []
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(holder)
	var screen: Control = Control.new()
	screen.set_script(load("res://src/ui/compare.gd"))
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(screen)
	await process_frame
	await process_frame
	_chk(errs, screen.get("a_id") == "ep11_bachdang938" and screen.get("b_id") == "ep17_bachdang1288", "opens on the default pair")
	_chk(errs, _count_text(screen, "Ngô Quyền") > 0 or _count_text(screen, "Ngo Quyen") > 0, "table shows Ngo Quyen")
	_chk(errs, _count_text(screen, _loc._ui["cmp_sum_title"]["vi"]) > 0, "summary heading shown")
	# uncurated pair: only the table plus the "not written yet" note
	screen.call("select_pair", "ep04_haibatrung", "ep21_quangtrung1789")
	await process_frame
	await process_frame
	_chk(errs, _count_text(screen, _loc._ui["cmp_none"]["vi"]) == 1, "uncurated pair shows the 'no comparison yet' note")
	_chk(errs, _count_text(screen, _loc._ui["cmp_draft"]["vi"]) == 0, "no draft label without text")
	screen.call("select_pair", "ep13_lehoan981", "ep15_lythuongkiet1077")
	await process_frame
	await process_frame
	_chk(errs, _count_text(screen, _loc._ui["cmp_none"]["vi"]) == 0, "curated pair has no 'none' note")
	_chk(errs, _count_text(screen, _loc._ui["cmp_draft"]["vi"]) == 1, "curated pair is labelled as a draft")
	# same episode twice
	screen.call("select_pair", "ep13_lehoan981", "ep13_lehoan981")
	await process_frame
	_chk(errs, _count_text(screen, _loc._ui["cmp_same_pick"]["vi"]) == 1, "same episode twice asks for two different ones")
	# quiz: answer every question correctly, expect a full score
	screen.call("select_pair", "ep11_bachdang938", "ep17_bachdang1288")
	screen.call("start_quiz")
	await process_frame
	var qs: Array = screen.get("_qs")
	_chk(errs, qs.size() == 6, "quiz has 6 questions")
	var right := 0
	for i in qs.size():
		var ok: bool = screen.call("answer", qs[i]["answer"])
		right += 1 if ok else 0
		_chk(errs, not screen.call("answer", "a"), "second answer ignored")
		screen.call("_on_next")
		await process_frame
	_chk(errs, right == 6 and screen.get("_score") == 6, "all-correct run scores 6 (got %d)" % right)
	_chk(errs, screen.get("mode") == "result", "ends on the result page")
	_chk(errs, _count_text(screen, _loc._ui["cmp_score"]["vi"] % [6, 6]) == 1, "score text shown")
	# wrong answers score 0
	screen.call("start_quiz")
	await process_frame
	qs = screen.get("_qs")
	for i in qs.size():
		var wrong := "b" if qs[i]["answer"] == "a" else "a"
		screen.call("answer", wrong)
		screen.call("_on_next")
		await process_frame
	_chk(errs, screen.get("_score") == 0, "all-wrong run scores 0")
	# English renders too
	_loc.lang = "en"
	screen.call("select_pair", "ep11_bachdang938", "ep17_bachdang1288")
	await process_frame
	_chk(errs, _count_text(screen, "Southern Han") > 0, "English table")
	_loc.lang = "vi"
	for m in errs:
		_fail += 1
		print("FAIL  screen: %s" % m)
	if errs.is_empty():
		_pass += 1
		print("PASS  screen")
	holder.queue_free()


func _count_text(n: Node, needle: String) -> int:
	var c := 0
	if n is Label and (n as Label).text.find(needle) >= 0:
		c += 1
	elif n is RichTextLabel and (n as RichTextLabel).text.find(needle) >= 0:
		c += 1
	for ch in n.get_children():
		c += _count_text(ch, needle)
	return c
