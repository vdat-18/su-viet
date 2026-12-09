extends SceneTree
## Headless tests for src/core/courier_logic.gd, the level data, the cou_ strings and the courier screen.
## Includes the "autoplay" proof: the stored solution of every level reaches the goal unseen, walking
## straight to the goal is caught on levels 3 and up, standing still never wins, and difficulty rises.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/courier_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var L: GDScript = null
var _levels: Array = []
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/courier_logic.gd")
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/courier.json"))
	if p is Dictionary:
		_levels = (p as Dictionary).get("levels", [])
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_courier_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		t_data, t_ui_keys, t_movement, t_cover_and_cone, t_walls_block_sight, t_crouch_range, t_suspicion,
		t_noise, t_pebble, t_timeout, t_easy_mode, t_deterministic, t_clone, t_solver_small,
		t_solutions_win_unseen, t_solutions_in_easy, t_idle_loses, t_straight_caught, t_difficulty_rises,
		t_stars, t_screen,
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


## A small hand-made level: a 12 x 5 room. `guards` and `rows` can be replaced per test.
func _room(rows: Array = [], guards: Array = [], pebbles: int = 0) -> Dictionary:
	if rows.is_empty():
		rows = ["############",
				"#S.........#",
				"#..........#",
				"#.........G#",
				"############"]
	return {"map": rows, "guards": guards, "pebbles": pebbles, "time": 30}


func _guard(x: int, y: int, face: int, fov: int = 60, rng: int = 6) -> Dictionary:
	return {"route": [[x, y]], "face": face, "fov": fov, "range": rng, "wait": 1000, "scan": 0}


# ---------------------------------------------------------------- data

func t_data() -> Array:
	var errs: Array = []
	if _levels.size() != 10:
		return ["expected 10 levels, got %d" % _levels.size()]
	var per: Dictionary = {}
	var ids: Dictionary = {}
	for lv: Dictionary in _levels:
		var id := str(lv.get("id", ""))
		if ids.has(id) or id == "":
			errs.append("duplicate or empty id " + id)
		ids[id] = true
		per[int(lv.get("setting", 0))] = int(per.get(int(lv.get("setting", 0)), 0)) + 1
		var rows: Array = lv.get("map", [])
		for r in rows:
			if str(r).length() != str(rows[0]).length():
				errs.append("%s: rows differ in width" % id)
				break
		var s = L.new_sim(lv, false)
		for x in s.w:
			if s.cell(x, 0) != 1 or s.cell(x, s.h - 1) != 1:
				errs.append("%s: no wall on the top or bottom border" % id)
				break
		for y in s.h:
			if s.cell(0, y) != 1 or s.cell(s.w - 1, y) != 1:
				errs.append("%s: no wall on the side border" % id)
				break
		if s.path(s.start, s.goal).is_empty():
			errs.append("%s: goal not reachable" % id)
		for g: Dictionary in s.guards:
			for r: Vector2i in g["route"]:
				if not s.walkable(r.x, r.y):
					errs.append("%s: guard route tile %s is blocked" % [id, str(r)])
			var rt: Array = g["route"]
			for i in rt.size():
				if s.path(rt[i], rt[(i + 1) % rt.size()]).is_empty() and rt[i] != rt[(i + 1) % rt.size()]:
					errs.append("%s: guard route is cut" % id)
		for k in ["solution", "par", "time", "pebbles"]:
			if not lv.has(k):
				errs.append("%s: missing %s" % [id, k])
	for setting in [1, 2, 3]:
		if int(per.get(setting, 0)) < 3:
			errs.append("setting %d has fewer than 3 levels" % setting)
	return errs


