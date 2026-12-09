extends SceneTree
## Headless tests for "Bay binh" (src/core/tactics_grid_logic.gd, src/data/tactics_grid.json, the tg_ strings,
## src/ui/tactics_grid.gd). The real save is never touched (a scratch save path is used).
## The key tests: every battle is solved by a search bot (beam search) within its turn limit, in both
## difficulties; the stored plans (used by the Hint button) replay to a win; doing nothing never wins;
## hundreds of random / greedy games with different AI seeds always finish.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/tactics_grid_tests.gd --quit-after 3000

var K: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node

const LEVEL_IDS := ["lamson", "chilang", "nhunguyet", "bachdang938", "rachgam", "dongda", "dongquan", "bachdang1288"]


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/tactics_grid_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_tg_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_ui_keys, test_rules_terrain, test_rules_combat, test_rules_tide_and_ai, test_deterministic,
		test_plans_win, test_idle_does_not_win, test_bot_solves, test_bot_both_modes_hard_cases, test_random_games,
		test_greedy_games, test_screen_home, test_screen_play,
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


## A tiny hand-made level. rows: 5 strings of 7 chars.
func _mini(rows: Array, units: Array, extra: Dictionary = {}) -> Dictionary:
	var d := {"id": "t", "map": rows, "units": units, "objective": "kill_all", "limit": 6, "par": 4, "seed": 1}
	d.merge(extra, true)
	return d


func _u(t: String, team: int, x: int, y: int, extra: Dictionary = {}) -> Dictionary:
	var d := {"t": t, "team": team, "x": x, "y": y}
	d.merge(extra, true)
	return d


const OPEN := [".......", ".......", ".......", ".......", "......."]


func _state_of(g: RefCounted) -> Dictionary:
	return g.new_state()


# ---- data -----------------------------------------------------------------------------------------

