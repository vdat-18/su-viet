extends SceneTree
## Headless tests for "Mot ngay cua em o thoi xua" (src/core/day_in_life.gd, src/data/day_in_life.json,
## src/ui/day_in_life.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/day_in_life_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var DIL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	DIL = load("res://src/core/day_in_life.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_day_in_life_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_cards_exist, test_conf_rules, test_recon_marked,
		test_order, test_summary, test_ui_keys, test_screen_walk, test_screen_direct_role, test_conf_text_contrast,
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


func _bilingual(d: Variant, where: String, e: Array) -> void:
	if not (d is Dictionary) or str(d.get("vi", "")) == "" or str(d.get("en", "")) == "":
		e.append("missing vi/en at " + where)


func test_counts() -> Array:
	var e: Array = []
	var n: int = DIL.count()
	if n < 3 or n > 4:
		e.append("need 3-4 roles, have %d" % n)
	for r in DIL.roles():
		if DIL.moments(str(r["id"])).size() != DIL.MOMENTS:
			e.append("role %s needs %d moments" % [r["id"], DIL.MOMENTS])
	return e


func test_data_valid() -> Array:
	var e: Array = []
	if not bool(DIL.data().get("check", false)):
		e.append("draft flag check must be true")
	var seen_ids := {}
	for r in DIL.roles():
		var rid := str(r["id"])
		if seen_ids.has(rid):
			e.append("duplicate role " + rid)
		seen_ids[rid] = true
		for k in ["name", "years", "intro"]:
			_bilingual(r.get(k), "%s.%s" % [rid, k], e)
		for mi in DIL.moments(rid).size():
			var m: Dictionary = DIL.moment(rid, mi)
			_bilingual(m.get("time"), "%s[%d].time" % [rid, mi], e)
			_bilingual(m.get("scene"), "%s[%d].scene" % [rid, mi], e)
			var cs: Array = m.get("choices", [])
			if cs.size() != DIL.CHOICES:
				e.append("%s[%d] needs %d choices" % [rid, mi, DIL.CHOICES])
			for ci in cs.size():
				var c: Dictionary = cs[ci]
				for k in ["vi", "en", "why_vi", "why_en", "card", "conf"]:
					if str(c.get(k, "")) == "":
						e.append("%s[%d][%d] empty %s" % [rid, mi, ci, k])
				if str(c.get("vi", "")).length() > 70:
					e.append("%s[%d][%d] action text too long for a button" % [rid, mi, ci])
	return e


func test_cards_exist() -> Array:
	var e: Array = []
	for r in DIL.roles():
		for m in r["moments"]:
			for c in m["choices"]:
				if DIL.card(str(c["card"])).is_empty():
					e.append("missing daily_life card %s" % c["card"])
	return e


func test_conf_rules() -> Array:
	var e: Array = []
	for r in DIL.roles():
		var period := str(r["p"])
		for m in r["moments"]:
			for c in m["choices"]:
				var cf := str(c["conf"])
				if not DIL.conf_valid(cf):
					e.append("bad conf %s" % cf)
					continue
				var cd: Dictionary = DIL.card(str(c["card"]))
				if cd.is_empty():
					continue
				if str(cd["p"]) != period:
					e.append("card %s is from period %s, role is %s" % [c["card"], cd["p"], period])
				# A verified label needs a verified card.
				if cf == "true" and str(cd["kind"]) != "true":
					e.append("%s: conf true but card %s is %s" % [c["vi"], c["card"], cd["kind"]])
				# A reconstructed action must say so in its explanation.
				if cf == "recon" and not (str(c["why_vi"]).contains("phỏng dựng") or str(c["why_vi"]).contains("Phỏng dựng")):
					e.append("recon choice without 'phong dung' in why: %s" % c["vi"])
	return e


func test_recon_marked() -> Array:
	var e: Array = []
	# every moment keeps at least one sourced action and every role has some reconstructed ones
	for r in DIL.roles():
		var recon := 0
		for m in r["moments"]:
			var sourced := 0
			for c in m["choices"]:
				if str(c["conf"]) == "recon":
					recon += 1
				else:
					sourced += 1
			if sourced < 1:
				e.append("%s %s has no sourced action" % [r["id"], m["id"]])
		if str(r["id"]) in ["dongson", "ly"] and recon < 3:
			e.append("%s should flag its imagined actions as reconstructed" % r["id"])
	return e


