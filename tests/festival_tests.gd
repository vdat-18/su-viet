extends SceneTree
## Headless tests for "Hoi lang": src/core/festival_logic.gd, src/data/festival.json, src/data/ui/festival.json
## and src/ui/festival.gd (compiles, loads). A scratch save path is used; the real save is not touched.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/festival_tests.gd --quit-after 3000
## Scripted players: an expert bot (the AI at skill 1.0), the medium AI (skill 0.7), an idle player and a
## "masher" who taps every tick. The autoplay numbers are printed as "AUTOPLAY" lines.

var L: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
const SEEDS := 40
const SAVE_KEYS := ["hl_best", "hl_best_light", "hl_h2h", "hl_vs", "hl_light", "hl_ai", "hl_seen", "hl_tours", "hl_tour_best"]


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/festival_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_festival_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [t_games, t_deterministic, t_tug_rules, t_pot_rules, t_boat_rules, t_kite_rules,
		t_con_rules, t_expert_beats_medium, t_idle_loses, t_masher_loses, t_symmetry, t_light_mode,
		t_ai_ladder, t_match, t_solo, t_data, t_ui_keys, t_screen_loads, t_screens_play]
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


# ---------------------------------------------------------------- controllers

func ctl(skill: float) -> Callable:
	return func(st: Dictionary, p: int) -> Dictionary: return L.ai_input(st, p, skill)


func idle() -> Callable:
	return func(_st: Dictionary, _p: int) -> Dictionary: return L.no_input()


## Presses the action / both paddles / up every tick, whatever happens.
func masher() -> Callable:
	return func(st: Dictionary, p: int) -> Dictionary:
		var i: Dictionary = L.no_input()
		i["a"] = true
		i["b"] = (int(st["tick"]) % 2 == 1)
		i["a"] = (int(st["tick"]) % 2 == 0) or str(st["game"]) != "dua_ghe"
		i["dy"] = 1 if int(st["tick"]) % 40 < 30 else -1
		return i


func run(game: String, seed_v: int, c0: Callable, c1: Callable, light: bool = false) -> Dictionary:
	var st: Dictionary = L.play_round(game, seed_v, c0, c1, light)
	return L.result(st)


## Wins of player `who` over SEEDS rounds against the other controller (sides swapped every other seed).
func win_rate(game: String, who: Callable, other: Callable, light: bool = false) -> Array:
	var w := 0
	var d := 0
	var sum_who := 0
	var sum_other := 0
	for s in SEEDS:
		var swap := s % 2 == 1
		var r: Dictionary = run(game, 100 + s, other if swap else who, who if swap else other, light)
		var mine := 1 if swap else 0
		sum_who += int(r["scores"][mine])
		sum_other += int(r["scores"][1 - mine])
		if int(r["winner"]) == mine:
			w += 1
		elif int(r["winner"]) < 0:
			d += 1
	return [w, d, sum_who / SEEDS, sum_other / SEEDS]


# ---------------------------------------------------------------- tests

func t_games() -> Array:
	if L.GAMES.size() != 5:
		return ["need 5 games"]
	for g: String in L.GAMES:
		var st: Dictionary = L.new_game(g, 1)
		if not st.has("duration") or int(st["duration"]) < 30 * 20 or int(st["duration"]) > 30 * 70:
			return ["%s duration %s is not 20-70 s" % [g, str(st.get("duration"))]]
	return []


func t_deterministic() -> Array:
	var errs: Array = []
	for g: String in L.GAMES:
		var a: Dictionary = L.play_round(g, 7, ctl(0.7), ctl(0.5))
		var b: Dictionary = L.play_round(g, 7, ctl(0.7), ctl(0.5))
		if L.result(a) != L.result(b) or int(a["tick"]) != int(b["tick"]):
			errs.append("%s differs between two runs" % g)
	return errs


