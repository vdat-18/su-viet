extends SceneTree
## Headless tests for src/core/crossbow_logic.gd, the Co Loa crossbow data/strings and the screen (the save is not touched).
## Bots play hundreds of seeded games. Run:  bash tools/godot.sh --headless --path . -s res://tests/crossbow_tests.gd --quit-after 3000

const CB := preload("res://src/core/crossbow_logic.gd")

var _pass := 0
var _fail := 0
var _stats := {}


func _initialize() -> void:
	await process_frame
	var tests: Array[Callable] = [t_basics, t_fire_and_cooldown, t_ballistics, t_solver, t_head_bonus, t_pierce, t_pool_caps,
		t_offers, t_upgrades, t_wall_and_lose, t_rocks, t_general_rout, t_idle_loses, t_easy_bot, t_pro_bot_normal,
		t_pro_bot_easy, t_kid_bot_normal, t_always_ends, t_data_and_keys, t_screen_loads]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


# ---- bot -----------------------------------------------------------------------------------------

## skill: "none" (never shoots), "kid" (noisy, slow, half lead), "pro" (exact). Returns result + extras.
func play(seed_: int, easy: bool, skill: String, max_ticks: int = 30000) -> Dictionary:
	var g = CB.new()
	g.setup(seed_, easy)
	g.start()
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 31 + 5
	var wait := 0.0
	var ticks := 0
	var max_arrows := 0
	var max_en := 0
	while not g.finished() and ticks < max_ticks:
		ticks += 1
		g.events.clear()
		if g.phase == "upgrade":
			var pick: String = g.offers[0]
			if skill == "pro":
				for id in CB.UP_IDS:
					if g.offers.has(id):
						pick = id
						break
			elif skill == "kid":
				pick = g.offers[r.randi() % g.offers.size()]
			g.choose_upgrade(pick)
		elif skill != "none" and (g.phase == "fight") and g.cd == 0.0:
			wait -= CB.STEP
			if wait <= 0.0:
				var t := _target(g)
				if not t.is_empty():
					var lead := 1.0 if skill == "pro" else 0.0
					var s := _aim(g, t, lead)
					if s.x > -900.0:
						var a := s.x
						var p := s.y
						if skill == "kid":
							a += r.randfn(0.0, 7.0)
							p = clampf(p + r.randfn(0.0, 0.12), 0.2, 1.0)
							wait = r.randf_range(0.7, 1.6)
						g.fire(a, p)
		g.step(CB.STEP)
		max_arrows = maxi(max_arrows, g.na)
		max_en = maxi(max_en, g.n_active)
	var res: Dictionary = g.result()
	res["ticks"] = ticks
	res["finished"] = g.finished()
	res["max_arrows"] = max_arrows
	res["max_enemies"] = max_en
	res["time"] = g.time
	res["acc"] = float(g.hits) / maxf(g.arrows_fired, 1)
	return res


func _target(g) -> Dictionary:
	var best: Dictionary = {}
	var bx := 99999.0
	var melee_near := false
	for e: Dictionary in g.en:
		if e["on"] and e["t"] != "tower" and float(e["x"]) < 520.0:
			melee_near = true
	for e: Dictionary in g.en:
		if not e["on"] or float(e["x"]) > 930.0:
			continue
		var x := float(e["x"])
		if e["t"] == "tower":
			x = 400.0 if not melee_near else 5000.0
		if x < bx:
			bx = x
			best = e
	return best


func _aim(g, e: Dictionary, lead: float) -> Vector2:
	var ex := float(e["x"])
	var ty := float(e["fy"]) - float(e["h"]) * (1.0 - float(e["head"]) * 0.5)
	var tx := ex
	var s := Vector2(-999, -999)
	for _i in 3:
		s = CB.solve_shot(tx, ty)
		if s.x < -900.0:
			return s
		var v := CB.speed_for(s.y)
		var t := (tx - CB.ORIGIN.x) / (v * cos(deg_to_rad(s.x)))
		tx = ex - (0.0 if e["at"] else float(e["sp"]) * t * lead)
	return s


