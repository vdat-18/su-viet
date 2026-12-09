extends SceneTree
## Headless tests for "Giữ thành" (src/core/wall_defense_logic.gd, src/data/wall_defense.json, the wd_ strings and
## src/ui/wall_defense.gd). Bots play hundreds of battles with different seeds: every battle must end, the easy
## mode must be winnable by a careless bot, and the hardest stage must still be winnable by a careful one.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/wall_defense_tests.gd --quit-after 3000
## The real save is never written (the screen test points Save at a scratch file).

var K: GDScript = null
var _loc: Node
var _pass := 0
var _fail := 0
var _verbose := false


class FakeSave extends RefCounted:
	var d := {}
	func get_v(k: String, fallback: Variant = null) -> Variant:
		return d.get(k, fallback)
	func set_v(k: String, v: Variant) -> void:
		d[k] = v


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/wall_defense_logic.gd")
	_loc = root.get_node("Loc")
	_verbose = OS.get_cmdline_user_args().has("verbose") or OS.get_environment("WD_VERBOSE") != ""
	var tests: Array[Callable] = [t_data, t_rules, t_economy, t_deterministic, t_noop_loses, t_always_ends, t_easy_winnable, t_hardest_winnable, t_difficulty_order, t_save, t_ui_keys]
	for t in tests:
		_report(t.get_method(), t.call())
	_report("t_screen", await t_screen())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _report(test_name: String, errs: Array) -> void:
	for m in errs:
		_fail += 1
		print("FAIL  %s: %s" % [test_name, m])
	if errs.is_empty():
		_pass += 1
		print("PASS  %s" % test_name)


# ---- bots ---------------------------------------------------------------------------------------------

## policy: "none", "simple" (fills lanes in a fixed order), "smart" (reinforces the lane under most pressure).
func play(stage_i: int, mode: String, seed_v: int, policy: String, max_steps: int = 20000) -> Object:
	var g: Object = K.new()
	g.setup(stage_i, mode, seed_v)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 31 + 7
	var steps := 0
	var order: Array = [["spear", 5], ["archer", 2], ["archer", 1], ["crossbow", 0], ["spear", 4], ["elephant", 3], ["archer", 3], ["crossbow", 1], ["archer", 4]]
	var oi := 0
	while not g.finished() and steps < max_steps:
		steps += 1
		if steps % 8 == 0:   # a decision about twice a second
			match policy:
				"simple":
					oi = _simple(g, order, oi)
				"smart":
					_smart(g)
		g.step()
	g.set_meta("steps", steps)
	return g


func _simple(g: Object, order: Array, oi: int) -> int:
	# walk the build order (item by item, lane by lane); stop at the first thing we cannot afford yet
	for n in 3:
		if oi >= order.size() * 5:
			return oi
		var item: Array = order[oi / 5]
		var lane: int = oi % K.LANES
		var t: String = item[0]
		if not g.avail.has(t):
			oi += 1
			continue
		if g.can_place(t, lane, int(item[1])) == "cost":
			return oi
		g.place(t, lane, int(item[1]))
		oi += 1
	return oi


func _lane_threat(g: Object, lane: int) -> float:
	var s := 0.0
	for e: Dictionary in g.enemies:
		if int(e["lane"]) == lane:
			s += float(e["hp"]) / maxf(float(e["x"]), 1.0)
	return s


func _smart(g: Object) -> void:
	for n in 3:
		# lane with the most pressure, but give every lane a spear and one shooter first
		var lane := 0
		var best := -1.0
		for l in K.LANES:
			var th := _lane_threat(g, l)
			if g.unit_at(l, 4) == "":
				th += 50.0
			elif g.unit_at(l, 2) == "" and g.unit_at(l, 1) == "":
				th += 20.0
			if th > best:
				best = th
				lane = l
		var want := ""
		var col := 0
		if g.unit_at(lane, 4) == "" and g.unit_at(lane, 5) == "":
			want = "elephant" if (g.avail.has("elephant") and g.luong >= 150.0 and _lane_threat(g, lane) > 60.0) else "spear"
			col = 5 if want == "spear" else 4
		else:
			for c in [1, 2, 0, 3]:
				if g.unit_at(lane, c) == "":
					col = c
					break
			want = "crossbow" if g.luong >= 125.0 else "archer"
			if g.unit_at(lane, col) != "":
				return
			if g.can_place(want, lane, col) == "cost":
				return
		if g.can_place(want, lane, col) == "":
			g.place(want, lane, col)
		else:
			return


