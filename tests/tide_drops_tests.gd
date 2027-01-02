extends SceneTree
## Headless tests: the tide of an ordinary Bach Dang wave follows the fight, ships run onto the stakes, kills leave
## tokens on the ground (src/game/drops.gd), and the last men of a wave do not hide behind a rock for ever.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/tide_drops_tests.gd --quit-after 3000

const EP11 := "ep11_bachdang938"

var C: GDScript
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	C = load("res://src/core/combat_logic.gd")
	var save: Node = root.get_node("Save")
	var before := JSON.stringify(save.d)
	for t: Callable in [test_queue, test_turn_rules, test_drop_rule, test_planted_starts_flood, test_boss_wave_keeps_clock, test_scouts,
			test_water_turns, test_ship_runs_onto_stake, test_no_stakes, test_held_ship_keeps_wave,
			test_drops_fixed, test_drop_pull, test_drop_rice, test_drop_cap_and_life, test_comes_out, test_two_players]:
		var errs: Array = []
		await t.call(errs)
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	save.d = JSON.parse_string(before)
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _eq(errs: Array, got: Variant, want: Variant, what: String) -> void:
	if got != want:
		errs.append("%s: got %s want %s" % [what, str(got), str(want)])


func _make_run(episode: String) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": episode, "no_brief": true, "helper_asked": true})
	root.add_child(r)
	for i in 2:
		await process_frame
	r.state = "play"
	r.tut = -1
	r.set_process(false)   # the tests step the battle themselves
	r.boons = null
	r.learn = false   # no toasts: there is no main scene here
	r._first = {"first_stake": true, "first_armor": true, "first_stuck": true}
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	for i in 2:
		await process_frame


func _enemy(r: Node, kind: String, at: Vector2) -> Node:
	r._spawn(kind, at)
	var e: Node = r.enemies.back()
	e.position = at
	e.spawn_t = 0.0
	return e


func _stake(r: Node, at: Vector2) -> void:
	var was: Vector2 = r.player.position
	r.player.position = at
	r._place_stake()
	r.player.position = was


func test_queue(errs: Array) -> void:
	var q := ["heavy", "archer", "light", "heavy", "light", "light"]
	C.scouts_first(q)
	_eq(errs, C.ships_early(q), ["light", "light", "heavy", "heavy", "archer", "light"] as Array[String], "scouts, ships, the rest")
	q = ["heavy", "archer"]
	C.scouts_first(q)
	_eq(errs, q, ["heavy", "archer"], "no light boats: nothing to send ahead")


func test_turn_rules(errs: Array) -> void:
	_eq(errs, C.tide_turns(2, 0, 99.0), false, "no ship over the stakes: the clock decides")
	_eq(errs, C.tide_turns(2, 2, 0.0), true, "all past")
	_eq(errs, C.tide_turns(2, 1, 0.0), false, "one still outside: wait")
	_eq(errs, C.tide_turns(2, 1, C.TURN_WAIT), true, "... but not for ever")
	_eq(errs, C.on_the_way(Vector2(300, 100)), true, "a stake to the east, a little aside")
	_eq(errs, C.on_the_way(Vector2(300, 200)), false, "too far aside")
	_eq(errs, C.on_the_way(Vector2(-100, 0)), false, "a stake already behind")


func test_drop_rule(errs: Array) -> void:
	_eq(errs, range(1, 11).filter(func(n): return C.drops_now(n)), [1, 4, 7, 10], "a fixed count")


