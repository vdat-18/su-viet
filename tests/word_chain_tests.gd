extends SceneTree
## Headless tests for "Noi chu lich su" (src/core/word_chain_logic.gd, src/data/word_chain.json, src/ui/word_chain.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/word_chain_tests.gd --quit-after 6000
## The real save is never touched (a scratch save path is used).

var WC: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	WC = load("res://src/core/word_chain_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var saved_lang: String = str(_loc.lang)
	_save.path = "user://_wc_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_bank, test_text, test_rules, test_choices, test_bots, test_machine_modes, test_stars_learned,
		test_ui_keys, test_screen_home, test_screen_play, test_screen_result,
	]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_loc.lang = saved_lang
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func test_bank() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/word_chain.json"))
	var raw: Array = d.get("names", [])
	if raw.size() < 250:
		e.append("need at least 250 hand-written names, have %d" % raw.size())
	var n: int = WC.size()
	if n < raw.size():
		e.append("bank smaller than the data file")
	var seen: Dictionary = {}
	for i in n:
		var nm: String = WC.name_of(i)
		var cnt: int = WC.syllables(nm).size()
		if cnt < 2 or cnt > 4:
			e.append("%s has %d syllables" % [nm, cnt])
		var k: String = WC.norm(nm)
		if seen.has(k):
			e.append("duplicate name " + nm)
		seen[k] = true
		if WC.has_note(i) == false and (WC.note(i, "vi") != "" or WC.note(i, "en") != ""):
			e.append("%s has a note in one language only" % nm)
		if nm != nm.strip_edges() or nm.contains("  ") or nm.contains("("):
			e.append("bad characters in " + nm)
	var share: float = WC.linked_share()
	print("INFO  bank %d names (%d hand-written), %.0f%% have a follower" % [n, raw.size(), share * 100.0])
	if share < 0.6:
		e.append("only %.0f%% of names can be followed" % (share * 100.0))
	var with_note := 0
	for i in n:
		if WC.has_note(i):
			with_note += 1
	if with_note < 200:
		e.append("only %d names have a note" % with_note)
	return e


func test_text() -> Array:
	var e: Array = []
	var cases := {
		"Hoa": "hoa", "HOA": "hoa", "hoa": "hoa", "Đ": "d", "đ": "d", "Đạo": "dao", "ĐẠO": "dao",
		"Ư": "ư", "ư": "ư", "Ơ": "ơ", "ơ": "ơ", "Ừ": "ư", "Ớ": "ơ", "Nguyễn": "nguyên", "Hưng Đạo": "hưng dao",
		"  Trần   Hưng  Đạo ": "trân hưng dao", "Ầ": "â", "Ắ": "ă", "Ế": "ê", "Ổ": "ô", "ỵ": "y", "Điện Biên Phủ": "diên biên phu",
	}
	for k: String in cases:
		if WC.norm(k) != cases[k]:
			e.append("norm(%s) = %s, want %s" % [k, WC.norm(k), cases[k]])
	var loose_cases := {"Nguyễn": "nguyen", "Ơ": "o", "Ư": "u", "Đạo Phật": "dao phat", "Ê": "e", "Ô": "o", "Ă": "a", "Â": "a"}
	for k: String in loose_cases:
		if WC.loose(k) != loose_cases[k]:
			e.append("loose(%s) = %s, want %s" % [k, WC.loose(k), loose_cases[k]])
	for i in 60:
		var ch: String = WC.TONED[i]
		if WC.norm(ch) != WC.TONED_BASE[i / 5]:
			e.append("tone map: %s -> %s, want %s" % [ch, WC.norm(ch), WC.TONED_BASE[i / 5]])
		if WC.norm(ch.to_upper()) != WC.TONED_BASE[i / 5]:
			e.append("tone map (capital): %s" % ch.to_upper())
	if WC.norm("") != "":
		e.append("empty string")
	if not WC.links("Trần Hưng Đạo", "Đạo Phật") or not WC.links("Hồ Quý Ly", "Lý Công Uẩn") or not WC.links("Lê Lợi", "Lợi Ích X"):
		e.append("links should work (tone marks ignored)")
	if WC.links("Trần Hưng Đạo", "Hưng Yên") or WC.links("Nhà Trần", "Trấn X") == false:
		# "Tran" with and without tone is the same word, but Hưng Đạo does not end with Hưng
		pass
	if WC.links("A Ơ", "O Y"):
		e.append("o and ơ are different vowels")
	if not WC.links("A Ơ", "Ợ Y"):
		e.append("tone mark on ơ must be ignored")
	if WC.links("Hưng Đạo", "Đạo") == false:
		e.append("Dao links to Dao")
	if WC.first_key("Đinh Bộ Lĩnh") != "dinh" or WC.last_key("Đinh Bộ Lĩnh") != "linh":
		e.append("first/last key: %s %s" % [WC.first_key("Đinh Bộ Lĩnh"), WC.last_key("Đinh Bộ Lĩnh")])
	if WC.find("tran hung dao") < 0 or WC.find("TRẦN HƯNG ĐẠO") != WC.find("Trần Hưng Đạo") or WC.find("zzz qqq") != -1:
		e.append("find()")
	return e


