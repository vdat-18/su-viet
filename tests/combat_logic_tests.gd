extends SceneTree
## Headless tests for the combat rules (src/core/combat_logic.gd), src/data/ui/combat.json and the parts of
## src/game/run.gd that apply them (dodge blocking, ally shield, meter, finishers, attack tokens).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/combat_logic_tests.gd --quit-after 3000
## The save in memory is restored afterwards; use a scratch APPDATA to keep the file on disk untouched too.

var C: GDScript
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	C = load("res://src/core/combat_logic.gd")
	var save: Node = root.get_node("Save")
	var before := JSON.stringify(save.d)
	for t in [test_cadence, test_meter, test_dodge_window, test_tokens, test_strings, test_dash_blocks, test_shield_kept,
			test_meter_sources, test_sweep_finisher, test_arrow_finisher, test_dash_strike, test_archer_tokens, test_special, test_result_fields, test_touch_layout,
			test_touch_gate, test_slam_scales, test_results_guard,
			test_wave_rules, test_wave_shapes, test_shape_in_battle, test_pounce_rules, test_pounce_in_battle, test_wave_parts_in_battle, test_ambush_not_capped, test_wave_gentle, test_wave_tide_clear,
			test_wade, test_guard_arc, test_role_rules, test_shield_in_battle, test_charger_timing, test_roles_in_waves]:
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


func test_cadence(errs: Array) -> void:
	for w in ["cung", "giao", "cheo"]:
		var every := int(C.FINISH[w]["every"])
		var chain := 0
		var got: Array = []
		for i in every * 2:
			chain = C.chain_next(chain, 0.3)
			if C.is_finisher(chain, every):
				got.append(i + 1)
				chain = 0
		_eq(errs, got, [every, every * 2], w + " finisher positions")
	_eq(errs, C.chain_next(4, C.CHAIN_RESET), 5, "chain kept at exactly 1.2 s")
	_eq(errs, C.chain_next(4, C.CHAIN_RESET + 0.01), 1, "chain reset after 1.2 s")
	_eq(errs, C.is_finisher(4, 4), true, "a card can shorten the cadence")


func test_meter(errs: Array) -> void:
	_eq(errs, C.meter_add(0.0, float(C.GAIN["hit"])), 4.0, "hit")
	_eq(errs, C.meter_add(0.0, float(C.GAIN["finisher"])), 6.0, "finisher")
	_eq(errs, C.meter_add(10.0, float(C.GAIN["kill"])), 15.0, "kill")
	_eq(errs, C.meter_add(90.0, float(C.GAIN["dodge"])), 100.0, "clamped high")
	_eq(errs, C.meter_add(5.0, -20.0), 0.0, "clamped low")
	_eq(errs, C.meter_full(99.0), false, "not full")
	_eq(errs, C.meter_full(100.0), true, "full")


func test_dodge_window(errs: Array) -> void:
	_eq(errs, C.is_perfect(0.2), true, "start of the dash")
	_eq(errs, C.is_perfect(0.081), true, "just inside")
	_eq(errs, C.is_perfect(0.08), false, "edge")
	_eq(errs, C.is_perfect(0.01), false, "late")


func test_tokens(errs: Array) -> void:
	_eq(errs, [C.tokens("easy"), C.tokens("normal"), C.tokens("hard"), C.tokens("hero")], [1, 2, 3, 3], "tokens per difficulty")
	_eq(errs, C.can_wind(1, "normal"), true, "second may wind")
	_eq(errs, C.can_wind(2, "normal"), false, "third waits")


func test_strings(errs: Array) -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/combat.json"))
	if not d is Dictionary:
		errs.append("combat.json does not parse")
		return
	for k in d:
		for lang in ["vi", "en"]:
			if str(d[k].get(lang, "")) == "":
				errs.append("%s has no %s text" % [k, lang])


# ---------------------------------------------------------------- the battle itself
func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _make_run(episode := "ep00_tiensu_dongson") -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": episode, "no_brief": true, "helper_asked": true})
	root.add_child(r)
	await _frames(2)
	r.state = "play"
	r.tut = -1
	r.set_process(false)  # the tests step the battle themselves
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	await _frames(2)


func _enemy(r: Node, kind: String, offset: Vector2) -> Node:
	r._spawn(kind, r.player.position + offset)
	var e: Node = r.enemies.back()
	e.spawn_t = 0.0
	e.hp = 5000.0
	e.max_hp = 5000.0
	return e


func test_dash_blocks(errs: Array) -> void:
	var r: Node = await _make_run()
	var hp: float = r.player.hp
	r.dash_t = 0.2
	r.dodged = false
	r._hurt_player(10.0)
	r._hurt_player(10.0)
	_eq(errs, r.player.hp, hp, "a second hit in the same dash is blocked")
	_eq(errs, r.perfect_dodges, 1, "one perfect dodge")
	_eq(errs, r.counter_t > 0.0, true, "counter granted")
	_eq(errs, r.meter, 25.0 * float(r._boon("meter_mul", 1.0)), "dodge meter")
	r.dash_t = 0.05
	r.dodged = false
	r._hurt_player(10.0)
	_eq(errs, r.player.hp, hp, "late in the dash: blocked")
	_eq(errs, r.perfect_dodges, 1, "late in the dash: not perfect")
	await _free(r)