# ---- tests ---------------------------------------------------------------------------------------

func t_basics() -> Array:
	var g = CB.new()
	g.setup(1, false)
	var errs: Array = []
	if g.phase != "ready" or g.wave != 0:
		errs.append("not ready at start")
	g.step(CB.STEP)
	if g.time != 0.0:
		errs.append("time moves before start")
	g.start()
	if g.phase != "banner" or g.wave != 1:
		errs.append("start does not open wave 1 banner")
	for i in 60:
		g.step(CB.STEP)
	if g.phase != "fight":
		errs.append("banner never ends")
	if g.wall_hp != g.wall_max or g.wall_max != 24:
		errs.append("normal wall should be 24")
	g.setup(1, true)
	if g.wall_max <= 24 or g.cd_len >= 1.1 or g.volley < 3:
		errs.append("easy mode is not easier")
	return errs


func t_fire_and_cooldown() -> Array:
	var g = CB.new()
	g.setup(2, false)
	g.start()
	var errs: Array = []
	if g.fire(30.0, 0.7) != g.volley:
		errs.append("fire should launch the whole volley during the banner")
	if g.fire(30.0, 0.7) != 0:
		errs.append("second shot must wait for the string")
	if g.na != g.volley:
		errs.append("arrow count wrong")
	var t := 0.0
	while g.cd > 0.0 and t < 5.0:
		g.step(CB.STEP)
		t += CB.STEP
	if absf(t - g.cd_len) > 0.1:
		errs.append("cooldown took %.2f, expected %.2f" % [t, g.cd_len])
	if g.fire(30.0, 0.05) != 0:
		errs.append("a feeble pull must not shoot")
	if g.fire(30.0, 0.5) == 0:
		errs.append("cannot shoot after the string is ready")
	var strung := false
	g.cd = 0.01
	g.events.clear()
	g.step(CB.STEP)
	for e in g.events:
		if e[0] == "strung":
			strung = true
	if not strung:
		errs.append("no strung event")
	return errs


func t_ballistics() -> Array:
	var g = CB.new()
	g.setup(3, false)
	g.start()
	g.volley = 1
	g.aim_lvl = 10   # many dots so that some land on whole ticks (0.7 s, 1.4 s)
	var pts := g.preview(35.0, 0.8)
	if pts.size() != g.dots():
		return ["preview dot count"]
	g.fire(35.0, 0.8)
	var errs: Array = []
	var k := 0
	var steps := 0
	while g.na > 0 and steps < 300:
		g.step(CB.STEP)
		steps += 1
		var t := steps * CB.STEP
		# compare with the preview at the nearest dot time
		var idx := int(round(t / CB.DOT_GAP)) - 1
		if idx >= 0 and idx < pts.size() and absf(t - (idx + 1) * CB.DOT_GAP) < 0.001 and g.na > 0:
			var d := Vector2(g.ax[0], g.ay[0]).distance_to(pts[idx])
			if d > 1.5:
				errs.append("preview off by %.1f at t=%.2f" % [d, t])
				break
			k += 1
	if steps >= 300:
		errs.append("arrow never lands")
	if k == 0:
		errs.append("no preview sample compared")
	return errs


func t_solver() -> Array:
	var errs: Array = []
	for target in [Vector2(300, 380), Vector2(600, 370), Vector2(850, 350), Vector2(700, 300), Vector2(180, 372)]:
		var s: Vector2 = CB.solve_shot(target.x, target.y)
		if s.x < -900.0:
			errs.append("no solution for %s" % str(target))
			continue
		var g = CB.new()
		g.setup(4, false)
		g.start()
		g.volley = 1
		g.fire(s.x, s.y)
		var best := 1e9
		for i in 200:
			g.step(CB.STEP)
			if g.na == 0:
				break
			best = minf(best, Vector2(g.ax[0], g.ay[0]).distance_to(target))
		# the arrow moves up to ~30 units per tick so allow that as sampling slack
		if best > 20.0:
			errs.append("solution for %s misses by %.1f" % [str(target), best])
	return errs