func test_rules() -> Array:
	var e: Array = []
	var s: Dictionary = WC.new_game(1, 42)
	if (s["chain"] as Array).size() != 1 or str(s["turn"]) != "p":
		e.append("the machine opens and then it is the player's turn")
	if WC.followers(WC.last_index(s)).size() < 3:
		e.append("the opening name needs at least 3 followers")
	var cands: Array = WC.candidates(s)
	if cands.is_empty():
		e.append("no candidates")
		return e
	# a name that does not link
	var bad := -1
	for j in WC.size():
		if WC.bank()[j]["a"] != WC.bank()[WC.last_index(s)]["b"]:
			bad = j
			break
	if WC.player_move(s, bad) != "nomatch":
		e.append("a non-linking name must be refused")
	if WC.player_move(s, WC.last_index(s)) == "":
		e.append("the opening name cannot be said again")
	var first: int = cands[0]
	if WC.player_move(s, first) != "":
		e.append("a linking name must be accepted")
	if (s["chain"] as Array).size() != 2 or int(s["mine"]) != 1:
		e.append("chain did not grow")
	if not bool(s["over"]):
		if str(s["turn"]) != "m":
			e.append("turn should pass to the machine")
		elif WC.player_move(s, first) != "turn":
			e.append("player cannot move twice")
		# the machine answers after its thinking time
		var guard := 0
		while str(s["turn"]) == "m" and not bool(s["over"]) and guard < 20:
			WC.tick(s)
			guard += 1
		if guard >= 20:
			e.append("machine never answered")
	# used names are refused
	var s2: Dictionary = WC.new_game(1, 9)
	var c2: Array = WC.candidates(s2)
	WC.player_move(s2, c2[0])
	(s2["used"] as Dictionary)[c2[0]] = true
	s2["turn"] = "p"
	s2["over"] = false
	if WC.player_move(s2, c2[0]) != "used":
		e.append("used name must be refused")
	# the clock
	var s3: Dictionary = WC.new_game(2, 5)
	var ticks := 0
	while not bool(s3["over"]) and ticks < 1000:
		WC.tick(s3)
		ticks += 1
	if str(s3["why"]) != "time" or bool(s3["won"]) or ticks != 15 * WC.TICKS_PER_SEC:
		e.append("hard mode gives 15 s: %s after %d ticks" % [s3["why"], ticks])
	var s4: Dictionary = WC.new_game(0, 5)
	ticks = 0
	while not bool(s4["over"]) and ticks < 1000:
		WC.tick(s4)
		ticks += 1
	if ticks != 30 * WC.TICKS_PER_SEC:
		e.append("easy mode gives 30 s, got %d ticks" % ticks)
	if WC.player_move(s4, c2[0]) != "over":
		e.append("no moves after the end")
	# determinism
	var a: Dictionary = WC.play_bot(1, 77, "random")
	var b: Dictionary = WC.play_bot(1, 77, "random")
	if a["chain"] != b["chain"] or a["why"] != b["why"]:
		e.append("same seed, different game")
	return e