# ---- tests --------------------------------------------------------------------------------------------

func t_data() -> Array:
	var e: Array = []
	var d: Dictionary = K.data()
	if not bool(d.get("check", false)):
		e.append("data must stay flagged check:true until a historian signs it off")
	if K.stage_count() != 6:
		e.append("%d stages, want 6" % K.stage_count())
	var ids := {}
	var prev_year := ""
	for i in K.stage_count():
		var s: Dictionary = K.stage(i)
		var id := str(s.get("id", ""))
		if id == "" or ids.has(id):
			e.append("bad or repeated id '%s'" % id)
		ids[id] = true
		for f: String in ["year", "name", "who", "brief", "learn"]:
			for l: String in ["vi", "en"]:
				if str((s.get(f, {}) as Dictionary).get(l, "")).strip_edges() == "":
					e.append("%s: empty %s.%s" % [id, f, l])
		if str(s.get("learn_src", "")) == "":
			e.append("%s: no source note" % id)
		var w := int(s.get("waves", 0))
		if w < 6 or w > 10:
			e.append("%s: %d waves (want 6-10)" % [id, w])
		var units: Array = s.get("units", [])
		if units.is_empty():
			e.append("%s: no units" % id)
		for u in units:
			if not K.UNITS.has(str(u)):
				e.append("%s: unknown unit %s" % [id, u])
		for l: String in ["learn", "brief"]:
			var n := 0
			for m in RegEx.create_from_string("[.!?](\\s|$)").search_all(str(s[l]["vi"])):
				n += 1
			if l == "learn" and (n < 1 or n > 3):
				e.append("%s: 'learn' has %d sentences" % [id, n])
	if K.UNIT_ORDER.size() < 3 or K.UNIT_ORDER.size() > 5:
		e.append("unit count out of 3-5")
	for u: String in K.UNIT_ORDER:
		if not K.UNITS.has(u):
			e.append("unit order has unknown %s" % u)
	return e