func t_ui_keys() -> Array:
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/courier.json"))
	if not table is Dictionary:
		return ["courier.json (ui) does not parse"]
	var errs: Array = []
	var re := RegEx.create_from_string("\"(cou_[a-z0-9_]+)\"")
	for m in re.search_all(FileAccess.get_file_as_string("res://src/ui/courier.gd")):
		var k := m.get_string(1)
		if not table.has(k) and k not in ["cou_stars", "cou_time", "cou_easy", "cou_help_seen"]:
			errs.append("missing key " + k)
	for k: String in table:
		if not k.begins_with("cou_") or str(table[k].get("vi", "")) == "" or str(table[k].get("en", "")) == "":
			errs.append("bad entry " + k)
	for i in 10:
		for part in ["name", "hint"]:
			if not table.has("cou_l%d_%s" % [i + 1, part]):
				errs.append("missing level string %d %s" % [i + 1, part])
	for i in 3:
		if not table.has("cou_s%d_name" % (i + 1)) or not table.has("cou_s%d_text" % (i + 1)):
			errs.append("missing setting string %d" % (i + 1))
	# strings are used by the screen through "cou_%s" formats too: the fiction and review note must exist
	if not table.has("cou_fiction") or "AI" not in str(table["cou_fiction"]["en"]):
		errs.append("the fiction / AI draft note is missing")
	return errs


# ---------------------------------------------------------------- rules

func t_movement() -> Array:
	var errs: Array = []
	var s = L.new_sim(_room())
	var x0: int = s.px
	for i in 10:
		s.step(1, 0, 1)
	if s.px - x0 != 10 * L.SPEEDS[1]:
		errs.append("walk moved %d" % (s.px - x0))
	var s2 = L.new_sim(_room())
	for i in 10:
		s2.step(1, 0, 0)
	var s3 = L.new_sim(_room())
	for i in 10:
		s3.step(1, 0, 2)
	if not (s2.px < s.px and s.px < s3.px):
		errs.append("crouch < walk < run expected: %d %d %d" % [s2.px, s.px, s3.px])
	# the wall stops you
	var s4 = L.new_sim(_room())
	for i in 200:
		s4.step(-1, 0, 2)
	if s4.player_tile().x != 1:
		errs.append("walked through the wall: tile %s" % str(s4.player_tile()))
	for i in 200:
		s4.step(0, -1, 2)
	if s4.player_tile().y != 1:
		errs.append("walked through the top wall")
	# water blocks too
	var w = L.new_sim(_room(["######", "#S~.G#", "######"]))
	for i in 60:
		w.step(1, 0, 1)
	if w.player_tile().x != 1:
		errs.append("crossed water")
	# diagonal is not faster than straight by more than 1.2 times
	var d = L.new_sim(_room())
	d.step(1, 1, 1)
	var dist := sqrt(float((d.px - (1 * 32 + 16)) ** 2 + (d.py - (1 * 32 + 16)) ** 2))
	if dist > L.SPEEDS[1] * 1.2:
		errs.append("diagonal too fast: %f" % dist)
	return errs


func t_cover_and_cone() -> Array:
	var errs: Array = []
	# guard at x=9 facing west (180), player at x=5 in the open: seen
	var rows := ["############", "#..........#", "#S.........#", "#.........G#", "############"]
	var lv := _room(rows, [_guard(6, 2, 180)])
	var s = L.new_sim(lv)
	for i in 4:
		s.step(1, 0, 1)
	s.step(0, 0, 1)
	if s.susp == 0:
		errs.append("open ground in the cone should raise suspicion")
	# the same, guard facing away (0 = east): not seen
	var lv2 := _room(rows, [_guard(9, 2, 0)])
	var s2 = L.new_sim(lv2)
	for i in 30:
		s2.step(0, 0, 1)
	if s2.susp != 0:
		errs.append("a guard facing away saw the player")
	# in grass at the same distance: hidden
	var rows3 := ["############", "#..........#", "#Sggggg....#", "#.........G#", "############"]
	var lv3 := _room(rows3, [_guard(9, 2, 180)])
	var s3 = L.new_sim(lv3)
	for i in 28:
		s3.step(1, 0, 0)
	if not s3.in_grass() or s3.peak != 0:
		errs.append("grass did not hide the player (peak %d, in grass %s)" % [s3.peak, str(s3.in_grass())])
	# right next to the guard in grass: seen
	var s4 = L.new_sim(_room(rows3, [_guard(7, 2, 180)]))
	for i in 90:
		s4.step(1, 0, 0)
	if s4.peak == 0:
		errs.append("a guard right beside a grass tile should still see the player")
	return errs


