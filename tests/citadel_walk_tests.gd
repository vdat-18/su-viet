extends SceneTree
## Headless tests for "Dao Hoang thanh" (src/core/citadel_logic.gd, src/data/citadel_walk.json, src/ui/citadel_walk.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/citadel_walk_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var CW: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _quizzes: Array = []


func _initialize() -> void:
	await process_frame
	CW = load("res://src/core/citadel_logic.gd")
	_save = root.get_node("Save")
	_quizzes = root.get_node("Data").quiz
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_citadel_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_reach, test_quiz_data, test_quests, test_pickup_hidden, test_bot_all, test_bot_wrong, test_par,
		test_sanitize, test_stars, test_ui_keys, test_screen_home, test_screen_play, test_screen_result,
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
	print("---- %d passed, %d failed (%d fail)" % [_pass, _fail, _fail])
	quit(0 if _fail == 0 else 1)


func test_data() -> Array:
	var e: Array = []
	var rows: Array = CW.data()["map"]
	if rows.size() != CW.H:
		e.append("map needs %d rows" % CW.H)
	for r in rows:
		if str(r).length() != CW.W:
			e.append("row width %d: %s" % [str(r).length(), r])
	if CW.npcs().size() != 6:
		e.append("need 6 villagers")
	var seen := {}
	for n: Dictionary in CW.npcs():
		for k in ["id", "x", "y", "role", "hello", "thanks", "piece", "type", "color"]:
			if not n.has(k):
				e.append("%s lacks %s" % [n.get("id", "?"), k])
		for fld in ["role", "hello", "thanks"]:
			if str(n[fld].get("vi", "")) == "" or str(n[fld].get("en", "")) == "":
				e.append("%s %s needs vi and en" % [n["id"], fld])
		var p: Dictionary = n["piece"]
		if str(p.get("vi", "")) == "" or str(p.get("en", "")) == "" or not ["true", "legend"].has(str(p.get("kind", ""))):
			e.append("%s piece" % n["id"])
		if str(n["type"]) != "quiz" and (not n.has("need") or not n.has("items")):
			e.append("%s needs need and items" % n["id"])
		if not CW.free_cell(int(n["x"]), int(n["y"])) and not CW.walkable_terrain(int(n["x"]), int(n["y"])):
			e.append("%s stands on a blocked cell" % n["id"])
		var key := "%d,%d" % [int(n["x"]), int(n["y"])]
		if seen.has(key):
			e.append("two things at " + key)
		seen[key] = true
	for it: Dictionary in CW.items():
		if not CW.walkable_terrain(int(it["x"]), int(it["y"])) or CW.npc_at(int(it["x"]), int(it["y"])) != "":
			e.append("item %s on a blocked cell" % it["id"])
		if CW.npc(str(it["for"])).is_empty():
			e.append("item %s has no owner" % it["id"])
	for n: Dictionary in CW.npcs():
		for iid in CW.needs_items(str(n["id"])):
			if CW.item(str(iid)).is_empty():
				e.append("missing item " + str(iid))
	if not bool(CW.data().get("check", false)):
		e.append("draft flag check:true missing")
	return e