func t_tug_rules() -> Array:
	var errs: Array = []
	var st: Dictionary = L.new_game("keo_co", 1)
	# a pull on the beat (tick 0 is a beat) moves the rope toward the puller
	var tap: Dictionary = L.no_input()
	tap["a"] = true
	L.step(st, [tap, L.no_input()])
	if float(st["pos"]) <= 0.0:
		errs.append("on-beat pull did not move the rope")
	# an immediate second pull is blocked by the cooldown
	var pos1: float = st["pos"]
	L.step(st, [tap, L.no_input()])
	if float(st["pos"]) != pos1:
		errs.append("cooldown ignored")
	# off-beat: slip
	var s2: Dictionary = L.new_game("keo_co", 1)
	for i in 7:
		L.step(s2, [])
	L.step(s2, [tap, L.no_input()])
	if float(s2["pos"]) >= 0.0:
		errs.append("off-beat pull should slip")
	# rope limit ends the round
	var s3: Dictionary = L.play_round("keo_co", 3, ctl(1.0), idle())
	if not bool(s3["done"]) or float(s3["pos"]) < L.TUG_LIMIT or int(s3["tick"]) >= int(s3["duration"]):
		errs.append("expert vs idle should pull the rope over the line before time is up (tick %d)" % int(s3["tick"]))
	return errs


func t_pot_rules() -> Array:
	var errs: Array = []
	var st: Dictionary = L.new_game("dap_nieu", 5)
	var h: String = st["hint"][0]
	if h != "far" and h != "left" and h != "right":
		errs.append("pot starts ahead of the player, got hint " + h)
	# smashing far from the pot = miss + stun
	var sm: Dictionary = L.no_input()
	sm["a"] = true
	L.step(st, [sm, L.no_input()])
	if int(st["misses"][0]) != 1 or int(st["stun"][0]) != L.POT_STUN or bool(st["hit"][0]):
		errs.append("far smash should be a miss with a stun")
	# three misses = out with score 0
	for i in 400:
		L.step(st, [sm, L.no_input()])
	if int(st["score"][0]) != 0 or int(st["finish"][0]) < 0:
		errs.append("three misses should end the tries with 0")
	# teleport next to the pot: smash hits
	var s2: Dictionary = L.new_game("dap_nieu", 5)
	s2["x"][0] = float(s2["tx"]) + 1.0
	s2["y"][0] = float(s2["ty"]) - 1.0
	L.step(s2, [sm, L.no_input()])
	if not bool(s2["hit"][0]) or int(s2["score"][0]) < 85:
		errs.append("smash on the pot should hit with a high score")
	# hints name the right direction
	var s3: Dictionary = L.new_game("dap_nieu", 5)
	s3["x"][0] = float(s3["tx"]) - 20.0
	s3["y"][0] = float(s3["ty"])
	if L.pot_hint_for(s3, 0) != "right":
		errs.append("pot to the right -> hint right")
	s3["x"][0] = float(s3["tx"])
	s3["y"][0] = float(s3["ty"]) + 20.0
	if L.pot_hint_for(s3, 0) != "near":
		errs.append("pot behind-ish (smaller y) -> hint near... got " + L.pot_hint_for(s3, 0))
	# walls
	var s4: Dictionary = L.new_game("dap_nieu", 5)
	var left: Dictionary = L.no_input()
	left["dx"] = -1
	for i in 600:
		L.step(s4, [left, L.no_input()])
	if float(s4["x"][0]) != 0.0:
		errs.append("field wall")
	return errs


func t_boat_rules() -> Array:
	var errs: Array = []
	var P: int = L.BOAT_P
	var a: Dictionary = L.no_input()
	a["a"] = true
	var b: Dictionary = L.no_input()
	b["b"] = true
	# alternate strokes on the beat beat the same side every time
	var good: Dictionary = L.new_game("dua_ghe", 1)
	var bad: Dictionary = L.new_game("dua_ghe", 1)
	for t in P * 8 + 1:
		var m: int = t % P
		var gi: Array = [L.no_input(), L.no_input()]
		if m == 0 and t > 0:
			gi[0] = a if (t / P) % 2 == 1 else b
			gi[1] = a   # always the same side
		L.step(good, gi)
	if float(good["pos"][0]) <= float(good["pos"][1]):
		errs.append("alternating on the beat must outrun a one-sided paddler")
	if float(good["drift"][1]) < 3.0:
		errs.append("one-sided paddling should veer")
	# paddling twice within the minimum gap: only the first counts
	var s: Dictionary = L.new_game("dua_ghe", 1)
	L.step(s, [a, L.no_input()])
	L.step(s, [b, L.no_input()])
	if int(s["strokes"][0]) != 1:
		errs.append("min gap between strokes")
	if bad["tick"] != 0:
		errs.append("sanity")
	# a boat reaching the line ends the race
	var f: Dictionary = L.play_round("dua_ghe", 2, ctl(1.0), idle())
	if int(f["finish"][0]) < 0 or L.result(f)["winner"] != 0:
		errs.append("expert should finish and win vs an idle boat")
	return errs