func test_data() -> Array:
	var e: Array = []
	if K.level_count() != 8:
		e.append("need 8 battles, have %d" % K.level_count())
	if not bool(K.data().get("check", false)):
		e.append("data must stay flagged check:true until a teacher signs it off")
	var ids := {}
	for li in K.level_count():
		var lv: Dictionary = K.levels()[li]
		var id := str(lv["id"])
		if li < LEVEL_IDS.size() and id != LEVEL_IDS[li]:
			e.append("level %d is %s, expected %s" % [li, id, LEVEL_IDS[li]])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		var rows: Array = lv["map"]
		if rows.size() != K.H:
			e.append("%s: %d rows" % [id, rows.size()])
			continue
		var water := 0
		for y in rows.size():
			if str(rows[y]).length() != K.W:
				e.append("%s: row %d has width %d" % [id, y, str(rows[y]).length()])
				continue
			for x in K.W:
				var ch := str(rows[y])[x]
				if not ".FHSWPDX".contains(ch):
					e.append("%s: bad terrain %s" % [id, ch])
				if "WPD".contains(ch):
					water += 1
				if ch == "P" and str(lv.get("tide", "")) == "":
					e.append("%s: stakes need a tide pattern" % id)
		if not ["kill_gen", "kill_all", "reach", "hold"].has(str(lv["objective"])):
			e.append("%s: bad objective" % id)
		if str(lv["objective"]) == "reach" and (lv.get("goal", []) as Array).is_empty():
			e.append("%s: reach needs a goal cell" % id)
		if str(lv["objective"]) == "hold" and (lv.get("camp", []) as Array).is_empty():
			e.append("%s: hold needs camp cells" % id)
		if int(lv["par"]) < 2 or int(lv["par"]) > int(lv["limit"]) or int(lv["limit"]) > 10:
			e.append("%s: bad par/limit %s/%s" % [id, lv["par"], lv["limit"]])
		for c: Variant in (lv.get("tide", "") as String):
			if not "HL".contains(str(c)):
				e.append("%s: tide letters must be H or L" % id)
		var g: RefCounted = K.new(lv, false)
		var s: Dictionary = g.new_state()
		var seen := {}
		var mine := 0
		var foes := 0
		var my_gen := 0
		var foe_gen := 0
		for u: PackedInt32Array in s["u"]:
			var c: int = K.idx(u[K.X], u[K.Y])
			if u[K.X] < 0 or u[K.X] >= K.W or u[K.Y] < 0 or u[K.Y] >= K.H:
				e.append("%s: unit off the board" % id)
				continue
			if seen.has(c):
				e.append("%s: two units on cell %d" % [id, c])
			seen[c] = true
			var cost: int = g.step_cost(u[K.TYPE], c, 0, 9)
			if cost < 0:
				e.append("%s: a %s stands on terrain %s it cannot enter" % [id, K.TYPES[u[K.TYPE]], g.tc(c)])
			if u[K.TEAM] == 0:
				mine += 1
				my_gen += u[K.GEN]
			else:
				foes += 1
				foe_gen += u[K.GEN]
		if mine < 3 or mine > 6 or foes < 3 or foes > 10:
			e.append("%s: %d vs %d units" % [id, mine, foes])
		if my_gen != 1:
			e.append("%s: you need exactly one general" % id)
		if str(lv["objective"]) == "kill_gen" and foe_gen != 1:
			e.append("%s: kill_gen needs one enemy general" % id)
		for k in ["name", "intro", "tip", "year"]:
			for l in ["vi", "en"]:
				if str(lv[k].get(l, "")).strip_edges() == "":
					e.append("%s: %s needs %s" % [id, k, l])
		var f: Dictionary = lv["fact"]
		if not ["true", "legend", "disputed"].has(str(f.get("label", ""))):
			e.append("%s: fact label" % id)
		if (lv.get("sources", []) as Array).is_empty():
			e.append("%s: needs sources" % id)
		for l in ["vi", "en"]:
			var txt := str(f.get(l, ""))
			if txt.strip_edges() == "":
				e.append("%s: fact needs %s" % [id, l])
			for ch in txt:
				if ch.unicode_at(0) > 0x2000 and not "–—‘’“”…".contains(ch):
					e.append("%s: unusual character U+%04X in fact" % [id, ch.unicode_at(0)])
		for l in ["vi", "en"]:
			for k in ["intro", "tip"]:
				for ch in str(lv[k][l]):
					if ch.unicode_at(0) > 0x2000 and not "–—‘’“”…".contains(ch):
						e.append("%s: unusual character U+%04X in %s" % [id, ch.unicode_at(0), k])
		var plan: Variant = lv.get("plan", {})
		if not (plan is Dictionary) or (plan as Dictionary).get("norm", []).is_empty() or (plan as Dictionary).get("easy", []).is_empty():
			e.append("%s: stored plans (Hint) missing" % id)
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var keys: Array[String] = [
		"tg_title", "tg_menu_title", "tg_menu_desc", "tg_intro", "tg_note", "tg_mode", "tg_easy", "tg_normal", "tg_progress", "tg_level_btn",
		"tg_level_stars", "tg_level_new", "tg_level_locked", "tg_turn", "tg_goal_kill_gen", "tg_goal_kill_all", "tg_goal_reach", "tg_goal_hold",
		"tg_tide_H", "tg_tide_L", "tg_tide_next_L", "tg_u_G", "tg_u_A", "tg_u_S", "tg_u_C", "tg_u_E", "tg_u_B", "tg_l_G", "tg_l_A", "tg_l_S",
		"tg_l_C", "tg_l_E", "tg_l_B", "tg_unit_info", "tg_status_start", "tg_status_pick", "tg_status_moved", "tg_status_hit", "tg_status_kill",
		"tg_report", "tg_end", "tg_undo", "tg_hint", "tg_restart", "tg_next", "tg_levels", "tg_result_win", "tg_result_lose", "tg_why_general",
		"tg_why_camp", "tg_why_turns", "tg_result_stars", "tg_star_rule", "tg_result_stats", "tg_result_score", "tg_learn_title", "tg_label_true",
		"tg_sources", "tg_tip_title", "tg_start", "tg_help", "tg_keys", "tg_legend"]
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/tactics_grid.json"))
	if not (raw is Dictionary):
		return ["tactics_grid.json (ui) is not valid JSON"]
	for k in keys:
		if not (raw as Dictionary).has(k):
			e.append("missing key " + k)
			continue
		for l in ["vi", "en"]:
			if str((raw[k] as Dictionary).get(l, "")).strip_edges() == "":
				e.append("%s needs %s" % [k, l])
	for k: String in raw:
		if not k.begins_with("tg_"):
			e.append("key %s must start with tg_" % k)
	# format strings must take the number of arguments the screen passes
	var counts := {"tg_progress": 3, "tg_level_btn": 2, "tg_level_stars": 1, "tg_level_locked": 1, "tg_turn": 2, "tg_unit_info": 7, "tg_status_hit": 1, "tg_report": 2, "tg_undo": 1, "tg_star_rule": 2, "tg_result_stats": 3, "tg_result_score": 2, "tg_sources": 1, "tg_hint_move": 1, "tg_hint_stay": 1}
	for k: String in counts:
		for l in ["vi", "en"]:
			var n := str(raw[k][l]).count("%d") + str(raw[k][l]).count("%s")
			if n != int(counts[k]):
				e.append("%s (%s) has %d placeholders, the screen passes %d" % [k, l, n, int(counts[k])])
	return e


