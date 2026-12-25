extends SceneTree
## Headless tests for "In tranh Dong Ho" (src/core/in_tranh_dong_ho.gd, src/ui/in_tranh_dong_ho.gd, src/data/in_tranh_dong_ho.json, src/data/ui/in_tranh_dong_ho.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/in_tranh_dong_ho_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var ITD: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	ITD = load("res://src/core/in_tranh_dong_ho.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_itd_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_designs, test_layer_order, test_ink_monotonic, test_reg_monotonic, test_swing, test_quality_stars,
		test_rank, test_daily_deterministic, test_cards, test_ui_keys, test_geometry_hatch, test_render, test_screen_flow,
		test_screen_home_gallery, test_idle, test_colour_order_rule, test_ink_drag, test_ink_gate, test_reg_relative_to_key, test_double_tap_guard,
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


func test_designs() -> Array:
	var e: Array = []
	var n: int = ITD.designs().size()
	if n < 3 or n > 6:
		e.append("design count %d" % n)
	for d in ITD.designs():
		var ord: Array = ITD.layer_order(d)
		if ord[0] != "key":
			e.append("%s: key block not first" % d["id"])
		if ord.size() < 4 or ord.size() > 5:
			e.append("%s: %d layers (want key + 3-4 colours)" % [d["id"], ord.size()])
		var hatches := {}
		for l in ord:
			if ITD.layer_def(str(l)).is_empty():
				e.append("%s: unknown layer %s" % [d["id"], l])
			hatches[ITD.hatch_of(str(l))] = true
		if hatches.size() != ord.size():
			e.append("%s: layers must differ by hatch pattern" % d["id"])
		# every colour layer has shapes
		for l in ord:
			var sh: Dictionary = ITD.layer_shapes(d, str(l))
			if sh["fills"].is_empty() and sh["lines"].is_empty():
				e.append("%s: layer %s has no shapes" % [d["id"], l])
		for part in d["parts"]:
			var pts: PackedVector2Array = ITD.part_points(part)
			for p in pts:
				if p.x < -2 or p.x > 102 or p.y < -2 or p.y > 132:
					e.append("%s: point outside the paper %s" % [d["id"], p])
					break
	return e


func test_layer_order() -> Array:
	var e: Array = []
	var d: Dictionary = ITD.designs()[0]
	if ITD.next_layer(d, []) != "key":
		e.append("first layer must be key")
	if ITD.is_valid_pick(d, [], str(d["order"][0])):
		e.append("a colour must not print before the key block")
	if not ITD.is_valid_pick(d, [], "key") or ITD.is_valid_pick(d, [], ""):
		e.append("pick validity")
	var done: Array = []
	for l in ITD.layer_order(d):
		if ITD.next_layer(d, done) != l:
			e.append("order broke at %s" % l)
		done.append(l)
	if ITD.next_layer(d, done) != "":
		e.append("complete print has no next layer")
	return e


func test_ink_monotonic() -> Array:
	var e: Array = []
	var prev := -1.0
	for i in 11:
		var s: float = ITD.ink_score(float(i) / 10.0, 0.2)
		if s < prev:
			e.append("ink_score falls with more coverage at %d" % i)
		prev = s
	prev = 2.0
	for i in 11:
		var s: float = ITD.ink_score(0.8, float(i) / 10.0)
		if s > prev:
			e.append("ink_score rises with more overlap at %d" % i)
		prev = s
	if ITD.ink_score(0.0, 0.0) != 0.0 or ITD.ink_score(1.0, 0.0) != 1.0:
		e.append("ink_score ends")
	var h: PackedInt32Array = ITD.new_ink()
	if ITD.ink_cover(h) != 0.0 or ITD.ink_overlap(h) != 0.0:
		e.append("empty pad")
	h[0] = 3
	h[1] = 1
	if absf(ITD.ink_cover(h) - 2.0 / 48.0) > 0.0001 or absf(ITD.ink_overlap(h) - 0.5) > 0.0001:
		e.append("cover / overlap values")
	if ITD.ink_cell(Vector2(0, 0), Vector2(80, 60)) != 0 or ITD.ink_cell(Vector2(79, 59), Vector2(80, 60)) != 47 or ITD.ink_cell(Vector2(80, 10), Vector2(80, 60)) != -1:
		e.append("ink_cell")
	return e