func test_shield_kept(errs: Array) -> void:
	var r: Node = await _make_run()
	r.player.immune_t = 3.0
	r.dash_t = 0.2
	r.dash_dir = Vector2.RIGHT
	r._update_player(0.05)
	_eq(errs, r.player.immune_t >= 3.0, true, "dashing keeps the ally's shield (immune_t %s)" % r.player.immune_t)
	await _free(r)


func test_meter_sources(errs: Array) -> void:
	var r: Node = await _make_run()
	r.boons = null
	var e := _enemy(r, "light", Vector2(60, 0))
	r._damage_enemy(e, 5.0, false, false, {"src": "arrow", "meter": true})
	_eq(errs, r.meter, 4.0, "hero hit")
	r._damage_enemy(e, 5.0, false, false, {"src": "melee", "finisher": true, "meter": true})
	_eq(errs, r.meter, 10.0, "finisher hit")
	_eq(errs, e.stagger_t > 0.0, true, "a light soldier staggers")
	var combo: int = r.combo
	r._damage_enemy(e, 5.0, false, false, {"src": "boon"})
	_eq(errs, r.combo, combo, "card damage adds no combo")
	r._damage_enemy(e, 5.0, true)
	r._damage_enemy(e, 5.0, false, false, {"src": "special"})
	_eq(errs, r.meter, 10.0, "ally, card and special hits give nothing")
	r._damage_enemy(e, 100000.0, false, false, {"src": "arrow", "meter": true})
	_eq(errs, r.meter, 19.0, "hit + kill")
	_eq(errs, r.enemies.has(e), false, "dead unit leaves enemies[] at once")
	_eq(errs, r.corpses.size(), 1, "and leaves a fading copy")
	for i in 60:
		r._add_corpse(r.player)
	_eq(errs, r.corpses.size() <= C.CORPSE_CAP, true, "copies are capped")
	await _free(r)


func test_sweep_finisher(errs: Array) -> void:
	var r: Node = await _make_run()
	r.boons = null
	r.weapon = "cheo"
	r.auto_attack = true  # aim at the nearest enemy
	var front := _enemy(r, "heavy", Vector2(60, 0))
	var back := _enemy(r, "heavy", Vector2(-90, 0))
	for i in 2:
		r.chain_idle = 0.2
		r._player_attack()
	_eq(errs, back.hp, 5000.0, "normal swings miss behind")
	r.chain_idle = 0.2
	r._player_attack()
	_eq(errs, back.hp < 5000.0, true, "third swing goes all round")
	_eq(errs, front.hp < 5000.0, true, "front")
	_eq(errs, r.chain, 0, "chain starts again")
	await _free(r)


func test_arrow_finisher(errs: Array) -> void:
	var r: Node = await _make_run()
	r.boons = null
	r.weapon = "cung"
	r.mods["multishot"] = 0
	for i in 5:
		r.chain_idle = 0.1
		r._player_attack()
	_eq(errs, r.projs[3].pierce, 0, "fourth arrow")
	_eq(errs, r.projs[4].pierce, 2, "fifth arrow pierces")
	_eq(errs, r.projs[4].dmg, r.projs[3].dmg * 2.0, "fifth arrow damage")
	_eq(errs, r.projs[4].length, 52.0, "fifth arrow length")
	await _free(r)


func test_dash_strike(errs: Array) -> void:
	var r: Node = await _make_run()
	r.boons = null
	r.weapon = "cung"
	r.atk_cd = 1.0
	r.dash_window = 0.2
	r.chain_idle = 0.1
	Input.action_press("attack")
	r._update_player(0.016)
	Input.action_release("attack")
	_eq(errs, r.projs.size(), 1, "a dash strike ignores the cooldown")
	if not r.projs.is_empty():
		_eq(errs, snappedf(r.projs[0].dmg, 0.01), snappedf(12.0 * C.DASH_MUL * float(r.mods["dmg"]), 0.01), "dash strike damage")
	_eq(errs, r.dash_window, 0.0, "only once")
	await _free(r)


func test_archer_tokens(errs: Array) -> void:
	var r: Node = await _make_run()
	for i in 5:
		var e := _enemy(r, "archer", Vector2(300, -200 + i * 90))
		e.shoot_cd = 0.0
	r._update_enemies(0.016)
	var winding: Array = r.enemies.filter(func(u): return u.wind_t > 0.0)
	_eq(errs, winding.size(), C.tokens(r.diff), "only the token pool winds up")
	_eq(errs, r.projs.size(), 0, "no shot without a wind-up")
	for i in 40:
		r._update_enemies(0.016)
	_eq(errs, r.projs.size() >= C.tokens(r.diff), true, "they shoot after the wind-up")
	await _free(r)


