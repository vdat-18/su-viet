extends SceneTree
## Headless tests for "Goi banh chung" (src/core/banh_chung_logic.gd, src/data/banh_chung.json, src/ui/banh_chung.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/banh_chung_tests.gd --quit-after 6000
## The real save is never touched (a scratch save path is used).

var BC: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	BC = load("res://src/core/banh_chung_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_banhchung_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_flow_rules, test_meter, test_wrap, test_fire, test_perfect_wins, test_sloppy_easy_wins,
		test_random_and_idle_end, test_determinism, test_score, test_many_orders, test_ui_keys,
		test_screen_home, test_screen_play, test_screen_many, test_screen_result,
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


# ---- helpers ------------------------------------------------------------------------------------------

## Drive the logic to the start of `stage_name` with perfect play.
func _to_stage(s: Dictionary, stage_name: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var guard := 0
	while str(s["stage"]) != stage_name and not bool(s["finished"]) and guard < 5000:
		BC.bot_act(s, rng, "perfect")
		BC.step(s)
		guard += 1


func test_data() -> Array:
	var e: Array = []
	if BC.level_count() != 4:
		e.append("need 4 levels, have %d" % BC.level_count())
	var ok_n := 0
	for it: Dictionary in BC.items():
		if bool(it["ok"]):
			ok_n += 1
		if str(it["name"].get("vi", "")) == "" or str(it["name"].get("en", "")) == "":
			e.append("item %s lacks a name" % it["id"])
	if ok_n != BC.NEED:
		e.append("need %d right things, have %d" % [BC.NEED, ok_n])
	if BC.items().size() - ok_n < 7:
		e.append("need at least 7 wrong things")
	for id in ["nep", "dau", "thit"]:
		if not BC.item_name(id).has("vi"):
			e.append("no name for " + id)
	if BC.customers().size() != 3:
		e.append("need 3 customers")
	var all_text := ""
	var many_n := 0
	for i in BC.level_count():
		var lv: Dictionary = BC.levels()[i]
		for k in ["id", "mode", "mhw", "mspeed", "whw", "D", "decay", "gusts", "lo", "hi", "wrong", "name", "facts"]:
			if not lv.has(k):
				e.append("level %d lacks %s" % [i, k])
		if str(lv["name"].get("vi", "")) == "" or str(lv["name"].get("en", "")) == "":
			e.append("level %d name" % i)
		if str(lv["mode"]) == "many":
			many_n += 1
			for oid: String in lv["orders"]:
				if BC.customer(oid).is_empty():
					e.append("unknown customer " + oid)
			if int(lv["limit"]) <= 0:
				e.append("many level needs a limit")
		var f: Array = lv["facts"]
		if f.size() != 2:
			e.append("level %d needs 2 facts" % i)
		for x: Dictionary in f:
			if str(x.get("vi", "")) == "" or str(x.get("en", "")) == "":
				e.append("level %d fact lacks a language" % i)
			all_text += str(x["vi"]) + str(x["en"])
		if int(lv["lo"]) >= int(lv["hi"]):
			e.append("fire band")
	if many_n != 1:
		e.append("exactly one many level")
	for need_s in ["Lang Liêu", "truyền thuyết", "trời", "đất", "Tết", "legend", "Lang Lieu", "sky", "earth"]:
		if not all_text.contains(need_s):
			e.append("facts never mention " + need_s)
	return e


func test_flow_rules() -> Array:
	var e: Array = []
	var s: Dictionary = BC.new_game(0, false, 3)
	if str(s["stage"]) != "pick":
		e.append("a cake starts with picking")
	var pile: Array = s["pile"]
	if pile.size() != BC.NEED + int(s["wrong"]):
		e.append("pile size %d" % pile.size())
	var bad_i := -1
	var good_i := -1
	for i in pile.size():
		if bool(BC.pile_item(s, i)["ok"]):
			good_i = i
		else:
			bad_i = i
	if BC.pick(s, bad_i) != "wrong" or int(s["pick_mist"]) != 1:
		e.append("a wrong thing must be refused and counted")
	if BC.pick(s, good_i) != "" or BC.pick(s, good_i) != "dup":
		e.append("a right thing is taken once")
	if BC.leaf_tap(s, 0) != "stage":
		e.append("leaves only in the leaf stage")
	_to_stage(s, "leaf")
	if str(s["stage"]) != "leaf":
		e.append("did not reach leaf")
	var nums: Array = s["leaf_nums"]
	var sorted_n := nums.duplicate()
	sorted_n.sort()
	if sorted_n != [1, 2, 3, 4]:
		e.append("leaf numbers must be 1..4")
	var wrong_slot := nums.find(2)
	if BC.leaf_tap(s, wrong_slot) != "order" or int(s["leaf_mist"]) != 1:
		e.append("leaf out of order must be refused")
	for n in [1, 2, 3, 4]:
		BC.leaf_tap(s, nums.find(n))
	if str(s["stage"]) != "fill":
		e.append("after 4 leaves comes the fill stage")
	if BC.fill_choose(s, "thit") != "order" or int(s["fill_mist"]) != 1:
		e.append("first layer is rice, not pork")
	if BC.meter_stop(s) != -1:
		e.append("no meter before a layer is chosen")
	if BC.fill_choose(s, "nep") != "" or BC.fill_choose(s, "nep") != "busy":
		e.append("choose starts the meter once")
	for i in 5:
		var need := str(BC.layer_need(s))
		if str(s["fphase"]) == "choose":
			BC.fill_choose(s, need)
		s["mpos"] = int(s["mc"])
		if BC.meter_stop(s) != 2:
			e.append("a stop in the middle of the zone is 2")
	if str(s["stage"]) != "wrap":
		e.append("after 5 layers comes wrap")
	return e


func test_meter() -> Array:
	var e: Array = []
	var s: Dictionary = BC.new_game(1, false, 7)
	_to_stage(s, "fill")
	BC.fill_choose(s, "nep")
	# the marker bounces inside 0..M
	var lo := 99
	var hi := -1
	for i in 200:
		BC.step(s)
		lo = mini(lo, int(s["mpos"]))
		hi = maxi(hi, int(s["mpos"]))
	if lo < 0 or hi > BC.M:
		e.append("meter left its bar: %d..%d" % [lo, hi])
	if hi - lo < 15:
		e.append("meter did not sweep the bar")
	s["mc"] = 10
	s["mpos"] = 10 + int(s["mhw"])
	if BC.meter_quality(s) != 2:
		e.append("edge of the zone is 2")
	s["mpos"] = 10 + int(s["mhw"]) + 2
	if BC.meter_quality(s) != 1:
		e.append("near the zone is 1")
	s["mpos"] = 10 + int(s["mhw"]) + 3
	if BC.meter_quality(s) != 0:
		e.append("far from the zone is 0")
	return e


func test_wrap() -> Array:
	var e: Array = []
	var s: Dictionary = BC.new_game(0, false, 11)
	_to_stage(s, "wrap")
	var wc := int(s["wc"])
	var hw := int(s["whw"])
	BC.wrap_set(s, 999)
	if int(s["wval"]) != 100:
		e.append("bar value must clamp")
	BC.wrap_set(s, wc - hw * 2 - 1)
	if BC.wrap_tie(s) != "loose" or int(s["wrap_retry"]) != 1:
		e.append("too little must be loose")
	BC.wrap_set(s, wc + hw * 2 + 1)
	if BC.wrap_tie(s) != "tight":
		e.append("too much must be tight")
	BC.wrap_set(s, wc + hw + 1)
	if BC.wrap_tie(s) != "" or (s["wq"] as Array) != [1]:
		e.append("close tie is quality 1")
	if str(s["stage"]) != "wrap":
		e.append("two ties are needed")
	BC.wrap_set(s, int(s["wc"]))
	BC.wrap_tie(s)
	if str(s["stage"]) != "fire" or (s["wq"] as Array) != [1, 2]:
		e.append("after 2 ties comes the fire")
	return e


func test_fire() -> Array:
	var e: Array = []
	var s: Dictionary = BC.new_game(0, false, 13)
	_to_stage(s, "fire")
	if str(s["stage"]) != "fire":
		e.append("did not reach fire")
		return e
	BC.step(s)
	if bool(s["lit"]) or int(s["ft"]) != 0:
		e.append("the clock must not run before the fire is lit")
	var lit := false
	for i in 4:
		BC.add_wood(s)
		for ev: String in BC.step(s):
			lit = lit or ev == "lit"
	if not lit:
		e.append("wood must light the fire")
	# no wood: fire dies down, cold ticks count
	for i in 250:
		BC.step(s)
	if int(s["cold"]) < 50 or BC.fire_state(s) != "low":
		e.append("a dying fire must show cold ticks (%d, %s)" % [int(s["cold"]), BC.fire_state(s)])
	# too much wood: hot
	var s2: Dictionary = BC.new_game(0, false, 13)
	_to_stage(s2, "fire")
	for i in 6:
		BC.add_wood(s2)
	BC.step(s2)
	BC.step(s2)
	if int(s2["hot"]) < 1 or BC.fire_state(s2) != "high":
		e.append("a huge fire is too high")
	# no water: dry
	var s3: Dictionary = BC.new_game(0, false, 13)
	_to_stage(s3, "fire")
	s3["water"] = 100
	BC.add_wood(s3)
	BC.add_wood(s3)
	BC.step(s3)
	BC.step(s3)
	if int(s3["dry"]) < 1 or BC.fire_state(s3) != "dry":
		e.append("a dry pot must be reported")
	BC.add_water(s3)
	if int(s3["water"]) <= 100:
		e.append("add_water")
	# gusts exist on hard levels
	var g: Dictionary = BC.new_game(2, false, 1)
	_to_stage(g, "fire")
	if (g["gusts"] as Array).size() != 2:
		e.append("level 3 should have 2 gusts")
	var g2: Dictionary = BC.new_game(2, true, 1)
	_to_stage(g2, "fire")
	if (g2["gusts"] as Array).size() != 0:
		e.append("easy has no gusts")
	return e


func test_perfect_wins() -> Array:
	var e: Array = []
	for li in BC.level_count():
		for easy in [true, false]:
			for sd in 30:
				var s: Dictionary = BC.play_bot(li, easy, sd + 1, "perfect")
				if not bool(s["finished"]) or int(s["guard"]) >= BC.MAX_TICKS:
					e.append("perfect bot did not finish l%d easy=%s seed %d" % [li + 1, str(easy), sd])
					break
				if not bool(s["won"]) or BC.stars(s) != 3:
					e.append("perfect bot should get 3 stars l%d easy=%s seed %d: score %d stars %d why %s" % [li + 1, str(easy), sd, BC.score(s), BC.stars(s), str(s["why"])])
					break
	return e


func test_sloppy_easy_wins() -> Array:
	var e: Array = []
	for li in BC.level_count():
		var wins := 0
		for sd in 40:
			var s: Dictionary = BC.play_bot(li, true, sd + 100, "sloppy")
			if not bool(s["finished"]):
				e.append("sloppy bot did not finish")
				break
			if bool(s["won"]):
				wins += 1
		if wins < 36:
			e.append("a sloppy player should usually win easy l%d: %d/40" % [li + 1, wins])
		var wins_n := 0
		for sd in 40:
			if bool(BC.play_bot(li, false, sd + 300, "sloppy")["won"]):
				wins_n += 1
		if wins_n < 25:
			e.append("a sloppy player should often win normal l%d: %d/40" % [li + 1, wins_n])
	return e


func test_random_and_idle_end() -> Array:
	var e: Array = []
	for li in BC.level_count():
		var finished := 0
		for sd in 60:
			var s: Dictionary = BC.play_bot(li, sd % 2 == 0, sd + 1, "random")
			if bool(s["finished"]):
				finished += 1
			if int(s["score"]) < 0 or int(s["score"]) > 100 or int(s["sq"]) < 0 or int(s["sq"]) > 100:
				e.append("score out of range %d / %d" % [int(s["score"]), int(s["sq"])])
				break
		if finished < 60:
			e.append("random bot l%d: only %d/60 finished (guard %d)" % [li + 1, finished, BC.MAX_TICKS])
	# idle: the many level ends by the clock, the others simply wait (no time limit by design)
	var m: Dictionary = BC.play_bot(3, false, 1, "idle")
	if not bool(m["finished"]) or bool(m["won"]) or str(m["why"]) != "time" or int(m["stars"]) != 0:
		e.append("idle in the many level must end with time up")
	var one: Dictionary = BC.play_bot(0, false, 1, "idle")
	if bool(one["finished"]):
		e.append("single cake has no time limit")
	return e


func test_determinism() -> Array:
	var e: Array = []
	var a: Dictionary = BC.play_bot(2, false, 77, "sloppy")
	var b: Dictionary = BC.play_bot(2, false, 77, "sloppy")
	if BC.score(a) != BC.score(b) or int(a["t"]) != int(b["t"]) or int(a["good"]) != int(b["good"]):
		e.append("same seed, different game")
	var c: Dictionary = BC.new_game(0, false, 5)
	var d: Dictionary = BC.new_game(0, false, 6)
	if c["pile"] == d["pile"] and c["pile"] == BC.new_game(0, false, 7)["pile"]:
		e.append("the pile never changes with the seed")
	return e


func test_score() -> Array:
	var e: Array = []
	var s: Dictionary = BC.play_bot(0, false, 5, "perfect")
	var p: Dictionary = BC.parts(s)
	var mx: Dictionary = p["max"]
	var tot := 0
	var tmax := 0
	for k in ["ingr", "leaf", "fill", "wrap", "fire", "press"]:
		tot += int(p[k])
		tmax += int(mx[k])
	if tmax != 100:
		e.append("full cake parts must add to 100, got %d" % tmax)
	if BC.score(s) != tot * 100 / tmax:
		e.append("score formula")
	if int(s["sq"]) < 95:
		e.append("a perfect cake is square: %d" % int(s["sq"]))
	# a messy cake scores less
	var m: Dictionary = BC.new_game(0, false, 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 40:
		BC.pick(m, rng.randi() % (m["pile"] as Array).size())
	if int(m["pick_mist"]) < 3:
		e.append("random picking should make mistakes")
	if BC.parts(m)["ingr"] >= 15:
		e.append("mistakes must cost points")
	return e


func test_many_orders() -> Array:
	var e: Array = []
	var s: Dictionary = BC.new_game(3, true, 9)
	if not bool(s["many"]) or int(s["cakes_total"]) != 3 or (s["plan"] as Array).size() != 3:
		e.append("many level setup")
	if int(s["limit"]) <= 0:
		e.append("many level needs a clock")
	# the meat layer follows the customer's request
	var targets: Array = []
	for k in 3:
		var asks := str(s["ask"])
		_to_stage(s, "fill")
		for l in 3:
			BC.fill_choose(s, BC.layer_need(s))
			if BC.layer_need(s) == "thit":
				targets.append([asks, int(s["mc"])])
			s["mpos"] = int(s["mc"])
			BC.meter_stop(s)
		# finish this cake quickly
		var cake := int(s["cake"])
		var guard := 0
		var rng := RandomNumberGenerator.new()
		while int(s["cake"]) == cake and not bool(s["finished"]) and guard < 3000:
			BC.bot_act(s, rng, "perfect")
			BC.step(s)
			guard += 1
	var want := {"more": 16, "less": 4, "mid": 10}
	for t: Array in targets:
		if int(want[t[0]]) != int(t[1]):
			e.append("meat target for %s is %d" % [t[0], int(t[1])])
	if targets.size() != 3:
		e.append("3 meat layers expected, got %d" % targets.size())
	if not bool(s["finished"]) or not bool(s["won"]):
		e.append("serving all 3 should win")
	if BC.seconds_left(s) <= 0:
		e.append("perfect play must finish with time left")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/banh_chung.json"))
	for k in d:
		if not str(k).begins_with("bchung_"):
			e.append("key without bchung_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/banh_chung.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(bchung_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for p in ["bchung_st_", "bchung_fs_", "bchung_err_", "bchung_lose_", "bchung_ask_"]:
		var n := 0
		for k in d:
			if str(k).begins_with(p):
				n += 1
		if n == 0:
			e.append("no keys for dynamic prefix " + p)
	for st in ["pick", "leaf", "fill", "wrap", "fire", "press"]:
		if not d.has("bchung_st_" + st):
			e.append("missing stage title " + st)
	for st in ["unlit", "low", "ok", "high", "dry"]:
		if not d.has("bchung_fs_" + st):
			e.append("missing fire state text " + st)
	for st in ["more", "less", "mid"]:
		if not d.has("bchung_ask_" + st):
			e.append("missing ask text " + st)
	for st in ["loose", "tight", "wrong", "dup", "layer", "leaf", "paused"]:
		if not d.has("bchung_err_" + st):
			e.append("missing refusal text " + st)
	for st in ["poor", "time"]:
		if not d.has("bchung_lose_" + st):
			e.append("missing lose text " + st)
	for st in ["bchung_q_0", "bchung_q_1", "bchung_q_2", "bchung_title", "bchung_btn", "bchung_desc"]:
		if not d.has(st):
			e.append("missing " + st)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/banh_chung.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	n.size = Vector2(size)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


## One action of the perfect player through the screen (returns false when nothing was done).
func _screen_step(n: Control) -> void:
	var s: Dictionary = n.s
	match str(s["stage"]):
		"pick":
			for i in (s["pile"] as Array).size():
				if not bool((s["picked"] as Array)[i]) and bool(BC.pile_item(s, i)["ok"]):
					n.pick_item(i)
					break
		"leaf":
			n.leaf((s["leaf_nums"] as Array).find(int(s["leaf_next"])))
		"fill":
			if str(s["fphase"]) == "choose":
				n.choose(BC.layer_need(s))
			elif absi(int(s["mpos"]) - int(s["mc"])) <= int(s["mhw"]):
				n.stop()
		"wrap":
			n.wrap_to(int(s["wc"]))
			n.tie()
		"fire":
			if int(s["fire"]) < int(s["lo"]) + 80:
				n.wood()
			if int(s["water"]) < BC.WATER_MIN + 150 and int(s["fire"]) >= int(s["lo"]) + 80:
				n.water()
		"press":
			if absi(int(s["mpos"]) - int(s["mc"])) <= int(s["mhw"]):
				n.stop()
	if not bool(n.s["finished"]):
		n._tick()


func _drive(n: Control, check_stages: Dictionary, e: Array, size: Vector2i) -> void:
	var guard := 0
	while not bool(n.s["finished"]) and guard < 6000:
		var st := str(n.s["stage"])
		if not check_stages.has(st):
			check_stages[st] = true
			await process_frame
			await process_frame
			var bd: Control = n._board
			if bd == null or bd.size.x < 280 or bd.size.y < 100:
				e.append("board has no room in stage %s at %s: %s" % [st, str(size), str(bd.size if bd else Vector2.ZERO)])
			if not bool(n.call("_buttons_ok")):
				e.append("a button is smaller than 56 px in stage %s at %s" % [st, str(size)])
			if n._ctl != null and n._ctl.visible and (n._ctl.get_global_rect().end.y > n.size.y + 1.0):
				e.append("controls fall off the screen in stage %s at %s: ctl %s board %s" % [st, str(size), str(n._ctl.get_global_rect()), str(n._board.get_global_rect())])
		_screen_step(n)
		guard += 1


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("banhchung_stars", {})
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		var n: Control = await _open({}, size)
		if not bool(n.call("_buttons_ok")):
			e.append("a home button is smaller than 56 px at %s" % str(size))
		if not n.unlocked(0) or n.unlocked(1):
			e.append("only level 1 should be open at the start")
		n.queue_free()
		await process_frame
	return e


func test_screen_play() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({"level": 0, "easy": false}, size)
			if n.s.is_empty():
				e.append("level did not start at %s" % str(size))
				n.queue_free()
				continue
			# refusals through the screen
			var pile: Array = n.s["pile"]
			var bad := -1
			for i in pile.size():
				if not bool(BC.pile_item(n.s, i)["ok"]):
					bad = i
			if n.pick_item(bad) != "wrong":
				e.append("a wrong thing must be refused")
			var seen := {}
			await _drive(n, seen, e, size)
			for st in ["pick", "leaf", "fill", "wrap", "fire", "press"]:
				if not seen.has(st):
					e.append("never saw stage %s at %s" % [st, str(size)])
			if not bool(n.s["finished"]):
				e.append("screen game did not finish at %s" % str(size))
			await process_frame
			n.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	# pause freezes the fire
	var p: Control = await _open({"level": 0, "easy": true})
	var rng := RandomNumberGenerator.new()
	var guard := 0
	while str(p.s["stage"]) != "fire" and guard < 500:
		_screen_step(p)
		guard += 1
	p.wood()
	p.wood()
	p._tick()
	p.toggle_pause()
	var t0 := int(p.s["t"])
	for i in 5:
		p._tick()
	if int(p.s["t"]) != t0:
		e.append("pause must stop the clock")
	if p.wood() != "paused":
		e.append("no wood while paused")
	p.toggle_pause()
	p._tick()
	if int(p.s["t"]) <= t0:
		e.append("clock did not run after resume")
	p.restart()
	if int(p.s["t"]) != 0 or str(p.s["stage"]) != "pick":
		e.append("restart did not reset the game")
	p.queue_free()
	await process_frame
	return e


func test_screen_many() -> Array:
	var e: Array = []
	for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
		var n: Control = await _open({"level": 3, "easy": true}, size)
		var seen := {}
		await _drive(n, seen, e, size)
		if not bool(n.s["finished"]) or not bool(n.s["won"]):
			e.append("many level through the screen should be won at %s" % str(size))
		if (n.s["cake_scores"] as Array).size() != 3:
			e.append("3 cakes expected")
		await process_frame
		n.queue_free()
		await process_frame
	return e


func test_screen_result() -> Array:
	var e: Array = []
	_save.set_v("banhchung_stars", {})
	_save.set_v("banhchung_best", {})
	var n: Control = await _open({"level": 0, "easy": true})
	await _drive(n, {}, e, Vector2i(1280, 720))
	await process_frame
	var st: Variant = _save.get_v("banhchung_stars", {})
	if not (st is Dictionary) or int((st as Dictionary).get("e_l1", 0)) < 1:
		e.append("stars were not saved: %s" % str(st))
	var bs: Variant = _save.get_v("banhchung_best", {})
	if not (bs is Dictionary) or int((bs as Dictionary).get("e_l1", 0)) < 40:
		e.append("best score was not saved: %s" % str(bs))
	if not n.unlocked(1):
		e.append("level 2 should open after a win")
	n.queue_free()
	await process_frame
	return e
