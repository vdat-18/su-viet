extends SceneTree
## Headless tests for "Nan gom" (src/core/pottery_logic.gd, src/data/pottery.json, src/ui/pottery.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/pottery_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var PL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	PL = load("res://src/core/pottery_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_pottery_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_match, test_symmetry, test_edit_ops, test_fire, test_finish, test_bots, test_shelf,
		test_ui_keys, test_screen_home, test_screen_flow, test_screen_shelf,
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
	print("---- %d passed, %d failed (0 fail means all good: %d fail)" % [_pass, _fail, _fail])
	quit(0 if _fail == 0 else 1)


func test_data() -> Array:
	var e: Array = []
	if PL.count() != 5:
		e.append("need 5 templates, have %d" % PL.count())
	if PL.glazes().size() < 3 or PL.glazes().size() > 5:
		e.append("3-5 glazes")
	if PL.patterns().size() < 4 or PL.patterns().size() > 6:
		e.append("4-6 patterns")
	if not bool(PL.data().get("check", false)):
		e.append("data must be marked check: true")
	for g: Dictionary in PL.glazes():
		for k in ["id", "name", "body", "ink", "lo", "hi"]:
			if not g.has(k):
				e.append("glaze lacks " + k)
		if int(g["lo"]) < 20 or int(g["hi"]) > 90 or int(g["hi"]) - int(g["lo"]) < 15:
			e.append("glaze zone %s" % g["id"])
		if str(g["name"].get("vi", "")) == "" or str(g["name"].get("en", "")) == "":
			e.append("glaze name %s" % g["id"])
	for p: Dictionary in PL.patterns():
		if str(p["name"].get("vi", "")) == "" or str(p["name"].get("en", "")) == "" or str(p["note"].get("vi", "")) == "" or str(p["note"].get("en", "")) == "":
			e.append("pattern text %s" % p["id"])
	for i in PL.count():
		var t: Dictionary = PL.templates()[i]
		if (t["pts"] as Array).size() != PL.N:
			e.append("template %d needs %d points" % [i, PL.N])
		for v in t["pts"]:
			if int(v) < PL.R_MIN or int(v) > PL.R_MAX:
				e.append("template %d radius %d out of range" % [i, int(v)])
		if PL.glaze(str(t["glaze"])).is_empty() or PL.pattern(str(t["pattern"])).is_empty():
			e.append("template %d wish unknown" % i)
		var f: Array = t["facts"]
		if f.is_empty() or f.size() > 2:
			e.append("template %d needs 1-2 facts" % i)
		for x: Dictionary in f:
			if str(x.get("vi", "")) == "" or str(x.get("en", "")) == "":
				e.append("template %d fact lacks a language" % i)
		for k in ["name", "wish"]:
			if str(t[k].get("vi", "")) == "" or str(t[k].get("en", "")) == "":
				e.append("template %d %s" % [i, k])
		# templates differ clearly from each other and from the untouched lump
		if PL.match_pct(PL.start_pts(), PL.tpl_pts(i)) >= PL.STAR1:
			e.append("template %d is too close to the lump" % i)
		for j in range(i + 1, PL.count()):
			if PL.match_pct(PL.tpl_pts(i), PL.tpl_pts(j)) >= 90.0:
				e.append("templates %d and %d look alike" % [i, j])
	return e


func test_match() -> Array:
	var e: Array = []
	for i in PL.count():
		var tp: Array = PL.tpl_pts(i)
		if absf(PL.match_pct(tp, tp) - 100.0) > 0.0001:
			e.append("same shape must be 100 %%, got %f" % PL.match_pct(tp, tp))
		var prev := 101.0
		for d in [0, 2, 4, 6, 9, 14, 20, 30]:
			var shifted: Array = []
			for v in tp:
				shifted.append(clampi(int(v) + d, PL.R_MIN, PL.R_MAX))
			var m: float = PL.match_pct(shifted, tp)
			# clamping at R_MAX can make a shift smaller than asked, so only check it never goes up
			if m > prev + 0.0001:
				e.append("template %d: match went up with a bigger shift (%d): %f > %f" % [i, d, m, prev])
			prev = m
		if prev >= 70.0:
			e.append("template %d: a +30 shift should score low, got %f" % [i, prev])
	# one point off by increasing amounts
	var tp0: Array = PL.tpl_pts(0)
	var last := 101.0
	for d in [0, 3, 6, 12, 24]:
		var q := tp0.duplicate()
		q[4] = clampi(int(q[4]) - d, PL.R_MIN, PL.R_MAX)
		var m2: float = PL.match_pct(q, tp0)
		if m2 > last:
			e.append("local error: score rose at d=%d" % d)
		last = m2
	if PL.shape_stars(100.0) != 3 or PL.shape_stars(PL.STAR3) != 3 or PL.shape_stars(PL.STAR2) != 2 or PL.shape_stars(PL.STAR1) != 1 or PL.shape_stars(PL.STAR1 - 0.1) != 0:
		e.append("shape stars thresholds")
	var m3: float = PL.match_pct(PL.start_pts(), PL.tpl_pts(2))
	if m3 < 0.0 or m3 > 100.0:
		e.append("match out of range")
	return e