func test_reg_monotonic() -> Array:
	var e: Array = []
	var prev := 2.0
	for i in 40:
		var s: float = ITD.reg_score(float(i) * 0.5)
		if s > prev:
			e.append("reg_score rises with offset at %f" % (float(i) * 0.5))
		prev = s
	if ITD.reg_score(0.0) != 1.0 or ITD.reg_score(ITD.MAX_OFF) != 0.0 or ITD.reg_score(100.0) != 0.0:
		e.append("reg_score ends")
	if ITD.reg_score(-3.0) != ITD.reg_score(3.0):
		e.append("reg_score symmetric")
	return e


func test_swing() -> Array:
	var e: Array = []
	if ITD.swing_offset(0.0, 0) != Vector2.ZERO:
		e.append("swing starts aligned")
	if ITD.swing_offset(1.234, 2) != ITD.swing_offset(1.234, 2):
		e.append("swing deterministic")
	var mx := 0.0
	for i in 200:
		mx = maxf(mx, ITD.swing_offset(float(i) * 0.05, 1).x)
	if mx > ITD.AMP + 0.01 or mx < ITD.AMP * 0.9:
		e.append("swing amplitude %f" % mx)
	if ITD.swing_period(3) >= ITD.swing_period(0) or ITD.swing_period(0, true) <= ITD.swing_period(0):
		e.append("later layers faster, slow mode slower")
	# a perfect press exists in every swing
	for li in 5:
		var t: float = ITD.swing_period(li) * 0.5
		if ITD.reg_score(ITD.swing_offset(t, li).length()) < 0.99:
			e.append("no aligned moment for layer %d" % li)
	return e


func test_quality_stars() -> Array:
	var e: Array = []
	if ITD.layer_quality(1, 1) != 1.0 or ITD.layer_quality(0, 0) != 0.0:
		e.append("layer_quality ends")
	var prev := -1
	for i in 21:
		var s: int = ITD.stars(float(i) / 20.0)
		if s < prev:
			e.append("stars not monotonic")
		prev = s
	if ITD.stars(0.0) != 0 or ITD.stars(1.0) != 3:
		e.append("stars ends")
	if ITD.print_quality([]) != 0.0 or ITD.print_quality([{"ink": 1.0, "reg": 1.0}, {"ink": 0.0, "reg": 0.0}]) != 0.5:
		e.append("print_quality")
	if ITD.layer_quality(0.5, 0.9) < ITD.layer_quality(0.5, 0.4):
		e.append("layer_quality monotonic in reg")
	return e


func test_rank() -> Array:
	var e: Array = []
	var prev := -1
	for s in 16:
		var r: int = ITD.rank_for(s, 15)
		if r < prev:
			e.append("rank falls at %d" % s)
		prev = r
	if ITD.rank_for(0, 15) != 0 or ITD.rank_for(15, 15) != 3 or ITD.rank_for(5, 0) != 0:
		e.append("rank ends")
	return e


func test_daily_deterministic() -> Array:
	var e: Array = []
	var n: int = ITD.designs().size()
	if ITD.design_for_date(n, 2026, 2, 17) != ITD.design_for_date(n, 2026, 2, 17):
		e.append("same date, different pick")
	if ITD.day_number(1970, 1, 1) != 0 or ITD.day_number(2000, 3, 1) != 11017 or ITD.day_number(2024, 3, 1) - ITD.day_number(2024, 2, 28) != 2:
		e.append("day_number")
	var seen := {}
	for i in n:
		seen[ITD.design_for_date(n, 2026, 5, 1 + i)] = true
	if seen.size() != n:
		e.append("a full cycle must show every design once")
	if ITD.design_for_date(n, 2026, 5, 1) == ITD.design_for_date(n, 2026, 5, 2) and n > 1:
		e.append("consecutive days repeat")
	if ITD.design_for_date(0, 2026, 1, 1) != 0:
		e.append("n = 0 guard")
	return e