func test_special(errs: Array) -> void:
	var r: Node = await _make_run()
	r.boons = null
	r.weapon = "cheo"
	var e := _enemy(r, "heavy", Vector2(-150, 0))
	var bolt = load("res://src/game/proj.gd").new()
	bolt.team = 1
	bolt.position = r.player.position + Vector2(100, 0)
	bolt.life = 2.0
	r.layer_proj.add_child(bolt)
	r.projs.append(bolt)
	r.meter = 100.0
	r._use_special()
	_eq(errs, r.meter, 0.0, "meter emptied")
	_eq(errs, e.hp < 5000.0, true, "sweep hits")
	_eq(errs, bolt.life, 0.0, "sweep erases bolts")
	r.weapon = "cung"
	r.meter = 100.0
	r._use_special()
	_eq(errs, r.projs.size(), 1 + C.ARROWS, "arrow rain")
	r.weapon = "giao"
	var ahead := _enemy(r, "heavy", Vector2(200, 0))
	r.enemies.erase(e)
	r.auto_attack = true
	r.meter = 100.0
	r._use_special()
	var from: Vector2 = r.player.position
	for i in 20:
		r._update_lunge(0.016)
		if r.sp_t <= 0.0:
			break
	_eq(errs, r.player.position.distance_to(from) > 100.0, true, "spear charge moves the hero")
	_eq(errs, ahead.hp < 5000.0, true, "spear charge hits along the path")
	await _free(r)


func test_result_fields(errs: Array) -> void:
	var r: Node = await _make_run()
	_eq(errs, r._boss_hp_frac(), -1.0, "no boss yet")
	r.player.hp = 0.0
	_eq(errs, r._lose_cause(), "hero", "hero fell")
	r.player.hp = 50.0
	if r.target:
		r.target.hp = 0.0
		_eq(errs, r._lose_cause(), "target", "target fell")
	_eq(errs, r.army == null or int(r.army._dmg_args) >= 4, true, "army still sees ambush support")
	await _free(r)


func _tap(t: Control, button: String) -> void:
	var b: Vector3 = t._btn(button)
	var ev := InputEventScreenTouch.new()
	ev.position = Vector2(b.x, b.y)
	ev.pressed = true
	t._input(ev)


func test_touch_gate(errs: Array) -> void:
	var t: Control = load("res://src/game/touch_controls.gd").new()
	root.add_child(t)
	var open := [false]
	t.gate = func() -> bool: return open[0]
	t.special_ready = true
	_tap(t, "special")
	_tap(t, "dash")
	_eq(errs, [t.special_pressed, t.dash_pressed], [false, false], "taps under a modal are dropped")
	open[0] = true
	_tap(t, "special")
	_eq(errs, t.special_pressed, true, "taps in battle count")
	t.clear_presses()
	_eq(errs, t.special_pressed, false, "cleared for the next wave")
	t.queue_free()
	await _frames(1)


func test_slam_scales(errs: Array) -> void:
	_eq(errs, C.slam_damage(8.0, 8.0), C.SLAM_DMG, "base heavy")
	_eq(errs, C.slam_damage(16.0, 8.0), C.SLAM_DMG * 2.0, "endless x2")
	var r: Node = await _make_run()
	var e := _enemy(r, "heavy", Vector2(20, 0))
	var taken: Array = []
	for k in [1.0, 0.5]:
		var base: float = e.contact_dmg
		e.contact_dmg = base * k
		r.player.hp = r.player.max_hp
		r.player.hurt_cd = 0.0
		r.player.immune_t = 0.0
		r._slam(e)
		taken.append(r.player.max_hp - r.player.hp)
		e.contact_dmg = base
	_eq(errs, snappedf(taken[1], 0.01), snappedf(taken[0] * 0.5, 0.01), "a hungry heavy slams weaker")
	await _free(r)


## Space is dash and ui_accept: the results screen ignores it for a moment.
func test_results_guard(errs: Array) -> void:
	var n: Control = load("res://src/ui/results.gd").new()
	n.args = {"episode": "ep00_tiensu_dongson", "win": false}
	root.add_child(n)
	await _frames(3)
	var presses := [0]
	var focus := root.gui_get_focus_owner() as Button
	if focus == null:
		errs.append("no focused button")
	else:
		for c in focus.pressed.get_connections():
			focus.pressed.disconnect(c["callable"])
		focus.pressed.connect(func(): presses[0] += 1)
		await _space()
		_eq(errs, presses[0], 0, "Space right away does nothing")
		await create_timer(1.1, true, false, true).timeout
		await _space()
		_eq(errs, presses[0], 1, "Space works after the guard")
	n.queue_free()
	await _frames(1)


func _space() -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)


## The four thumb buttons never overlap, right- and left-handed, at every size setting.
func test_touch_layout(errs: Array) -> void:
	var save: Node = root.get_node("Save")
	var t: Control = load("res://src/game/touch_controls.gd").new()
	root.add_child(t)
	for hand in ["right", "left"]:
		for size in ["s", "m", "l"]:
			save.d["km_touch_hand"] = hand
			save.d["km_touch_size"] = size
			var names := ["attack", "dash", "stake", "special"]
			for i in names.size():
				for j in range(i + 1, names.size()):
					var a: Vector3 = t._btn(names[i])
					var b: Vector3 = t._btn(names[j])
					if Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) < a.z + b.z:
						errs.append("%s overlaps %s (%s, %s)" % [names[i], names[j], hand, size])
	t.queue_free()
	await _frames(1)