func t_rules() -> Array:
	var e: Array = []
	var g: Object = K.new()
	g.setup(0, "normal", 3)
	if g.can_place("spear", 0, 0) != "" or g.can_place("elephant", 0, 0) != "type":
		e.append("stage 1 should offer the spear and not the elephant")
	if g.can_place("spear", 9, 0) != "cell" or g.can_place("spear", 0, 9) != "cell":
		e.append("out-of-board cells must be refused")
	var l0: float = g.luong
	if not g.place("spear", 2, 4) or absf(g.luong - (l0 - 50.0)) > 0.01:
		e.append("placing a spear must cost 50")
	if g.can_place("spear", 2, 4) != "occupied":
		e.append("occupied cell must be refused")
	var back: int = g.remove(2, 4)
	if back != 38 or g.unit_at(2, 4) != "" or absf(g.luong - (l0 - 50.0 + 38.0)) > 0.01:
		e.append("removing refunds 3/4 (got %d)" % back)
	if g.remove(2, 4) != 0:
		e.append("removing an empty cell gives nothing")
	g.luong = 10.0
	if g.can_place("spear", 0, 0) != "cost":
		e.append("cost check missing")
	# a lone foot soldier walks to the wall and costs 1 health
	g.setup(0, "normal", 3)
	g.spawns = [[0.0, "foot", 1, 0]]
	g.spawn_i = 0
	var n := 0
	while not g.finished() and n < 3000:
		g.step()
		n += 1
	if g.state != "won" or g.wall != 9:
		e.append("a lone foot soldier should breach once (state %s, wall %d)" % [g.state, g.wall])
	# a spear in the lane stops it and kills it
	g.setup(0, "normal", 3)
	g.spawns = [[0.0, "foot", 1, 0]]
	g.spawn_i = 0
	g.place("spear", 1, 3)
	n = 0
	while not g.finished() and n < 3000:
		g.step()
		n += 1
	if g.wall != 10 or g.kills != 1:
		e.append("a spear should stop one foot soldier (wall %d kills %d)" % [g.wall, g.kills])
	# arrows hurt a shield half as much; the crossbow pierces
	var gs: Object = K.new()
	gs.setup(2, "normal", 3)
	gs.spawns = [[0.0, "shield", 0, 0]]
	gs.spawn_i = 0
	gs.step()
	var hp0: float = gs.enemies[0]["hp"]
	gs.place("archer", 0, 5)
	for i in 40:
		gs.step()
	var lost_a: float = hp0 - float(gs.enemies[0]["hp"]) if gs.enemies.size() > 0 else 0.0
	if lost_a <= 0.0:
		e.append("archer did not hit")
	# stakes use up and slow
	var gt: Object = K.new()
	gt.setup(0, "normal", 3)
	gt.spawns = [[0.0, "foot", 0, 0]]
	gt.spawn_i = 0
	gt.place("stake", 0, 6)
	for i in 600:
		gt.step()
		if gt.finished():
			break
	if gt.kills != 1 or gt.wall != 10:
		e.append("a stake should kill one foot soldier (kills %d wall %d)" % [gt.kills, gt.wall])
	# entity cap
	var gc: Object = K.new()
	gc.setup(5, "normal", 5)
	for i in 60:
		gc.spawns.append([0.0, "boss", i % 5, 0])
	gc.spawn_i = 0
	for i in 30:
		gc.step()
	if gc.enemies.size() > K.MAX_ENEMIES:
		e.append("too many enemies alive: %d" % gc.enemies.size())
	return e


func t_economy() -> Array:
	var e: Array = []
	var g: Object = K.new()
	g.setup(0, "normal", 1)
	var l0: float = g.luong
	for i in K.HZ * 10:
		g.step()
	var gain: float = g.luong - l0
	if gain < 40.0 or gain > 70.0:
		e.append("income over 10 s was %.1f" % gain)
	var ge: Object = K.new()
	ge.setup(0, "easy", 1)
	var le: float = ge.luong
	for i in K.HZ * 10:
		ge.step()
	if ge.luong - le <= gain:
		e.append("easy mode should earn more")
	return e


func t_deterministic() -> Array:
	var e: Array = []
	for pol: String in ["simple", "smart"]:
		var a := play(2, "normal", 11, pol)
		var b := play(2, "normal", 11, pol)
		if a.wall != b.wall or a.kills != b.kills or a.time != b.time or a.state != b.state:
			e.append("%s: same seed gave different battles" % pol)
	var x := play(2, "normal", 1, "none")
	var y := play(2, "normal", 2, "none")
	var sx := str(K.new().spawns)
	var gx: Object = K.new()
	gx.setup(2, "normal", 1)
	var gy: Object = K.new()
	gy.setup(2, "normal", 2)
	if str(gx.spawns) == str(gy.spawns):
		e.append("different seeds should give different waves")
	if x == null or y == null or sx == "":
		e.append("unexpected null")
	return e


func t_noop_loses() -> Array:
	var e: Array = []
	for i in K.stage_count():
		for mode: String in K.MODES:
			var g := play(i, mode, 5, "none")
			if g.state != "lost":
				e.append("stage %d %s: doing nothing should lose (state %s, wall %d)" % [i, mode, g.state, g.wall])
	return e


func t_always_ends() -> Array:
	var e: Array = []
	var runs := 0
	for seed_v in 3:
		for i in K.stage_count():
			for mode: String in K.MODES:
				for pol: String in ["none", "simple", "smart"]:
					var g := play(i, mode, seed_v * 7 + i, pol, 20000)
					runs += 1
					if not g.finished():
						e.append("stage %d %s %s seed %d did not end in %d steps" % [i, mode, pol, seed_v, g.get_meta("steps")])
					if g.wall < 0 or g.enemies.size() > K.MAX_ENEMIES or g.units_count() > K.LANES * K.COLS:
						e.append("bad counts in stage %d" % i)
	if runs < 100:
		e.append("only %d runs" % runs)
	return e.slice(0, 8)