func t_walls_block_sight() -> Array:
	var rows := ["############", "#S...#.....#", "#....#...G.#", "#....#.....#", "############"]
	var s = L.new_sim(_room(rows, [_guard(8, 2, 180)]))
	# guard looks west at the wall at x=5; player at x=1..4 is behind it
	for i in 30:
		s.step(0, 0, 1)
	if s.peak != 0:
		return ["a wall did not block sight"]
	return []


func t_crouch_range() -> Array:
	var rows := ["############", "#S.........#", "#..........#", "#.........G#", "############"]
	var g := _guard(7, 1, 180, 60, 7)  # sees 7 tiles; the player is 6 tiles away
	var a = L.new_sim(_room(rows, [g]))
	a.step(0, 0, 1)
	var b = L.new_sim(_room(rows, [g]))
	b.step(0, 0, 0)
	if a.susp == 0:
		return ["standing: should be seen at 6 tiles of a 7 tile range"]
	if b.susp != 0:
		return ["crouching should shorten the range (60 percent)"]
	return []


func t_suspicion() -> Array:
	var errs: Array = []
	var rows := ["############", "#S.........#", "#..........#", "#.........G#", "############"]
	var s = L.new_sim(_room(rows, [_guard(4, 1, 180)]))
	var n := 0
	while s.state == L.PLAY and n < 200:
		s.step(0, 0, 1)
		n += 1
	if s.state != L.CAUGHT or s.susp != L.MAX_SUSP:
		errs.append("standing in front of a guard should end as CAUGHT (state %d)" % s.state)
	if n > 60:
		errs.append("took %d ticks to be caught at 3 tiles" % n)
	# recovery: partial then out of sight
	var s2 = L.new_sim(_room(rows, [_guard(5, 1, 180, 50, 8)]))
	s2.step(0, 0, 1)
	s2.step(0, 0, 1)
	var up: int = s2.susp
	s2.guards[0]["ang"] = 0
	s2.guards[0]["st"] = L.G_PATROL
	for i in 10:
		s2.step(0, 0, 1)
	var after: int = s2.susp
	if up <= 0:
		errs.append("no suspicion gained")
	elif after >= up:
		errs.append("suspicion did not recover")
	var idle = L.new_sim(_room(rows, [_guard(9, 1, 0)]))
	idle.susp = 50
	for i in 20:
		idle.step(0, 0, 1)
	if idle.susp != 30:
		errs.append("suspicion should drop 1 per tick out of sight: %d" % idle.susp)
	return errs


func t_noise() -> Array:
	var errs: Array = []
	# guard faces away, 4 tiles from the player, behind its back
	var rows := ["############", "#S.........#", "#..........#", "#.........G#", "############"]
	var g := _guard(5, 1, 0, 40, 4)
	var run = L.new_sim(_room(rows, [g]))
	for i in 6:
		run.step(1, 0, 2)
	if int(run.guards[0]["st"]) != L.G_INVEST and int(run.guards[0]["st"]) != L.G_LOOK:
		errs.append("a runner 3 tiles away was not heard (state %d)" % int(run.guards[0]["st"]))
	var crouch = L.new_sim(_room(rows, [g]))
	for i in 12:
		crouch.step(1, 0, 0)
	if int(crouch.guards[0]["st"]) != L.G_PATROL:
		errs.append("a crouching courier was heard")
	return errs


