extends SceneTree
## Headless tests for "Xep khoi xay thanh" (src/core/block_logic.gd, src/data/block_build.json, src/ui/block_build.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/block_build_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var BL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	BL = load("res://src/core/block_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_bb_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_shapes, test_clear_row_col, test_both_at_once, test_fair_deal, test_random_bot_ends,
		test_smart_bot, test_undo, test_determinism, test_score_rules, test_ui_keys, test_screen_home,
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


func _shape_index(cells: Array) -> int:
	var want := str(BL._norm(cells))
	for i in BL.shape_count():
		if str(BL.shape(i)) == want:
			return i
	return -1


func test_data() -> Array:
	var e: Array = []
	var cards: Array = BL.milestones()
	if cards.size() != 4:
		e.append("expected 4 cards, got %d" % cards.size())
	var last := 0
	for c: Dictionary in cards:
		if int(c["score"]) <= last:
			e.append("milestones must rise: %s" % c["id"])
		last = int(c["score"])
		for k in ["name", "when"]:
			if str(c[k].get("vi", "")) == "" or str(c[k].get("en", "")) == "":
				e.append("%s %s lacks a language" % [c["id"], k])
		if (c["facts"] as Array).is_empty():
			e.append("%s has no facts" % c["id"])
		for f: Dictionary in c["facts"]:
			if str(f.get("vi", "")) == "" or str(f.get("en", "")) == "":
				e.append("%s fact lacks a language" % c["id"])
	if not bool(BL.data().get("check", false)):
		e.append("data must be flagged check:true")
	return e


func test_shapes() -> Array:
	var e: Array = []
	var n = BL.shape_count()
	if n < 25:
		e.append("too few shapes: %d" % n)
	var sizes := {}
	for i in n:
		var sz: int = BL.shape(i).size()
		sizes[sz] = true
		if sz < 1 or sz > 5:
			e.append("shape %d has %d cells" % [i, sz])
	for k in [1, 2, 3, 4, 5]:
		if not sizes.has(k):
			e.append("no shape with %d cells" % k)
	for i in BL.pool("e"):
		if BL.shape(int(i)).size() > 4:
			e.append("easy pool has a 5-cell shape")
	return e


func _empty() -> Dictionary:
	return BL.new_game("n", 5)


func test_clear_row_col() -> Array:
	var e: Array = []
	var s := _empty()
	var grid: Array = s["grid"]
	grid.fill(0)
	var i5 := _shape_index([[0, 0], [0, 1], [0, 2], [0, 3], [0, 4]])
	var i3 := _shape_index([[0, 0], [0, 1], [0, 2]])
	if i5 < 0 or i3 < 0:
		return ["shapes i5 / i3 not found"]
	for c in 5:
		grid[3 * 8 + c] = 1
	s["hand"] = [i3, -1, -1]
	s["over"] = false
	if BL.place(s, 0, 3, 5) != "":
		e.append("placing the row end failed")
	for c in 8:
		if int(grid[3 * 8 + c]) != 0:
			e.append("row 3 not cleared at col %d" % c)
			break
	if int(s["lines"]) != 1:
		e.append("lines should be 1, got %d" % int(s["lines"]))
	# column
	grid.fill(0)
	for r in 5:
		grid[r * 8 + 2] = 1
	var v3 := _shape_index([[0, 0], [1, 0], [2, 0]])
	s["hand"] = [v3, -1, -1]
	s["over"] = false
	BL.place(s, 0, 5, 2)
	for r in 8:
		if int(grid[r * 8 + 2]) != 0:
			e.append("column 2 not cleared at row %d" % r)
			break
	# blocked / used / slot errors
	grid[0] = 1
	s["hand"] = [i3, -1, -1]
	if BL.place(s, 0, 0, 0) != "blocked":
		e.append("overlap should be blocked")
	if BL.place(s, 1, 0, 0) != "used":
		e.append("empty slot should be 'used'")
	if BL.place(s, 5, 0, 0) != "slot":
		e.append("bad slot")
	if BL.place(s, 0, 0, 6) != "blocked":
		e.append("past the edge should be blocked")
	return e


func test_both_at_once() -> Array:
	var e: Array = []
	var s := _empty()
	var grid: Array = s["grid"]
	grid.fill(0)
	# row 0 and column 0 full except the corner cell (0,0)
	for c in range(1, 8):
		grid[c] = 1
	for r in range(1, 8):
		grid[r * 8] = 1
	var mono := _shape_index([[0, 0]])
	s["hand"] = [mono, mono, mono]
	if BL.place(s, 0, 0, 0) != "":
		e.append("corner placement failed")
	var last: Dictionary = s["last"]
	if int(last["n"]) != 2:
		e.append("a row and a column at once should count 2, got %d" % int(last["n"]))
	if BL.filled(grid) != 0:
		e.append("grid should be empty, %d left" % BL.filled(grid))
	if int(s["score"]) != 1 + 10 * 4:
		e.append("score for 1 cell + 2 lines should be 41, got %d" % int(s["score"]))
	return e