func test_reach() -> Array:
	var e: Array = []
	var start: Vector2i = CW.pos(CW.new_state())
	if not CW.free_cell(start.x, start.y):
		e.append("start cell blocked")
	for n: Dictionary in CW.npcs():
		var r: Dictionary = CW.path_to_npc(start, str(n["id"]))
		if not bool(r["ok"]):
			e.append("BFS cannot reach villager %s" % n["id"])
		else:
			var last: Vector2i = start if (r["path"] as Array).is_empty() else (r["path"] as Array).back()
			if absi(last.x - int(n["x"])) + absi(last.y - int(n["y"])) != 1:
				e.append("path to %s does not end next to them" % n["id"])
	for it: Dictionary in CW.items():
		if not CW.reachable(start, Vector2i(int(it["x"]), int(it["y"]))):
			e.append("BFS cannot reach item %s" % it["id"])
	# all free cells connected, each path step is adjacent and free
	var d: PackedInt32Array = CW.dist_map(start)
	for y in CW.H:
		for x in CW.W:
			if CW.free_cell(x, y):
				if d[y * CW.W + x] < 0:
					e.append("free cell %d,%d is cut off" % [x, y])
				else:
					var p: Array = CW.path(start, Vector2i(x, y))
					if Vector2i(x, y) != start and p.size() != d[y * CW.W + x]:
						e.append("path length differs from BFS distance at %d,%d" % [x, y])
	# blocked taps
	var s: Dictionary = CW.new_state()
	if bool(CW.plan_tap(s, Vector2i(0, 0))["ok"]):
		e.append("tap on a wall should fail")
	if bool(CW.plan_tap(s, Vector2i(2, 2))["ok"]):
		e.append("tap on the pond should fail")
	return e


func test_quiz_data() -> Array:
	var e: Array = []
	for n: Dictionary in CW.npcs():
		if str(n["type"]) != "quiz":
			continue
		var q: Dictionary = CW.quiz_of(str(n["id"]), _quizzes)
		if q.is_empty():
			e.append("no quiz for %s" % n["id"])
			continue
		var ch: Array = q["choices"]
		var a := int(q["answer"])
		if a < 0 or a >= ch.size():
			e.append("answer index outside the choices for %s" % n["id"])
		elif str(ch[a].get("vi", "")) == "" or str(ch[a].get("en", "")) == "":
			e.append("right choice has no text for %s" % n["id"])
		if ch.size() < 3:
			e.append("too few choices for %s" % n["id"])
	return e


func test_quests() -> Array:
	var e: Array = []
	var s: Dictionary = CW.new_state()
	var r: Dictionary = CW.talk(s, "scholar")
	if str(r["kind"]) != "offer" or int(s["q"]["scholar"]) != 1:
		e.append("first talk should offer the quest")
	if str(CW.talk(s, "scholar")["kind"]) != "need":
		e.append("without the scroll the villager still needs it")
	s["x"] = 3
	s["y"] = 2
	var ev: Array = CW.step_to(s, Vector2i(3, 1))
	if not ev.has("pick:scroll"):
		e.append("stepping on the scroll should pick it up: %s" % str(ev))
	if str(CW.talk(s, "scholar")["kind"]) != "deliver" or int(s["q"]["scholar"]) != 2:
		e.append("delivering should finish the quest")
	if (s["have"] as Array).has("scroll"):
		e.append("delivered item should leave the bag")
	if str(CW.talk(s, "scholar")["kind"]) != "done":
		e.append("finished villager says done")
	# quiz: wrong answer counts, right one finishes
	var g: Dictionary = CW.quiz_of("guard", _quizzes)
	if str(CW.talk(s, "guard")["kind"]) != "quiz":
		e.append("guard asks a question")
	var wrong := (int(g["answer"]) + 1) % (g["choices"] as Array).size()
	if CW.answer(s, "guard", wrong, g) or int(s["wrong"]) != 1 or int(s["q"]["guard"]) == 2:
		e.append("a wrong answer must not finish the quiz")
	if not CW.answer(s, "guard", int(g["answer"]), g) or int(s["q"]["guard"]) != 2:
		e.append("the right answer must finish the quiz")
	return e