func t_pebble() -> Array:
	var errs: Array = []
	var rows := ["################", "#S.............#", "#..............#", "#.............G#", "################"]
	var lv := _room(rows, [{"route": [[12, 2], [12, 2]], "face": 0, "fov": 40, "range": 4, "wait": 1000, "scan": 0}], 2)
	var s = L.new_sim(lv)
	if s.throw_at(14, 3):
		errs.append("a throw beyond 6 tiles should be refused")
	if not s.throw_at(5, 2):
		errs.append("a throw within range was refused")
	# guard is >= 160 units from (5,2): not drawn; throw near it
	if int(s.guards[0]["st"]) != L.G_PATROL:
		errs.append("a pebble far from the guard still drew it")
	s.step(0, 0, 1)
	if s.throw_at(4, 2):
		errs.append("pebble cool-down ignored")
	for i in 25:
		s.step(0, 0, 1)
	var s2 = L.new_sim(lv)
	for i in 3:
		s2.step(1, 0, 1)
	for i in 60:
		s2.step(1, 0, 0)
	var ok: bool = s2.throw_at(8, 2)
	if not ok:
		errs.append("pebble at 5 tiles refused")
	elif int(s2.guards[0]["st"]) != L.G_INVEST:
		errs.append("the guard did not go to look (state %d)" % int(s2.guards[0]["st"]))
	if s2.pebbles != 1:
		errs.append("pebble count not reduced")
	var guard_x0: int = s2.guards[0]["x"]
	for i in 40:
		s2.step(0, 0, 0)
	if int(s2.guards[0]["x"]) >= guard_x0:
		errs.append("the guard did not walk toward the noise")
	var none = L.new_sim(_room(rows, [], 0))
	if none.throw_at(3, 2):
		errs.append("threw a pebble with none left")
	return errs


func t_timeout() -> Array:
	var s = L.new_sim({"map": ["#####", "#S.G#", "#####"], "guards": [], "time": 2})
	for i in 100:
		s.step(0, 0, 1)
	if s.state != L.TIMEOUT or s.tick != 2 * L.TPS:
		return ["timeout state %d at tick %d" % [s.state, s.tick]]
	var w = L.new_sim({"map": ["#####", "#S.G#", "#####"], "guards": [], "time": 20})
	for i in 40:
		w.step(1, 0, 1)
	if w.state != L.WON:
		return ["did not win by walking to the goal"]
	return []


func t_easy_mode() -> Array:
	var errs: Array = []
	var lv := _room([], [_guard(9, 2, 180, 60, 6)])
	var n = L.new_sim(lv, false)
	var e = L.new_sim(lv, true)
	if int(e.guards[0]["fov"]) >= int(n.guards[0]["fov"]) or int(e.guards[0]["range"]) >= int(n.guards[0]["range"]):
		errs.append("easy mode should narrow the cone")
	if int(e.guards[0]["fov"]) != 36:
		errs.append("easy fov should be 60 percent of 60 = 36, got %d" % int(e.guards[0]["fov"]))
	return errs


func t_deterministic() -> Array:
	for lv: Dictionary in _levels:
		var a: Dictionary = L.run_script(lv, L.straight_script(lv))
		var b: Dictionary = L.run_script(lv, L.straight_script(lv))
		if a != b:
			return ["%s: two runs differ" % lv["id"]]
	return []


func t_clone() -> Array:
	var lv: Dictionary = _levels[4]
	var a = L.new_sim(lv)
	for i in 50:
		a.step(1, 0, 1)
	var b = a.clone()
	for i in 80:
		a.step(0, 1, 1)
		b.step(0, 1, 1)
	if a.px != b.px or a.py != b.py or a.susp != b.susp or a.guards[0]["x"] != b.guards[0]["x"] or a.guards[1]["ang"] != b.guards[1]["ang"]:
		return ["a clone drifted from the original"]
	# stepping the clone must not move the original's guards
	var c = a.clone()
	var gx: int = a.guards[0]["x"]
	for i in 30:
		c.step(0, 0, 1)
	if a.guards[0]["x"] != gx:
		return ["clone shares guard state with the original"]
	return []


