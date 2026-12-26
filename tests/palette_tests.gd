extends SceneTree
## Headless tests for the colour-blind palette (src/core/palette.gd, access.gd marks, access_panel.gd selector).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/palette_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var P: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	P = load("res://src/core/palette.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_palette_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_default_unchanged, test_setting, test_contrast, test_simulation, test_min_delta,
		test_symbols, test_marks_follow, test_strings, test_screen, test_pick_helpers, test_quiz_colours, test_text_color,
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


func test_default_unchanged() -> Array:
	var e: Array = []
	if P.mode() != "default":
		e.append("fresh save is not default")
	var A: GDScript = load("res://src/core/access.gd")
	if P.color("ok") != A.OK_COL or P.color("bad") != A.BAD_COL or P.color("warn") != A.WARN_COL:
		e.append("default mark colours changed")
	if P.color("ally") != Color("4df259") or P.color("enemy") != Color("ff6633"):
		e.append("default ally / enemy colours changed")
	for m in P.MODES:
		for r in P.ROLES:
			if not P.TABLE[m].has(r):
				e.append("%s lacks %s" % [m, r])
	return e


func test_setting() -> Array:
	var e: Array = []
	if P.clean_mode("nonsense") != "default" or P.clean_mode(5) != "default":
		e.append("bad value not cleaned")
	P.set_mode("tritanopia")
	if _save.get_v("pal_mode", "") != "tritanopia" or P.color("ok") != Color("008a63"):
		e.append("set_mode did not apply")
	_save.set_v("pal_mode", "junk")
	if P.mode() != "default":
		e.append("junk in save not read as default")
	P.set_mode("default")
	return e


func test_contrast() -> Array:
	var e: Array = []
	if absf(P.contrast_ratio(Color.BLACK, Color.WHITE) - 21.0) > 0.01:
		e.append("black/white is not 21")
	if absf(P.contrast_ratio(Color.WHITE, Color.WHITE) - 1.0) > 0.001:
		e.append("same colour is not 1")
	if absf(P.contrast_ratio(Color("777777"), Color.WHITE) - 4.48) > 0.05:
		e.append("777777 on white should be about 4.48, got %f" % P.contrast_ratio(Color("777777"), Color.WHITE))
	return e


func test_simulation() -> Array:
	var e: Array = []
	for d in P.DEFICIENCIES:
		for c in [Color.WHITE, Color.BLACK, Color("808080")]:
			if P.delta_e(c, P.simulate(c, d)) > 3.0:
				e.append("%s moves neutral %s" % [d, str(c)])
	if P.delta_e(Color("ff0000"), Color("00ff00"), "deuteranopia") > P.delta_e(Color("ff0000"), Color("00ff00")) * 0.5:
		e.append("red/green should collapse under deuteranopia")
	if P.simulate(Color("123456"), "") != Color("123456"):
		e.append("empty deficiency should be identity")
	# the default red vs green is the pair that really gets confused
	if P.pair_delta("default", "ally", "enemy", "deuteranopia") >= P.MIN_DELTA:
		e.append("default ally/enemy expected to be weak under deuteranopia (sanity check of the simulation)")
	return e


func test_min_delta() -> Array:
	var e: Array = []
	for m in ["deuteranopia", "tritanopia"]:
		for d in P.DEFICIENCIES:
			for p in P.PAIRS:
				var v: float = P.pair_delta(m, p[0], p[1], d)
				if v < P.MIN_DELTA:
					e.append("%s %s/%s under %s only %.1f" % [m, p[0], p[1], d, v])
		# normal vision too
		for p in P.PAIRS:
			if P.pair_delta(m, p[0], p[1]) < P.MIN_DELTA:
				e.append("%s %s/%s weak for normal vision" % [m, p[0], p[1]])
	if P.min_pair_delta("deuteranopia") < P.MIN_DELTA or P.min_pair_delta("tritanopia") < P.MIN_DELTA:
		e.append("min_pair_delta below the floor")
	return e


func test_symbols() -> Array:
	var e: Array = []
	for m in P.MODES:
		for r in ["ok", "bad"]:
			var c: float = P.contrast_ratio(P.color_for(m, r), P.PALE)
			if c < P.MIN_CONTRAST:
				e.append("%s %s tick contrast %.2f" % [m, r, c])
		if P.contrast_ratio(P.color_for(m, "warn"), P.INK) < P.MIN_CONTRAST:
			e.append("%s warn bar contrast" % m)
		for r in P.ROLES:
			if m != "default" and P.contrast_ratio(P.color_for(m, r), P.INK) < P.MIN_CONTRAST:
				e.append("%s %s against ink outline" % [m, r])
	return e


func test_marks_follow() -> Array:
	var e: Array = []
	var A: GDScript = load("res://src/core/access.gd")
	for m in P.MODES:
		P.set_mode(m)
		for k in ["ok", "bad", "warn"]:
			var c: Control = A.mark(k, 32.0)
			root.add_child(c)
			await process_frame
			c.queue_free()
	P.set_mode("default")
	return e


