extends SceneTree
## Headless tests for "Ten xua, ten nay" (src/core/old_names.gd, src/data/old_names.json, src/ui/old_names.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/old_names_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var ON: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	ON = load("res://src/core/old_names.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_on_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_valid, test_ui_keys, test_era_coverage, test_now_text, test_quiz_rounds,
		test_quiz_deterministic, test_known_last, test_match, test_pin_pool, test_exposed,
		test_screen_home_browse, test_screen_quiz, test_screen_match, test_screen_pin,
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


func test_counts() -> Array:
	var e: Array = []
	if ON.items().size() < 40:
		e.append("only %d names" % ON.items().size())
	if ON.quizzable().size() < 25:
		e.append("only %d quiz names" % ON.quizzable().size())
	if ON.pin_pool().size() < 8:
		e.append("only %d pin rounds" % ON.pin_pool().size())
	return e


func test_valid() -> Array:
	var e: Array = ON.problems(ON.data(), ON.place_ids())
	# the checker itself must notice a broken item
	var bad: Dictionary = ON.data().duplicate(true)
	(bad["items"] as Array)[0]["prov"] = "nowhere"
	if ON.problems(bad).is_empty():
		e.append("problems() missed an unknown province")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/old_names.json"))
	for k in d:
		if not str(k).begins_with("on_"):
			e.append("key without on_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/old_names.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(on_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not d.has(key):
			e.append("screen uses missing key %s" % key)
	return e


func test_era_coverage() -> Array:
	var e: Array = []
	for era: Dictionary in ON.eras():
		if ON.of_era(str(era["id"])).is_empty():
			e.append("era %s has no names" % era["id"])
	for era_id in ["ancient", "north", "dynastic", "colonial"]:
		if ON.quizzable(era_id).size() < 2:
			e.append("era %s has fewer than 2 quiz names" % era_id)
	return e


func test_now_text() -> Array:
	var e: Array = []
	var hoi_an: Dictionary = ON.item("faifo")
	if ON.now_text(hoi_an, "vi") != "Hội An, Đà Nẵng":
		e.append("faifo today: %s" % ON.now_text(hoi_an, "vi"))
	if ON.now_text(ON.item("thang_long"), "en") != "Hanoi":
		e.append("thang long today: %s" % ON.now_text(ON.item("thang_long"), "en"))
	if ON.now_text(ON.item("phu_xuan"), "vi") != "Huế":
		e.append("phu xuan today: %s" % ON.now_text(ON.item("phu_xuan"), "vi"))
	if ON.now_text(ON.item("vijaya"), "vi") != "thành Đồ Bàn, Gia Lai":
		e.append("vijaya today: %s" % ON.now_text(ON.item("vijaya"), "vi"))
	return e


func test_quiz_rounds() -> Array:
	var e: Array = []
	for r: Dictionary in ON.quiz_session(5, 100):
		var opts: Array = r["options"]
		if opts.size() != 4:
			e.append("%s has %d options" % [r["item"]["id"], opts.size()])
			continue
		var oks := 0
		var texts := {}
		var provs := {}
		for o: Dictionary in opts:
			if o["ok"]:
				oks += 1
				if o["prov"] != r["item"]["prov"]:
					e.append("%s: right option has another province" % r["item"]["id"])
			texts[o["text"]["vi"]] = true
			provs[o["prov"]] = true
		if oks != 1:
			e.append("%s has %d right options" % [r["item"]["id"], oks])
		if texts.size() != 4 or provs.size() != 4:
			e.append("%s has duplicate options" % r["item"]["id"])
	if ON.quiz_session(5, 100).size() != ON.quizzable().size():
		e.append("a session should cover every quiz name when n is large")
	for r: Dictionary in ON.quiz_session(6, 8, "north"):
		if r["item"]["era"] != "north":
			e.append("era filter ignored")
	return e


func test_quiz_deterministic() -> Array:
	var e: Array = []
	var a: Array = ON.quiz_session(9, 8)
	var b: Array = ON.quiz_session(9, 8)
	for i in a.size():
		if a[i]["item"]["id"] != b[i]["item"]["id"]:
			e.append("same seed, different order")
			break
		for k in 4:
			if a[i]["options"][k]["text"]["vi"] != b[i]["options"][k]["text"]["vi"]:
				e.append("same seed, different options")
				return e
	return e


func test_known_last() -> Array:
	var e: Array = []
	var known := {}
	var first: Array = ON.quiz_session(3, 5)
	for r: Dictionary in first:
		known[str(r["item"]["id"])] = true
	var second: Array = ON.quiz_session(3, 8, "", known)
	for r: Dictionary in second:
		if known.has(str(r["item"]["id"])):
			e.append("a known name came before fresh ones")
	return e


func test_match() -> Array:
	var e: Array = []
	var m: Dictionary = ON.match_session(4, 5)
	var its: Array = m["items"]
	if its.size() != 5:
		e.append("match set has %d items" % its.size())
	var provs := {}
	for it: Dictionary in its:
		provs[it["prov"]] = true
	if provs.size() != its.size():
		e.append("two items share a province")
	if (m["left"] as Array).size() != 5 or (m["right"] as Array).size() != 5:
		e.append("columns wrong size")
	if not ON.is_pair(2, 2) or ON.is_pair(1, 2):
		e.append("is_pair wrong")
	return e


func test_pin_pool() -> Array:
	var e: Array = []
	var pool: Array = ON.pin_pool()
	for r: Dictionary in pool:
		if float(r["lat"]) < 8.0 or float(r["lat"]) > 24.0 or float(r["lon"]) < 102.0 or float(r["lon"]) > 110.0:
			e.append("%s: coordinates outside Vietnam" % r["id"])
	var s: Array = ON.pin_session(2, 20)
	var spots := {}
	for r: Dictionary in s:
		if spots.has(r["place"]):
			e.append("spot %s asked twice" % r["place"])
		spots[r["place"]] = true
	return e


func test_exposed() -> Array:
	var e: Array = []
	var n := 0
	for it: Dictionary in ON.items():
		if ON.exposed(it):
			n += 1
	if n < 8:
		e.append("only %d names flagged as exposed to the 2025 merger" % n)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/old_names.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_home_browse() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	n.call("set_era", "north")
	await process_frame
	n.call("show_browse")
	await process_frame
	if n.get("mode") != "browse":
		e.append("browse not shown")
	n.queue_free()
	await process_frame
	return e


func test_screen_quiz() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "quiz", "seed": 11, "n": 3})
	var runs0 := int(_save.get_v("on_runs", 0))
	for i in 3:
		var r: Dictionary = n.rounds[i]
		var opts: Array = r["options"]
		var good := 0
		var bad := 0
		for k in opts.size():
			if opts[k]["ok"]:
				good = k
			else:
				bad = k
		if i == 0:
			if n.choose(bad):
				e.append("wrong option accepted")
			await process_frame
			await process_frame
			n.advance()
			continue
		if not n.choose(good):
			e.append("right option rejected")
		await process_frame
		await process_frame
		n.advance()
	if not n.get("finished"):
		e.append("quiz did not finish")
	if int(n.get("clean")) != 2:
		e.append("clean count %d" % int(n.get("clean")))
	if int(_save.get_v("on_runs", 0)) != runs0 + 1:
		e.append("run not counted")
	if (_save.get_v("on_known", {}) as Dictionary).size() != 2:
		e.append("known map has %d" % (_save.get_v("on_known", {}) as Dictionary).size())
	n.queue_free()
	await process_frame
	return e