# ---------------------------------------------------------------- waves: opening, reinforcement, final push
func test_wave_rules(errs: Array) -> void:
	for n in range(1, 30):
		var ends: Array = C.wave_parts(n)
		_eq(errs, ends.back(), n, "parts of %d cover the wave" % n)
		_eq(errs, ends.size() <= 3, true, "at most three parts of %d" % n)
		for i in range(1, ends.size()):
			_eq(errs, int(ends[i]) > int(ends[i - 1]), true, "no empty part of %d" % n)
	_eq(errs, C.wave_parts(10), [4, 7, 10], "ten")
	_eq(errs, C.wave_parts(3), [3], "a tiny wave comes at once")
	_eq(errs, C.part_due(0, 0.0, "normal"), true, "empty field: at once")
	var few: int = C.PART_ALIVE
	_eq(errs, C.part_due(few, 0.5, "normal"), false, "just arrived")
	_eq(errs, C.part_due(few, C.PART_MIN_WAIT, "normal"), true, "overlaps the last part")
	_eq(errs, C.part_due(few + 1, 7.9, "normal"), false, "too many left, early")
	_eq(errs, C.part_due(few + 1, 8.0, "normal"), true, "time is up")
	_eq(errs, C.PART_ALIVE_EASY < few, true, "easy overlaps less")
	_eq(errs, C.part_due(C.PART_ALIVE_EASY + 1, 8.0, "easy"), false, "easy waits longer")
	_eq(errs, C.part_due(C.PART_ALIVE_EASY, 3.0, "easy"), true, "easy: few left")
	_eq(errs, [C.alive_cap(false), C.alive_cap(true)], [14, 10], "cap")
	_eq(errs, [C.light_count(1, 0), C.light_count(5, 0), C.light_count(3, 1), C.light_count(3, 5)], [8, 10, 14, 18], "more light soldiers, never fewer than the least")
	_eq(errs, [C.light_count(3, 0, "easy"), C.light_count(4, 2, "easy")], [5, 9], "a few on easy")
	_eq(errs, [C.light_count(3, 0, "normal", false), C.light_count(4, 1, "normal", false), C.light_count(4, 1, "easy", false)], [3, 6, 4], "a long march: as before")


func test_wave_shapes(errs: Array) -> void:
	for ep in 2:
		_eq(errs, C.wave_shape(0, ep), "one", "wave 1 is one squad")
		_eq(errs, C.wave_shape(1, ep) != C.wave_shape(2, ep), true, "waves 2 and 3 differ")
	_eq(errs, [C.wave_shape(1, 0), C.wave_shape(1, 1)], ["pincer", "ring"], "neighbouring battles differ")
	for shape in ["one", "pincer", "ring"]:
		for n in range(1, 30):
			var ends: Array = C.wave_parts(n, shape)
			_eq(errs, ends.back(), n, "%s: parts of %d cover the wave" % [shape, n])
			for i in range(1, ends.size()):
				_eq(errs, int(ends[i]) > int(ends[i - 1]), true, "%s: no empty part of %d" % [shape, n])
	_eq(errs, [C.shape_groups("pincer", 8, "normal"), C.shape_groups("ring", 8, "normal"), C.shape_groups("ring", 8, "easy"), C.shape_groups("ring", 1, "hero")], [2, 3, 2, 1], "groups")
	_eq(errs, C.shape_groups("ring", 40, "hero") <= 3, true, "a way out always stays open")
	_eq(errs, C.spread([0.0, 0.2, PI, 1.6], 2, 0.6), [0, 2], "a pincer comes from opposite sides")
	_eq(errs, C.spread([0.0, 0.2, 0.3], 3, 0.6), [0], "places side by side are one place")


