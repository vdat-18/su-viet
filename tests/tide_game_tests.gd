extends SceneTree
## Headless tests for "Canh nuoc Bach Dang" (src/core/tide_logic.gd, src/data/tide_game.json, src/ui/tide_game.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/tide_game_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var TG: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	TG = load("res://src/core/tide_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_tide_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_tide_curve, test_rules, test_big_boat, test_leak_and_end, test_idle_loses, test_oracle_wins,
		test_random_bot_easy, test_always_ends, test_determinism, test_score, test_ui_keys, test_screen_home,
		test_screen_play, test_screen_result,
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


## A one-lane level for exact rule tests.
func _custom(waves: Array, low: int = 20) -> Dictionary:
	var s: Dictionary = TG.new_game(0, false, 1)
	s["waves"] = waves
	s["total"] = 0
	for w: Array in waves:
		s["total"] += w.size()
	s["spawned"] = 0
	s["boats"] = []
	s["lanes"] = 1
	s["stakes"] = []
	(s["stakes"] as Array).resize(TG.W)
	(s["stakes"] as Array).fill(0)
	s["low"] = low
	s["P"] = TG.period(low)
	s["mw"] = TG.moving_ticks(low)
	s["hand"] = 10
	s["cap"] = 10
	s["goal"] = 1
	s["limit"] = 5
	TG._spawn_wave(s, 0)
	return s


func _run_ticks(s: Dictionary, n: int) -> Array:
	var all: Array = []
	for i in n:
		all.append_array(TG.step(s))
	return all


func test_data() -> Array:
	var e: Array = []
	if TG.level_count() != 5:
		e.append("need 5 levels, have %d" % TG.level_count())
	var prev_goal := 0
	for i in TG.level_count():
		var lv: Dictionary = TG.levels()[i]
		for k in ["id", "lanes", "low", "goal", "limit", "hand", "refill", "cap", "name", "waves", "facts"]:
			if not lv.has(k):
				e.append("level %d lacks %s" % [i, k])
		if not lv.has("name") or str(lv["name"].get("vi", "")) == "" or str(lv["name"].get("en", "")) == "":
			e.append("level %d name" % i)
		var total := 0
		for w: Array in lv["waves"]:
			total += w.size()
			for code: String in w:
				if not TG.SPEEDS.has(code.substr(0, 1).to_lower()):
					e.append("level %d bad boat code %s" % [i, code])
		if int(lv["goal"]) + int(lv["limit"]) > total + int(lv["limit"]) or int(lv["goal"]) > total:
			e.append("level %d goal %d > boats %d" % [i, int(lv["goal"]), total])
		if int(lv["lanes"]) < 3 or int(lv["lanes"]) > 4:
			e.append("level %d lanes" % i)
		if int(lv["goal"]) < prev_goal:
			e.append("goal should not shrink")
		prev_goal = int(lv["goal"])
		var f: Array = lv["facts"]
		if f.is_empty() or f.size() > 2:
			e.append("level %d needs 1-2 facts" % i)
		for x: Dictionary in f:
			if str(x.get("vi", "")) == "" or str(x.get("en", "")) == "":
				e.append("level %d fact lacks a language" % i)
	var all_text := ""
	for i in TG.level_count():
		for x: Dictionary in TG.facts(i):
			all_text += str(x["vi"]) + str(x["en"])
	for need_s in ["938", "1288", "Ngô Quyền", "Trần Hưng Đạo", "Ô Mã Nhi"]:
		if not all_text.contains(need_s):
			e.append("facts never mention " + need_s)
	return e


func test_tide_curve() -> Array:
	var e: Array = []
	for low in [28, 45, 60]:
		var p: int = TG.period(low)
		var seen_low := false
		var seen_high := false
		var prev: int = TG.level_at(low, 0)
		for pos in p:
			var lv: int = TG.level_at(low, pos)
			if lv < 1 or lv > 10:
				e.append("level out of range %d" % lv)
			if abs(lv - prev) > 2:
				e.append("tide jumps %d -> %d" % [prev, lv])
			prev = lv
			seen_low = seen_low or lv <= TG.PLANT_MAX
			seen_high = seen_high or lv >= TG.SAFE
		if not seen_low or not seen_high:
			e.append("tide never low/high")
		if TG.level_at(low, 0) != 1 or TG.level_at(low, p - 1) != 1:
			e.append("cycle must start and end at level 1")
		if TG.moving_ticks(low) < 30:
			e.append("too little time for boats to move")
	return e


