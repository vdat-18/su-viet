extends SceneTree
## Headless tests for champion enemies (src/game/elites.gd, src/data/ui/elites.json) against a stand-in battle.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/elite_tests.gd --quit-after 3000

const FAKE_RUN := """
extends Node2D
const HELPER_DMG := 0.8
var boss_only := false
var boss_cycle := false
var diff := "normal"
var enemies: Array = []
var player = null
var boons = null
var coop = null
var helper := false
var dm := {"damage": 1.0}
var hurt := 0.0
var rule = null
var terrain = null
var W := 1000.0
var H := 600.0
var WW := 2000.0
var WH := 1200.0
func _hurt_player(d, _s = null): hurt += d
func _float_text(_p, _t, _c, _b = false): pass
func _particle(_p, _c, _n): pass
"""
const FAKE_BOONS := "extends RefCounted\nvar rerolls_left := 0\n"

var E: GDScript
var U: GDScript
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	E = load("res://src/game/elites.gd")
	U = load("res://src/game/unit.gd")
	for t: Callable in [test_one_per_eligible_wave, test_guarded_swift, test_drummer, test_firebrand, test_reward, test_two_players, test_ambush_gates, test_strings]:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _script(src: String) -> GDScript:
	var s := GDScript.new()
	s.source_code = src
	s.reload()
	return s


func _make() -> Array:
	var run = _script(FAKE_RUN).new()
	root.add_child(run)
	run.player = _unit(run, "player", Vector2.ZERO)
	run.enemies.clear()
	var el = E.new()
	el.run = run
	run.add_child(el)
	el.setup(run)
	return [run, el]


func _unit(run, kind: String, at: Vector2):
	var u = U.new()
	u.kind = kind
	u.position = at
	u.hp = 100.0
	u.max_hp = 100.0
	u.speed = 100.0
	run.add_child(u)
	run.enemies.append(u)
	return u


func test_one_per_eligible_wave() -> Array:
	var e: Array = []
	for diff in ["easy", "normal", "hard", "hero"]:
		for mode in ["", "boss_only", "boss_cycle"]:
			var m := _make()
			var run = m[0]
			var el = m[1]
			run.diff = diff
			run.boss_only = mode == "boss_only"
			run.boss_cycle = mode == "boss_cycle"
			var last := ""
			for cycle in 6:
				el.on_wave_start(cycle)
				var n := 0
				for i in 5:
					var u = _unit(run, "light", Vector2(i * 50, 0))
					el.on_spawn(u)
					if u.has_meta("champion"):
						n += 1
						if not is_equal_approx(u.max_hp, 250.0) or u.hp != u.max_hp:
							e.append("champion hp %s" % u.max_hp)
						if str(u.get_meta("champion")) == last:
							e.append("same affix twice in a row")
						last = str(u.get_meta("champion"))
				var want := 1 if mode == "" and cycle >= 1 and not (diff == "easy" and cycle == 1) else 0
				if n != want:
					e.append("%s %s wave %d: %d champions" % [diff, mode, cycle + 1, n])
			run.free()
	var m2 := _make()
	m2[1].on_wave_start(2)
	var boss = _unit(m2[0], "boss", Vector2.ZERO)
	boss.is_boss = true
	m2[1].on_spawn(boss)
	if boss.has_meta("champion") or not m2[1].pending:
		e.append("a boss must not become the champion")
	m2[0].free()
	var m3 := _make()
	for cycle in range(1, 40):
		m3[1].on_wave_start(cycle)
		var ship = _unit(m3[0], "heavy", Vector2.ZERO)
		ship.armor = 0.75
		m3[1].on_spawn(ship)
		if str(ship.get_meta("champion", "")) == "guarded":
			e.append("an armoured ship must not get the armour affix")
			break
	m3[0].free()
	return e


func test_guarded_swift() -> Array:
	var e: Array = []
	var m := _make()
	var g = _unit(m[0], "heavy", Vector2.ZERO)
	m[1].promote(g, "guarded")
	if not is_equal_approx(g.armor, 0.5) or g.speed != 100.0:
		e.append("guarded")
	var tide = _unit(m[0], "heavy", Vector2.ZERO)
	tide.armor = 0.75
	m[1].promote(tide, "guarded")
	if not is_equal_approx(tide.armor, 0.75):
		e.append("guarded must not lower armour")
	var s = _unit(m[0], "light", Vector2.ZERO)
	m[1].promote(s, "swift")
	if not is_equal_approx(s.speed, 145.0) or s.armor != 0.0:
		e.append("swift")
	m[0].free()
	return e


func test_drummer() -> Array:
	var e: Array = []
	var m := _make()
	var d = _unit(m[0], "light", Vector2.ZERO)
	var near = _unit(m[0], "light", Vector2(100, 0))
	var far = _unit(m[0], "light", Vector2(900, 0))
	m[1].promote(d, "drummer")
	m[1].update(0.1)
	m[1].update(0.1)
	if not is_equal_approx(near.speed, 125.0) or far.speed != 100.0 or d.speed != 100.0:
		e.append("drum boost %s %s %s" % [near.speed, far.speed, d.speed])
	near.position = Vector2(900, 0)
	m[1].update(0.1)
	if near.speed != 100.0:
		e.append("boost kept out of range")
	near.position = Vector2(100, 0)
	m[1].update(0.1)
	d.hp = 0.0
	m[1].update(0.1)
	if near.speed != 100.0 or m[1].champ != null:
		e.append("boost kept after the drummer fell")
	m[0].free()
	return e