func test_planted_starts_flood(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r._set_phase("prep")
	r._update_phase(C.PLANTED_WAIT * 2.0)
	_eq(errs, r.phase, "prep", "stakes in hand: the water waits")
	r.stakes_left = 0
	r._update_phase(C.PLANTED_WAIT * 0.6)
	_eq(errs, r.phase, "prep", "a breath after the last stake")
	r._update_phase(C.PLANTED_WAIT * 0.6)
	_eq(errs, r.phase, "rise", "then the flood")
	await _free(r)


func test_boss_wave_keeps_clock(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r.cycle = r.cycles
	r.boss_cycle = true
	r._set_phase("prep")
	r.stakes_left = 0
	r._update_phase(5.0)
	_eq(errs, r.phase, "prep", "the boss's wave waits for the clock")
	r._set_phase("rise")
	_eq(errs, r.phase_dur, r.RISE_TIME, "old rise")
	r._set_phase("ebb")
	_eq(errs, r.phase_dur, r.EBB_TIME, "old ebb")
	await _free(r)


func test_scouts(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r._set_phase("rise")
	r._update_phase(0.05)
	r._update_phase(1.0)
	_eq(errs, r.enemies.map(func(e): return e.kind), ["light", "light"], "two light boats with the first of the flood")
	for i in 5:
		r._update_phase(0.2)
	_eq(errs, r.enemies.size(), 2, "the ships wait for deeper water")
	while r.tide < 0.3:
		r._update_phase(0.1)
	r._update_phase(1.0)
	_eq(errs, r.enemies.any(func(e): return e.kind == "heavy"), true, "then a ship")
	await _free(r)


func test_water_turns(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r._set_phase("prep")
	_stake(r, Vector2(700, 360))
	r._set_phase("rise")
	r.wave_queue.clear()
	r.wave_out = 1
	var ship := _enemy(r, "heavy", Vector2(1000, 360))
	r._update_phase(0.1)
	_eq(errs, r.phase, "rise", "the ship is still outside the stakes")
	ship.position = Vector2(500, 360)
	r._update_phase(0.1)
	_eq(errs, r.phase, "high", "it followed the hero over them: high water")
	r._update_phase(C.HIGH_SHORT + 0.1)
	_eq(errs, r.phase, "ebb", "and the water falls")
	await _free(r)


func test_ship_runs_onto_stake(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r._set_phase("prep")
	_stake(r, Vector2(700, 440))
	r.player.position = Vector2(150, 200)
	r._set_phase("ebb")
	r.wave_queue.clear()
	r.wave_out = 1
	var ship := _enemy(r, "heavy", Vector2(560, 360))
	var full: float = ship.hp
	r._damage_enemy(ship, 40.0, false, false, {"src": "arrow"})
	var bite: float = full - ship.hp
	_eq(errs, bite > 0.0 and bite < 40.0 * (1.0 - ship.armor), true, "arrows hurt a ship afloat, but less")
	r.meter = 0.0
	var hp: float = ship.hp
	for i in 200:
		r._update_phase(0.05)
		r._update_enemies(0.05)
		r._update_stuck(0.05)
		if ship.is_stuck():
			break
	_eq(errs, ship.is_stuck(), true, "the ebb sets it onto the stake 80 px aside")
	_eq(errs, hp - ship.hp >= full * C.IMPALE_SHARE - 0.01, true, "a big bite")
	_eq(errs, r.meter > 0.0, true, "and special meter")
	await _free(r)


func test_no_stakes(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r._set_phase("rise")
	r.wave_queue.clear()
	r.wave_out = 1
	var ship := _enemy(r, "heavy", Vector2(500, 360))
	for i in 20:
		r._update_phase(0.1)
	_eq(errs, r.phase, "rise", "nothing to run onto: the clock decides")
	var full: float = ship.hp
	r._damage_enemy(ship, 40.0, false, false, {"src": "arrow"})
	_eq(errs, is_equal_approx(full - ship.hp, 40.0 * (1.0 - ship.armor) * float(r.dm["hero"])), true, "and arrows bite as before")
	await _free(r)


func test_held_ship_keeps_wave(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r._set_phase("ebb")
	r.wave_queue.clear()
	r.wave_out = 1
	r.bot = true   # no seal: the wave would end at once
	var ship := _enemy(r, "heavy", Vector2(700, 360))
	ship.stuck_t = 3.0
	r._update_phase(r.phase_dur + 0.1)
	_eq(errs, r.state == "play" and r.enemies.has(ship), true, "a ship on the stakes is not taken away")
	r.bot = false
	await _free(r)


func test_drops_fixed(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r.player.position = Vector2(200, 360)
	for i in 4:
		r._kill(_enemy(r, "light", Vector2(700, 360)))
	_eq(errs, r.drops.items.map(func(d): return d["kind"]), ["drum", "drum"], "the 1st and the 4th")
	r._kill(_enemy(r, "light", Vector2(700, 360)), true)
	r._kill(_enemy(r, "heavy", Vector2(700, 360)), true)
	_eq(errs, r.drops.items.size(), 2, "an ally's kill leaves nothing")
	r._kill(_enemy(r, "heavy", Vector2(1400, 360)))
	_eq(errs, r.drops.items.back()["kind"], "rice", "a ship leaves rice")
	_eq(errs, (r.drops.items.back()["p"] as Vector2).x <= r.WW - 60.0, true, "where the hero can go")
	await _free(r)


func test_drop_pull(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r.player.position = Vector2(300, 360)
	r._kill(_enemy(r, "light", Vector2(600, 360)))
	r.meter = 0.0
	r.drops.update(0.5)
	_eq(errs, r.drops.items.size(), 1, "far away: it lies there")
	r.player.position = Vector2(510, 360)
	for i in 30:
		r.drops.update(1.0 / 60.0)
	_eq(errs, r.drops.items.size(), 0, "near: it flies to the hero")
	_eq(errs, r.meter, C.DROP_METER, "and fills the special a little")
	await _free(r)


## Two players: the second hero takes the same blow from a pounce, and picks tokens up while the first is down.
func test_two_players(errs: Array) -> void:
	var r: Node = await _make_run("ep01_hongbang")
	r.set_coop(true)
	var e: Node = _enemy(r, "light", Vector2(900, 600))
	e.spawn_t = 0.0
	e.lunge_t = 0.1
	var p2: Node = r.coop.unit
	p2.position = e.position
	p2.hp = p2.max_hp
	p2.immune_t = 0.0
	p2.hurt_cd = 0.0
	r.coop.contact(e)
	var blow: float = e.contact_dmg * r._lunge_hit(e) * float(r.dm["damage"])
	if absf(p2.max_hp - p2.hp - blow) > 0.01 or r._lunge_hit(e) == C.CHARGE_HIT:
		errs.append("the pounce takes %s from the second hero, want %s" % [p2.max_hp - p2.hp, blow])
	r._kill(e)
	r.player.hp = 0.0
	r.player.position = Vector2(200, 200)
	p2.position = r.drops.items[0]["p"] + Vector2(60, 0)
	for i in 30:
		r.drops.update(1.0 / 60.0)
	_eq(errs, r.drops.items.size(), 0, "the standing hero picks it up")
	await _free(r)


func test_drop_rice(errs: Array) -> void:
	var r: Node = await _make_run("ep00_tiensu_dongson")
	r.drops._place(Vector2(-500, 9000))
	r.player.hp = r.player.max_hp - 20.0
	r.target.hp = r.target.max_hp - 20.0
	r.meter = 0.0
	var it := {"p": r.player.position, "kind": "rice", "t": 0.0, "v": 1.0}
	r.drops._give(it)
	_eq(errs, r.player.hp, r.player.max_hp - 20.0 + C.DROP_HEAL, "wounded: health")
	_eq(errs, r.meter, 0.0, "... and no meter")
	_eq(errs, r.target.hp, r.target.max_hp - 20.0 + C.DROP_PLACE, "the place he defends is mended too")
	r.player.hp = r.player.max_hp
	r.drops._give(it)
	_eq(errs, r.meter, C.DROP_METER_RICE, "at full health: meter")
	await _free(r)


func test_drop_cap_and_life(errs: Array) -> void:
	var r: Node = await _make_run(EP11)
	r.player.position = Vector2(200, 200)
	for i in C.DROP_CAP + 3:
		r._kill(_enemy(r, "heavy", Vector2(900, 500)))
	_eq(errs, r.drops.items.size(), C.DROP_CAP, "never more than the cap")
	_eq(errs, r.drops.stats()["auto"], 3, "the oldest are handed over, not lost")
	r.drops.update(C.DROP_LIFE + 0.1)
	_eq(errs, r.drops.items.size(), 0, "they do not lie there for ever")
	await _free(r)


## A man behind a rock whom no shot reaches walks out into sight; one the hero can see is left alone.
func test_comes_out(errs: Array) -> void:
	var r: Node = await _make_run("ep00_tiensu_dongson")
	r.wave_queue.clear()
	var rock: Dictionary = {}
	for s: Dictionary in r.terrain.solids:
		if int(s["kind"]) == 0 and float(s["r"]) > 30.0:
			var a: Vector2 = s["a"]
			if a.x > 500.0 and a.x < r.WW - 500.0 and a.y > 250.0 and a.y < r.WH - 250.0:
				rock = s
				break
	if rock.is_empty():
		errs.append("no rock on the map to hide behind")
	else:
		r.player.position = (rock["a"] as Vector2) - Vector2(float(rock["r"]) + 120.0, 0)
		var e := _enemy(r, "archer", (rock["a"] as Vector2) + Vector2(float(rock["r"]) + 30.0, 0))
		_eq(errs, r.terrain.los(r.player.position, e.position), false, "hidden")
		_eq(errs, r._comes_out(e, 1.0), false, "not at once")
		_eq(errs, r._comes_out(e, C.QUIET_TIME), true, "after a while without a scratch he comes")
		e.hp -= 1.0
		_eq(errs, r._comes_out(e, 1.0), false, "a scratch starts the wait again")
		_eq(errs, r._comes_out(e, C.QUIET_TIME), true, "again")
		e.position = r.player.position + Vector2(0, 60)
		_eq(errs, r._comes_out(e, 1.0), false, "in plain sight: he fights as usual")
		_eq(errs, r._comes_out(e, C.FAR_QUIET), false, "and so he does for as long as it takes")
	await _free(r)
	r = await _make_run("ep10_duongdinhnghe931")   # the heavy soldier who turned about at the north gate for minutes
	r.wave_queue.clear()
	r.player.position = Vector2(335, 360)
	var big := _enemy(r, "heavy", Vector2(1502, 229))
	_eq(errs, r.terrain.los(r.player.position, big.position), true, "far off, nothing in between")
	_eq(errs, r._comes_out(big, C.QUIET_TIME), false, "far off he may take his time")
	_eq(errs, r._comes_out(big, C.FAR_QUIET), true, "but not for ever")
	await _free(r)
