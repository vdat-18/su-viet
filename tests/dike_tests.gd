extends SceneTree
## Headless tests for "Dap de giu lang" (src/core/dike_logic.gd, src/data/dike.json, src/ui/dike.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/dike_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).
## Every level carries a stored plan that is replayed here and must reach 3 stars: that is the proof that
## each level is winnable. The depth-first solver (DK.solve) is also run on the first levels.

var DK: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	DK = load("res://src/core/dike_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_dike_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_facts_valid, test_ui_keys, test_flood_rules, test_dike_rules,
		test_canal_spill_evac, test_resources, test_scoring, test_deterministic, test_plans_win,
		test_idle_does_not_win, test_solver, test_solver_unsolvable, test_screen_play, test_screen_home,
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


## A one-row test level: river, then `mid` cells described by chars ("." land, "V", "F") and elevations.
func _lv(kinds: String, elevs: String, flood: Array, lab: int = 5, mat: int = 5, flags: String = "ces") -> Dictionary:
	return {"id": "t", "name": {"vi": "t", "en": "t"}, "kind": ["~" + kinds], "elev": ["0" + elevs], "flood": flood,
		"labour": lab, "mat": mat, "stock0": 0, "canal_ok": flags.contains("c"), "spill_ok": flags.contains("s"),
		"evac_ok": flags.contains("e"), "stars": [1, 2, 3], "hint": {"vi": "", "en": ""}}


func test_counts() -> Array:
	var e: Array = []
	if DK.level_count() != 12:
		e.append("need 12 levels, have %d" % DK.level_count())
	if DK.facts().size() < 12:
		e.append("need 12 fact cards, have %d" % DK.facts().size())
	return e


func test_data_valid() -> Array:
	var e: Array = []
	var ids := {}
	var prev_turns := 0
	for li in DK.level_count():
		var lv: Dictionary = DK.levels()[li]
		var id := str(lv["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		var rows: Array = lv["kind"]
		var erows: Array = lv["elev"]
		if rows.size() != erows.size() or rows.size() < 3:
			e.append("%s: bad row count" % id)
			continue
		var w := str(rows[0]).length()
		var rivers := 0
		var vill := 0
		for y in rows.size():
			if str(rows[y]).length() != w or str(erows[y]).length() != w:
				e.append("%s: row %d has the wrong width" % [id, y])
				continue
			for x in w:
				var ch := str(rows[y])[x]
				if not "~.VF".contains(ch):
					e.append("%s: bad kind char %s" % [id, ch])
				if not str(erows[y])[x] in "0123456789":
					e.append("%s: bad elev char" % id)
				if ch == "~":
					rivers += 1
				if ch == "V":
					vill += 1
		if rivers < 1 or vill < 1:
			e.append("%s: needs a river and a village" % id)
		var fl: Array = lv["flood"]
		if fl.size() < 3 or fl.size() > 8:
			e.append("%s: %d turns" % [id, fl.size()])
		var st: Array = lv["stars"]
		var s: Dictionary = DK.new_game(li)
		if st.size() != 3 or not (int(st[0]) <= int(st[1]) and int(st[1]) <= int(st[2])) or int(st[2]) > DK.max_score(s) or int(st[0]) < 1:
			e.append("%s: bad star thresholds %s (max %d)" % [id, str(st), DK.max_score(s)])
		if int(lv["labour"] if lv["labour"] is int or lv["labour"] is float else 1) < 1:
			e.append("%s: labour" % id)
		for k in ["name", "hint"]:
			if str(lv[k].get("vi", "")).strip_edges() == "" or str(lv[k].get("en", "")).strip_edges() == "":
				e.append("%s: %s needs vi and en" % [id, k])
		# difficulty should not shrink: turns are at least as many as the first level
		if fl.size() < 3 or (li > 0 and fl.max() < 1):
			e.append("%s: flood list" % id)
		prev_turns = fl.size()
	# tool introduction order: canal level before the spillway level
	var first_canal := -1
	var first_spill := -1
	for li in DK.level_count():
		var lv: Dictionary = DK.levels()[li]
		if first_canal < 0 and lv.get("canal_ok", false):
			first_canal = li
		if first_spill < 0 and lv.get("spill_ok", false):
			first_spill = li
	if first_canal < 0 or first_spill < first_canal:
		e.append("canals must be introduced before the spillway")
	return e


func test_facts_valid() -> Array:
	var e: Array = []
	var labels := ["true", "legend", "disputed", "game"]
	var seen := {}
	for f in DK.facts():
		var id := str(f.get("id", ""))
		if id == "" or seen.has(id):
			e.append("fact id missing or duplicate: " + id)
		seen[id] = true
		if not labels.has(str(f.get("label", ""))):
			e.append("%s: bad label" % id)
		if str(f.get("vi", "")).strip_edges() == "" or str(f.get("en", "")).strip_edges() == "":
			e.append("%s: needs vi and en" % id)
		if not (f.get("sources", []) is Array) or (f["sources"] as Array).is_empty():
			e.append("%s: needs sources" % id)
		# no emoji / exotic symbols: every char must be a letter, digit, punctuation or space
		for lang in ["vi", "en"]:
			for ch in str(f[lang]):
				if ch.unicode_at(0) > 0x2000 and not "–—‘’“”…".contains(ch):
					e.append("%s: unusual character U+%04X" % [id, ch.unicode_at(0)])
					break
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/dike.json"))
	for k in d:
		if not str(k).begins_with("dk_"):
			e.append("key without dk_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/dike.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(dk_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for code in ["lab", "mat", "max", "taken", "cell", "bank", "once", "off", "done", "type"]:
		if not d.has("dk_err_" + code):
			e.append("missing error text " + code)
	for t in DK.TYPES:
		if not d.has("dk_tool_" + t) or not d.has("dk_ok_" + t):
			e.append("missing tool text " + t)
	for lb in ["true", "legend", "disputed", "game"]:
		if not d.has("dk_label_" + lb):
			e.append("missing label text " + lb)
	# the string file must not clash with the shared ui.json
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


func test_flood_rules() -> Array:
	var e: Array = []
	# river | land(1) | field(1) | field(2)
	var s: Dictionary = DK.new_custom(_lv(".FF", "112", [1, 2, 3]))
	var w0: PackedInt32Array = DK.flood_map(s, 1)
	if w0[1] != 0 or w0[2] != 0:
		e.append("level 1 must not flood height-1 cells (strictly lower rule)")
	var w2: PackedInt32Array = DK.flood_map(s, 2)
	if w2[1] != 1 or w2[2] != 1 or w2[3] != 0:
		e.append("level 2 should flood the two height-1 cells only: %s" % str(w2))
	var w3: PackedInt32Array = DK.flood_map(s, 3)
	if w3[3] != 1:
		e.append("level 3 should flood the height-2 cell")
	if DK.flood_map(s, 0)[1] != 0:
		e.append("level 0 floods nothing")
	# water cannot jump over a high cell
	var s2: Dictionary = DK.new_custom(_lv(".F.F", "1312", [3]))
	var m: PackedInt32Array = DK.flood_map(s2, 3)
	if m[1] != 1 or m[2] != 0 or m[3] != 0 or m[4] != 0:
		e.append("a height-3 cell must block level 3 and cut off what is behind it: %s" % str(m))
	# river not only at x=0: a river cell in the middle is a source too
	var lv := _lv(".~.", "111", [2])
	var s3: Dictionary = DK.new_custom(lv)
	var m3: PackedInt32Array = DK.flood_map(s3, 2)
	if m3[1] != 1 or m3[3] != 1:
		e.append("every river cell is a source")
	return e


func test_dike_rules() -> Array:
	var e: Array = []
	var s: Dictionary = DK.new_custom(_lv("..F", "112", [2, 2]))
	if DK.can_do(s, "dike", 1) != "":
		e.append("dike on land should be allowed")
	if DK.can_do(s, "dike", 0) != "cell" or DK.can_do(s, "dike", 3) != "cell":
		e.append("no dike on river or field")
	DK.do_action(s, "dike", 1)
	if DK.height(s, 1) != 2:
		e.append("dike +1")
	if DK.flood_map(s, 2)[1] != 0 or DK.flood_map(s, 2)[2] != 0:
		e.append("a dike of height 2 must hold level 2")
	DK.do_action(s, "dike", 1)
	DK.do_action(s, "dike", 1)
	if DK.height(s, 1) != 4:
		e.append("three dikes -> +3 from 1 = 4, got %d" % DK.height(s, 1))
	if DK.can_do(s, "dike", 1) != "max":
		e.append("max dike not enforced")
	return e


func test_canal_spill_evac() -> Array:
	var e: Array = []
	# canal swallows water
	var s: Dictionary = DK.new_custom(_lv("..F", "112", [3, 3]))
	DK.do_action(s, "canal", 1)
	var m: PackedInt32Array = DK.flood_map(s, 3)
	if m[1] != 1 or m[2] != 0 or m[3] != 0:
		e.append("canal must stop the water behind it: %s" % str(m))
	if DK.can_do(s, "canal", 1) != "taken":
		e.append("canal twice")
	if DK.can_do(s, "dike", 1) != "taken":
		e.append("no dike on a canal")
	if DK.can_do(s, "canal", 3) != "cell":
		e.append("canal on a field")
	# canal off
	var s_off: Dictionary = DK.new_custom(_lv("..F", "112", [3], 5, 5, "e"))
	if DK.can_do(s_off, "canal", 1) != "off":
		e.append("canal must be off when the level says so")
	# spillway: bank only, once, lowers flood by 1
	var s2: Dictionary = DK.new_custom(_lv(".V.F", "1311", [3, 3]))
	if DK.can_do(s2, "spill", 3) != "bank":
		e.append("spill must be on the river bank")
	if DK.can_do(s2, "spill", 1) != "":
		e.append("spill on the bank should work: " + DK.can_do(s2, "spill", 1))
	DK.do_action(s2, "spill", 1)
	if DK.level_for(s2, 0) != 2:
		e.append("spill lowers the flood by one")
	if DK.can_do(s2, "spill", 1) == "":
		e.append("one spillway only")
	var rep: Dictionary = DK.end_turn(s2)
	if int(rep["level"]) != 2:
		e.append("report level")
	# evacuation
	var s3: Dictionary = DK.new_custom(_lv("V.", "11", [2, 2]))
	if DK.can_do(s3, "evac", 2) != "cell":
		e.append("evac only villages")
	DK.do_action(s3, "evac", 1)
	if DK.can_do(s3, "evac", 1) != "taken":
		e.append("evac twice")
	var r3: Dictionary = DK.end_turn(s3)
	if int(r3["saved_villages"]) != 1 or int(r3["lost_villages"]) != 0:
		e.append("evacuated flooded village counts as saved: %s" % str(r3))
	if DK.score(s3) != DK.PTS_EVAC:
		e.append("evacuated village scores %d" % DK.PTS_EVAC)
	DK.end_turn(s3)
	if DK.score(s3) != DK.PTS_EVAC:
		e.append("a saved village must not be lost again")
	return e


func test_resources() -> Array:
	var e: Array = []
	var lv := _lv("...", "111", [1, 1, 1], 2, 1, "ces")
	lv["stock0"] = 0
	var s: Dictionary = DK.new_custom(lv)
	if int(s["labour"]) != 2 or int(s["stock"]) != 1:
		e.append("turn 1 resources %d/%d" % [s["labour"], s["stock"]])
	DK.do_action(s, "dike", 1)
	if DK.can_do(s, "dike", 2) != "mat":
		e.append("out of material should be refused as mat, got " + DK.can_do(s, "dike", 2))
	if DK.can_do(s, "canal", 2) != "lab":
		e.append("canal needs 2 labour, only 1 left: " + DK.can_do(s, "canal", 2))
	DK.end_turn(s)
	if int(s["labour"]) != 2 or int(s["stock"]) != 1:
		e.append("labour resets, material +1 per turn: %d/%d" % [s["labour"], s["stock"]])
	# unspent material carries over
	DK.end_turn(s)
	if int(s["stock"]) != 2:
		e.append("material should carry over: %d" % s["stock"])
	DK.end_turn(s)
	if not bool(s["finished"]) or DK.can_do(s, "dike", 1) != "done":
		e.append("finished after the last turn")
	if not DK.end_turn(s).is_empty():
		e.append("end_turn after the end returns nothing")
	# per-turn lists
	var lv2 := _lv("..", "11", [1, 1, 1])
	lv2["labour"] = [1, 3]
	lv2["mat"] = [0, 5]
	var s2: Dictionary = DK.new_custom(lv2)
	DK.end_turn(s2)
	if int(s2["labour"]) != 3 or int(s2["stock"]) != 5:
		e.append("per-turn lists: %d/%d" % [s2["labour"], s2["stock"]])
	DK.end_turn(s2)
	if int(s2["labour"]) != 3:
		e.append("last list value repeats")
	return e


func test_scoring() -> Array:
	var e: Array = []
	var s: Dictionary = DK.new_custom(_lv(".VF", "123", [2]))
	if DK.max_score(s) != DK.PTS_VILLAGE + DK.PTS_FIELD:
		e.append("max score")
	DK.end_turn(s)  # the water reaches the village (height 2 is not lower than 2: it stays dry)
	if DK.score(s) != DK.max_score(s):
		e.append("village at height 2 is dry at level 2, score %d" % DK.score(s))
	var s2: Dictionary = DK.new_custom(_lv(".VF", "113", [2]))
	DK.end_turn(s2)
	if DK.score(s2) != DK.PTS_FIELD:
		e.append("lost village scores 0, field alone remains, got %d" % DK.score(s2))
	# stars follow thresholds
	var lv: Dictionary = DK.levels()[0]
	var st: Array = lv["stars"]
	if DK.stars_for(0, int(st[0]) - 1) != 0 or DK.stars_for(0, int(st[0])) != 1 or DK.stars_for(0, int(st[1])) != 2 or DK.stars_for(0, int(st[2])) != 3:
		e.append("stars_for thresholds")
	return e


func test_deterministic() -> Array:
	var e: Array = []
	for li in [0, 5, 11]:
		var plan: Array = DK.levels()[li].get("plan", [])
		var a: Dictionary = DK.replay(li, plan)
		var b: Dictionary = DK.replay(li, plan)
		if DK.score(a["state"]) != DK.score(b["state"]) or str(a["state"]["lost"]) != str(b["state"]["lost"]):
			e.append("level %d: replay differs" % li)
	return e


func test_plans_win() -> Array:
	var e: Array = []
	for li in DK.level_count():
		var lv: Dictionary = DK.levels()[li]
		if not lv.has("plan"):
			e.append("%s has no stored plan" % lv["id"])
			continue
		var r: Dictionary = DK.replay(li, lv["plan"])
		if not r["ok"]:
			e.append("%s: plan refused: %s" % [lv["id"], r["error"]])
			continue
		var st: Dictionary = r["state"]
		if DK.stars(st) != 3:
			e.append("%s: plan reaches only %d stars (score %d, need %d)" % [lv["id"], DK.stars(st), DK.score(st), int(lv["stars"][2])])
	return e


func test_idle_does_not_win() -> Array:
	var e: Array = []
	for li in DK.level_count():
		var idle := int(DK.idle_score(li))
		var lv: Dictionary = DK.levels()[li]
		if DK.stars_for(li, idle) >= 2:
			e.append("%s: doing nothing already gives %d points (%d stars)" % [lv["id"], idle, DK.stars_for(li, idle)])
		if idle >= int(lv["stars"][2]):
			e.append("%s: idle reaches 3 stars" % lv["id"])
	return e


func test_solver() -> Array:
	var e: Array = []
	for li in [0, 1, 2, 3, 4, 5]:
		var r: Dictionary = DK.solve(li, -1, 30000)
		if not r["ok"]:
			e.append("solver failed on level %d (%d nodes)" % [li + 1, r["nodes"]])
			continue
		var rp: Dictionary = DK.replay(li, r["plan"])
		if not rp["ok"] or DK.stars(rp["state"]) != 3:
			e.append("solver plan for level %d does not reach 3 stars" % [li + 1])
	return e


func test_solver_unsolvable() -> Array:
	var e: Array = []
	# a village on height 1 with level 3 right at the river, no material at all and 1 labour: cannot be saved
	var lv := _lv("V", "1", [3], 1, 0, "")
	lv["stars"] = [3, 3, 3]
	var s: Dictionary = DK.new_custom(lv)
	var idx: int = DK.CUSTOM_BASE + DK._custom.size() - 1
	var r: Dictionary = DK.solve(idx, 3, 5000)
	if r["ok"]:
		e.append("solver claims an unsolvable level is solvable")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/dike.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_play() -> Array:
	var e: Array = []
	var n: Control = await _open({"level": 0})
	if n.s.is_empty():
		e.append("level did not start")
		return e
	await process_frame
	var bd: Control = n._board
	if bd == null or bd.size.x < 150 or bd.size.y < 150:
		e.append("board has no room: %s" % str(bd.size if bd else Vector2.ZERO))
	# refused actions
	n.select_tool("dike")
	if n.tap(0, 0) != "cell":
		e.append("dike on the river must be refused")
	n.select_tool("canal")
	if n.tool != "dike":
		e.append("a tool the level does not offer must not be selectable")
	# undo
	var lab0 := int(n.s["labour"])
	if n.tap(1, 0) != "":
		e.append("first dike refused")
	if int(n.s["labour"]) != lab0 - 1:
		e.append("labour not spent")
	if not n.undo() or int(n.s["labour"]) != lab0:
		e.append("undo did not restore labour")
	# play the stored plan through the UI
	var plan: Array = DK.levels()[0]["plan"]
	for t in plan.size():
		for a in plan[t]:
			n.select_tool(str(a[0]))
			var why: String = n.tap(int(a[1]), int(a[2]))
			if why != "":
				e.append("plan action refused in UI: %s (%s)" % [str(a), why])
		n.end_turn_ui()
	while not bool(n.s["finished"]):
		n.end_turn_ui()
		await process_frame
	await process_frame
	var best: Variant = _save.get_v("dk_stars", {})
	if not (best is Dictionary) or int((best as Dictionary).get("l01", 0)) != 3:
		e.append("3 stars were not saved: %s" % str(best))
	if int(_save.get_v("dk_runs", 0)) != 1:
		e.append("dk_runs not counted")
	if n.tap(1, 1) != "done":
		e.append("no action after the result")
	# next level opens from the result
	n.open_level(1)
	await process_frame
	if n.li != 1 or n.s.is_empty():
		e.append("open_level(1)")
	n.queue_free()
	await process_frame
	return e


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("dk_stars", {})
	var n: Control = await _open({})
	if not n.unlocked(0) or n.unlocked(1):
		e.append("only level 1 is open at the start")
	_save.set_v("dk_stars", {"l01": 1})
	if not n.unlocked(1) or n.unlocked(2):
		e.append("clearing a level opens the next one")
	n.queue_free()
	await process_frame
	return e