func test_symmetry() -> Array:
	var e: Array = []
	for i in PL.count():
		for j in PL.count():
			var a: float = PL.match_pct(PL.tpl_pts(i), PL.tpl_pts(j))
			var b: float = PL.match_pct(PL.tpl_pts(j), PL.tpl_pts(i))
			if absf(a - b) > 0.0001:
				e.append("match(%d,%d) != match(%d,%d)" % [i, j, j, i])
		var o: Dictionary = PL.outline(PL.tpl_pts(i))
		var l: PackedVector2Array = o["left"]
		var r: PackedVector2Array = o["right"]
		if l.size() != r.size() or l.size() != (PL.N - 1) * PL.SEG + 1:
			e.append("outline sample count")
			continue
		for k in l.size():
			if absf(l[k].x + r[k].x) > 0.0001 or absf(l[k].y - r[k].y) > 0.0001:
				e.append("outline not mirror-symmetric at %d" % k)
				break
		# the spline passes through the control points
		var pr: PackedFloat32Array = PL.profile(PL.tpl_pts(i))
		for p in PL.N:
			if absf(pr[p * PL.SEG] - float(PL.tpl_pts(i)[p])) > 0.001:
				e.append("spline misses control point %d" % p)
				break
	return e


func test_edit_ops() -> Array:
	var e: Array = []
	var tp: Array = PL.tpl_pts(1)
	var p: Array = PL.set_point(PL.start_pts(), 3, 500, false)
	if int(p[3]) != PL.R_MAX:
		e.append("radius not clamped to max")
	p = PL.set_point(p, 3, -5, false)
	if int(p[3]) != PL.R_MIN:
		e.append("radius not clamped to min")
	var near: Array = PL.set_point(PL.start_pts(), 4, int(tp[4]) + 3, true, tp)
	if int(near[4]) != int(tp[4]):
		e.append("easy mode should pull a near radius onto the pattern")
	var far: Array = PL.set_point(PL.start_pts(), 4, int(tp[4]) + 20, true, tp)
	if int(far[4]) != int(tp[4]) + 20:
		e.append("easy mode must not pull a far radius")
	var norm: Array = PL.set_point(PL.start_pts(), 4, int(tp[4]) + 3, false, tp)
	if int(norm[4]) != int(tp[4]) + 3:
		e.append("normal mode must not pull")
	if PL.idx_for_frac(0.0) != 0 or PL.idx_for_frac(1.0) != PL.N - 1 or PL.idx_for_frac(-3.0) != 0 or PL.idx_for_frac(9.0) != PL.N - 1:
		e.append("idx_for_frac ends")
	var spiky: Array = PL.start_pts()
	spiky[5] = 90
	var sm: Array = PL.smooth(spiky)
	if int(sm[5]) >= 90 or int(sm[0]) != int(spiky[0]) or int(sm[PL.N - 1]) != int(spiky[PL.N - 1]):
		e.append("smooth should lower a spike and keep the ends")
	if PL.clamp_pts([1, 2]).size() != PL.N:
		e.append("clamp_pts must return N points")
	return e


func test_fire() -> Array:
	var e: Array = []
	for sp in [1, 2]:
		for t in 400:
			var h: int = PL.heat_at(t, sp)
			if h < 0 or h > 100:
				e.append("heat out of range")
				break
	if PL.heat_at(0, 2) != 0 or PL.heat_at(50, 2) != 100:
		e.append("heat ping-pong")
	for g: Dictionary in PL.glazes():
		for easy in [false, true]:
			var gid := str(g["id"])
			var z: Dictionary = PL.fire_zone(gid, easy)
			if int(z["c"]) < int(z["lo"]) or int(z["c"]) > int(z["hi"]):
				e.append("centre outside the zone")
			if PL.fire_quality(int(z["c"]), gid, easy) != "perfect":
				e.append("centre must be perfect")
			if PL.fire_quality(int(z["lo"]) - 1, gid, easy) != "under" or PL.fire_quality(int(z["hi"]) + 1, gid, easy) != "over":
				e.append("outside the zone must be under/over")
			if PL.fire_quality(int(z["lo"]), gid, easy) == "under" or PL.fire_quality(int(z["hi"]), gid, easy) == "over":
				e.append("zone edges belong to the zone")
			var pt: int = PL.perfect_tick(gid, easy)
			if pt >= PL.FIRE_MAX_TICKS or PL.fire_quality(PL.heat_at(pt, PL.speed_for(easy)), gid, easy) != "perfect":
				e.append("perfect_tick for %s" % gid)
		var zn: Dictionary = PL.fire_zone(str(g["id"]), false)
		var ze: Dictionary = PL.fire_zone(str(g["id"]), true)
		if int(ze["hi"]) - int(ze["lo"]) <= int(zn["hi"]) - int(zn["lo"]):
			e.append("easy zone should be wider")
	return e


