extends SceneTree
## Headless tests for "Dat vao dong thoi gian" (src/core/timeline_twist.gd, src/ui/timeline_twist.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/timeline_twist_tests.gd --quit-after 3000
## Non-zero exit code on failure.

var TT: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	TT = load("res://src/core/timeline_twist.gd")
	var tests: Array[Callable] = [
		test_deck, test_fits_and_ties, test_sizes, test_no_duplicates, test_deterministic, test_wrong_returns_to_deck,
		test_always_ends, test_bot_levels, test_bot_empty, test_summary, test_ui_keys, test_screen_flow,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _c(id: String, y: int) -> Dictionary:
	return {"id": id, "year": y, "title": {"vi": id, "en": id}, "why": {"vi": "x", "en": "x"}}


func test_deck() -> Array:
	var e: Array = []
	var cs: Array = TT.cards()
	if cs.size() < 25:
		e.append("deck too small: %d" % cs.size())
	var today: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/today.json"))
	var by: Dictionary = {}
	for ev in today["events"]:
		by[str(ev["id"])] = ev
	for c in cs:
		var ev: Dictionary = by.get(c["id"], {})
		if ev.is_empty() or str(ev["kind"]) != "true" or int(ev["y"]) != int(c["year"]):
			e.append("card not backed by a verified today.json event: %s" % c["id"])
		for l in ["vi", "en"]:
			if str(c["title"][l]) == "" or str(c["why"][l]) == "":
				e.append("empty text in %s" % c["id"])
		if str(c["title"]["vi"]).contains(str(c["year"])):
			e.append("title leaks the year: %s" % c["id"])
	return e


func test_fits_and_ties() -> Array:
	var e: Array = []
	var row := [_c("a", 1900), _c("b", 1945), _c("c", 1945), _c("d", 1975)]
	var exp := {1800: [0], 1900: [0, 1], 1920: [1], 1945: [1, 2, 3], 1960: [3], 1975: [3, 4], 2000: [4]}
	for y in exp:
		if TT.valid_gaps(row, int(y)) != Array(exp[y], TYPE_INT, "", null):
			e.append("year %d gaps %s expected %s" % [y, TT.valid_gaps(row, int(y)), exp[y]])
	if TT.fits(row, 1920, -1) or TT.fits(row, 1920, 5):
		e.append("out of range gap accepted")
	if TT.valid_gaps([], 1900) != Array([0], TYPE_INT, "", null):
		e.append("empty row must have gap 0")
	var s: Dictionary = TT.new_game(1, TT.MODE_DUO)
	if not TT.place(s, 99).is_empty() or not TT.place(s, -1).is_empty():
		e.append("invalid gap must return {}")
	return e


func test_sizes() -> Array:
	var e: Array = []
	var total: int = TT.cards().size()
	var s: Dictionary = TT.new_game(7)
	if TT.hand_size(s, 0) != 5 or TT.hand_size(s, 1) != 5:
		e.append("hands must be 5")
	if (s["row"] as Array).size() != 1:
		e.append("row starts with one card")
	if (s["deck"] as Array).size() + 11 != total:
		e.append("deck size wrong")
	var tiny: Dictionary = TT.new_game(3, TT.MODE_SOLO, TT.NORMAL, 5, [_c("a", 1), _c("b", 2), _c("c", 3)])
	if TT.hand_size(tiny, 0) != 1 or TT.hand_size(tiny, 1) != 1:
		e.append("small pool should shrink hands to 1, got %d" % TT.hand_size(tiny, 0))
	var none: Dictionary = TT.new_game(3, TT.MODE_SOLO, TT.NORMAL, 5, [_c("a", 1)])
	if not TT.over(none):
		e.append("one-card pool: game should be over at once")
	return e


func _ids(s: Dictionary) -> Array:
	var out: Array = []
	for k in ["row", "deck"]:
		for c in s[k]:
			out.append(c["id"])
	for h in s["hands"]:
		for c in h:
			out.append(c["id"])
	return out


func test_no_duplicates() -> Array:
	var e: Array = []
	for seed_v in range(1, 30):
		var s: Dictionary = TT.new_game(seed_v, TT.MODE_SOLO, TT.NORMAL)
		var n: int = TT.cards().size()
		var guard := 0
		while not TT.over(s) and guard < 400:
			guard += 1
			TT.place(s, TT.bot_gap(s))
			var ids := _ids(s)
			var seen: Dictionary = {}
			for i in ids:
				if seen.has(i):
					e.append("duplicate card %s (seed %d)" % [i, seed_v])
					return e
				seen[i] = true
			if ids.size() != n:
				e.append("card count changed %d != %d" % [ids.size(), n])
				return e
			var row: Array = s["row"]
			for i in range(1, row.size()):
				if int(row[i - 1]["year"]) > int(row[i]["year"]):
					e.append("row not sorted (seed %d)" % seed_v)
					return e
	return e


func test_deterministic() -> Array:
	var e: Array = []
	var a: Dictionary = TT.new_game(42, TT.MODE_SOLO, TT.HARD)
	var b: Dictionary = TT.new_game(42, TT.MODE_SOLO, TT.HARD)
	for i in 30:
		if TT.over(a):
			break
		var ga: int = TT.bot_gap(a)
		var gb: int = TT.bot_gap(b)
		if ga != gb:
			e.append("bot differs for same seed")
		TT.place(a, ga)
		TT.place(b, gb)
	if _ids(a) != _ids(b):
		e.append("same seed, different state")
	if _ids(TT.new_game(1)) == _ids(TT.new_game(2)):
		e.append("different seeds should differ")
	return e


func test_wrong_returns_to_deck() -> Array:
	var e: Array = []
	var s: Dictionary = TT.new_game(5, TT.MODE_DUO)
	var card: Dictionary = TT.current_card(s)
	var wrong := -1
	for g in (s["row"] as Array).size() + 1:
		if not TT.fits(s["row"], int(card["year"]), g):
			wrong = g
	if wrong < 0:
		return e   # nothing wrong possible with a 1-card row of equal year (not the case for real data)
	var deck_n: int = (s["deck"] as Array).size()
	var r: Dictionary = TT.place(s, wrong)
	if bool(r["ok"]):
		e.append("expected a wrong placement")
	if TT.hand_size(s, 0) != 5 or (s["deck"] as Array).size() != deck_n:
		e.append("wrong placement must keep hand and deck sizes")
	if (s["row"] as Array).size() != 1:
		e.append("wrong card must not join the row")
	if (s["deck"] as Array).back()["id"] != card["id"]:
		e.append("wrong card should be at the bottom of the deck")
	if int(s["turn"]) != 1:
		e.append("turn should pass")
	var ok_s: Dictionary = TT.new_game(5, TT.MODE_DUO)
	var good: int = TT.valid_gaps(ok_s["row"], int(TT.current_card(ok_s)["year"]))[0]
	var r2: Dictionary = TT.place(ok_s, good)
	if not bool(r2["ok"]) or TT.hand_size(ok_s, 0) != 4 or (ok_s["row"] as Array).size() != 2:
		e.append("right placement should shrink the hand and grow the row")
	return e


func test_always_ends() -> Array:
	var e: Array = []
	# a hopeless player (always gap 0) against every bot level, many seeds: must end within the round cap
	for lvl in TT.LEVELS:
		for seed_v in range(1, 25):
			var s: Dictionary = TT.new_game(seed_v, TT.MODE_SOLO, lvl)
			var n := 0
			while not TT.over(s) and n < 1000:
				n += 1
				TT.place(s, 0 if int(s["turn"]) == 0 else TT.bot_gap(s))
			if not TT.over(s):
				e.append("game did not end (%s, seed %d)" % [lvl, seed_v])
			elif n > TT.MAX_ROUNDS * 2:
				e.append("game ran past the cap: %d" % n)
	# tie at the cap: nobody wins
	var t: Dictionary = TT.new_game(1, TT.MODE_DUO)
	t["round"] = TT.MAX_ROUNDS - 1
	t["turn"] = 1
	var card: Dictionary = TT.current_card(t)
	var bad := -1
	for g in (t["row"] as Array).size() + 1:
		if not TT.fits(t["row"], int(card["year"]), g):
			bad = g
	if bad >= 0:
		TT.place(t, bad)
		if not TT.over(t) or TT.winner(t) != -1:
			e.append("equal hands at the cap should be a draw")
	# win by emptying the hand
	var w: Dictionary = TT.new_game(9, TT.MODE_DUO, TT.NORMAL, 1)
	TT.place(w, TT.valid_gaps(w["row"], int(TT.current_card(w)["year"]))[0])
	if not TT.over(w) or TT.winner(w) != 0:
		e.append("emptying the hand must win")
	if not TT.place(w, 0).is_empty():
		e.append("no moves after the end")
	return e


func test_bot_levels() -> Array:
	var e: Array = []
	var rates: Dictionary = {}
	for lvl in TT.LEVELS:
		var good := 0
		var total := 0
		for seed_v in range(1, 40):
			var s: Dictionary = TT.new_game(seed_v, TT.MODE_SOLO, lvl)
			TT.place(s, TT.valid_gaps(s["row"], int(TT.current_card(s)["year"]))[0])   # human turn
			for i in 6:
				if TT.over(s) or int(s["turn"]) != 1:
					break
				var g: int = TT.bot_gap(s)
				if g < 0 or g > (s["row"] as Array).size():
					e.append("bot gap out of range")
				var r: Dictionary = TT.place(s, g)
				total += 1
				good += 1 if bool(r["ok"]) else 0
				if not TT.over(s):
					TT.place(s, TT.valid_gaps(s["row"], int(TT.current_card(s)["year"]))[0])
		rates[lvl] = float(good) / maxf(total, 1)
	if not (rates[TT.EASY] < rates[TT.NORMAL] and rates[TT.NORMAL] < rates[TT.HARD] + 0.02):
		e.append("bot skill should rise with level: %s" % rates)
	if rates[TT.EASY] > 0.8:
		e.append("easy bot too good: %s" % rates[TT.EASY])
	if rates[TT.HARD] < 0.7:
		e.append("hard bot too weak: %s" % rates[TT.HARD])
	return e


func test_bot_empty() -> Array:
	var e: Array = []
	for lvl in TT.LEVELS:
		var s: Dictionary = TT.new_game(1, TT.MODE_SOLO, lvl, 5, [])
		s["turn"] = 1
		s["deck"] = []
		var g: int = TT.bot_gap(s)
		if g < 0 or g > (s["row"] as Array).size():
			e.append("bot gap invalid with empty deck")
		var empty := {"mode": TT.MODE_SOLO, "level": lvl, "players": 2, "hands": [[], []], "row": [], "deck": [], "turn": 1,
			"round": 0, "seen": {}, "rng": 5, "log": [], "over": false, "winner": -1}
		if TT.bot_gap(empty) != 0:
			e.append("bot with no card must return 0")
		if not TT.place(empty, 0).is_empty():
			e.append("place with no card must return {}")
		# empty deck + wrong guess: the card comes straight back
		var s2: Dictionary = TT.new_game(2, TT.MODE_DUO, lvl, 3)
		s2["deck"] = []
		var c: Dictionary = TT.current_card(s2)
		for g2 in (s2["row"] as Array).size() + 1:
			if not TT.fits(s2["row"], int(c["year"]), g2):
				TT.place(s2, g2)
				if TT.hand_size(s2, 0) != 3:
					e.append("empty deck: hand must stay full")
				break
	return e


func test_summary() -> Array:
	var e: Array = []
	var s: Dictionary = TT.new_game(11, TT.MODE_SOLO, TT.EASY)
	var n := 0
	while not TT.over(s) and n < 500:
		n += 1
		TT.place(s, TT.bot_gap(s))
	var rev: Array = TT.revealed(s)
	if rev.size() < (s["row"] as Array).size():
		e.append("summary must include the row")
	for i in range(1, rev.size()):
		if int(rev[i - 1]["year"]) > int(rev[i]["year"]):
			e.append("summary not sorted")
	for c in rev:
		if str(c["why"]["vi"]) == "":
			e.append("summary card without why")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/timeline_twist.json"))
	for k in d:
		if not str(k).begins_with("tt_"):
			e.append("key without tt_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/timeline_twist.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(tt_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["tt_btn", "tt_title", "tt_menu_title", "tt_blurb", "tt_level_easy", "tt_level_normal", "tt_level_hard",
			"tt_level_help_easy", "tt_level_help_normal", "tt_level_help_hard"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	if src.contains("_process"):
		e.append("screen must not use _process")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/timeline_twist.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _buttons(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_buttons(c))
	return out


func test_screen_flow() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	if n.get("_phase") != "setup":
		e.append("should start on setup")
	n.call("show_setup")
	await process_frame
	n.queue_free()
	await process_frame
	# full solo game through the screen, tapping the first right gap, bot replies via Continue
	n = await _open({"mode": "solo", "level": "hard", "seed": 3})
	var guard := 0
	while n.get("_phase") != "summary" and guard < 400:
		guard += 1
		var ph: String = n.get("_phase")
		if ph == "place":
			var gaps: Array = n.get("_gap_btns")
			if gaps.size() != (n.get("_s")["row"] as Array).size() + 1:
				e.append("one gap button per slot expected")
				break
			for b: Button in gaps:
				if b.custom_minimum_size.x < 56 or b.custom_minimum_size.y < 56:
					e.append("gap button under 56 px")
					break
			var s: Dictionary = n.get("_s")
			var g: int = TT.valid_gaps(s["row"], int(TT.current_card(s)["year"]))[0]
			(gaps[g] as Button).pressed.emit()
		elif ph == "result":
			var cb: Button = n.get("_continue_btn")
			if cb == null or cb.custom_minimum_size.y < 56:
				e.append("continue button missing or small")
				break
			cb.pressed.emit()
		await process_frame
	if n.get("_phase") != "summary":
		e.append("solo game never reached the summary")
	for b: Button in _buttons(n):
		if b.custom_minimum_size.y < 56 and b.text != "":
			e.append("small button %s" % b.text)
	n.queue_free()
	await process_frame
	# hot-seat opens and a keyboard-style press works on the middle gap
	n = await _open({"mode": "duo", "seed": 4})
	var focus_ok: bool = (n.get("_gap_btns") as Array).size() > 0
	if not focus_ok:
		e.append("duo: no gaps")
	n.call("place_at", 0)
	await process_frame
	if n.get("_phase") != "result":
		e.append("duo: placing should show a result")
	n.call("place_at", 0)   # ignored during the result phase
	n.queue_free()
	await process_frame
	return e