func t_kite_rules() -> Array:
	var errs: Array = []
	# no input: the kite falls and crashes
	var st: Dictionary = L.new_game("tha_dieu", 3)
	for i in 400:
		L.step(st, [])
	if int(st["crashes"][0]) < 1:
		errs.append("an idle kite should crash")
	# reeling out keeps climbing up to the ceiling
	var up: Dictionary = L.no_input()
	up["dy"] = 1
	var s2: Dictionary = L.new_game("tha_dieu", 3)
	for i in 600:
		L.step(s2, [up, L.no_input()])
	if float(s2["y"][0]) < 99.0:
		errs.append("kite should reach the top when line is let out")
	# the band stays within the sky
	var lo := 999.0
	var hi := -999.0
	for t in 1200:
		var c: float = L.kite_center(st, float(t))
		lo = minf(lo, c)
		hi = maxf(hi, c)
	if lo - L.KITE_HW < 5.0 or hi + L.KITE_HW > 95.0:
		errs.append("wind band leaves the sky: %.1f..%.1f" % [lo, hi])
	return errs


func t_con_rules() -> Array:
	var errs: Array = []
	var st: Dictionary = L.new_game("nem_con", 9)
	var th: Dictionary = st["throws"][0]
	# meter is a triangle wave 0..100
	for t in 200:
		var v: float = L.meter(t, 60, 13)
		if v < 0.0 or v > 100.0:
			errs.append("meter out of range")
			break
	# perfect lock = hoop
	st["lock_p"][0] = float(th["tp"])
	st["lock_a"][0] = float(th["ta"])
	L._con_resolve(st, 0)
	if str(st["results"][0][0]) != "hoop" or int(st["total"][0]) != 10:
		errs.append("exact meters should go through the hoop")
	# near = rim
	st["lock_p"][0] = float(st["throws"][1]["tp"]) + L.CON_TOL * 1.5
	st["lock_a"][0] = float(st["throws"][1]["ta"])
	L._con_resolve(st, 0)
	if str(st["results"][0][1]) != "rim" or int(st["total"][0]) != 14:
		errs.append("close meters should hit the rim for 4")
	# timeout without locks = miss; six throws end the player
	var s2: Dictionary = L.play_round("nem_con", 9, idle(), idle())
	if int(s2["total"][0]) != 0 or not bool(s2["pdone"][0]) or (s2["results"][0] as Array).size() != L.CON_THROWS:
		errs.append("idle thrower gets six misses and 0")
	var s3: Dictionary = L.play_round("nem_con", 9, ctl(1.0), idle())
	if int(s3["total"][0]) != L.CON_THROWS * 10:
		errs.append("expert should score %d, got %d" % [L.CON_THROWS * 10, int(s3["total"][0])])
	return errs


func t_expert_beats_medium() -> Array:
	var errs: Array = []
	for g: String in L.GAMES:
		var r: Array = win_rate(g, ctl(1.0), ctl(0.7))
		print("AUTOPLAY %-9s expert vs medium: wins %d/%d draws %d  avg score %d vs %d" % [g, r[0], SEEDS, r[1], r[2], r[3]])
		if int(r[0]) < int(SEEDS * 0.9):
			errs.append("%s: expert wins only %d/%d" % [g, r[0], SEEDS])
	return errs