func test_finish() -> Array:
	var e: Array = []
	var tp: Array = PL.tpl_pts(0)
	var gl := str(PL.templates()[0]["glaze"])
	var pt := str(PL.templates()[0]["pattern"])
	var c: int = int(PL.fire_zone(gl, false)["c"])
	var r: Dictionary = PL.finish(0, tp, gl, pt, c, false)
	if int(r["stars"]) != 3 or absf(float(r["match"]) - 100.0) > 0.001 or r["quality"] != "perfect" or not bool(r["wish_glaze"]) or not bool(r["wish_pattern"]):
		e.append("perfect order: %s" % str(r))
	var expect: int = 100 * PL.PTS_MATCH + PL.PTS_PERFECT + 2 * PL.PTS_WISH
	if int(r["score"]) != expect:
		e.append("score formula %d vs %d" % [int(r["score"]), expect])
	var bad: Dictionary = PL.finish(0, tp, gl, pt, 0, false)
	if int(bad["stars"]) != 2 or bad["quality"] != "under":
		e.append("a cold kiln should cap at 2 stars: %s" % str(bad))
	var lump: Dictionary = PL.finish(0, PL.start_pts(), gl, pt, c, false)
	if int(lump["stars"]) != 0:
		e.append("the lump must score 0 stars")
	var other: Dictionary = PL.finish(0, tp, "nau", "wave", c, false)
	if bool(other["wish_glaze"]) or bool(other["wish_pattern"]) or int(other["score"]) >= int(r["score"]):
		e.append("other glaze/pattern should lose the wish bonus")
	return e


func test_bots() -> Array:
	var e: Array = []
	for i in PL.count():
		for easy in [false, true]:
			var good := 0
			var runs := 100
			for sd in runs:
				var r: Dictionary = PL.play_bot(i, easy, 500 + sd, "skilled", 4)
				if int(r["stars"]) >= 3:
					good += 1
			if good < runs:
				e.append("order %d easy=%s: skilled bot with small noise got 3 stars only %d/%d" % [i + 1, str(easy), good, runs])
			var rnd := 0
			var idle3 := 0
			for sd in runs:
				if int(PL.play_bot(i, easy, 900 + sd, "random")["stars"]) >= 3:
					rnd += 1
				if int(PL.play_bot(i, easy, 1300 + sd, "idle")["stars"]) >= 1:
					idle3 += 1
			if rnd > 5:
				e.append("order %d easy=%s: random play got 3 stars %d/100" % [i + 1, str(easy), rnd])
			if idle3 > 0:
				e.append("order %d: an untouched lump earned stars" % (i + 1))
	# bigger noise still gets at least a star; the bot always ends with a finished result
	var ok := 0
	for sd in 100:
		if int(PL.play_bot(2, false, sd, "skilled", 8)["stars"]) >= 1:
			ok += 1
	if ok < 95:
		e.append("noise 8 should still earn a star: %d/100" % ok)
	return e


