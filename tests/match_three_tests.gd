extends SceneTree
## Headless tests for "Ghep ba Su Viet" (src/core/match_logic.gd, src/data/match_three.json, src/ui/match_three.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/match_three_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var MT: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	MT = load("res://src/core/match_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_m3_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_start_boards, test_matching, test_specials, test_rainbow, test_gravity_and_chain, test_shuffle,
		test_first_bot_easy, test_smart_bot_all, test_always_ends, test_determinism, test_cards, test_stars_score,
		test_ui_keys, test_screen_home, test_screen_play, test_screen_card, test_screen_result,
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


## A board from a string of 49 digits (rows of 7), no specials.
func _board(rows: Array, easy := false) -> Dictionary:
	var s: Dictionary = MT.new_game(0, easy, 1)
	var t: Array = []
	for r: String in rows:
		for ch in r:
			t.append(int(ch))
	s["t"] = t
	var sp: Array = []
	sp.resize(49)
	sp.fill(0)
	s["sp"] = sp
	s["card_every"] = 0
	s["norec"] = false
	return s


func test_data() -> Array:
	var e: Array = []
	if MT.level_count() != 12:
		e.append("need 12 levels, have %d" % MT.level_count())
	for i in MT.level_count():
		var lv: Dictionary = MT.levels()[i]
		for k in ["id", "types", "moves", "card_every", "goals", "name", "facts"]:
			if not lv.has(k):
				e.append("level %d lacks %s" % [i, k])
		if str(lv["name"].get("vi", "")) == "" or str(lv["name"].get("en", "")) == "":
			e.append("level %d name" % i)
		var f: Array = lv["facts"]
		if f.is_empty() or f.size() > 2:
			e.append("level %d needs 1-2 facts" % i)
		for x: Dictionary in f:
			if str(x.get("vi", "")) == "" or str(x.get("en", "")) == "":
				e.append("level %d fact lacks a language" % i)
		for g: Dictionary in lv["goals"]:
			if str(g["kind"]) == "collect" and int(g["t"]) >= int(lv["types"]):
				e.append("level %d collects a tile that is not on the board" % i)
	return e


func test_start_boards() -> Array:
	var e: Array = []
	var moves_missing := 0
	for sd in 1500:
		var s: Dictionary = MT.new_game(sd % 12, sd % 2 == 0, sd)
		if not (MT.find_matches(s["t"])["cells"] as Dictionary).is_empty():
			e.append("seed %d starts with a match" % sd)
			break
		if MT.valid_moves(s).is_empty():
			moves_missing += 1
	if moves_missing > 0:
		e.append("%d boards without a legal move" % moves_missing)
	return e


func test_matching() -> Array:
	var e: Array = []
	var s := _board([
		"0120120",
		"1201201",
		"2012012",
		"0120120",
		"1201201",
		"2012012",
		"0120120"])
	if MT.valid_moves(s).size() != 0:
		e.append("a no-move board has moves")
	# build a single move: row 0 = 1 1 2 1 ... swap 2 and 1
	var t: Array = s["t"]
	t[2] = 1
	t[3] = 2   # row 0: 0 1 1 2 0 1 2 -> swapping idx 3 (2) with idx 4? make explicit below
	s = _board([
		"0120120",
		"1201201",
		"2012012",
		"0120120",
		"1201201",
		"2012012",
		"0120120"])
	s["t"][0] = 1
	s["t"][1] = 1
	s["t"][2] = 0
	s["t"][3] = 1   # row 0: 1 1 0 1 ... swap 2,3 -> 1 1 1 0
	s["t"][4] = 2
	var mv: Array = MT.valid_moves(s)
	if not mv.has([2, 3]):
		e.append("swap 2,3 should be legal, got %s" % str(mv))
	var r: Dictionary = MT.swap(s, 0, 1)
	if bool(r["ok"]) or str(r["reason"]) != "nomatch":
		e.append("swap 0,1 makes nothing and must be refused")
	if int(s["moves_left"]) != int(MT.new_game(0, false, 1)["moves_left"]):
		e.append("a refused swap must not cost a move")
	if bool(MT.swap(s, 0, 8)["ok"]):
		e.append("non-neighbours must be refused")
	var left: int = int(s["moves_left"])
	var r2: Dictionary = MT.swap(s, 2, 3)
	if not bool(r2["ok"]) or int(s["moves_left"]) != left - 1:
		e.append("legal swap should work and cost a move")
	if int(s["score"]) < 30:
		e.append("score after a match of 3: %d" % int(s["score"]))
	if (r2["phases"] as Array).is_empty() or not (r2["phases"][0]["clear"] as Array).has(0):
		e.append("first phase should clear the matched tiles")
	return e