func test_cards() -> Array:
	var e: Array = []
	for d in ITD.designs():
		if not ITD.card_ok(d):
			e.append("%s: culture card needs text, label, confidence and a source" % d["id"])
	if not ITD.data().has("origin") or (ITD.data()["origin"]["label"] != "tradition"):
		e.append("origin must be labelled tradition")
	if not bool(ITD.data().get("draft", false)):
		e.append("draft flag")
	# no exact dates in the origin text
	var re := RegEx.new()
	re.compile("(1[0-9]{3}|20[0-9]{2})")
	for l in ["vi", "en"]:
		if re.search(str(ITD.data()["origin"]["text"][l])) != null:
			e.append("origin text must not carry an exact year (%s)" % l)
	if not ITD.card_ok({"card": {"text": {"vi": "a", "en": "b"}, "label": "tradition", "confidence": "low", "source": ["x"]}}):
		e.append("card_ok accepts a valid card")
	if ITD.card_ok({"card": {"text": {"vi": "a", "en": "b"}, "label": "tradition", "confidence": "low", "source": []}}):
		e.append("card_ok rejects no source")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	var keys := ["itd__title", "itd__btn", "itd__menu_title", "itd__blurb", "itd__draft", "itd__rank_0", "itd__rank_3", "itd__h_dots",
		"itd__lab_tradition", "itd__lab_disputed", "itd__conf_low", "itd__press", "itd__export"]
	for k in keys:
		if loc.t(k) == k:
			e.append("missing string %s" % k)
	return e


func test_geometry_hatch() -> Array:
	var e: Array = []
	var sq := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 20), Vector2(0, 20)])
	if not ITD.in_poly(Vector2(10, 10), sq) or ITD.in_poly(Vector2(25, 10), sq):
		e.append("in_poly")
	for pat in ["horiz", "diag", "cross"]:
		var segs: PackedVector2Array = ITD.hatch_segments(sq, pat, 4.0)
		if segs.size() < 4 or segs.size() % 2 != 0:
			e.append("%s: segments %d" % [pat, segs.size()])
		for p in segs:
			if p.x < -0.01 or p.x > 20.01 or p.y < -0.01 or p.y > 20.01:
				e.append("%s: segment leaves the polygon %s" % [pat, p])
				break
	if not ITD.hatch_segments(sq, "solid").is_empty() or not ITD.hatch_segments(sq, "dots").is_empty():
		e.append("solid / dots give no line segments")
	var dots: PackedVector2Array = ITD.hatch_dots(sq, 4.0)
	if dots.size() < 10:
		e.append("dots %d" % dots.size())
	for p in dots:
		if not ITD.in_poly(p, sq):
			e.append("dot outside")
			break
	# concave polygon: no segment through the notch
	var ush := PackedVector2Array([Vector2(0, 0), Vector2(30, 0), Vector2(30, 30), Vector2(20, 30), Vector2(20, 10), Vector2(10, 10), Vector2(10, 30), Vector2(0, 30)])
	var hs: PackedVector2Array = ITD.hatch_segments(ush, "horiz", 4.0)
	for i in range(0, hs.size() - 1, 2):
		var mid: Vector2 = (hs[i] + hs[i + 1]) * 0.5
		if not ITD.in_poly(mid, ush):
			e.append("hatch crosses a notch")
			break
	return e