## A shaped wave in a real battle: squads stand near but out of the picture, groups come from different sides.
func test_shape_in_battle(errs: Array) -> void:
	var main := _stub_main()
	var r: Node = await _make_run("ep02_aduongvuong")   # third in the list: wave 2 pincer, wave 3 ring
	for c in [1, 2]:
		_wave(r, c)
		var queued: int = r.wave_queue.size()
		_step(r, 1.0)
		var view: Rect2 = r.view_rect()
		for e in r.enemies:
			_eq(errs, view.grow(260.0).has_point(e.position), true, "wave %d: near the picture (%s)" % [c, e.position])
			_eq(errs, e.position.distance_to(r.player.position) > 250.0, true, "wave %d: not on top of the hero" % c)
		_eq(errs, r.wave_shape, ["pincer", "ring"][c - 1], "shape")
		var part: int = c
		var before: Array = []
		for i in 400:
			if r.wave_part == part:
				break
			while r.enemies.size() > 3:   # they fall one after the other
				r._remove_enemy(r.enemies[0], false)
			before = r.enemies.duplicate()
			_step(r, 0.1)
		_step(r, 0.1 if c == 1 else C.HEAVY_GAP + 0.3)
		var groups := {}
		for e in r.enemies:
			if not before.has(e):
				groups[e.get_meta("group")] = e.position
		_eq(errs, groups.size() >= 2 and groups.size() <= 3, true, "wave %d: %d groups" % [c, groups.size()])
		_eq(errs, r.entry_marks.size(), c + 1, "an arrow for each")
		if c == 1 and groups.size() == 2:
			_eq(errs, (groups.values()[0] as Vector2).distance_to(groups.values()[1]) > 350.0, true, "two sides")
		var left: int = queued
		for i in 900:
			for e in r.enemies.duplicate():
				r._remove_enemy(e, false)
			_step(r, 0.1)
			left = r.wave_queue.size()
			if left == 0:
				break
		_eq(errs, [left, r.wave_out], [0, queued], "every soldier comes in")
	await _free(r)
	r = await _make_run("ep11_bachdang938")
	_wave(r, 1)
	_step(r, 1.0)
	_eq(errs, [r.wave_shape, r._free_entry()], ["one", false], "tide battles keep their fleets")
	await _free(r)
	main.free()


# ---------------------------------------------------------------- the pounce of a light soldier
func test_pounce_rules(errs: Array) -> void:
	_eq(errs, C.pounce_wind("easy") > C.pounce_wind("normal"), true, "easy: a longer warning")
	_eq(errs, C.pounce_wind("normal") >= 0.45, true, "time to see it")
	_eq(errs, C.pounce_wind("normal") > C.AIM_LOCK, true, "the aim locks before the leap")
	_eq(errs, [C.pounce_tokens("easy", false), C.pounce_tokens("normal", false), C.pounce_tokens("hard", false)], [1, 2, 3], "tokens")
	_eq(errs, C.pounce_tokens("hard", true), 1, "the very first wave teaches one at a time")


func test_pounce_in_battle(errs: Array) -> void:
	var r: Node = await _make_run("ep02_aduongvuong")
	r.boons = null
	r.squads = null
	r.rule = null
	r.terrain = null
	r.target = null
	r.army = null
	r.set_difficulty("normal")
	r.cycle = 1
	var e := _enemy(r, "light", Vector2(150, 0))
	e.spawn_t = 0.0
	e.max_hp = 500.0
	e.hp = 500.0
	r._update_enemies(0.02)
	_eq(errs, [e.wind_kind, e.wind_t > 0.0], ["charge", true], "plants and warns")
	var from: Vector2 = e.position
	for i in 10:
		r._update_enemies(0.02)
	_eq(errs, e.position.distance_to(from) < 1.0, true, "stands still while it warns")
	# aside in time: the leap goes past
	for i in 6:
		r._update_enemies(0.02)
	_eq(errs, e.wind_t <= C.AIM_LOCK, true, "locked")
	var hp: float = r.player.hp
	var home: Vector2 = r.player.position
	r.player.position += Vector2(0, 110)
	for i in 24:
		r._update_enemies(0.02)
	_eq(errs, r.player.hp, hp, "a sidestep avoids it")
	_eq(errs, from.distance_to(e.position) > 100.0, true, "it leapt")
	_eq(errs, e.is_open(), true, "open afterwards")
	var was: float = e.hp
	r._damage_enemy(e, 10.0, false, false, {"src": "arrow", "finisher": false, "dash_strike": false}, Vector2.RIGHT)
	_eq(errs, snappedf(was - e.hp, 0.01), snappedf(10.0 * C.RECOVER_MUL * float(r.dm["hero"]), 0.01), "takes more damage while open")
	# standing still: it hits; a finisher during the warning stops it
	for f in [false, true]:
		r.player.position = home
		r.player.hurt_cd = 0.0
		e.position = home + Vector2(150, 0)
		e.recover_t = 0.0
		e.lunge_t = 0.0
		e.slam_cd = 0.0
		e.knock = Vector2.ZERO
		r._pounce_t = 0.0
		hp = r.player.hp
		r._update_enemies(0.02)
		_eq(errs, e.wind_t > 0.0, true, "warns again")
		if f:
			r._damage_enemy(e, 1.0, false, false, {"src": "arrow", "finisher": true, "dash_strike": false}, Vector2.RIGHT)
			_eq(errs, e.wind_t, 0.0, "a finisher stops it")
		else:
			for i in 40:
				r._update_enemies(0.02)
			_eq(errs, r.player.hp < hp, true, "hits who stands still")
	# easy: one at a time
	r.set_difficulty("easy")
	for o in r.enemies.duplicate():
		r._remove_enemy(o, false)
	for i in 5:
		var o := _enemy(r, "light", Vector2.from_angle(i * 1.2) * 170.0)
		o.spawn_t = 0.0
	var most := 0
	for i in 100:
		r._update_enemies(0.02)
		most = maxi(most, r.enemies.filter(func(o): return o.wind_t > 0.0 or o.lunge_t > 0.0).size())
	_eq(errs, most, 1, "easy: one pounce at a time")
	await _free(r)