func test_specials() -> Array:
	var e: Array = []
	# 4 in a row horizontally by swapping idx 3 (value 0) with idx 10 (below, value 1->?)
	var s := _board([
		"0010123",
		"1203012",
		"2012301",
		"3123012",
		"0231230",
		"1302301",
		"2013123"])
	# row 0: 0 0 1 0 ... swap idx2 (1) with idx 9 (2)?? use direct construction instead
	s["t"][0] = 0
	s["t"][1] = 0
	s["t"][2] = 3
	s["t"][3] = 0
	s["t"][9] = 0     # below idx 2 -> swap 2 and 9 gives 0 0 0 0 in row 0
	var r: Dictionary = MT.swap(s, 2, 9)
	if not bool(r["ok"]):
		e.append("4-in-a-row swap refused")
		return e
	var first: Dictionary = r["phases"][0]
	if (first["spawn"] as Array).size() != 1:
		e.append("a run of 4 should spawn one special tile")
	else:
		var idx: int = first["spawn"][0]
		if int(first["sp"][idx]) == 0 and not (first["clear"] as Array).has(idx):
			pass
		if idx != 2:
			e.append("the special tile should appear on the swapped cell")
		if int(first["pre_sp"][idx]) != 0:
			e.append("pre board should have no specials")
	# a line tile clears a row
	var s2 := _board([
		"0120120",
		"1201201",
		"2012012",
		"0120120",
		"1201201",
		"2012012",
		"0120120"])
	s2["sp"][24] = MT.LINE_H
	s2["t"][24] = 3
	s2["t"][23] = 3
	s2["t"][22] = 3     # row 3: ... three 3s with the line tile in the middle? idx 22,23,24
	var r2: Dictionary = MT.swap(s2, 24, 25) if MT.has_match_at(s2["t"], 24) else {"ok": false}
	# direct: matching without a swap is not possible, so test the expansion with a real swap
	var s3 := _board([
		"0120120",
		"1201201",
		"2012012",
		"0120120",
		"1201201",
		"2012012",
		"0120120"])
	s3["t"][21] = 2
	s3["t"][22] = 2
	s3["t"][23] = 0     # swap idx 23 with 30? set below
	s3["t"][30] = 2     # idx 30 is below idx 23: swap 23,30 -> 2 2 2 in row 3 at 21..23
	s3["sp"][21] = MT.LINE_H
	var r3: Dictionary = MT.swap(s3, 23, 30)
	if not bool(r3["ok"]):
		e.append("setup swap refused")
	else:
		var cl: Array = r3["phases"][0]["clear"]
		for x in 7:
			if not cl.has(21 + x - (21 % 7) + 0 and 21 or 21):
				pass
		var row_ok := true
		for x in 7:
			if not cl.has(3 * 7 + x):
				row_ok = false
		if not row_ok:
			e.append("a horizontal line tile should clear its whole row, cleared %s" % str(cl))
	return e