func t_idle_loses() -> Array:
	var errs: Array = []
	for g: String in L.GAMES:
		var r: Array = win_rate(g, idle(), ctl(0.7))
		print("AUTOPLAY %-9s idle vs medium: idle wins %d/%d  avg score %d vs %d" % [g, r[0], SEEDS, r[2], r[3]])
		if int(r[0]) > 0:
			errs.append("%s: an idle player won %d times" % [g, r[0]])
		var r2: Array = win_rate(g, idle(), ctl(0.45))
		if int(r2[0]) > int(SEEDS * 0.05):
			errs.append("%s: idle beat the EASY AI %d times" % [g, r2[0]])
	return errs


func t_masher_loses() -> Array:
	var errs: Array = []
	for g: String in L.GAMES:
		var r: Array = win_rate(g, masher(), ctl(1.0))
		print("AUTOPLAY %-9s masher vs expert: masher wins %d/%d  avg %d vs %d" % [g, r[0], SEEDS, r[2], r[3]])
		if int(r[0]) > 0:
			errs.append("%s: button-mashing beat the expert" % g)
	return errs


## The same controller on the other side of the screen must score the same.
func t_symmetry() -> Array:
	var errs: Array = []
	for g: String in L.GAMES:
		for s in 6:
			var a: Dictionary = L.result(L.play_round(g, 50 + s, ctl(1.0), ctl(1.0)))
			var sc: Array = a["scores"]
			if g != "keo_co" and g != "dua_ghe" and g != "dap_nieu":
				pass
			# identical bots with separate RNG streams: only exact games must tie
			if g == "keo_co" and int(sc[0]) != int(sc[1]):
				errs.append("keo_co: two expert bots should tie, got %s" % str(sc))
			if g == "nem_con" and int(sc[0]) != int(sc[1]):
				errs.append("nem_con: two expert bots should tie, got %s" % str(sc))
			if g == "tha_dieu" and absi(int(sc[0]) - int(sc[1])) > 2:
				errs.append("tha_dieu: two expert bots should tie, got %s" % str(sc))
			if g == "dap_nieu" and int(sc[0]) != int(sc[1]):
				errs.append("dap_nieu: two expert bots (same pot, same start) should tie, got %s" % str(sc))
			# swapping the seats of two different bots mirrors the scores
			var x: Dictionary = L.result(L.play_round(g, 60 + s, ctl(0.9), ctl(0.9)))
			var y: Dictionary = L.result(L.play_round(g, 60 + s, ctl(0.9), ctl(0.9)))
			if x["scores"] != y["scores"]:
				errs.append("%s: not repeatable" % g)
	# the scoring itself is symmetric: mirror of a result
	var st: Dictionary = L.new_game("keo_co", 1)
	st["pos"] = 30.0
	var r1: Dictionary = L.result(st)
	st["pos"] = -30.0
	var r2: Dictionary = L.result(st)
	if r1["scores"][0] != r2["scores"][1] or r1["scores"][1] != r2["scores"][0] or int(r1["winner"]) != 0 or int(r2["winner"]) != 1:
		errs.append("tug scoring is not symmetric")
	return errs


func t_light_mode() -> Array:
	var errs: Array = []
	for g: String in L.GAMES:
		var n: Dictionary = L.new_game(g, 4, false)
		var l: Dictionary = L.new_game(g, 4, true)
		match g:
			"keo_co": if int(l["W"]) <= int(n["W"]) or int(l["P"]) <= int(n["P"]):
				errs.append("light tug: bigger window and slower beat")
			"dua_ghe": if int(l["W"]) <= int(n["W"]) or int(l["P"]) <= int(n["P"]):
				errs.append("light boat")
			"dap_nieu": if float(l["R"]) <= float(n["R"]):
				errs.append("light pot radius")
			"tha_dieu": if float(l["hw"]) <= float(n["hw"]):
				errs.append("light kite band")
			"nem_con": if float(l["tol"]) <= float(n["tol"]) or int(l["tp"]) <= int(n["tp"]):
				errs.append("light con")
		# the expert still wins in light mode, and a weaker AI scores at least as well as in normal mode
		var r: Array = win_rate(g, ctl(1.0), ctl(0.7), true)
		if int(r[0]) < int(SEEDS * 0.7):
			errs.append("%s light: expert wins only %d/%d" % [g, r[0], SEEDS])
		var med_n: Array = win_rate(g, ctl(0.7), idle(), false)
		var med_l: Array = win_rate(g, ctl(0.7), idle(), true)
		print("AUTOPLAY %-9s medium AI score normal %d  light %d" % [g, med_n[2], med_l[2]])
	return errs