func test_fair_deal() -> Array:
	var e: Array = []
	for mode in ["n", "e", "d"]:
		for seed_value in 60:
			var s: Dictionary = BL.new_game(mode, seed_value)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var guard := 0
			while not bool(s["over"]) and guard < 400:
				var hand: Array = s["hand"]
				var all_used = hand[0] < 0 and hand[1] < 0 and hand[2] < 0
				if all_used:
					e.append("hand empty without a deal")
					break
				var fit = BL.playable(s).size()
				var left := 0
				for p in hand:
					if int(p) >= 0:
						left += 1
				if left == 3 and fit < 1:
					e.append("%s seed %d: fresh hand with nothing placeable but not over" % [mode, seed_value])
					break
				if left == 3 and mode == "e" and fit < 2 and BL.filled(s["grid"]) < 50:
					e.append("easy deal should give 2 placeable pieces (seed %d)" % seed_value)
					break
				BL.bot_move(s, rng, 0.5)
				guard += 1
			if not e.is_empty():
				return e
	# empty grid: every hand of every seed has a legal move
	for seed_value in 100:
		var s2: Dictionary = BL.new_game("n", 1000 + seed_value)
		if BL.moves(s2).is_empty():
			e.append("empty grid, no move (seed %d)" % seed_value)
	return e


func test_random_bot_ends() -> Array:
	var e: Array = []
	for mode in ["n", "e"]:
		for seed_value in 150:
			var s: Dictionary = BL.new_game(mode, seed_value)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value + 7
			var guard := 0
			while BL.bot_move(s, rng, 0.0) and guard < 3000:
				guard += 1
			if not bool(s["over"]):
				e.append("%s seed %d: random bot did not end (%d moves)" % [mode, seed_value, guard])
				break
	return e


func test_smart_bot() -> Array:
	var e: Array = []
	var first: int = int((BL.milestones()[0] as Dictionary)["score"])
	for mode in ["n", "e"]:
		var ok := 0
		var total := 12
		for seed_value in total:
			var s: Dictionary = BL.new_game(mode, 300 + seed_value)
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var guard := 0
			while BL.bot_move(s, rng, 1.0) and guard < 400:
				guard += 1
			if int(s["score"]) >= first:
				ok += 1
		# a greedy bot has no look-ahead: most (not all) of its games must open the first card
		if ok * 4 < total * 3:
			e.append("%s: smart bot opened the first card in only %d/%d games" % [mode, ok, total])
	return e


func test_undo() -> Array:
	var e: Array = []
	var s: Dictionary = BL.new_game("e", 42)
	var g0: Array = (s["grid"] as Array).duplicate()
	var h0: Array = (s["hand"] as Array).duplicate()
	var mv = BL.moves(s)
	var m: Array = mv[0]
	BL.place(s, int(m[0]), int(m[1]), int(m[2]))
	if s["grid"] == g0:
		e.append("the move did not change the grid")
	if not BL.undo(s):
		e.append("undo refused")
	if s["grid"] != g0 or s["hand"] != h0 or int(s["score"]) != 0:
		e.append("undo did not restore the state")
	if int(s["undos"]) != BL.UNDOS_EASY - 1:
		e.append("undo count should drop to 2")
	# only 3 undos in easy mode
	var n = 0
	for i in 8:
		var mv2 = BL.moves(s)
		if mv2.is_empty():
			break
		var m2: Array = mv2[0]
		BL.place(s, int(m2[0]), int(m2[1]), int(m2[2]))
		if BL.undo(s):
			n += 1
	if n != 2:
		e.append("expected 2 more undos, got %d" % n)
	var sn: Dictionary = BL.new_game("n", 42)
	var mn: Array = BL.moves(sn)[0]
	BL.place(sn, int(mn[0]), int(mn[1]), int(mn[2]))
	if BL.undo(sn):
		e.append("normal mode must not undo")
	return e


func test_determinism() -> Array:
	var e: Array = []
	var runs: Array = []
	for k in 2:
		var s: Dictionary = BL.new_game("d", 20261219)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var g := 0
		while BL.bot_move(s, rng, 0.8) and g < 2000:
			g += 1
		runs.append([int(s["score"]), int(s["moves"]), (s["grid"] as Array).duplicate()])
	if runs[0] != runs[1]:
		e.append("same seed + same moves gave different games")
	var a: Dictionary = BL.new_game("d", 20261219)
	var b: Dictionary = BL.new_game("d", 20261219)
	var c: Dictionary = BL.new_game("d", 20261220)
	if a["hand"] != b["hand"]:
		e.append("same seed, different first hand")
	var diff := false
	for sd in range(1, 30):
		if BL.new_game("n", sd)["hand"] != c["hand"]:
			diff = true
	if not diff:
		e.append("hands never vary with the seed")
	return e