func test_rules() -> Array:
	var e: Array = []
	var s := _custom([["n"]])
	# first tick: low tide, can plant; planting costs a stake and a rest
	if TG.plant(s, 0, 0) != "bank":
		e.append("column 0 is the bank")
	if TG.plant(s, 0, 6) != "boat":
		e.append("cannot plant under a boat")
	var h0 := int(s["hand"])
	if TG.plant(s, 0, 4) != "":
		e.append("planting at low tide refused")
	if int(s["hand"]) != h0 - 1 or TG.stakes_at(s, 0, 4) != 1:
		e.append("plant did not spend a stake / add a stake")
	if TG.plant(s, 0, 3) != "rest":
		e.append("planting again at once must need a rest")
	_run_ticks(s, TG.CD_NORMAL)
	if TG.plant(s, 0, 3) != "":
		e.append("rest should be over")
	# boat (n = 2 cells per cycle) from 6 stops at 4 -> aground on the stake, after the tide falls
	var evs := _run_ticks(s, int(s["P"]))
	if not evs.has("sink"):
		e.append("boat on a stake should sink: events %s" % str(evs))
	if TG.stakes_at(s, 0, 4) != 0:
		e.append("the stake should be used up")
	# no planting when the water is high
	var s2 := _custom([["n"]])
	_run_ticks(s2, int(s2["low"]) + TG.RISE + 5)
	if int(s2["level"]) <= TG.PLANT_MAX:
		e.append("test setup: water should be high")
	if TG.plant(s2, 0, 3) != "tide":
		e.append("no planting at high tide")
	# a boat passes over a stake planted where it does not stop, when it is not on it at the fall
	var s3 := _custom([["n"]])
	TG.plant(s3, 0, 5)
	_run_ticks(s3, int(s3["P"]))
	var b: Dictionary = s3["boats"][0] if not (s3["boats"] as Array).is_empty() else {}
	if b.is_empty() or int(b["col"]) != 4:
		e.append("normal boat should stand at column 4 after one cycle, got %s" % str(b))
	if int(s3["sunk"]) != 0 or TG.stakes_at(s3, 0, 5) != 1:
		e.append("a stake the boat only passed must stay and not sink it")
	# predicted column
	var s4 := _custom([["f"], ["s"]])
	if TG.predicted(s4["boats"][0]) != 3:
		e.append("fast boat from 6 should be predicted at 3")
	return e


func test_big_boat() -> Array:
	var e: Array = []
	var s := _custom([["N"]])
	TG.plant(s, 0, 4)
	var evs := _run_ticks(s, int(s["P"]))
	if evs.has("sink_big") or int(s["sunk"]) != 0:
		e.append("big boat must not sink on one stake")
	var s2 := _custom([["N"]])
	TG.plant(s2, 0, 4)
	_run_ticks(s2, TG.CD_NORMAL)
	TG.plant(s2, 0, 4)
	if TG.stakes_at(s2, 0, 4) != 2:
		e.append("two stakes in one cell")
	_run_ticks(s2, TG.CD_NORMAL)
	if TG.plant(s2, 0, 4) != "full":
		e.append("a third stake must be refused")
	var evs2 := _run_ticks(s2, int(s2["P"]))
	if not evs2.has("sink_big") or int(s2["sunk_big"]) != 1:
		e.append("big boat on 2 stakes should sink")
	return e


func test_leak_and_end() -> Array:
	var e: Array = []
	var s := _custom([["n"]])
	s["goal"] = 1
	s["limit"] = 0
	var evs := _run_ticks(s, int(s["P"]) * 3)
	if not evs.has("leak") or int(s["leaked"]) != 1:
		e.append("an unopposed boat leaks (leaked %d)" % int(s["leaked"]))
	if not bool(s["finished"]) or bool(s["won"]):
		e.append("game should end lost")
	var n := int(s["t"])
	TG.step(s)
	if int(s["t"]) != n:
		e.append("a finished game must not advance")
	if TG.plant(s, 0, 3) != "done":
		e.append("no planting after the end")
	return e