func test_screen_match() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "match", "seed": 7, "n": 4})
	var left: Array = n.mset["left"]
	var wrong: int = -1
	for x in n.mset["right"]:
		if int(x) != int(left[0]):
			wrong = int(x)
	n.pick("l", int(left[0]))
	if n.pick("r", wrong):
		e.append("wrong pair accepted")
	for i in left:
		n.pick("l", int(i))
		if not n.pick("r", int(i)):
			e.append("right pair rejected")
	if not n.get("finished"):
		e.append("match did not finish")
	if int(n.get("mistakes")) != 1:
		e.append("mistakes %d" % int(n.get("mistakes")))
	n.queue_free()
	await process_frame
	return e


func test_screen_pin() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "pin", "seed": 3, "n": 2})
	await process_frame
	await process_frame
	if n.confirm() != {}:
		e.append("confirm without a pin accepted")
	var layer: Control = n.get("_layer")
	var r: Dictionary = n.rounds[0]
	var mg: GDScript = load("res://src/core/mapquiz_gen.gd")
	var sz: Vector2 = layer.size if layer.size.x > 10.0 else Vector2(430, 430)
	if not n.place_pin(mg.project(r["lat"], r["lon"], sz)):
		e.append("pin refused")
	var res: Dictionary = n.confirm()
	if res.is_empty() or int(res["stars"]) < 2:
		e.append("pin on the exact spot scored %s" % str(res))
	n.next_pin()
	await process_frame
	n.place_pin(Vector2(5, 5))
	var res2: Dictionary = n.confirm()
	if res2.is_empty():
		e.append("second pin not scored")
	n.next_pin()
	if not n.get("finished"):
		e.append("pin session did not finish")
	n.queue_free()
	await process_frame
	return e
