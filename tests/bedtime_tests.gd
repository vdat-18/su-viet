extends SceneTree
## Headless tests for "Chuyen ke truoc gio ngu" (src/core/bedtime_logic.gd, src/ui/bedtime.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/bedtime_tests.gd --quit-after 3000

var BL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	BL = load("res://src/core/bedtime_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_bedtime_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_playlists, test_timer_fade, test_position, test_ui_keys, test_screens, test_keep_on, test_pause_no_process]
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


func test_playlists() -> Array:
	var e: Array = []
	var data: Node = root.get_node("Data")
	var ids := {}
	for ep: Dictionary in data.episodes:
		ids[str(ep["id"])] = true
	var seen := {}
	for c: Dictionary in BL.COLLECTIONS:
		if (c["eps"] as Array).is_empty():
			e.append("empty set " + c["id"])
		for id: String in c["eps"]:
			if not ids.has(id):
				e.append("%s: unknown episode %s" % [c["id"], id])
			if seen.has(id):
				e.append("episode in two sets: " + id)
			seen[id] = true
		var tr: Array = BL.build(c["id"], data.episodes)
		if tr.is_empty():
			e.append("no tracks in " + c["id"])
		for t: Dictionary in tr:
			var ep: Dictionary = {}
			for x: Dictionary in data.episodes:
				if x["id"] == t["ep"]:
					ep = x
			if (ep.get(t["kind"], []) as Array).size() <= int(t["i"]):
				e.append("bad track " + str(t))
	if BL.COLLECTIONS.size() != 6:
		e.append("need 6 sets")
	if not BL.build("nope", data.episodes).is_empty():
		e.append("unknown set must be empty")
	return e


func test_timer_fade() -> Array:
	var e: Array = []
	if BL.fade_gain(-1.0) != 1.0 or BL.fade_gain(600.0) != 1.0:
		e.append("full volume expected")
	if BL.fade_gain(0.0) != 0.0:
		e.append("silence at 0")
	var prev := 0.0
	for s in range(0, 61, 5):
		var g: float = BL.fade_gain(float(s))
		if g < prev - 0.0001 or g < 0.0 or g > 1.0:
			e.append("fade not monotonic at %d" % s)
		prev = g
	if BL.dim_alpha(0.0) != 0.0 or BL.dim_alpha(99999.0) > BL.DIM_MAX + 0.001 or BL.dim_alpha(300.0) <= 0.0:
		e.append("dim curve wrong")
	if BL.timer_seconds(15) != 900.0 or BL.timer_seconds(0) != -1.0:
		e.append("timer seconds")
	if BL.clock(61.2) != "1:02" or BL.clock(-3.0) != "0:00":
		e.append("clock " + BL.clock(61.2))
	if BL.read_seconds(0) != BL.READ_MIN or BL.read_seconds(1300) < 100.0:
		e.append("read seconds")
	return e


func test_position() -> Array:
	var e: Array = []
	var data: Node = root.get_node("Data")
	var len_of := func(id: String) -> int: return BL.build(id, data.episodes).size()
	var p: Dictionary = BL.encode_pos("ly_tran", 7)
	var d: Dictionary = BL.decode_pos(p, len_of)
	if d.get("playlist") != "ly_tran" or d.get("index") != 7:
		e.append("round trip " + str(d))
	if int(BL.decode_pos({"playlist": "ly_tran", "index": 99999}, len_of).get("index", -1)) != int(len_of.call("ly_tran")) - 1:
		e.append("index not clamped")
	for bad in [null, {}, "x", {"playlist": "zzz", "index": 1}, 5]:
		if not BL.decode_pos(bad, len_of).is_empty():
			e.append("bad save accepted: " + str(bad))
	# through the screen
	var n: Control = await _open({"playlist": "hai_ba"}, Vector2i(844, 390))
	n.step(1)
	n.step(1)
	var sp: Dictionary = n.saved_pos()
	if sp.get("playlist") != "hai_ba" or sp.get("index") != 2:
		e.append("screen did not save position: " + str(sp))
	n.queue_free()
	await process_frame
	var n2: Control = await _open({}, Vector2i(844, 390))
	if n2.saved_pos().get("index") != 2:
		e.append("home did not see saved position")
	if not n2.in_player == false:
		e.append("home expected")
	n2.start("hai_ba", 2)
	if n2.index != 2:
		e.append("resume index")
	n2.queue_free()
	await process_frame
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/bedtime.json"))
	for k in d:
		if not str(k).begins_with("bt_"):
			e.append("key without bt_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/bedtime.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(bt_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for c: Dictionary in BL.COLLECTIONS:
		if not d.has("bt_c_" + c["id"]):
			e.append("missing set name " + c["id"])
	for k in ["bt_btn", "bt_desc", "bt_title"]:
		if not d.has(k):
			e.append("missing " + k)
	return e


func _open(args: Dictionary, size: Vector2i) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/bedtime.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_preset(Control.PRESET_TOP_LEFT)
	n.position = Vector2.ZERO
	n.size = Vector2(size)
	root.add_child(n)
	n.size = Vector2(size)
	await process_frame
	await process_frame
	return n


func test_screens() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	var old: String = loc.lang
	for lang in ["vi", "en"]:
		loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var h: Control = await _open({}, size)
			if not bool(h.call("_buttons_ok")):
				e.append("home button < 56px %s %s" % [lang, str(size)])
			h.queue_free()
			await process_frame
			var n: Control = await _open({"playlist": "dung_nuoc"}, size)
			if not n.in_player or not n.playing:
				e.append("player not playing %s %s" % [lang, str(size)])
			if not bool(n.call("_buttons_ok")):
				e.append("player button < 56px %s %s" % [lang, str(size)])
			for c in n.get_children():
				pass
			if n._title_l.text == "":
				e.append("empty title")
			var vb: Control = n._play_b
			if vb.get_global_rect().end.y > size.y or vb.size.y < 80:
				e.append("play button off-screen/small %s %s %s %s %s %s" % [lang, str(size), str(vb.get_global_rect()), str(n.size), str(n._title_l.size), str(n._text_l.size)])
			# simulate time: dim grows, no error
			n._process(5.0)
			n._process(5.0)
			n.toggle()
			if n.playing:
				e.append("toggle should pause")
			n.queue_free()
			await process_frame
	loc.lang = old
	return e


func test_keep_on() -> Array:
	var e: Array = []
	var before := DisplayServer.screen_is_kept_on()
	var n: Control = await _open({"playlist": "ly_tran", "keep": true}, Vector2i(844, 390))
	if not n._keep_on:
		e.append("keep-awake not requested")
	n.queue_free()
	await process_frame
	await process_frame
	if DisplayServer.screen_is_kept_on() != before:
		e.append("keep-awake not restored")
	return e


func test_pause_no_process() -> Array:
	var e: Array = []
	var n: Control = await _open({"playlist": "ly_tran"}, Vector2i(844, 390))
	if not n.is_processing():
		e.append("should process while playing")
	n.toggle()
	if n.is_processing():
		e.append("must not process while paused")
	n.toggle()
	# sleep timer: run it out
	n.sleep_left = 30.0
	n._process(20.0)
	if absf(n._left_l.text.length()) == 0:
		e.append("no countdown text")
	var g: float = BL.fade_gain(n.sleep_left)
	if g >= 1.0 or g <= 0.0:
		e.append("should be fading at 10 s left: %f" % g)
	n._process(15.0)
	if n.playing or n._end_box == null:
		e.append("timer end must stop and show good-night")
	if n.is_processing():
		e.append("must not process after sleep")
	n.queue_free()
	await process_frame
	return e