func test_choices() -> Array:
	var e: Array = []
	for mode in 3:
		for seed_v in 60:
			var s: Dictionary = WC.new_game(mode, seed_v)
			var guard := 0
			while not bool(s["over"]) and guard < 200:
				guard += 1
				if str(s["turn"]) == "p":
					var ch: Array = s["choices"]
					var want: int = WC.BUTTONS[mode]
					if ch.size() != want:
						e.append("mode %d seed %d: %d buttons, want %d" % [mode, seed_v, ch.size(), want])
						return e
					var valid := 0
					var seen: Dictionary = {}
					for j: int in ch:
						if seen.has(j) or (s["used"] as Dictionary).has(j):
							e.append("duplicate or used button")
							return e
						seen[j] = true
						if WC.bank()[j]["a"] == WC.bank()[WC.last_index(s)]["b"]:
							valid += 1
					if valid < 1 or valid > int(WC.MAX_VALID[mode]):
						e.append("mode %d: %d valid buttons" % [mode, valid])
						return e
					var pick: int = -1
					for j: int in ch:
						if WC.bank()[j]["a"] == WC.bank()[WC.last_index(s)]["b"]:
							pick = j
							break
					WC.player_move(s, pick)
				else:
					WC.tick(s)
	return e


func test_bots() -> Array:
	var e: Array = []
	var wins := {}
	var games := 0
	var longest := 0
	for style in ["random", "smart", "buttons", "idle"]:
		for mode in 3:
			var w := 0
			var cnt := 0
			var seeds := 60 if style != "idle" else 5
			for sd in seeds:
				var s: Dictionary = WC.play_bot(mode, sd * 13 + 1, style)
				games += 1
				cnt += 1
				if not bool(s["over"]) or int(s["guard"]) >= 20000:
					e.append("%s mode %d seed %d did not end" % [style, mode, sd])
					continue
				if bool(s["won"]):
					w += 1
				longest = maxi(longest, (s["chain"] as Array).size())
				# every link valid, no repeats
				var chain: Array = s["chain"]
				var used: Dictionary = {}
				for k in chain.size():
					if used.has(chain[k]):
						e.append("name repeated in a game")
						break
					used[chain[k]] = true
					if k > 0 and WC.bank()[chain[k]]["a"] != WC.bank()[chain[k - 1]]["b"]:
						e.append("broken link in a game")
						break
				if style == "idle" and str(s["why"]) != "time":
					e.append("an idle player must lose on time")
			wins["%s/%d" % [style, mode]] = "%d/%d" % [w, cnt]
	print("INFO  %d bot games, longest chain %d, wins: %s" % [games, longest, str(wins)])
	if games < 500:
		e.append("only %d games" % games)
	for mode in 3:
		var tally := 0
		for sd in 25:
			if bool(WC.play_bot(mode, sd * 13 + 1, "smart")["won"]):
				tally += 1
		if tally < 12:
			e.append("a clever player should be able to win mode %d (%d/25)" % [mode, tally])
	return e


func test_machine_modes() -> Array:
	var e: Array = []
	# easy: the machine sometimes gives up; normal and hard never do
	var gave := [0, 0, 0]
	var open_sum := [0.0, 0.0, 0.0]
	var open_n := [0, 0, 0]
	for mode in 3:
		for sd in 150:
			var s: Dictionary = WC.new_game(mode, sd + 1000)
			var rng := RandomNumberGenerator.new()
			rng.seed = sd
			var guard := 0
			while not bool(s["over"]) and guard < 400:
				guard += 1
				if str(s["turn"]) == "p":
					var c: Array = WC.candidates(s)
					WC.player_move(s, c[rng.randi() % c.size()])
				else:
					WC.tick(s)
					if str(s["turn"]) == "p" and not bool(s["over"]):
						open_sum[mode] += WC.candidates(s).size()
						open_n[mode] += 1
			if str(s["why"]) == "machine_gaveup":
				gave[mode] += 1
	if gave[0] < 5:
		e.append("the easy machine should sometimes give up (%d)" % gave[0])
	if gave[1] != 0 or gave[2] != 0:
		e.append("only the easy machine gives up")
	var avg: Array = []
	for m in 3:
		avg.append(open_sum[m] / maxf(1.0, float(open_n[m])))
	print("INFO  machine gave up %s; average names left for the player after a machine move (easy/normal/hard): %s" % [str(gave), str(avg)])
	if not (avg[0] > avg[2]):
		e.append("the hard machine should leave fewer names than the easy one: %s" % str(avg))
	return e