func test_strings() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	var keys := ["pal_title", "pal_note"]
	for m in P.MODES:
		keys.append("pal_mode_" + m)
	for r in P.ROLES:
		keys.append("pal_role_" + r)
	for lang in ["vi", "en"]:
		loc.set_language(lang)
		for k in keys:
			var s: String = loc.t(k)
			if s == k or s.strip_edges() == "":
				e.append("missing %s in %s" % [k, lang])
	loc.set_language("vi")
	return e


func test_screen() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	for lang in ["vi", "en"]:
		loc.set_language(lang)
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			for m in P.MODES:
				P.set_mode(m)
				root.size = size
				var n: Control = (load("res://src/ui/access_panel.gd") as GDScript).new()
				n.set("args", {})
				n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				root.add_child(n)
				await process_frame
				await process_frame
				if not bool(n.call("_buttons_ok")):
					e.append("button < 56 px: %s %s %s" % [lang, str(size), m])
				var row := n.find_child("PaletteRow", true, false)
				if row == null or row.get_child_count() != 3:
					e.append("no palette selector")
				else:
					var on := 0
					for b in row.get_children():
						if (b as Button).button_pressed:
							on += 1
					if on != 1 or not (row.get_child(P.MODES.find(m)) as Button).button_pressed:
						e.append("selected mode not shown (pressed): %d" % on)
				var sw := n.find_child("PaletteSwatches", true, false)
				if sw == null or sw.get_child_count() != P.ROLES.size():
					e.append("no swatches")
				n.queue_free()
				await process_frame
	# pressing a selector button changes the setting
	P.set_mode("default")
	root.size = Vector2i(1280, 720)
	var n2: Control = (load("res://src/ui/access_panel.gd") as GDScript).new()
	n2.set("args", {})
	n2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n2)
	await process_frame
	var row2 := n2.find_child("PaletteRow", true, false)
	(row2.get_child(2) as Button).pressed.emit()
	if P.mode() != "tritanopia":
		e.append("selector did not set mode")
	n2.queue_free()
	await process_frame
	var n3: Control = (load("res://src/ui/access_panel.gd") as GDScript).new()
	n3.set("args", {})
	root.add_child(n3)
	await process_frame
	n3.call("reset_defaults")
	if P.mode() != "default":
		e.append("reset did not restore default palette")
	n3.queue_free()
	await process_frame
	loc.set_language("vi")
	return e


func test_pick_helpers() -> Array:
	var e: Array = []
	var legacy := Color(0.3, 0.7, 0.3)
	P.set_mode("default")
	if P.pick("ok", legacy) != legacy or P.pale("ok", Color("bfe0a8")) != Color("bfe0a8"):
		e.append("default mode must return the legacy literal")
	P.set_mode("deuteranopia")
	if P.pick("ok", legacy) != P.color_for("deuteranopia", "ok") or P.pick("enemy", legacy) != Color("d55e00"):
		e.append("deuteranopia pick is not the palette colour")
	P.set_mode("default")
	return e


func test_quiz_colours() -> Array:
	var e: Array = []
	var Q: GDScript = load("res://src/ui/quiz_panel.gd")
	var UIs: GDScript = load("res://src/ui/ui.gd")
	var q: Dictionary = root.get_node("Data").quiz[0]
	var ans := int(q.get("answer", 0))
	var wrong := 0 if ans != 0 else 1
	for m in ["default", "deuteranopia"]:
		P.set_mode(m)
		var qp: Control = Q.new()
		qp.set("question", q)
		root.add_child(qp)
		await process_frame
		qp.call("_pick", wrong)
		var good: StyleBoxFlat = null
		var bad: StyleBoxFlat = null
		for pair in qp.get("_buttons"):
			var sb := (pair[1] as Button).get_theme_stylebox("disabled") as StyleBoxFlat
			if pair[0] == ans:
				good = sb
			elif pair[0] == wrong:
				bad = sb
		if good == null or bad == null:
			e.append("quiz boxes missing in %s" % m)
		else:
			var want_ok: Color = UIs.GREEN if m == "default" else P.color("ok")
			var want_bad: Color = UIs.RED if m == "default" else P.color("bad")
			if good.border_color != want_ok or bad.border_color != want_bad:
				e.append("quiz border colours wrong in %s" % m)
		qp.queue_free()
		await process_frame
	P.set_mode("default")
	return e


func test_text_color() -> Array:
	var e: Array = []
	for m in P.MODES:
		for r in P.ROLES:
			var c: Color = P.text_color_for(m, r)
			var cr: float = P.contrast_ratio(c, P.PALE)
			if m == "default":
				if r != "warn" and c != P.color_for(m, r):
					e.append("default %s text colour must be the old colour" % r)
				# ally / enemy keep their old default colours (ally / enemy are never text; warn as text is darkened to 4.5)
				if (r == "ok" or r == "bad" or r == "warn") and cr < 4.5:
					e.append("default %s text contrast %.2f" % [r, cr])
			elif cr < 4.5:
				e.append("%s %s text contrast %.2f on paper" % [m, r, cr])
	P.set_mode("deuteranopia")
	if P.contrast_ratio(P.text_color("warn"), P.PALE) < 4.5:
		e.append("text_color() does not follow the saved mode")
	P.set_mode("default")
	return e