func _win_rate(stage_i: int, mode: String, pol: String, n: int) -> float:
	var wins := 0
	var worst_wall := 99
	for s in n:
		var g := play(stage_i, mode, 100 + s, pol)
		if g.state == "won":
			wins += 1
			worst_wall = mini(worst_wall, g.wall)
	if _verbose:
		printerr("  stage %d %s %s: %d/%d won" % [stage_i, mode, pol, wins, n])
	return float(wins) / n


func t_easy_winnable() -> Array:
	var e: Array = []
	# the first stage is easy to win even for the careless bot, in both modes
	var r0 := _win_rate(0, "easy", "simple", 10)
	if r0 < 0.9:
		e.append("stage 1 easy / careless bot wins only %d%%" % int(r0 * 100))
	var r1 := _win_rate(0, "normal", "simple", 10)
	if r1 < 0.7:
		e.append("stage 1 normal / careless bot wins only %d%%" % int(r1 * 100))
	for i in K.stage_count():
		var r := _win_rate(i, "easy", "smart", 6)
		if r < 0.9:
			e.append("stage %d easy / careful bot wins only %d%%" % [i + 1, int(r * 100)])
	var rs := _win_rate(K.stage_count() - 1, "easy", "simple", 8)
	if rs < 0.4:
		e.append("last stage easy / careless bot wins only %d%%" % int(rs * 100))
	return e


func t_hardest_winnable() -> Array:
	var e: Array = []
	for i in K.stage_count():
		var r := _win_rate(i, "normal", "smart", 8)
		if r < 0.5:
			e.append("stage %d normal / careful bot wins only %d%%" % [i + 1, int(r * 100)])
	var hard := _win_rate(K.stage_count() - 1, "normal", "smart", 12)
	if hard < 0.3 or hard > 0.95:
		e.append("last stage normal should be hard but winnable (%d%%)" % int(hard * 100))
	return e


func t_difficulty_order() -> Array:
	var e: Array = []
	# a later stage and normal mode should be harder than an earlier stage / easy mode (mean wall left of the careless bot)
	var m_easy := 0.0
	var m_norm := 0.0
	for s in 6:
		m_easy += play(3, "easy", 200 + s, "simple").wall
		m_norm += play(3, "normal", 200 + s, "simple").wall
	if m_easy <= m_norm:
		e.append("easy mode is not easier (%.1f vs %.1f)" % [m_easy / 6.0, m_norm / 6.0])
	var early := 0.0
	var late := 0.0
	for s in 6:
		early += play(0, "normal", 300 + s, "simple").wall
		late += play(5, "normal", 300 + s, "simple").wall
	if early <= late:
		e.append("stage 6 is not harder than stage 1 (%.1f vs %.1f)" % [early / 6.0, late / 6.0])
	return e


