extends SceneTree
## Headless tests for "Day ban Nhi" (src/core/teach_logic.gd, src/ui/teach_pupil.gd, src/data/ui/teach_pupil.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/teach_pupil_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var TL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	TL = load("res://src/core/teach_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_teach_pupil_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_lessons_valid, test_ui_keys, test_empty_graph_fails, test_full_graph_passes, test_missing_edge,
		test_wrong_link, test_crossed_link, test_teach_rules, test_quiz_seeded, test_quiz_options, test_record,
		test_distractors_wrong, test_year_cards_consistent, test_screen_flow, test_screen_home,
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


func test_lessons_valid() -> Array:
	var e: Array = []
	var ls: Array = TL.lessons()
	if ls.size() < 5:
		e.append("expected at least 5 lessons, got %d" % ls.size())
	var ids: Dictionary = {}
	for l in ls:
		ids[l["id"]] = true
		var ps: Array = l["people"]
		if ps.size() < 2 or ps.size() > 3:
			e.append("%s: %d people" % [l["id"], ps.size()])
		var full: Dictionary = TL.full_graph(l)
		if TL.node_count(full) > 12:
			e.append("%s: %d map nodes (max 12)" % [l["id"], TL.node_count(full)])
		var edges := 0
		for p in ps:
			edges += (p["cards"] as Dictionary).size()
			for k in p["cards"]:
				if not (l["cards"] as Dictionary).has(p["cards"][k]):
					e.append("%s: card %s missing" % [l["id"], p["cards"][k]])
		if edges < TL.QUIZ_N:
			e.append("%s: only %d edges" % [l["id"], edges])
		for cid in l["cards"]:
			var c: Dictionary = l["cards"][cid]
			if str(c["text"].get("vi", "")) == "" or str(c["text"].get("en", "")) == "":
				e.append("%s: empty text in %s" % [l["id"], cid])
		for p in ps:
			if str(p["name"].get("vi", "")) == "" or str(p["name"].get("en", "")) == "":
				e.append("empty name %s" % p["id"])
	if ids.size() != ls.size():
		e.append("duplicate lesson ids")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/teach_pupil.json"))
	for k in d:
		if not str(k).begins_with("tch_"):
			e.append("key without tch_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/teach_pupil.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(tch_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["tch_btn", "tch_note", "tch_trace_missing", "tch_trace_wrong", "tch_trace_cross"]:
		if not d.has(k):
			e.append("missing " + k)
	for kind in TL.SLOTS:
		for pre in ["tch_slot_", "tch_kind_", "tch_q_"]:
			if not d.has(pre + kind):
				e.append("missing %s%s" % [pre, kind])
	for k in ["full", "good", "low"]:
		if not d.has("tch_comment_" + k):
			e.append("missing comment " + k)
	if not str(d.get("tch_note", {}).get("vi", "")).begins_with("Bản nháp, cần giáo viên kiểm tra"):
		e.append("draft note must start with the standard wording")
	return e


func test_empty_graph_fails() -> Array:
	var e: Array = []
	for l in TL.lessons():
		var q: Array = TL.make_quiz(l, 1)
		var r: Dictionary = TL.grade(TL.new_graph(), l, q)
		if int(r["score"]) != 0:
			e.append("%s: empty pupil scored %d" % [l["id"], r["score"]])
		for x in r["results"]:
			if str(x["given"]) != "" or str(x["trace"].get("type", "")) != "missing":
				e.append("%s: empty pupil should leave blanks traced as missing" % l["id"])
				break
	return e


func test_full_graph_passes() -> Array:
	var e: Array = []
	for l in TL.lessons():
		for sd in [1, 2, 3, 4, 5, 6]:
			var q: Array = TL.make_quiz(l, sd)
			if q.size() != 5:
				e.append("%s: quiz has %d questions" % [l["id"], q.size()])
			var r: Dictionary = TL.grade(TL.full_graph(l), l, q)
			if int(r["score"]) != 5:
				e.append("%s seed %d: full graph scored %d" % [l["id"], sd, r["score"]])
	return e


func test_missing_edge() -> Array:
	var e: Array = []
	for l in TL.lessons():
		var q: Array = TL.make_quiz(l, 3)
		for i in q.size():
			var g: Dictionary = TL.full_graph(l)
			var pid: String = q[i]["pid"]
			var slot: String = q[i]["slot"]
			TL.unteach(g, pid, slot)
			var r: Dictionary = TL.grade(g, l, q)
			if int(r["score"]) != 4:
				e.append("%s q%d: score %d with one edge removed" % [l["id"], i, r["score"]])
				continue
			for j in q.size():
				var failed := not bool(r["results"][j]["ok"])
				if failed != (j == i):
					e.append("%s: removing edge of q%d made q%d %s" % [l["id"], i, j, "fail" if failed else "pass"])
			var tr: Dictionary = r["results"][i]["trace"]
			if tr.get("type") != "missing" or tr.get("pid") != pid or tr.get("slot") != slot or tr.get("fact") != q[i]["fact"]:
				e.append("%s q%d: trace does not name the missing edge: %s" % [l["id"], i, str(tr)])
	return e


func test_wrong_link() -> Array:
	var e: Array = []
	var l: Dictionary = TL.lessons()[0]
	var q: Array = TL.make_quiz(l, 2)
	var g: Dictionary = TL.full_graph(l)
	# teach a decoy (a card that belongs to nobody in the lesson) as the answer of question 0
	var qq: Dictionary = q[0]
	if bool(qq["rev"]):
		qq = q[1] if not bool(q[1]["rev"]) else qq
	var decoy := ""
	for cid in l["order"]:
		var owned := false
		for p in l["people"]:
			if (p["cards"] as Dictionary).values().has(cid):
				owned = true
		if not owned and l["cards"][cid]["kind"] == qq["slot"]:
			decoy = cid
			break
	if decoy == "":
		e.append("no decoy of kind %s" % qq["slot"])
		return e
	TL.teach(g, l, qq["pid"], decoy)
	var t: Dictionary = TL.trace(g, l, qq)
	if t.get("type") != "wrong" or t.get("given") != decoy or t.get("fact") != qq["fact"]:
		e.append("wrong link not traced: %s" % str(t))
	if int(TL.grade(g, l, q)["score"]) > 4:
		e.append("a wrong link must cost a point")
	# fixing it (teach the right card again) passes
	TL.teach(g, l, qq["pid"], qq["fact"])
	if int(TL.grade(g, l, q)["score"]) != 5:
		e.append("fixing the link should give 5/5")
	return e


func test_crossed_link() -> Array:
	var e: Array = []
	for l in TL.lessons():
		var ps: Array = l["people"]
		var found := false
		for sd in range(1, 40):
			for q in TL.make_quiz(l, sd):
				if not bool(q["rev"]):
					continue
				var g: Dictionary = TL.full_graph(l)
				# also teach this event to another person of the lesson: the pupil cannot tell who it was
				var other := ""
				for p in ps:
					if p["id"] != q["pid"]:
						other = p["id"]
						break
				var opts := []
				for o in q["options"]:
					opts.append(o["id"])
				# make `other` come first in the option list order by checking the outcome instead
				TL.teach(g, l, other, q["fact"])
				var given: String = TL.pupil_answer(g, l, q)
				var tr: Dictionary = TL.trace(g, l, q)
				if given == q["answer"]:
					if not tr.is_empty():
						e.append("right answer must have no trace")
				else:
					if tr.get("type") != "crossed" or tr.get("other") != given:
						e.append("crossed link not traced: %s" % str(tr))
					found = true
				break
			if found:
				break
	return e


func test_teach_rules() -> Array:
	var e: Array = []
	var l: Dictionary = TL.lessons()[0]
	var g: Dictionary = TL.new_graph()
	var p: Dictionary = l["people"][0]
	if not TL.teach(g, l, p["id"], p["cards"]["event"]) or TL.taught(g, p["id"], "event") != p["cards"]["event"]:
		e.append("teach should link the card")
	if TL.teach(g, l, "nobody", p["cards"]["event"]):
		e.append("unknown person must be refused")
	if TL.teach(g, l, p["id"], "ev:not_a_card"):
		e.append("unknown card must be refused")
	if TL.link_count(g) != 1 or TL.node_count(g) != 2:
		e.append("counts: %d links %d nodes" % [TL.link_count(g), TL.node_count(g)])
	if not TL.unteach(g, p["id"], "event") or TL.link_count(g) != 0 or not g.is_empty():
		e.append("unteach should empty the graph")
	if TL.unteach(g, p["id"], "event"):
		e.append("unteach of nothing returns false")
	# a person without a verified place cannot be taught a place card
	for ls in TL.lessons():
		for pp in ls["people"]:
			if not (pp["cards"] as Dictionary).has("place"):
				for cid in ls["cards"]:
					if ls["cards"][cid]["kind"] == "place" and TL.teach(g, ls, pp["id"], cid):
						e.append("%s has no place slot but accepted a place card" % pp["id"])
						return e
	return e


func test_quiz_seeded() -> Array:
	var e: Array = []
	var l: Dictionary = TL.lessons()[1]
	if str(TL.make_quiz(l, 7)) != str(TL.make_quiz(l, 7)):
		e.append("same seed must give the same quiz")
	var distinct: Dictionary = {}
	for sd in range(1, 12):
		distinct[str(TL.make_quiz(l, sd))] = true
	if distinct.size() < 4:
		e.append("quizzes barely vary with the seed (%d distinct)" % distinct.size())
	for sd in range(1, 12):
		var edges: Dictionary = {}
		for q in TL.make_quiz(l, sd):
			edges[q["pid"] + "|" + q["slot"]] = true
		if edges.size() != 5:
			e.append("seed %d: questions repeat an edge" % sd)
	return e


func test_quiz_options() -> Array:
	var e: Array = []
	for l in TL.lessons():
		for sd in range(1, 8):
			for q in TL.make_quiz(l, sd):
				var ids: Dictionary = {}
				var texts: Dictionary = {}
				for o in q["options"]:
					ids[o["id"]] = true
					texts[o["text"]["vi"]] = true
				if not ids.has(q["answer"]):
					e.append("%s: answer is not among the options" % l["id"])
				if ids.size() != q["options"].size() or texts.size() != q["options"].size():
					e.append("%s: duplicate options" % l["id"])
				if q["options"].size() < 3 or q["options"].size() > TL.OPTIONS:
					e.append("%s: %d options" % [l["id"], q["options"].size()])
				if bool(q["rev"]) and q["slot"] != "event":
					e.append("only event questions may be reversed")
	return e


func test_record() -> Array:
	var e: Array = []
	var best: Dictionary = {}
	if not TL.record(best, "a", 3) or int(best["a"]) != 3:
		e.append("first score is a best")
	if TL.record(best, "a", 2) or int(best["a"]) != 3:
		e.append("a lower score must not change the best")
	if TL.record(best, "b", 0) or int(best.get("b", -1)) != 0:
		e.append("0 is stored but is not a celebrated best")
	if TL.mastered(best, "a") or not TL.record(best, "a", 5) or not TL.mastered(best, "a"):
		e.append("5/5 masters the era")
	if TL.mastered_count(best) != 0:
		e.append("mastered_count counts only real lessons")
	return e


func test_distractors_wrong() -> Array:
	var e: Array = []
	for l in TL.lessons():
		var true_ids: Dictionary = {}
		var true_text: Dictionary = {}
		for p in l["people"]:
			for k in p["cards"]:
				true_ids[p["cards"][k]] = true
				true_text[k + "|" + str(l["cards"][p["cards"][k]]["text"]["vi"])] = true
		var decoys := 0
		for cid in l["order"]:
			if true_ids.has(cid):
				continue
			decoys += 1
			var c: Dictionary = l["cards"][cid]
			if true_text.has(str(c["kind"]) + "|" + str(c["text"]["vi"])):
				e.append("%s: decoy %s repeats a true text" % [l["id"], cid])
		if decoys < 3:
			e.append("%s: only %d decoys" % [l["id"], decoys])
	return e


func test_year_cards_consistent() -> Array:
	var e: Array = []
	var re := RegEx.new()
	re.compile("\\b\\d{3,4}\\b")
	var skipped := 0
	for l in TL.lessons():
		for p in l["people"]:
			if p["id"] in TL.YEAR_SKIP and (p["cards"] as Dictionary).has("year"):
				e.append("%s must have no year card" % p["id"])
			if not (p["cards"] as Dictionary).has("year"):
				skipped += 1
				continue
			var label := str(l["cards"][p["cards"]["year"]]["text"]["vi"])
			var ev := str(l["cards"][p["cards"]["event"]]["text"]["vi"])
			for m in re.search_all(ev):
				if label.find(m.get_string()) == -1 and not _in_range(label, int(m.get_string()), re):
					e.append("%s: event year %s outside label %s" % [p["id"], m.get_string(), label])
	if skipped == 0:
		e.append("no year slot was skipped at all")
	# synthetic: event year outside the label drops the slot
	var ps := [{"id": "x", "episode": "e1", "name": {"vi": "X", "en": "X"}, "event": {"vi": "Năm 907", "en": "907"}}]
	var eps := [{"id": "e1", "era": {"vi": "E", "en": "E"}, "year": {"vi": "905", "en": "905"}}]
	if TL._year_fits("x", ps[0]["event"], eps[0]["year"]):
		e.append("907 vs 905 should be skipped")
	if not TL._year_fits("x", {"vi": "Năm 905", "en": ""}, eps[0]["year"]):
		e.append("905 vs 905 should be kept")
	return e


func _in_range(label: String, y: int, re: RegEx) -> bool:
	var ms := re.search_all(label)
	if ms.is_empty():
		return false
	var lo := 99999
	var hi := -1
	for m in ms:
		lo = mini(lo, int(m.get_string()))
		hi = maxi(hi, int(m.get_string()))
	return y >= lo and y <= hi


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/teach_pupil.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("tch_best", {})
	var l: Dictionary = TL.lessons()[0]
	var n: Control = await _open({"lesson": l["id"]})
	if n.lesson.is_empty() or n._map == null:
		e.append("lesson did not open")
		return e
	# nothing taught: the pupil fails, grade 0 is saved but is not a best
	var r: Dictionary = n.ask_pupil()
	if int(r["score"]) != 0:
		e.append("empty pupil scored %d" % r["score"])
	await process_frame
	# teach everything through the screen's own handlers
	n._show_teach()
	await process_frame
	for p in l["people"]:
		n.select_person(p["id"])
		for k in p["cards"]:
			n.tap_card(p["cards"][k])
	if TL.node_count(n.graph) > 12 or TL.link_count(n.graph) < 5:
		e.append("teaching through the screen built a wrong graph")
	n.select_person(l["people"][0]["id"])
	var k0: String = (l["people"][0]["cards"] as Dictionary).keys()[0]
	var cid0: String = l["people"][0]["cards"][k0]
	n.tap_card(cid0)   # tap again takes it back
	if TL.taught(n.graph, l["people"][0]["id"], k0) != "":
		e.append("tapping a linked card again should take it back")
	n.tap_card(cid0)
	r = n.ask_pupil()
	await process_frame
	if int(r["score"]) != 5 or not bool(r["new_best"]):
		e.append("fully taught pupil should score 5 with a new best, got %d" % r["score"])
	if int(_save.get_v("tch_best", {}).get(l["id"], -1)) != 5:
		e.append("best not saved")
	# a worse later run does not lower the best
	n.graph = TL.new_graph()
	n.ask_pupil()
	if int(_save.get_v("tch_best", {}).get(l["id"], -1)) != 5:
		e.append("personal best must never go down")
	# the result page lists a trace for each wrong answer
	var txt := ""
	for i in n.quiz.size():
		var rr: Dictionary = n.last["results"][i]
		if not bool(rr["ok"]):
			txt = n.trace_text(n.quiz[i], rr["trace"])
			if not txt.begins_with("Bạn Nhí chưa biết vì chưa được dạy"):
				e.append("trace text: %s" % txt)
	n.queue_free()
	await process_frame
	return e


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("tch_best", {})
	var n: Control = await _open({})
	if n.best_of(str(TL.lessons()[0]["id"])) != -1:
		e.append("fresh save has no best")
	_save.set_v("tch_best", {str(TL.lessons()[0]["id"]): 5})
	if n.best_of(str(TL.lessons()[0]["id"])) != 5 or TL.mastered_count(_save.get_v("tch_best")) != 1:
		e.append("best / badge count")
	# open every lesson once in both languages to catch layout or format errors
	for lg in ["vi", "en"]:
		root.get_node("Loc").lang = lg
		for ls in TL.lessons():
			n.open_lesson(ls["id"])
			await process_frame
			n.select_person(ls["people"][0]["id"])
			n.ask_pupil()
	root.get_node("Loc").lang = "vi"
	n.queue_free()
	await process_frame
	return e