func test_idle_loses() -> Array:
	var e: Array = []
	for i in TG.level_count():
		for easy in [false, true]:
			for sd in [1, 2, 3]:
				var s: Dictionary = TG.play_bot(i, easy, sd, "idle")
				if bool(s["won"]):
					e.append("an idle player won level %d easy=%s" % [i, str(easy)])
	return e


func test_oracle_wins() -> Array:
	var e: Array = []
	var tick_max := 0
	for i in TG.level_count():
		for easy in [false, true]:
			var wins := 0
			var star3 := 0
			var runs := 60
			for sd in runs:
				var s: Dictionary = TG.play_bot(i, easy, 1000 + sd, "oracle")
				if bool(s["won"]):
					wins += 1
				if TG.stars(s) == 3:
					star3 += 1
				tick_max = maxi(tick_max, int(s["ticks_played"]))
			print("  level %d easy=%s: informed bot wins %d/%d, 3 stars %d" % [i + 1, str(easy), wins, runs, star3])
			if wins < runs:
				e.append("level %d easy=%s: informed bot won only %d/%d (every level must be winnable)" % [i + 1, str(easy), wins, runs])
	print("  longest game: %d ticks (%d s)" % [tick_max, tick_max / 10])
	if tick_max > 3000:
		e.append("a game lasted over 5 minutes: %d ticks" % tick_max)
	# a slightly careless bot should still win the first levels most of the time, and lose sometimes at the end
	var w1 := 0
	for sd in 60:
		if bool(TG.play_bot(0, false, 50 + sd, "oracle", 0.7)["won"]):
			w1 += 1
	print("  level 1 normal, careless bot (70%%): %d/60" % w1)
	if w1 < 30:
		e.append("level 1 is too hard for a careless player: %d/60" % w1)
	return e


func test_random_bot_easy() -> Array:
	var e: Array = []
	var wins := 0
	for sd in 60:
		if bool(TG.play_bot(0, true, 200 + sd, "random")["won"]):
			wins += 1
	print("  level 1 easy, tapping at random: %d/60" % wins)
	if wins < 24:
		e.append("level 1 easy should be forgiving even for random taps: %d/60" % wins)
	var wins5 := 0
	for sd in 60:
		if bool(TG.play_bot(4, false, 300 + sd, "random")["won"]):
			wins5 += 1
	print("  level 5 normal, tapping at random: %d/60" % wins5)
	if wins5 > 12:
		e.append("level 5 should not be won by random taps: %d/60" % wins5)
	return e


func test_always_ends() -> Array:
	var e: Array = []
	for i in TG.level_count():
		for kind in ["idle", "random", "oracle"]:
			for sd in 15:
				var s: Dictionary = TG.play_bot(i, sd % 2 == 0, sd * 31 + 5, kind)
				if not bool(s["finished"]) or int(s["ticks_played"]) >= 60000:
					e.append("game did not end: level %d %s seed %d" % [i, kind, sd])
	return e


func test_determinism() -> Array:
	var e: Array = []
	var a: Dictionary = TG.play_bot(3, false, 77, "oracle")
	var b: Dictionary = TG.play_bot(3, false, 77, "oracle")
	if TG.score(a) != TG.score(b) or int(a["t"]) != int(b["t"]) or int(a["sunk"]) != int(b["sunk"]):
		e.append("same seed, different game")
	return e


