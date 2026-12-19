extends SceneTree
## Headless tests for "Tap viet chu xua" (src/core/brush_logic.gd, src/data/brush_write.json, src/ui/brush_write.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/brush_write_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var BW: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	BW = load("res://src/core/brush_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_brush_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_strokes_distinct, test_bot_accepted, test_wrong_direction, test_wrong_order, test_random_rejected,
		test_auto_stamp, test_trace_always_ends, test_guess, test_guess_bots, test_determinism, test_ui_strings,
		test_screen_home, test_screen_watch, test_screen_trace, test_screen_guess,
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


func _scribble(rng: RandomNumberGenerator) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in rng.randi_range(2, 6):
		p.append(Vector2(rng.randf_range(0, 100), rng.randf_range(0, 100)))
	return p


func test_data() -> Array:
	var e: Array = []
	if BW.count() < 8:
		e.append("need at least 8 characters, have %d" % BW.count())
	if not bool(BW.data().get("check", false)):
		e.append("data must be flagged check:true (AI draft)")
	var ids := {}
	var all_text := ""
	for i in BW.count():
		var c: Dictionary = BW.char_at(i)
		for k in ["id", "hv", "meaning", "strokes", "story"]:
			if not c.has(k):
				e.append("char %d lacks %s" % [i, k])
		if ids.has(c.get("id", "")):
			e.append("duplicate id %s" % c.get("id", ""))
		ids[c.get("id", "")] = true
		if str(c.get("hv", "")) == "" or str(c["meaning"].get("vi", "")) == "" or str(c["meaning"].get("en", "")) == "":
			e.append("char %d reading/meaning" % i)
		var st: Array = BW.strokes(i)
		if st.size() < 1 or st.size() > 6:
			e.append("char %d stroke count %d" % [i, st.size()])
		for s: PackedVector2Array in st:
			if s.size() < 2 or s.size() > 12:
				e.append("char %d has a stroke with %d points" % [i, s.size()])
			if BW.path_len(s) < 20.0:
				e.append("char %d has a stroke that is too short" % i)
			for p in s:
				if p.x < 0 or p.x > 100 or p.y < 0 or p.y > 100:
					e.append("char %d point out of the box" % i)
		var f: Array = BW.facts(i)
		if f.is_empty() or f.size() > 2:
			e.append("char %d needs 1-2 stories" % i)
		for x: Dictionary in f:
			if str(x.get("vi", "")) == "" or str(x.get("en", "")) == "":
				e.append("char %d story lacks a language" % i)
			if not ["history", "legend"].has(str(x.get("kind", ""))):
				e.append("char %d story kind" % i)
			all_text += str(x["vi"]) + str(x["en"])
	for need_s in ["1054", "938", "1077", "1428"]:
		if not all_text.contains(need_s):
			e.append("stories never mention " + need_s)
	return e


func test_strokes_distinct() -> Array:
	var e: Array = []
	for i in BW.count():
		var st: Array = BW.strokes(i)
		for a in st.size():
			for b in st.size():
				if a == b:
					continue
				if bool(BW.judge(st[b], st[a], true)["ok"]):
					e.append("char %s: stroke %d would pass as stroke %d" % [BW.char_at(i)["id"], b + 1, a + 1])
	return e


func test_bot_accepted() -> Array:
	var e: Array = []
	var bad := 0
	var total := 0
	for sd in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = sd + 1
		for i in BW.count():
			for easy in [false, true]:
				var s: Dictionary = BW.new_trace(i, easy)
				var guard := 0
				while not bool(s["done"]) and guard < 40:
					var user: PackedVector2Array = BW.bot_stroke((s["strokes"] as Array)[int(s["i"])], rng, 3.0, rng.randi_range(6, 40))
					var r: Dictionary = BW.submit(s, user)
					total += 1
					if not bool(r["ok"]) or bool(r["auto"]):
						bad += 1
					guard += 1
				if not bool(s["done"]):
					e.append("bot never finished %s" % BW.char_at(i)["id"])
				elif BW.trace_stars(s) < 2:
					e.append("careful bot got %d stars on %s" % [BW.trace_stars(s), BW.char_at(i)["id"]])
				if int(s["wrong"]) > 1:
					e.append("careful bot made %d misses on %s" % [int(s["wrong"]), BW.char_at(i)["id"]])
	if bad > 0:
		e.append("%d of %d careful strokes were refused" % [bad, total])
	return e


func test_wrong_direction() -> Array:
	var e: Array = []
	for i in BW.count():
		var st: Array = BW.strokes(i)
		for k in st.size():
			var rev: PackedVector2Array = BW.reversed(st[k])
			var r: Dictionary = BW.judge(rev, st[k], false)
			if bool(r["ok"]) or str(r["reason"]) != "dir":
				e.append("%s stroke %d drawn backwards: ok=%s reason=%s" % [BW.char_at(i)["id"], k + 1, r["ok"], r["reason"]])
	return e