func _lone(type: String, x: float):
	var g = CB.new()
	g.setup(5, false)
	g.start()
	g.volley = 1
	g.queue = []
	g.qi = 0
	g.banner_t = 0.0
	g.phase = "fight"
	g._spawn(type, 0.0)
	var e: Dictionary = g.en[0]
	e["x"] = x
	e["at"] = true
	e["stop"] = x
	e["cool"] = 99.0
	return g


func t_head_bonus() -> Array:
	var errs: Array = []
	var g = _lone("cav", 500.0)      # hp 2, head = top 35%
	var e: Dictionary = g.en[0]
	# body hit: aim at the legs
	var s: Vector2 = CB.solve_shot(500.0, float(e["fy"]) - 6.0)
	g.fire(s.x, s.y)
	for i in 100:
		g.step(CB.STEP)
	if int(e["hp"]) != 1 or g.heads != 0:
		errs.append("a body hit should do 1 damage (hp %d, heads %d)" % [int(e["hp"]), g.heads])
	var g2 = _lone("cav", 500.0)
	var e2: Dictionary = g2.en[0]
	var s2: Vector2 = CB.solve_shot(500.0, float(e2["fy"]) - float(e2["h"]) + 4.0)
	g2.fire(s2.x, s2.y)
	for i in 100:
		g2.step(CB.STEP)
	if g2.heads != 1 or e2["on"]:
		errs.append("a head hit should kill a 2 hp rider (heads %d)" % g2.heads)
	if g2.score < 25 + CB.HEAD_BONUS:
		errs.append("head bonus missing from score %d" % g2.score)
	return errs


func t_pierce() -> Array:
	var errs: Array = []
	var g = CB.new()
	g.setup(6, false)
	g.start()
	g.volley = 1
	g.pierce = 2
	g.queue = []
	g.qi = 0
	g.phase = "fight"
	for i in 3:
		g._spawn("foot", 0.0)
		var e: Dictionary = g.en[i]
		e["x"] = 500.0 + i * 8.0
		e["at"] = true
		e["stop"] = e["x"]
		e["cool"] = 99.0
		e["fy"] = CB.GROUND_Y
	var s: Vector2 = CB.solve_shot(500.0, CB.GROUND_Y - 20.0)
	g.fire(s.x, s.y)
	for i in 100:
		g.step(CB.STEP)
	if g.kills != 3:
		errs.append("pierce 2 should kill three 1 hp soldiers in a row, killed %d" % g.kills)
	g.setup(6, false)
	return errs


func t_pool_caps() -> Array:
	var g = CB.new()
	g.setup(7, false)
	g.start()
	g.volley = 7
	g.cd_len = 0.0
	g.phase = "fight"
	for i in 20:
		g.fire(40.0, 0.5)
	if g.na > CB.MAX_ARROWS:
		return ["too many arrows %d" % g.na]
	if g.na != CB.MAX_ARROWS - (CB.MAX_ARROWS % 7) and g.na != 35 and g.na != CB.MAX_ARROWS:
		return ["unexpected arrow count %d" % g.na]
	for i in CB.MAX_ENEMIES + 10:
		g._spawn("foot", 0.0)
	if g.n_active != CB.MAX_ENEMIES:
		return ["enemy pool did not cap at %d: %d" % [CB.MAX_ENEMIES, g.n_active]]
	return []