func test_render() -> Array:
	var e: Array = []
	var d: Dictionary = ITD.designs()[0]
	var layers: Array = []
	for l in ITD.layer_order(d):
		layers.append({"id": l, "off": Vector2.ZERO, "cov": 1.0})
	var img: Image = ITD.render_image(d, layers, 2.0)
	if img.get_width() != 200 or img.get_height() != 260:
		e.append("image size")
	var paper := Color("f4e6c8")
	var non_paper := 0
	for y in range(0, 260, 3):
		for x in range(0, 200, 3):
			if absf(img.get_pixel(x, y).r - paper.r) + absf(img.get_pixel(x, y).g - paper.g) > 0.05:
				non_paper += 1
	if non_paper < 300:
		e.append("print looks empty (%d)" % non_paper)
	# a misaligned colour layer must change the picture
	var shifted: Array = layers.duplicate(true)
	shifted[1]["off"] = Vector2(9, 3)
	var img2: Image = ITD.render_image(d, shifted, 2.0)
	if img.get_data() == img2.get_data():
		e.append("registration offset has no visible effect")
	# make previews for a human look (scratch dir)
	for dd in ITD.designs():
		var ls: Array = []
		for l in ITD.layer_order(dd):
			ls.append({"id": l, "off": Vector2.ZERO, "cov": 1.0})
		ITD.render_image(dd, ls, 3.0).save_png("user://_itd_preview_%s.png" % dd["id"])
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/in_tranh_dong_ho.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func _buttons(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button and not load("res://src/ui/ui.gd").is_back(c):
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _wipe_all(n: Control) -> void:
	for c in ITD.INK_COLS * ITD.INK_ROWS:
		n._last_cell = -1
		n._mark(c)


func test_screen_flow() -> Array:
	var e: Array = []
	var n: Control = await _open({"design": "ga", "date": [2026, 3, 1]})
	if n._stage != n.Stage.PICK:
		e.append("start_print should land on PICK")
	n._pick("vang")   # wrong: key first
	if n._stage != n.Stage.PICK:
		e.append("wrong block accepted")
	var done_before := 0
	for i in 4:
		var id: String = ITD.layer_order(n._design)[i]
		n._pick(id)
		if n._stage != n.Stage.INK:
			e.append("pick %s did not open inking" % id)
			break
		n._to_swing()
		if n._stage != n.Stage.INK:
			e.append("must not press an uninked block")
		_wipe_all(n)
		await process_frame
		n._to_swing()
		if n._stage != n.Stage.SWING:
			e.append("swing stage missing")
			break
		n._t = ITD.swing_period(i) * 0.5   # aligned
		n.press_now()
		done_before += 1
	if n._stage != n.Stage.DONE:
		e.append("print not finished, stage %d" % n._stage)
	if n._done.size() != 4:
		e.append("layers printed %d" % n._done.size())
	var q: float = n._result["q"]
	if q < 0.9:
		e.append("a perfect print scored %f" % q)
	if n.stars_of("ga") != 3:
		e.append("stars saved %d" % n.stars_of("ga"))
	if n._gallery().size() != 1:
		e.append("gallery record missing")
	var path: String = n.do_export()
	if path == "" or not FileAccess.file_exists(path):
		e.append("export failed: %s" % path)
	await _close(n)
	# a sloppy print scores lower
	var m: Control = await _open({"design": "ga", "date": [2026, 3, 1]})
	for i in 4:
		m._pick(ITD.layer_order(m._design)[i])
		_wipe_all(m)
		m._to_swing()
		m.press_at(Vector2(18, 6))
	if float(m._result["q"]) >= q or m.stars_of("ga") != 3:
		e.append("sloppy print should score lower and not lower saved stars")
	if m._done[0]["reg"] > 0.1:
		e.append("big offset registration")
	var shot: Control = m
	m._view_rec = {}
	await _close(shot)
	return e


func test_screen_home_gallery() -> Array:
	var e: Array = []
	var n: Control = await _open({"date": [2026, 3, 1]})
	if n._stage != n.Stage.HOME:
		e.append("home first")
	for b in _buttons(n):
		if b.custom_minimum_size.y < 52.0:
			e.append("small touch target: %s" % b.text)
	var cid: String = n.commission_id()
	if cid != ITD.ids()[ITD.design_for_date(ITD.ids().size(), 2026, 3, 1)]:
		e.append("commission")
	for id in ITD.ids():
		n.show_card(id)
		await process_frame
	n.show_gallery()
	await process_frame
	var g: Array = n._gallery()
	if g.is_empty():
		e.append("gallery should hold the prints of the previous tests")
	else:
		n.view_record(g[0])
		await process_frame
		if n._stage != n.Stage.DONE or n._done.is_empty():
			e.append("viewing a record")
		n._board.queue_redraw()
		await process_frame
	n._toggle_slow()
	if not n._slow:
		e.append("slow toggle")
	await _close(n)
	return e


func test_idle() -> Array:
	var e: Array = []
	var n: Control = await _open({"design": "tet", "date": [2026, 3, 1]})
	if not n.platform_idle():
		e.append("pick stage must be idle")
	n._pick("key")
	_wipe_all(n)
	await process_frame
	if not n.platform_idle():
		e.append("ink stage must be idle")
	n._to_swing()
	if n.platform_idle():
		e.append("swing stage animates")
	n.press_at(Vector2.ZERO)
	if not n.platform_idle():
		e.append("idle again after the press")
	# ink strokes are batched: many marks, one pending flush
	n._pick("vang")
	n._flush_queued = false
	for c in 10:
		n._last_cell = -1
		n._mark(c)
	if not n._flush_queued:
		e.append("strokes should queue one flush")
	await process_frame
	if n._flush_queued:
		e.append("flush ran")
	await _close(n)
	return e


const DARK_RANK := {"vang": 0, "xanh": 1, "do": 2, "lam": 3}   ## the rule shown on screen: lighter before darker


func test_colour_order_rule() -> Array:
	var e: Array = []
	for d in ITD.designs():
		var last := -1
		for l in d["order"]:
			var r: int = DARK_RANK.get(str(l), -1)
			if r < 0 or r < last:
				e.append("%s: colour order %s breaks 'lighter before darker'" % [d["id"], d["order"]])
				break
			last = r
	return e


func test_ink_drag() -> Array:
	var e: Array = []
	var size := Vector2(200, 150)
	# a fast swipe across the pad (one event) still wipes every cell on the line
	var cells: Array = ITD.ink_cells_between(Vector2(1, 10), Vector2(199, 10), size)
	if cells.size() != ITD.INK_COLS - 1:
		e.append("swipe crossed %d cells, want %d" % [cells.size(), ITD.INK_COLS - 1])
	var diag: Array = ITD.ink_cells_between(Vector2(1, 1), Vector2(199, 149), size)
	if diag.size() < ITD.INK_COLS - 1 or diag.has(-1):
		e.append("diagonal swipe cells %d" % diag.size())
	if not ITD.ink_cells_between(Vector2(5, 5), Vector2(6, 5), size).is_empty():
		e.append("a move inside one cell adds no cell")
	return e


func test_ink_gate() -> Array:
	var e: Array = []
	var n: Control = await _open({"design": "tet", "date": [2026, 3, 1]})
	n._pick("key")
	n._mark(0)
	n._to_swing()
	if n._stage != n.Stage.INK:
		e.append("one wiped cell must not unlock the press")
	if n._msg == null or n._msg.text == "":
		e.append("a dead button must say why")
	_wipe_all(n)
	n._to_swing()
	if n._stage != n.Stage.SWING:
		e.append("full ink should unlock the press")
	if absf(n.current_offset().x) < 1.0:
		e.append("the swing must not start aligned")
	await _close(n)
	return e


func test_reg_relative_to_key() -> Array:
	var e: Array = []
	var layers: Array = [{"id": "key", "off": Vector2(10, 3.5)}, {"id": "vang", "off": Vector2(10, 3.5)}, {"id": "xanh", "off": Vector2(0, 0)}]
	if ITD.layer_reg(layers, 0) >= 1.0:
		e.append("key block off the marks is not perfect")
	if ITD.layer_reg(layers, 1) < 1.0:
		e.append("a colour block on the key outline is perfect")
	if ITD.layer_reg(layers, 2) >= 1.0:
		e.append("a colour block away from the key outline is not perfect")
	return e


func test_double_tap_guard() -> Array:
	var e: Array = []
	var n: Control = await _open({"design": "tet", "date": [2026, 3, 1]})
	if not n._locked():
		e.append("a fresh page must ignore taps for a moment")
	var hit := [0]
	var cb: Callable = n._g(func(): hit[0] += 1)
	cb.call()
	if hit[0] != 0:
		e.append("guarded button ran during the lock")
	n._lock_until = 0
	cb.call()
	if hit[0] != 1:
		e.append("guarded button must run after the lock")
	await _close(n)
	return e