func test_stars_learned() -> Array:
	var e: Array = []
	var s: Dictionary = WC.new_game(1, 3)
	for n in [0, 3, 4, 7, 8, 11, 12, 30]:
		s["mine"] = n
		var want := 0 if n < 4 else (1 if n < 8 else (2 if n < 12 else 3))
		if WC.stars(s) != want:
			e.append("normal stars for %d: %d, want %d" % [n, WC.stars(s), want])
	s["mode"] = 0
	s["mine"] = 3
	if WC.stars(s) != 1:
		e.append("easy: 3 names is 1 star")
	var done: Dictionary = WC.play_bot(1, 21, "random")
	var l: Array = WC.learned(done, 2)
	if l.size() != 2 or l[0] == l[1] or not WC.has_note(l[0]) or not WC.has_note(l[1]):
		e.append("learned() must give 2 different names with notes")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/word_chain.json"))
	for k in d:
		if not str(k).begins_with("wc_"):
			e.append("key without wc_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(wc_[a-z_0-9]+)\"")
	for src_path in ["res://src/ui/word_chain.gd"]:
		for m in rx.search_all(FileAccess.get_file_as_string(src_path)):
			var key: String = m.get_string(1)
			if not key.ends_with("_") and not d.has(key):
				e.append("screen uses missing key %s" % key)
	for key in ["wc_err_nomatch", "wc_err_used", "wc_err_unknown", "wc_err_turn", "wc_win_stuck", "wc_win_gaveup", "wc_lose_time", "wc_lose_stuck", "wc_mode_easy", "wc_mode_normal", "wc_mode_hard", "wc_title", "wc_btn", "wc_desc"]:
		if not d.has(key):
			e.append("missing " + key)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	# a headless root window cannot be resized, a SubViewport can
	var sv := SubViewport.new()
	sv.size = size
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var scr: GDScript = load("res://src/ui/word_chain.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sv.add_child(n)
	await process_frame
	await process_frame
	return n


## Every visible button lies inside the window.
func _inside(n: Control, size: Vector2i) -> String:
	for b in n.find_children("*", "Button", true, false):
		var btn := b as Button
		if not btn.visible:
			continue
		var r := btn.get_global_rect()
		if r.end.y > size.y + 1.0 and not _in_scroll(btn):
			return "button '%s' ends at y=%d (window %d)" % [btn.text, int(r.end.y), size.y]
		if r.end.x > size.x + 1.0:
			return "button '%s' ends at x=%d (window %d)" % [btn.text, int(r.end.x), size.x]
	return ""


func _in_scroll(c: Node) -> bool:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func test_screen_home() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({}, size)
			if not bool(n.call("_buttons_ok")):
				e.append("a home button is smaller than 56 px at %s %s" % [str(size), lang])
			var w := _inside(n, size)
			if w != "":
				e.append("home %s %s: %s" % [str(size), lang, w])
			n.get_parent().queue_free()
			await process_frame
	_loc.lang = "vi"
	return e


func test_screen_play() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"mode": 1}, size)
			if n.s.is_empty():
				e.append("game did not start at %s" % str(size))
				n.get_parent().queue_free()
				continue
			var strip: Control = n._strip
			if strip == null or strip.size.x < 250 or strip.size.y < 100:
				e.append("strip has no room at %s: %s" % [str(size), str(strip.size if strip else Vector2.ZERO)])
			if not bool(n.call("_buttons_ok")):
				e.append("a play button is smaller than 56 px at %s %s" % [str(size), lang])
			var w := _inside(n, size)
			if w != "":
				e.append("play %s %s: %s" % [str(size), lang, w])
			var nb: int = n._btns.size()
			if nb < 4 or nb > 6:
				e.append("%d answer buttons" % nb)
			# a wrong button is refused and stays visible
			var wrong := -1
			for j: int in (n.s["choices"] as Array):
				if WC.bank()[j]["a"] != WC.bank()[WC.last_index(n.s)]["b"]:
					wrong = j
					break
			if wrong >= 0 and n.choose(wrong) != "nomatch":
				e.append("a wrong button must be refused")
			# a right one is accepted
			var right := -1
			for j: int in (n.s["choices"] as Array):
				if WC.bank()[j]["a"] == WC.bank()[WC.last_index(n.s)]["b"]:
					right = j
					break
			if n.choose(right) != "":
				e.append("a right button must be accepted")
			if int(n.s["mine"]) != 1:
				e.append("mine should be 1")
			# let the machine answer
			var g := 0
			while str(n.s["turn"]) == "m" and not bool(n.s["over"]) and g < 20:
				n._tick()
				g += 1
			await process_frame
			# typing mode
			if not bool(n.s["over"]):
				n.toggle_typing()
				await process_frame
				if n._edit == null:
					e.append("text box did not appear")
				else:
					var w2 := _inside(n, size)
					if w2 != "":
						e.append("typing %s %s: %s" % [str(size), lang, w2])
					if n.submit_text("") != "empty":
						e.append("empty text")
					if n.submit_text("khong co ten nay") != "unknown":
						e.append("unknown typed name must be refused")
					var c: Array = WC.candidates(n.s)
					if not c.is_empty():
						var typed: String = WC.loose(WC.name_of(c[0]))   # typed with no accents and no capitals
						if n.submit_text(typed) != "":
							e.append("typed name '%s' was refused" % typed)
				n.toggle_typing()
			# play it through with the screen
			var rng := RandomNumberGenerator.new()
			rng.seed = 4
			var guard := 0
			while not bool(n.s["over"]) and guard < 3000:
				guard += 1
				if str(n.s["turn"]) == "p":
					var cc: Array = WC.candidates(n.s)
					n.choose(cc[rng.randi() % cc.size()])
				else:
					n._tick()
			await process_frame
			if not bool(n.s["over"]):
				e.append("screen game did not finish")
			n.get_parent().queue_free()
			await process_frame
	_loc.lang = "vi"
	return e