func t_offers() -> Array:
	var errs: Array = []
	for sd in 40:
		var g = CB.new()
		g.setup(sd, false)
		g.wave = 3
		var a: Array = g.make_offers()
		var b: Array = g.make_offers()
		if a != b:
			errs.append("offers are not deterministic for seed %d" % sd)
		if a.size() != 3 or a[0] == a[1] or a[1] == a[2] or a[0] == a[2]:
			errs.append("need three different offers: %s" % str(a))
	var seen := {}
	for sd in 60:
		var g = CB.new()
		g.setup(sd, false)
		g.wave = 2
		for id in g.make_offers():
			seen[id] = true
	if seen.size() < 6:
		errs.append("offers lack variety: %s" % str(seen.keys()))
	return errs


func t_upgrades() -> Array:
	var errs: Array = []
	var g = CB.new()
	g.setup(8, false)
	g.start()
	g.phase = "upgrade"
	g.offers = ["multi", "pierce", "fast"]
	if g.choose_upgrade("wall"):
		errs.append("took an upgrade that was not offered")
	var v: int = g.volley
	if not g.choose_upgrade("multi") or g.volley != v + 1:
		errs.append("multi did not add an arrow")
	if g.phase != "banner" or g.wave != 2:
		errs.append("choosing should open the next wave")
	g.phase = "upgrade"
	g.offers = ["pierce", "fast", "heavy"]
	var cd0: float = g.cd_len
	g.choose_upgrade("fast")
	if g.cd_len >= cd0:
		errs.append("fast did not shorten the cooldown")
	g.phase = "upgrade"
	g.offers = ["wall", "pierce", "aim"]
	var m: int = g.wall_max
	g.choose_upgrade("wall")
	if g.wall_max <= m:
		errs.append("wall did not grow")
	# caps
	g.volley = CB.MAX_VOLLEY
	if g.can_take("multi"):
		errs.append("volley should be capped")
	return errs


func t_wall_and_lose() -> Array:
	var g = _lone("foot", 160.0)   # at the wall already
	var e: Dictionary = g.en[0]
	e["x"] = 160.0
	e["cool"] = 0.0
	g.wall_hp = 2
	var lost := false
	for i in 300:
		g.step(CB.STEP)
		if g.phase == "lost":
			lost = true
			break
	if not lost:
		return ["a soldier at the wall never broke it"]
	if g.wall_hp != 0:
		return ["wall hp should be 0"]
	g.step(CB.STEP)
	return [] if g.fire(30.0, 0.5) == 0 else ["cannot shoot after losing"]


func t_rocks() -> Array:
	var errs: Array = []
	var g = _lone("tower", 700.0)
	var e: Dictionary = g.en[0]
	e["cool"] = 0.0
	g.wall_hp = 24
	g.step(CB.STEP)
	if g.nr != 1:
		errs.append("the tower did not throw a rock")
	for i in 80:
		g.step(CB.STEP)
		if g.wall_hp < 24:
			break
	if g.wall_hp != 22:
		errs.append("a rock should cost the wall 2, wall is %d" % g.wall_hp)
	# an arrow can break a rock (the rock is held still in the air for the test)
	var g2 = _lone("tower", 700.0)
	g2.en[0]["cool"] = 0.0
	g2.step(CB.STEP)
	g2.en[0]["cool"] = 99.0
	var s: Vector2 = CB.solve_shot(420.0, 300.0)
	if s.x < -900.0:
		return errs + ["no solution for the rock"]
	g2.fire(s.x, s.y)
	for i in 60:
		if g2.nr > 0:
			g2.rx[0] = 420.0
			g2.ry[0] = 300.0
			g2.rvx[0] = 0.0
			g2.rvy[0] = 0.0
		g2.step(CB.STEP)
	if g2.rocks_broken != 1 or g2.score < CB.ROCK_BONUS:
		errs.append("an arrow should break the rock and score (broken %d, score %d)" % [g2.rocks_broken, g2.score])
	return errs


func t_general_rout() -> Array:
	var g = CB.new()
	g.setup(9, false)
	g.wave = 7
	g.start()   # wave 8
	g.wall_hp = 24
	g.banner_t = 0.0
	g.phase = "fight"
	g._spawn("general", 0.0)
	g._spawn("foot", 0.0)
	g.qi = g.queue.size()
	var gen: Dictionary = g.en[0]
	g._kill(gen)
	g.step(CB.STEP)
	if g.phase != "won":
		return ["the general fell but the battle is not won: %s" % g.phase]
	if g.stars() != 3:
		return ["a full wall should give 3 stars"]
	return []