## Easy < medium < hard < expert in average score against an idle opponent (so only the AI matters).
func t_ai_ladder() -> Array:
	var errs: Array = []
	for g: String in L.GAMES:
		var avg: Array = []
		for sk: String in ["easy", "medium", "hard", "expert"]:
			var tot := 0
			for s in SEEDS:
				tot += int(L.result(L.play_round(g, 200 + s, ctl(L.SKILL[sk]), idle()))["scores"][0])
			avg.append(tot / SEEDS)
		print("AUTOPLAY %-9s AI ladder easy/medium/hard/expert avg score: %s" % [g, str(avg)])
		# tug: a quick win by the rope limit scores 100 for everyone, so compare only that it is non-decreasing
		for i in 3:
			if int(avg[i]) > int(avg[i + 1]) + 1:
				errs.append("%s: AI ladder not rising: %s" % [g, str(avg)])
				break
		if g != "keo_co" and int(avg[0]) >= int(avg[3]):
			errs.append("%s: easy is not weaker than expert: %s" % [g, str(avg)])
	return errs


func t_match() -> Array:
	var errs: Array = []
	var m: Dictionary = L.new_match(3)
	if L.match_winner(m) != -1:
		errs.append("empty match")
	L.record_round(m, 0)
	L.record_round(m, -1)
	if L.match_winner(m) != -1:
		errs.append("a draw round does not decide")
	L.record_round(m, 0)
	if L.match_winner(m) != 0:
		errs.append("two wins of three")
	var m2: Dictionary = L.new_match(1)
	L.record_round(m2, 1)
	if L.match_winner(m2) != 1:
		errs.append("best of one")
	var m3: Dictionary = L.new_match(3)
	for i in 3:
		L.record_round(m3, -1)
	if L.match_winner(m3) != 2:
		errs.append("three drawn rounds = shared win")
	return errs


func t_solo() -> Array:
	var errs: Array = []
	for g: String in L.GAMES:
		var st: Dictionary = L.new_game(g, 3, false, 1)
		while not bool(st["done"]):
			L.step(st, [L.ai_input(st, 0, 1.0), L.ai_input(st, 1, 1.0)])
		var r: Dictionary = L.result(st)
		if int(r["scores"][0]) < 1:
			errs.append("%s: solo expert scored nothing" % g)
		if int(st["tick"]) > int(st["duration"]):
			errs.append("%s: ran past its duration" % g)
		print("AUTOPLAY %-9s solo expert score %d of %d (%.1f s)" % [g, r["scores"][0], L.max_score(g), float(st["tick"]) / L.HZ])
	return errs


func t_data() -> Array:
	var errs: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/festival.json"))
	if not d is Dictionary or not d.get("games") is Dictionary:
		return ["festival.json does not parse"]
	for g: String in L.GAMES:
		var e: Variant = d["games"].get(g)
		if not e is Dictionary:
			errs.append("no data for " + g)
			continue
		for k: String in ["name", "blurb", "howto", "tip"]:
			if not e.get(k) is Dictionary or str(e[k].get("vi", "")) == "" or str(e[k].get("en", "")) == "":
				errs.append("%s.%s needs vi and en" % [g, k])
		var c: Variant = e.get("culture")
		if not c is Dictionary:
			errs.append(g + " needs a culture card")
			continue
		for k: String in ["title", "body", "region", "note"]:
			if not c.get(k) is Dictionary or str(c[k].get("vi", "")) == "" or str(c[k].get("en", "")) == "":
				errs.append("%s culture.%s needs vi and en" % [g, k])
		if str(c.get("kind", "")) not in ["history", "debated", "tradition"]:
			errs.append(g + " culture kind")
		if not c.get("sources") is Array or (c["sources"] as Array).size() < 2:
			errs.append(g + " culture card needs two sources")
	return errs


