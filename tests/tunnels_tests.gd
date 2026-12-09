extends SceneTree
## Headless tests for "Dia dao" (src/core/tunnels_logic.gd, src/data/tunnels.json, src/ui/tunnels.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/tunnels_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).
## Every level stores a solution (move string) that is replayed here: that proves each level is winnable. The
## BFS-style solver (TN.solve, Dijkstra by turns with dominance pruning) must reach the same turn count (par),
## so par is the proven shortest. Autoplay: a scripted bot wins level 1, a do-nothing player loses every level,
## an unlit random walk never wins, and the difficulty numbers rise from sector to sector.

var TN: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _custom_n := 0


func _initialize() -> void:
	await process_frame
	TN = load("res://src/core/tunnels_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_tunnels_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_facts_valid, test_ui_keys, test_air_rules, test_dark_and_oil, test_dig_bail,
		test_lever_goal, test_time_and_wait, test_lantern, test_stars, test_plans_win, test_solver_matches_par,
		test_solver_unsolvable, test_assist, test_unlit_random_walk, test_autoplay, test_difficulty_rises,
		test_screen_play, test_screen_help, test_screen_home,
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


## A custom test level from rows (par 0 means the default turn limit of 150 unless `extra` sets "limit").
func _lv(rows: Array, air: int = 6, oil: int = 50, extra: Dictionary = {}) -> Dictionary:
	_custom_n += 1
	var lv := {"id": "c%d" % _custom_n, "sector": 0, "air": air, "oil": oil, "oil_max": oil, "lantern": 2, "rows": rows}
	lv.merge(extra, true)
	return lv


func _run(s: Dictionary, moves: String) -> Array:
	var evs: Array = []
	for i in moves.length():
		var r: Dictionary = TN.move(s, TN.DIR_CHARS.find(moves[i]))
		evs.append(r["event"])
	return evs


func test_counts() -> Array:
	var e: Array = []
	if TN.level_count() != 12:
		e.append("need 12 levels, have %d" % TN.level_count())
	if TN.sectors().size() != 3:
		e.append("need 3 sectors")
	var per := [0, 0, 0]
	for lv in TN.levels():
		per[int(lv["sector"])] += 1
		if not (lv.get("fact") is Dictionary):
			e.append("%s has no learning card" % lv["id"])
	if per != [4, 4, 4]:
		e.append("4 levels per sector expected: %s" % str(per))
	return e


func test_data_valid() -> Array:
	var e: Array = []
	var ids := {}
	for li in TN.level_count():
		var lv: Dictionary = TN.levels()[li]
		var id := str(lv["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		var rows: Array = lv["rows"]
		var w := str(rows[0]).length()
		var starts := 0
		var goals := 0
		var need := 0
		for y in rows.size():
			if str(rows[y]).length() != w:
				e.append("%s: row %d has the wrong width" % [id, y])
			for ch in str(rows[y]):
				if not "#.,SGVDLX~wfmnboWFMNBO".contains(ch):
					e.append("%s: bad map char %s" % [id, ch])
				starts += 1 if ch == "S" else 0
				goals += 1 if ch == "G" else 0
				need += 1 if "wfmnWFMN".contains(ch) else 0
		if starts != 1 or goals != 1:
			e.append("%s: needs exactly one S and one G" % id)
		if need < 1:
			e.append("%s: nothing to bring home" % id)
		# the outer edge must be solid rock so nothing leaves the map
		for x in w:
			if str(rows[0])[x] != "#" or str(rows[rows.size() - 1])[x] != "#":
				e.append("%s: open top/bottom edge" % id)
				break
		for y in rows.size():
			if str(rows[y])[0] != "#" or str(rows[y])[w - 1] != "#":
				e.append("%s: open side edge" % id)
				break
		for k in ["name", "hint"]:
			if str(lv[k].get("vi", "")).strip_edges() == "" or str(lv[k].get("en", "")).strip_edges() == "":
				e.append("%s: %s needs vi and en" % [id, k])
		if int(lv.get("par", 0)) < 5 or str(lv.get("solution", "")) == "":
			e.append("%s: par / solution missing" % id)
		if int(lv.get("air", 0)) < 3 or int(lv.get("oil", 0)) < 5 or int(lv["oil_max"]) < int(lv["oil"]):
			e.append("%s: air / oil values" % id)
	return e


func test_facts_valid() -> Array:
	var e: Array = []
	var labels := ["true", "legend", "disputed", "game"]
	var seen := {}
	var kinds := {}
	for lv in TN.levels():
		var f: Dictionary = lv["fact"]
		var id := str(f.get("id", ""))
		if id == "" or seen.has(id):
			e.append("fact id missing or duplicate: " + id)
		seen[id] = true
		kinds[str(f.get("label", ""))] = true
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
	if not kinds.has("true"):
		e.append("no card with the 'true' label")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/tunnels.json"))
	for k in d:
		if not str(k).begins_with("tun_"):
			e.append("key without tun_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
		for lang in ["vi", "en"]:
			for ch in str(d[k][lang]):
				if ch.unicode_at(0) > 0x2000 and not "–—‘’“”…".contains(ch):
					e.append("%s: unusual character U+%04X" % [k, ch.unicode_at(0)])
					break
	var src := FileAccess.get_file_as_string("res://src/ui/tunnels.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(tun_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for code in ["wall", "edge", "door", "flood", "done"]:
		if not d.has("tun_err_" + code):
			e.append("missing error text " + code)
	for ev in ["dig", "bail", "item_water", "item_food", "item_med", "item_note", "item_bucket", "item_oil", "lever", "vent", "goal_need", "wait"]:
		if not d.has("tun_ev_" + ev):
			e.append("missing event text " + ev)
	for lb in ["true", "legend", "disputed", "game"]:
		if not d.has("tun_label_" + lb):
			e.append("missing label text " + lb)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	var found := false
	for k in d:
		if str(d[k]["vi"]).contains("Số liệu của trò chơi, không phải lịch sử"):
			found = true
	if not found:
		e.append("the 'game numbers, not history' note is missing")
	return e


func test_air_rules() -> Array:
	var e: Array = []
	# stale floor costs 1 air per step in; fresh floor costs nothing
	var s: Dictionary = TN.new_custom(_lv(["######", "#S,,G#", "######"], 5))
	_run(s, "RR")
	if int(s["air"]) != 3:
		e.append("two stale steps from 5 should leave 3 air, got %d" % s["air"])
	_run(s, "R")
	if not TN.won(s) or int(s["air"]) != 3 or int(s["steps"]) != 3:
		e.append("fresh goal cell costs no air: status %s air %d" % [s["status"], s["air"]])
	# running out of air
	var s2: Dictionary = TN.new_custom(_lv(["#######", "#S,,,,G#", "#######"], 3))
	_run(s2, "RRR")
	if str(s2["status"]) != "lost_air":
		e.append("3 stale steps with 3 air must lose, got %s" % s2["status"])
	if TN.can_move(s2, TN.RIGHT) != "done" or TN.move(s2, TN.RIGHT)["ok"]:
		e.append("no moves after the level ended")
	# a vent refills
	var s3: Dictionary = TN.new_custom(_lv(["#########", "#S,,V,,G#", "#########"], 3))
	_run(s3, "RR")
	if int(s3["air"]) != 1:
		e.append("air before the vent")
	var ev := _run(s3, "R")
	if int(s3["air"]) != 3 or ev[0] != "vent":
		e.append("vent should refill to the maximum, air %d event %s" % [s3["air"], ev[0]])
	_run(s3, "RRR")
	if not TN.won(s3) or int(s3["air"]) != 1:
		e.append("after the vent two stale steps then the goal: %s air %d" % [s3["status"], s3["air"]])
	# an item in stale tunnel: the pick-up cell is stale
	var s4: Dictionary = TN.new_custom(_lv(["#####", "#SWG#", "#####"], 4))
	_run(s4, "R")
	if int(s4["air"]) != 3 or int(s4["need_left"]) != 0:
		e.append("capital letters are items lying in stale tunnel")
	return e


func test_dark_and_oil() -> Array:
	var e: Array = []
	# with oil 2 the lantern lasts two turns; from the third turn every step costs 1 extra air
	var s: Dictionary = TN.new_custom(_lv(["###########", "#S.......G#", "###########"], 10, 2))
	_run(s, "RR")
	if int(s["air"]) != 10 or int(s["oil"]) != 0:
		e.append("lit turns on fresh floor cost no air: air %d oil %d" % [s["air"], s["oil"]])
	_run(s, "R")
	if int(s["air"]) != 9:
		e.append("a dark turn costs 1 air, got %d" % s["air"])
	# oil jar: +OIL_GAIN, capped at oil_max
	var lv := _lv(["#######", "#So..G#", "#######"], 6, 5, {"oil_max": 9})
	var s2: Dictionary = TN.new_custom(lv)
	var ev := _run(s2, "R")
	if ev[0] != "item_oil" or int(s2["oil"]) != 9:
		e.append("jar: oil should be min(cap 9, 4 + %d), got %d" % [TN.OIL_GAIN, s2["oil"]])
	var lv_b := _lv(["########", "#S..o.G#", "########"], 6, 12, {"oil_max": 12})
	var s3: Dictionary = TN.new_custom(lv_b)
	_run(s3, "RR")
	if int(s3["oil"]) != 10:
		e.append("oil never goes above the cap before: %d" % s3["oil"])
	_run(s3, "R")
	if int(s3["oil"]) != 12:
		e.append("jar capped at oil_max 12, got %d" % s3["oil"])
	# dark and stale together cost 2 air
	var s4: Dictionary = TN.new_custom(_lv(["######", "#S,,G#", "######"], 6, 0))
	_run(s4, "R")
	if int(s4["air"]) != 4:
		e.append("dark + stale = 2 air per step, got %d" % s4["air"])
	return e


func test_dig_bail() -> Array:
	var e: Array = []
	var s: Dictionary = TN.new_custom(_lv(["#######", "#S.X.G#", "#######"], 8))
	_run(s, "R")
	var p0 := int(s["pos"])
	var ev := _run(s, "R")
	if ev[0] != "dig" or int(s["pos"]) != p0:
		e.append("moving into a collapse digs and the player stays")
	var r: Dictionary = TN.move(s, TN.RIGHT)
	if int(s["steps"]) != 1 + TN.DIG_COST + 1 or r["event"] != "step":
		e.append("dig costs %d turns, then a normal step; steps=%d" % [TN.DIG_COST, s["steps"]])
	# digging on stale floor burns air for every turn
	var s2: Dictionary = TN.new_custom(_lv(["#######", "#S,X,G#", "#######"], 6))
	_run(s2, "RR")
	if int(s2["air"]) != 6 - 1 - TN.DIG_COST:
		e.append("dig on stale floor: air %d" % s2["air"])
	# flood: no bucket, refused; with a bucket, bail 2 turns, bucket used
	var s3: Dictionary = TN.new_custom(_lv(["#########", "#S.~.b.G#", "#########"], 8))
	if TN.can_move(s3, TN.RIGHT) != "":
		e.append("walking up to the flood is fine")
	_run(s3, "R")
	if TN.can_move(s3, TN.RIGHT) != "flood" or TN.move(s3, TN.RIGHT)["turns"] != 0:
		e.append("a flood must refuse without a bucket")
	var s4: Dictionary = TN.new_custom(_lv(["########", "#Sb~..G#", "########"], 8))
	_run(s4, "R")
	if int(s4["bucket"]) != 1:
		e.append("bucket picked up")
	var ev4 := _run(s4, "R")
	if ev4[0] != "bail" or int(s4["bucket"]) != 0 or int(s4["steps"]) != 1 + TN.BAIL_COST:
		e.append("bail: event %s bucket %d steps %d" % [ev4[0], s4["bucket"], s4["steps"]])
	_run(s4, "RRRR")
	if not TN.won(s4):
		e.append("after bailing the way is open")
	return e


func test_lever_goal() -> Array:
	var e: Array = []
	var s: Dictionary = TN.new_custom(_lv(["#########", "#SDL..G##", "#########"], 8))
	# the lever is behind the door in this row; use a proper layout instead
	var s2: Dictionary = TN.new_custom(_lv(["#######", "#SL#G##", "#.#D###", "#...###", "#######"], 8))
	if TN.can_move(s2, TN.RIGHT) != "":
		e.append("lever cell is walkable")
	var ev := _run(s2, "R")
	if ev[0] != "lever":
		e.append("lever event %s" % ev[0])
	if TN.kind_at(s2, TN.idx(s2, 3, 2)) != TN.FLOOR:
		e.append("the lever must open every trapdoor")
	# closed trapdoor refuses
	if TN.can_move(s, TN.RIGHT) != "door":
		e.append("a closed trapdoor refuses, got '%s'" % TN.can_move(s, TN.RIGHT))
	# need items before the goal counts
	var s3: Dictionary = TN.new_custom(_lv(["#####", "#SGw#", "#####"], 8))
	var ev3 := _run(s3, "R")
	if ev3[0] != "goal_need" or TN.finished(s3):
		e.append("goal without the items must not win")
	_run(s3, "R")
	if int(s3["need_left"]) != 0 or TN.finished(s3):
		e.append("picking the last item away from the goal does not win by itself")
	_run(s3, "L")
	if not TN.won(s3):
		e.append("goal with all items wins")
	return e


func test_time_and_wait() -> Array:
	var e: Array = []
	var s: Dictionary = TN.new_custom(_lv(["#####", "#SwG#", "#####"], 8, 30, {"limit": 3}))
	for i in 3:
		TN.wait(s)
	if TN.finished(s):
		e.append("3 waits within a limit of 3 is still playing")
	TN.wait(s)
	if str(s["status"]) != "lost_time":
		e.append("the 4th turn exceeds the limit, got %s" % s["status"])
	if TN.wait(s)["ok"]:
		e.append("no waiting after the end")
	# waiting on stale floor costs air
	var s2: Dictionary = TN.new_custom(_lv(["#####", "#S,G#", "#####"], 3))
	_run(s2, "R")
	TN.wait(s2)
	if int(s2["air"]) != 1:
		e.append("waiting on stale floor costs air, got %d" % s2["air"])
	return e


func test_lantern() -> Array:
	var e: Array = []
	var rows: Array = ["#########"]
	for y in 7:
		rows.append("#" + ".".repeat(7) + "#")
	rows.append("#########")
	rows[4] = "#...S...#"
	rows[5] = "#.......#"
	var s: Dictionary = TN.new_custom(_lv(rows, 6, 10))
	var count := func(a: PackedByteArray) -> int:
		var n := 0
		for v in a:
			n += int(v)
		return n
	var lit: PackedByteArray = TN.lit(s)
	if int(count.call(lit)) != 13:
		e.append("a lantern of 2 lights a 13-cell diamond, got %d" % count.call(lit))
	if lit[int(s["pos"])] != 1:
		e.append("own cell is lit")
	s["oil"] = 0
	if int(count.call(TN.lit(s))) != 5:
		e.append("no oil: only the own cell and 4 neighbours, got %d" % count.call(TN.lit(s)))
	return e


func test_stars() -> Array:
	var e: Array = []
	if TN.three_star_limit(10) != 11 or TN.stars_for(10, 11) != 3 or TN.stars_for(10, 12) != 2 or TN.stars_for(10, 15) != 2 or TN.stars_for(10, 16) != 1:
		e.append("star thresholds around par 10")
	if TN.stars_for(36, TN.three_star_limit(36)) != 3 or TN.stars_for(36, TN.three_star_limit(36) + 1) != 2:
		e.append("three_star_limit disagrees with stars_for")
	var s: Dictionary = TN.new_game(0)
	if TN.stars(s) != 0:
		e.append("no stars before winning")
	return e


func test_plans_win() -> Array:
	var e: Array = []
	var tot := 0
	for li in TN.level_count():
		var lv: Dictionary = TN.levels()[li]
		var r: Dictionary = TN.replay(li, str(lv["solution"]))
		if not r["ok"]:
			e.append("%s: stored solution fails: %s" % [lv["id"], r["error"]])
			continue
		var st: Dictionary = r["state"]
		if int(st["steps"]) != int(lv["par"]):
			e.append("%s: solution takes %d turns, par says %d" % [lv["id"], st["steps"], lv["par"]])
		if TN.stars(st) != 3:
			e.append("%s: solution gives %d stars" % [lv["id"], TN.stars(st)])
		tot += int(lv["par"])
	print("      stored solutions: all %d replay to a win; total par %d turns" % [TN.level_count(), tot])
	return e


func test_solver_matches_par() -> Array:
	var e: Array = []
	var lines: Array = []
	for li in TN.level_count():
		var lv: Dictionary = TN.levels()[li]
		var r: Dictionary = TN.solve(li, 400000)
		if not r["ok"]:
			e.append("%s: solver found no solution (%d nodes)" % [lv["id"], r["nodes"]])
			continue
		if int(r["turns"]) != int(lv["par"]):
			e.append("%s: shortest is %d turns but par says %d" % [lv["id"], r["turns"], lv["par"]])
		var rp: Dictionary = TN.replay(li, str(r["moves"]))
		if not rp["ok"]:
			e.append("%s: solver moves do not replay: %s" % [lv["id"], rp["error"]])
		lines.append("%s %d turns / %d moves / %d nodes" % [lv["id"], r["turns"], str(r["moves"]).length(), r["nodes"]])
	print("      shortest solutions: " + "; ".join(PackedStringArray(lines)))
	# deterministic
	var a: Dictionary = TN.solve(4)
	var b: Dictionary = TN.solve(4)
	if a["moves"] != b["moves"]:
		e.append("solver is not deterministic")
	return e


func test_solver_unsolvable() -> Array:
	var e: Array = []
	# the water is behind a flood and there is no bucket
	var idx: int = TN.add_custom(_lv(["#######", "#S~wG##", "#######"], 8))
	var r: Dictionary = TN.solve(idx, 20000)
	if r["ok"]:
		e.append("solver claims a bucket-less flood level is solvable")
	# not enough air for the dead end and no vent
	var idx2: int = TN.add_custom(_lv(["#########", "#S.,,,,W#", "####G####"], 3))
	if TN.solve(idx2, 20000)["ok"]:
		e.append("solver claims an airless level is solvable")
	# but a solvable tiny level is solved with the right length
	var idx3: int = TN.add_custom(_lv(["#####", "#SwG#", "#####"], 3))
	var r3: Dictionary = TN.solve(idx3, 2000)
	if not r3["ok"] or int(r3["turns"]) != 2:
		e.append("tiny level: %s" % str(r3))
	return e


func test_assist() -> Array:
	var e: Array = []
	var a: Dictionary = TN.new_game(2)
	var b: Dictionary = TN.new_game(2, true)
	if int(b["air"]) != int(a["air"]) + TN.ASSIST_AIR or int(b["oil"]) != int(a["oil"]) + TN.ASSIST_OIL or int(b["lantern"]) != int(a["lantern"]) + 1:
		e.append("assist gives more air, oil and light")
	for li in TN.level_count():
		var r: Dictionary = TN.replay(li, str(TN.levels()[li]["solution"]), true)
		if not r["ok"]:
			e.append("level %d: the stored solution must also win in easy mode: %s" % [li + 1, r["error"]])
	return e


func _random_walk(li: int, seed_v: int, dark: bool, tries: int = 300) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var s: Dictionary = TN.new_game(li)
	if dark:
		s["oil"] = 0
	for _t in tries:
		if TN.finished(s):
			break
		TN.move(s, rng.randi() % 4)
	return TN.won(s)


func test_unlit_random_walk() -> Array:
	var e: Array = []
	var dark_wins := 0
	var lit_wins := 0
	var runs := 0
	for li in TN.level_count():
		for sd in 100:
			runs += 1
			if _random_walk(li, 1000 + sd, true):
				dark_wins += 1
			if sd < 40 and _random_walk(li, 5000 + sd, false):
				lit_wins += 1
	if dark_wins != 0:
		e.append("an unlit random walk won %d of %d runs" % [dark_wins, runs])
	print("      random walks (300 moves, %d runs per kind): unlit wins %d, lit wins %d" % [runs, dark_wins, lit_wins])
	return e


## Greedy bot with the full map: nearest needed item first, then bucket / lever when something blocks, then
## the goal. It ignores air and oil on purpose (a "sensible but careless" player).
func _bot_dir(s: Dictionary) -> int:
	var tiles: PackedByteArray = s["tiles"]
	var targets: Array = []
	for i in tiles.size():
		if TN.NEED_KINDS.has(int(tiles[i])):
			targets.append(i)
	var order: Array = []
	if not targets.is_empty():
		order.append(targets)
	var bucket_t: Array = []
	var lever_t: Array = []
	var has_flood := false
	var has_door := false
	for i in tiles.size():
		match int(tiles[i]):
			TN.BUCKET: bucket_t.append(i)
			TN.LEVER: lever_t.append(i)
			TN.FLOOD: has_flood = true
			TN.DOOR: has_door = true
	if has_flood and int(s["bucket"]) < 1 and not bucket_t.is_empty():
		order.append(bucket_t)
	if has_door and not lever_t.is_empty():
		order.append(lever_t)
	order.append([int(s["goal"])])
	for group in order:
		var d := _bfs_first(s, group)
		if d >= 0:
			return d
	return -1


func _bfs_first(s: Dictionary, goals: Array) -> int:
	var w := int(s["w"])
	var h := int(s["h"])
	var tiles: PackedByteArray = s["tiles"]
	var start := int(s["pos"])
	var first := {}
	var seen := {start: true}
	var q: Array = [start]
	var head := 0
	while head < q.size():
		var cur: int = q[head]
		head += 1
		if cur != start and goals.has(cur):
			return int(first[cur])
		for d in 4:
			var nx: int = cur % w + TN.DIRS[d].x
			var ny: int = cur / w + TN.DIRS[d].y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var n := ny * w + nx
			var k := int(tiles[n])
			if seen.has(n) or k == TN.WALL or k == TN.DOOR or (k == TN.FLOOD and int(s["bucket"]) < 1):
				continue
			seen[n] = true
			first[n] = first[cur] if cur != start else d
			q.append(n)
	return -1


func _bot_play(li: int) -> Dictionary:
	var s: Dictionary = TN.new_game(li)
	for _t in 300:
		if TN.finished(s):
			break
		var d := _bot_dir(s)
		if d < 0 or not TN.move(s, d)["ok"]:
			TN.wait(s)
	return {"won": TN.won(s), "steps": s["steps"], "status": s["status"], "stars": TN.stars(s)}


func _idle_play(li: int) -> Dictionary:
	var s: Dictionary = TN.new_game(li)
	for _t in 400:
		if TN.finished(s):
			break
		TN.wait(s)
	return {"won": TN.won(s), "steps": s["steps"], "status": s["status"]}


func test_autoplay() -> Array:
	var e: Array = []
	var bot1: Dictionary = _bot_play(0)
	if not bot1["won"]:
		e.append("the greedy bot must win level 1, got %s" % str(bot1))
	var lines: Array = []
	var bot_wins := 0
	for li in TN.level_count():
		var b: Dictionary = _bot_play(li)
		var idle: Dictionary = _idle_play(li)
		if idle["won"]:
			e.append("do-nothing player won level %d" % [li + 1])
		if str(idle["status"]) == "play":
			e.append("do-nothing player never loses on level %d" % [li + 1])
		if b["won"]:
			bot_wins += 1
		lines.append("L%d bot %s/%d stars %d, idle %s" % [li + 1, "win" if b["won"] else "lose", b["steps"], b["stars"], idle["status"]])
	print("      autoplay: " + "; ".join(PackedStringArray(lines)))
	print("      greedy bot wins %d of %d levels (competent = wins level 1; careless = loses where air, oil or lever matter)" % [bot_wins, TN.level_count()])
	return e


func test_difficulty_rises() -> Array:
	var e: Array = []
	var par_sum := [0, 0, 0]
	var mech_sum := [0, 0, 0]
	var open_sum := [0, 0, 0]
	for lv in TN.levels():
		var sec := int(lv["sector"])
		par_sum[sec] += int(lv["par"])
		var text := "".join(PackedStringArray(lv["rows"]))
		var m := 0
		for ch in [",", "V", "X", "~", "D", "o"]:
			if text.contains(ch) or (ch == "," and (text.contains("W") or text.contains("F") or text.contains("M") or text.contains("N"))):
				m += 1
		mech_sum[sec] += m
		open_sum[sec] += text.length() - text.count("#")
	var avg_par := []
	var avg_mech := []
	for i in 3:
		avg_par.append(par_sum[i] / 4.0)
		avg_mech.append(mech_sum[i] / 4.0)
	print("      difficulty per sector: average par %s, average mechanics %s, open cells %s" % [str(avg_par), str(avg_mech), str(open_sum)])
	if not (avg_par[0] < avg_par[1] and avg_par[1] < avg_par[2]):
		e.append("average par must rise from sector to sector: %s" % str(avg_par))
	if not (avg_mech[0] < avg_mech[1] and avg_mech[1] < avg_mech[2]):
		e.append("average number of mechanics must rise: %s" % str(avg_mech))
	if int(TN.levels()[11]["par"]) <= int(TN.levels()[0]["par"]) * 2:
		e.append("the last level should be at least twice as long as the first")
	return e


# ---- screens ----------------------------------------------------------------------------------------

func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/tunnels.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_play() -> Array:
	var e: Array = []
	_save.set_v("tun_help", true)
	_save.set_v("tun_stars", {})
	_save.set_v("tun_best", {})
	_save.set_v("tun_runs", 0)
	_save.set_v("tun_assist", false)
	var n: Control = await _open({"level": 0})
	if n.s.is_empty():
		e.append("level did not start")
		return e
	await process_frame
	var bd: Control = n._board
	if bd == null or bd.size.x < 150 or bd.size.y < 150:
		e.append("board has no room: %s" % str(bd.size if bd else Vector2.ZERO))
	# fog: at the start most of the map is unseen
	var seen_n := 0
	for v in n._seen:
		seen_n += int(v)
	if seen_n < 3 or seen_n > 15:
		e.append("fog of war: %d cells seen at the start" % seen_n)
	if n.act(TN.UP) != "wall":
		e.append("walking into rock must be refused")
	if int(n.s["steps"]) != 0:
		e.append("a refused step costs nothing")
	if n.act(TN.DOWN) != "":
		e.append("first step refused")
	if not n.undo() or int(n.s["steps"]) != 0:
		e.append("undo did not restore the turn")
	# the tap geometry: a tap right of the player moves right
	var g: Dictionary = bd.geom()
	var pp := int(n.s["pos"])
	var w := int(n.s["w"])
	var centre: Vector2 = (g["org"] as Vector2) + Vector2((pp % w) + 0.5, (pp / w) + 0.5) * float(g["cs"])
	if bd.dir_towards(centre + Vector2(float(g["cs"]) * 1.2, 0)) != TN.RIGHT or bd.dir_towards(centre + Vector2(0, -float(g["cs"]) * 1.2)) != TN.UP:
		e.append("tap direction")
	# play the stored solution through the screen
	var sol := str(TN.levels()[0]["solution"])
	for i in sol.length():
		var why: String = n.act(TN.DIR_CHARS.find(sol[i]))
		if why != "":
			e.append("solution move %d refused in the UI: %s" % [i, why])
			break
	await process_frame
	var best: Variant = _save.get_v("tun_stars", {})
	if not (best is Dictionary) or int((best as Dictionary).get("t01", 0)) != 3:
		e.append("3 stars were not saved: %s" % str(best))
	if int(_save.get_v("tun_runs", 0)) != 1:
		e.append("tun_runs not counted")
	var bt: Variant = _save.get_v("tun_best", {})
	if not (bt is Dictionary) or int((bt as Dictionary).get("t01", 0)) != int(TN.levels()[0]["par"]):
		e.append("tun_best not saved: %s" % str(bt))
	if n.act(TN.RIGHT) != "done":
		e.append("no step after the result")
	n.open_level(1)
	await process_frame
	if n.li != 1 or n.s.is_empty():
		e.append("open_level(1)")
	# a lost level saves nothing and counts a run
	for i in 60:
		n.rest()
	if not TN.finished(n.s) or TN.won(n.s):
		e.append("waiting out a level loses it")
	if (_save.get_v("tun_stars", {}) as Dictionary).has("t02"):
		e.append("a lost level must not save stars")
	n.queue_free()
	await process_frame
	return e


func test_screen_help() -> Array:
	var e: Array = []
	_save.set_v("tun_help", false)
	var n: Control = await _open({"level": 0})
	if not n.s.is_empty():
		e.append("the first play should show the help before the level")
	n._help_done(true)
	await process_frame
	if n.s.is_empty() or not bool(_save.get_v("tun_help", false)):
		e.append("help should start the level and be remembered")
	n.queue_free()
	await process_frame
	return e


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("tun_stars", {})
	_save.set_v("tun_assist", false)
	var n: Control = await _open({})
	if not n.unlocked(0) or n.unlocked(1):
		e.append("only level 1 is open at the start")
	_save.set_v("tun_stars", {"t01": 1})
	if not n.unlocked(1) or n.unlocked(2):
		e.append("clearing a level opens the next one")
	n.toggle_assist()
	await process_frame
	if not bool(_save.get_v("tun_assist", false)) or not n.assist_on():
		e.append("easy mode toggle")
	n.open_level(0)
	await process_frame
	if int(n.s.get("air", 0)) != int(TN.levels()[0]["air"]) + TN.ASSIST_AIR:
		e.append("easy mode is applied to a new level")
	n._show_cards()
	await process_frame
	n.queue_free()
	await process_frame
	return e