func test_wrong_order() -> Array:
	var e: Array = []
	for i in BW.count():
		var st: Array = BW.strokes(i)
		for a in st.size():
			for b in st.size():
				if a == b:
					continue
				var s: Dictionary = BW.new_trace(i, false)
				s["i"] = a
				var r: Dictionary = BW.submit(s, st[b])
				if bool(r["ok"]) or str(r["reason"]) != "order" or int(r["order"]) != b:
					e.append("%s: stroke %d for %d -> %s" % [BW.char_at(i)["id"], b + 1, a + 1, str(r)])
	return e


func test_random_rejected() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ok := 0
	var total := 0
	for i in BW.count():
		var st: Array = BW.strokes(i)
		for k in st.size():
			for t in 100:
				total += 1
				if bool(BW.judge(_scribble(rng), st[k], false)["ok"]):
					ok += 1
	if ok > total / 100:
		e.append("%d of %d random scribbles were accepted" % [ok, total])
	# taps and dots
	var tap := PackedVector2Array([Vector2(50, 50), Vector2(51, 50)])
	if bool(BW.judge(tap, BW.strokes(0)[0], true)["ok"]) or str(BW.judge(tap, BW.strokes(0)[0], true)["reason"]) != "tap":
		e.append("a tap must not count as a stroke")
	return e


func test_auto_stamp() -> Array:
	var e: Array = []
	var s: Dictionary = BW.new_trace(0, false)
	var junk := PackedVector2Array([Vector2(90, 5), Vector2(5, 5), Vector2(90, 20)])
	for k in BW.MAX_TRIES - 1:
		var r: Dictionary = BW.submit(s, junk)
		if bool(r["ok"]) or int(s["i"]) != 0:
			e.append("junk was accepted too early")
	var r2: Dictionary = BW.submit(s, junk)
	if not bool(r2["auto"]) or int(s["i"]) != 1:
		e.append("model stroke was not stamped after %d misses" % BW.MAX_TRIES)
	# after a tap nothing is counted
	var w: int = int(s["wrong"])
	BW.submit(s, PackedVector2Array([Vector2(1, 1), Vector2(2, 1)]))
	if int(s["wrong"]) != w:
		e.append("a tap must not count as a miss")
	return e


func test_trace_always_ends() -> Array:
	var e: Array = []
	for sd in 300:
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var i: int = sd % BW.count()
		var s: Dictionary = BW.new_trace(i, sd % 2 == 0)
		var guard := 0
		while not bool(s["done"]) and guard < 200:
			BW.submit(s, _scribble(rng))
			guard += 1
		if not bool(s["done"]):
			e.append("scribbling bot never ended (seed %d)" % sd)
		elif BW.trace_stars(s) < 1:
			e.append("a finished character must earn a star")
		elif BW.trace_percent(s) < 0 or BW.trace_percent(s) > 100:
			e.append("accuracy out of range")
	return e


func test_guess() -> Array:
	var e: Array = []
	for sd in 100:
		var g: Dictionary = BW.new_guess(sd, sd % 2 == 0)
		if int(g["n"]) != mini(BW.GUESS_Q, BW.count()):
			e.append("question count")
		var seen := {}
		for q: Dictionary in g["qs"]:
			var o: Array = q["opts"]
			if o.size() != 4 or not o.has(q["ans"]):
				e.append("bad options %s" % str(o))
			var u := {}
			for c in o:
				u[c] = true
			if u.size() != 4:
				e.append("options repeat a character")
			if seen.has(q["ans"]):
				e.append("an answer is asked twice")
			seen[q["ans"]] = true
			if sd % 2 == 0 and int(q["kind"]) != 0:
				e.append("easy mode asks by meaning only")
	return e


func test_guess_bots() -> Array:
	var e: Array = []
	for sd in 200:
		var g: Dictionary = BW.new_guess(sd, sd % 2 == 0)
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var smart := sd % 4 < 2
		var guard := 0
		while not bool(g["done"]) and guard < 50:
			var q: Dictionary = (g["qs"] as Array)[int(g["i"])]
			var slot: int = (q["opts"] as Array).find(q["ans"]) if smart else rng.randi_range(0, 3)
			BW.answer(g, slot)
			guard += 1
		if not bool(g["done"]):
			e.append("guess game did not end")
		if smart and BW.guess_stars(g) != 3:
			e.append("perfect answers must earn 3 stars")
		if BW.guess_learned(g).size() > 2:
			e.append("too many learned items")
	return e


func test_determinism() -> Array:
	var e: Array = []
	var a: Dictionary = BW.new_guess(77, false)
	var b: Dictionary = BW.new_guess(77, false)
	if str(a["qs"]) != str(b["qs"]):
		e.append("same seed must give the same quiz")
	var r1 := RandomNumberGenerator.new()
	r1.seed = 3
	var r2 := RandomNumberGenerator.new()
	r2.seed = 3
	var p1: PackedVector2Array = BW.bot_stroke(BW.strokes(0)[0], r1)
	var p2: PackedVector2Array = BW.bot_stroke(BW.strokes(0)[0], r2)
	if p1 != p2:
		e.append("bot stroke must follow the seed")
	return e