func test_score_rules() -> Array:
	var e: Array = []
	if BL.cards_open(0) != 0 or BL.cards_open(80) != 1 or BL.cards_open(1200) != 4:
		e.append("cards_open thresholds")
	if BL.stars(79) != 0 or BL.stars(80) != 1 or BL.stars(600) != 3 or BL.stars(5000) != 3:
		e.append("stars thresholds")
	if BL.next_goal(0) != 80 or BL.next_goal(5000) != 0:
		e.append("next_goal")
	# combo grows on consecutive clearing moves
	var s := _empty()
	var grid: Array = s["grid"]
	grid.fill(0)
	for c in 7:
		grid[c] = 1
		grid[8 + c] = 1
	var mono := _shape_index([[0, 0]])
	s["hand"] = [mono, mono, mono]
	BL.place(s, 0, 0, 7)
	BL.place(s, 1, 1, 7)
	if int(s["combo"]) != 2:
		e.append("combo should be 2, got %d" % int(s["combo"]))
	if int(s["score"]) != (1 + 10) + (1 + 10 + 5):
		e.append("combo score wrong: %d" % int(s["score"]))
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/block_build.json"))
	for k in d:
		if not str(k).begins_with("bb_"):
			e.append("key without bb_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	for k in ["bb_title", "bb_btn", "bb_desc"]:
		if not d.has(k):
			e.append("menu string " + k)
	var src := FileAccess.get_file_as_string("res://src/ui/block_build.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(bb_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		if not m.get_string(1).ends_with("_") and not d.has(m.get_string(1)):
			e.append("missing string " + m.get_string(1))
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/block_build.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen_home() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	for lang in ["vi", "en"]:
		loc.set_language(lang)
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({}, size)
			if not bool(n.call("_buttons_ok")):
				e.append("a home button is smaller than 56 px at %s %s" % [str(size), lang])
			n.queue_free()
			await process_frame
	loc.set_language("vi")
	return e


func test_screen_play() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	for lang in ["vi", "en"]:
		loc.set_language(lang)
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			for mode in ["n", "e", "d"]:
				var n: Control = await _open({"mode": mode, "play": true}, size)
				if n.s.is_empty():
					e.append("no game at %s %s" % [str(size), mode])
					n.queue_free()
					continue
				if not bool(n.call("_buttons_ok")):
					e.append("a play button is smaller than 56 px at %s" % str(size))
				var lay: Dictionary = n._board.lay()
				var gr: Rect2 = lay["grid"]
				var bsz: Vector2 = n._board.size
				if gr.end.x > bsz.x or gr.end.y > bsz.y + 0.5 or float(lay["cell"]) < 28.0:
					e.append("grid does not fit or cells too small at %s: %s cell %s" % [str(size), str(gr), str(lay["cell"])])
				if (lay["cit"] as Rect2).end.x > bsz.x + 1.0:
					e.append("citadel panel outside the board at %s" % str(size))
				# select + tap place through the screen API
				var mv = BL.moves(n.s)
				var m: Array = mv[0]
				n.select(int(m[0]))
				if n._board.sel != int(m[0]):
					e.append("select failed")
				if n.place(int(m[0]), int(m[1]), int(m[2])) != "":
					e.append("place failed")
				if n.place(-1, 0, 0) == "":
					e.append("tap with nothing chosen should be refused")
				n._board.queue_redraw()
				await process_frame
				n.queue_free()
				await process_frame
	loc.set_language("vi")
	return e


func test_screen_result() -> Array:
	var e: Array = []
	_save.set_v("bb_best", {})
	_save.set_v("bb_cards", [])
	var n: Control = await _open({"mode": "e", "play": true})
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var guard := 0
	while not bool(n.s["over"]) and guard < 3000:
		n.s["hand"] = n.s["hand"]
		var mv = BL.moves(n.s)
		if mv.is_empty():
			break
		var m: Array = mv[rng.randi() % mv.size()]
		n.place(int(m[0]), int(m[1]), int(m[2]))
		guard += 1
	await process_frame
	var bs: Variant = _save.get_v("bb_best", {})
	if not (bs is Dictionary) or int((bs as Dictionary).get("e", 0)) < 1:
		e.append("best score was not saved: %s" % str(bs))
	var cards: Variant = _save.get_v("bb_cards", [])
	var expect = BL.cards_open(int(n.s["score"]))
	if not (cards is Array) or (cards as Array).size() != expect:
		e.append("cards saved %s, expected %d" % [str(cards), expect])
	if not bool(n._over):
		e.append("screen did not reach the result")
	if not bool(n.call("_buttons_ok")):
		e.append("a result button is smaller than 56 px")
	n.queue_free()
	await process_frame
	return e
