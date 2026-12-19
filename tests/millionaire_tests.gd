extends SceneTree
## Headless tests for "Ai la trieu phu Su" (src/core/millionaire_logic.gd, src/data/millionaire.json, src/ui/millionaire.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/millionaire_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var ML: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _quiz: Array = []


func _initialize() -> void:
	await process_frame
	ML = load("res://src/core/millionaire_logic.gd")
	_save = root.get_node("Save")
	_quiz = root.get_node("Data").quiz
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_mil_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_pool, test_data, test_prizes, test_oracle_wins, test_random_ends, test_fifty, test_audience, test_phone,
		test_swap_dip, test_determinism, test_no_repeat_and_climb, test_walk_and_floor, test_ui_keys,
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
	quit(0 if _fail == 0 else 1)


func test_pool() -> Array:
	var e: Array = []
	var n: int = ML.pool_size(_quiz)
	var bad := 0
	for q: Dictionary in _quiz:
		if (q["choices"] as Array).size() != 4:
			bad += 1
	print("  bank %d questions, %d usable (%d dropped), %d without 4 choices" % [_quiz.size(), n, _quiz.size() - n, bad])
	if n < 60:
		e.append("need >= 60 usable questions, have %d" % n)
	for it: Dictionary in ML.pool(_quiz):
		var q: Dictionary = it["q"]
		if (q["choices"] as Array).size() != 4:
			e.append("pooled question without 4 choices: %s" % str(q.get("id")))
	return e


func test_data() -> Array:
	var e: Array = []
	var fr: Array = ML.characters()
	if fr.size() < 3:
		e.append("need >= 3 friends")
	for f: Dictionary in fr:
		for k in ["id", "name", "role", "sure", "unsure"]:
			if not f.has(k):
				e.append("friend lacks %s" % k)
		for k in ["sure", "unsure"]:
			var d: Dictionary = f.get(k, {})
			for l in ["vi", "en"]:
				if not str(d.get(l, "")).contains("%s"):
					e.append("friend %s %s %s lacks %%s" % [f.get("id"), k, l])
	return e


func test_prizes() -> Array:
	var e: Array = []
	for i in range(1, ML.N):
		if ML.LADDER[i] <= ML.LADDER[i - 1]:
			e.append("ladder must grow")
	if ML.LADDER.size() != 12:
		e.append("12 rungs")
	if ML.floor_n(3) != 0 or ML.floor_n(4) != 4 or ML.floor_n(7) != 4 or ML.floor_n(8) != 8 or ML.floor_n(11) != 8:
		e.append("safe floors")
	if ML.rank_of(0) != 0 or ML.rank_of(4) != 1 or ML.rank_of(8) != 2 or ML.rank_of(11) != 3 or ML.rank_of(12) != 4:
		e.append("ranks")
	return e


func test_oracle_wins() -> Array:
	var e: Array = []
	for easy in [false, true]:
		var wins := 0
		for sd in 150:
			var s: Dictionary = ML.play_bot(_quiz, easy, 100 + sd, "oracle")
			if bool(s["won"]) and int(s["correct_n"]) == 12 and ML.final_prize(s) == ML.LADDER[11] and ML.stars(s) == 3:
				wins += 1
		print("  informed bot easy=%s: %d/150" % [str(easy), wins])
		if wins != 150:
			e.append("informed bot must win 12/12 every time (easy=%s): %d/150" % [str(easy), wins])
	return e


func test_random_ends() -> Array:
	var e: Array = []
	for easy in [false, true]:
		var wins := 0
		var tot := 0
		for sd in 300:
			var s: Dictionary = ML.play_bot(_quiz, easy, 500 + sd, "random")
			if not bool(s["over"]):
				e.append("random bot did not finish seed %d" % sd)
			if bool(s["won"]):
				wins += 1
			tot += int(s["correct_n"])
		print("  random bot easy=%s: won %d/300, avg correct %.2f" % [str(easy), wins, tot / 300.0])
		if wins > 3:
			e.append("random taps should hardly ever win: %d/300" % wins)
	for sd in 100:
		var s2: Dictionary = ML.play_bot(_quiz, sd % 2 == 0, 900 + sd, "smart")
		if not bool(s2["over"]):
			e.append("smart bot did not finish")
	return e