# ---- rules ----------------------------------------------------------------------------------------

func test_rules_terrain() -> Array:
	var e: Array = []
	# swamp: infantry pay 2, mounted get stuck, +1 damage to whoever stands in it
	var g: RefCounted = K.new(_mini([".......", ".SS....", ".......", ".......", "......."],
		[_u("G", 0, 0, 4), _u("C", 0, 0, 1), _u("S", 0, 0, 3), _u("S", 1, 6, 4)]), false)
	var s: Dictionary = g.new_state()
	var cav := 1
	if g.do_move(s, cav, 1, 1) != "":
		e.append("a horse must be able to enter a swamp")
	if (s["u"][cav] as PackedInt32Array)[K.STUCK] != 1:
		e.append("a horse in a swamp must be stuck")
	if (s["u"][cav] as PackedInt32Array)[K.MOVED] != 1:
		e.append("move flag not set")
	g.end_turn(s)
	if (s["u"][cav] as PackedInt32Array)[K.MOVED] != 1:
		e.append("a stuck horse must lose its next move")
	g.end_turn(s)
	if (s["u"][cav] as PackedInt32Array)[K.MOVED] != 0:
		e.append("a stuck horse must be free after one lost move")
	var r: PackedInt32Array = g.reach(s, 2)
	if r[K.idx(0, 2)] != 1 or r[K.idx(1, 1)] != K.INF:
		e.append("reach: occupied cell must be blocked (%d/%d)" % [r[K.idx(0, 2)], r[K.idx(1, 1)]])
	# forest hides a unit from range 2
	g = K.new(_mini([".......", ".......", "..F....", ".......", "......."],
		[_u("G", 0, 0, 4), _u("A", 0, 0, 2), _u("S", 1, 2, 2)]), false)
	s = g.new_state()
	if g.targets_from(s, 1, K.idx(0, 2)).size() != 0:
		e.append("an archer must not hit a unit hidden in a forest from 2 cells away")
	if g.targets_from(s, 1, K.idx(1, 2)).size() != 1:
		e.append("an archer must hit a forest unit from the next cell")
	# hill gives archers range 3
	g = K.new(_mini([".......", ".......", "H......", ".......", "......."],
		[_u("G", 0, 0, 4), _u("A", 0, 0, 2), _u("S", 1, 3, 2)]), false)
	s = g.new_state()
	if g.targets_from(s, 1, K.idx(0, 2)).size() != 1:
		e.append("an archer on a hill must reach 3 cells")
	if g.targets_from(s, 1, K.idx(0, 3)).size() != 0:
		e.append("an archer off the hill must not reach 3 cells")
	# water only for boats, ford slow for land, wall blocks
	g = K.new(_mini([".W.D.X.", ".W.D...", ".W.D...", ".W.D...", ".W.D..."],
		[_u("G", 0, 0, 0), _u("B", 0, 1, 0), _u("S", 1, 6, 4)]), false)
	if g.step_cost(0, K.idx(1, 0), 0, 2) != -1:
		e.append("land units must not enter water")
	if g.step_cost(5, K.idx(1, 0), 0, 3) != 1:
		e.append("boats must enter water")
	if g.step_cost(5, K.idx(0, 0), 0, 3) != -1:
		e.append("boats must not go on land")
	if g.step_cost(0, K.idx(3, 0), 0, 2) != 2:
		e.append("a ford costs land units 2")
	if g.step_cost(0, K.idx(5, 0), 0, 2) != -1:
		e.append("walls block")
	return e