func test_pickup_hidden() -> Array:
	var e: Array = []
	var s: Dictionary = CW.new_state()
	s["x"] = 2
	s["y"] = 1
	if CW.step_to(s, Vector2i(3, 1)).has("pick:scroll") or (s["have"] as Array).size() > 0:
		e.append("scroll must stay hidden until the scholar asked for it")
	if CW.item_visible(s, "scroll"):
		e.append("scroll visible too early")
	var m: Dictionary = CW.try_move(s, 0, 0)
	if bool(m["moved"]):
		e.append("zero move must not move")
	# walking into a villager talks, a wall blocks
	s["x"] = 6
	s["y"] = 7
	s["steps"] = 0
	var m2: Dictionary = CW.try_move(s, -1, 0)
	if str(m2["talk"]) != "guard" or int(s["steps"]) != 0:
		e.append("moving into the guard should talk, not step")
	s["y"] = 8
	if bool(CW.try_move(s, 0, 1)["moved"]):
		e.append("cannot walk out through the wall")
	return e


func _bot_run(seed_v: int, p_wrong: float) -> Dictionary:
	var s: Dictionary = CW.new_state()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var guard := 0
	while not CW.finished(s) and guard < 60:
		if not CW.bot_step(s, _quizzes, rng, p_wrong):
			break
		guard += 1
	return s


func test_bot_all() -> Array:
	var e: Array = []
	var s: Dictionary = _bot_run(1, 0.0)
	if not CW.finished(s):
		e.append("bot did not finish all quests: pieces %d" % CW.pieces(s))
	if int(s["steps"]) > 200:
		e.append("bot needs too many steps: %d" % int(s["steps"]))
	if CW.stars(s) != 3:
		e.append("perfect bot should earn 3 stars (steps %d, par %d)" % [int(s["steps"]), CW.par()])
	print("      bot steps: %d (par %d)" % [int(s["steps"]), CW.par()])
	return e


func test_bot_wrong() -> Array:
	var e: Array = []
	for sd in 300:
		var s: Dictionary = _bot_run(sd, 0.6)
		if not CW.finished(s):
			e.append("seed %d did not finish" % sd)
			break
	return e


func test_par() -> Array:
	var e: Array = []
	var s: Dictionary = _bot_run(2, 0.0)
	if int(s["steps"]) * 1.0 > CW.par() * 0.9:
		e.append("par %d leaves no slack over the greedy bot (%d)" % [CW.par(), int(s["steps"])])
	return e


func test_sanitize() -> Array:
	var e: Array = []
	var s: Dictionary = CW.sanitize(null)
	if int(s["steps"]) != 0 or CW.pieces(s) != 0:
		e.append("null should give a new state")
	var raw := {"x": 0, "y": 0, "q": {"guard": 2.0, "zzz": 1, "monk": 9}, "have": ["clay", "nope"], "steps": 12.0}
	var t: Dictionary = CW.sanitize(JSON.parse_string(JSON.stringify(raw)))
	if not CW.free_cell(int(t["x"]), int(t["y"])):
		e.append("sanitize left the player on a blocked cell")
	if int(t["q"]["guard"]) != 2 or int(t["q"]["monk"]) != 2 or t["q"].has("zzz"):
		e.append("quest map not cleaned: %s" % str(t["q"]))
	if (t["have"] as Array) != ["clay"] or int(t["steps"]) != 12:
		e.append("bag or steps wrong: %s" % str(t))
	return e


func test_stars() -> Array:
	var e: Array = []
	var s: Dictionary = _bot_run(3, 0.0)
	s["steps"] = CW.par() + 1
	s["wrong"] = 1
	if CW.stars(s) != 2:
		e.append("slow, 1 wrong => 2 stars")
	s["wrong"] = 9
	if CW.stars(s) != 1:
		e.append("many wrong => 1 star")
	if CW.stars(CW.new_state()) != 0:
		e.append("unfinished => 0 stars")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/citadel_walk.json"))
	if not (d is Dictionary):
		return ["ui json"]
	for k: String in d:
		if not k.begins_with("cwk_"):
			e.append("key without cwk_ prefix: " + k)
		for l in ["vi", "en"]:
			if str(d[k].get(l, "")) == "":
				e.append("%s lacks %s" % [k, l])
	var src := FileAccess.get_file_as_string("res://src/ui/citadel_walk.gd")
	var rx := RegEx.new()
	rx.compile("Loc\\.t\\(\"(cwk_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key " + key)
	for k in ["cwk_title", "cwk_btn", "cwk_desc", "cwk_kind_true", "cwk_kind_legend"]:
		if not d.has(k):
			e.append("missing " + k)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/citadel_walk.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func _each_screen(fn: Callable) -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	var old: String = str(loc.lang)
	for lang in ["vi", "en"]:
		loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			_save.set_v("cwk_state", null)
			e.append_array(await fn.call(size, lang))
	loc.lang = old
	return e