func test_firebrand() -> Array:
	var e: Array = []
	var m := _make()
	var run = m[0]
	var el = m[1]
	var f = _unit(run, "archer", Vector2(200, 0))
	el.promote(f, "firebrand")
	el.update(2.1)
	if el.fire_t <= 0.0 or run.hurt != 0.0:
		e.append("the circle must be warned before it burns")
	el.update(E.FIRE_WARN + 0.1)
	if not is_equal_approx(run.hurt, E.FIRE_DMG):
		e.append("standing in the circle burns: %s" % run.hurt)
	el.update(E.FIRE_EVERY)
	run.player.position = Vector2(0, 300)
	el.update(E.FIRE_WARN + 0.1)
	if not is_equal_approx(run.hurt, E.FIRE_DMG):
		e.append("leaving the circle avoids it")
	el.update(E.FIRE_EVERY)
	el.on_kill(f)
	el.update(E.FIRE_WARN + 0.1)
	if el.fire_t != 0.0 or not is_equal_approx(run.hurt, E.FIRE_DMG):
		e.append("killing the champion cancels the circle")
	run.free()
	return e


func test_ambush_gates() -> Array:
	var e: Array = []
	var m := _make()
	var run = m[0]
	var el = m[1]
	var rule = _script("extends RefCounted\nvar state := \"march\"\nvar alert := false\nfunc _alerted(_e): return alert\n").new()
	var terrain = _script("extends RefCounted\nfunc is_hidden(_p): return true\n").new()
	run.rule = rule
	var f = _unit(run, "archer", Vector2(300, 0))
	f.set_meta("chl_hp", f.hp)
	el.promote(f, "firebrand")
	if f.get_meta("chl_hp") != f.hp:
		e.append("chl_hp must follow the champion's health")
	el.update(2.1)
	if el.fire_t != 0.0:
		e.append("an unalerted column must not fire")
	rule.alert = true
	run.terrain = terrain
	el.update(0.1)
	if el.fire_t != 0.0:
		e.append("a hidden hero must not be fired on")
	f.position = Vector2(200, 0)
	el.update(0.1)
	if el.fire_t <= 0.0:
		e.append("close and alerted: fires")
	run.free()
	return e


func test_reward() -> Array:
	var e: Array = []
	var boons = _script(FAKE_BOONS).new()
	for c in [[100.0, true, 100.0, 1], [50.0, true, 75.0, 0], [90.0, false, 100.0, 0], [0.0, false, 0.0, 0]]:
		var m := _make()
		var run = m[0]
		boons.rerolls_left = 0
		run.boons = boons if c[1] else null
		run.player.hp = c[0]
		var u = _unit(run, "light", Vector2.ZERO)
		m[1].promote(u, "swift")
		m[1].on_kill(_unit(run, "light", Vector2.ZERO))
		if run.player.hp != c[0] or boons.rerolls_left != 0:
			e.append("only the champion's kill pays")
		m[1].on_kill(u)
		m[1].on_kill(u)
		if run.player.hp != c[2] or boons.rerolls_left != c[3]:
			e.append("case %s: hp %s rerolls %d" % [c, run.player.hp, boons.rerolls_left])
		run.free()
	return e


func test_two_players() -> Array:
	var e: Array = []
	var co = _script("extends RefCounted\nvar unit = null\nvar hurts := 0.0\nfunc hurt(d): hurts += d\n").new()
	var boons = _script(FAKE_BOONS).new()
	# [P1 hp, P2 hp, boons on, P1 after, P2 after, rerolls]
	for c in [[40.0, 40.0, false, 65.0, 65.0, 0], [100.0, 40.0, true, 100.0, 65.0, 0], [0.0, 40.0, true, 0.0, 65.0, 0],
			[40.0, 0.0, false, 65.0, 0.0, 0], [100.0, 90.0, true, 100.0, 90.0, 1], [0.0, 90.0, true, 0.0, 90.0, 1]]:
		var m := _make()
		var run = m[0]
		boons.rerolls_left = 0
		run.boons = boons if c[2] else null
		co.unit = _unit(run, "player2", Vector2(50, 0))
		run.coop = co
		run.player.hp = c[0]
		co.unit.hp = c[1]
		m[1]._reward(Vector2.ZERO)
		if run.player.hp != c[3] or co.unit.hp != c[4] or boons.rerolls_left != c[5]:
			e.append("case %s: %s %s %d" % [c, run.player.hp, co.unit.hp, boons.rerolls_left])
		run.free()
	var m2 := _make()
	var run2 = m2[0]
	var el = m2[1]
	co.unit = _unit(run2, "player2", Vector2(1000, 0))
	run2.coop = co
	var f = _unit(run2, "archer", Vector2(800, 0))
	el.promote(f, "firebrand")
	el.update(2.1)
	if el.fire_t <= 0.0 or el.fire_at != co.unit.position:
		e.append("the circle goes for the nearer hero, player 2")
	el.update(E.FIRE_WARN + 0.1)
	if not is_equal_approx(co.hurts, E.FIRE_DMG) or run2.hurt != 0.0:
		e.append("player 2 burns: %s %s" % [co.hurts, run2.hurt])
	f.position = Vector2(100, 0)
	run2.player.hp = 0.0
	f.position = Vector2(600, 0)
	el.update(E.FIRE_EVERY)
	if el.fire_at != co.unit.position:
		e.append("a downed player 1 is not aimed at")
	run2.free()
	return e


func test_strings() -> Array:
	var e: Array = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/elites.json"))
	for id in E.AFFIXES:
		if not data.has("el_" + id):
			e.append("no label for " + id)
	for k in data:
		if str(data[k].get("vi", "")) == "" or str(data[k].get("en", "")) == "":
			e.append(k + " lacks vi/en")
	return e