func _wave(r: Node, cycle: int, diff := "normal") -> void:
	for e in r.enemies.duplicate():
		r._remove_enemy(e, false)
	r.set_difficulty(diff)
	r.heat = 0
	r.helper = false
	r.bot = true  # no toasts without the main scene
	r.cycle = cycle
	r.boss_cycle = false
	r._queue_wave()
	r._hook("on_wave_start", [cycle])
	r.phase = "rise"
	r.phase_t = 0.0


func _step(r: Node, seconds: float) -> void:
	for i in int(round(seconds / 0.1)):
		r._update_phase(0.1)


## Episodes with a named ally (or a second wave part) toast through the main scene, which a script run does not have.
func _stub_main() -> Node:
	var s := GDScript.new()
	s.source_code = "extends Node\nfunc toast(_t, _c = null): pass\n"
	s.reload()
	var n: Node = s.new()
	root.add_child(n)
	root.get_node("Fx").set("main", n)
	return n


func test_ambush_not_capped(errs: Array) -> void:
	var main := _stub_main()
	var save: Node = root.get_node("Save")
	var was: Variant = save.get_v("low_fx", false)
	save.set_v("low_fx", true)
	var r: Node = await _make_run("ep20_taysonraygam")
	_wave(r, 2)
	var all: int = r.wave_queue.size()
	_step(r, 40.0)
	_eq(errs, all > 10 and r.enemies.size() == all, true, "the whole fleet comes (%d of %d)" % [r.enemies.size(), all])
	save.set_v("low_fx", was)
	r.free()
	main.free()


func test_wave_parts_in_battle(errs: Array) -> void:
	var main := _stub_main()
	var r: Node = await _make_run("ep02_aduongvuong")
	_wave(r, 1)  # spec 4 light, 3 archer, 1 heavy
	_eq(errs, r.wave_queue.count("light"), 14, "more light soldiers from wave 2")
	_eq(errs, r.wave_queue.size(), 18, "wave size")
	_step(r, 2.0)
	_eq(errs, r.enemies.size(), r.wave_ends[0], "opening only")
	var first: Vector2 = r.opening_entry
	var light: Node = null
	for e in r.enemies:
		if e.kind == "light" and e.foe == "" and not e.has_meta("champion") and not e.has_meta("officer"):
			light = e
	if light != null:  # land x0.8
		_eq(errs, is_equal_approx(light.max_hp, 26.0 * 0.8 * C.LIGHT_HP), true, "tougher (%s dm=%s k=%s)" % [light.max_hp, r.dm["hp"], r.light_hp_mul])
	_step(r, 8.0)
	_eq(errs, r.enemies.size(), r.wave_ends[1], "reinforcement within 8 s")
	while r.enemies.size() > 3:
		r._remove_enemy(r.enemies.back(), false)
	_step(r, 8.5)
	_eq(errs, [r.wave_queue.size(), r.enemies.size()], [0, 8], "final push")
	_eq(errs, r.part_entry.distance_to(first) > 350.0, true, "final push from a second entry")
	var champs := 0
	for e in r.enemies:
		champs += 1 if e.has_meta("champion") else 0
	if r.elites != null:
		_eq(errs, champs, 1, "one champion per split wave")
	_wave(r, 1)
	_step(r, 1.0)
	for e in r.enemies.duplicate():
		r._remove_enemy(e, false)
	_step(r, 1.0)
	_eq(errs, r.enemies.size() > 0, true, "an empty field is refilled within a second")
	_wave(r, 1)
	for i in 30:
		r.wave_queue.append("light")
	var most := 0
	for i in 900:
		r._update_phase(0.1)
		most = maxi(most, r.enemies.size())
	_eq(errs, most, C.WAVE_ALIVE_CAP, "no more than the cap on the field")
	await _free(r)
	main.free()


func test_wave_gentle(errs: Array) -> void:
	var main := _stub_main()
	var r: Node = await _make_run("ep02_aduongvuong")
	_wave(r, 1, "easy")
	_eq(errs, r.wave_queue.count("light"), 7, "easy: half as many light soldiers as on normal")
	_eq(errs, r.light_hp_mul, 1.0, "easy: full health")
	_wave(r, 0)
	_eq(errs, r.wave_queue.count("light"), 8, "first wave")
	_eq(errs, r.light_hp_mul, 1.0, "first wave: plain health")
	await _free(r)
	r = await _make_run()
	_wave(r, 0)
	_step(r, 0.3)
	_eq(errs, r.wave_ends, [4], "first battle, first wave: one body")
	_eq(errs, r.wave_shape, "one", "... from one side")
	_wave(r, 1)
	_eq(errs, r.wave_queue.count("light"), 14, "first battle: as many as elsewhere from wave 2")
	await _free(r)
	main.free()