func t_idle_loses() -> Array:
	var errs: Array = []
	for sd in 6:
		for easy in [true, false]:
			var r: Dictionary = play(sd, easy, "none")
			if not r["finished"] or r["won"]:
				errs.append("an idle player must lose (seed %d easy %s, wave %d)" % [sd, easy, r["wave"]])
	return errs


func _batch(label: String, n: int, easy: bool, skill: String) -> Dictionary:
	var wins := 0
	var stars := 0
	var wave_sum := 0
	var tmax := 0.0
	var tsum := 0.0
	var amax := 0
	var emax := 0
	var unfinished := 0
	var wall_sum := 0.0
	var acc_sum := 0.0
	for sd in n:
		var r: Dictionary = play(1000 + sd * 17, easy, skill)
		if not r["finished"]:
			unfinished += 1
		if r["won"]:
			wins += 1
			stars += int(r["stars"])
			wall_sum += float(r["wall"]) / float(r["wall_max"])
		wave_sum += int(r["wave"])
		acc_sum += float(r["acc"])
		tmax = maxf(tmax, float(r["time"]))
		tsum += float(r["time"])
		amax = maxi(amax, int(r["max_arrows"]))
		emax = maxi(emax, int(r["max_enemies"]))
	var d := {"n": n, "wins": wins, "rate": float(wins) / n, "stars": stars, "avg_wave": float(wave_sum) / n, "tmax": tmax,
		"tavg": tsum / n, "amax": amax, "emax": emax, "unfinished": unfinished, "wall": wall_sum / maxf(wins, 1), "acc": acc_sum / n}
	print("  [%s] %s" % [label, str(d)])
	_stats[label] = d
	return d


func t_easy_bot() -> Array:
	var d := _batch("kid/easy", 40, true, "kid")
	var errs: Array = []
	if d["rate"] < 0.9:
		errs.append("a clumsy player should win easy mode almost always (%.2f)" % d["rate"])
	return errs


func t_pro_bot_normal() -> Array:
	var d := _batch("pro/normal", 40, false, "pro")
	var errs: Array = []
	if d["rate"] < 0.9:
		errs.append("a perfect player must be able to win normal mode (%.2f)" % d["rate"])
	return errs


func t_pro_bot_easy() -> Array:
	var d := _batch("pro/easy", 20, true, "pro")
	return [] if d["rate"] >= 0.95 else ["pro on easy only wins %.2f" % d["rate"]]


func t_kid_bot_normal() -> Array:
	var d := _batch("kid/normal", 40, false, "kid")
	var errs: Array = []
	if d["rate"] > 0.8:
		errs.append("normal mode is too easy for a clumsy bot (%.2f)" % d["rate"])
	if d["rate"] < 0.15:
		errs.append("normal mode is too hard for a clumsy bot (%.2f)" % d["rate"])
	return errs


func t_always_ends() -> Array:
	var errs: Array = []
	for label in _stats:
		var d: Dictionary = _stats[label]
		if d["unfinished"] != 0:
			errs.append("%s: %d games did not end" % [label, d["unfinished"]])
		if d["amax"] > CB.MAX_ARROWS or d["emax"] > CB.MAX_ENEMIES:
			errs.append("%s: pool overflow" % label)
		if d["tmax"] > 600.0:
			errs.append("%s: a game took %.0f s of game time" % [label, d["tmax"]])
		if d["rate"] > 0.0 and d["tavg"] < 40.0:
			errs.append("%s: games are suspiciously short (%.0f s)" % [label, d["tavg"]])
	return errs


