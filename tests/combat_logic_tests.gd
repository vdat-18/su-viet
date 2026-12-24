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
			test_touch_gate, test_slam_scales, test_results_guard]:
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
	_eq(errs, C.meter_add(10.0, float(C.GAIN["kill"])), 18.0, "kill")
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
	_eq(errs, r.meter, 22.0, "hit + kill")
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