func test_wave_tide_clear(errs: Array) -> void:
	var main := _stub_main()
	var r: Node = await _make_run("ep11_bachdang938")
	_wave(r, 0)
	r.phase_dur = r.RISE_TIME
	_step(r, 6.0)
	var next := ""   # what follows the rise: the river may be clear early, and the high water of such a wave is short
	for i in 40:
		for e in r.enemies.duplicate():
			r._remove_enemy(e, false)
		_step(r, 0.1)
		if next == "" and r.phase != "rise":
			next = r.phase
	_eq(errs, r.wave_queue.size(), 0, "every part came in within 4 s of a cleared river")
	_step(r, 1.0)
	_eq(errs, next if next != "" else r.phase, "high", "a cleared river brings the high tide")
	await _free(r)
	main.free()


## A soldier pinned on the way (the ep27 bank stall) wades through after 5 s; one that moves or waits does not.
func test_wade(errs: Array) -> void:
	var r: Node = load("res://src/game/run.gd").new()
	var e: Node2D = load("res://src/game/unit.gd").new()
	e.position = Vector2(1340, 118)
	var t := 0.0
	while t < 4.5:
		_eq(errs, r._wade(e, 0.1, 900.0, true), false, "not yet")
		t += 0.1
	for i in 10:
		r._wade(e, 0.1, 900.0, true)
	_eq(errs, r._wade(e, 0.1, 900.0, true), true, "pinned for 5 s: wades")
	e.wade_t = 0.0
	for i in 100:
		e.position.x -= 10.0
		_eq(errs, r._wade(e, 0.1, 900.0, true), false, "moving: never")
	for i in 100:
		_eq(errs, r._wade(e, 0.1, 900.0, false), false, "waiting on purpose: never")
	# a commander too wide for a gate stops to shoot now and then: that must not start his clock again (ep10 stood still for ever)
	e.is_boss = true
	e.pin_t = 0.0
	e.wade_t = 0.0
	var waded := false
	for i in 200:
		waded = waded or r._wade(e, 0.1, 900.0, i % 20 < 10)
	_eq(errs, waded, true, "a commander held at a gate wades although he stops to shoot")
	e.free()
	r.free()


# ---------------------------------------------------------------- shield bearer and charger
func test_guard_arc(errs: Array) -> void:
	for deg in [0.0, 59.0, -60.0, 60.0]:
		_eq(errs, C.in_front(0.0, Vector2.from_angle(deg_to_rad(deg))), true, "front %s" % deg)
	for deg in [61.0, -90.0, 180.0]:
		_eq(errs, C.in_front(0.0, Vector2.from_angle(deg_to_rad(deg))), false, "not front %s" % deg)
	_eq(errs, C.in_front(PI, Vector2.from_angle(-PI + 0.5)), true, "arc wraps round")
	for deg in [180.0, 121.0, -121.0]:
		_eq(errs, C.from_behind(0.0, Vector2.from_angle(deg_to_rad(deg))), true, "rear %s" % deg)
	_eq(errs, C.from_behind(0.0, Vector2.from_angle(deg_to_rad(100.0))), false, "a side hit is not a rear hit")
	_eq(errs, C.breaks_guard("arrow", false, false, false), false, "a plain front arrow")
	_eq(errs, C.breaks_guard("arrow", true, false, false), true, "finisher")
	_eq(errs, C.breaks_guard("melee", false, true, false), true, "dash strike")
	_eq(errs, C.breaks_guard("special", false, false, false), true, "special")
	_eq(errs, C.breaks_guard("arrow", false, false, true), true, "rear")
	_eq(errs, C.breaks_guard("stake", false, false, true), false, "not a hero blow")


func test_role_rules(errs: Array) -> void:
	_eq(errs, [C.wave_role(0), C.wave_role(1), C.wave_role(2), C.wave_role(3)], ["", "shield", "charger", "shield"], "one kind per wave from wave 2")
	for d in ["easy", "normal", "hard"]:
		var got := 0
		for n in 40:
			got += 1 if C.takes_role(n, d) else 0
		_eq(errs, got, C.tokens(d), "how many on " + d)
	_eq(errs, C.takes_role(0, "normal"), false, "never the first light soldier (the champion)")


func _role_enemy(r: Node, role: String, offset: Vector2) -> Node:
	var e := _enemy(r, "light", offset)
	e.foe = role
	e.heading = (r.player.position - e.position).angle()
	return e


