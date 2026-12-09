extends SceneTree
## Headless tests for "Tro choi dan gian" (src/core/oan_quan_logic.gd, src/ui/folk_games.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/folk_games_tests.gd --quit-after 3000
## The real save is never touched (scratch save path).

var OQ: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	OQ = load("res://src/core/oan_quan_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_folk_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_start, test_sowing, test_pick_up_and_continue, test_big_square_stops, test_capture, test_capture_chain,
		test_lose_turn, test_capture_quan, test_end_both_quan, test_leftover_to_owner, test_refill_from_score,
		test_borrow, test_stuck_ends, test_events_replay, test_ai_legal, test_hard_speed, test_hard_beats_easy,
		test_autoplay_terminates, test_lessons, test_ui_keys, test_screen_home, test_screen_game,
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


func _cells(p: Dictionary) -> Array:
	var a: Array = []
	a.resize(12)
	a.fill(0)
	for k in p:
		a[int(k)] = int(p[k])
	return a


## Position builder: dan per cell, quan on cells 0 and 6 unless noq.
func _pos(dan: Dictionary, turn: int = 0, quans: Array = [1, 1], pts: Array = [0, 0], qs: Array = [0, 0]) -> Dictionary:
	var q: Array = []
	q.resize(12)
	q.fill(0)
	q[0] = quans[0]
	q[6] = quans[1]
	return OQ.custom(_cells(dan), q, turn, pts, qs)


func _total_stones(s: Dictionary) -> int:
	var t := 0
	for i in 12:
		t += int(s["c"][i]) + 10 * int(s["q"][i])
	return t + int(s["pts"][0]) + int(s["pts"][1]) + 10 * (int(s["qs"][0]) + int(s["qs"][1]))


func test_start() -> Array:
	var e: Array = []
	var s: Dictionary = OQ.new_game()
	var n := 0
	for i in 12:
		n += int(s["c"][i])
	if n != 50:
		e.append("50 dan at start, got %d" % n)
	if int(s["q"][0]) != 1 or int(s["q"][6]) != 1:
		e.append("one quan per big square")
	if OQ.legal_moves(s).size() != 10:
		e.append("10 legal moves at start (5 squares x 2 directions)")
	if OQ.total(s, 0) != 0:
		e.append("score 0 at start")
	return e


func test_sowing() -> Array:
	var e: Array = []
	# 3 stones from cell 2 going +1: cells 3,4,5 get one; cell 6 is a filled big square -> stop. No capture.
	var s := _pos({1: 5, 2: 3, 3: 5, 4: 5, 5: 5, 7: 5, 8: 5, 9: 5, 10: 5, 11: 5})
	var ev: Array = OQ.apply_move(s, 2, 1)
	if ev.is_empty():
		e.append("move rejected")
	elif s["c"][2] != 0 or s["c"][3] != 6:
		e.append("sowing wrong: c2=%d c3=%d" % [s["c"][2], s["c"][3]])
	# direction -1 wraps through the big square 0 then to 11
	var t := _pos({1: 1, 2: 4, 7: 1, 11: 1}, 0)
	OQ.apply_move(t, 2, -1)   # drops on 1,0,11,10
	if t["c"][0] != 1 or t["c"][11] != 2 or t["c"][10] != 1:
		e.append("sowing -1 should wrap into the big square and onto the other side")
	# illegal moves
	var u: Dictionary = OQ.new_game()
	if not OQ.apply_move(u, 7, 1).is_empty():
		e.append("cannot start from the opponent's square")
	if not OQ.apply_move(u, 0, 1).is_empty():
		e.append("cannot start from a big square")
	var z := _pos({2: 1, 8: 1})
	if not OQ.apply_move(z, 1, 1).is_empty():
		e.append("cannot start from an empty square")
	return e


func test_pick_up_and_continue() -> Array:
	var e: Array = []
	# lesson-3 shape: 2 stones from 1 -> cells 2,3; next 4 filled (1) -> picked up -> drop on 5; next 6 big filled -> stop
	var s := _pos({1: 2, 2: 2, 4: 1, 7: 5, 8: 5, 9: 5, 10: 5, 11: 5})
	var ev: Array = OQ.apply_move(s, 1, 1)
	var picks := 0
	for x in ev:
		if x["k"] == "pick":
			picks += 1
	if picks != 2:
		e.append("expected 2 picks, got %d" % picks)
	if s["c"][2] != 3 or s["c"][3] != 1 or s["c"][4] != 0 or s["c"][5] != 1:
		e.append("state after continue wrong: %s" % str(s["c"]))
	if s["turn"] != 1:
		e.append("turn passes")
	return e


func test_big_square_stops() -> Array:
	var e: Array = []
	var s := _pos({4: 1, 7: 3, 11: 3, 1: 1}, 0)
	var ev: Array = OQ.apply_move(s, 5 - 1, 1)   # 1 stone from cell 4 onto 5; next is the filled big square 6
	for x in ev:
		if x["k"] == "cap":
			e.append("no capture when next is a filled big square")
	if s["c"][5] != 1 or s["c"][6] != 0 or s["q"][6] != 1:
		e.append("big square must not be picked up")
	return e


func test_capture() -> Array:
	var e: Array = []
	# 1 stone from cell 1 -> cell 2; next cell 3 empty; cell 4 has 4 -> captured
	var s := _pos({1: 1, 4: 4, 5: 1, 7: 2, 8: 2})
	OQ.apply_move(s, 1, 1)
	if s["pts"][0] != 4 or s["c"][4] != 0:
		e.append("capture of 4 expected, pts=%d" % s["pts"][0])
	if s["turn"] != 1:
		e.append("turn passes after capture")
	if OQ.total(s, 0) != 4:
		e.append("total 4")
	return e


func test_capture_chain() -> Array:
	var e: Array = []
	# after capturing cell 4 (3 stones), cell 5 empty and cell 6 filled: big square with its quan is captured too
	var s := _pos({1: 1, 4: 3, 9: 2}, 0)
	OQ.apply_move(s, 1, 1)
	if s["pts"][0] != 3 or s["qs"][0] != 1:
		e.append("chain: 3 dan + 1 quan expected, got %d / %d" % [s["pts"][0], s["qs"][0]])
	if OQ.total(s, 0) != 13:
		e.append("total 13, got %d" % OQ.total(s, 0))
	return e


func test_lose_turn() -> Array:
	var e: Array = []
	# 1 stone from cell 1: next 3 empty and 4 empty -> turn ends with no capture
	var s := _pos({1: 1, 5: 3, 7: 5})
	var ev: Array = OQ.apply_move(s, 1, 1)
	for x in ev:
		if x["k"] == "cap":
			e.append("two empties in a row: no capture")
	if s["turn"] != 1 or s["c"][2] != 1:
		e.append("turn should pass")
	return e


func test_capture_quan() -> Array:
	var e: Array = []
	var s := _pos({3: 1, 8: 4}, 0)
	OQ.apply_move(s, 3, -1)   # drop on 2; 1 empty; 0 is the big square with the quan -> capture
	if s["qs"][0] != 1 or s["q"][0] != 0:
		e.append("quan captured")
	if OQ.total(s, 0) != 10:
		e.append("quan worth 10")
	if s["finished"]:
		e.append("game goes on with one quan left")
	return e


func test_end_both_quan() -> Array:
	var e: Array = []
	# one quan already taken by player 1; player 0 takes the last one -> game ends
	var s := _pos({3: 1, 8: 4}, 0, [1, 0], [0, 0], [0, 1])
	OQ.apply_move(s, 3, -1)
	if not s["finished"]:
		e.append("game ends when both quan are taken")
	if s["end_reason"] != "quan":
		e.append("reason quan")
	# player 0: 10 (quan) + own side (cell 2 holds 1) ; player 1: 10 + 4 on its side
	if OQ.total(s, 0) != 11 or OQ.total(s, 1) != 14:
		e.append("totals 11 / 14 expected, got %d / %d" % [OQ.total(s, 0), OQ.total(s, 1)])
	if s["winner"] != 1:
		e.append("player 1 wins")
	if not OQ.legal_moves(s).is_empty():
		e.append("no moves after the end")
	return e


func test_leftover_to_owner() -> Array:
	var e: Array = []
	var s: Dictionary
	s = _pos({3: 1, 2: 3, 7: 6, 9: 1, 10: 2}, 0, [0, 1], [0, 0], [1, 0])
	OQ.apply_move(s, 3, 1)    # drop on 4; 5 empty; 6 filled -> captures quan; chain: 7 filled -> ends
	if not s["finished"]:
		e.append("game should end")
		return e
	# side of player 0: cell 2 (3) + cell 4 (1) -> 4 dan to player 0; side of player 1: 6 + 1 + 2 = 9
	var want0 := 4 + 10 + 10   # own side + captured quan x2
	var want1 := 9
	if OQ.total(s, 0) != want0 or OQ.total(s, 1) != want1:
		e.append("leftover owner scoring: got %d / %d want %d / %d" % [OQ.total(s, 0), OQ.total(s, 1), want0, want1])
	return e


func test_refill_from_score() -> Array:
	var e: Array = []
	# player 1 has no stones left after player 0's move; player 1 has 7 captured dan -> pays 5, puts 1 in each square
	var s: Dictionary
	s = _pos({3: 1, 7: 0}, 0, [1, 1], [0, 7])
	OQ.apply_move(s, 3, 1)    # drop on 4, then 5 empty and 6 filled? 6 is a big square with quan -> captured
	if s["turn"] != 1:
		e.append("turn passes")
	if OQ.side_stones(s, 1) != 5 or s["pts"][1] != 2:
		e.append("refill: 5 stones placed, 2 left in score; got side=%d pts=%d" % [OQ.side_stones(s, 1), s["pts"][1]])
	if s["debt"][1] != 0:
		e.append("no debt when the score is enough")
	return e


func test_borrow() -> Array:
	var e: Array = []
	# player 1 has only 2 captured dan and no stones; player 0 has 6 captured -> player 1 borrows 3
	var s := _pos({3: 1}, 0, [1, 1], [6, 2])
	OQ.apply_move(s, 3, 1)    # captures quan 6 (chain)
	if s["turn"] != 1:
		e.append("turn passes")
	if OQ.side_stones(s, 1) != 5:
		e.append("5 stones placed after borrowing")
	if s["debt"][1] != 3 or s["pts"][1] != 0 or s["pts"][0] != 3:
		e.append("borrow 3: debt=%d pts1=%d pts0=%d" % [s["debt"][1], s["pts"][1], s["pts"][0]])
	# at the end the debt is paid back: total(1) loses 3, total(0) gains 3
	var t0: int = OQ.total(s, 0)
	var t1: int = OQ.total(s, 1)
	if t0 != 3 + 3 + 10 or t1 != 0 + 0 - 3 + 0:
		e.append("totals with debt: got %d / %d" % [t0, t1])
	return e


func test_stuck_ends() -> Array:
	var e: Array = []
	# player 1 has nothing and the opponent has no dan to lend: game ends; big square stones to the other player
	var s := _pos({3: 1}, 0, [1, 1], [0, 0])
	OQ.apply_move(s, 3, 1)
	if not s["finished"] or s["end_reason"] != "stuck":
		e.append("game should end as stuck, reason=%s" % s["end_reason"])
	return e


func test_events_replay() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var s: Dictionary = OQ.new_game()
	for step in 40:
		if s["finished"]:
			break
		var m: Vector2i = OQ.ai_move(s, OQ.EASY, rng)
		var before: Dictionary = OQ.clone(s)
		var ev: Array = OQ.apply_move(s, m.x, m.y)
		if s["finished"]:
			break
		for x in ev:
			OQ.apply_event(before, x)
		if before["c"] != s["c"] or before["q"] != s["q"] or before["pts"] != s["pts"] or before["qs"] != s["qs"] or before["debt"] != s["debt"]:
			e.append("event replay differs at step %d" % step)
			break
	return e


func test_ai_legal() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for lvl in 3:
		var s: Dictionary = OQ.new_game()
		var n := 0
		while not s["finished"] and n < 12:
			var m: Vector2i = OQ.ai_move(s, lvl, rng)
			if OQ.apply_move(s, m.x, m.y).is_empty():
				e.append("level %d produced an illegal move %s" % [lvl, str(m)])
				break
			n += 1
	return e


func test_hard_speed() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var worst := 0
	var s: Dictionary = OQ.new_game()
	for i in 30:
		if s["finished"]:
			break
		var t0 := Time.get_ticks_msec()
		var m: Vector2i = OQ.ai_move(s, OQ.HARD, rng)
		worst = maxi(worst, Time.get_ticks_msec() - t0)
		var r: Vector2i = OQ.ai_move(s, OQ.EASY, rng) if s["turn"] == 1 else m
		OQ.apply_move(s, r.x, r.y)
	print("   hard AI worst move time: %d ms" % worst)
	if worst > 150:
		e.append("hard AI too slow: %d ms (limit 150)" % worst)
	return e


## Plays one game; returns [winner, plies].
func _play(l0: int, l1: int, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var s: Dictionary = OQ.new_game()
	var guard := 0
	while not s["finished"] and guard < 1000:
		var lvl := l0 if s["turn"] == 0 else l1
		var m: Vector2i = OQ.ai_move(s, lvl, rng)
		if OQ.apply_move(s, m.x, m.y).is_empty():
			return [-2, guard]
		guard += 1
	return [s["winner"] if s["finished"] else -3, int(s["plies"])]


func test_hard_beats_easy() -> Array:
	var e: Array = []
	var hw := 0
	var ew := 0
	var games := 6
	for g in games:
		var r: Array = _play(OQ.HARD, OQ.EASY, 100 + g)
		if r[0] == 0:
			hw += 1
		elif r[0] == 1:
			ew += 1
		var r2: Array = _play(OQ.EASY, OQ.HARD, 200 + g)
		if r2[0] == 1:
			hw += 1
		elif r2[0] == 0:
			ew += 1
	var mw := 0
	var ew2 := 0
	for g in games:
		var r3: Array = _play(OQ.MEDIUM, OQ.EASY, 300 + g)
		if r3[0] == 0:
			mw += 1
		elif r3[0] == 1:
			ew2 += 1
	print("   hard vs easy: hard won %d, easy won %d of %d; medium vs easy: medium %d easy %d of %d" % [hw, ew, games * 2, mw, ew2, games])
	if hw < games * 2 - 3:
		e.append("hard should beat easy clearly (won %d of %d)" % [hw, games * 2])
	if mw <= ew2:
		e.append("medium should beat easy more often than not")
	return e


func test_autoplay_terminates() -> Array:
	var e: Array = []
	var plies_max := 0
	var n := 0
	for g in 40:
		var l0 := g % 3
		var l1 := (g / 3) % 3
		var r: Array = _play(l0, l1, 1000 + g)
		n += 1
		if r[0] < -1:
			e.append("game %d (levels %d/%d) did not end cleanly (%d)" % [g, l0, l1, r[0]])
		plies_max = maxi(plies_max, int(r[1]))
	# random self-play with many seeds, stone conservation checked on a sample
	var rng := RandomNumberGenerator.new()
	for g in 30:
		rng.seed = 5000 + g
		var s: Dictionary = OQ.new_game()
		var guard := 0
		while not s["finished"] and guard < 1000:
			var m: Vector2i = OQ.ai_move(s, OQ.EASY, rng)
			OQ.apply_move(s, m.x, m.y)
			guard += 1
			if not s["finished"] and _total_stones(s) != 70:
				e.append("stone count changed: %d" % _total_stones(s))
				break
		if not s["finished"]:
			e.append("random game %d did not terminate" % g)
		plies_max = maxi(plies_max, int(s["plies"]))
	print("   autoplay: %d AI games + 30 random games, all ended, longest %d plies (cap %d)" % [n, plies_max, OQ.MAX_PLIES])
	return e


# ---- lessons and UI ---------------------------------------------------------------------------------

func test_lessons() -> Array:
	var e: Array = []
	var Scr: GDScript = load("res://src/ui/folk_games.gd")
	var lessons: Array = Scr.LESSONS
	if lessons.size() < 5:
		e.append("need at least 5 lessons")
	for i in lessons.size():
		var l: Dictionary = lessons[i]
		var s: Dictionary = OQ.custom(l["cells"], l["quans"], 0)
		var hint: Variant = l.get("hint", null)
		var ev: Array
		if hint == null:
			var m: Vector2i = OQ.legal_moves(s)[0]
			ev = OQ.apply_move(s, m.x, m.y)
		else:
			ev = OQ.apply_move(s, int(hint[0]), int(hint[1]))
		if ev.is_empty():
			e.append("lesson %d: hint move illegal" % i)
			continue
		var caps := 0
		var picks := 0
		for x in ev:
			if x["k"] == "cap":
				caps += 1
			elif x["k"] == "pick":
				picks += 1
		match str(l["expect"]):
			"capture":
				if caps == 0:
					e.append("lesson %d should capture" % i)
			"quan":
				if int(s["qs"][0]) != 1:
					e.append("lesson %d should capture a quan" % i)
			"continue":
				if picks < 2 or caps > 0:
					e.append("lesson %d should continue sowing" % i)
			"lose":
				if caps > 0 or picks != 1:
					e.append("lesson %d should end with no capture" % i)
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var txt := FileAccess.get_file_as_string("res://src/data/ui/folk_games.json")
	var d: Variant = JSON.parse_string(txt)
	if not (d is Dictionary):
		return ["folk_games.json does not parse"]
	for k in d:
		if not str(k).begins_with("oq_"):
			e.append("key without oq_ prefix: %s" % k)
		if not (d[k] is Dictionary) or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("key %s needs vi and en" % k)
	# every Loc.t("oq_...") used in the UI file exists
	var src := FileAccess.get_file_as_string("res://src/ui/folk_games.gd")
	var rx := RegEx.new()
	rx.compile("Loc\\.t\\(\"(oq_[a-z0-9_]+)\"\\)")
	for m in rx.search_all(src):
		var k := m.get_string(1)
		if not d.has(k):
			e.append("missing string key %s" % k)
	var dyn: Array = ["oq_level_easy", "oq_level_medium", "oq_level_hard", "oq_end_quan", "oq_end_stuck", "oq_end_cap"]
	for i in range(1, 10):
		dyn.append("oq_rule%d" % i)
	for i in range(1, 6):
		dyn.append("oq_les%d" % i)
		dyn.append("oq_les%d_done" % i)
	for k in dyn:
		if not d.has(k):
			e.append("missing dynamic key %s" % k)
	return e


func test_screen_home() -> Array:
	var e: Array = []
	var Scr: GDScript = load("res://src/ui/folk_games.gd")
	var scr: Control = Scr.new()
	root.add_child(scr)
	await process_frame
	await process_frame
	if scr.get_child_count() == 0:
		e.append("home built nothing")
	scr.queue_free()
	await process_frame
	return e


func test_screen_game() -> Array:
	var e: Array = []
	var Scr: GDScript = load("res://src/ui/folk_games.gd")
	var scr: Control = Scr.new()
	scr.args = {"mode": "ai", "level": 0, "fast": true}
	root.add_child(scr)
	await process_frame
	await process_frame
	if not scr.has_method("human_move"):
		e.append("screen needs human_move(cell, dir)")
		scr.queue_free()
		return e
	# play a whole game: human picks the first legal move each time, AI answers (fast mode = no animation delay)
	var guard := 0
	while not scr.game_over() and guard < 400:
		var m: Vector2i = OQ.legal_moves(scr.s)[0] if scr.s["turn"] == 0 else Vector2i(-1, 0)
		if m.x >= 0:
			if not scr.human_move(m.x, m.y):
				e.append("human_move rejected a legal move")
				break
		await process_frame
		guard += 1
	if not scr.game_over():
		e.append("game did not end through the screen")
	else:
		var wins: Variant = _save.get_v("oq_games", 0)
		if int(wins) < 1:
			e.append("oq_games not saved")
	scr.queue_free()
	await process_frame
	return e
