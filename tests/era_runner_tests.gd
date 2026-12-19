extends SceneTree
## Headless tests for "Chay qua cac thoi dai" (src/core/era_logic.gd, src/data/era_runner.json, src/ui/era_runner.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/era_runner_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var ER: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _quiz: Array = []


func _initialize() -> void:
	await process_frame
	ER = load("res://src/core/era_logic.gd")
	_save = root.get_node("Save")
	_quiz = root.get_node("Data").quiz
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_erun_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_pool, test_physics, test_obstacles, test_pickups, test_gate, test_perfect_bot, test_random_bot,
		test_weak_bot, test_always_ends, test_determinism, test_score, test_ui_keys, test_screen_home, test_screen_play,
		test_screen_result,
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
	print("---- %d passed, %d failed (0 fail means all good)" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


## A game with an empty course so single objects can be placed by hand.
func _blank(easy: bool = false) -> Dictionary:
	var s: Dictionary = ER.new_game(_quiz, easy, true, 1)
	s["ex"] = PackedInt32Array()
	s["et"] = PackedInt32Array()
	s["ey"] = PackedInt32Array()
	s["taken"] = []
	s["ptr"] = 0
	return s


func _put(s: Dictionary, x: int, kind: int, y: int = 0) -> void:
	var a: PackedInt32Array = s["ex"]
	a.append(x)
	s["ex"] = a
	var b: PackedInt32Array = s["et"]
	b.append(kind)
	s["et"] = b
	var c: PackedInt32Array = s["ey"]
	c.append(y)
	s["ey"] = c
	(s["taken"] as Array).append(0)


func _ticks(s: Dictionary, n: int) -> Array:
	var all: Array = []
	for i in n:
		all.append_array(ER.step(s))
	return all


func test_data() -> Array:
	var e: Array = []
	if ER.era_count() != 6:
		e.append("need 6 eras, have %d" % ER.era_count())
	for i in ER.era_count():
		var d: Dictionary = ER.eras()[i]
		for k in ["id", "name", "year", "eps", "sky", "far", "ground", "deco", "low", "high", "item", "hint", "facts"]:
			if not d.has(k):
				e.append("era %d lacks %s" % [i, k])
		for k in ["name", "year", "low", "high", "item", "hint"]:
			if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
				e.append("era %d %s needs vi and en" % [i, k])
		var f: Array = d["facts"]
		if f.is_empty() or f.size() > 2:
			e.append("era %d needs 1-2 facts" % i)
		for x: Dictionary in f:
			if str(x.get("vi", "")) == "" or str(x.get("en", "")) == "":
				e.append("era %d fact lacks a language" % i)
	var all_text := ""
	for i in ER.era_count():
		for x: Dictionary in ER.facts(i):
			all_text += str(x["vi"]) + str(x["en"])
	for need_s in ["Đông Sơn", "Hai Bà Trưng", "1010", "1428", "1789", "1945"]:
		if not all_text.contains(need_s):
			e.append("facts never mention " + need_s)
	if ER.order(true).size() != 3 or ER.order(false).size() != 6:
		e.append("short = 3 eras, full = 6")
	var full: int = ER.seconds(false, false)
	if full < 330 or full > 500:
		e.append("a full run should take about 6-8 minutes, got %d s" % full)
	return e


func test_pool() -> Array:
	var e: Array = []
	for i in ER.era_count():
		var p: Array = ER.pool(_quiz, i)
		if p.size() < 3:
			e.append("era %d has only %d usable gate questions" % [i, p.size()])
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for q: Dictionary in p:
			var g: Dictionary = ER.make_gate(q, rng)
			var opts: Array = g["opts"]
			var seen: Dictionary = {}
			for o in opts:
				seen[o] = true
			if opts.size() != 3 or seen.size() != 3:
				e.append("gate options not 3 distinct")
			if int(opts[int(g["lane"])]) != int(q["answer"]):
				e.append("gate lane is not the right answer")
	return e


func test_physics() -> Array:
	var e: Array = []
	var s := _blank()
	ER.jump(s)
	var peak := 0
	var t := 0
	while t < 60:
		ER.step(s)
		t += 1
		peak = maxi(peak, int(s["y"]))
		if int(s["y"]) == 0:
			break
	if peak < 60 or peak > 70:
		e.append("jump peak %d" % peak)
	if t < 20 or t > 24:
		e.append("jump takes %d ticks" % t)
	# no double jump in the air, but a jump pressed just before landing is buffered
	var s2 := _blank()
	ER.jump(s2)
	_ticks(s2, 3)
	var vy: int = s2["vy"]
	ER.jump(s2)
	if int(s2["vy"]) != vy:
		e.append("double jump")
	_ticks(s2, 30)
	if int(s2["y"]) != 0:
		e.append("did not land")
	# buffered jump: press 2 ticks before landing
	var s3 := _blank()
	ER.jump(s3)
	while int(s3["y"]) > 0 or int(s3["vy"]) == ER.JUMP_V or int(s3["t"]) == 0:
		ER.step(s3)
		if int(s3["t"]) >= 18:
			break
	ER.jump(s3)
	_ticks(s3, 6)
	if int(s3["y"]) == 0 and int(s3["t"]) < 30 and int(s3["vy"]) == 0 and not (int(s3["jbuf"]) == 0):
		e.append("buffer state")
	# duck
	var s4 := _blank()
	ER.press_down(s4)
	if ER.height(s4) != ER.DUCK_H:
		e.append("duck height")
	_ticks(s4, ER.DUCK_TICKS + 1)
	if ER.height(s4) != ER.STAND_H:
		e.append("duck should end")
	return e


func test_obstacles() -> Array:
	var e: Array = []
	# low obstacle: running into it costs a heart; jumping over it does not
	var s := _blank()
	_put(s, 400, ER.K_LOW)
	_ticks(s, 80)
	if int(s["hearts"]) != ER.HEARTS - 1:
		e.append("walking into a low obstacle should cost 1 heart (hearts %d)" % int(s["hearts"]))
	var s2 := _blank()
	_put(s2, 400, ER.K_LOW)
	var rng := RandomNumberGenerator.new()
	for i in 100:
		ER.bot_act(s2, rng, "perfect")
		ER.step(s2)
	if int(s2["hearts"]) != ER.HEARTS:
		e.append("a jump should clear a low obstacle")
	# high obstacle: ducking passes, standing and jumping both hit
	var s3 := _blank()
	_put(s3, 400, ER.K_HIGH)
	for i in 100:
		ER.bot_act(s3, rng, "perfect")
		ER.step(s3)
	if int(s3["hearts"]) != ER.HEARTS:
		e.append("ducking should clear a high obstacle")
	var s4 := _blank()
	_put(s4, 400, ER.K_HIGH)
	_ticks(s4, 80)
	if int(s4["hearts"]) != ER.HEARTS - 1:
		e.append("standing under a high obstacle should hit")
	var s5 := _blank()
	_put(s5, 400, ER.K_HIGH)
	var hit := false
	for i in 100:
		if i == 25:
			ER.jump(s5)
		ER.step(s5)
	hit = int(s5["hearts"]) < ER.HEARTS
	if not hit:
		e.append("jumping into a high obstacle should hit")
	# grace time: two hits in a row only cost one heart
	var s6 := _blank()
	_put(s6, 300, ER.K_LOW)
	_put(s6, 330, ER.K_LOW)
	_ticks(s6, 80)
	if int(s6["hearts"]) != ER.HEARTS - 1:
		e.append("grace time after a hit (hearts %d)" % int(s6["hearts"]))
	# three hearts lost = over
	var s7 := _blank()
	for i in 4:
		_put(s7, 300 + i * 400, ER.K_LOW)
	var ev := _ticks(s7, 400)
	if not bool(s7["finished"]) or bool(s7["won"]) or not ev.has("lose") or str(s7["why"]) != "hearts":
		e.append("no hearts should end the run (hearts %d, finished %s)" % [int(s7["hearts"]), str(s7["finished"])])
	return e


func test_pickups() -> Array:
	var e: Array = []
	var s := _blank()
	_put(s, 300, ER.K_COIN, 0)
	_put(s, 500, ER.K_SCROLL, 90)
	_put(s, 700, ER.K_COIN, 78)
	var rng := RandomNumberGenerator.new()
	_ticks(s, 40)
	if int(s["coins"]) != 1:
		e.append("a ground coin is collected by running (coins %d)" % int(s["coins"]))
	# a high scroll and a high coin need a jump
	var s2 := _blank()
	_put(s2, 500, ER.K_SCROLL, 90)
	_ticks(s2, 100)
	if int(s2["scrolls"]) != 0:
		e.append("high scroll collected without jumping")
	var s3 := _blank()
	_put(s3, 500, ER.K_SCROLL, 90)
	for i in 100:
		if i == 52:
			ER.jump(s3)
		ER.step(s3)
	if int(s3["scrolls"]) != 1:
		e.append("a jump should collect the high scroll")
	rng.seed = 1
	return e


func test_gate() -> Array:
	var e: Array = []
	for lane_pick in [-1, 0, 1, 2]:
		var s: Dictionary = ER.new_game(_quiz, false, true, 5)
		var g: Dictionary = s["gate"]
		if g.is_empty():
			e.append("no gate")
			continue
		s["ex"] = PackedInt32Array()
		s["et"] = PackedInt32Array()
		s["ey"] = PackedInt32Array()
		s["taken"] = []
		s["x"] = ER.RUN_LEN - 5.0
		var ev := _ticks(s, 2)
		if not ev.has("approach") and s["phase"] != "approach":
			e.append("approach did not start")
		var target: int = int(g["lane"]) if lane_pick < 0 else lane_pick
		ER.lane_to(s, target)
		var evs: Array = []
		var guard := 0
		while int(s["gates_done"]) == 0 and guard < 400:
			evs.append_array(ER.step(s))
			guard += 1
		var right: bool = target == int(g["lane"])
		if right and (not evs.has("gate_ok") or int(s["hearts"]) != ER.HEARTS or int(s["bonus"]) != ER.PTS_GATE):
			e.append("right lane should pass with a bonus")
		if not right and (not evs.has("gate_bad") or int(s["hearts"]) != ER.HEARTS - 1 or (s["wrong"] as Array).size() != 1):
			e.append("wrong lane should cost a heart")
		if int(s["pos"]) != 1 or int(s["era"]) != ER.SHORT_ERAS[1] or float(s["x"]) != 0.0:
			e.append("next era did not start")
	# jump / down move lanes in the approach, and not past the edges
	var s2: Dictionary = ER.new_game(_quiz, false, true, 5)
	s2["x"] = ER.RUN_LEN - 20.0
	_ticks(s2, 3)
	ER.jump(s2)
	ER.jump(s2)
	if int(s2["lane"]) != 0:
		e.append("jump should move the lane up (clamped)")
	ER.press_down(s2)
	ER.press_down(s2)
	ER.press_down(s2)
	if int(s2["lane"]) != 2:
		e.append("down should move the lane down (clamped)")
	return e


func test_perfect_bot() -> Array:
	var e: Array = []
	var wins := 0
	var total := 0
	for easy in [true, false]:
		for sd in range(1, 61):
			var s: Dictionary = ER.play_bot(_quiz, easy, true, sd, "perfect")
			total += 1
			if bool(s["won"]) and ER.stars(s) == 3 and int(s["gates_ok"]) == 3:
				wins += 1
			else:
				e.append("perfect bot short easy=%s seed %d: won %s hearts %d" % [str(easy), sd, str(s["won"]), int(s["hearts"])])
				if e.size() > 5:
					return e
	for sd in range(1, 9):
		for easy in [true, false]:
			var s2: Dictionary = ER.play_bot(_quiz, easy, false, sd, "perfect")
			if not bool(s2["won"]) or int(s2["gates_ok"]) != 6 or ER.stars(s2) != 3:
				e.append("perfect bot full easy=%s seed %d did not 3-star" % [str(easy), sd])
	return e


func test_random_bot() -> Array:
	var e: Array = []
	var wins := 0
	var n := 120
	for sd in n:
		var s: Dictionary = ER.play_bot(_quiz, sd % 2 == 0, true, sd + 1000, "random", 1.0, 0.34)
		if bool(s["won"]):
			wins += 1
	if wins > n * 3 / 10:
		e.append("random bot wins too often: %d/%d" % [wins, n])
	var wins_full := 0
	for sd in 30:
		var s2: Dictionary = ER.play_bot(_quiz, false, false, sd + 2000, "random", 1.0, 0.34)
		if bool(s2["won"]):
			wins_full += 1
	if wins_full > 2:
		e.append("random bot wins the full run too often: %d/30" % wins_full)
	print("      random bot wins: short %d/%d, full %d/30" % [wins, n, wins_full])
	return e


## A bot that misses some obstacles and some questions: wins sometimes, loses sometimes, keeps its hearts accounted for.
func test_weak_bot() -> Array:
	var e: Array = []
	var wins := 0
	var n := 60
	for sd in n:
		var s: Dictionary = ER.play_bot(_quiz, false, true, sd + 500, "sloppy", 0.985, 0.8)
		if bool(s["won"]):
			wins += 1
			if int(s["hearts"]) + int(s["hearts_lost"]) != ER.HEARTS:
				e.append("hearts do not add up")
		elif int(s["hearts"]) > 0:
			e.append("lost with hearts left")
	if wins < n / 10 or wins > n - 2:
		e.append("a careless bot should win some and lose some: %d/%d" % [wins, n])
	print("      careless bot wins: %d/%d" % [wins, n])
	return e


func test_always_ends() -> Array:
	var e: Array = []
	for sd in 150:
		var kind := "random" if sd % 3 == 0 else ("sloppy" if sd % 3 == 1 else "perfect")
		var s: Dictionary = ER.play_bot(_quiz, sd % 2 == 0, sd % 5 != 0, sd + 31, kind, 0.9, 0.5)
		if not bool(s["finished"]):
			e.append("game %d (%s) did not finish" % [sd, kind])
			if e.size() > 4:
				break
		if int(s["ticks_played"]) >= 40000:
			e.append("game %d hit the guard" % sd)
	# ~30 live objects at most: count objects within the view window along a whole run
	var s2: Dictionary = ER.new_game(_quiz, false, false, 3)
	var most := 0
	for era in 6:
		s2["era"] = era
		ER._start_era(s2)
		var ex: PackedInt32Array = s2["ex"]
		var j := 0
		for i in ex.size():
			while float(ex[j]) < float(ex[i]) - ER.VIEW:
				j += 1
			most = maxi(most, i - j + 1)
	if most > 30:
		e.append("too many objects in view: %d" % most)
	return e


func test_determinism() -> Array:
	var e: Array = []
	var a: Dictionary = ER.play_bot(_quiz, false, false, 77, "sloppy", 0.97, 0.7)
	var b: Dictionary = ER.play_bot(_quiz, false, false, 77, "sloppy", 0.97, 0.7)
	if ER.score(a) != ER.score(b) or int(a["t"]) != int(b["t"]) or int(a["hearts"]) != int(b["hearts"]):
		e.append("same seed, different run")
	var c: Dictionary = ER.new_game(_quiz, false, false, 78)
	var d: Dictionary = ER.new_game(_quiz, false, false, 79)
	if (c["ex"] as PackedInt32Array) == (d["ex"] as PackedInt32Array):
		e.append("different seeds should give different courses")
	return e


func test_score() -> Array:
	var e: Array = []
	var s: Dictionary = ER.play_bot(_quiz, false, true, 5, "perfect")
	var expect: int = int(float(s["dist"]) / 10.0) + int(s["coins"]) * ER.PTS_COIN + int(s["scrolls"]) * ER.PTS_SCROLL + int(s["gates_ok"]) * ER.PTS_GATE + ER.PTS_FINISH + int(s["hearts"]) * ER.PTS_HEART
	if ER.score(s) != expect:
		e.append("score formula: %d vs %d" % [ER.score(s), expect])
	if ER.stars({"won": true, "hearts_lost": 0}) != 3 or ER.stars({"won": true, "hearts_lost": 1}) != 2 or ER.stars({"won": true, "hearts_lost": 2}) != 1 or ER.stars({"won": false, "hearts_lost": 0}) != 0:
		e.append("stars")
	var fast: Dictionary = ER.play_bot(_quiz, false, true, 5, "perfect")
	var easy: Dictionary = ER.play_bot(_quiz, true, true, 5, "perfect")
	if ER.score(fast) <= 0 or ER.score(easy) <= 0:
		e.append("score should be positive")
	if ER.key(s) != "n_s" or ER.key(ER.new_game(_quiz, true, false, 1)) != "e_f":
		e.append("key")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/era_runner.json"))
	for k in d:
		if not str(k).begins_with("erun_"):
			e.append("key without erun_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/era_runner.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(erun_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["erun_title", "erun_btn", "erun_desc"]:
		if not d.has(k):
			e.append("missing " + k)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/era_runner.gd")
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
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({}, size)
			if n.get("_buttons_ok") != null and not bool(n.call("_buttons_ok")):
				e.append("a home button is smaller than 56 px at %s" % str(size))
			n.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	return e


func test_screen_play() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"start": true, "easy": true, "short": true}, size)
			if n.s.is_empty():
				e.append("run did not start at %s" % str(size))
				n.queue_free()
				continue
			var bd: Control = n._board
			if bd == null or bd.size.x < 300 or bd.size.y < 150:
				e.append("board has no room at %s: %s" % [str(size), str(bd.size if bd else Vector2.ZERO)])
			n.do_jump()
			for i in 5:
				n._tick()
			if int(n.s["y"]) <= 0:
				e.append("jump through the screen did not lift the runner")
			n.toggle_pause()
			var t0 := int(n.s["t"])
			for i in 5:
				n._tick()
			if int(n.s["t"]) != t0:
				e.append("pause must stop the clock")
			n.toggle_pause()
			for i in 5:
				n._tick()
			if int(n.s["t"]) <= t0:
				e.append("clock did not run after resume")
			n.restart()
			if int(n.s["t"]) != 0:
				e.append("restart did not reset the run")
			# play a full run through the screen, redraw at the gate
			var rng := RandomNumberGenerator.new()
			rng.seed = 9
			var guard := 0
			var saw_gate := false
			while not bool(n.s["finished"]) and guard < 40000:
				ER.bot_act(n.s, rng, "perfect")
				n._tick()
				guard += 1
				if n.s["phase"] == "approach" and not saw_gate:
					saw_gate = true
					await process_frame
			await process_frame
			if not bool(n.s["finished"]):
				e.append("screen run did not finish")
			if not saw_gate:
				e.append("never reached a gate")
			n.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	return e


func test_screen_result() -> Array:
	var e: Array = []
	_save.set_v("erun_stars", {})
	_save.set_v("erun_best", {})
	var n: Control = await _open({"start": true, "easy": true, "short": true})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var guard := 0
	while not bool(n.s["finished"]) and guard < 40000:
		ER.bot_act(n.s, rng, "perfect")
		n._tick()
		guard += 1
	await process_frame
	var st: Variant = _save.get_v("erun_stars", {})
	if not (st is Dictionary) or int((st as Dictionary).get("e_s", 0)) != 3:
		e.append("stars were not saved: %s" % str(st))
	var bs: Variant = _save.get_v("erun_best", {})
	if not (bs is Dictionary) or int((bs as Dictionary).get("e_s", 0)) < 500:
		e.append("best score was not saved: %s" % str(bs))
	var lines: Array = n.learned_lines()
	if lines.is_empty() or lines.size() > 3:
		e.append("learned lines: %d" % lines.size())
	n.queue_free()
	await process_frame
	return e
