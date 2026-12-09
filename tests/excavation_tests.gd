extends SceneTree
## Headless tests for "Khai quat" (src/core/excavation_logic.gd, src/data/excavation.json, src/ui/excavation.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/excavation_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).
## Every level is solved here by a deduction bot that uses only the clues (zero guesses, nothing broken, 3 stars),
## which is the proof that each level is winnable. The "autoplay" test prints the numbers asked for in the brief:
## (a) a competent bot wins level 1, (b) a do-nothing player gets 0, (c) difficulty rises over the levels.

var KQ: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	KQ = load("res://src/core/excavation_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_excavation_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_ui_keys, test_clues_and_cascade, test_tools_and_costs, test_marks_sieve_finish,
		test_scoring, test_story_order, test_deterministic, test_solver_all_levels, test_solver_with_clues_only,
		test_deduce_sound, test_autoplay, test_screen_play, test_screen_home,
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


## A small test level. rows use letters a.. for finds; fr lists which finds (by letter index) are fragile.
func _lv(rows: Array, fr: Array = [], start: Array = [], time: int = 50, sieve: int = 2, layers: int = 1) -> Dictionary:
	var n := 0
	for r in rows:
		for ch in str(r):
			if ch != ".":
				n += 1
	var finds: Array = []
	for k in n:
		var y := 0
		for yy in rows.size():
			if str(rows[yy]).contains(char(97 + k)):
				y = yy
		finds.append({"id": "t_%d" % k, "name": {"vi": "x", "en": "x"}, "fragile": fr.has(k), "layer": 1 + y * layers / rows.size()})
	return {"id": "t", "rows": rows, "finds": finds, "layers": layers, "time": time, "start": start, "sieve": sieve, "stars": [10, 20, 30]}


func test_counts() -> Array:
	var e: Array = []
	if KQ.level_count() != 8:
		e.append("need 8 levels, have %d" % KQ.level_count())
	return e


func test_data_valid() -> Array:
	var e: Array = []
	var ids := {}
	var fids := {}
	var prev_area := 0
	var first_area := 0
	for i in KQ.level_count():
		var lv: Dictionary = KQ.level(i)
		var lid := str(lv["id"])
		if ids.has(lid):
			e.append("duplicate level id %s" % lid)
		ids[lid] = true
		for p in KQ.validate(lv):
			e.append("%s: %s" % [lid, p])
		for k in ["name", "period", "hint", "concept", "story"]:
			var d: Dictionary = lv.get(k, {})
			if str(d.get("vi", "")) == "" or str(d.get("en", "")) == "":
				e.append("%s: empty %s" % [lid, k])
		if (lv.get("sources", []) as Array).size() < 2:
			e.append("%s: needs at least two sources" % lid)
		if not ["true", "disputed", "illus"].has(str(lv.get("label", ""))):
			e.append("%s: bad label" % lid)
		for f in lv["finds"]:
			if fids.has(str(f["id"])):
				e.append("duplicate find id %s" % f["id"])
			fids[str(f["id"])] = true
			for k in ["name", "date", "story"]:
				if str(f[k].get("vi", "")) == "" or str(f[k].get("en", "")) == "":
					e.append("%s: empty %s of %s" % [lid, k, f["id"]])
			if not ["true", "disputed", "illus"].has(str(f.get("label", ""))):
				e.append("%s: bad find label" % f["id"])
		var area: int = (lv["rows"] as Array).size() * str(lv["rows"][0]).length()
		if i == 0:
			first_area = area
		prev_area = area
	if prev_area <= first_area:
		e.append("the last grid must be larger than the first")
	if not ids.has("nui_do") or not ids.has("bach_dang") or not ids.has("hoi_an"):
		e.append("expected site ids missing")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/excavation.json"))
	for k in d:
		if not str(k).begins_with("kq_"):
			e.append("key without kq_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/excavation.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(kq_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for code in ["done", "cell", "type", "opened", "marked", "time", "nosieve", "sieved"]:
		if not d.has("kq_err_" + code):
			e.append("no text for refusal %s" % code)
	for t in KQ.TYPES:
		if not d.has("kq_tool_" + t):
			e.append("no tool text %s" % t)
	for r in ["found", "broken", "empty", "marked", "unmarked", "sieve_find", "sieve_clear"]:
		if not d.has("kq_ok_" + r):
			e.append("no result text %s" % r)
	return e


func test_clues_and_cascade() -> Array:
	var e: Array = []
	var s: Dictionary = KQ.new_from(_lv(["a....", ".....", "....b", ".....", "....."], [], [[0, 4]]))
	if KQ.clue(s, KQ.idx(s, 1, 1)) != 1:
		e.append("clue next to a find must be 1")
	if KQ.clue(s, KQ.idx(s, 3, 3)) != 1:
		e.append("clue at (3,3) must be 1")
	if KQ.clue(s, KQ.idx(s, 2, 2)) != 0:
		e.append("clue at (2,2) must be 0")
	# the start square cleared a zero-clue area for free
	if int(s["state"][KQ.idx(s, 0, 4)]) != KQ.OPEN or int(s["state"][KQ.idx(s, 2, 2)]) != KQ.OPEN:
		e.append("start trench did not cascade")
	if int(s["state"][KQ.idx(s, 0, 0)]) != KQ.COVERED:
		e.append("find square must stay covered after a cascade")
	if int(s["time"]) != 50 or int(s["spent"]) != 0:
		e.append("start trench must be free")
	var f: Dictionary = KQ.new_from(_lv(["a.b", "...", "..."], [0, 1]))
	if KQ.fclue(f, 4) != 2 or KQ.clue(f, 4) != 2:
		e.append("fragile clue count")
	return e


func test_tools_and_costs() -> Array:
	var e: Array = []
	# fragile find 'a' (index 0) at (0,0); sturdy find 'b' at (4,2)
	var lv := _lv(["a....", ".....", "....b"], [0])
	var s: Dictionary = KQ.new_from(lv)
	var r: Dictionary = KQ.do_action(s, "trowel", 0)
	if r["res"] != "broken" or int(s["state"][0]) != KQ.BROKEN or int(s["broken"]) != 1:
		e.append("trowel on a fragile find must break it: %s" % str(r))
	if int(s["time"]) != 49:
		e.append("trowel costs 1")
	var s2: Dictionary = KQ.new_from(lv)
	var r2: Dictionary = KQ.do_action(s2, "brush", 0)
	if r2["res"] != "found" or int(s2["state"][0]) != KQ.FOUND or int(s2["rec"]) != 1 or int(s2["time"]) != 48:
		e.append("brush must recover a fragile find for 2: %s time %d" % [str(r2), int(s2["time"])])
	var s3: Dictionary = KQ.new_from(lv)
	var r3: Dictionary = KQ.do_action(s3, "trowel", KQ.idx(s3, 4, 2))
	if r3["res"] != "found":
		e.append("trowel on a sturdy find recovers it")
	if KQ.can_do(s3, "trowel", KQ.idx(s3, 4, 2)) != "opened":
		e.append("a dug square cannot be dug again")
	var s4: Dictionary = KQ.new_from(_lv(["a...", "...."], [], [], 1))
	if KQ.can_do(s4, "brush", 5) != "time":
		e.append("brush needs 2 time")
	if KQ.can_do(s4, "trowel", 5) != "":
		e.append("trowel needs only 1")
	KQ.do_action(s4, "trowel", 5)
	if not bool(s4["finished"]):
		e.append("dig ends when time is used up")
	if KQ.can_do(s4, "trowel", 6) != "done":
		e.append("no action after the end")
	if KQ.can_do(s, "spade", 3) != "type":
		e.append("unknown tool")
	if KQ.can_do(s, "trowel", 999) != "cell":
		e.append("cell range")
	var s5: Dictionary = KQ.new_from(_lv(["a.b"], [], [], 50))
	KQ.do_action(s5, "trowel", 0)
	KQ.do_action(s5, "trowel", 2)
	if not bool(s5["finished"]) or int(s5["rec"]) != 2:
		e.append("dig ends when every find is out")
	return e


func test_marks_sieve_finish() -> Array:
	var e: Array = []
	var s: Dictionary = KQ.new_from(_lv(["a....", ".....", "....b"], [0], [], 50, 1))
	if KQ.do_action(s, "mark", 3)["res"] != "marked" or int(s["time"]) != 50:
		e.append("mark is free")
	if KQ.can_do(s, "trowel", 3) != "marked":
		e.append("a flagged square must not be dug")
	if KQ.do_action(s, "mark", 3)["res"] != "unmarked":
		e.append("second mark removes the flag")
	if KQ.can_do(s, "trowel", 3) != "":
		e.append("unflagged square can be dug")
	var r: Dictionary = KQ.do_action(s, "sieve", 0)
	if r["res"] != "sieve_find" or int(s["state"][0]) != KQ.COVERED or int(s["time"]) != 49:
		e.append("sieve shows the find but keeps the square covered, cost 1")
	if int(s["sieve_left"]) != 0 or KQ.can_do(s, "sieve", 1) != "nosieve":
		e.append("sieve uses are limited")
	var a: Dictionary = KQ.new_from(_lv(["a....", ".....", "....b"], [0], [], 50, 1), true)
	if int(a["time"]) != 75 or int(a["sieve_left"]) != 2:
		e.append("assist gives +50% time and +1 sieve")
	var f: Dictionary = KQ.new_from(_lv(["a...."]))
	KQ.finish(f)
	if KQ.can_do(f, "trowel", 1) != "done":
		e.append("finish ends the dig")
	return e


func test_scoring() -> Array:
	var e: Array = []
	var s: Dictionary = KQ.new_from(_lv(["a.b", "..."], [0], [], 20))
	if KQ.score(s) != 0 or KQ.stars(s) != 0:
		e.append("idle score is 0")
	KQ.do_action(s, "brush", 0)
	if KQ.score(s) != 10:
		e.append("one find = 10, got %d" % KQ.score(s))
	KQ.do_action(s, "trowel", 2)
	var want: int = 20 + int(KQ.PTS_COMPLETE) + int(s["time"])
	if KQ.score(s) != want:
		e.append("complete bonus: want %d got %d" % [want, KQ.score(s)])
	var b: Dictionary = KQ.new_from(_lv(["a.b", "..."], [0, 1], [], 20))
	KQ.do_action(b, "trowel", 0)
	if KQ.score(b) != 0:
		e.append("a broken find alone never goes below 0")
	KQ.do_action(b, "brush", 2)
	if KQ.score(b) != 5:
		e.append("10 - 5 = 5, got %d" % KQ.score(b))
	if KQ.max_score(s) < KQ.score(s):
		e.append("max_score is an upper bound")
	return e


func test_story_order() -> Array:
	var e: Array = []
	var lv := _lv(["a..", "...", "..b", "..."], [], [], 50, 1, 2)
	var s: Dictionary = KQ.new_from(lv)
	if KQ.layer_of(s, 0) != 1 or KQ.layer_of(s, 11) != 2:
		e.append("layer bands: %d %d" % [KQ.layer_of(s, 0), KQ.layer_of(s, 11)])
	var st: Array = KQ.story(s)
	if st.size() != 2 or int(st[0]["layer"]) != 2 or str(st[0]["status"]) != "missing":
		e.append("story lists deepest first, missing finds as gaps: %s" % str(st))
	KQ.do_action(s, "brush", 0)
	KQ.do_action(s, "trowel", 8)
	var st2: Array = KQ.story(s)
	if str(st2[0]["status"]) != "found":
		e.append("found status")
	return e


func test_deterministic() -> Array:
	var e: Array = []
	for i in KQ.level_count():
		var a: Dictionary = KQ.solve(KQ.new_game(i))
		var b: Dictionary = KQ.solve(KQ.new_game(i))
		if str(a) != str(b):
			e.append("solver not deterministic on level %d" % i)
	return e


func test_solver_all_levels() -> Array:
	var e: Array = []
	for i in KQ.level_count():
		var r: Dictionary = KQ.solve(KQ.new_game(i), false)
		print("  level %d %-12s guesses=%d broken=%d rec=%d spent=%d time_left=%d score=%d stars=%d" % [i + 1, str(KQ.level(i)["id"]), int(r["guesses"]), int(r["broken"]), int(r["rec"]), int(r["spent"]), int(r["time_left"]), int(r["score"]), int(r["stars"])])
		if not r["ok"]:
			e.append("level %d is not solved by the clue-only bot" % (i + 1))
		if int(r["guesses"]) != 0:
			e.append("level %d needs %d guesses" % [i + 1, int(r["guesses"])])
		if int(r["broken"]) != 0:
			e.append("level %d: the bot broke %d finds" % [i + 1, int(r["broken"])])
		if int(r["stars"]) != 3:
			e.append("level %d: 3 stars not reached by the bot (score %d)" % [i + 1, int(r["score"])])
	return e


## A level where the clues alone cannot decide (needs a guess) must be reported as such, and the sieve helps.
func test_solver_with_clues_only() -> Array:
	var e: Array = []
	# two finds in a 1x4 strip with a single clue: not decidable
	var lv := _lv(["..a.", "...."], [], [[0, 0]], 40, 3)
	var s: Dictionary = KQ.new_from(lv)
	var d: Dictionary = KQ.deduce(s)
	if (d["find"] as Array).size() > 0 and (d["safe"] as Array).is_empty() and int(d["guess"]) < 0:
		e.append("deduce must return something")
	# a hand-made ambiguous board: find in one of two symmetric squares
	var amb := _lv(["a.", ".."], [], [], 40, 3)
	var s2: Dictionary = KQ.new_from(amb)
	KQ.do_action(s2, "trowel", 3)   # opens (1,1): clue 1, three covered neighbours
	var d2: Dictionary = KQ.deduce(s2)
	if not (d2["find"] as Array).is_empty() or not (d2["safe"] as Array).is_empty():
		e.append("a single clue over 3 squares proves nothing")
	var r0: Dictionary = KQ.solve(s2, false)
	if int(r0["guesses"]) < 1 and not bool(s2["finished"]):
		e.append("an undecidable position must count a guess, got %s" % str(r0))
	var r1: Dictionary = KQ.solve(s2, true)
	if int(r1["sieves"]) < 1:
		e.append("with the sieve the bot sieves instead of guessing: %s" % str(r1))
	return e


## The deduction must never contradict the truth: on random boards every "find" is a find and every "safe" is empty.
func test_deduce_sound() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 424242
	var checked := 0
	for trial in 120:
		var w := 4 + rng.randi() % 4
		var h := 4 + rng.randi() % 3
		var rows: Array = []
		for y in h:
			var r := ""
			for x in w:
				r += "."
			rows.append(r)
		var n := 2 + rng.randi() % 4
		var placed := 0
		var guard := 0
		while placed < n and guard < 200:
			guard += 1
			var x := rng.randi() % w
			var y := rng.randi() % h
			if str(rows[y]).substr(x, 1) == ".":
				var rr: String = rows[y]
				rows[y] = rr.substr(0, x) + char(97 + placed) + rr.substr(x + 1)
				placed += 1
		var s: Dictionary = KQ.new_from(_lv(rows, [], [], 200, 0))
		# dig a few random empty squares then check the deductions
		for k in 4:
			var c := rng.randi() % (w * h)
			if KQ.can_do(s, "brush", c) == "":
				KQ.do_action(s, "brush", c)
		var d: Dictionary = KQ.deduce(s)
		for c in d["find"]:
			checked += 1
			if int(s["find_at"][c]) < 0:
				e.append("trial %d: deduced a find on an empty square %d" % [trial, c])
		for c in d["safe"]:
			checked += 1
			if int(s["find_at"][c]) >= 0:
				e.append("trial %d: deduced safe on a find square %d" % [trial, c])
	if checked < 30:
		e.append("too few deductions checked (%d)" % checked)
	return e


## The numbers for the brief: bot wins level 1, idle loses, difficulty rises.
func test_autoplay() -> Array:
	var e: Array = []
	var prev_ratio := 99.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var rand_scores: Array = []
	var ratios: Array = []
	for i in KQ.level_count():
		var s0: Dictionary = KQ.new_game(i)
		var bot: Dictionary = KQ.solve(s0)
		# (b) idle
		var idle: Dictionary = KQ.new_game(i)
		KQ.finish(idle)
		if KQ.score(idle) != 0 or KQ.stars(idle) != 0:
			e.append("level %d: idle player must score 0" % (i + 1))
		# a player who only flags squares also gets 0
		var flagger: Dictionary = KQ.new_game(i)
		for c in (flagger["state"] as PackedInt32Array).size():
			if KQ.can_do(flagger, "mark", c) == "":
				KQ.do_action(flagger, "mark", c)
		KQ.finish(flagger)
		if KQ.score(flagger) != 0:
			e.append("level %d: flagging alone must score 0" % (i + 1))
		# careless player: trowel in random order until the time is out (breaks fragile finds)
		var tot := 0
		var brk := 0
		for t in 20:
			var p: Dictionary = KQ.new_game(i)
			var cells: Array = range((p["state"] as PackedInt32Array).size())
			for j in range(cells.size() - 1, 0, -1):
				var k := rng.randi() % (j + 1)
				var tmp: Variant = cells[j]
				cells[j] = cells[k]
				cells[k] = tmp
			for c in cells:
				if bool(p["finished"]):
					break
				if KQ.can_do(p, "trowel", c) == "":
					KQ.do_action(p, "trowel", c)
			tot += KQ.score(p)
			brk += int(p["broken"])
		var avg := float(tot) / 20.0
		rand_scores.append(avg)
		var ratio := float(KQ.level(i)["time"]) / float(maxi(1, int(bot["spent"])))
		ratios.append(ratio)
		var lv: Dictionary = KQ.level(i)
		print("  level %d: bot score %d (%d stars) | idle 0 | random-trowel avg %.1f, broken avg %.1f | grid %dx%d finds %d fragile %d time %d bot-spent %d ratio %.2f" % [
			i + 1, int(bot["score"]), int(bot["stars"]), avg, float(brk) / 20.0, str(lv["rows"][0]).length(), (lv["rows"] as Array).size(),
			(lv["finds"] as Array).size(), _count_fragile(lv), int(lv["time"]), int(bot["spent"]), ratio])
		if float(bot["score"]) <= avg:
			e.append("level %d: the bot must beat a random player" % (i + 1))
		if ratio > prev_ratio + 0.0001:
			e.append("level %d: time slack must not grow (%.2f after %.2f)" % [i + 1, ratio, prev_ratio])
		prev_ratio = ratio
	if int(KQ.solve(KQ.new_game(0))["stars"]) != 3:
		e.append("(a) the bot must 3-star level 1")
	if float(ratios[ratios.size() - 1]) >= float(ratios[0]):
		e.append("(c) the last level must be tighter than the first")
	return e


func _count_fragile(lv: Dictionary) -> int:
	var n := 0
	for f in lv["finds"]:
		if bool(f["fragile"]):
			n += 1
	return n


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/excavation.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_play() -> Array:
	var e: Array = []
	_save.set_v("kq_seen_help", true)
	_save.set_v("kq_stars", {})
	_save.set_v("kq_notebook", {})
	var n: Control = await _open({"level": 0})
	if n.s.is_empty():
		e.append("level did not start")
		return e
	await process_frame
	var bd: Control = n._board
	if bd == null or bd.size.x < 150 or bd.size.y < 150:
		e.append("board has no room: %s" % str(bd.size if bd else Vector2.ZERO))
	# refused action: dig an open square
	var opened := -1
	for c in (n.s["state"] as PackedInt32Array).size():
		if int(n.s["state"][c]) == KQ.OPEN:
			opened = c
			break
	n.select_tool("trowel")
	if n.act(opened) != "opened":
		e.append("digging an open square must be refused")
	n.select_tool("mark")
	n.cycle_tool(1)
	if n.tool != "trowel":
		e.append("cycle_tool wraps around")
	# play the bot through the UI
	var guard := 0
	while not bool(n.s["finished"]) and guard < 400:
		guard += 1
		var d: Dictionary = KQ.deduce(n.s)
		if not (d["find"] as Array).is_empty():
			var c: int = d["find"][0]
			n.select_tool("trowel" if KQ._proven_sturdy(n.s, c) else "brush")
			n.act(c)
		elif not (d["safe"] as Array).is_empty():
			n.select_tool("trowel")
			n.act(d["safe"][0])
		else:
			break
	await process_frame
	var best: Variant = _save.get_v("kq_stars", {})
	if not (best is Dictionary) or int((best as Dictionary).get("nui_do", 0)) != 3:
		e.append("3 stars were not saved: %s" % str(best))
	var nb: Variant = _save.get_v("kq_notebook", {})
	if not (nb is Dictionary) or (nb as Dictionary).size() != 5:
		e.append("notebook should list the 5 recovered finds: %s" % str(nb))
	if int(_save.get_v("kq_runs", 0)) != 1:
		e.append("kq_runs not counted")
	if n.tap(1, 1) != "done":
		e.append("no action after the result")
	n.open_level(1)
	await process_frame
	if n.li != 1 or n.s.is_empty():
		e.append("open_level(1)")
	# finishing early with nothing dug scores 0 and 0 stars
	n.finish_ui()
	await process_frame
	if int((_save.get_v("kq_stars", {}) as Dictionary).get("bau_tro", 0)) != 0:
		e.append("an idle finish must not earn stars")
	n.queue_free()
	await process_frame
	return e


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("kq_stars", {})
	var n: Control = await _open({})
	if not n.unlocked(0) or n.unlocked(1):
		e.append("only level 1 is open at the start")
	_save.set_v("kq_stars", {"nui_do": 1})
	if not n.unlocked(1) or n.unlocked(2):
		e.append("clearing a level opens the next one")
	n._show_notebook()
	await process_frame
	n._show_help(func(): pass)
	await process_frame
	_save.set_v("kq_seen_help", false)
	n.open_level(0)
	await process_frame
	if n._board != null:
		e.append("first play shows the help before the board")
	n.queue_free()
	await process_frame
	return e