func test_shelf() -> Array:
	var e: Array = []
	var res: Dictionary = PL.finish(0, PL.tpl_pts(0), "lam", "wave", 60, false)
	var shelf: Array = []
	for i in 15:
		var r2 := res.duplicate()
		r2["score"] = 100 + i * 10
		shelf = PL.shelf_add(shelf, PL.make_entry(i % PL.count(), PL.tpl_pts(i % PL.count()), "lam", "wave", r2))
	if shelf.size() != PL.SHELF_MAX:
		e.append("shelf must hold at most %d, has %d" % [PL.SHELF_MAX, shelf.size()])
	var lowest := 99999
	for it: Dictionary in shelf:
		lowest = mini(lowest, int(it["score"]))
	if lowest < 130:
		e.append("the lowest scores should have made room (lowest %d)" % lowest)
	# survive a save round trip through JSON
	var round: Variant = JSON.parse_string(JSON.stringify(shelf))
	var back: Array = PL.sanitize_shelf(round)
	if back.size() != shelf.size() or str(back[0]["pts"]) != str(shelf[0]["pts"]) or int(back[3]["score"]) != int(shelf[3]["score"]):
		e.append("shelf changed after a JSON round trip")
	# broken entries are dropped, not crashed on
	var junk: Array = [5, {"pts": [1, 2]}, {"pts": PL.tpl_pts(0), "glaze": "zzz", "pat": "wave"}, {"pts": PL.tpl_pts(0), "glaze": "lam", "pat": "wave", "score": 7, "stars": 9}]
	var clean: Array = PL.sanitize_shelf(junk)
	if clean.size() != 1 or int(clean[0]["stars"]) != 3:
		e.append("sanitize_shelf: %s" % str(clean))
	if not PL.sanitize_shelf("nope").is_empty() or not PL.sanitize_shelf(null).is_empty():
		e.append("sanitize_shelf of a non-array")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/pottery.json"))
	for k in d:
		if not str(k).begins_with("pot_"):
			e.append("key without pot_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/pottery.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(pot_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for q in ["perfect", "good", "under", "over"]:
		if not d.has("pot_q_" + q):
			e.append("missing quality text " + q)
	for s in range(4):
		if not d.has("pot_res_%d" % s):
			e.append("missing result text %d" % s)
	if not d.has("pot_title") or not d.has("pot_btn") or not d.has("pot_desc"):
		e.append("menu strings pot_title / pot_btn / pot_desc")
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/pottery.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func _btn_ok(n: Control, what: String, size: Vector2i) -> Array:
	if n.get("_buttons_ok") != null and not bool(n.call("_buttons_ok")):
		return ["a %s button is smaller than 56 px at %s" % [what, str(size)]]
	return []


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("pot_stars", {})
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({}, size)
			e.append_array(_btn_ok(n, "home", size))
			n.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	return e


func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("pot_stars", {})
	_save.set_v("pot_best", {})
	_save.set_v("pot_shelf", [])
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"order": 1, "easy": true}, size)
			if n.get("_step") != "shape" or n._stage == null:
				e.append("order did not open at %s" % str(size))
				n.queue_free()
				continue
			e.append_array(_btn_ok(n, "shape", size))
			if n._stage.size.x < 200 or n._stage.size.y < 120:
				e.append("wheel has no room at %s: %s" % [str(size), str(n._stage.size)])
			var m0: float = n.current_match()
			# shape by the same calls the pointer makes; undo and smooth work
			var tp: Array = PL.tpl_pts(1)
			for i in PL.N:
				n.edit(i, int(tp[i]))
			if n.current_match() < 99.0:
				e.append("shaping all points to the pattern should match, got %f" % n.current_match())
			n.reset_shape()
			if absf(n.current_match() - m0) > 0.001:
				e.append("reset did not restore the lump")
			n.undo_last()
			if n.current_match() < 99.0:
				e.append("undo did not bring the shape back")
			n.smooth()
			await process_frame
			n.to_deco()
			await process_frame
			e.append_array(_btn_ok(n, "deco", size))
			n.pick_glaze("lam")
			n.pick_pattern("wave")
			n.to_fire()
			await process_frame
			e.append_array(_btn_ok(n, "fire", size))
			n.light_kiln()
			for i in 12:
				n._tick()
			n.stop_fire()
			await process_frame
			if n.get("_step") != "result":
				e.append("kiln did not lead to the result at %s" % str(size))
			e.append_array(_btn_ok(n, "result", size))
			n.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	# a whole saved game
	var st: Variant = _save.get_v("pot_stars", {})
	if not (st is Dictionary) or int((st as Dictionary).get("e_t2", 0)) < 1:
		e.append("stars were not saved: %s" % str(st))
	var bs: Variant = _save.get_v("pot_best", {})
	if not (bs is Dictionary) or int((bs as Dictionary).get("e_t2", 0)) < 200:
		e.append("best score was not saved: %s" % str(bs))
	if _save.get_v("pot_shelf", []).size() < 1:
		e.append("the finished vase did not reach the shelf")
	return e


func test_screen_shelf() -> Array:
	var e: Array = []
	var res: Dictionary = PL.finish(0, PL.tpl_pts(0), "ngoc", "lotus", 70, false)
	var shelf: Array = []
	for i in 14:
		shelf = PL.shelf_add(shelf, PL.make_entry(i % PL.count(), PL.tpl_pts(i % PL.count()), str(PL.glazes()[i % PL.glazes().size()]["id"]), str(PL.patterns()[i % PL.patterns().size()]["id"]), res))
	_save.set_v("pot_shelf", shelf)
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({}, size)
			n._show_shelf()
			await process_frame
			await process_frame
			e.append_array(_btn_ok(n, "shelf", size))
			if n._shelf_ctl == null or n._shelf_ctl.items.size() != PL.SHELF_MAX:
				e.append("shelf should show %d vases at %s" % [PL.SHELF_MAX, str(size)])
			n._pick_shelf(2)
			n._shelf_ctl.sel = 2
			n.remove_selected()
			await process_frame
			if n._shelf().size() != PL.SHELF_MAX - 1:
				e.append("removing a vase did not shrink the shelf")
			_save.set_v("pot_shelf", shelf)
			n.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	return e