func test_rules_combat() -> Array:
	var e: Array = []
	var g: RefCounted = K.new(_mini(OPEN, [_u("G", 0, 0, 4), _u("S", 0, 1, 1), _u("C", 1, 2, 1), _u("S", 1, 5, 1, {"sleep": 1, "hp": 3}), _u("A", 0, 4, 1)]), false)
	var s: Dictionary = g.new_state()
	if g.damage(s, 1, 2) != 2:
		e.append("a spear must do 1 extra damage to cavalry (got %d)" % g.damage(s, 1, 2))
	if g.damage(s, 4, 3) != 2:
		e.append("a sleeping unit takes 1 extra damage (got %d)" % g.damage(s, 4, 3))
	if g.do_attack(s, 1, 2) != "":
		e.append("adjacent attack refused")
	if (s["u"][2] as PackedInt32Array)[K.HP] != 0:
		e.append("a 2-hp horse hit by a spear must die")
	if g.do_attack(s, 1, 2) == "":
		e.append("a unit must not attack twice in a turn")
	if g.do_move(s, 1, 2, 2) == "":
		e.append("a unit must not move after attacking")
	var why: String = g.do_attack(s, 4, 3)
	if why != "":
		e.append("archer shot refused: " + why)
	if (s["u"][3] as PackedInt32Array)[K.SLEEP] != 0:
		e.append("a hit wakes a sleeper")
	if s["over"] != "":
		e.append("game ended too early: " + str(s["over"]))
	# winning by objective
	g = K.new(_mini(OPEN, [_u("G", 0, 0, 4), _u("G", 1, 1, 4, {"hp": 1})], {"objective": "kill_gen"}), false)
	s = g.new_state()
	g.do_attack(s, 0, 1)
	if s["over"] != "win":
		e.append("killing the enemy general must win kill_gen")
	g = K.new(_mini(OPEN, [_u("G", 0, 0, 4, {"hp": 1}), _u("G", 1, 1, 4)], {"objective": "kill_gen"}), false)
	s = g.new_state()
	g.end_turn(s)
	if s["over"] != "lose":
		e.append("the enemy must kill a 1-hp general next to it (over=%s)" % str(s["over"]))
	g = K.new(_mini(OPEN, [_u("G", 0, 0, 4), _u("S", 0, 5, 2), _u("S", 1, 6, 0, {"ai": 1})], {"objective": "reach", "goal": [[6, 2]]}), false)
	s = g.new_state()
	g.do_move(s, 1, 6, 2)
	if s["over"] != "win":
		e.append("standing on the goal cell must win reach")
	# hold: win when the turns run out
	g = K.new(_mini(OPEN, [_u("G", 0, 0, 0), _u("S", 1, 6, 4, {"ai": 1})], {"objective": "hold", "camp": [[0, 2]], "limit": 2}), false)
	s = g.new_state()
	g.end_turn(s)
	g.end_turn(s)
	if s["over"] != "win":
		e.append("hold must be won at the end of the last turn (over=%s)" % str(s["over"]))
	# kill_all lost on the turn limit
	g = K.new(_mini(OPEN, [_u("G", 0, 0, 0), _u("S", 1, 6, 4, {"ai": 1})], {"limit": 2}), false)
	s = g.new_state()
	g.end_turn(s)
	g.end_turn(s)
	if s["over"] != "lose":
		e.append("running out of turns must lose kill_all")
	# easy mode: more turns, more health for you only
	var ge: RefCounted = K.new(_mini(OPEN, [_u("G", 0, 0, 0), _u("S", 1, 6, 4)]), true)
	var se: Dictionary = ge.new_state()
	if ge.limit != 8 or (se["u"][0] as PackedInt32Array)[K.HP] != 4 or (se["u"][1] as PackedInt32Array)[K.HP] != 2:
		e.append("easy mode: +2 turns, +1 health for your units only")
	# stars
	g = K.new(_mini(OPEN, [_u("G", 0, 0, 4), _u("S", 1, 6, 0)], {"par": 3}), false)
	s = {"over": "win", "turn": 3, "lost": 0, "u": []}
	if g.stars(s) != 3:
		e.append("3 stars: win within par without losses")
	s["lost"] = 1
	if g.stars(s) != 2:
		e.append("2 stars: win within par")
	s["turn"] = 5
	if g.stars(s) != 1:
		e.append("1 star: a slow win")
	s["over"] = "lose"
	if g.stars(s) != 0:
		e.append("no stars for a loss")
	return e