func test_score() -> Array:
	var e: Array = []
	var s: Dictionary = TG.play_bot(0, false, 5, "oracle")
	var expect: int = int(s["sunk"]) * TG.PTS_LIGHT - int(s["leaked"]) * TG.PTS_LEAK + (int(s["hand"]) * TG.PTS_LEFT if bool(s["won"]) else 0)
	if TG.score(s) != maxi(0, expect):
		e.append("score formula: %d vs %d" % [TG.score(s), expect])
	var fake := {"won": true, "leaked": 0}
	if TG.stars(fake) != 3 or TG.stars({"won": true, "leaked": 1}) != 2 or TG.stars({"won": true, "leaked": 2}) != 1 or TG.stars({"won": false, "leaked": 0}) != 0:
		e.append("stars")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/tide_game.json"))
	for k in d:
		if not str(k).begins_with("tide_"):
			e.append("key without tide_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/tide_game.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(tide_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for code in ["bank", "tide", "rest", "hand", "boat", "full"]:
		if not d.has("tide_err_" + code):
			e.append("missing refusal text " + code)
	for why in ["leaks", "goal", "time"]:
		if not d.has("tide_lose_" + why):
			e.append("missing lose text " + why)
	for z in ["plant", "mid", "flow"]:
		if not d.has("tide_zone_" + z + "_up") or not d.has("tide_zone_" + z + "_down"):
			e.append("missing tide zone text " + z)
	if not d.has("tide_title") or not d.has("tide_btn") or not d.has("tide_desc"):
		e.append("menu strings tide_title / tide_btn / tide_desc")
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/tide_game.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("tide_stars", {})
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		var n: Control = await _open({}, size)
		if n.get("_buttons_ok") != null and not bool(n.call("_buttons_ok")):
			e.append("a home button is smaller than 56 px at %s" % str(size))
		if not n.unlocked(0) or n.unlocked(1):
			e.append("only level 1 should be open at the start")
		n.queue_free()
		await process_frame
	return e


func test_screen_play() -> Array:
	var e: Array = []
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		var n: Control = await _open({"level": 0, "easy": true}, size)
		if n.s.is_empty():
			e.append("level did not start at %s" % str(size))
			n.queue_free()
			continue
		var bd: Control = n._board
		if bd == null or bd.size.x < 300 or bd.size.y < 120:
			e.append("board has no room at %s: %s" % [str(size), str(bd.size if bd else Vector2.ZERO)])
		# tap a cell through the screen
		var hand0 := int(n.s["hand"])
		if n.tap(0, 3) != "":
			e.append("tap refused at low tide")
		if int(n.s["hand"]) != hand0 - 1:
			e.append("tap did not spend a stake")
		# pause freezes the game
		n.toggle_pause()
		var t0 := int(n.s["t"])
		for i in 5:
			n._tick()
		if int(n.s["t"]) != t0:
			e.append("pause must stop the clock")
		if n.tap(1, 3) != "paused":
			e.append("no planting while paused")
		n.toggle_pause()
		for i in 15:
			n._tick()
		if int(n.s["t"]) <= t0:
			e.append("clock did not run after resume")
		# restart
		n.restart()
		if int(n.s["t"]) != 0:
			e.append("restart did not reset the game")
		# play a whole game through the screen with the informed bot
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		var guard := 0
		while not bool(n.s["finished"]) and guard < 6000:
			TG.bot_plant(n.s, rng, 1.0)
			n._tick()
			guard += 1
		await process_frame
		if not bool(n.s["finished"]):
			e.append("screen game did not finish")
		n.queue_free()
		await process_frame
	return e


func test_screen_result() -> Array:
	var e: Array = []
	_save.set_v("tide_stars", {})
	_save.set_v("tide_best", {})
	var n: Control = await _open({"level": 0, "easy": true})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var guard := 0
	while not bool(n.s["finished"]) and guard < 6000:
		TG.bot_plant(n.s, rng, 1.0)
		n._tick()
		guard += 1
	await process_frame
	var st: Variant = _save.get_v("tide_stars", {})
	if not (st is Dictionary) or int((st as Dictionary).get("e_l1", 0)) < 1:
		e.append("stars were not saved: %s" % str(st))
	var bs: Variant = _save.get_v("tide_best", {})
	if not (bs is Dictionary) or int((bs as Dictionary).get("e_l1", 0)) < 100:
		e.append("best score was not saved: %s" % str(bs))
	if not n.unlocked(1):
		e.append("level 2 should open after a win")
	n.queue_free()
	await process_frame
	return e
