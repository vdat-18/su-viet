extends SceneTree
## Headless tests for "Hanh quan" (src/core/march_run_logic.gd, src/data/march_run.json, src/ui/march_run.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/march_run_tests.gd --quit-after 3000
## Plays 1000 bot runs per setup (random and smart bots, easy and normal, all routes): every run must end, the
## random bot must win 10-60% on normal, the smart bot must clearly beat the random one and the hardest setup
## must still be winnable. The real save is never touched (a scratch save path is used for the screen test).

const RUNS := 1000
var K: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node


class FakeSave extends RefCounted:
	var d := {}
	func get_v(k: String, fallback: Variant = null) -> Variant:
		return d.get(k, fallback)
	func set_v(k: String, v: Variant) -> void:
		d[k] = v


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/march_run_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_march_run_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		t_data, t_ui_keys, t_deterministic, t_invalid_act, t_map_shape, t_relic_effects, t_options_ok,
		t_always_ends, t_balance, t_record, t_screen_start, t_screen_play_small, t_screen_play_wide,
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


func _has_bi(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")) != "" and str(d.get("en", "")) != ""


func t_data() -> Array:
	var e: Array = []
	var d: Dictionary = K.data()
	if not bool(d.get("check", false)):
		e.append("data must stay flagged check:true until a teacher signs it off")
	if not _has_bi(d.get("note")):
		e.append("note needs vi and en")
	if K.routes().size() < 3:
		e.append("need at least 3 routes")
	for r: Dictionary in K.routes():
		for k in ["name", "years", "blurb", "foe", "boss", "history"]:
			if not _has_bi(r.get(k)):
				e.append("route %s: %s lacks vi/en" % [r.get("id"), k])
		var nodes: Array = r.get("nodes", [])
		if nodes.size() != K.LAYERS:
			e.append("route %s has %d nodes, want %d" % [r.get("id"), nodes.size(), K.LAYERS])
		for n in nodes:
			if not _has_bi(n):
				e.append("route %s: a node lacks vi/en" % r.get("id"))
	if K.routes()[0].get("need_wins", 1) != 0:
		e.append("the first route must be open from the start")
	var n_rel: int = K.relics().size()
	if n_rel < 10 or n_rel > 14:
		e.append("%d relics, want 10-14" % n_rel)
	for r: Dictionary in K.relics():
		for k in ["name", "desc", "fact"]:
			if not _has_bi(r.get(k)):
				e.append("relic %s: %s lacks vi/en" % [r.get("id"), k])
		if int(r.get("cost", 0)) < 2:
			e.append("relic %s cost" % r.get("id"))
	if K.events().size() < 10:
		e.append("need at least 10 events")
	var ids := {}
	for ev: Dictionary in K.events():
		if ids.has(ev["id"]):
			e.append("duplicate event " + str(ev["id"]))
		ids[ev["id"]] = true
		if not _has_bi(ev.get("title")) or not _has_bi(ev.get("text")):
			e.append("event %s lacks vi/en" % ev["id"])
		var opts: Array = ev.get("options", [])
		if opts.size() < 2:
			e.append("event %s needs 2+ options" % ev["id"])
		for o: Dictionary in opts:
			if not _has_bi(o):
				e.append("event %s: option lacks vi/en" % ev["id"])
			var fxs: Array = []
			if o.has("risk"):
				var p := int(o["risk"].get("p", -1))
				if p < 1 or p > 99:
					e.append("event %s: bad risk p" % ev["id"])
				fxs = [o["risk"].get("ok", {}), o["risk"].get("bad", {})]
			else:
				fxs = [o.get("fx", {})]
			for fx: Dictionary in fxs:
				for k: String in fx:
					if not ["food", "morale", "troops", "edge", "relic"].has(k):
						e.append("event %s: unknown fx key %s" % [ev["id"], k])
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var src := FileAccess.get_file_as_string("res://src/ui/march_run.gd")
	var rx := RegEx.new()
	rx.compile("Loc\\.t\\(\"([a-z0-9_]+)\"\\)")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if _loc.t(key) == key:
			e.append("missing UI string " + key)
	var need: Array = ["mr_menu_title", "mr_menu_desc", "mr_note"]
	for b: String in K.BADGES:
		need.append("mr_badge_" + b)
		need.append("mr_badge_%s_d" % b)
	for i in 3:
		need.append_array(["mr_stance_%d" % i, "mr_tac_%d" % i])
	for k: String in ["food", "morale", "troops"]:
		need.append("mr_fx_" + k)
	for k: String in ["battle", "event", "rest", "market", "boss"]:
		need.append("mr_kind_" + k)
		need.append("mr_node_" + k)
	for k: String in ["high", "mid", "low"]:
		need.append("mr_chance_" + k)
	for k in need:
		if _loc.t(k) == k:
			e.append("missing UI string " + str(k))
	return e


func t_deterministic() -> Array:
	var e: Array = []
	var a: Dictionary = K.play_bot(42, "lamson", false, true)
	var b: Dictionary = K.play_bot(42, "lamson", false, true)
	if K.score(a) != K.score(b) or a["steps"] != b["steps"] or a["relics"] != b["relics"]:
		e.append("same seed gave different runs")
	var kinds := {}
	for s in 30:
		var st: Dictionary = K.new_run(s)
		var sig := ""
		for layer: Array in st["map"]:
			for n: Dictionary in layer:
				sig += str(n["kind"])[0] + str(n["stance"])
		kinds[sig] = true
	if kinds.size() < 20:
		e.append("seeds give too-similar maps (%d distinct of 30)" % kinds.size())
	return e


func t_invalid_act() -> Array:
	var e: Array = []
	var st: Dictionary = K.new_run(1)
	var snap := str(st)
	if K.act(st, -1) or K.act(st, 99) or str(st) != snap:
		e.append("out-of-range option changed the state")
	var done: Dictionary = K.play_bot(3, "lamson", true, true)
	if K.act(done, 0):
		e.append("act after the end must be refused")
	return e


func t_map_shape() -> Array:
	var e: Array = []
	for s in 200:
		var st: Dictionary = K.new_run(s)
		var m: Array = st["map"]
		if m.size() != K.LAYERS:
			e.append("map has %d layers" % m.size())
			break
		if m[K.LAYERS - 1].size() != 1 or m[K.LAYERS - 1][0]["kind"] != "boss":
			e.append("last layer must be a single boss")
		for l in K.LAYERS - 1:
			if m[l].size() != 2:
				e.append("layer %d must offer 2 roads" % l)
			for n: Dictionary in m[l]:
				if n["kind"] == "boss":
					e.append("boss before the end")
		var k8: Array = [m[8][0]["kind"], m[8][1]["kind"]]
		if not (k8.has("rest") and k8.has("market")):
			e.append("layer 8 must offer a rest stop and a market")
		if e.size() > 3:
			break
	return e


func _battle_state(relics: Array, stance: int) -> Dictionary:
	var st: Dictionary = K.new_run(5, "lamson", false)
	st["relics"] = relics
	st["troops"] = 80    # a middling army, so no chance is pinned at 0% or 100%
	st["morale"] = 50
	st["layer"] = 4
	st["phase"] = "battle"
	st["cur"] = {"kind": "battle", "stance": stance, "adj": 0, "event": ""}
	return st


func t_relic_effects() -> Array:
	var e: Array = []
	var base: Dictionary = _battle_state([], 0)
	var p0: float = K.win_chance(base, 0)
	if not (K.win_chance(base, 0) > K.win_chance(base, 1) and K.win_chance(base, 0) > K.win_chance(base, 2)):
		e.append("the tactic that counters the stance must have the best chance")
	for pair: Array in [["flag", 0], ["coc", 0], ["binhthu", 0], ["nothan", 2]]:
		var st: Dictionary = _battle_state([pair[0]], int(pair[1]))
		if K.win_chance(st, int(pair[1])) <= K.win_chance(_battle_state([], int(pair[1])), int(pair[1])):
			e.append("relic %s does not raise the win chance" % pair[0])
	var boss: Dictionary = _battle_state(["voi"], 0)
	boss["cur"]["kind"] = "boss"
	var boss0: Dictionary = _battle_state([], 0)
	boss0["cur"]["kind"] = "boss"
	if K.win_chance(boss, 0) <= K.win_chance(boss0, 0):
		e.append("war elephant must help in the boss battle")
	# one-shot effects
	var st2: Dictionary = K.new_run(9)
	var m0 := int(st2["morale"])
	K.grant_relic(st2, "hich", {})
	if int(st2["morale"]) != m0 + 12:
		e.append("hich should give +12 morale")
	var f0 := int(st2["food"])
	K.grant_relic(st2, "banh", {})
	if int(st2["food"]) != f0 + 4:
		e.append("banh should give +4 food")
	if K.grant_relic(st2, "banh", {}):
		e.append("the same relic must not be granted twice")
	var st3: Dictionary = K.new_run(9)
	var pr: int = K.price(st3, "flag")
	st3["relics"] = ["thedong"]
	if K.price(st3, "flag") != pr - 1:
		e.append("thedong should make treasures 1 food cheaper")
	# boat softens event losses
	var st4: Dictionary = K.new_run(9)
	st4["relics"] = ["boat"]
	var t0 := int(st4["troops"])
	K._apply(st4, {"troops": -10}, true)
	if int(st4["troops"]) != t0 - 6:
		e.append("boat should cut an event loss by 4")
	# rest bonuses
	var st5: Dictionary = K.new_run(9)
	st5["phase"] = "rest"
	st5["troops"] = 50
	st5["relics"] = ["thuocnam"]
	K.act(st5, 0)
	if int(st5["troops"]) != 64:
		e.append("rest with herbal medicine should give +14 troops, got %d" % (int(st5["troops"]) - 50))
	if p0 <= 0.0 or p0 >= 1.0:
		e.append("win chance should be strictly between 0 and 1 at the start")
	return e


func t_options_ok() -> Array:
	var e: Array = []
	for s in 60:
		var st: Dictionary = K.new_run(s, "baidang", s % 2 == 0)
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var guard := 0
		while not bool(st["finished"]) and guard < 200:
			var o: Array = K.options(st)
			if o.is_empty():
				e.append("no options in phase " + str(st["phase"]))
				break
			if str(st["phase"]) == "market":
				var last: Dictionary = o[o.size() - 1]
				if str(last["type"]) != "leave":
					e.append("market must always offer leaving")
			K.act(st, rng.randi_range(0, o.size() - 1))
			guard += 1
		if e.size() > 3:
			break
	return e


func _stats(route: String, easy: bool, smart: bool) -> Dictionary:
	var wins := 0
	var longest := 0
	var bad := 0
	var ends := {}
	for s in RUNS:
		var st: Dictionary = K.play_bot(s * 31 + 7, route, easy, smart)
		if not bool(st["finished"]):
			bad += 1
			continue
		if bool(st["won"]):
			wins += 1
		longest = maxi(longest, int(st["steps"]))
		ends[st["end"]] = int(ends.get(st["end"], 0)) + 1
		if int(st["food"]) < 0 or int(st["food"]) > K.FOOD_MAX or int(st["morale"]) < 0 or int(st["morale"]) > K.MORALE_MAX \
				or int(st["troops"]) < 0 or int(st["troops"]) > K.TROOPS_MAX:
			bad += 1
	return {"win": wins / float(RUNS), "longest": longest, "bad": bad, "ends": ends}


func t_always_ends() -> Array:
	var e: Array = []
	for r: Dictionary in K.routes():
		for easy in [true, false]:
			for smart in [false, true]:
				var s := _stats(str(r["id"]), easy, smart)
				if int(s["bad"]) > 0:
					e.append("%s easy=%s smart=%s: %d runs hung or went out of range" % [r["id"], easy, smart, s["bad"]])
				if int(s["longest"]) > 60:
					e.append("%s: a run took %d steps" % [r["id"], s["longest"]])
	return e


func t_balance() -> Array:
	var e: Array = []
	for r: Dictionary in K.routes():
		var id := str(r["id"])
		var rn := _stats(id, false, false)
		var sn := _stats(id, false, true)
		var re := _stats(id, true, false)
		var se := _stats(id, true, true)
		print("      %s: normal random %.1f%% smart %.1f%% | easy random %.1f%% smart %.1f%%" % [id, rn["win"] * 100, sn["win"] * 100, re["win"] * 100, se["win"] * 100])
		if rn["win"] < 0.10 or rn["win"] > 0.60:
			e.append("%s: random bot on normal wins %.1f%%, want 10-60%%" % [id, rn["win"] * 100])
		if sn["win"] < rn["win"] + 0.25:
			e.append("%s: smart bot (%.1f%%) must clearly beat random (%.1f%%)" % [id, sn["win"] * 100, rn["win"] * 100])
		if sn["win"] < 0.5 or sn["win"] > 0.97:
			e.append("%s: smart bot on normal wins %.1f%%, the hardest setting must be winnable but not trivial" % [id, sn["win"] * 100])
		if re["win"] <= rn["win"] + 0.2 or re["win"] > 0.95:
			e.append("%s: easy mode should be clearly easier for a random bot (%.1f%% vs %.1f%%)" % [id, re["win"] * 100, rn["win"] * 100])
		if se["win"] < sn["win"]:
			e.append("%s: easy mode is harder for the smart bot than normal" % id)
	return e


func t_record() -> Array:
	var e: Array = []
	var sv := FakeSave.new()
	# a lost run still earns xp and the first badge, and does not unlock a route
	var lost: Dictionary = {}
	for s in 200:
		var st: Dictionary = K.play_bot(s, "lamson", false, false)
		if not bool(st["won"]):
			lost = st
			break
	if lost.is_empty():
		e.append("no lost run found to test")
		return e
	var r1: Dictionary = K.record(sv, lost)
	if int(r1["xp"]) <= 0 or int(sv.get_v("march_xp", 0)) <= 0:
		e.append("a lost run must still give experience")
	if not (r1["badges"] as Array).has("first_run") or (r1["badges"] as Array).has("first_win"):
		e.append("badges after a loss: " + str(r1["badges"]))
	if int(r1["stars"]) != 0 or K.unlocked_routes(sv).size() != 1:
		e.append("a loss gives 0 stars and no new route")
	if int(sv.get_v("march_best", 0)) != int(r1["score"]) or not bool(r1["new_best"]):
		e.append("best score not stored")
	var won: Dictionary = {}
	for s in 200:
		var st: Dictionary = K.play_bot(s, "lamson", false, true)
		if bool(st["won"]):
			won = st
			break
	var r2: Dictionary = K.record(sv, won)
	if not (r2["badges"] as Array).has("first_win") or not (r2["badges"] as Array).has("normal_win"):
		e.append("badges after a win: " + str(r2["badges"]))
	if not (r2["routes"] as Array).has("baidang") or not K.unlocked_routes(sv).has("baidang"):
		e.append("the first win must open the second route")
	if int(sv.get_v("march_runs", 0)) != 2 or int(sv.get_v("march_wins", 0)) != 1:
		e.append("run and win counters")
	if int(r2["stars"]) < 1 or int(r2["stars"]) > 3:
		e.append("stars out of range")
	var r3: Dictionary = K.record(sv, won)
	if not (r3["badges"] as Array).is_empty() and (r3["badges"] as Array).has("first_win"):
		e.append("a badge must not be awarded twice")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/march_run.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func _buttons(n: Node, out: Array = []) -> Array:
	for c in n.get_children():
		if c is Button:
			out.append(c)
		_buttons(c, out)
	return out


func t_screen_start() -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	var n: Control = await _open({})
	if not n._body or n._body.get_child_count() == 0:
		e.append("start screen is empty")
	var enabled := 0
	var locked := 0
	for b: Button in _buttons(n):
		if b.disabled:
			locked += 1
		else:
			enabled += 1
	if locked != 2:
		e.append("at the start 2 routes must be locked, got %d" % locked)
	if enabled < 4:
		e.append("start screen lacks buttons (%d)" % enabled)
	n._toggle_easy()
	await process_frame
	if bool(n.easy):
		e.append("toggle did not switch the mode")
	n.queue_free()
	await process_frame
	return e


func _play_screen(size: Vector2i, route: String) -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	root.size = size
	await process_frame
	var n: Control = await _open({"start": true, "route": route, "easy": true, "seed": 11})
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var guard := 0
	var paused_once := false
	var small := 0
	while str(n.st["phase"]) != "end" and guard < 150:
		guard += 1
		var rep: Dictionary = n.st["report"]
		if not rep.is_empty() and str(rep["kind"]) != "buy":
			n._continue()
		else:
			for b: Button in _buttons(n._body):
				if b.custom_minimum_size.y < 56.0:
					small += 1
			if not paused_once and guard == 3:
				paused_once = true
				n.show_pause()
				await process_frame
				if _buttons(n._body).size() < 3:
					e.append("pause screen needs resume / restart / quit")
				n.show_run()
			var smart_i: int = K.bot_choice(n.st, true, rng)
			n._act(smart_i)
		await process_frame
	if str(n.st["phase"]) != "end":
		e.append("run did not end through the UI")
		return e
	n._continue()   # the last report leads to the result screen
	await process_frame
	if int(_save.get_v("march_runs", 0)) != 1:
		e.append("the run was not recorded in the save")
	if int(_save.get_v("march_best", 0)) <= 0:
		e.append("best score not saved")
	if small > 0:
		e.append("%d buttons are shorter than 56 px" % small)
	var texts := ""
	for b: Button in _buttons(n._body):
		texts += b.text + "|"
	if not texts.contains(_loc.t("mr_restart")) or not texts.contains(_loc.t("mr_quit")):
		e.append("result screen must show Play again and Quit")
	# play again from the result
	n.restart()
	await process_frame
	if str(n.st["phase"]) != "map" or int(n.st["layer"]) != 0:
		e.append("restart did not start a new run")
	n.queue_free()
	await process_frame
	return e


func t_screen_play_small() -> Array:
	return await _play_screen(Vector2i(844, 390), "lamson")


func t_screen_play_wide() -> Array:
	var e: Array = await _play_screen(Vector2i(1280, 720), "quangtrung")
	# also draw the English text once, to catch a missing translation at layout time
	var lang: String = str(_loc.lang)
	_loc.lang = "en"
	var n: Control = await _open({"start": true, "seed": 3})
	await process_frame
	n.queue_free()
	await process_frame
	_loc.lang = lang
	return e
