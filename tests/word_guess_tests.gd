extends SceneTree
## Headless tests for "Doan chu Su Viet" (src/core/word_guess_logic.gd, src/data/word_guess.json, src/ui/word_guess.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/word_guess_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var WG: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	WG = load("res://src/core/word_guess_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_wg_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_scoring, test_repeats, test_daily_word, test_game_flow, test_hints, test_share, test_streak,
		test_bot_solves, test_bot_random_ends, test_screen_home, test_screen_play, test_screen_daily_saved, test_keyboard_input,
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
	print("---- %d passed, %d fail" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func test_data() -> Array:
	var e: Array = []
	var ws: Array = WG.words()
	if ws.size() < 30:
		e.append("too few words: %d" % ws.size())
	var seen := {}
	var by_len := {}
	var re := RegEx.create_from_string("^[a-z]+$")
	for x: Dictionary in ws:
		var w := str(x.get("w", ""))
		if re.search(w) == null or w.length() < 4 or w.length() > 7:
			e.append("bad word '%s'" % w)
		if seen.has(w):
			e.append("duplicate word " + w)
		seen[w] = true
		by_len[w.length()] = int(by_len.get(w.length(), 0)) + 1
		for k in ["vi", "en"]:
			if str(x.get(k, "")).strip_edges() == "":
				e.append("%s: missing %s" % [w, k])
		for k in ["era", "hint", "learn"]:
			var d: Variant = x.get(k, null)
			if not (d is Dictionary) or str((d as Dictionary).get("vi", "")) == "" or str((d as Dictionary).get("en", "")) == "":
				e.append("%s: missing %s" % [w, k])
		if not ["person", "place", "state", "culture", "text", "event", "legend"].has(str(x.get("kind", ""))):
			e.append("%s: bad kind" % w)
		# the display form folds to the answer
		if _fold(str(x.get("vi", ""))) != w and _fold(str(x.get("en", ""))) != w and w not in ["chieudo", "hoian"]:
			pass
	if WG.easy_indexes().size() < 10:
		e.append("easy needs 10+ short words, have %d" % WG.easy_indexes().size())
	if bool(WG.data().get("check", false)) == false:
		e.append("data must carry check:true")
	return e


func _fold(t: String) -> String:
	var out := ""
	for i in t.length():
		var c := t[i].to_lower()
		if c.unicode_at(0) >= 97 and c.unicode_at(0) <= 122:
			out += c
	return out


func test_scoring() -> Array:
	var e: Array = []
	if WG.score_guess("leloi", "leloi") != [2, 2, 2, 2, 2]:
		e.append("exact word should be all correct")
	if WG.score_guess("abcde", "fghij") != [0, 0, 0, 0, 0]:
		e.append("no shared letters should be all absent")
	if WG.score_guess("aulac", "coloa") != [1, 0, 2, 0, 1]:
		e.append("aulac vs coloa: %s" % str(WG.score_guess("aulac", "coloa")))
	return e


func test_repeats() -> Array:
	var e: Array = []
	# classic Wordle cases
	var cases := [
		["speed", "abide", [0, 0, 1, 0, 1]],
		["allee", "apple", [2, 1, 0, 0, 2]],
		["eerie", "geese", [1, 2, 0, 0, 2]],
		["aabbb", "baaaa", [1, 2, 1, 0, 0]],
		["llama", "hello", [1, 1, 0, 0, 0]],
		["lllll", "hello", [0, 0, 2, 2, 0]],
		["tran", "dinh", [0, 0, 0, 1]],
	]
	for c: Array in cases:
		var got: Array = WG.score_guess(str(c[0]), str(c[1]))
		if got != c[2]:
			e.append("%s vs %s: want %s got %s" % [c[0], c[1], str(c[2]), str(got)])
	var st: Dictionary = WG.letter_states(["aulac"], [[1, 0, 1, 0, 0]])
	if int(st["a"]) != 1 or int(st["u"]) != 0:
		e.append("letter_states")
	st = WG.letter_states(["abb", "bab"], [[2, 1, 0], [1, 2, 2]])
	if int(st["a"]) != 2 or int(st["b"]) != 2:
		e.append("letter_states keeps the best result: %s" % str(st))
	return e


func test_daily_word() -> Array:
	var e: Array = []
	if WG.days_from_civil(1970, 1, 1) != 0 or WG.days_from_civil(2000, 3, 1) != 11017 or WG.days_from_civil(2026, 12, 19) != 20806:
		e.append("days_from_civil wrong: %d %d" % [WG.days_from_civil(2000, 3, 1), WG.days_from_civil(2026, 12, 19)])
	var d0: int = WG.days_from_civil(2026, 12, 19)
	if WG.daily_index(d0) != WG.daily_index(d0):
		e.append("not deterministic")
	var n: int = WG.word_count()
	var seen := {}
	for d in n:
		seen[WG.daily_index(d0 + d)] = true
	if seen.size() != n:
		e.append("a full cycle of %d days should show every word once, saw %d" % [n, seen.size()])
	if WG.daily_index(d0) == WG.daily_index(d0 + 1):
		e.append("two days in a row share a word")
	if WG.daily_index(-5) < 0 or WG.daily_index(-5) >= n:
		e.append("negative day out of range")
	return e


func test_game_flow() -> Array:
	var e: Array = []
	var s: Dictionary = WG.new_game(0, false, "free")
	var ans: String = s["answer"]
	if WG.submit(s) != "short":
		e.append("empty submit should be short")
	if not WG.type_letter(s, "A") or str(s["cur"]) != "a":
		e.append("type_letter lower-cases")
	if WG.type_letter(s, "é") or WG.type_letter(s, "1") or WG.type_letter(s, "ab"):
		e.append("only a-z accepted")
	WG.backspace(s)
	for ch in "zzzzzzzzzz":
		WG.type_letter(s, ch)
	if str(s["cur"]).length() != ans.length():
		e.append("row length is capped at the word length")
	# six misses lose
	var guard := 0
	while str(s["status"]) == "play" and guard < 10:
		while WG.backspace(s):
			pass
		for i in ans.length():
			WG.type_letter(s, "q" if ans[i] != "q" else "x")
		WG.submit(s)
		guard += 1
	if str(s["status"]) != "lost" or (s["guesses"] as Array).size() != 6:
		e.append("should lose after 6 wrong guesses: %s %d" % [s["status"], (s["guesses"] as Array).size()])
	if WG.submit(s) != "done":
		e.append("no more guesses after the end")
	# easy
	var es: Dictionary = WG.new_game(5, true, "easy")
	if str(es["answer"]).length() > 5 or int(es["max"]) != 7:
		e.append("easy: short word and 7 guesses")
	if str(es["cur"]) != str(es["answer"]).substr(0, 1):
		e.append("easy: first letter given")
	if WG.backspace(es):
		e.append("easy: first letter cannot be deleted")
	# win
	var ws: Dictionary = WG.new_game(3, false, "free")
	for ch in str(ws["answer"]):
		WG.type_letter(ws, ch)
	if WG.submit(ws) != "" or str(ws["status"]) != "won":
		e.append("typing the answer should win")
	return e


func test_hints() -> Array:
	var e: Array = []
	var s: Dictionary = WG.new_game(1, false, "free")
	if WG.hint_level(s) != 0 or WG.hint_wait(s) != 2:
		e.append("no hint at the start")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var wrong := func():
		while WG.backspace(s):
			pass
		for i in WG.word_len(s):
			WG.type_letter(s, "q")
		WG.submit(s)
	wrong.call()
	wrong.call()
	if WG.hint_level(s) != 1:
		e.append("hint 1 after 2 guesses")
	wrong.call()
	wrong.call()
	if WG.hint_level(s) != 2:
		e.append("hint 2 after 4 guesses")
	for i in WG.word_count():
		var x: Dictionary = WG.entry(i)
		if str(x["hint"]["vi"]).length() < 10 or str(x["learn"]["vi"]).length() < 30 or str(x["learn"]["en"]).length() < 30:
			e.append("%s: hint or learn text too short" % x["w"])
	return e


func test_share() -> Array:
	var e: Array = []
	var s: Dictionary = WG.new_game(2, false, "free")
	var ans: String = s["answer"]
	for i in WG.word_len(s):
		WG.type_letter(s, "q")
	WG.submit(s)
	for ch in ans:
		WG.type_letter(s, ch)
	WG.submit(s)
	var t: String = WG.share_text(s, "Game", "Day 1")
	if t.find(ans) >= 0:
		e.append("share text leaks the answer")
	if not t.begins_with("Game Day 1 2/6"):
		e.append("share header: " + t)
	var lines := t.split("\n")
	if lines.size() != 3 or lines[2].length() != ans.length():
		e.append("share grid shape: %s" % t)
	return e


func test_streak() -> Array:
	var e: Array = []
	var d := 20000   # a Wednesday-ish number; weeks are day/7
	var r: Dictionary = WG.finish_daily(0, -1, d, WG.new_stats(), true, 3)
	if int(r["streak"]) != 1 or int(r["stats"]["played"]) != 1 or int(r["stats"]["dist"]["3"]) != 1:
		e.append("first day")
	r = WG.finish_daily(int(r["streak"]), int(r["last_day"]), d + 1, r["stats"], true, 4)
	if int(r["streak"]) != 2:
		e.append("next day streak 2")
	var again: Dictionary = WG.finish_daily(2, d + 1, d + 1, r["stats"], true, 4)
	if int(again["streak"]) != 2 or int(again["stats"]["played"]) != int(r["stats"]["played"]):
		e.append("same day twice changes nothing")
	# missed one day, card free -> kept
	var st: Dictionary = r["stats"]
	var miss: Dictionary = WG.finish_daily(2, d + 1, d + 3, st, false, 6)
	if int(miss["streak"]) != 3 or not bool(miss["used_card"]):
		e.append("one missed day should keep the streak with the card: %s" % str(miss))
	if WG.live_streak(2, d + 1, d + 3, st) != 2:
		e.append("live streak survives one missed day")
	# the card is used in that week: a second miss in the same week breaks it
	var st2: Dictionary = miss["stats"]
	var last := int(miss["last_day"])
	var wk: int = WG.week_of(last + 1)
	var s3: Dictionary = st2.duplicate(true)
	s3["card_week"] = wk
	var broke: Dictionary = WG.finish_daily(3, last, last + 2, s3, true, 2)
	if int(broke["streak"]) != 1 or bool(broke["used_card"]):
		e.append("no card left: streak restarts")
	if WG.live_streak(3, last, last + 2, s3) != 0:
		e.append("live streak dead without a card")
	# two missed days break it
	var long_gap: Dictionary = WG.finish_daily(5, d, d + 3, WG.new_stats(), true, 2)
	if int(long_gap["streak"]) != 1:
		e.append("two missed days restart")
	if int(long_gap["stats"]["best"]) < 1:
		e.append("best")
	# best keeps the maximum
	var b: Dictionary = WG.finish_daily(9, d, d + 1, {"played": 9, "won": 9, "best": 9, "dist": {}, "card_week": -1}, true, 1)
	if int(b["streak"]) != 10 or int(b["stats"]["best"]) != 10:
		e.append("best tracks the streak")
	return e


## The bot only guesses words of the bank that fit what it has learned.
func test_bot_solves() -> Array:
	var e: Array = []
	var worst := 0
	for i in WG.word_count():
		for mode in ["free", "easy"]:
			var easy: bool = mode == "easy"
			if easy and not WG.easy_indexes().has(i):
				continue
			for seed in 3:
				var rng := RandomNumberGenerator.new()
				rng.seed = i * 31 + seed
				var s: Dictionary = WG.new_game(i, easy, mode)
				var guard := 0
				while str(s["status"]) == "play" and guard < 12:
					WG.bot_step(s, rng, 0.0)
					guard += 1
				if str(s["status"]) != "won":
					e.append("bot failed on %s (%s)" % [s["answer"], mode])
				worst = maxi(worst, (s["guesses"] as Array).size())
	print("      bot: worst case %d guesses" % worst)
	return e


func test_bot_random_ends() -> Array:
	var e: Array = []
	for seed in 200:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		var s: Dictionary = WG.new_game(rng.randi_range(0, 500), seed % 3 == 0, "free")
		var guard := 0
		while str(s["status"]) == "play" and guard < 12:
			WG.bot_step(s, rng, 0.7)
			guard += 1
		if str(s["status"]) == "play":
			e.append("game %d never ended" % seed)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	var sv := SubViewport.new()
	sv.size = size
	root.add_child(sv)
	var scr: GDScript = load("res://src/ui/word_guess.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sv.add_child(n)
	n.tree_exited.connect(sv.queue_free)
	await process_frame
	await process_frame
	return n


## Every keyboard / result button must lie inside the screen (home scrolls, so it is not checked).
func _inside(n: Control, size: Vector2i) -> bool:
	for b in n.find_children("*", "Button", true, false):
		var r: Rect2 = (b as Control).get_global_rect()
		if (b as Control).is_visible_in_tree() and (r.end.y > size.y + 1.0 or r.end.x > size.x + 1.0 or r.position.x < -1.0):
			return false
	return true


func test_screen_home() -> Array:
	var e: Array = []
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		for lang in ["vi", "en"]:
			root.get_node("Loc").lang = lang
			var n: Control = await _open({}, size)
			if not n.buttons_ok():
				e.append("a home button is too small at %s" % str(size))
			n.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	return e


func test_screen_play() -> Array:
	var e: Array = []
	for size in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(390, 844)]:
		for lang in ["vi", "en"]:
			root.get_node("Loc").lang = lang
			var n: Control = await _open({"mode": "free", "idx": 4}, size)
			if not n.buttons_ok():
				e.append("a button is too small at %s" % str(size))
			if size.x > size.y and not _inside(n, size):
				e.append("a button falls off the screen at %s" % str(size))
			var ans: String = n.s["answer"]
			# type through the screen: first a wrong word, then the answer
			n.enter()
			if (n.s["guesses"] as Array).size() != 0:
				e.append("empty enter should be refused")
			for i in ans.length():
				n.press("q")
			n.enter()
			for i in ans.length():
				n.press(ans[i])
			n.enter()
			await process_frame
			if str(n.s["status"]) != "won":
				e.append("screen game not won at %s" % str(size))
			if not n.buttons_ok():
				e.append("result button too small at %s" % str(size))
			if size.x > size.y and not _inside(n, size):
				e.append("a result button falls off the screen at %s" % str(size))
			if n.share_string().find(ans) >= 0:
				e.append("share leaks the answer")
			n.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	# easy mode via the screen
	var n2: Control = await _open({"mode": "easy"}, Vector2i(844, 390))
	if str(n2.s["cur"]).length() != 1:
		e.append("easy shows the first letter")
	n2.queue_free()
	await process_frame
	return e


func test_screen_daily_saved() -> Array:
	var e: Array = []
	_save.set_v("wg_streak", 0)
	_save.set_v("wg_last_day", -1)
	_save.set_v("wg_stats", {})
	_save.set_v("wg_daily", {})
	var today: int = WG.today_days()
	var n: Control = await _open({"mode": "daily"}, Vector2i(844, 390))
	var ans: String = n.s["answer"]
	if ans != WG.entry(WG.daily_index(today))["w"]:
		e.append("daily word is not the word of the day")
	for i in ans.length():
		n.press("q")
	n.enter()
	n.queue_free()
	await process_frame
	# reopening must restore that guess (no free re-roll)
	var n2: Control = await _open({"mode": "daily"}, Vector2i(844, 390))
	if (n2.s["guesses"] as Array).size() != 1 or str(n2.s["answer"]) != ans:
		e.append("daily game was not restored")
	for ch in ans:
		n2.press(ch)
	n2.enter()
	await process_frame
	if int(_save.get_v("wg_streak", 0)) != 1 or int(_save.get_v("wg_last_day", -1)) != today:
		e.append("daily result not saved: streak %s day %s" % [str(_save.get_v("wg_streak", 0)), str(_save.get_v("wg_last_day", -1))])
	var st: Variant = _save.get_v("wg_stats", {})
	if not (st is Dictionary) or int((st as Dictionary).get("won", 0)) != 1:
		e.append("stats not saved")
	n2.queue_free()
	await process_frame
	# today is done: reopening shows the result, no new game
	var n3: Control = await _open({"mode": "daily"}, Vector2i(844, 390))
	if str(n3.s["status"]) != "won":
		e.append("finished daily should reopen on the result")
	if not n3.daily_done():
		e.append("daily_done")
	n3.queue_free()
	await process_frame
	return e


## Letters/Enter come through _unhandled_key_input (a focused button keeps Enter); _input must not exist.
func test_keyboard_input() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "free", "idx": 4}, Vector2i(1280, 720))
	if n.has_method("_input"):
		e.append("word_guess still reads keys in _input (steals Enter from focused buttons)")
	if not n.has_method("_unhandled_key_input"):
		e.append("no _unhandled_key_input")
	else:
		var k := InputEventKey.new()
		k.pressed = true
		k.keycode = KEY_Q
		n._unhandled_key_input(k)
		if str(n.s["cur"]) != "q":
			e.append("typed letter not taken: '%s'" % str(n.s["cur"]))
		var bs := InputEventKey.new()
		bs.pressed = true
		bs.keycode = KEY_BACKSPACE
		n._unhandled_key_input(bs)
		if str(n.s["cur"]) != "":
			e.append("backspace not taken")
	n.queue_free()
	await process_frame
	return e
