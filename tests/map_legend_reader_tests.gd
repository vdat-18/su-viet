extends SceneTree
## Headless tests for "Doc luoc do: huong va chu giai" (src/core/map_legend_reader.gd, src/ui/map_legend_reader.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/map_legend_reader_tests.gd --quit-after 3000

var ML: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	ML = load("res://src/core/map_legend_reader.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_map_legend_reader_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_directions, test_boundaries, test_kinds, test_rounds, test_deterministic, test_extremes_truth, test_sea_truth, test_symbol_pool, test_explain_text,
		test_ui_keys, test_screen_quiz, test_screen_wrong, test_screen_legend, test_screen_home,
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


func test_directions() -> Array:
	var e: Array = []
	# Co Loa -> Hue: south, a little east (task example)
	var d: int = ML.direction("co_loa", "hue")
	if ML.DIRS[d] != "s":
		e.append("Co Loa -> Hue should be south, got %s" % ML.DIRS[d])
	var w: Dictionary = ML.why_parts("co_loa", "hue")
	if w["lat"] != "low" or w["lon"] != "east":
		e.append("Hue is lower latitude and larger longitude than Co Loa: %s" % str(w))
	if ML.DIRS[ML.direction("hue", "co_loa")] != "n":
		e.append("Hue -> Co Loa should be north")
	if ML.DIRS[ML.direction("dien_bien", "thang_long")] != "e":
		e.append("Dien Bien -> Thang Long should be east, got %s" % ML.DIRS[ML.direction("dien_bien", "thang_long")])
	if ML.DIRS[ML.direction("thang_long", "sai_gon")] != "s":
		e.append("Thang Long -> Sai Gon should be south")
	if ML.DIRS[ML.direction("chi_lang", "hue")] != "s" and ML.DIRS[ML.direction("chi_lang", "hue")] != "se":
		e.append("Chi Lang -> Hue should be south or south-east")
	return e


func test_boundaries() -> Array:
	var e: Array = []
	var want := {0.0: 0, 22.4: 0, 22.6: 1, 45.0: 1, 90.0: 2, 135.0: 3, 180.0: 4, 225.0: 5, 270.0: 6, 315.0: 7, 337.4: 7, 337.6: 0, 359.9: 0}
	for b in want:
		if ML.dir_index(b) != int(want[b]):
			e.append("bearing %s -> %d, want %d" % [b, ML.dir_index(b), want[b]])
	if ML.bearing_clear(22.5) or ML.bearing_clear(24.0) or not ML.bearing_clear(45.0) or ML.bearing_clear(337.5):
		e.append("bearing_clear wrong near sector borders")
	return e


func test_kinds() -> Array:
	var e: Array = []
	var ids := {}
	for p in ML.places():
		ids[str(p["id"])] = p
	for id in ML.kind_ids():
		if not ids.has(id):
			e.append("kind for unknown place " + str(id))
		if not ML.KINDS.has(ML.kind_of(str(id))):
			e.append("bad kind for " + str(id))
	for k in ML.KINDS:
		var n := 0
		for id in ML.kind_ids():
			if ML.kind_of(str(id)) == k:
				n += 1
		if n < 3:
			e.append("kind %s needs several places" % k)
	if ML.kind_of("hue") != "capital" or ML.kind_of("dien_bien") != "battle":
		e.append("sample kinds wrong")
	return e


func test_rounds() -> Array:
	var e: Array = []
	for s in 40:
		var r: Array = ML.make_round(s, 9)
		if r.size() != 9:
			e.append("seed %d: round has %d questions" % [s, r.size()])
			continue
		for q in r:
			match str(q["type"]):
				"symbol":
					var ms: Array = q["marks"]
					if ms.size() != 3:
						e.append("symbol needs 3 marks")
					var n := 0
					for m in ms:
						if m["kind"] == q["kind"]:
							n += 1
							if m["id"] != q["answer"]:
								e.append("answer mark mismatch")
						if ML.kind_of(str(m["id"])) != str(m["kind"]):
							e.append("mark kind differs from data")
					if n != 1:
						e.append("exactly one mark of the asked kind")
					if not ML.spread(ms.map(func(m): return str(m["id"])), ML.SYMBOL_SPREAD):
						e.append("symbol markers too close")
					for m in ms:
						if ML.uncertain(str(m["id"])):
							e.append("uncertain place in a symbol question")
				"direction":
					if ML.uncertain(str(q["from"])) or ML.uncertain(str(q["to"])):
						e.append("uncertain place in a direction question")
					if int(q["answer"]) != ML.direction(str(q["from"]), str(q["to"])) or not ML.bearing_clear(float(q["bearing"])):
						e.append("direction answer or margin wrong")
					if ML.dist_deg(str(q["from"]), str(q["to"])) < ML.MIN_DIST:
						e.append("places too close for a direction question")
				"extreme":
					var ids: Array = q["ids"]
					if not ML.spread(ids, ML.EXTREME_SPREAD):
						e.append("extreme options overlap on the map")
					if ids.size() != 4 or ids.has("") or int(q["answer"]) < 0 or int(q["answer"]) > 3:
						e.append("extreme options")
					if ML.uncertain(str(ids[int(q["answer"])])):
						e.append("uncertain place is the answer")
				_:
					e.append("unknown question type")
	return e


func test_deterministic() -> Array:
	var e: Array = []
	if str(ML.make_round(7, 9)) != str(ML.make_round(7, 9)):
		e.append("same seed must give the same round")
	if str(ML.make_round(7, 9)) == str(ML.make_round(8, 9)):
		e.append("different seeds should differ")
	var l: Dictionary = ML.make_legend(3)
	if (l["symbols"] as Array).size() != 4 or (l["lines"] as Array).size() != 4:
		e.append("legend needs 4 symbols and 4 lines")
	for k in ML.LEGEND_KINDS:
		if not (l["symbols"] as Array).has(k) or not (l["lines"] as Array).has(k):
			e.append("legend lacks " + k)
	return e


func test_extremes_truth() -> Array:
	var e: Array = []
	if ML.lat("hue") >= ML.lat("co_loa") or ML.lat("sai_gon") >= ML.lat("hue"):
		e.append("latitude order in data")
	if ML.coast_km("da_nang") >= ML.coast_km("hoa_lu") and ML.coast_km("da_nang") > 60.0:
		e.append("Da Nang is on the coast")
	if ML.coast_km("dien_bien") <= ML.coast_km("hue"):
		e.append("Dien Bien is far inland compared with Hue")
	for s in 25:
		for q in ML.make_round(s, 9):
			if str(q["type"]) != "extreme":
				continue
			var best := -1
			var bv := INF
			for i in 4:
				var v: float = ML.measure(str(q["what"]), str(q["ids"][i]))
				if v < bv:
					bv = v
					best = i
			if best != int(q["answer"]):
				e.append("extreme answer is not the measured best (seed %d)" % s)
	return e


func test_sea_truth() -> Array:
	var e: Array = []
	var coastal := ["da_nang", "hoi_an", "rach_gam", "bach_dang", "sai_gon"]
	var inland := ["dien_bien", "yen_bai", "lam_son", "buon_ma_thuot"]
	for c in coastal:
		for i in inland:
			if ML.coast_km(c) >= ML.coast_km(i):
				e.append("%s should be nearer the sea than %s" % [c, i])
	return e


func test_symbol_pool() -> Array:
	var e: Array = []
	for k in ML.KINDS:
		var pool: Array = ML.symbol_pool(k)
		if pool.size() < 3:
			e.append("symbol pool for %s is too small" % k)
		for id in pool:
			if ML.uncertain(str(id)) or ML.kind_of(str(id)) != k:
				e.append("bad pool entry %s" % id)
		for id in ["me_linh", "thang_long", "hat_mon", "yen_bai", "sai_gon", "da_nang"]:
			if pool.has(id):
				e.append("ambiguous place %s must not be in the symbol pool" % id)
	if ML.spread(["ngoc_hoi", "dong_da"], 0.1) or ML.spread(["co_loa", "hat_mon"], 0.1):
		e.append("places whose labels would overlap must fail spread()")
	return e


func test_explain_text() -> Array:
	var e: Array = []
	root.get_node("Loc").lang = "vi"
	var n: Control = await _open({"seed": 1})
	var q := {"type": "direction", "from": "co_loa", "to": "hue", "answer": ML.direction("co_loa", "hue"),
		"bearing": ML.bearing("co_loa", "hue")}
	var lines: Array = n.explain(q)
	if lines.size() != 3:
		e.append("expected 3 lines, got %d" % lines.size())
	else:
		if str(lines[0]) != "Vĩ độ của Phú Xuân thấp hơn Cổ Loa nên Phú Xuân nằm về phía nam.":
			e.append("lat line: " + str(lines[0]))
		if str(lines[1]) != "Kinh độ của Phú Xuân lớn hơn Cổ Loa nên Phú Xuân lệch về phía đông.":
			e.append("lon line: " + str(lines[1]))
		if not str(lines[2]).begins_with("Hướng đi: Nam"):
			e.append("bearing line: " + str(lines[2]))
	await _close(n)
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/map_legend_reader.json"))
	for k in d:
		if not str(k).begins_with("ldo_"):
			e.append("key without the ldo_ prefix: " + str(k))
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in " + str(k))
	var need := ["ldo_btn", "ldo_title", "ldo_note"]
	for dr in ML.DIRS:
		need.append("ldo_dir_" + dr)
	for k in ML.LEGEND_KINDS:
		need.append("ldo_sym_" + k)
	for k in need:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	if not str(d["ldo_note"]["vi"]).begins_with("Bản nháp, cần giáo viên kiểm tra"):
		e.append("draft notice missing")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/map_legend_reader.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func _right(q: Dictionary) -> Variant:
	return q["answer"]


func test_screen_quiz() -> Array:
	var e: Array = []
	_save.set_v("ldo_best", 0)
	_save.set_v("ldo_runs", 0)
	var n: Control = await _open({"seed": 5})
	n.start_quiz()
	await process_frame
	var strings := 0
	for i in 9:
		var q: Dictionary = n._round[n._qi]
		n._answer(_right(q))
		for line in n.explain(q):
			if str(line) == "" or str(line).begins_with("ldo_"):
				e.append("explanation missing a string: %s" % line)
			strings += 1
		n._answer(_right(q))   # a second answer is ignored
		n._next()
		await process_frame
	if n._score != 9:
		e.append("score %d, expected 9" % n._score)
	if int(_save.get_v("ldo_best", 0)) != 9 or int(_save.get_v("ldo_runs", 0)) != 1:
		e.append("result not saved")
	if strings < 9:
		e.append("every answer needs an explanation")
	n.show_home()
	await process_frame
	await _close(n)
	return e


func test_screen_wrong() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 11, "mode": "quiz"})
	var q: Dictionary = n._round[0]   # question 0 is a symbol question
	var wrong: Variant = ""
	for m in q["marks"]:
		if m["id"] != q["answer"]:
			wrong = m["id"]
	n._answer(wrong)
	if n._score != 0 or not n._answered:
		e.append("wrong symbol answer scores nothing")
	n._next()
	await process_frame
	var d: Dictionary = n._round[n._qi]
	n._answer((int(d["answer"]) + 1) % 8)
	if n._score != 0:
		e.append("wrong direction answer scores nothing")
	if n._map.show_bearing < 0.0:
		e.append("the compass needle shows after answering a direction question")
	await _close(n)
	return e


func test_screen_legend() -> Array:
	var e: Array = []
	_save.set_v("ldo_legend_done", 0)
	var n: Control = await _open({"seed": 2, "mode": "legend"})
	n.pick_symbol("capital")
	n.pick_line("battle")   # wrong
	if n._leg_wrong != 1 or n._matched.size() != 0:
		e.append("wrong pairing counts and matches nothing")
	for k in ML.LEGEND_KINDS:
		n.pick_symbol(k)
		n.pick_line(k)
	if n._matched.size() != 4:
		e.append("all four pairs should match")
	if int(_save.get_v("ldo_legend_done", 0)) != 1:
		e.append("completion not saved")
	await _close(n)
	return e


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("ldo_best", "garbage")
	var n: Control = await _open({})
	if n.best() != 0:
		e.append("a damaged save value must not crash")
	n.show_home()
	await process_frame
	await _close(n)
	return e