func test_shield_in_battle(errs: Array) -> void:
	var r: Node = await _make_run()
	r.boons = null
	var e := _role_enemy(r, "shield", Vector2(200, 0))  # faces left, towards the hero
	var plain := {"src": "arrow", "finisher": false, "dash_strike": false}
	var full := 10.0 * float(r.dm["hero"])
	var hit := func(info: Dictionary, from: Vector2) -> float:
		var before: float = e.hp
		r._damage_enemy(e, 10.0, false, false, info, from)
		return before - e.hp
	_eq(errs, snappedf(hit.call(plain, Vector2.LEFT), 0.01), snappedf(full * 0.2, 0.01), "front arrow: 20%")
	_eq(errs, snappedf(hit.call(plain, Vector2.DOWN), 0.01), snappedf(full, 0.01), "side arrow: full")
	_eq(errs, e.guard_t, 0.0, "guard still up")
	_eq(errs, snappedf(hit.call({"src": "melee"}, Vector2.LEFT), 0.01), snappedf(full, 0.01), "an oar is not an arrow")
	_eq(errs, snappedf(hit.call(plain, Vector2.RIGHT), 0.01), snappedf(full, 0.01), "rear: full")
	_eq(errs, e.guard_t, C.GUARD_BREAK, "rear breaks the guard")
	_eq(errs, snappedf(hit.call(plain, Vector2.LEFT), 0.01), snappedf(full, 0.01), "broken: front arrow full")
	for i in 19:
		r._update_enemies(0.1)
	_eq(errs, e.guard_t > 0.0, true, "still broken at 1.9 s")
	r._update_enemies(0.15)
	_eq(errs, e.guard_t <= 0.0, true, "up again after 2 s")
	hit.call({"src": "arrow", "finisher": true}, Vector2.from_angle(e.heading))
	_eq(errs, e.guard_t, C.GUARD_BREAK, "finisher breaks it")
	# it turns towards the hero slowly: dashing behind it works
	e.position = r.player.position + Vector2(300, 0)
	e.knock = Vector2.ZERO
	e.stagger_t = 0.0
	e.heading = 0.0
	r._update_enemies(0.1)
	_eq(errs, snappedf(absf(angle_difference(0.0, e.heading)), 0.01), snappedf(C.SHIELD_TURN * 0.1, 0.01), "turn rate")
	await _free(r)


func test_charger_timing(errs: Array) -> void:
	var r: Node = await _make_run()
	r.boons = null
	r.squads = null
	r.army = null
	var e := _role_enemy(r, "charger", Vector2(180, 0))
	var other := _role_enemy(r, "charger", Vector2(-180, 0))
	var third := _role_enemy(r, "charger", Vector2(0, 180))
	r.set_difficulty("normal")
	r._update_enemies(0.05)
	var winding: Array = r.enemies.filter(func(u): return u.wind_t > 0.0)
	_eq(errs, winding.size(), C.tokens("normal"), "chargers take attack tokens")
	_eq(errs, e.wind_kind, "charge", "line warning")
	var start: Vector2 = e.position
	r.player.immune_t = 99.0
	for i in 11:
		r._update_enemies(0.05)
	_eq(errs, e.wind_t > 0.0 and e.lunge_t == 0.0, true, "still warning at 0.55 s")
	_eq(errs, e.position.distance_to(start) < 10.0, true, "planted during the warning")
	r._update_enemies(0.05)
	r._update_enemies(0.05)
	_eq(errs, e.lunge_t > 0.0, true, "lunging after 0.6 s")
	for i in 7:
		r._update_enemies(0.05)
	_eq(errs, e.lunge_t, 0.0, "lunge over after 0.3 s")
	_eq(errs, e.recover_t > 0.0, true, "recovering")
	var went: float = e.position.distance_to(start)
	_eq(errs, went > 200.0 and went < 300.0, true, "lunge length %s" % went)
	var before: float = e.hp
	r._damage_enemy(e, 10.0, true)
	_eq(errs, snappedf(before - e.hp, 0.01), snappedf(10.0 * C.RECOVER_MUL * float(r.dm["ally"]), 0.01), "+50% while recovering")
	for i in 22:
		r._update_enemies(0.05)
	_eq(errs, e.recover_t <= 0.0, true, "recovered after 1 s")
	_eq(errs, e.wind_t, 0.0, "cooling down")
	# a blow during the warning interrupts it
	third.slam_cd = 0.0
	third.position = r.player.position + Vector2(0, 150)
	other.slam_cd = 99.0
	e.slam_cd = 99.0
	for i in 40:
		r._update_enemies(0.05)
		if third.wind_t > 0.0:
			break
	_eq(errs, third.wind_t > 0.0, true, "third charger gets its turn")
	r._damage_enemy(third, 1.0, false, false, {"src": "melee"})
	r._update_enemies(0.05)
	_eq(errs, [third.wind_t, third.lunge_t], [0.0, 0.0], "interrupted")
	await _free(r)


func test_roles_in_waves(errs: Array) -> void:
	var main := _stub_main()
	var r: Node = await _make_run("ep02_aduongvuong")
	for c in [0, 1, 2]:
		_wave(r, c)
		_step(r, 60.0)
		var roles := {}
		for e in r.enemies:
			if e.foe != "":
				roles[e.foe] = int(roles.get(e.foe, 0)) + 1
				_eq(errs, e.kind, "light", "a role is a light soldier")
		_eq(errs, roles.keys(), [] if c == 0 else [C.wave_role(c)], "wave %d" % (c + 1))
		if c > 0:
			_eq(errs, int(roles.values()[0]) <= C.tokens("normal") if not roles.is_empty() else false, true, "a few only")
	await _free(r)
	r = await _make_run()
	_wave(r, 1)
	_eq(errs, r.wave_role, "", "none in the first battle")
	await _free(r)
	main.free()