func t_solver_small() -> Array:
	# the solver itself must find the 3-tile walk, and nothing for a blocked level
	var lv := _room(["#####", "#S.G#", "#####"], [], 0)
	lv["time"] = 10
	var sol: Array = L.solve(lv)
	if sol.is_empty() or int(L.run_script(lv, sol)["state"]) != L.WON:
		return ["solver failed on a trivial level"]
	var blocked := {"map": ["#####", "#S#G#", "#####"], "guards": [], "time": 3}
	if not L.solve(blocked).is_empty():
		return ["solver found a path through a wall"]
	return []


# ---------------------------------------------------------------- autoplay: the levels themselves

func t_solutions_win_unseen() -> Array:
	var errs: Array = []
	var total := 0
	for lv: Dictionary in _levels:
		var r: Dictionary = L.run_script(lv, lv["solution"])
		if not r["won"] or int(r["peak"]) != 0:
			errs.append("%s: stored solution ends state %d with peak suspicion %d" % [lv["id"], r["state"], r["peak"]])
		elif int(r["ticks"]) > int(lv["par"]) * L.TPS:
			errs.append("%s: solution takes %d ticks, longer than par %d s" % [lv["id"], r["ticks"], lv["par"]])
		elif int(r["ticks"]) > int(lv["time"]) * L.TPS:
			errs.append("%s: solution longer than the time limit" % lv["id"])
		else:
			total += 1
		var stars: int = L.stars_for(bool(r["won"]), int(r["peak"]), int(r["ticks"]), int(lv["par"]) * L.TPS)
		print("AUTOPLAY %s solution: won=%s peak=%d time=%.1fs par=%ds limit=%ds stars=%d" % [lv["id"], r["won"], r["peak"], float(r["ticks"]) / L.TPS, lv["par"], lv["time"], stars])
	if total != _levels.size() and errs.is_empty():
		errs.append("not all levels solved")
	return errs


func t_solutions_in_easy() -> Array:
	var errs: Array = []
	for lv: Dictionary in _levels:
		var r: Dictionary = L.run_script(lv, lv["solution"], true)
		if not r["won"] or int(r["peak"]) != 0:
			errs.append("%s: the solution fails in easy mode" % lv["id"])
	return errs


func t_idle_loses() -> Array:
	var errs: Array = []
	var line := "AUTOPLAY idle:"
	for lv: Dictionary in _levels:
		var r: Dictionary = L.run_script(lv, [])
		line += " %s=%s" % [lv["id"], ["play", "WON", "caught", "timeout"][r["state"]]]
		if r["won"]:
			errs.append("%s: standing still won" % lv["id"])
	print(line)
	return errs


func t_straight_caught() -> Array:
	var errs: Array = []
	var line := "AUTOPLAY straight:"
	for i in _levels.size():
		var lv: Dictionary = _levels[i]
		var r: Dictionary = L.run_script(lv, L.straight_script(lv))
		line += " %s=%s(peak %d)" % [lv["id"], ["play", "won", "CAUGHT", "timeout"][r["state"]], r["peak"]]
		if i >= 2 and r["state"] != L.CAUGHT:
			errs.append("%s: walking straight to the goal should be caught on levels 3 and up (state %d, peak %d)" % [lv["id"], r["state"], r["peak"]])
	print(line)
	return errs


