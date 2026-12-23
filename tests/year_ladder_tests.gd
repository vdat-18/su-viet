extends SceneTree
## Headless tests for "Leo bac nam thang" (src/core/year_ladder.gd, src/ui/year_ladder.gd, src/data/ui/year_ladder.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/year_ladder_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var YL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	YL = load("res://src/core/year_ladder.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_year_ladder_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_sources, test_every_id_resolves, test_gap_tiers, test_gap_no_year_zero, test_ladder_rules, test_deterministic,
		test_no_repeats, test_difficulty_by_rung, test_ui_keys, test_screen_flow, test_screen_summit, test_strip_palette,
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


func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func test_sources() -> Array:
	var e: Array = []
	var gy := {}
	for x in _json("res://src/data/guess_year.json")["events"]:
		gy[str(x["id"])] = x
	var td := {}
	for x in _json("res://src/data/today.json")["events"]:
		td[str(x["id"])] = x
	for full in YL.IDS:
		var y: int = YL.year_of(full, gy, td)
		if y == YL.NO_YEAR:
			e.append("%s is missing, not 'true' or not an exact year in its source" % full)
	return e


func test_every_id_resolves() -> Array:
	var e: Array = []
	if YL.count() != YL.IDS.size():
		e.append("%d of %d ids usable" % [YL.count(), YL.IDS.size()])
	if YL.count() < 50:
		e.append("need at least 50 events")
	var seen := {}
	for ev in YL.events():
		if seen.has(ev["id"]):
			e.append("duplicate id " + str(ev["id"]))
		seen[ev["id"]] = true
		var d: Dictionary = _json("res://src/data/ui/year_ladder.json")
		if not d.has("yld_e_" + str(ev["key"])):
			e.append("no name for " + str(ev["key"]))
	return e


func test_gap_tiers() -> Array:
	var e: Array = []
	if YL.GAPS.size() != YL.RUNGS or YL.RUNGS != 12:
		e.append("12 rungs expected")
	for i in YL.RUNGS:
		var g: Array = YL.GAPS[i]
		if int(g[0]) > int(g[1]):
			e.append("rung %d: min above max" % (i + 1))
		if i > 0 and int(g[1]) > int(YL.GAPS[i - 1][0]):
			e.append("rung %d overlaps rung %d" % [i + 1, i])
	# every rung has at least 6 candidate pairs, so a tier never runs dry
	var ev: Array = YL.events()
	for r in range(1, YL.RUNGS + 1):
		var n := 0
		for i in ev.size():
			for j in range(i + 1, ev.size()):
				var gap: int = YL.gap_of(int(ev[i]["y"]), int(ev[j]["y"]))
				if YL.miss(r, gap) == 0 and gap > 0:
					n += 1
		if n < 6:
			e.append("rung %d has only %d pairs" % [r, n])
	return e


func test_ladder_rules() -> Array:
	var e: Array = []
	if YL.after(1, false) != 1:
		e.append("wrong on rung 1 stays on 1")
	if YL.after(5, false) != 4 or YL.after(5, true) != 6:
		e.append("one rung up / down")
	if YL.after(12, true) != YL.SUMMIT:
		e.append("right on rung 12 reaches the summit")
	var path: Array = YL.run_script(4, [true, true, false, true, false, false, false])
	if path != [2, 3, 2, 3, 2, 1, 1]:
		e.append("ladder path %s" % str(path))
	var all_right: Array = []
	all_right.resize(12)
	all_right.fill(true)
	var up: Array = YL.run_script(9, all_right)
	if up.size() != 12 or int(up[11]) != YL.SUMMIT:
		e.append("12 right answers reach the top: %s" % str(up))
	return e


func test_deterministic() -> Array:
	var e: Array = []
	var a: Dictionary = YL.next_pair(77, 3, 4, {}, [])
	var b: Dictionary = YL.next_pair(77, 3, 4, {}, [])
	if a["key"] != b["key"] or a["first"] != b["first"]:
		e.append("same seed, different pair")
	var differs := false
	for s in 12:
		if YL.next_pair(s, 0, 6, {}, [])["key"] != YL.next_pair(0, 0, 6, {}, [])["key"]:
			differs = true
	if not differs:
		e.append("seeds should vary the pairs")
	if a["first"] != ("a" if int(a["a"]["y"]) < int(a["b"]["y"]) else "b"):
		e.append("first points at the wrong event")
	if not YL.is_right(a, str(a["first"])) or YL.is_right(a, "a" if a["first"] == "b" else "b"):
		e.append("is_right")
	return e


func test_no_repeats() -> Array:
	var e: Array = []
	for seed in [1, 2, 3]:
		var used := {}
		var avoid: Array = []
		for n in 60:
			var rung := (n % 12) + 1
			var p: Dictionary = YL.next_pair(seed, n, rung, used, avoid)
			if p.is_empty():
				e.append("ran out at %d" % n)
				break
			if used.has(p["key"]):
				e.append("pair repeated (seed %d, n %d)" % [seed, n])
			if int(p["a"]["y"]) == int(p["b"]["y"]):
				e.append("equal years")
			used[p["key"]] = true
			if n > 0 and (avoid.has(p["a"]["id"]) or avoid.has(p["b"]["id"])):
				e.append("event repeated back to back (seed %d, n %d)" % [seed, n])
			avoid = [p["a"]["id"], p["b"]["id"]]
	return e