func test_rainbow() -> Array:
	var e: Array = []
	var s := _board([
		"0120120",
		"1201201",
		"2012012",
		"0120120",
		"1201201",
		"2012012",
		"0120120"])
	s["t"][0] = MT.JOKER
	s["sp"][0] = MT.RAINBOW
	var ones := 0
	for v: int in s["t"]:
		if v == 1:
			ones += 1
	var r: Dictionary = MT.swap(s, 0, 1)    # idx 1 holds type 1
	if not bool(r["ok"]):
		e.append("rainbow swap refused")
		return e
	var cl: Array = r["phases"][0]["clear"]
	if cl.size() != ones + 1:
		e.append("rainbow should clear every tile of the kind: %d vs %d" % [cl.size(), ones + 1])
	if int((s["got"] as Array)[1]) < ones:
		e.append("collected count of tiles cleared by the rainbow")
	# two rainbows clear everything
	var s2 := _board([
		"0120120",
		"1201201",
		"2012012",
		"0120120",
		"1201201",
		"2012012",
		"0120120"])
	s2["t"][0] = MT.JOKER
	s2["sp"][0] = MT.RAINBOW
	s2["t"][1] = MT.JOKER
	s2["sp"][1] = MT.RAINBOW
	var r2: Dictionary = MT.swap(s2, 0, 1)
	if not bool(r2["ok"]) or (r2["phases"][0]["clear"] as Array).size() != 49:
		e.append("two rainbows should clear the board")
	# 5 in a row makes a rainbow
	var s3 := _board([
		"0120120",
		"1201201",
		"2012012",
		"0120120",
		"1201201",
		"2012012",
		"0120120"])
	for x in 5:
		s3["t"][21 + x] = 4
	s3["t"][23] = 0
	s3["t"][30] = 4
	var r3: Dictionary = MT.swap(s3, 23, 30)
	if not bool(r3["ok"]) or (r3["phases"][0]["spawn"] as Array).size() != 1 or int(r3["phases"][0]["sp"][23]) != MT.RAINBOW and int(r3["phases"][0]["sp"][(r3["phases"][0]["spawn"] as Array)[0]]) != MT.RAINBOW:
		e.append("5 in a row should spawn a rainbow tile")
	return e


func test_gravity_and_chain() -> Array:
	var e: Array = []
	for sd in 200:
		var s: Dictionary = MT.new_game(sd % 12, false, 500 + sd)
		var mv: Array = MT.valid_moves(s)
		var r: Dictionary = MT.swap(s, mv[0][0], mv[0][1])
		if not bool(r["ok"]):
			e.append("first legal move refused")
			break
		for v: int in s["t"]:
			if v < 0 or v > 6:
				e.append("empty or bad cell after resolve")
				return e
		if not (MT.find_matches(s["t"])["cells"] as Dictionary).is_empty() and not bool(s["won"]):
			e.append("a match is left standing after the move")
			break
		for ph: Dictionary in r["phases"]:
			if bool(ph.get("shuffle", false)):
				continue
			var from: Array = ph["from"]
			for i in 49:
				if float(from[i]) > float(i / 7):
					e.append("a tile cannot fall upward")
					return e
	return e


func test_shuffle() -> Array:
	var e: Array = []
	var s := _board([
		"0120120",
		"1201201",
		"2012012",
		"0120120",
		"1201201",
		"2012012",
		"0120120"])
	if not MT.valid_moves(s).is_empty():
		e.append("setup: this board has no move")
	MT._make_playable(s)
	if MT.valid_moves(s).is_empty() or not (MT.find_matches(s["t"])["cells"] as Dictionary).is_empty():
		e.append("shuffle must leave a playable board without matches")
	if int(s["shuffles"]) < 1:
		e.append("shuffle not counted")
	return e


func test_first_bot_easy() -> Array:
	var e: Array = []
	var wins := 0
	for sd in 40:
		if bool(MT.play_bot(0, true, 700 + sd, "first", 1.0)["won"]):
			wins += 1
	print("  level 1 easy, first legal move: %d/40" % wins)
	if wins < 36:
		e.append("the dumb bot should clear level 1 easy: %d/40" % wins)
	var wn := 0
	for sd in 40:
		if bool(MT.play_bot(0, false, 800 + sd, "first", 1.0)["won"]):
			wn += 1
	print("  level 1 normal, first legal move: %d/40" % wn)
	if wn < 20:
		e.append("level 1 normal too hard for the dumb bot: %d/40" % wn)
	return e


func test_smart_bot_all() -> Array:
	var e: Array = []
	for i in MT.level_count():
		for easy in [false, true]:
			var wins := 0
			var star3 := 0
			var runs := 20
			for sd in runs:
				var s: Dictionary = MT.play_bot(i, easy, 1000 + sd, "smart", 0.8)
				if bool(s["won"]):
					wins += 1
				if MT.stars(s) == 3:
					star3 += 1
			print("  level %d easy=%s: smart bot wins %d/%d, 3 stars %d" % [i + 1, str(easy), wins, runs, star3])
			if wins < runs * 17 / 20:
				e.append("level %d easy=%s: smart bot won only %d/%d" % [i + 1, str(easy), wins, runs])
	return e