func test_rules_tide_and_ai() -> Array:
	var e: Array = []
	var rows := ["WWWWWWW", "WWWPWWW", "WWWWWWW", ".......", "......."]
	var g: RefCounted = K.new(_mini(rows, [_u("G", 0, 0, 4), _u("B", 1, 3, 1, {"hp": 3, "sleep": 1})], {"tide": "HLHL"}), false)
	var s: Dictionary = g.new_state()
	# turn 1 is high tide and the next is low: the boat on the stakes is hurt at the end of the turn
	g.end_turn(s)
	if (s["u"][1] as PackedInt32Array)[K.HP] != 1:
		e.append("a boat on stakes must lose 2 health when the tide falls (hp %d)" % (s["u"][1] as PackedInt32Array)[K.HP])
	# not when the tide rises
	g = K.new(_mini(rows, [_u("G", 0, 0, 4), _u("B", 1, 3, 1, {"hp": 3, "sleep": 1})], {"tide": "LHLH"}), false)
	s = g.new_state()
	g.end_turn(s)
	if (s["u"][1] as PackedInt32Array)[K.HP] != 3:
		e.append("no stake damage at low->high tide")
	# the enemy does not walk onto visible stakes at low tide
	g = K.new(_mini(["WWWWWWW", "WWWPWWW", "WWWWWWW", ".......", "......."], [_u("G", 0, 0, 4), _u("B", 0, 0, 0), _u("B", 1, 6, 1, {"hp": 3})], {"tide": "LLLL"}), false)
	s = g.new_state()
	for k in 3:
		g.end_turn(s)
		var b: PackedInt32Array = s["u"][2]
		if g.ter[K.idx(b[K.X], b[K.Y])] == 80:
			e.append("the enemy stepped on visible stakes")
	# swamp lure: a chasing horse ends up in the swamp and is stuck
	g = K.new(_mini([".......", ".......", ".SSS...", ".......", "......."], [_u("G", 0, 0, 4), _u("S", 0, 0, 2), _u("C", 1, 6, 2, {"hp": 3})]), false)
	s = g.new_state()
	g.end_turn(s)
	var cv: PackedInt32Array = s["u"][2]
	if cv[K.X] > 4:
		e.append("a chasing horse should come closer (x=%d)" % cv[K.X])
	# guard AI stays put when nobody is in reach
	g = K.new(_mini(OPEN, [_u("G", 0, 0, 4), _u("S", 1, 6, 0, {"ai": 1})]), false)
	s = g.new_state()
	g.end_turn(s)
	var gu: PackedInt32Array = s["u"][1]
	if gu[K.X] != 6 or gu[K.Y] != 0:
		e.append("a guard must stay put")
	# sleepers do nothing and wake on the wake turn
	g = K.new(_mini(OPEN, [_u("G", 0, 0, 2), _u("S", 1, 2, 2, {"sleep": 1})], {"wake": 3}), false)
	s = g.new_state()
	g.end_turn(s)
	if (s["u"][1] as PackedInt32Array)[K.X] != 2 or (s["u"][0] as PackedInt32Array)[K.HP] != 3:
		e.append("a sleeper must not act")
	g.end_turn(s)
	if (s["u"][1] as PackedInt32Array)[K.SLEEP] != 0:
		e.append("sleepers wake on the wake turn")
	return e