func test_fifty() -> Array:
	var e: Array = []
	for sd in 300:
		var s: Dictionary = ML.new_game(_quiz, sd % 2 == 0, 40 + sd)
		for l in sd % 12:
			ML.answer(s, ML.correct_pos(s))
			ML.next(s)
		var gone: Array = ML.fifty(s)
		var rem: Array = ML.remaining(s)
		if gone.size() != 2 or rem.size() != 2 or not rem.has(ML.correct_pos(s)):
			e.append("50:50 broke on seed %d: removed %s remaining %s" % [sd, str(gone), str(rem)])
		if ML.available(s, "fifty") or ML.fifty(s).size() != 0:
			e.append("50:50 usable twice")
		if ML.answer(s, gone[0] if gone.size() > 0 else 0) != "none" and gone.size() > 0:
			e.append("a removed choice could be picked")
	return e


func test_audience() -> Array:
	var e: Array = []
	var lead_early := 0
	var n_early := 0
	var lead_all := 0
	var n_all := 0
	for sd in 400:
		var s: Dictionary = ML.new_game(_quiz, false, 7 + sd)
		var lv := sd % 12
		for l in lv:
			ML.answer(s, ML.correct_pos(s))
			ML.next(s)
		var use_fifty := sd % 3 == 0
		if use_fifty:
			ML.fifty(s)
		var pct: Array = ML.audience(s)
		var sum := 0
		for x: int in pct:
			sum += x
		if sum != 100:
			e.append("audience sums to %d" % sum)
		for p in 4:
			if ML.is_removed(s, p) and pct[p] != 0:
				e.append("audience votes for a removed choice")
		var cp: int = ML.correct_pos(s)
		var top := 0
		for p in 4:
			if pct[p] > pct[top]:
				top = p
		var ok: bool = top == cp or pct[cp] == pct[top]
		n_all += 1
		lead_all += 1 if ok else 0
		if lv < 4:
			n_early += 1
			lead_early += 1 if ok else 0
	print("  audience: correct leads %d/%d overall, %d/%d on questions 1-4" % [lead_all, n_all, lead_early, n_early])
	if float(lead_early) / n_early < 0.95:
		e.append("audience should be very accurate on easy questions: %d/%d" % [lead_early, n_early])
	if float(lead_all) / n_all < 0.8 or lead_all == n_all:
		e.append("audience should be mostly right but not always: %d/%d" % [lead_all, n_all])
	return e


func test_phone() -> Array:
	var e: Array = []
	var early_ok := 0
	var early_n := 0
	var late_ok := 0
	var late_n := 0
	var ids := {}
	for sd in 600:
		var s: Dictionary = ML.new_game(_quiz, false, 3 + sd)
		var lv := 0 if sd % 2 == 0 else 11
		for l in lv:
			ML.answer(s, ML.correct_pos(s))
			ML.next(s)
		var r: Dictionary = ML.phone(s)
		ids[r["who"]] = true
		var right: bool = int(r["pick"]) == ML.correct_pos(s)
		if lv == 0:
			early_n += 1
			early_ok += 1 if right else 0
		else:
			late_n += 1
			late_ok += 1 if right else 0
		if ML.phone(s).size() != 0:
			e.append("phone usable twice")
	print("  phone: right %d/%d on question 1, %d/%d on question 12; %d friends" % [early_ok, early_n, late_ok, late_n, ids.size()])
	if float(early_ok) / early_n < 0.9:
		e.append("phone should be reliable early")
	if float(late_ok) / late_n > 0.85 or float(late_ok) / late_n < 0.4:
		e.append("phone should be doubtful on the hardest question: %d/%d" % [late_ok, late_n])
	if ids.size() < 3:
		e.append("friends never vary")
	return e


func test_swap_dip() -> Array:
	var e: Array = []
	for sd in 100:
		var s: Dictionary = ML.new_game(_quiz, true, 60 + sd)
		var before: String = str(ML.question(s)["id"])
		if not ML.swap(s):
			e.append("swap refused")
		if str(ML.question(s)["id"]) == before:
			e.append("swap kept the same question")
		if ML.swap(s):
			e.append("swap twice")
		# second try: a wrong pick is only crossed out
		if not ML.dip(s):
			e.append("dip refused in easy mode")
		var wrong: int = (ML.correct_pos(s) + 1) % 4
		if ML.answer(s, wrong) != "retry" or bool(s["over"]):
			e.append("dip should forgive the first wrong pick")
		if ML.answer(s, wrong) != "none":
			e.append("a crossed-out choice can not be picked again")
		if ML.answer(s, ML.correct_pos(s)) != "correct":
			e.append("the right pick after a retry should count")
	var n: Dictionary = ML.new_game(_quiz, false, 1)
	if ML.dip(n) or ML.lifelines(false).size() != 4 or ML.lifelines(true).size() != 5:
		e.append("dip is an easy-mode helpline only")
	return e