func test_always_ends() -> Array:
	var e: Array = []
	for i in MT.level_count():
		for kind in ["first", "random"]:
			for sd in 12:
				var s: Dictionary = MT.play_bot(i, sd % 2 == 0, sd * 17 + 3, kind, 0.5)
				if not bool(s["finished"]) or int(s["guard"]) >= 400:
					e.append("game did not end: level %d %s seed %d" % [i, kind, sd])
	return e


func test_determinism() -> Array:
	var e: Array = []
	var a: Dictionary = MT.play_bot(5, false, 77, "smart")
	var b: Dictionary = MT.play_bot(5, false, 77, "smart")
	if int(a["score"]) != int(b["score"]) or a["t"] != b["t"] or int(a["moves_left"]) != int(b["moves_left"]):
		e.append("same seed, different game")
	return e


func test_cards() -> Array:
	var e: Array = []
	var data: Node = root.get_node("Data")
	var pool: Array = MT.card_pool(data.quiz)
	print("  card pool: %d of %d quiz questions" % [pool.size(), (data.quiz as Array).size()])
	if pool.size() < 100:
		e.append("card pool too small: %d" % pool.size())
	for q: Dictionary in pool:
		for truth in [true, false]:
			var c: Dictionary = MT.make_card(q, truth, 7)
			var right := str(q["choices"][int(q["answer"])]["vi"])
			var said := str(c["claim"]["vi"])
			if truth != (said == right):
				e.append("card truth mismatch in %s" % str(q.get("id")))
				return e
	# card flow in the logic
	var s: Dictionary = MT.new_game(0, false, 3)
	s["card_every"] = 1
	var mv: Array = MT.valid_moves(s)
	MT.swap(s, mv[0][0], mv[0][1])
	if not bool(s["card_due"]):
		e.append("a card should be due after the move")
	var before := int(s["moves_left"])
	if str(MT.swap(s, 0, 1)["reason"]) != "busy":
		e.append("no swap while the card is open")
	MT.card_done(s, true)
	if int(s["moves_left"]) != before + 2 or bool(s["card_due"]):
		e.append("a right answer gives 2 moves")
	# rescue card at 0 moves
	var s2: Dictionary = MT.new_game(3, false, 5)
	s2["card_every"] = 0
	s2["moves_left"] = 1
	var mv2: Array = MT.valid_moves(s2)
	MT.swap(s2, mv2[0][0], mv2[0][1])
	if not bool(s2["won"]):
		if not bool(s2["card_due"]) or not bool(s2["rescue"]):
			e.append("a rescue card must be offered when the moves run out")
		MT.card_done(s2, false)
		if not bool(s2["finished"]):
			e.append("a wrong rescue answer ends the game")
	return e


func test_stars_score() -> Array:
	var e: Array = []
	var s: Dictionary = {"won": true, "moves_left": 10, "moves_total": 20, "score": 100}
	if MT.stars(s) != 3:
		e.append("50% left = 3 stars")
	s["moves_left"] = 5
	if MT.stars(s) != 2:
		e.append("25% left = 2 stars")
	s["moves_left"] = 1
	if MT.stars(s) != 1:
		e.append("5% left = 1 star")
	s["won"] = false
	if MT.stars(s) != 0:
		e.append("lost = 0 stars")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/match_three.json"))
	for k in d:
		if not str(k).begins_with("m3_"):
			e.append("key without m3_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/match_three.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(m3_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for i in 6:
		if not d.has("m3_tile_%d" % i):
			e.append("missing tile name %d" % i)
	for k in ["m3_title", "m3_btn", "m3_desc"]:
		if not d.has(k):
			e.append("menu string " + k)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/match_three.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("m3_stars", {})
	for lang in ["vi", "en"]:
		root.get_node("Loc").set("lang", lang)
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"fast": true}, size)
			if not bool(n.call("_buttons_ok")):
				e.append("a home button is smaller than 56 px at %s %s" % [str(size), lang])
			if not n.unlocked(0) or n.unlocked(1):
				e.append("only level 1 should be open at the start")
			n.queue_free()
			await process_frame
	root.get_node("Loc").set("lang", "vi")
	return e