func test_deterministic() -> Array:
	var e: Array = []
	for li in K.level_count():
		var lv: Dictionary = K.levels()[li]
		var sigs: Array[String] = []
		for rep in 2:
			var g: RefCounted = K.new(lv, false)
			var s: Dictionary = g.new_state()
			var rng := RandomNumberGenerator.new()
			rng.seed = 12345
			for step in 40:
				if s["over"] != "":
					break
				var ms: Array = g.macros(s, true)
				if ms.is_empty() or rng.randi() % 4 == 0:
					g.end_turn(s)
				else:
					var m: Array = ms[rng.randi() % ms.size()]
					g.do_macro(s, m[0], m[1], m[2], m[3])
			sigs.append(g.signature(s))
		if sigs[0] != sigs[1]:
			e.append("%s: same moves gave different games" % lv["id"])
	return e


# ---- the bot: every battle is winnable -------------------------------------------------------------

func test_plans_win() -> Array:
	var e: Array = []
	for li in K.level_count():
		var lv: Dictionary = K.levels()[li]
		for mode in ["norm", "easy"]:
			var g: RefCounted = K.new(lv, mode == "easy")
			var plan: Array = (lv["plan"] as Dictionary).get(mode, [])
			var s: Dictionary = g.replay(plan)
			if s["over"] != "win":
				e.append("%s/%s: the stored plan does not win (over=%s)" % [lv["id"], mode, str(s["over"])])
			elif int(s["turn"]) > g.limit:
				e.append("%s/%s: plan too slow" % [lv["id"], mode])
			elif g.stars(s) < 2:
				e.append("%s/%s: the stored plan should earn at least 2 stars (got %d)" % [lv["id"], mode, g.stars(s)])
			# the Hint must follow the plan from the start and from the middle
			var s0: Dictionary = g.new_state()
			var h: Array = g.plan_hint(s0, plan)
			if h != plan[0]:
				e.append("%s/%s: hint at the start must be the first plan step" % [lv["id"], mode])
	return e


func test_idle_does_not_win() -> Array:
	var e: Array = []
	for li in K.level_count():
		var lv: Dictionary = K.levels()[li]
		for mode in [false, true]:
			var g: RefCounted = K.new(lv, mode)
			var s: Dictionary = g.new_state()
			var n := 0
			while s["over"] == "" and n < 30:
				g.end_turn(s)
				n += 1
			if s["over"] == "":
				e.append("%s: idle play did not finish" % lv["id"])
			elif s["over"] == "win" and g.stars(s) >= 2:
				e.append("%s (easy=%s): doing nothing wins with %d stars" % [lv["id"], str(mode), g.stars(s)])
	return e


## The search bot finds a win inside the turn limit for every battle on Normal.
func test_bot_solves() -> Array:
	var e: Array = []
	for li in K.level_count():
		var lv: Dictionary = K.levels()[li]
		var g: RefCounted = K.new(lv, false)
		var beam := int(lv.get("beam", 40))
		var r: Dictionary = g.solve(beam, true, false)
		if not r["ok"]:
			e.append("%s: the bot found no win in %d turns (beam %d)" % [lv["id"], g.limit, beam])
			continue
		var s: Dictionary = g.replay(r["plan"])
		if s["over"] != "win" or int(s["turn"]) > g.limit:
			e.append("%s: the bot's plan does not replay to a win" % lv["id"])
		print("      bot %s: won on turn %d/%d with %d star(s), %d nodes" % [lv["id"], int(s["turn"]), g.limit, g.stars(s), int(r["nodes"])])
	return e


## Easy mode too, using a smaller search on the levels where Normal is the hard case.
func test_bot_both_modes_hard_cases() -> Array:
	var e: Array = []
	for li in K.level_count():
		var lv: Dictionary = K.levels()[li]
		var g: RefCounted = K.new(lv, true)
		var r: Dictionary = g.solve(int(lv.get("beam", 40)), true, false)
		if not r["ok"]:
			e.append("%s (easy): the bot found no win in %d turns" % [lv["id"], g.limit])
	return e