func test_determinism() -> Array:
	var e: Array = []
	var a: Dictionary = ML.new_game(_quiz, false, 4242)
	var b: Dictionary = ML.new_game(_quiz, false, 4242)
	for l in 12:
		if str(a["main"][l]["id"]) != str(b["main"][l]["id"]):
			e.append("same seed, different question %d" % l)
	if ML.audience(a) != ML.audience(b) or ML.phone(a) != ML.phone(b):
		e.append("helplines are not seeded")
	var c: Dictionary = ML.new_game(_quiz, false, 4243)
	var diff := 0
	for l in 12:
		if str(a["main"][l]["id"]) != str(c["main"][l]["id"]):
			diff += 1
	if diff < 6:
		e.append("different seeds should differ")
	return e


func test_no_repeat_and_climb() -> Array:
	var e: Array = []
	var pl: Array = ML.pool(_quiz)
	var dmap := {}
	for it: Dictionary in pl:
		dmap[str(it["id"])] = it["d"]
	for easy in [false, true]:
		var avg: Array = [0.0, 0.0, 0.0]
		for sd in 60:
			var s: Dictionary = ML.new_game(_quiz, easy, 20 + sd)
			var seen := {}
			for l in 12:
				for q: Dictionary in [s["main"][l], s["spare"][l]]:
					var id := str(q["id"])
					if seen.has(id):
						e.append("repeated question %s (seed %d)" % [id, sd])
					seen[id] = true
				if (s["main"][l]["choices"] as Array).size() != 4:
					e.append("question without 4 choices")
			for l in 12:
				avg[ML.tier_of(l, easy)] += dmap[str(s["main"][l]["id"])]
			# within the game, difficulty never drops by a tier
			for l in range(1, 12):
				if dmap[str(s["main"][l]["id"])] < dmap[str(s["main"][l - 1]["id"])] - 0.0001 and ML.tier_of(l, easy) == ML.tier_of(l - 1, easy):
					e.append("difficulty not ascending inside a tier")
					break
		var cnt: Array = [0, 0, 0]
		for l in 12:
			cnt[ML.tier_of(l, easy)] += 60
		for i in 3:
			avg[i] = avg[i] / cnt[i]
		if not (avg[0] < avg[1] and avg[1] < avg[2]):
			e.append("tiers should get harder: %s" % str(avg))
	# easy mode has more easy questions
	var ne := 0
	var nn := 0
	for l in 12:
		ne += 1 if ML.tier_of(l, true) == 0 else 0
		nn += 1 if ML.tier_of(l, false) == 0 else 0
	if ne <= nn:
		e.append("easy mode needs more easy questions")
	return e