func test_screen_play() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		root.get_node("Loc").set("lang", lang)
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"level": 0, "easy": true, "fast": true}, size)
			if n.s.is_empty():
				e.append("level did not start at %s" % str(size))
				n.queue_free()
				continue
			var bd: Control = n._board
			if bd == null or bd.size.x < 250 or bd.size.y < 200:
				e.append("board has no room at %s: %s" % [str(size), str(bd.size if bd else Vector2.ZERO)])
			else:
				var g: Dictionary = bd.geom()
				if float(g["cell"]) < 30.0:
					e.append("cells too small at %s: %s" % [str(size), str(g["cell"])])
				# a tap on the first cell selects it
				var c0: Vector2 = Vector2(float(g["ox"]) + 0.5 * float(g["cell"]), float(g["oy"]) + 0.5 * float(g["cell"]))
				if bd.cell_at(c0) != 0:
					e.append("cell_at wrong")
			var mv: Array = MT.valid_moves(n.s)
			var left := int(n.s["moves_left"])
			if n.try_swap(mv[0][0], mv[0][1]) != "":
				e.append("legal swap refused through the screen")
			if int(n.s["moves_left"]) != left - 1:
				e.append("screen swap did not cost a move")
			if not bool(n.s["finished"]) and not bool(n.s["card_due"]) and n.try_swap(0, 8) != "adjacent":
				e.append("non-neighbours: got " + n.try_swap(0, 8))
			# play a whole game with the smart bot through the screen
			var guard := 0
			while not bool(n.s["finished"]) and guard < 200:
				guard += 1
				if bool(n.s["card_due"]):
					n.answer_card(true)
					n.close_card()
					continue
				var best: Array = MT.best_move(n.s)
				if best.is_empty():
					break
				n.try_swap(best[0], best[1])
			await process_frame
			if not bool(n.s["finished"]):
				e.append("screen game did not finish")
			n.queue_free()
			await process_frame
	root.get_node("Loc").set("lang", "vi")
	return e


func test_screen_card() -> Array:
	var e: Array = []
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		var n: Control = await _open({"level": 2, "fast": true}, size)
		n.s["card_every"] = 1
		var mv: Array = MT.valid_moves(n.s)
		n.try_swap(mv[0][0], mv[0][1])
		await process_frame
		if n._card_panel == null or n._board.visible:
			e.append("card panel not shown at %s" % str(size))
		else:
			if not bool(n.call("_buttons_ok")):
				e.append("card buttons below 56 px at %s" % str(size))
			var truth: bool = bool(n._card["truth"])
			var left := int(n.s["moves_left"])
			if not n.answer_card(truth):
				e.append("the right answer was not accepted")
			if int(n.s["moves_left"]) != left + 2:
				e.append("a right card answer gives 2 moves")
			n.close_card()
			if n._card_panel != null or not n._board.visible:
				e.append("card did not close")
		n.queue_free()
		await process_frame
	return e


func test_screen_result() -> Array:
	var e: Array = []
	_save.set_v("m3_stars", {})
	_save.set_v("m3_best", {})
	var n: Control = await _open({"level": 0, "easy": true, "fast": true})
	var guard := 0
	while not bool(n.s["finished"]) and guard < 200:
		guard += 1
		if bool(n.s["card_due"]):
			n.answer_card(true)
			n.close_card()
			continue
		var best: Array = MT.best_move(n.s)
		n.try_swap(best[0], best[1])
	await process_frame
	var st: Variant = _save.get_v("m3_stars", {})
	if not (st is Dictionary) or int((st as Dictionary).get("e_l1", 0)) < 1:
		e.append("stars were not saved: %s" % str(st))
	var bs: Variant = _save.get_v("m3_best", {})
	if not (bs is Dictionary) or int((bs as Dictionary).get("e_l1", 0)) < 100:
		e.append("best score was not saved: %s" % str(bs))
	if not n.unlocked(1):
		e.append("level 2 should open after a win")
	if not bool(n.call("_buttons_ok")):
		e.append("result buttons below 56 px")
	n.queue_free()
	await process_frame
	return e