func test_ui_strings() -> Array:
	var e: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/brush_write.json"))
	if not (d is Dictionary):
		return ["ui json does not parse"]
	for k: String in d:
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("string %s lacks a language" % k)
	for k in ["bw_title", "bw_btn", "bw_desc"]:
		if not d.has(k):
			e.append("menu string " + k)
	for k in ["tap", "short", "long", "dir", "shape", "order"]:
		if not d.has("bw_err_" + k):
			e.append("missing bw_err_" + k)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/brush_write.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen_home() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({}, size)
			if not bool(n.call("_buttons_ok")):
				e.append("a home button is smaller than 56 px at %s %s" % [str(size), lang])
			n.queue_free()
			await process_frame
	_loc.lang = "vi"
	return e


func test_screen_watch() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"watch": 3}, size)
			if n._glyph == null or n._glyph.size.x < 150:
				e.append("watch canvas too small at %s: %s" % [str(size), str(n._glyph.size if n._glyph else Vector2.ZERO)])
			else:
				var k := 0
				while not n._timer.is_stopped() and k < 200:
					n._tick()
					k += 1
				if n._glyph.shown < n._glyph.strokes.size():
					e.append("animation did not show every stroke %d/%d timer_stopped=%s" % [n._glyph.shown, n._glyph.strokes.size(), n._timer.is_stopped()])
				if not n._timer.is_stopped():
					e.append("animation timer must stop at the end")
			if not bool(n.call("_buttons_ok")):
				e.append("a watch button is smaller than 56 px at %s" % str(size))
			n.queue_free()
			await process_frame
	_loc.lang = "vi"
	return e


func test_screen_trace() -> Array:
	var e: Array = []
	_save.set_v("brush_stars", {})
	_save.set_v("brush_best", {})
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"write": 0, "easy": true}, size)
			if n._glyph == null or n._glyph.size.x < 180 or n._glyph.size.y < 180:
				e.append("writing canvas too small at %s: %s" % [str(size), str(n._glyph.size if n._glyph else Vector2.ZERO)])
				n.queue_free()
				continue
			if not bool(n.call("_buttons_ok")):
				e.append("a write button is smaller than 56 px at %s" % str(size))
			n.show_hint()
			for k in 20:
				n._tick()
			var st: Array = n._tr["strokes"]
			# a wrong stroke first, then the careful bot
			var r0: Dictionary = n.stroke(BW.reversed(st[0]))
			if bool(r0["ok"]):
				e.append("a backwards stroke passed through the screen")
			var rng := RandomNumberGenerator.new()
			rng.seed = 4
			var guard := 0
			while not bool(n._tr["done"]) and guard < 20:
				n.stroke(BW.bot_stroke(st[int(n._tr["i"])], rng, 2.5, 20))
				guard += 1
			await process_frame
			if not bool(n._tr["done"]):
				e.append("character was not finished at %s" % str(size))
			n.show_trace_result()
			await process_frame
			if not bool(n.call("_buttons_ok")):
				e.append("a result button is smaller than 56 px at %s" % str(size))
			n.queue_free()
			await process_frame
	var stars: Variant = _save.get_v("brush_stars", {})
	if not (stars is Dictionary) or int((stars as Dictionary).get("nhan", 0)) < 1:
		e.append("stars were not saved: %s" % str(stars))
	var best: Variant = _save.get_v("brush_best", {})
	if not (best is Dictionary) or int((best as Dictionary).get("nhan", 0)) < 50:
		e.append("best accuracy was not saved: %s" % str(best))
	_loc.lang = "vi"
	return e


func test_screen_guess() -> Array:
	var e: Array = []
	_save.set_v("brush_guess_stars", 0)
	_save.set_v("brush_guess_best", 0)
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"guess": true, "easy": false}, size)
			if n._gs.is_empty():
				e.append("quiz did not start at %s" % str(size))
				n.queue_free()
				continue
			var guard := 0
			while not bool(n._gs["done"]) and guard < 20:
				if not bool(n.call("_buttons_ok")):
					e.append("a quiz button is smaller than 56 px at %s" % str(size))
				var q: Dictionary = (n._gs["qs"] as Array)[int(n._gs["i"])]
				n.answer((q["opts"] as Array).find(q["ans"]))
				if guard == 0 and n.answer(0):
					e.append("answering twice must be ignored")
				await process_frame
				n._next_question()
				await process_frame
				guard += 1
			if n.mode != "result":
				e.append("quiz did not reach the result at %s" % str(size))
			if not bool(n.call("_buttons_ok")):
				e.append("a quiz result button is smaller than 56 px at %s" % str(size))
			n.queue_free()
			await process_frame
	if int(_save.get_v("brush_guess_stars", 0)) != 3 or int(_save.get_v("brush_guess_best", 0)) < 8:
		e.append("quiz result was not saved")
	_loc.lang = "vi"
	return e