func test_difficulty_by_rung() -> Array:
	var e: Array = []
	var prev := 1 << 30
	for r in range(1, YL.RUNGS + 1):
		var total := 0
		for s in 20:
			var p: Dictionary = YL.next_pair(s, 0, r, {}, [])
			total += int(p["gap"])
			if YL.miss(r, int(p["gap"])) != 0:
				e.append("rung %d gap %d outside its range" % [r, int(p["gap"])])
		var avg := total / 20
		if avg >= prev:
			e.append("rung %d is not closer than rung %d (avg gap %d)" % [r, r - 1, avg])
		prev = avg
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = _json("res://src/data/ui/year_ladder.json")
	for k in d:
		if not str(k).begins_with("yld_"):
			e.append("key without yld_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(yld_[a-z_0-9]+)\"[)]")
	for f in ["res://src/ui/year_ladder.gd"]:
		for m in rx.search_all(FileAccess.get_file_as_string(f)):
			if not d.has(m.get_string(1)):
				e.append("missing key " + m.get_string(1))
	for i in 4:
		if not d.has("yld_tier_%d" % i):
			e.append("tier text %d" % i)
	for ev in YL.events():
		for lang in ["vi", "en"]:
			var t: String = str(d["yld_e_" + str(ev["key"])][lang])
			for ch in t:
				if ch.unicode_at(0) > 0x1F000:
					e.append("emoji in " + str(ev["key"]))
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/year_ladder.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("yld_top", 0)
	_save.set_v("yld_runs", 0)
	var n: Control = await _open({"seed": 5})
	n.start()
	if int(_save.get_v("yld_runs", 0)) != 1:
		e.append("run not counted")
	if n._picks.size() != 2:
		e.append("two choices expected")
	for b in n._picks:
		if b.custom_minimum_size.y < 56.0:
			e.append("touch target too small")
	var p: Dictionary = n._pair
	var wrong := "b" if p["first"] == "a" else "a"
	n.answer(wrong)   # rung 1 stays 1
	if n._rung != 1:
		e.append("wrong on rung 1 must stay on 1")
	n.answer(p["first"])   # locked: ignored
	if n._answers != 1:
		e.append("answer locked after the first")
	n._ask()
	n.answer(n._pair["first"])
	if n._rung != 2 or int(_save.get_v("yld_top", 0)) != 2:
		e.append("right answer climbs and is saved: rung %d" % n._rung)
	n._ask()
	var q2: Dictionary = n._pair
	n.answer("b" if q2["first"] == "a" else "a")
	if n._rung != 1:
		e.append("wrong answer drops one rung")
	await process_frame
	await _close(n)
	return e


func test_screen_summit() -> Array:
	var e: Array = []
	_save.set_v("yld_summits", 0)
	var n: Control = await _open({"seed": 11})
	n.start()
	var seen := {}
	for i in 12:
		if seen.has(n._pair["key"]):
			e.append("repeat in a flawless climb")
		seen[n._pair["key"]] = true
		n.answer(n._pair["first"])
		n._ask()
	if n._rung != YL.SUMMIT or int(_save.get_v("yld_summits", 0)) != 1:
		e.append("summit not reached or not saved (rung %d)" % n._rung)
	await process_frame
	n.start()   # climb again
	if n._rung != 1:
		e.append("restart goes to rung 1")
	await _close(n)
	return e


func test_strip_palette() -> Array:
	var e: Array = []
	var src := FileAccess.get_file_as_string("res://src/ui/year_ladder.gd")
	for s in ['Pal.pick("warn", Color("d9a12b"))', 'Pal.pick("ok", Color("3f6b3a"))']:
		if src.find(s) == -1:
			e.append("strip colour not from Palette: " + s)
	var pal: GDScript = load("res://src/core/palette.gd")
	_save.set_v("pal_mode", "default")
	if pal.pick("warn", Color("d9a12b")) != Color("d9a12b") or pal.pick("ok", Color("3f6b3a")) != Color("3f6b3a"):
		e.append("default mode must keep the legacy colours")
	_save.set_v("pal_mode", "deuteranopia")
	if pal.pick("ok", Color("3f6b3a")) == Color("3f6b3a") or pal.pick("warn", Color("d9a12b")) == pal.pick("ok", Color("3f6b3a")):
		e.append("colour-blind mode should change and separate ok/warn")
	var n: Control = await _open({"seed": 2})
	n.start()
	n._ladder.queue_redraw()
	await process_frame
	await _close(n)
	_save.set_v("pal_mode", "default")
	return e


func test_gap_no_year_zero() -> Array:
	var e: Array = []
	if YL.gap_of(-111, 40) != 150 or YL.gap_of(40, -111) != 150:
		e.append("-111 vs 40 must be 150, got %d" % YL.gap_of(-111, 40))
	if YL.gap_of(-1, 1) != 1 or YL.gap_of(100, 40) != 60 or YL.gap_of(-200, -111) != 89:
		e.append("same-era gaps must stay plain differences")
	# 150 sits in rung 5's range [150,200] and the old 151 would not be in rung 6's [100,150]
	if YL.miss(6, YL.gap_of(-111, 40)) != 0:
		e.append("a 150-year BCE/CE gap belongs to rung 6")
	for i in YL.events().size():
		for j in range(i + 1, YL.events().size()):
			var a: int = int(YL.events()[i]["y"])
			var b: int = int(YL.events()[j]["y"])
			if mini(a, b) < 0 and maxi(a, b) > 0 and YL.gap_of(a, b) != absi(a - b) - 1:
				e.append("straddling pair %d / %d not corrected" % [a, b])
				return e
	return e
