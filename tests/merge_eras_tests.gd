extends SceneTree
## Headless tests for "Gop qua thoi ky" (src/core/merge_logic.gd, src/data/merge_eras.json, src/ui/merge_eras.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/merge_eras_tests.gd --quit-after 6000
## The real save is never touched (a scratch save path is used).

var MG: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	MG = load("res://src/core/merge_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var saved_lang: String = str(_loc.lang)
	_save.path = "user://_merge_eras_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_slide_rules, test_invariants, test_spawn, test_stuck_modes, test_undo, test_idle_and_random_end,
		test_smart_bot, test_determinism, test_score_stars, test_ui_keys, test_screen_home, test_screen_play,
		test_screen_result, test_screen_collection, test_languages,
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
	_loc.lang = saved_lang
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _b(a: Array) -> Array:
	return a.duplicate()


func test_data() -> Array:
	var e: Array = []
	if MG.chain_count() != 2:
		e.append("need 2 chains, have %d" % MG.chain_count())
	var all_text := ""
	for i in MG.chain_count():
		var n: int = MG.level_count(i)
		if n < 9 or n > 11:
			e.append("chain %d has %d levels (need 9-11)" % [i, n])
		var c: Dictionary = MG.chain(i)
		for k in ["id", "name", "blurb", "kind", "levels"]:
			if not c.has(k):
				e.append("chain %d lacks %s" % [i, k])
		for lv in range(1, n + 1):
			var info: Dictionary = MG.level_info(i, lv)
			for k in ["short", "name", "card", "kind"]:
				if not info.has(k):
					e.append("chain %d level %d lacks %s" % [i, lv, k])
					continue
				if k != "kind":
					for lang in ["vi", "en"]:
						if str(info[k].get(lang, "")) == "":
							e.append("chain %d level %d %s lacks %s" % [i, lv, k, lang])
			if str(info.get("kind", "")) not in ["real", "legend"]:
				e.append("chain %d level %d bad kind" % [i, lv])
			var card: Dictionary = info.get("card", {})
			if str(card.get("vi", "")).length() > 240 or str(card.get("en", "")).length() > 260:
				e.append("card %d/%d is too long" % [i, lv])
			all_text += str(card.get("vi", "")) + str(card.get("en", ""))
			if str(info.get("kind", "")) == "legend" and not (str(card["vi"]).to_lower().contains("truyền thuyết") and str(card["en"]).to_lower().contains("legend")):
				e.append("a legend card must say it is a legend (%d/%d)" % [i, lv])
	for need_s in ["1070", "1076", "1936", "1651", "Cổ Loa", "Lang Liêu", "Đông Sơn", "Phùng Nguyên"]:
		if not all_text.contains(need_s):
			e.append("cards never mention " + need_s)
	if not bool(MG.data().get("check", false)):
		e.append("data must be marked check: true")
	return e


func test_slide_rules() -> Array:
	var e: Array = []
	var pad := [0, 0, 0, 0]
	# helper: a board with one row (row 0) set, the other rows empty; slide left and read row 0
	var cases := [
		[[1, 1, 1, 1], [2, 2, 0, 0], "four equal tiles make two merges, not one level-3 tile"],
		[[1, 1, 2, 0], [2, 2, 0, 0], "a merged tile does not merge again"],
		[[2, 1, 1, 0], [2, 2, 0, 0], "merge from the left side first"],
		[[0, 0, 3, 3], [4, 0, 0, 0], "gap then merge"],
		[[1, 0, 1, 2], [2, 2, 0, 0], "tiles with gaps merge"],
		[[1, 2, 3, 4], [1, 2, 3, 4], "nothing to merge"],
		[[3, 3, 3, 0], [4, 3, 0, 0], "three equal tiles: the near pair merges"],
	]
	for cse: Array in cases:
		var b: Array = []
		b.append_array(cse[0])
		b.append_array(pad)
		b.append_array(pad)
		b.append_array(pad)
		var r: Dictionary = MG.slide(b, MG.LEFT, 10, true)
		var row: Array = (r["board"] as Array).slice(0, 4)
		if row != cse[1]:
			e.append("%s: %s -> %s, want %s" % [cse[2], str(cse[0]), str(row), str(cse[1])])
	# top level never merges
	var bt: Array = [5, 5, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	if (MG.slide(bt, MG.LEFT, 5, true)["board"] as Array).slice(0, 2) != [5, 5]:
		e.append("two top-level tiles must not merge")
	# all four directions move toward their edge
	var one: Array = []
	one.resize(16)
	one.fill(0)
	one[5] = 1
	var want := {MG.UP: 1, MG.LEFT: 4, MG.RIGHT: 7, MG.DOWN: 13}
	for d in want:
		var r2: Dictionary = MG.slide(one, d, 10, true)
		if int((r2["board"] as Array)[int(want[d])]) != 1:
			e.append("direction %d did not reach cell %d" % [d, int(want[d])])
	# a move that changes nothing is reported as not moved
	var stuck: Array = [1, 2, 3, 4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	if bool(MG.slide(stuck, MG.UP, 10, true)["moved"]) or bool(MG.slide(stuck, MG.LEFT, 10, true)["moved"]):
		e.append("blocked slide must not count as a move")
	var s: Dictionary = MG.new_game(0, false, 3)
	var before: int = int(s["moves"])
	s["board"] = _b(stuck)
	var rr: Dictionary = MG.play(s, MG.UP)
	if bool(rr["moved"]) or int(s["moves"]) != before:
		e.append("play on a blocked side changed the game")
	return e


func test_invariants() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var merges_seen := 0
	for g in 40:
		var s: Dictionary = MG.new_game(g % 2, g % 3 == 0, 500 + g)
		for step in 160:
			if bool(s["finished"]):
				break
			var d: int = rng.randi_range(0, 3)
			var b0: Array = _b(s["board"])
			var v0: int = MG.total_value(b0)
			var sl: Dictionary = MG.slide(b0, d, int(s["top"]), true)
			var v1: int = MG.total_value(sl["board"])
			if v0 != v1:
				e.append("slide changed the total value %d -> %d" % [v0, v1])
				return e
			var tiles0: int = 16 - MG.empties(b0)
			var tiles1: int = 16 - MG.empties(sl["board"])
			var m: int = (sl["merged"] as Array).size()
			merges_seen += m
			if tiles0 - tiles1 != m:
				e.append("tile count does not match the merges (%d - %d != %d)" % [tiles0, tiles1, m])
				return e
			if (sl["anim"] as Array).size() != tiles0:
				e.append("every tile needs an animation record")
				return e
			var score0: int = int(s["score"])
			var r: Dictionary = MG.play(s, d)
			if bool(r["moved"]):
				# value after play = value after slide + the new tile (rescue aside)
				var spawn_lv: int = int((s["board"] as Array)[int(r["spawn"])])
				if not bool(r["rescued"]) and MG.total_value(s["board"]) != v1 + MG.value(spawn_lv):
					e.append("play lost or invented value")
					return e
				if int(s["score"]) - score0 != int(sl["gain"]):
					e.append("score gain does not match the merges")
					return e
				if spawn_lv > 2:
					e.append("a new tile must be level 1 or 2")
	if merges_seen < 100:
		e.append("test did not exercise merges (%d)" % merges_seen)
	return e


func test_spawn() -> Array:
	var e: Array = []
	var ones := 0
	var total := 0
	for sd in 400:
		var s: Dictionary = MG.new_game(0, false, sd)
		for v in s["board"]:
			if int(v) > 0:
				total += 1
				if int(v) == 1:
					ones += 1
	var pct := 100.0 * ones / maxf(total, 1)
	print("  new tiles at level 1: %.1f%% of %d" % [pct, total])
	if pct < 84.0 or pct > 96.0:
		e.append("90%% of new tiles should be level 1, got %.1f%%" % pct)
	var s2: Dictionary = MG.new_game(1, true, 5)
	if 16 - MG.empties(s2["board"]) != 2:
		e.append("a game starts with 2 tiles")
	return e


func test_stuck_modes() -> Array:
	var e: Array = []
	# a full board with no equal neighbours except one pair that the player merges, leaving it stuck
	var full: Array = [1, 2, 1, 2, 2, 1, 2, 1, 1, 2, 1, 2, 2, 1, 2, 1]
	if MG.can_move(full, 10):
		e.append("checkerboard has no move")
	if not MG.can_move([1, 1, 3, 4, 5, 6, 7, 8, 9, 3, 4, 5, 6, 7, 8, 9], 10):
		e.append("a neighbouring pair is a move")
	# normal: ends stuck
	var s: Dictionary = MG.new_game(0, false, 1)
	s["board"] = [1, 1, 3, 4, 5, 6, 7, 8, 9, 3, 4, 5, 6, 7, 8, 9]
	s["board"][15] = 0   # one empty cell so a spawn fits; fill it so the board ends up stuck after the move
	var r: Dictionary = MG.play(s, MG.LEFT)
	if not bool(r["moved"]):
		e.append("setup: the move should work")
	# force the stuck check directly
	var s2: Dictionary = MG.new_game(0, false, 2)
	s2["board"] = _b(full)
	MG._finish(s2, "stuck")
	if not bool(s2["finished"]) or str(s2["why"]) != "stuck":
		e.append("finish")
	# easy: a dead board is swept and the game continues
	var s3: Dictionary = MG.new_game(0, true, 4)
	s3["board"] = [1, 2, 1, 2, 2, 1, 2, 1, 1, 2, 1, 2, 2, 1, 2, 3]
	# the only legal move would merge nothing, so fake the end of a move: put a single pair that the move resolves
	s3["board"] = [1, 1, 3, 4, 3, 4, 3, 4, 4, 3, 4, 3, 3, 4, 3, 5]
	s3["board"][2] = 2
	var r3: Dictionary = MG.play(s3, MG.LEFT)
	if not bool(r3["moved"]):
		e.append("easy setup move failed")
	elif bool(s3["finished"]):
		e.append("easy mode must not end when the board is dead")
	elif not MG.can_move(s3["board"], int(s3["top"])):
		e.append("easy rescue left a dead board")
	# normal on a dead board after the move: game over
	var s4: Dictionary = MG.new_game(0, false, 4)
	s4["board"] = [1, 1, 3, 4, 3, 4, 3, 4, 4, 3, 4, 3, 3, 4, 3, 5]
	s4["board"][2] = 2
	var r4: Dictionary = MG.play(s4, MG.LEFT)
	if bool(r4["moved"]) and not MG.can_move(s4["board"], int(s4["top"])) and not bool(s4["finished"]):
		e.append("normal mode must end on a dead board")
	return e


func test_undo() -> Array:
	var e: Array = []
	var s: Dictionary = MG.new_game(0, true, 8)
	var b0: Array = _b(s["board"])
	var d := 0
	for k in 4:
		if bool(MG.play(s, k)["moved"]):
			d = k
			break
	var after: Array = _b(s["board"])
	if after == b0:
		e.append("setup: no move possible")
	if not MG.undo(s) or s["board"] != b0:
		e.append("undo must restore the board")
	if int(s["undo_left"]) != MG.UNDO_MAX - 1:
		e.append("undo must use a charge")
	MG.play(s, d)
	if s["board"] != after:
		e.append("the same move after an undo must give the same board (seeded spawn)")
	# at most 3 undos
	var used := 0
	var s2: Dictionary = MG.new_game(0, true, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 30:
		MG.play(s2, rng.randi_range(0, 3))
		if k % 3 == 0 and MG.undo(s2):
			used += 1
	if used > MG.UNDO_MAX:
		e.append("more than %d undos allowed (%d)" % [MG.UNDO_MAX, used])
	# normal mode has no undo
	var s3: Dictionary = MG.new_game(0, false, 9)
	for k in 4:
		MG.play(s3, k)
	if MG.undo(s3):
		e.append("normal mode has no undo")
	return e


func test_idle_and_random_end() -> Array:
	var e: Array = []
	for i in MG.chain_count():
		for easy in [false, true]:
			for sd in 12:
				var s: Dictionary = MG.play_bot(i, easy, sd * 13 + 1, "idle")
				if not bool(s["finished"]):
					e.append("idle game did not end (chain %d)" % i)
				if bool(s["won"]):
					e.append("an idle player must not win (chain %d easy=%s)" % [i, str(easy)])
				var s2: Dictionary = MG.play_bot(i, easy, sd * 17 + 2, "random")
				if not bool(s2["finished"]) or int(s2["moves"]) > MG.MAX_MOVES:
					e.append("random game did not end (chain %d easy=%s seed %d)" % [i, str(easy), sd])
	return e


func test_smart_bot() -> Array:
	var e: Array = []
	var ms := Time.get_ticks_msec()
	# relaxed mode: a sensible bot reaches the top level of the short chain in many games and the long chain in some
	var top_hits := [0, 0]
	var goal_hits_n := 0
	var runs := [14, 10]
	for ci in 2:
		var best_seen := 0
		for sd in int(runs[ci]):
			var s: Dictionary = MG.play_bot(ci, true, 4000 + sd, "smart")
			if not bool(s["finished"]):
				e.append("smart game did not end")
			best_seen = maxi(best_seen, int(s["best"]))
			if int(s["best"]) >= int(s["top"]):
				top_hits[ci] += 1
		print("  relaxed, chain %d: top level reached in %d/%d games (best %d of %d)" % [ci + 1, top_hits[ci], int(runs[ci]), best_seen, MG.level_count(ci)])
	if int(top_hits[1]) < 3:
		e.append("relaxed mode: the bot should reach the top of chain 2 in at least 3/%d games, got %d" % [int(runs[1]), int(top_hits[1])])
	if int(top_hits[0]) < 1:
		e.append("relaxed mode: the bot should reach the top of chain 1 at least once in %d games" % int(runs[0]))
	# normal mode: the goal level is reachable by a good player
	for ci in 2:
		var wins := 0
		var n := 12
		for sd in n:
			if bool(MG.play_bot(ci, false, 7000 + sd, "smart")["won"]):
				wins += 1
		print("  normal, chain %d: goal reached in %d/%d games" % [ci + 1, wins, n])
		if wins < 3:
			e.append("normal mode, chain %d: the goal should be reachable (%d/%d)" % [ci + 1, wins, n])
		goal_hits_n += wins
	# a random presser rarely reaches the goal in normal mode
	var rw := 0
	for sd in 30:
		if bool(MG.play_bot(0, false, 800 + sd, "random")["won"]):
			rw += 1
	print("  normal, chain 1, random arrows: goal in %d/30" % rw)
	if rw > 6:
		e.append("random arrows should almost never reach the goal of chain 1 in normal mode (%d/30)" % rw)
	print("  bot time: %d ms" % (Time.get_ticks_msec() - ms))
	return e


func test_determinism() -> Array:
	var e: Array = []
	var a: Dictionary = MG.play_bot(1, false, 77, "smart", 1.0, 200)
	var b: Dictionary = MG.play_bot(1, false, 77, "smart", 1.0, 200)
	if a["board"] != b["board"] or int(a["score"]) != int(b["score"]) or int(a["moves"]) != int(b["moves"]):
		e.append("same seed, different game")
	return e


func test_score_stars() -> Array:
	var e: Array = []
	var s: Dictionary = MG.new_game(0, false, 1)
	var t: int = int(s["target"])
	if t != 8 or int(s["top"]) != 10:
		e.append("chain 1 normal: top 10 and target 8, got %d/%d" % [int(s["top"]), t])
	if int(MG.new_game(0, true, 1)["target"]) != 7:
		e.append("chain 1 easy target should be 7")
	for pair: Array in [[t - 1, 0], [t, 1], [t + 1, 2], [t + 2, 3]]:
		s["best"] = pair[0]
		if MG.stars(s) != int(pair[1]):
			e.append("best %d should give %d stars, got %d" % [int(pair[0]), int(pair[1]), MG.stars(s)])
	s = MG.new_game(0, false, 2)
	MG.finish(s, "quit")
	if bool(s["won"]):
		e.append("won must follow the best level")
	s = MG.new_game(0, false, 1)
	s["board"][0] = 3
	s["best"] = 8
	MG.finish(s, "quit")
	if not bool(s["won"]) or MG.key(s) != "n_c1":
		e.append("won / key")
	if MG.key(MG.new_game(1, true, 1)) != "e_c2":
		e.append("easy key")
	var g: Dictionary = MG.new_game(0, false, 1)
	g["board"] = [3, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	MG.play(g, MG.LEFT)
	if int(g["score"]) != MG.value(4):
		e.append("score should add the value of the new tile: %d" % int(g["score"]))
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/merge_eras.json"))
	for k in d:
		if not str(k).begins_with("mge_"):
			e.append("key without mge_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/merge_eras.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(mge_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for part in ["real", "illustration", "legend"]:
		if not d.has("mge_kind_" + part):
			e.append("missing kind text " + part)
	for why in ["stuck", "top", "cap", "quit"]:
		if not d.has("mge_end_" + why):
			e.append("missing end text " + why)
	for dir_k in ["up", "down", "left", "right"]:
		if not d.has("mge_dir_" + dir_k):
			e.append("missing direction text " + dir_k)
	if not d.has("mge_title") or not d.has("mge_btn") or not d.has("mge_desc"):
		e.append("menu strings mge_title / mge_btn / mge_desc")
	return e


## Opens the screen inside a SubViewport of an exact size (a headless root window cannot be resized).
func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	var sv := SubViewport.new()
	sv.size = size
	sv.disable_3d = true
	root.add_child(sv)
	var scr: GDScript = load("res://src/ui/merge_eras.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sv.add_child(n)
	await process_frame
	await process_frame
	return n


func _drop(n: Control) -> void:
	var sv := n.get_parent()
	n.queue_free()
	if sv is SubViewport:
		sv.queue_free()


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("mge_stars", {})
	_save.set_v("mge_unlocked", {})
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		var n: Control = await _open({}, size)
		if not bool(n.call("_buttons_ok")):
			e.append("a home button is smaller than 56 px at %s" % str(size))
		_drop(n)
		await process_frame
	return e


func test_screen_play() -> Array:
	var e: Array = []
	_save.set_v("mge_unlocked", {})
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		for easy in [true, false]:
			var n: Control = await _open({"chain": 0, "easy": easy}, size)
			if n.s.is_empty():
				e.append("game did not start at %s" % str(size))
				_drop(n)
				continue
			var bd: Control = n._board
			if bd == null or minf(bd.size.x, bd.size.y) < 200:
				e.append("board has no room at %s: %s" % [str(size), str(bd.size if bd else Vector2.ZERO)])
			# the whole board and the arrow buttons must lie inside the window
			var win := Rect2(Vector2.ZERO, Vector2(size))
			if bd != null and not win.encloses(bd.get_global_rect()):
				e.append("board leaves the window at %s: %s" % [str(size), str(bd.get_global_rect())])
			for b in n.find_children("*", "Button", true, false):
				var br: Rect2 = (b as Button).get_global_rect()
				if (b as Button).visible and not win.grow(2.0).encloses(br):
					e.append("button '%s' leaves the window at %s: %s" % [(b as Button).text, str(size), str(br)])
			if not bool(n.call("_buttons_ok")):
				e.append("a button is smaller than 56 px at %s" % str(size))
			# keys and swipes through the board
			var moved := false
			for d in 4:
				moved = n.move(d) or moved
			if not moved:
				e.append("no arrow moved the board")
			var m0: int = int(n.s["moves"])
			var ev := InputEventKey.new()
			ev.pressed = true
			ev.keycode = KEY_LEFT
			ev.physical_keycode = KEY_LEFT
			bd._gui_input(ev)
			bd._gui_input(_mouse(true, Vector2(100, 100)))
			bd._gui_input(_mouse(false, Vector2(30, 105)))
			if int(n.s["moves"]) < m0:
				e.append("moves went backwards")
			# play a whole game through the screen with the bot, then the result shows
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var guard := 0
			while not bool(n.s["finished"]) and guard < 400:
				var dir: int = MG.bot_dir(n.s, rng, 1.0)
				if dir < 0:
					break
				n.move(dir)
				guard += 1
			if not bool(n.s["finished"]):
				n.finish_now()
			await process_frame
			n.call("_finish")
			await process_frame
			if not bool(n.call("_buttons_ok")):
				e.append("a result button is smaller than 56 px at %s" % str(size))
			_drop(n)
			await process_frame
	return e


func _mouse(pressed: bool, pos: Vector2) -> InputEventMouseButton:
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = pressed
	m.position = pos
	return m


func test_screen_result() -> Array:
	var e: Array = []
	_save.set_v("mge_stars", {})
	_save.set_v("mge_best", {})
	_save.set_v("mge_unlocked", {})
	var n: Control = await _open({"chain": 1, "easy": true})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var guard := 0
	while not bool(n.s["finished"]) and guard < 1600:
		var dir: int = MG.bot_dir(n.s, rng, 1.0)
		if dir < 0:
			break
		n.move(dir)
		guard += 1
	n.finish_now()
	await process_frame
	var st: Variant = _save.get_v("mge_stars", {})
	if not (st is Dictionary) or not (st as Dictionary).has("e_c2"):
		e.append("stars were not saved: %s" % str(st))
	var bs: Variant = _save.get_v("mge_best", {})
	if not (bs is Dictionary) or int((bs as Dictionary).get("e_c2", 0)) < 50:
		e.append("best score was not saved: %s" % str(bs))
	var best_lv := int(n.s["best"])
	if not n.is_unlocked(1, best_lv) or n.cards_open() < best_lv:
		e.append("cards up to level %d should be unlocked, have %d" % [best_lv, n.cards_open()])
	if best_lv >= 3 and n.is_unlocked(1, best_lv + 1):
		e.append("a card above the best level must stay locked")
	_drop(n)
	await process_frame
	return e


func test_screen_collection() -> Array:
	var e: Array = []
	_save.set_v("mge_unlocked", {"c1": 7})
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		var n: Control = await _open({}, size)
		n.call("_show_collection", false)
		await process_frame
		await process_frame
		if int(n.call("cards_open")) != 3:
			e.append("collection should count 3 open cards, got %d" % int(n.call("cards_open")))
		if not bool(n.call("_buttons_ok")):
			e.append("collection button below 56 px at %s" % str(size))
		_drop(n)
		await process_frame
	return e


func test_languages() -> Array:
	var e: Array = []
	for lang in ["en", "vi"]:
		_loc.lang = lang
		var n: Control = await _open({"chain": 1, "easy": true}, Vector2i(844, 390))
		for k in 6:
			n.move(k % 4)
		await process_frame
		var txt: String = str(n._info.text) + str(n._card.text)
		if txt.contains("mge_"):
			e.append("an untranslated key shows in %s: %s" % [lang, txt])
		n.call("_show_collection", true)
		await process_frame
		_drop(n)
		await process_frame
	_loc.lang = "vi"
	return e