## Random players with different AI seeds: every game ends, and none crashes.
func test_random_games() -> Array:
	var e: Array = []
	var total := 0
	var wins := {"easy": 0, "norm": 0}
	for li in K.level_count():
		var lv: Dictionary = K.levels()[li]
		for mode in [false, true]:
			for seed_v in 12:
				var d: Dictionary = lv.duplicate(true)
				d["seed"] = 100 + seed_v * 7 + li
				var g: RefCounted = K.new(d, mode)
				var s: Dictionary = g.new_state()
				var rng := RandomNumberGenerator.new()
				rng.seed = seed_v + 1
				var steps := 0
				while s["over"] == "" and steps < 400:
					steps += 1
					var ms: Array = g.macros(s, false)
					if ms.is_empty() or rng.randi() % 5 == 0:
						g.end_turn(s)
					else:
						var m: Array = ms[rng.randi() % ms.size()]
						g.do_macro(s, m[0], m[1], m[2], m[3])
				total += 1
				if s["over"] == "":
					e.append("%s: a random game did not finish" % lv["id"])
				elif s["over"] == "win":
					wins["easy" if mode else "norm"] += 1
	print("      random games: %d played, wins easy %d / normal %d" % [total, wins["easy"], wins["norm"]])
	return e


## A greedy bot (the Hint fallback) on every battle and seed: ends, and Easy is not harder than Normal overall.
func test_greedy_games() -> Array:
	var e: Array = []
	var wins := {"easy": 0, "norm": 0}
	var first_easy_wins := 0
	for li in K.level_count():
		var lv: Dictionary = K.levels()[li]
		for mode in [false, true]:
			for seed_v in 4:
				var d: Dictionary = lv.duplicate(true)
				d["seed"] = 500 + seed_v * 11 + li
				var g: RefCounted = K.new(d, mode)
				var s: Dictionary = g.new_state()
				var steps := 0
				while s["over"] == "" and steps < 200:
					steps += 1
					var m: Array = g.greedy_hint(s)
					if m.is_empty():
						g.end_turn(s)
					else:
						g.do_macro(s, m[0], m[1], m[2], m[3])
				if s["over"] == "":
					e.append("%s: a greedy game did not finish" % lv["id"])
				elif s["over"] == "win":
					wins["easy" if mode else "norm"] += 1
					if li == 0 and mode:
						first_easy_wins += 1
	print("      greedy games: wins easy %d / normal %d (of %d each)" % [wins["easy"], wins["norm"], K.level_count() * 4])
	if wins["easy"] < wins["norm"]:
		e.append("Easy must not be harder than Normal (%d vs %d greedy wins)" % [wins["easy"], wins["norm"]])
	if first_easy_wins < 2:
		e.append("the first battle on Easy should be easy to win (%d of 4 greedy wins)" % first_easy_wins)
	return e


# ---- screen ---------------------------------------------------------------------------------------