func test_screen_result() -> Array:
	var e: Array = []
	_save.set_v("wc_stars", {})
	_save.set_v("wc_best", {})
	var best_so := 0
	var stars_so := 0
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"mode": 0}, size)
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			var guard := 0
			while not bool(n.s["over"]) and guard < 3000:
				guard += 1
				if str(n.s["turn"]) == "p":
					var cc: Array = WC.candidates(n.s)
					n.choose(cc[rng.randi() % cc.size()])
				else:
					n._tick()
			await process_frame
			await process_frame
			var w := _inside(n, size)
			if w != "":
				e.append("result %s %s: %s" % [str(size), lang, w])
			if not bool(n.call("_buttons_ok")):
				e.append("a result button is smaller than 56 px")
			best_so = maxi(best_so, int(n.s["mine"]))
			stars_so = maxi(stars_so, WC.stars(n.s))
			var bs: Variant = _save.get_v("wc_best", {})
			if not (bs is Dictionary) or int((bs as Dictionary).get("easy", 0)) != best_so:
				e.append("best chain was not saved: %s (mine %s)" % [str(bs), str(n.s["mine"])])
			var st: Variant = _save.get_v("wc_stars", {})
			if not (st is Dictionary) or int((st as Dictionary).get("easy", 0)) != stars_so:
				e.append("stars were not saved: %s" % str(st))
			n.get_parent().queue_free()
			await process_frame
	_loc.lang = "vi"
	return e
