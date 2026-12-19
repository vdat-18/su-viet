extends SceneTree
## Headless tests for "Chơi gì hôm nay?" (src/core/picker_logic.gd, src/data/game_catalog.json, src/ui/game_picker.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/game_picker_tests.gd --quit-after 3000

var PL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	PL = load("res://src/core/picker_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_gp_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_catalog, test_routes_exist, test_titles, test_all_combos, test_seed, test_recent, test_other_picks, test_random, test_screens]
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


func test_catalog() -> Array:
	var e: Array = []
	var items: Array = PL.catalog()
	if items.size() < 60:
		e.append("catalog too small: %d" % items.size())
	var seen := {}
	for it: Dictionary in items:
		if seen.has(it["route"]):
			e.append("duplicate route " + str(it["route"]))
		seen[it["route"]] = true
		if not [2, 5, 15].has(int(it["minutes"])):
			e.append("bad minutes " + str(it["route"]))
		if not ["calm", "action", "think", "creative"].has(it["mood"]) or not ["solo", "family"].has(it["players"]) \
				or not ["kid", "teen", "adult", "all"].has(it["age"]) or not ["game", "learn", "story"].has(it["type"]):
			e.append("bad field in " + str(it["route"]))
		if str(it.get("topic", "")) == "":
			e.append("no topic " + str(it["route"]))
	return e


func test_routes_exist() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/main.gd", FileAccess.READ)
	var src := f.get_as_text()
	var scenes_part := src.substr(src.find("const SCENES"), src.find("}", src.find("const SCENES")) - src.find("const SCENES"))
	for it: Dictionary in PL.catalog():
		if scenes_part.find("\"%s\":" % it["route"]) < 0:
			e.append("route not in SCENES: " + str(it["route"]))
	return e


func test_titles() -> Array:
	var e: Array = []
	var Loc: Node = root.get_node("Loc")
	for lang in ["vi", "en"]:
		Loc.lang = lang
		for it: Dictionary in PL.catalog():
			for k in [str(it["title_key"]), "gp_d_" + str(it["route"])]:
				var t: String = Loc.t(k)
				if t == "" or t == k:
					e.append("missing %s (%s)" % [k, lang])
	Loc.lang = "vi"
	return e


func _combos() -> Array:
	var out: Array = []
	for t in [0, 2, 5, 15]:
		for m in ["", "calm", "action", "think", "creative"]:
			for w in ["", "solo", "family"]:
				out.append({"time": t, "mood": m, "who": w})
	return out


func test_all_combos() -> Array:
	var e: Array = []
	var items: Array = PL.catalog()
	for a: Dictionary in _combos():
		for s in [1, 2, 3]:
			var p: Array = PL.pick(items, a, s)
			var routes := {}
			for it: Dictionary in p:
				routes[it["route"]] = true
			if routes.size() < 3:
				e.append("fewer than 3 picks for %s seed %d" % [str(a), s])
	return e


func test_seed() -> Array:
	var e: Array = []
	var items: Array = PL.catalog()
	var a := {"time": 5, "mood": "think", "who": "solo"}
	var x := _routes(PL.pick(items, a, 42))
	var y := _routes(PL.pick(items, a, 42))
	if x != y:
		e.append("same seed gave different picks")
	var differ := false
	for s in range(1, 20):
		if _routes(PL.pick(items, a, s)) != x:
			differ = true
	if not differ:
		e.append("seed never changes the picks")
	return e


func _routes(p: Array) -> Array:
	var r: Array = []
	for it: Dictionary in p:
		r.append(it["route"])
	return r


func test_recent() -> Array:
	var e: Array = []
	var items: Array = PL.catalog()
	var a := {"time": 5, "mood": "think", "who": "solo"}
	var first := _routes(PL.pick(items, a, 7))
	var again := _routes(PL.pick(items, a, 7, first))
	for r in again:
		if first.has(r):
			e.append("recently played route offered again: " + str(r))
	var rec: Array = PL.push_recent(["a", "b"], "a")
	if rec != ["b", "a"]:
		e.append("push_recent order " + str(rec))
	if PL.recent_routes({"sp_recent": 5, "gp_recent": ["x", 3, "x"]}) != ["x"]:
		e.append("recent_routes should ignore junk")
	return e


func test_other_picks() -> Array:
	var e: Array = []
	var items: Array = PL.catalog()
	var a := {"time": 2, "mood": "calm", "who": "solo"}
	var p1 := _routes(PL.pick(items, a, 1))
	var p2 := _routes(PL.pick(items, a, 2, [], p1))
	if p2.size() < 3:
		e.append("other picks returned < 3")
	for r in p2:
		if p1.has(r):
			e.append("other picks repeated " + str(r))
	# exclude everything: still 3
	var all: Array = []
	for it: Dictionary in items:
		all.append(it["route"])
	if PL.pick(items, a, 1, all, all).size() < 3:
		e.append("excluding everything must still give 3")
	return e


func test_random() -> Array:
	var e: Array = []
	if PL.random_pick(PL.catalog(), 3).size() != 3:
		e.append("random_pick size")
	return e


func _open(size: Vector2i) -> Control:
	root.size = size
	var n: Control = load("res://src/ui/game_picker.gd").new()
	n.set("args", {})
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screens() -> Array:
	var e: Array = []
	var Loc: Node = root.get_node("Loc")
	for lang in ["vi", "en"]:
		Loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open(size)
			for st in 3:
				if not n._buttons_ok():
					e.append("button < 56 px in question %d (%s %s)" % [st, lang, str(size)])
				n.answers[["time", "mood", "who"][st]] = [5, "think", "solo"][st]
				n.step += 1
				n._show()
				await process_frame
			n._compute(true)
			n._show()
			await process_frame
			if n.picks.size() != 3:
				e.append("results need 3 cards (%s %s)" % [lang, str(size)])
			if not n._buttons_ok():
				e.append("button < 56 px in results (%s %s)" % [lang, str(size)])
			n.seed_v += 1
			n._compute(false)
			n._show()
			await process_frame
			n.queue_free()
			await process_frame
	Loc.lang = "vi"
	return e
