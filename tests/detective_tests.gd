extends SceneTree
## Headless tests for "Tham tu su" (src/core/detective_logic.gd, src/data/detective.json, src/ui/detective.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/detective_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var DG: GDScript = null
var EP: Array = []
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	DG = load("res://src/core/detective_logic.gd")
	EP = root.get_node("Data").episodes
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_detective_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_labels, test_generated, test_rules, test_score_stars, test_bots, test_determinism, test_ui_keys,
		test_screen_home, test_screen_play, test_screen_result,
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
	print("FAILED: %d" % _fail if _fail > 0 else "%d pass, 0 fail" % _pass)
	quit(0 if _fail == 0 else 1)


func _bi(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""


func _txt(d: Variant) -> String:
	return (str(d.get("vi", "")) + " " + str(d.get("en", ""))).to_lower() if d is Dictionary else ""


func test_data() -> Array:
	var e: Array = []
	var n: int = DG.level_count()
	if n < 8 or n > 10:
		e.append("need 8-10 cases, have %d" % n)
	var ids: Dictionary = {}
	var hand := 0
	var gen := 0
	var prev_tier := 0
	for i in n:
		var lv: Dictionary = DG.levels()[i]
		var id := str(lv.get("id", ""))
		if id == "" or ids.has(id):
			e.append("level %d id empty or duplicate" % i)
		ids[id] = true
		if not _bi(lv.get("name", {})):
			e.append("level %d name" % i)
		if str(lv.get("kind", "")) == "gen":
			gen += 1
			var tier := int(lv.get("tier", -1))
			if tier < 0 or tier > 2 or tier < prev_tier:
				e.append("level %d tier %d out of order" % [i, tier])
			prev_tier = maxi(prev_tier, tier)
		else:
			hand += 1
			if DG.case_by_id(str(lv.get("case", ""))).is_empty():
				e.append("level %d has no case %s" % [i, str(lv.get("case", ""))])
	if hand < 5 or gen < 3:
		e.append("need at least 5 hand-written and 3 generated cases (%d / %d)" % [hand, gen])
	var idx: Dictionary = DG.index(EP)
	var ep_ids: Dictionary = {}
	for ep: Dictionary in EP:
		ep_ids[str(ep["id"])] = true
	for c: Dictionary in DG.data().get("cases", []):
		var cid := str(c["id"])
		if not _bi(c.get("q", {})) or not _bi(c.get("hint", {})):
			e.append("%s: q / hint need vi and en" % cid)
		var ch: Array = c["choices"]
		if ch.size() < 3 or ch.size() > 4:
			e.append("%s: 3-4 choices" % cid)
		for x in ch:
			if not _bi(x):
				e.append("%s: a choice lacks a language" % cid)
		if int(c["answer"]) < 0 or int(c["answer"]) >= ch.size():
			e.append("%s: answer out of range" % cid)
		var clues: Array = c["clues"]
		if clues.size() < 4 or clues.size() > 6:
			e.append("%s: 4-6 clues, has %d" % [cid, clues.size()])
		var trues := 0
		var others := 0
		var key_hits := 0
		var slots_seen: Dictionary = {}
		var key := str(c.get("key", "")).to_lower()
		if key == "":
			e.append("%s: no key" % cid)
		for r: Dictionary in clues:
			if not idx.has(str(r["ref"])):
				e.append("%s: clue %s is not a codex entry" % [cid, str(r["ref"])])
				continue
			var ce: Dictionary = idx[str(r["ref"])]
			if not ep_ids.has(str(ce["ep"])):
				e.append("%s: clue episode missing" % cid)
			if str(ce["kind"]) == "true":
				trues += 1
				if key != "" and (str(ce["title"].get("vi", "")) + " " + str(ce["body"].get("vi", ""))).to_lower().contains(key):
					key_hits += 1
			else:
				others += 1
			var sl := str(r.get("slot", ""))
			if sl != "" and not DG.SLOTS.has(sl):
				e.append("%s: bad slot %s" % [cid, sl])
			if sl != "":
				slots_seen[sl] = true
		if trues < 2 or others < 1:
			e.append("%s: needs 2+ source clues and 1+ doubtful ones (%d / %d)" % [cid, trues, others])
		if key_hits < 1:
			e.append("%s: no source clue contains the answer key '%s'" % [cid, key])
		if slots_seen.size() < 2:
			e.append("%s: the who/when/where board needs 2+ tagged clues" % cid)
		var lr: Array = c.get("learn", [])
		if lr.is_empty() or lr.size() > 2:
			e.append("%s: 1-2 learn lines" % cid)
		for f in lr:
			if not _bi(f):
				e.append("%s: learn line lacks a language" % cid)
		var oc := int(c.get("open", 0))
		if oc < 1 or oc >= clues.size():
			e.append("%s: open count" % cid)
	return e


## The label of a clue is exactly the codex label, in every case, in both modes.
func test_labels() -> Array:
	var e: Array = []
	var idx: Dictionary = DG.index(EP)
	for i in DG.level_count():
		for easy in [false, true]:
			for sd in 8:
				var s: Dictionary = DG.new_game(EP, i, easy, sd + 1)
				if s.is_empty():
					e.append("level %d did not build" % i)
					continue
				var any_true := false
				for k in int(s["open0"]):
					if str(s["clues"][k]["kind"]) == "true":
						any_true = true
				if not any_true:
					e.append("level %d seed %d: no source clue open at the start" % [i, sd])
				for c: Dictionary in s["clues"]:
					if str(idx[str(c["id"])]["kind"]) != str(c["kind"]):
						e.append("clue %s label differs from the codex" % str(c["id"]))
				var ids: Dictionary = {}
				for c: Dictionary in s["clues"]:
					if ids.has(c["id"]):
						e.append("level %d: duplicate clue %s" % [i, str(c["id"])])
					ids[c["id"]] = true
	return e


func test_generated() -> Array:
	var e: Array = []
	var cands: Array = DG.candidates(EP)
	print("  generated candidates: %d quiz questions" % cands.size())
	if cands.size() < 40:
		e.append("too few generated candidates: %d" % cands.size())
	var ep_ids: Dictionary = {}
	for ep: Dictionary in EP:
		ep_ids[str(ep["id"])] = true
	for i in DG.level_count():
		if str(DG.levels()[i].get("kind", "")) != "gen":
			continue
		var tier := int(DG.levels()[i].get("tier", 0))
		for sd in 60:
			var s: Dictionary = DG.new_game(EP, i, sd % 2 == 0, sd + 100)
			if s.is_empty():
				e.append("generated level %d seed %d is empty" % [i, sd])
				continue
			var clues: Array = s["clues"]
			var want: int = DG.TIER_CLUES[tier]
			if clues.size() != want:
				e.append("tier %d needs %d clues, got %d" % [tier, want, clues.size()])
			var trues := 0
			var hits := 0
			var key := str(s["key"]).to_lower()
			for c: Dictionary in clues:
				if str(c["kind"]) == "true":
					trues += 1
					if (_txt(c["title"]) + _txt(c["body"])).contains(key):
						hits += 1
				if not ep_ids.has(str(c["ep"])):
					e.append("clue source episode %s does not exist" % str(c["ep"]))
			if hits < 2:
				e.append("level %d seed %d: only %d source clues contain the answer '%s'" % [i, sd, hits, key])
			if trues < 2 or clues.size() - trues < 1:
				e.append("level %d seed %d: needs 2+ source clues and 1+ doubtful (%d of %d)" % [i, sd, trues, clues.size()])
			if (s["choices"] as Array).size() < 3:
				e.append("fewer than 3 choices")
			if DG.facts(s).is_empty():
				e.append("generated case has no learn line")
			for f in DG.facts(s):
				if not _bi(f):
					e.append("generated learn line lacks a language")
			if bool(s["board"]):
				e.append("generated cases have no who/when/where board")
		if e.size() > 10:
			break
	return e


func test_rules() -> Array:
	var e: Array = []
	var s: Dictionary = DG.new_game(EP, 1, false, 3)   # "trongdong": 6 clues, 4 choices, 3 open
	if int(s["open"]) != 3 or (s["clues"] as Array).size() != 6:
		e.append("start state: open %d clues %d" % [int(s["open"]), (s["clues"] as Array).size()])
	if DG.set_mark(s, 4, 1):
		e.append("cannot mark a clue that is not open")
	if not DG.set_mark(s, 0, 1) or int((s["marks"] as Array)[0]) != 1:
		e.append("mark")
	if DG.set_mark(s, 0, 3):
		e.append("bad mark value accepted")
	if not DG.set_slot(s, 0, 2) or DG.SLOTS[int((s["slots"] as Array)[0])] != "when":
		e.append("slot")
	if not DG.open_next(s) or int(s["open"]) != 4 or int(s["bought"]) != 1:
		e.append("open_next")
	var ans := int(s["answer"])
	var wrong_i := (ans + 1) % 4
	var r1: String = DG.accuse(s, wrong_i)
	if r1 != "wrong" or int(s["wrong"]) != 1 or not bool((s["elim"] as Array)[wrong_i]):
		e.append("wrong accusation: %s" % r1)
	if int(s["open"]) != 5 or int(s["free"]) != 1 or int(s["bought"]) != 1:
		e.append("a wrong accusation should open one free clue (open %d free %d)" % [int(s["open"]), int(s["free"])])
	if DG.accuse(s, wrong_i) != "gone":
		e.append("crossed-out answer can be accused again")
	if DG.accuse(s, 9) != "bad" or DG.accuse(s, -1) != "bad":
		e.append("bad choice index")
	if DG.choices_left(s) != 3:
		e.append("choices left")
	if DG.accuse(s, ans) != "right" or not bool(s["finished"]) or not bool(s["solved"]):
		e.append("right accusation")
	if DG.accuse(s, ans) != "done" or DG.open_next(s) or DG.set_mark(s, 0, 2):
		e.append("a finished case must not change")
	# easy mode: one more clue open, one wrong answer already crossed out, hint text exists
	var se: Dictionary = DG.new_game(EP, 1, true, 3)
	if int(se["open"]) != 4 or DG.choices_left(se) != 3:
		e.append("easy start: open %d left %d" % [int(se["open"]), DG.choices_left(se)])
	if bool((se["elim"] as Array)[int(se["answer"])]):
		e.append("easy mode crossed out the right answer")
	# wrong accusations never exceed choices - 1
	var s3: Dictionary = DG.new_game(EP, 7, false, 5)
	for k in 10:
		DG.accuse(s3, k % (s3["choices"] as Array).size())
	if not bool(s3["finished"]) or int(s3["wrong"]) > (s3["choices"] as Array).size() - 1:
		e.append("accusing every answer must end the case")
	return e


func test_score_stars() -> Array:
	var e: Array = []
	var s: Dictionary = DG.new_game(EP, 1, false, 9)
	if DG.score(s) != 0 or DG.stars(s) != 0:
		e.append("an open case scores nothing")
	for i in int(s["open"]):
		DG.set_mark(s, i, 1 if str(s["clues"][i]["kind"]) == "true" else 2)
		DG.set_slot(s, i, DG.SLOTS.find(str(s["clues"][i]["slot"])))
	var mr: int = DG.marks_right(s)
	var sr: int = DG.slots_right(s)
	DG.accuse(s, int(s["answer"]))
	var expect: int = DG.PTS_SOLVE + DG.PTS_MARK * mr + DG.PTS_SLOT * sr
	if DG.score(s) != expect:
		e.append("score formula: %d vs %d" % [DG.score(s), expect])
	if DG.stars(s) != 3:
		e.append("perfect play should give 3 stars")
	# one wrong guess, all marked right: 2 stars; two wrong: 1 star
	var s2: Dictionary = DG.new_game(EP, 1, false, 9)
	for i in int(s2["open"]):
		DG.set_mark(s2, i, 1 if str(s2["clues"][i]["kind"]) == "true" else 2)
	DG.accuse(s2, (int(s2["answer"]) + 1) % 4)
	for i in int(s2["open"]):
		DG.set_mark(s2, i, 1 if str(s2["clues"][i]["kind"]) == "true" else 2)
	DG.accuse(s2, int(s2["answer"]))
	if DG.stars(s2) != 2:
		e.append("one wrong guess should give 2 stars, got %d" % DG.stars(s2))
	var s3: Dictionary = DG.new_game(EP, 1, false, 9)
	DG.accuse(s3, (int(s3["answer"]) + 1) % 4)
	DG.accuse(s3, (int(s3["answer"]) + 2) % 4)
	DG.accuse(s3, int(s3["answer"]))
	if DG.stars(s3) != 1 or DG.score(s3) < 0:
		e.append("two wrong guesses and no marks should give 1 star")
	# opening clues by choice costs points
	var s4: Dictionary = DG.new_game(EP, 1, false, 9)
	DG.open_next(s4)
	DG.open_next(s4)
	DG.accuse(s4, int(s4["answer"]))
	if DG.score(s4) != maxi(0, DG.PTS_SOLVE - 2 * DG.PTS_OPEN):
		e.append("opening clues should cost points: %d" % DG.score(s4))
	return e


func test_bots() -> Array:
	var e: Array = []
	var star3_random := 0
	var runs_random := 0
	var solved_all := true
	for i in DG.level_count():
		for easy in [false, true]:
			var oracle3 := 0
			var runs := 30
			var reader_wrong := 0
			for sd in runs:
				var o: Dictionary = DG.play_bot(EP, i, easy, 500 + sd, "oracle")
				if DG.stars(o) == 3:
					oracle3 += 1
				var idle: Dictionary = DG.play_bot(EP, i, easy, 600 + sd, "idle")
				if bool(idle["finished"]) or DG.score(idle) != 0:
					e.append("an idle player must not finish or score (level %d)" % i)
				var r: Dictionary = DG.play_bot(EP, i, easy, 700 + sd, "random")
				runs_random += 1
				if not bool(r["finished"]) or not bool(r["solved"]):
					solved_all = false
					e.append("random accuser did not end level %d seed %d" % [i, sd])
				if DG.stars(r) == 3:
					star3_random += 1
				var rd: Dictionary = DG.play_bot(EP, i, easy, 800 + sd, "reader")
				if not bool(rd["solved"]):
					e.append("reader did not solve level %d" % i)
				reader_wrong += int(rd["wrong"])
			if oracle3 < runs:
				e.append("level %d easy=%s: informed bot got 3 stars only %d/%d" % [i + 1, str(easy), oracle3, runs])
			if reader_wrong > runs / 3:
				e.append("level %d easy=%s: a careful reader guessed wrong %d times in %d games" % [i + 1, str(easy), reader_wrong, runs])
	print("  random accuser: 3 stars in %d/%d games" % [star3_random, runs_random])
	if star3_random * 6 > runs_random:
		e.append("random play gets 3 stars too often: %d/%d" % [star3_random, runs_random])
	return e


func test_determinism() -> Array:
	var e: Array = []
	for i in [0, 3, 8]:
		var a: Dictionary = DG.play_bot(EP, i, false, 77, "random")
		var b: Dictionary = DG.play_bot(EP, i, false, 77, "random")
		if DG.score(a) != DG.score(b) or str(a["case_id"]) != str(b["case_id"]) or int(a["wrong"]) != int(b["wrong"]):
			e.append("same seed, different game at level %d" % i)
	var x: Dictionary = DG.new_game(EP, 0, false, 1)
	var seen: Dictionary = {}
	for sd in 40:
		seen[str(DG.new_game(EP, 0, false, sd + 1)["case_id"])] = true
	if seen.size() < 8:
		e.append("generated cases barely vary with the seed (%d different)" % seen.size())
	if x.is_empty():
		e.append("empty game")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/detective.json"))
	for k in d:
		if not str(k).begins_with("det_"):
			e.append("key without det_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/detective.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(det_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k2 in ["det_kind_true", "det_kind_legend", "det_kind_fiction", "det_slot_who", "det_slot_when", "det_slot_where", "det_slot_none", "det_title", "det_btn", "det_desc"]:
		if not d.has(k2):
			e.append("missing " + k2)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/detective.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("det_stars", {})
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({}, size)
			if not bool(n.call("_buttons_ok")):
				e.append("a home button is smaller than 56 px at %s %s" % [str(size), lang])
			if not n.unlocked(0) or n.unlocked(1):
				e.append("only case 1 should be open at the start")
			n.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	return e


func test_screen_play() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			for li in [1, 7, 8]:
				var n: Control = await _open({"level": li, "easy": li == 7, "seed": 5}, size)
				if n.s.is_empty():
					e.append("case %d did not start at %s" % [li, str(size)])
					n.queue_free()
					continue
				if not bool(n.call("_buttons_ok")):
					e.append("a play button is smaller than 56 px (case %d, %s, %s)" % [li, str(size), lang])
				var open0 := int(n.s["open"])
				if not n.open_clue() or int(n.s["open"]) != open0 + 1:
					e.append("open_clue did not open a clue")
				if not n.mark(0, 1) or int(n.s["marks"][0]) != 1:
					e.append("mark did not stick")
				n.mark(0, 1)
				if int(n.s["marks"][0]) != 0:
					e.append("tapping a mark twice should clear it")
				if bool(n.s["board"]):
					n.cycle_slot(0)
					if int(n.s["slots"][0]) != 1:
						e.append("slot did not cycle")
				await process_frame
				if not bool(n.call("_buttons_ok")):
					e.append("a button shrank after opening a clue (case %d, %s)" % [li, str(size)])
				var wrong: int = (int(n.s["answer"]) + 1) % (n.s["choices"] as Array).size()
				if bool((n.s["elim"] as Array)[wrong]):
					wrong = (wrong + 1) % (n.s["choices"] as Array).size()
					if wrong == int(n.s["answer"]):
						wrong = (wrong + 1) % (n.s["choices"] as Array).size()
				var before := int(n.s["open"])
				if n.accuse(wrong) != "wrong":
					e.append("wrong accusation not reported")
				if int(n.s["open"]) < mini(before + 1, (n.s["clues"] as Array).size()):
					e.append("the wrong accusation did not open a clue")
				if n.accuse(wrong) != "gone":
					e.append("crossed-out answer should be refused")
				await process_frame
				n.queue_free()
				await process_frame
	root.get_node("Loc").lang = "vi"
	return e


func test_screen_result() -> Array:
	var e: Array = []
	_save.set_v("det_stars", {})
	_save.set_v("det_best", {})
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		var n: Control = await _open({"level": 0, "easy": true, "seed": 3}, size)
		for i in int(n.s["open"]):
			n.mark(i, 1 if str(n.s["clues"][i]["kind"]) == "true" else 2)
		if n.accuse(int(n.s["answer"])) != "right":
			e.append("the right answer was refused")
		await process_frame
		await process_frame
		var st: Variant = _save.get_v("det_stars", {})
		if not (st is Dictionary) or int((st as Dictionary).get("e_d01", 0)) < 3:
			e.append("stars were not saved: %s" % str(st))
		var bs: Variant = _save.get_v("det_best", {})
		if not (bs is Dictionary) or int((bs as Dictionary).get("e_d01", 0)) < 30:
			e.append("best score was not saved: %s" % str(bs))
		if not n.unlocked(1):
			e.append("case 2 should open after a win")
		if not bool(n.call("_buttons_ok")):
			e.append("a result button is smaller than 56 px at %s" % str(size))
		var all_text := ""
		for l in n.find_children("*", "Label", true, false):
			all_text += (l as Label).text + "\n"
		if all_text.length() < 100:
			print(all_text.length(), " ", all_text)
			e.append("result screen looks empty")
		var ep_ok := false
		for src in n.s["sources"]:
			if all_text.contains(str(src)):
				ep_ok = true
		if not ep_ok:
			e.append("result screen does not list the source episodes")
		n.queue_free()
		await process_frame
	return e