func t_difficulty_rises() -> Array:
	var errs: Array = []
	var guards: Array = []
	var detour: Array = []
	var line := "AUTOPLAY difficulty (guards / pebbles / solution s / straight s):"
	for lv: Dictionary in _levels:
		var s = L.new_sim(lv)
		var straight_ticks: int = (s.path(s.start, s.goal) as Array).size() * 8
		var r: Dictionary = L.run_script(lv, lv["solution"])
		guards.append(s.guards.size())
		detour.append(float(r["ticks"]) / float(maxi(1, straight_ticks)))
		line += " %s=%d/%d/%.0f/%.0f" % [lv["id"], s.guards.size(), lv["pebbles"], float(r["ticks"]) / L.TPS, float(straight_ticks) / L.TPS]
	print(line)
	var first := float(guards[0] + guards[1] + guards[2]) / 3.0
	var last := float(guards[7] + guards[8] + guards[9]) / 3.0
	if last <= first:
		errs.append("late levels should have more guards: %f vs %f" % [last, first])
	var mid := float(guards[3] + guards[4] + guards[5]) / 3.0
	if not (first < mid and mid < last):
		errs.append("guard count should rise first < middle < last: %f %f %f" % [first, mid, last])
	var d_first: float = (detour[0] + detour[1] + detour[2]) / 3.0
	var d_last: float = (detour[7] + detour[8] + detour[9]) / 3.0
	print("AUTOPLAY detour ratio (solution time / straight time): first three %.2f, last three %.2f" % [d_first, d_last])
	if d_last <= d_first:
		errs.append("the late levels need no more detour than the early ones (%f vs %f)" % [d_last, d_first])
	return errs


# ---------------------------------------------------------------- save and screen

func t_stars() -> Array:
	var errs: Array = []
	if L.stars_for(false, 0, 10, 100) != 0:
		errs.append("no stars for a loss")
	if L.stars_for(true, 100, 10, 100) != 1 or L.stars_for(true, 0, 500, 100) != 2 or L.stars_for(true, 0, 90, 100) != 3:
		errs.append("star rules are wrong")
	return errs


func t_screen() -> Array:
	var errs: Array = []
	var s: GDScript = load("res://src/ui/courier.gd")
	if s == null or not s.can_instantiate():
		return ["courier.gd does not compile"]
	_save.set_v("cou_help_seen", true)
	var scr: Control = s.new()
	root.add_child(scr)
	await process_frame
	await process_frame
	if scr._scr != 0:
		errs.append("should open on the level list")
	scr._begin(0)
	await process_frame
	if scr._scr != 1 or scr._sim == null:
		errs.append("level did not open on the ready card")
	scr._start_play()
	if scr._scr != 2:
		errs.append("play did not start")
	for i in 20:
		scr._process(0.05)
		await process_frame
	if scr._sim.tick < 15:
		errs.append("the clock did not run (tick %d)" % scr._sim.tick)
	scr._pause()
	if scr._scr != 3 or not scr._card.visible:
		errs.append("pause card missing")
	var t0: int = scr._sim.tick
	scr._process(0.5)
	if scr._sim.tick != t0:
		errs.append("the clock ran while paused")
	scr._resume()
	# win level 1 with its stored solution through the screen's own finish
	scr._new_attempt()
	scr._start_play()
	for op: Array in (_levels[0] as Dictionary)["solution"]:
		for i in int(op[3]):
			scr._sim.step(int(op[0]), int(op[1]), int(op[2]))
	scr._finish()
	await process_frame
	var st: Variant = _save.get_v("cou_stars", {})
	if not st is Dictionary or int((st as Dictionary).get("l1", 0)) < 2:
		errs.append("the stars were not saved under cou_stars: %s" % str(st))
	if not (_save.get_v("cou_time", {}) is Dictionary) or not (_save.get_v("cou_time", {}) as Dictionary).has("l1"):
		errs.append("the time was not saved under cou_time")
	# a worse result does not overwrite
	scr._save_result("l1", 1, 999)
	if int((_save.get_v("cou_stars", {}) as Dictionary)["l1"]) < 2:
		errs.append("a worse run lowered the saved stars")
	# every level opens and draws once, in both easy settings
	for easy in [false, true]:
		_save.set_v("cou_easy", easy)
		for i in _levels.size():
			scr._begin(i)
			scr._start_play()
			for k in 30:
				scr._process(0.05)
			scr._canvas.queue_redraw()
			await process_frame
	scr._show_menu()
	await process_frame
	scr.queue_free()
	await process_frame
	return errs