func _open(args: Dictionary, size: Vector2 = Vector2(1280, 720)) -> Control:
	var scr: GDScript = load("res://src/ui/tactics_grid.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	n.size = size
	await process_frame
	await process_frame
	return n


func test_screen_home() -> Array:
	var e: Array = []
	for sz in [Vector2(1280, 720), Vector2(844, 390)]:
		var n: Control = await _open({}, sz)
		var count := _count_buttons(n)
		if count < 9:
			e.append("home has only %d buttons at %s" % [count, str(sz)])
		for b: Button in _buttons(n):
			if b.visible and b.size.y > 0 and b.size.y < 50:
				e.append("button %s is only %d px high" % [b.text, int(b.size.y)])
				break
		n.queue_free()
		await process_frame
	return e


func _buttons(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _count_buttons(n: Node) -> int:
	return _buttons(n).size()


func test_screen_play() -> Array:
	var e: Array = []
	for sz in [Vector2(844, 390), Vector2(1280, 720)]:
		var n: Control = await _open({"level": 0}, sz)
		if n.s.is_empty():
			e.append("battle did not start")
			return e
		var bd: Control = n._board
		if bd == null or bd.size.x < 200 or bd.size.y < 200:
			e.append("board has no room at %s: %s" % [str(sz), str(bd.size if bd else Vector2.ZERO)])
		var cell: float = minf(bd.size.x / 7.0, bd.size.y / 5.0)
		if cell < 40.0:
			e.append("cells are only %d px at %s" % [int(cell), str(sz)])
		n.queue_free()
		await process_frame
	var n: Control = await _open({"level": 0}, Vector2(844, 390))
	var g: RefCounted = n.g
	# tapping: select a unit, a far cell is refused, a legal move moves it
	if n.tap_cell(K.idx(3, 3)) != "none":
		e.append("tapping empty ground with nothing selected must do nothing")
	var mine: int = g.at(n.s, 0, 3)
	if n.tap_cell(K.idx(0, 3)) != "select" or n.sel != mine:
		e.append("tapping a unit must select it")
	var want: int = K.idx(0, 4)
	var mv: String = n.tap_cell(want)
	if mv != "move":
		e.append("moving to a free cell failed: " + mv)
	var u: PackedInt32Array = n.s["u"][mine]
	if u[K.X] != 0 or u[K.Y] != 4:
		e.append("unit not moved")
	if u[K.ACTED] != 1:
		e.append("a unit that moved with nothing to hit must be done")
	# undo restores the turn start
	if not n.undo() or n.undo_left != 2:
		e.append("undo failed")
	if (n.s["u"][mine] as PackedInt32Array)[K.Y] != 3:
		e.append("undo did not restore the unit")
	# play the stored plan through the UI taps
	var plan: Array = K.levels()[0]["plan"]["norm"]
	for m: Array in plan:
		if n.s["over"] != "":
			break
		if int(m[0]) < 0:
			n.end_turn_ui()
			continue
		var uu: PackedInt32Array = n.s["u"][int(m[0])]
		var r: String = n.tap_cell(K.idx(uu[K.X], uu[K.Y]))
		if r != "select":
			e.append("plan: could not select unit %d (%s)" % [int(m[0]), r])
			break
		if int(m[1]) != uu[K.X] or int(m[2]) != uu[K.Y]:
			r = n.tap_cell(K.idx(int(m[1]), int(m[2])))
			if r != "move":
				e.append("plan: move refused (%s)" % r)
				break
		if int(m[3]) >= 0:
			var v: PackedInt32Array = n.s["u"][int(m[3])]
			r = n.tap_cell(K.idx(v[K.X], v[K.Y]))
			if r != "attack":
				e.append("plan: attack refused (%s)" % r)
				break
		elif n.sel >= 0:
			n.tap_cell(K.idx(int(m[1]), int(m[2])))
	await process_frame
	if n.s["over"] != "win":
		e.append("the plan did not win through the screen (over=%s)" % str(n.s["over"]))
	var best: Variant = _save.get_v("tg_stars", {})
	if not (best is Dictionary) or int((best as Dictionary).get("lamson", 0)) < 1:
		e.append("stars were not saved: %s" % str(best))
	if not (_save.get_v("tg_best", {}) is Dictionary) or int((_save.get_v("tg_best", {}) as Dictionary).get("lamson", 0)) < 100:
		e.append("score was not saved")
	if n.last_result.is_empty() or not n.last_result["win"]:
		e.append("result not recorded")
	# hint on a fresh battle
	n.start_level(1, false)
	await process_frame
	var h: Array = n.show_hint()
	if h.is_empty() or n._board.hint.is_empty():
		e.append("hint returned nothing at the start of a battle")
	# losing: nobody moves; kill my general by hand in the state, then finish
	n.start_level(2, false)
	for k in 10:
		if n.s["over"] != "":
			break
		n.end_turn_ui()
	if n.s["over"] == "":
		e.append("passing every turn must end the battle")
	if not n.undo():
		e.append("undo after a lost battle must work")
	n.queue_free()
	await process_frame
	# unlock rule
	var n2: Control = await _open({}, Vector2(844, 390))
	if n2.unlocked(5):
		e.append("later battles must be locked on a new save")
	n2.queue_free()
	await process_frame
	return e