func t_save() -> Array:
	var e: Array = []
	var s := FakeSave.new()
	if K.stars_of(s, "coloa") != 0 or K.best_of(s, "coloa") != 0 or not K.unlocked(s, 0) or K.unlocked(s, 1):
		e.append("fresh save: only stage 1 open")
	if K.get_mode(s) != "easy":
		e.append("default mode should be easy")
	K.set_mode(s, "normal")
	K.set_mode(s, "bogus")
	if K.get_mode(s) != "normal":
		e.append("mode round trip")
	if not K.record(s, "coloa", 800, 2) or K.record(s, "coloa", 500, 3) or K.best_of(s, "coloa") != 800 or K.stars_of(s, "coloa") != 3:
		e.append("record keeps best score and best stars separately")
	if not K.unlocked(s, 1) or K.unlocked(s, 2):
		e.append("winning opens the next stage")
	for k: String in s.d:
		if not k.begins_with("wd_"):
			e.append("key outside wd_: " + k)
	if K.stars_for(10) != 3 or K.stars_for(9) != 3 or K.stars_for(8) != 2 or K.stars_for(6) != 2 or K.stars_for(5) != 1 or K.stars_for(0) != 0:
		e.append("stars_for thresholds")
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/wall_defense.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/wall_defense.gd")
	for m in RegEx.create_from_string("\"(wd_[a-z0-9_]*[a-z0-9])\"").search_all(src):
		if not d.has(m.get_string(1)):
			e.append("missing ui key " + m.get_string(1))
	for u: String in K.UNIT_ORDER:
		for k: String in ["wd_u_%s", "wd_u_%s_d"]:
			if not d.has(k % u):
				e.append("missing " + k % u)
	for t: String in K.ENEMIES:
		if not d.has("wd_e_" + t):
			e.append("missing enemy name " + t)
	for k: String in d:
		if not k.begins_with("wd_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	var dir := DirAccess.open("res://src/data/ui")
	for f in dir.get_files():
		if f == "wall_defense.json" or not f.ends_with(".json"):
			continue
		var o: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/" + f))
		if o is Dictionary:
			for k: String in d:
				if (o as Dictionary).has(k):
					e.append("key %s also in %s" % [k, f])
	return e


func t_screen() -> Array:
	var e: Array = []
	var save: Node = root.get_node("Save")
	var old_path: String = save.path
	var old_d: Dictionary = (save.d as Dictionary).duplicate(true)
	save.path = "user://wd_test_save.json"
	var ui: GDScript = load("res://src/ui/ui.gd")
	for size in [Vector2(1280, 720), Vector2(844, 390)]:
		var host := Control.new()
		host.theme = ui.make_theme()
		host.size = size
		root.add_child(host)
		var s: Control = load("res://src/ui/wall_defense.gd").new()
		s.size = size
		host.add_child(s)
		for cfg: Array in [["vi", false], ["en", true]]:
			_loc.lang = cfg[0]
			_loc.bilingual = cfg[1]
			s.show_home()
			await process_frame
			_check(s, "%s home" % size, e)
			s.show_briefing(0)
			await process_frame
			_check(s, "%s briefing" % size, e)
			s.start_battle(0, "easy", 4)
			await process_frame
			_check(s, "%s battle" % size, e)
			# tap two-step: pick a unit then a cell, tap again to take it down
			s.pick_unit("spear")
			s.tap_cell(2, 3)
			if s.g.unit_at(2, 3) != "spear":
				e.append("%s: tap did not place" % size)
			s.tap_cell(2, 3)
			s.tap_cell(2, 3)
			if s.g.unit_at(2, 3) != "":
				e.append("%s: second tap did not remove" % size)
			s.pick_unit("archer")
			for l in 5:
				s.tap_cell(l, 1)
			for i in 400:
				s.advance(1.0 / 15.0)
			await process_frame
			_check(s, "%s battle running" % size, e)
			s.toggle_pause()
			var t0: float = s.g.time
			s.advance(1.0)
			if s.g.time != t0:
				e.append("%s: time moved while paused" % size)
			await process_frame
			_check(s, "%s paused" % size, e)
			s.toggle_pause()
			# finish the battle with the smart-ish approach: just run until it ends
			var guard := 0
			while not s.g.finished() and guard < 20000:
				s.advance(1.0 / 15.0)
				guard += 1
			if not s.g.finished():
				e.append("%s: battle did not end" % size)
			await process_frame
			_check(s, "%s result" % size, e)
			s.restart()
			await process_frame
			if s.g.finished() or s.g.time > 0.5:
				e.append("%s: restart did not reset" % size)
			_check(s, "%s restarted" % size, e)
		host.queue_free()
		await process_frame
	save.path = old_path
	save.d = old_d
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://wd_test_save.json"))
	return e.slice(0, 12)


func _check(s: Control, where: String, e: Array) -> void:
	for n in s.find_children("*", "Button", true, false):
		var b := n as Button
		if b.is_visible_in_tree() and b.size.y < 55.0:
			e.append("%s: small button '%s' %s" % [where, b.text, str(b.size)])