func t_data_and_keys() -> Array:
	var errs: Array = []
	var f: Array = CB.facts()
	var kinds := {}
	if f.size() < 5:
		errs.append("too few facts")
	for x in f:
		if str(x.get("vi", "")) == "" or str(x.get("en", "")) == "" or str(x.get("source", "")) == "":
			errs.append("fact %s is incomplete" % str(x.get("id")))
		kinds[str(x.get("kind"))] = true
		if str(x.get("kind")) == "legend" and not str(x["vi"]).contains("TRUYỀN THUYẾT"):
			errs.append("legend fact %s must say TRUYỀN THUYẾT" % str(x.get("id")))
	for k in ["true", "legend"]:
		if not kinds.has(k):
			errs.append("no fact of kind " + k)
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/crossbow.json"))
	if not table is Dictionary:
		return ["crossbow.json (ui) does not parse"]
	var re := RegEx.create_from_string("\"(cb_[a-z0-9_]+)\"")
	for m in re.search_all(FileAccess.get_file_as_string("res://src/ui/crossbow.gd")):
		var k := m.get_string(1)
		if not k.ends_with("_") and not table.has(k):
			errs.append("missing key " + k)
	for k: String in table:
		if not k.begins_with("cb_") or str(table[k].get("vi", "")) == "" or str(table[k].get("en", "")) == "":
			errs.append("bad entry " + k)
	for id in CB.UP_IDS:
		for suffix in ["", "_d"]:
			if not table.has("cb_up_%s%s" % [id, suffix]):
				errs.append("missing upgrade text cb_up_%s%s" % [id, suffix])
	for t in CB.TYPES:
		if not table.has("cb_en_" + t):
			errs.append("missing enemy name cb_en_" + t)
	return errs


func t_screen_loads() -> Array:
	var scr: GDScript = load("res://src/ui/crossbow.gd")
	if scr == null or not scr.can_instantiate():
		return ["crossbow.gd does not compile"]
	var errs: Array = []
	for sz in [Vector2i(844, 390), Vector2i(1280, 720)]:
		root.size = sz
		var node: Control = scr.new()
		node.set("args", {"back": "explore"})
		root.add_child(node)
		node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for i in 4:
			await process_frame
		if not node.has_method("start_game"):
			errs.append("no start_game method")
		else:
			node.call("start_game", 11, true)
			for i in 6:
				await process_frame
			node.set("persist", false)
			# drive the screen: a real drag on the field (press, move, release), then wait a few ticks
			var fld: Control = node.get("_field")
			for i in 70:
				await process_frame   # banner (1.8 s) runs out
			var pr := InputEventMouseButton.new()
			pr.button_index = MOUSE_BUTTON_LEFT
			pr.pressed = true
			pr.position = Vector2(600, 300)
			fld._gui_input(pr)
			var mv := InputEventMouseMotion.new()
			mv.position = Vector2(480, 340)
			fld._gui_input(mv)
			await process_frame
			var rl := InputEventMouseButton.new()
			rl.button_index = MOUSE_BUTTON_LEFT
			rl.pressed = false
			rl.position = Vector2(480, 340)
			fld._gui_input(rl)
			if node.get("g").arrows_fired == 0:
				errs.append("a drag did not shoot")
			for i in 20:
				await process_frame
			node.call("_pause")
			await process_frame
			if node.get("_state") != "pause":
				errs.append("pause failed")
			node.call("_resume")
			node.get("g")._wave_done()
			for i in 4:
				await process_frame
			if node.get("_state") != "upgrade":
				errs.append("no upgrade pick after a wave (state %s)" % node.get("_state"))
			else:
				node.call("_pick", str(node.get("g").offers[0]))
				if node.get("_state") != "play" or node.get("g").wave != 2:
					errs.append("picking an upgrade did not open wave 2")
			for i in 10:
				await process_frame
			node.call("debug_finish", true)
			for i in 4:
				await process_frame
			node.call("restart")
			for i in 4:
				await process_frame
		node.queue_free()
		await process_frame
	return errs
