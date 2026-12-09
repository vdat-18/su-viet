extends SceneTree
## Headless tests for "Hau can" (src/core/supply_logic.gd, src/data/supply_run.json, src/ui/supply_run.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/supply_run_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).
## Every level carries a stored plan (flat commands) that is replayed here and must reach 3 stars: the proof
## that each level is winnable. The autoplay section runs the greedy bot and a do-nothing player on every level
## and prints the numbers (naive wins the early levels, fails the late ones; idle always loses).

var SL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	SL = load("res://src/core/supply_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_supply_run_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_facts_valid, test_ui_keys, test_movement, test_rain_and_types, test_stamina,
		test_capacity, test_delivery, test_hazard_and_schedule, test_seize, test_paths, test_plans_win,
		test_idle_loses, test_autoplay, test_screen_play, test_screen_home,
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


## A small level: line a - b - c (edge kinds/days given), one unit.
func _lv(kinds: Array, days: Array, utype: String, stock: Dictionary, dem: Array, limit: int = 20, extra: Dictionary = {}) -> Dictionary:
	var nodes: Array = []
	var edges: Array = []
	for i in kinds.size() + 1:
		nodes.append({"id": "n%d" % i, "x": 10 + i * 20, "y": 30, "kind": "junction"})
	(nodes[0] as Dictionary)["kind"] = "depot"
	(nodes[0] as Dictionary)["stock"] = stock
	for i in kinds.size():
		edges.append({"a": "n%d" % i, "b": "n%d" % (i + 1), "kind": kinds[i], "days": days[i], "cap": 2})
	var lv := {"id": "t", "limit": limit, "seed": 5, "rain_pct": 0, "nodes": nodes, "edges": edges,
		"units": [{"type": utype, "at": "n0"}], "demands": dem}
	lv.merge(extra, true)
	return lv


func test_counts() -> Array:
	var e: Array = []
	if SL.level_count() != 8:
		e.append("need 8 levels, have %d" % SL.level_count())
	if SL.facts().size() < 8:
		e.append("need 8 fact cards, have %d" % SL.facts().size())
	return e


func test_data_valid() -> Array:
	var e: Array = []
	var ids := {}
	var prev_units := 0
	for li in SL.level_count():
		var lv: Dictionary = SL.levels()[li]
		var id := str(lv["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		var nodes := {}
		for nd: Dictionary in lv["nodes"]:
			nodes[str(nd["id"])] = true
			if str(nd.get("vi", "")) == "" or str(nd.get("en", "")) == "":
				e.append("%s: node %s needs vi and en" % [id, nd["id"]])
		for ed: Dictionary in lv["edges"]:
			if not nodes.has(str(ed["a"])) or not nodes.has(str(ed["b"])) or not SL.KINDS.has(str(ed["kind"])) or int(ed["days"]) < 1:
				e.append("%s: bad edge %s" % [id, str(ed)])
		for u: Dictionary in lv["units"]:
			if not SL.UNIT_TYPES.has(str(u["type"])) or not nodes.has(str(u["at"])):
				e.append("%s: bad unit %s" % [id, str(u)])
		var s: Dictionary = SL.new_game(li)
		for d: Dictionary in s["dem"]:
			if int(d["by"]) > int(lv["limit"]) or int(d["n"]) < 1 or not SL.GOODS.has(str(d["good"])):
				e.append("%s: bad demand %s" % [id, str(d)])
		# supply must cover the demand (stock + drops)
		for g in SL.GOODS:
			var have := 0
			for nd: Dictionary in s["nodes"]:
				have += int((nd["stock"] as Dictionary).get(g, 0))
			for dr: Dictionary in s["drops"]:
				if str(dr["good"]) == g:
					have += int(dr["n"])
			var need := 0
			for d: Dictionary in s["dem"]:
				if str(d["good"]) == g:
					need += int(d["n"])
			if have < need:
				e.append("%s: only %d %s in stock for a demand of %d" % [id, have, g, need])
		for k in ["name", "brief", "hint"]:
			if str(lv[k].get("vi", "")).strip_edges() == "" or str(lv[k].get("en", "")).strip_edges() == "":
				e.append("%s: %s needs vi and en" % [id, k])
		var pct: Array = lv.get("star_pct", SL.STAR_PCT)
		if pct.size() != 3 or not (int(pct[0]) <= int(pct[1]) and int(pct[1]) <= int(pct[2])) or int(pct[2]) > 100:
			e.append("%s: bad star_pct" % id)
		if int(SL.star_need(s, 0)) < 1:
			e.append("%s: star 1 needs at least 1 point" % id)
		if int(lv["fact"]) >= SL.facts().size():
			e.append("%s: fact index" % id)
		# the unit count never shrinks by much and the first level is the smallest map
		if (lv["nodes"] as Array).size() < 3:
			e.append("%s: too small" % id)
		prev_units = (lv["units"] as Array).size()
	# difficulty rises: the first level has the fewest nodes
	if (SL.levels()[0]["nodes"] as Array).size() > (SL.levels()[7]["nodes"] as Array).size():
		e.append("level 8 should be bigger than level 1")
	return e


func test_facts_valid() -> Array:
	var e: Array = []
	var labels := ["true", "legend", "disputed", "game"]
	var seen := {}
	for f in SL.facts():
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
		for lang in ["vi", "en"]:
			for ch in str(f[lang]):
				if ch.unicode_at(0) > 0x2000 and not "–—‘’“”…".contains(ch):
					e.append("%s: unusual character U+%04X" % [id, ch.unicode_at(0)])
					break
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/supply_run.json"))
	for k in d:
		if not str(k).begins_with("hc_"):
			e.append("key without hc_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/supply_run.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(hc_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for t in SL.UNIT_TYPES:
		for pre in ["hc_u_", "hc_ui_"]:
			if not d.has(pre + str(t)):
				e.append("missing unit text " + pre + str(t))
	for g in SL.GOODS:
		for pre in ["hc_g_", "hc_gi_"]:
			if not d.has(pre + g):
				e.append("missing goods text " + pre + g)
	for code in ["none", "here", "nounit", "away", "stock", "full", "empty", "done", "unit", "node", "good"]:
		if not d.has("hc_err_" + code):
			e.append("missing error text " + code)
	for w in ["jam", "tired"]:
		if not d.has("hc_wait_" + w):
			e.append("missing wait text " + w)
	for lb in ["true", "legend", "disputed", "game"]:
		if not d.has("hc_label_" + lb):
			e.append("missing label text " + lb)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


func test_movement() -> Array:
	var e: Array = []
	# porter on a 2-day trail edge: starts day 1, arrives day 2 (4 half-days at speed 2)
	var s: Dictionary = SL.new_state(_lv(["trail", "trail"], [2, 2], "porter", {"rice": 4}, [{"node": "n2", "good": "rice", "n": 4, "by": 10}]))
	if SL.load_cargo(s, 0, "rice") != "" or SL.cargo_total(s["units"][0]) != 2:
		e.append("porter loads 2")
	if SL.load_cargo(s, 0, "rice") != "full":
		e.append("second load must say full")
	if SL.go(s, 0, "n2") != "":
		e.append("go refused")
	SL.step(s)
	if int(s["units"][0]["edge"]) < 0 or int(s["units"][0]["node"]) != 0:
		e.append("unit should be on the first edge after one day")
	SL.step(s)
	if int(s["units"][0]["node"]) != 1 or int(s["units"][0]["edge"]) != -1:
		e.append("unit should have reached n1 after 2 days")
	SL.step(s)
	SL.step(s)
	if int(s["units"][0]["node"]) != 2:
		e.append("unit should be at n2 after 4 days, at %d" % int(s["units"][0]["node"]))
	if SL.score(s) != 2:
		e.append("delivery on arrival should score 2, got %d" % SL.score(s))
	if SL.go(s, 0, "n2") != "here":
		e.append("go to the current node is refused as here")
	if SL.go(s, 0, "zz") != "node":
		e.append("unknown node refused")
	if SL.go(s, 5, "n1") != "unit":
		e.append("unknown unit refused")
	return e


func test_rain_and_types() -> Array:
	var e: Array = []
	# rain slows trail: speed 2 -> 1, a 2-day edge takes 4 days
	var lv := _lv(["trail"], [2], "porter", {"rice": 2}, [{"node": "n1", "good": "rice", "n": 2, "by": 20}], 20, {"rain_days": [[1, 10]]})
	var s: Dictionary = SL.new_state(lv)
	SL.load_cargo(s, 0, "rice")
	SL.go(s, 0, "n1")
	for _i in 3:
		SL.step(s)
	if int(s["units"][0]["node"]) == 1:
		e.append("rain should slow the porter (arrived in 3 days)")
	SL.step(s)
	if int(s["units"][0]["node"]) != 1:
		e.append("porter should arrive after 4 rainy days")
	if SL.speed_of("boat", "river", true) != 3:
		e.append("rain does not slow rivers")
	# type restrictions
	var s2: Dictionary = SL.new_state(_lv(["trail"], [2], "boat", {"rice": 2}, [{"node": "n1", "good": "rice", "n": 2, "by": 20}]))
	if SL.go(s2, 0, "n1") != "none":
		e.append("a boat cannot use a trail")
	var s3: Dictionary = SL.new_state(_lv(["river"], [2], "cart", {"rice": 2}, [{"node": "n1", "good": "rice", "n": 2, "by": 20}]))
	if SL.go(s3, 0, "n1") != "none":
		e.append("a cart cannot use a river")
	var s4: Dictionary = SL.new_state(_lv(["road"], [2], "truck", {"rice": 8}, [{"node": "n1", "good": "rice", "n": 6, "by": 20}]))
	SL.load_cargo(s4, 0, "rice")
	if SL.cargo_total(s4["units"][0]) != 6:
		e.append("truck carries 6")
	SL.go(s4, 0, "n1")
	SL.step(s4)
	if int(s4["units"][0]["node"]) != 1:
		e.append("a truck needs one day for a 2-day road (speed 4)")
	return e


func test_stamina() -> Array:
	var e: Array = []
	# edges of 3 days, porter stamina 4: after one edge stamina 1, needs rest before the next
	var lv := _lv(["trail", "trail"], [3, 3], "porter", {}, [{"node": "n2", "good": "rice", "n": 1, "by": 20}])
	(lv["nodes"] as Array)[1]["rest"] = true
	var s: Dictionary = SL.new_state(lv)
	SL.go(s, 0, "n2")
	var rested := -1
	for d in 14:
		SL.step(s)
		if rested < 0 and int(s["units"][0]["edge"]) >= 0 and int(s["units"][0]["node"]) == 1:
			rested = int(s["day"])
	if rested < 0:
		e.append("unit never started the second edge")
	# first edge arrives day 3, stamina 1, rest stop +2 per day: day 4 -> 3, start on day 5 (needs 3)
	if rested != 5:
		e.append("second edge should start on day 5 (rest stop), started %d" % rested)
	# a unit cannot use an edge longer than its stamina
	var s2: Dictionary = SL.new_state(_lv(["trail"], [5], "porter", {}, []))
	if SL.go(s2, 0, "n1") != "none":
		e.append("a 5-day edge is beyond a porter")
	return e


func test_capacity() -> Array:
	var e: Array = []
	var lv := _lv(["road"], [3], "cart", {}, [{"node": "n1", "good": "rice", "n": 1, "by": 20}])
	(lv["edges"] as Array)[0]["cap"] = 1
	(lv["units"] as Array).append({"type": "cart", "at": "n0"})
	var s: Dictionary = SL.new_state(lv)
	SL.go(s, 0, "n1")
	SL.go(s, 1, "n1")
	SL.step(s)
	if int(s["units"][1]["edge"]) >= 0 or str(s["units"][1]["wait"]) != "jam":
		e.append("the second cart must wait because the edge holds 1")
	return e


func test_delivery() -> Array:
	var e: Array = []
	# on time scores, late does not
	var s: Dictionary = SL.new_state(_lv(["road"], [2], "cart", {"rice": 3}, [{"node": "n1", "good": "rice", "n": 3, "by": 1}]))
	SL.load_cargo(s, 0, "rice")
	SL.go(s, 0, "n1")
	SL.step(s)
	SL.step(s)
	if SL.score(s) != 0 or int(s["late"]) != 3:
		e.append("a late delivery must not score (score %d late %d)" % [SL.score(s), int(s["late"])])
	var s2: Dictionary = SL.new_state(_lv(["road"], [2], "cart", {"rice": 3}, [{"node": "n1", "good": "rice", "n": 3, "by": 2}]))
	SL.load_cargo(s2, 0, "rice")
	SL.go(s2, 0, "n1")
	SL.step(s2)
	SL.step(s2)
	if SL.score(s2) != 3 or not bool(s2["finished"]):
		e.append("on-time delivery scores 3 and finishes the level (score %d)" % SL.score(s2))
	# goods nobody asks for stay on the cart
	var s3: Dictionary = SL.new_state(_lv(["road"], [2], "cart", {"salt": 2}, [{"node": "n1", "good": "rice", "n": 1, "by": 9}]))
	SL.load_cargo(s3, 0, "salt")
	SL.go(s3, 0, "n1")
	SL.step(s3)
	SL.step(s3)
	if SL.score(s3) != 0 or SL.cargo_total(s3["units"][0]) != 2:
		e.append("unwanted goods stay on the unit")
	# unload puts goods into the node stock; loading takes from it
	if SL.unload(s3, 0) != "" or int((s3["nodes"][1]["stock"] as Dictionary).get("salt", 0)) != 2:
		e.append("unload to stock")
	if SL.unload(s3, 0) != "empty":
		e.append("unload empty refused")
	if SL.load_cargo(s3, 0, "salt") != "" or SL.load_cargo(s3, 0, "rice") != "stock":
		e.append("load from stock / no stock")
	# stars thresholds
	var st: Dictionary = SL.new_state(_lv(["road"], [1], "cart", {}, [{"node": "n1", "good": "rice", "n": 10, "by": 9}]))
	if SL.star_need(st, 0) != 6 or SL.star_need(st, 1) != 8 or SL.star_need(st, 2) != 9:
		e.append("star thresholds 6/8/9 of 10: %d %d %d" % [SL.star_need(st, 0), SL.star_need(st, 1), SL.star_need(st, 2)])
	# drops add stock on the day
	var lvd := _lv(["road"], [1], "cart", {}, [{"node": "n1", "good": "rice", "n": 1, "by": 9}], 20, {"drops": [{"day": 2, "node": "n0", "good": "rice", "n": 4}]})
	var sd: Dictionary = SL.new_state(lvd)
	SL.step(sd)
	SL.step(sd)
	if int((sd["nodes"][0]["stock"] as Dictionary).get("rice", 0)) != 4:
		e.append("drop on day 2")
	return e


func test_hazard_and_schedule() -> Array:
	var e: Array = []
	var lv := _lv(["road"], [4], "truck", {"rice": 6}, [{"node": "n1", "good": "rice", "n": 6, "by": 9}], 12)
	(lv["edges"] as Array)[0]["risk"] = 3
	(lv["edges"] as Array)[0]["days"] = 4
	var a: Dictionary = SL.new_state(lv)
	var b: Dictionary = SL.new_state(lv)
	if str(a["haz"]) != str(b["haz"]) or str(a["rain"]) != str(b["rain"]):
		e.append("the schedule must be deterministic for one seed")
	var lv2: Dictionary = lv.duplicate(true)
	lv2["seed"] = 99
	if str(SL.new_state(lv2)["haz"]) == str(a["haz"]):
		e.append("another seed should give another schedule")
	# with risk 3 on every uncovered day: find a hazard day and check cargo is halved
	var hday := -1
	for d in range(1, 12):
		if (SL.hazards_on(a, d) as Array).has(0):
			hday = d
			break
	if hday < 0:
		e.append("no hazard rolled in 11 days at risk 3 (unlikely)")
		return e
	var lvf: Dictionary = lv.duplicate(true)
	var sf: Dictionary = SL.new_state(lvf)
	# start the unit so that it is on the edge on day hday
	for _i in range(0, maxi(0, hday - 1)):
		SL.step(sf)
	SL.load_cargo(sf, 0, "rice")
	SL.go(sf, 0, "n1")
	SL.step(sf)   # day hday: the unit is on the edge
	var tot: int = SL.cargo_total(sf["units"][0])
	if int(sf["day"]) == hday and tot != 3:
		e.append("a hazard halves 6 to 3, got %d" % tot)
	# cover halves the chance (fewer hazard days over many seeds)
	var plain := 0
	var covered := 0
	for sd in range(1, 40):
		var l1: Dictionary = lv.duplicate(true)
		l1["seed"] = sd
		var l2: Dictionary = l1.duplicate(true)
		(l2["edges"] as Array)[0]["cover"] = true
		for d in range(1, 12):
			if (SL.hazards_on(SL.new_state(l1), d) as Array).has(0):
				plain += 1
			if (SL.hazards_on(SL.new_state(l2), d) as Array).has(0):
				covered += 1
	if covered >= plain:
		e.append("cover must lower the hazard count (%d vs %d)" % [covered, plain])
	# assist reduces the loss
	var la: Dictionary = lv.duplicate(true)
	var sa: Dictionary = SL.new_state(la)
	sa["assist"] = true
	for _i in range(0, maxi(0, hday - 1)):
		SL.step(sa)
	SL.load_cargo(sa, 0, "rice")
	SL.go(sa, 0, "n1")
	SL.step(sa)
	if int(sa["day"]) == hday and SL.cargo_total(sa["units"][0]) != 4:
		e.append("assist: loss is a third (6 -> 4), got %d" % SL.cargo_total(sa["units"][0]))
	return e


func test_seize() -> Array:
	var e: Array = []
	var lv := _lv(["trail"], [2], "porter", {"rice": 4}, [{"node": "n1", "good": "rice", "n": 4, "by": 10}], 12)
	(lv["nodes"] as Array)[0]["seize"] = 3
	var s: Dictionary = SL.new_state(lv)
	SL.step(s)
	SL.step(s)
	SL.step(s)
	if int(s["lost"]) != 4 or int((s["nodes"][0]["stock"] as Dictionary).size()) != 0:
		e.append("seized stock is lost: lost=%d" % int(s["lost"]))
	# cargo carried by a unit standing there is lost too
	var s2: Dictionary = SL.new_state(lv)
	SL.load_cargo(s2, 0, "rice")
	SL.step(s2)
	SL.step(s2)
	SL.step(s2)
	if int(s2["lost"]) != 4:
		e.append("stock 2 + cargo 2 lost: %d" % int(s2["lost"]))
	# a unit that left in time keeps its cargo
	var s3: Dictionary = SL.new_state(lv)
	SL.load_cargo(s3, 0, "rice")
	SL.go(s3, 0, "n1")
	for _i in 4:
		SL.step(s3)
	if SL.score(s3) != 2 or int(s3["lost"]) != 2:
		e.append("unit that left saves its 2, stock lost 2: score %d lost %d" % [SL.score(s3), int(s3["lost"])])
	return e


func test_paths() -> Array:
	var e: Array = []
	# two routes a -> c: a short risky road and a longer covered trail
	var lv := {"id": "t", "limit": 12, "seed": 3, "rain_pct": 0,
		"nodes": [{"id": "a", "x": 10, "y": 10}, {"id": "b", "x": 50, "y": 10}, {"id": "c", "x": 90, "y": 10}],
		"edges": [{"a": "a", "b": "c", "kind": "road", "days": 2, "cap": 2, "risk": 3},
			{"a": "a", "b": "b", "kind": "trail", "days": 2, "cap": 2, "cover": true}, {"a": "b", "b": "c", "kind": "trail", "days": 2, "cap": 2, "cover": true}],
		"units": [{"type": "bicycle", "at": "a"}], "demands": []}
	var s: Dictionary = SL.new_state(lv)
	var fast: Array = SL.path_for(s, s["units"][0], 2, false)
	var safe: Array = SL.path_for(s, s["units"][0], 2, true)
	if fast != [0]:
		e.append("fastest route is the direct road: %s" % str(fast))
	if safe != [1, 2]:
		e.append("safe route takes the covered trails: %s" % str(safe))
	if not SL.path_for(s, s["units"][0], 0, false).is_empty():
		e.append("no path to the current node")
	return e


func test_plans_win() -> Array:
	var e: Array = []
	for li in SL.level_count():
		var lv: Dictionary = SL.levels()[li]
		if not lv.has("plan") or (lv["plan"] as Array).is_empty():
			e.append("%s has no stored plan" % lv["id"])
			continue
		var r: Dictionary = SL.replay(li, lv["plan"])
		if not r["ok"]:
			e.append("%s: plan refused: %s" % [lv["id"], r["error"]])
			continue
		var st: Dictionary = r["state"]
		if SL.stars(st) != 3:
			e.append("%s: plan reaches only %d stars (score %d, need %d)" % [lv["id"], SL.stars(st), SL.score(st), SL.star_need(st, 2)])
		var r2: Dictionary = SL.replay(li, lv["plan"])
		if SL.score(r2["state"]) != SL.score(st):
			e.append("%s: replay is not deterministic" % lv["id"])
		print("   plan %s: %d commands, score %d / %d (%d stars)" % [lv["id"], (lv["plan"] as Array).size(), SL.score(st), SL.max_points(st), SL.stars(st)])
	return e


func test_idle_loses() -> Array:
	var e: Array = []
	for li in SL.level_count():
		var s: Dictionary = SL.replay(li, [])["state"]
		if SL.score(s) != 0 or SL.stars(s) != 0:
			e.append("%s: doing nothing scores %d" % [SL.levels()[li]["id"], SL.score(s)])
	return e


## Greedy auto-planner report. (a) a competent bot wins level 1, (b) idle loses, (c) the naive bot's share falls.
func test_autoplay() -> Array:
	var e: Array = []
	var shares: Array = []
	var line := ""
	for li in SL.level_count():
		var r: Dictionary = SL.bot_play(li, {})
		var st: Dictionary = r["state"]
		var share := float(SL.score(st)) / float(SL.max_points(st))
		shares.append(share)
		line += "L%d %d/%d(%d*) " % [li + 1, SL.score(st), SL.max_points(st), SL.stars(st)]
		if li == 0 and SL.stars(st) < 1:
			e.append("the greedy bot must win level 1")
		if li == 0 and SL.stars(st) < 3:
			e.append("the greedy bot should reach 3 stars on the tutorial level")
		if li >= 3 and SL.stars(st) >= 1:
			e.append("level %d should be too hard for the naive bot (it got %d stars)" % [li + 1, SL.stars(st)])
	print("   greedy bot: " + line)
	var early := (float(shares[0]) + float(shares[1]) + float(shares[2])) / 3.0
	var late := (float(shares[5]) + float(shares[6]) + float(shares[7])) / 3.0
	print("   greedy share early %.2f, late %.2f; idle 0 on every level" % [early, late])
	if early < late + 0.2:
		e.append("difficulty should rise: early share %.2f vs late %.2f" % [early, late])
	# the stored plans do better than the naive bot on the late levels
	for li in range(3, SL.level_count()):
		var naive: int = SL.score(SL.bot_play(li, {})["state"])
		var plan: int = SL.score(SL.replay(li, SL.levels()[li]["plan"])["state"])
		if plan <= naive:
			e.append("level %d: the stored plan (%d) must beat the naive bot (%d)" % [li + 1, plan, naive])
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/supply_run.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_play() -> Array:
	var e: Array = []
	_save.set_v("hc_seen", true)
	var n: Control = await _open({"level": 0})
	if n.s.is_empty():
		e.append("level did not start")
		return e
	await process_frame
	var mp: Control = n._map
	if mp == null or mp.size.x < 150 or mp.size.y < 120:
		e.append("map has no room: %s" % str(mp.size if mp else Vector2.ZERO))
	# tapping an empty node picks the unit standing there
	if n.tap_node(0) != "" or n.sel < 0:
		e.append("tap on the village should select a porter")
	if n.do_load("rice") != "" or SL.cargo_total(n.s["units"][n.sel]) != 2:
		e.append("load rice through the screen")
	var why: String = n.tap_node(2)
	if why != "":
		e.append("send to the camp refused: " + why)
	n.set_speed(2)
	n.toggle_run()
	if not n.running:
		e.append("clock should run")
	n.toggle_run()
	for _i in 6:
		n.tick()
	if n.s["day"] != 6:
		e.append("tick should advance the day")
	# play the stored plan through the screen API
	n.open_level(0)
	var plan: Array = SL.levels()[0]["plan"]
	var by_day := {}
	for c in plan:
		if not by_day.has(int(c[0])):
			by_day[int(c[0])] = []
		(by_day[int(c[0])] as Array).append(c)
	while not bool(n.s["finished"]):
		for c in by_day.get(int(n.s["day"]), []):
			if SL.apply(n.s, c) != "":
				e.append("plan command refused in UI: " + str(c))
		n.tick()
		await process_frame
	var best: Variant = _save.get_v("hc_stars", {})
	if not (best is Dictionary) or int((best as Dictionary).get("hc01", 0)) != 3:
		e.append("3 stars were not saved: %s" % str(best))
	if int(_save.get_v("hc_runs", 0)) != 1:
		e.append("hc_runs not counted")
	if n.tap_node(1) != "done":
		e.append("no action after the result")
	n.open_level(7)
	await process_frame
	if n.li != 7 or n.s.is_empty():
		e.append("open_level(7)")
	n.select_unit(0)
	n.tap_node(2)
	n.tick()
	n.queue_free()
	await process_frame
	return e


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("hc_stars", {})
	var n: Control = await _open({})
	if not n.unlocked(0) or n.unlocked(1):
		e.append("only level 1 is open at the start")
	_save.set_v("hc_stars", {"hc01": 1})
	if not n.unlocked(1) or n.unlocked(2):
		e.append("clearing a level opens the next one")
	# first play shows the help overlay
	_save.set_v("hc_seen", false)
	n.open_level(0)
	await process_frame
	if n._help == null:
		e.append("help overlay on first play")
	n.queue_free()
	await process_frame
	return e