func test_screen_home() -> Array:
	return await _each_screen(func(size: Vector2i, lang: String) -> Array:
		var e: Array = []
		var n: Control = await _open({"easy": true}, size)
		if not bool(n.call("_buttons_ok")):
			e.append("a home button is under 56 px at %s %s" % [str(size), lang])
		n.queue_free()
		await process_frame
		return e)


func test_screen_play() -> Array:
	return await _each_screen(func(size: Vector2i, lang: String) -> Array:
		var e: Array = []
		var n: Control = await _open({"easy": true}, size)
		n.call("_new_game")
		await process_frame
		var bd: Control = n._board
		if bd == null or bd.size.x < 280 or bd.size.y < 130:
			e.append("board has no room at %s: %s" % [str(size), str(bd.size if bd else Vector2.ZERO)])
			n.queue_free()
			return e
		if not bool(n.call("_buttons_ok")):
			e.append("a play button is under 56 px at %s %s" % [str(size), lang])
		# tap the guard: walks next to them, then the dialog opens
		var gcell := Vector2i(5, 7)
		n.tap(gcell)
		for i in 10:
			n._walk_tick()
		await process_frame
		if int(n.s["q"]["guard"]) != 1:
			e.append("tapping the guard did not start the talk at %s %s" % [str(size), lang])
		if not bool(n.call("_buttons_ok")):
			e.append("a dialog button is under 56 px at %s %s" % [str(size), lang])
		# answer the quiz through the screen
		var q: Dictionary = CW.quiz_of("guard", _quizzes)
		n._pick("guard", (int(q["answer"]) + 1) % 4, [])
		await process_frame
		n._pick("guard", int(q["answer"]), [])
		await process_frame
		if int(n.s["q"]["guard"]) != 2:
			e.append("quiz not finished through the screen")
		n._after_dialog()
		await process_frame
		# keyboard-style move
		var x0 := int(n.s["x"])
		n.move_dir(1, 0)
		if int(n.s["x"]) == x0 and CW.free_cell(x0 + 1, int(n.s["y"])):
			e.append("move_dir did not move")
		n._show_file()
		await process_frame
		if not bool(n.call("_buttons_ok")):
			e.append("file button under 56 px")
		n.queue_free()
		await process_frame
		return e)


func test_screen_result() -> Array:
	return await _each_screen(func(size: Vector2i, lang: String) -> Array:
		var e: Array = []
		_save.set_v("cwk_stars", {})
		_save.set_v("cwk_best", {})
		var n: Control = await _open({}, size)
		n.call("_new_game")
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var guard := 0
		while not CW.finished(n.s) and guard < 40:
			CW.bot_step(n.s, _quizzes, rng, 0.0)
			guard += 1
		n._board.s = n.s
		n._after_dialog()
		await process_frame
		var st: Variant = _save.get_v("cwk_stars", {})
		if not (st is Dictionary) or int((st as Dictionary).get("n", 0)) < 1:
			e.append("stars not saved: %s" % str(st))
		var bs: Variant = _save.get_v("cwk_best", {})
		if not (bs is Dictionary) or int((bs as Dictionary).get("n", 0)) < 10:
			e.append("best steps not saved: %s" % str(bs))
		if not bool(n.call("_buttons_ok")):
			e.append("a result button is under 56 px at %s %s" % [str(size), lang])
		n.queue_free()
		await process_frame
		return e)