func test_order() -> Array:
	var e: Array = []
	for s in 20:
		var o: Array = DIL.order(s, "ly", 1)
		var sorted := o.duplicate()
		sorted.sort()
		if sorted != [0, 1, 2]:
			e.append("order is not a permutation: %s" % str(o))
		if DIL.order(s, "ly", 1) != o:
			e.append("order not deterministic")
	var firsts := {}
	for s in 60:
		firsts[(DIL.order(s, "tran", 0) as Array)[0]] = true
	if firsts.size() < 2:
		e.append("order never varies")
	return e


func test_summary() -> Array:
	var e: Array = []
	var s: Dictionary = DIL.summary("dongson", [0, 2, 2, 0, 0])
	if int(s["true"]) + int(s["disputed"]) + int(s["recon"]) != 5:
		e.append("summary should count every pick: %s" % str(s))
	if int(s["recon"]) != 2 or int(s["true"]) != 2 or int(s["disputed"]) != 1:
		e.append("dongson picks [0,2,2,0,0] should be 2 true, 1 disputed, 2 recon, got %s" % str(s))
	if int(DIL.summary("ly", [])["true"]) != 0:
		e.append("empty picks")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/day_in_life.json"))
	for k in d:
		if not str(k).begins_with("dil_"):
			e.append("key without dil_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/day_in_life.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(dil_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["dil_btn", "dil_menu_title", "dil_blurb", "dil_conf_true", "dil_conf_disputed", "dil_conf_recon"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	if src.contains("_process") or src.contains("create_tween"):
		e.append("screen must stay static")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/day_in_life.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func test_screen_walk() -> Array:
	var e: Array = []
	_save.set_v("dil_done", {})
	_save.set_v("dil_runs", 0)
	var n: Control = await _open({"seed": 5})
	n.show_home()
	await process_frame
	var ids: Array = DIL.ids()
	for rid in ids:
		n.start_role(str(rid))
		await process_frame
		for i in DIL.MOMENTS:
			n.show_moment()
			await process_frame
			n.choose(i % 3)
			await process_frame
			# a second tap on the same moment must not add a pick
			n.choose(0)
			if n._picks.size() != i + 1:
				e.append("double tap added a pick (%d)" % n._picks.size())
			n._next()
			await process_frame
		if n._picks.size() != DIL.MOMENTS:
			e.append("walk of %s did not record 5 picks" % rid)
	if n.done_count() != ids.size():
		e.append("every role finished should be marked done, got %d" % n.done_count())
	if int(_save.get_v("dil_runs", 0)) != ids.size():
		e.append("dil_runs should count walks")
	# touch targets
	n.start_role(str(ids[0]))
	n.show_moment()
	await process_frame
	for b in n.find_children("*", "Button", true, false):
		if (b as Button).custom_minimum_size.y < 56.0:
			e.append("button under 56 px: %s" % (b as Button).text)
	n.show_home()
	await process_frame
	await _close(n)
	return e


func test_screen_direct_role() -> Array:
	var e: Array = []
	var n: Control = await _open({"role": "tran", "seed": 1})
	if str(n._role) != "tran":
		e.append("direct role not opened")
	n.show_moment()
	await process_frame
	await _close(n)
	var m: Control = await _open({"role": "nope"})
	if str(m._role) != "":
		e.append("unknown role should fall back to home")
	await _close(m)
	return e


func test_conf_text_contrast() -> Array:
	var e: Array = []
	var P: GDScript = load("res://src/core/palette.gd")
	var n: Control = await _open({})
	for m in ["deuteranopia", "tritanopia"]:
		P.set_mode(m)
		for c in ["true", "disputed"]:
			var col: Color = n._conf_color(c)
			var cr: float = P.contrast_ratio(col, P.PALE)
			if cr < 4.5:
				e.append("%s [%s] confidence label contrast %.2f on paper" % [m, c, cr])
	P.set_mode("default")
	await _close(n)
	return e
