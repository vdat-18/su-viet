extends SceneTree
## Headless tests: stones at a hero who stays in one place (src/game/zero_in.gd): warned in time, only where he stood,
## harder each time, never on easy, in a boss duel or with two players.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/zero_in_tests.gd --quit-after 3000

const STEP := 1.0 / 60.0

var C: GDScript
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	C = load("res://src/core/combat_logic.gd")
	var save: Node = root.get_node("Save")
	var before := JSON.stringify(save.d)
	save.set_v("difficulty", "normal")
	for t: Callable in [test_numbers, test_stands_still, test_warned_in_time, test_walks_out, test_wobble, test_dash, test_harder,
			test_easy, test_help, test_nobody_near, test_first_wave, test_wave_over, test_two_players, test_boss_duel]:
		var errs: Array = []
		await t.call(errs)
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	save.d = JSON.parse_string(before)
	print("---- %d ok, %d fail" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _eq(errs: Array, got: Variant, want: Variant, what: String) -> void:
	if got != want:
		errs.append("%s: got %s want %s" % [what, str(got), str(want)])


## A battle in its second wave with one idle archer in throwing distance.
func _make_run(extra: Dictionary = {}) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	var a := {"episode": "ep04_haibatrung", "no_brief": true, "helper_asked": true}
	a.merge(extra, true)
	r.set("args", a)
	root.add_child(r)
	for i in 2:
		await process_frame
	r.state = "play"
	r.tut = -1
	r.cycle = 1
	r.set_process(false)   # the tests step the module themselves
	r.boons = null
	r.learn = false
	if r.zero_in != null:
		r._spawn("archer", r.player.position + Vector2(300, 0))
		r.enemies.back().spawn_t = 0.0
		r.player.hp = 100.0
		r.player.max_hp = 100.0
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	for i in 2:
		await process_frame


## Steps the module; `walk` is the hero's velocity. Returns the time stepped until a throw starts (or `sec`).
func _step(r: Node, sec: float, walk := Vector2.ZERO, until_throw := false) -> float:
	var t := 0.0
	while t < sec:
		r.player.position += walk * STEP
		r.player.hurt_cd = maxf(0.0, r.player.hurt_cd - STEP)
		r.zero_in.update(STEP)
		t += STEP
		if until_throw and r.zero_in.wind_t > 0.0:
			break
	return t


func test_numbers(errs: Array) -> void:
	_eq(errs, C.zero_damage(1), C.ZERO_DMG, "the first throw")
	_eq(errs, C.zero_damage(2) > C.zero_damage(1), true, "the second is harder")
	_eq(errs, C.zero_damage(99), C.ZERO_DMG_MOST, "... up to a limit")
	_eq(errs, C.zeroes_in("easy", false), false, "never on easy")
	_eq(errs, C.zeroes_in("normal", true), false, "nor in the first wave of the game")
	# half a second to see it, then at walking pace out of the circle
	_eq(errs, C.ZERO_WIND >= 0.5 + (C.ZERO_R + 11.0) / 255.0, true, "there is time to walk out")
	_eq(errs, C.ZERO_STAY <= C.ZERO_R + 11.0, true, "walking out starts the count over")


func test_stands_still(errs: Array) -> void:
	var r: Node = await _make_run()
	_step(r, C.ZERO_AFTER - 0.1)
	_eq(errs, r.zero_in.wind_t, 0.0, "a short stand is free")
	_step(r, 12.0)
	_eq(errs, r.zero_in.throws >= 4, true, "then one throw after another")
	_eq(errs, r.player.hp < 75.0, true, "and they hurt")
	await _free(r)


func test_warned_in_time(errs: Array) -> void:
	var r: Node = await _make_run()
	_step(r, 9.0, Vector2.ZERO, true)
	_eq(errs, r.zero_in.wind_t > 0.9, true, "the circle is there a second before")
	_eq(errs, r.zero_in.at, r.player.position, "it is where he stands")
	_eq(errs, r.zero_in.way_out() != Vector2.ZERO, true, "the bot is told")
	_eq(errs, r.player.hp, 100.0, "no harm yet")
	await _free(r)


func test_walks_out(errs: Array) -> void:
	var r: Node = await _make_run()
	_step(r, 9.0, Vector2.ZERO, true)
	_step(r, 0.5)
	_step(r, 0.6, Vector2(0, -r.player.speed))
	_eq(errs, r.zero_in.throws <= 1 and r.zero_in.wind_t == 0.0, true, "it has landed")
	_eq(errs, r.player.hp, 100.0, "on an empty place")
	_step(r, C.ZERO_AFTER - 0.5)
	_eq(errs, r.zero_in.wind_t, 0.0, "the new place starts from nothing")
	await _free(r)


func test_wobble(errs: Array) -> void:
	var r: Node = await _make_run()
	for i in 40:
		_step(r, 0.1, Vector2(150.0 if i % 2 == 0 else -150.0, 0))
	_eq(errs, r.zero_in.throws + int(r.zero_in.wind_t > 0.0) >= 1, true, "stepping to and fro on one spot is standing there")
	await _free(r)


func test_dash(errs: Array) -> void:
	var r: Node = await _make_run()
	_step(r, 9.0, Vector2.ZERO, true)
	r.dash_t = 5.0
	_step(r, 1.1)
	_eq(errs, r.player.hp, 100.0, "a dash protects as from any blow")
	r.dash_t = 0.0
	await _free(r)


func test_harder(errs: Array) -> void:
	var r: Node = await _make_run()
	_step(r, C.ZERO_AFTER + C.ZERO_WIND + 0.1)
	var first: float = 100.0 - r.player.hp
	_step(r, C.ZERO_GAP + C.ZERO_WIND)
	_eq(errs, r.zero_in.throws, 2, "two throws")
	_eq(errs, 100.0 - r.player.hp - first > first, true, "the second hits harder")
	await _free(r)


func test_easy(errs: Array) -> void:
	var r: Node = await _make_run({"difficulty": "easy"})
	_step(r, 20.0)
	_eq(errs, [r.zero_in.throws, r.player.hp], [0, 100.0], "easy: nobody throws")
	await _free(r)


func test_help(errs: Array) -> void:
	var r: Node = await _make_run()
	r.auto_attack = true
	_step(r, 9.0, Vector2.ZERO, true)
	_eq(errs, r.zero_in.wind_max, C.ZERO_WIND_LONG, "automatic attack: a longer warning")
	r.auto_attack = false
	r.helper = true
	r.zero_in.clear()
	_step(r, 9.0, Vector2.ZERO, true)
	_step(r, 2.0)
	_eq(errs, r.player.hp > 100.0 - C.ZERO_DMG, true, "Ong Su's help: a softer blow")
	await _free(r)


func test_nobody_near(errs: Array) -> void:
	var r: Node = await _make_run()
	r.enemies[0].position = r.player.position + Vector2(C.ZERO_FAR + 50.0, 0)
	_step(r, 8.0)
	_eq(errs, r.zero_in.throws, 0, "nobody near enough")
	r._remove_enemy(r.enemies[0], false)
	_step(r, 8.0)
	_eq(errs, r.zero_in.throws, 0, "an empty field")
	await _free(r)


func test_first_wave(errs: Array) -> void:
	var r: Node = await _make_run({"episode": "ep00_tiensu_dongson"})
	r.cycle = 0
	_step(r, 8.0)
	_eq(errs, r.zero_in.throws, 0, "the first wave of the game is for learning")
	await _free(r)


func test_wave_over(errs: Array) -> void:
	var r: Node = await _make_run()
	_step(r, 9.0, Vector2.ZERO, true)
	r.projs_clear()
	_eq(errs, r.zero_in.wind_t, 0.0, "nothing lands after the wave is won")
	_step(r, 1.5)
	_eq(errs, r.player.hp, 100.0, "no harm")
	await _free(r)


func test_two_players(errs: Array) -> void:
	var r: Node = await _make_run({"coop": true})
	_eq(errs, r.coop != null, true, "two players")
	_step(r, 8.0)
	_eq(errs, r.zero_in.throws, 0, "one may have to stand by the other")
	await _free(r)


func test_boss_duel(errs: Array) -> void:
	var r: Node = await _make_run({"boss_only": true})
	_eq(errs, r.zero_in, null, "boss duels keep their recorded times")
	await _free(r)