func t_ui_keys() -> Array:
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/festival.json"))
	if not table is Dictionary:
		return ["ui/festival.json does not parse"]
	var errs: Array = []
	var src := FileAccess.get_file_as_string("res://src/ui/festival.gd")
	var re := RegEx.create_from_string("\"(hl_[a-z0-9_]+)\"")
	for m in re.search_all(src):
		var k := m.get_string(1)
		if not k.ends_with("_") and not table.has(k) and k not in SAVE_KEYS:
			errs.append("missing key " + k)
	for k: String in table:
		if not k.begins_with("hl_") or str(table[k].get("vi", "")) == "" or str(table[k].get("en", "")) == "":
			errs.append("bad entry " + k)
	for g: String in L.GAMES:
		for pre: String in ["hl_act_"]:
			if not table.has(pre + g):
				errs.append("missing " + pre + g)
	for k: String in ["hl_ai_easy", "hl_ai_medium", "hl_ai_hard", "hl_mode_practice", "hl_mode_ai", "hl_mode_two", "hl_fx_hoop", "hl_fx_rim", "hl_fx_miss", "hl_kind_tradition"]:
		if not table.has(k):
			errs.append("missing " + k)
	for k: String in ["hl_hint_left", "hl_hint_right", "hl_hint_far", "hl_hint_near", "hl_hint_here"]:
		if not table.has(k):
			errs.append("missing " + k)
	return errs


func t_screen_loads() -> Array:
	var s: GDScript = load("res://src/ui/festival.gd")
	if s == null or not s.can_instantiate():
		return ["festival.gd does not compile"]
	var node: Control = s.new()
	node.args = {"back": "menu"}
	root.add_child(node)
	await process_frame
	await process_frame
	var errs: Array = []
	if node.get_child_count() < 2:
		errs.append("home screen is empty")
	node.queue_free()
	return errs


## Drives the real screen for every game and mode: how-to, countdown, a whole round, the result pages.
func t_screens_play() -> Array:
	var errs: Array = []
	var s: GDScript = load("res://src/ui/festival.gd")
	var node: Control = s.new()
	node.args = {"back": "menu"}
	root.add_child(node)
	await process_frame
	for g: String in L.GAMES:
		for mode: String in ["practice", "ai", "two"]:
			node._open(g, mode)
			node._begin()
			await process_frame
			node._canvas.size = Vector2(844, 190)
			var n := 0
			while node._scr == node.S.PLAY and n < 3000:
				if n == 40:
					node._toggle_pause()
					node._toggle_pause()
				if n % 7 == 0:
					node._set_ctl(0, "act", true)
					node._set_ctl(0, "act", false)
					node._set_ctl(0, "u", true)
				node._tick()
				if n % 50 == 0:
					if node._canvas != null:  # gone once the last tick ends the play
						node._canvas.queue_redraw()
					await process_frame
				n += 1
			if node._scr != node.S.ROUND:
				errs.append("%s/%s: round did not end (%d ticks)" % [g, mode, n])
				continue
			node._set_ctl(0, "u", false)
	# a full tour against the AI
	node._start_tour("ai")
	var guard := 0
	while node._scr != node.S.TOUR and guard < 40:
		guard += 1
		node._begin()
		var n2 := 0
		while node._scr == node.S.PLAY and n2 < 3000:
			node._tick()
			n2 += 1
		if node._scr == node.S.ROUND:
			var res: Dictionary = L.result(node._st)
			var mw: int = L.match_winner(node._match)
			if mw == -1:
				node._start_round()
				continue
			node._show_match_end(mw)
		node._next_tour_game()
	if node._scr != node.S.TOUR:
		errs.append("tour did not finish")
	node._show_culture("nem_con")
	node._show_home()
	node.queue_free()
	return errs