func test_walk_and_floor() -> Array:
	var e: Array = []
	var s: Dictionary = ML.new_game(_quiz, false, 9)
	for l in 5:
		ML.answer(s, ML.correct_pos(s))
		ML.next(s)
	ML.walk(s)
	if ML.final_prize(s) != ML.LADDER[4] or not bool(s["over"]):
		e.append("walking away keeps the current prize")
	var s2: Dictionary = ML.new_game(_quiz, false, 9)
	for l in 9:
		ML.answer(s2, ML.correct_pos(s2))
		ML.next(s2)
	var r: String = ML.answer(s2, (ML.correct_pos(s2) + 1) % 4)
	if r != "wrong" or ML.final_prize(s2) != ML.LADDER[7] or ML.rank_key(s2) != 2:
		e.append("a miss after question 9 falls back to the question-8 mark (got %d)" % ML.final_prize(s2))
	var s3: Dictionary = ML.new_game(_quiz, false, 9)
	ML.answer(s3, (ML.correct_pos(s3) + 1) % 4)
	if ML.final_prize(s3) != 0 or ML.rank_key(s3) != 0:
		e.append("an early miss leaves nothing")
	if (s3["missed"] as Dictionary).is_empty():
		e.append("missed question not recorded")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/millionaire.json"))
	for k in d:
		if not str(k).begins_with("mil_"):
			e.append("key without mil_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/millionaire.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(mil_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for ll in ["fifty", "aud", "phone", "swap", "dip"]:
		if not d.has("mil_ll_" + ll) or not d.has("mil_ll_hint_" + ll):
			e.append("missing helpline text " + ll)
	for r in 5:
		if not d.has("mil_rank_%d" % r):
			e.append("missing rank %d" % r)
	for k in ["mil_title", "mil_btn", "mil_desc"]:
		if not d.has(k):
			e.append("menu string " + k)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/millionaire.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen_home() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		root.get_node("Loc").set_language(lang)
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({}, size)
			if not bool(n.call("_buttons_ok")):
				e.append("a home button is smaller than 56 px at %s %s" % [str(size), lang])
			n.queue_free()
			await process_frame
	root.get_node("Loc").set_language("vi")
	return e


func test_screen_play() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		root.get_node("Loc").set_language(lang)
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"start": true, "easy": true, "seed": 5}, size)
			if n.s.is_empty():
				e.append("game did not start at %s" % str(size))
				n.queue_free()
				continue
			if not bool(n.call("_buttons_ok")):
				e.append("a play button is smaller than 56 px at %s %s" % [str(size), lang])
			for b: Button in n._answers:
				if b.text.length() < 4:
					e.append("empty answer button")
			# helplines through the screen
			n.use_helpline("fifty")
			n.use_helpline("aud")
			n.use_helpline("phone")
			if ML.remaining(n.s).size() != 2:
				e.append("50:50 did not remove two choices on screen")
			await process_frame
			# first tap only selects; the second locks
			var cp: int = ML.correct_pos(n.s)
			n.choose(cp)
			if int(n.s["answers"]) != 0:
				e.append("a first tap must only select")
			n.choose(cp, true)
			if int(n.s["correct_n"]) != 1 or not n._revealed:
				e.append("locked correct answer did not count")
			n._after_reveal()
			if int(n.s["level"]) != 1:
				e.append("did not move to question 2")
			n.use_helpline("swap")
			# play the rest with the right answers
			var guard := 0
			while not bool(n.s["over"]) and guard < 40:
				n.choose(ML.correct_pos(n.s), true)
				n._after_reveal()
				guard += 1
				await process_frame
			if not bool(n.s["won"]):
				e.append("a full game through the screen was not won")
			n.queue_free()
			await process_frame
	root.get_node("Loc").set_language("vi")
	return e


func test_screen_result() -> Array:
	var e: Array = []
	_save.set_v("mil_best", {})
	_save.set_v("mil_stars", {})
	var n: Control = await _open({"start": true, "easy": false, "seed": 11})
	for i in 5:
		n.choose(ML.correct_pos(n.s), true)
		n._after_reveal()
	n.walk_now()
	if bool(n.s["over"]):
		e.append("walking needs a second tap")
	n.walk_now()
	await process_frame
	if not bool(n.s["over"]):
		e.append("walk did not end the game")
	var b: Variant = _save.get_v("mil_best", {})
	if not (b is Dictionary) or int((b as Dictionary).get("n", 0)) != ML.LADDER[4]:
		e.append("record not saved: %s" % str(b))
	var st: Variant = _save.get_v("mil_stars", {})
	if not (st is Dictionary) or int((st as Dictionary).get("n", 0)) != 1:
		e.append("stars not saved: %s" % str(st))
	if not bool(n.call("_buttons_ok")):
		e.append("a result button is smaller than 56 px")
	n.share_result()
	if str(n.call("_share_text")).length() < 20:
		e.append("share text empty")
	n.queue_free()
	await process_frame
	# a miss
	var n2: Control = await _open({"start": true, "easy": false, "seed": 12}, Vector2i(844, 390))
	n2.choose((ML.correct_pos(n2.s) + 1) % 4, true)
	await process_frame
	if not bool(n2.s["over"]) or str(n2.s["reason"]) != "wrong":
		e.append("a wrong answer should end the game")
	n2._after_reveal()
	await process_frame
	if not bool(n2.call("_buttons_ok")):
		e.append("a result button is smaller than 56 px at 844x390")
	n2.queue_free()
	await process_frame
	return e
