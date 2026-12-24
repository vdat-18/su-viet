extends SceneTree
## Headless tests for the flagship boss fight (src/core/boss_moves.gd, src/game/flagship_boss.gd, bosses.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/boss_moves_tests.gd --quit-after 3000
## The battle is a stand-in object: no save file is read or written by these tests.

const STUB := """extends Node
const W := 1280.0
const H := 720.0
var WW := 1280.0
var WH := 720.0
var ep := {}
var mode := {}
var tide_mode := true
var land := false
var weapon := ""
var rule: Node = null
var coop: Node = null
var terrain: Node = null
var diff := "normal"
var dm := {"speed": 1.0, "damage": 1.0}
var helper := false
var boss: Unit = null
var player: Unit
var enemies: Array = []
var stakes: Array = []
var tide := 0.5
var phase := "prep"
var boss_cycle := true
var stakes_left := 0
var ui: Control = null
var bot := false
var hud_boss: ProgressBar = null
var time_total := 0.0
var bark_panel: Control = null
var shots := 0
var impales := 0
var hurts := 0
var banners: Array = []
func _stake_cap(): return 8
func _impale(e, _s):
	impales += 1
	e.stuck_t = 5.0
func _enemy_shot(_e, _at, _n, _off, _dmg, _spd = 330.0): shots += 1
func _hurt_player(_d, _s = null): hurts += 1
func _spawn(_k, _at = Vector2.INF): pass
func _float_text(_p, _t, _c): pass
func _particle(_p, _c, _n): pass
func _show_banner(t, _s): banners.append(t)
func _clamp_to_water(_u): pass
func _bank_top(): return 100.0
func _bank_bot(): return 620.0
"""

const LAND := ["ep16_diephong_mongnguyen", "ep18_lamson1418", "ep21_quangtrung1789"]
const SMALL := ["ep00_tiensu_dongson", "ep02_aduongvuong", "ep05_batrieu", "ep10_duongdinhnghe931",
	"ep12_dinhbolinh", "ep13_lehoan981", "ep19c_namtien"]

var M: GDScript
var Boss: GDScript
var Stub: GDScript
var U: GDScript
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	M = load("res://src/core/boss_moves.gd")
	Boss = load("res://src/game/flagship_boss.gd")
	U = load("res://src/game/unit.gd")
	if not Boss.can_instantiate():
		print("---- 0 passed, 1 fail: flagship_boss.gd does not compile")
		quit(1)
		return
	Stub = GDScript.new()
	Stub.source_code = STUB
	Stub.reload()
	var tests: Array[Callable] = [test_thresholds, test_gate_pure, test_no_repeat, test_warnings, test_gaps_and_stuck,
		test_move_sets, test_burst_gap, test_active_only_listed_episodes, test_land_fights, test_small_fights, test_land_second_hero, test_weapon_hp, test_hp_and_gate_module, test_cycle_and_retreat,
		test_stakes_guarantee, test_ram_into_stake, test_snagged_is_not_idle, test_fight_runs, test_opening, test_phase_ticks, test_strings_and_data]
	for c in tests:
		var errs: Array = c.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [c.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % c.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _fight(ep_id: String) -> Array:  # [run, module, ship]
	var run: Node = Stub.new()
	root.add_child(run)
	if LAND.has(ep_id) or SMALL.has(ep_id):
		run.tide_mode = false
		run.land = true
	var hp := 650.0 if ep_id == "ep11_bachdang938" else 700.0
	run.ep = {"id": ep_id}
	run.mode = {"boss": {"hp": hp}}
	run.player = U.new()
	run.player.radius = 22.0
	run.player.position = Vector2(400, 360)
	run.add_child(run.player)
	var mod: Node2D = Boss.new()
	mod.run = run
	run.add_child(mod)
	mod.setup(run)
	var e = U.new()
	e.team = 1
	e.is_boss = true
	e.max_hp = hp
	e.hp = hp
	e.radius = 62.0
	e.speed = 80.0
	e.armor = 0.8
	e.position = Vector2(900, 360)
	run.add_child(e)
	run.boss = e
	run.enemies = [e]
	mod.on_spawn(e)
	return [run, mod, e]


## One frame in run.gd's order: module update, then the stuck timer / think and movement.
func _step(run: Node, mod: Node2D, e, dt: float) -> void:
	mod.update(dt)
	if run.boss == null:
		return
	if e.is_stuck():
		e.stuck_t -= dt
		e.vel = Vector2.ZERO
		if e.stuck_t <= 0.0:
			e.immune_t = 5.0
	else:
		e.immune_t = maxf(0.0, e.immune_t - dt)
		e.vel = mod.think(e, dt, run.player)
		e.position += e.vel * dt
		e.position = e.position.clamp(Vector2(30, 160), Vector2(1400, 560))


func test_weapon_hp() -> Array:
	var cfg := {"weapon_hp": {"giao": 1.5}}
	if M.hp_mul(cfg, "giao", false) != 1.5 or M.hp_mul(cfg, "cung", false) != 1.0 or not is_equal_approx(M.hp_mul(cfg, "giao", true), 1.5 * M.EASY_HP):
		return ["hp_mul"]
	return []


## Land commanders: no tide, no stakes; charge and sweep, three phases, the chronicle outcome.
func test_land_fights() -> Array:
	var e: Array = []
	for id in LAND:
		var f := _fight(id)
		var run: Node = f[0]
		var mod: Node2D = f[1]
		var ship: Node2D = f[2]
		ship.armor = 0.0
		run.stakes_left = 0
		if not mod.active() or mod.phase_seconds("ebb", 22.0) != 22.0:
			e.append(id + " not active or timing changed")
		var seen := {}
		for i in 12000:
			run.player.position = ship.position + Vector2.from_angle(i * 0.004) * 200.0
			_step(run, mod, ship, 0.05)
			seen[mod.move] = true
			if i % 10 == 9:
				ship.hp -= mod.clamp_damage(ship, 8.0)
			if ship.hp <= 0.0:
				break
		if ship.hp > 0.0 or mod.phase != 3 or not (seen.has("sweep") and seen.has("ram") and seen.has("burst")):
			e.append("%s phase %d hp %s moves %s" % [id, mod.phase, ship.hp, seen.keys()])
		if run.stakes_left != 0 or run.impales != 0 or run.hurts == 0:
			e.append("%s stakes %d impales %d hurts %d" % [id, run.stakes_left, run.impales, run.hurts])
		mod.on_kill(ship, false)
		var fled: bool = id == "ep21_quangtrung1789"
		if mod._fled != fled or str(run.banners.back()) != root.get_node("Loc").t("bm_fled" if fled else "bm_slain"):
			e.append("%s ending %s" % [id, run.banners.back()])
		run.free()
	return e


## The smaller land fights: only their listed moves, three phases, a "defeated" ending that claims no fate.
func test_small_fights() -> Array:
	var e: Array = []
	var loc: Node = root.get_node("Loc")
	for id in SMALL:
		var tiger: bool = id in ["ep00_tiensu_dongson", "ep19c_namtien"]
		var f := _fight(id)
		var run: Node = f[0]
		var mod: Node2D = f[1]
		var ship: Node2D = f[2]
		ship.armor = 0.0
		if not mod.active():
			e.append(id + " not active")
		var man = U.new()  # one soldier left alive: the drum needs someone to call to
		run.add_child(man)
		run.enemies.append(man)
		var seen := {}
		for i in 12000:
			run.player.position = ship.position + Vector2.from_angle(i * 0.004) * (200.0 if i % 400 < 200 else 450.0)
			_step(run, mod, ship, 0.05)
			if mod.move != "":
				seen[mod.move] = true
			if mod.phase == 1 and mod.move in ["drum", "escort"]:
				e.append(id + " drum or escort in phase 1")
				break
			if i % 10 == 9:
				ship.hp -= mod.clamp_damage(ship, 8.0)
			if ship.hp <= 0.0:
				break
		var want: Array = ["ram", "sweep"] if tiger else ["drum", "escort", "volley"]
		var got := seen.keys()
		got.sort()
		if ship.hp > 0.0 or mod.phase != 3 or got != want:
			e.append("%s phase %d hp %s moves %s" % [id, mod.phase, ship.hp, got])
		var voice := "bm_beast_phase" if tiger else "bm_general_phase"
		if run.banners != [loc.t(voice + "2"), loc.t(voice + "3")]:
			e.append("%s phase banners %s" % [id, run.banners])
		mod.on_kill(ship, false)
		if str(run.banners.back()) != loc.t("bm_defeated") or mod._cap_t > 0.0 or mod._fled:
			e.append("%s ending %s" % [id, run.banners.back()])
		run.free()
	return e


## Two heroes: the commander fights hero 2 too, and sweep / rain hit whoever stands in them.
func test_land_second_hero() -> Array:
	var e: Array = []
	var f := _fight(LAND[0])
	var run: Node = f[0]
	var mod: Node2D = f[1]
	var ship: Node2D = f[2]
	var s := GDScript.new()
	s.source_code = "extends Node\nvar unit: Unit\nvar hits := 0\nfunc hurt(_d): hits += 1\n"
	s.reload()
	var coop: Node = s.new()
	coop.unit = U.new()
	coop.unit.radius = 22.0
	coop.unit.position = ship.position + Vector2(-200, 0)
	coop.add_child(coop.unit)
	run.add_child(coop)
	run.coop = coop
	run.player.position = ship.position + Vector2(-900, 0)
	mod.t = 0.0
	mod.think(ship, 0.05, coop.unit)
	if mod.state != "warn":
		e.append("no move against hero 2")
	coop.unit.position = ship.position + Vector2(-60, 0)
	mod.move = "sweep"
	mod._start_act(ship)
	mod.move = "rain"
	mod.rain[0] = coop.unit.position
	for i in range(1, mod.rain.size()):
		mod.rain[i] = Vector2(-999, -999)
	mod._start_act(ship)
	if coop.hits != 2 or run.hurts != 0:
		e.append("hero 2 hits %d, hero 1 %d" % [coop.hits, run.hurts])
	run.free()
	return e


func test_thresholds() -> Array:
	var e: Array = []
	if M.phase_for(1.0) != 1 or M.phase_for(0.67) != 1 or M.phase_for(0.66) != 2 or M.phase_for(0.34) != 2 or M.phase_for(0.33) != 3 or M.phase_for(0.0) != 3:
		e.append("phase_for wrong at the edges")
	if not is_equal_approx(M.floor_for(1, 900.0), 594.0) or not is_equal_approx(M.floor_for(2, 900.0), 297.0) or M.floor_for(3, 900.0) != 0.0:
		e.append("floor_for wrong")
	return e


func test_gate_pure() -> Array:
	var e: Array = []
	var a: Dictionary = M.gate(900.0, 900.0, 1, 5000.0)
	var b: Dictionary = M.gate(594.0, 900.0, 2, 5000.0)
	var c: Dictionary = M.gate(297.0, 900.0, 3, 5000.0)
	if not a["reached"] or not is_equal_approx(a["dmg"], 306.0):
		e.append("first gate: %s" % a)
	if not b["reached"] or not is_equal_approx(b["dmg"], 297.0):
		e.append("second gate: %s" % b)
	if c["reached"] or c["dmg"] != 5000.0:
		e.append("the last phase must not be gated")
	if M.gate(900.0, 900.0, 1, 10.0)["dmg"] != 10.0:
		e.append("a small hit was changed")
	return e


func test_no_repeat() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var last := ""
	for i in 3000:
		var m: String = M.pick(rng, 1 + i % 3, rng.randf() * 600.0, last, 1 + i % 2, true, true)
		if m == last:
			return ["repeated " + m]
		last = m
	return []


func test_warnings() -> Array:
	var e: Array = []
	for m in M.TIMES:
		if M.warn_time(m, false) < 0.7:
			e.append(m + " warns under 0.7 s")
		if not is_equal_approx(M.warn_time(m, true), M.warn_time(m, false) * 1.3):
			e.append(m + " easy warning is not x1.3")
	return e


func test_gaps_and_stuck() -> Array:
	var e: Array = []
	if [M.gap(1), M.gap(2), M.gap(3)] != [1.4, 1.1, 0.8]:
		e.append("gaps")
	if [M.stuck_seconds(1), M.stuck_seconds(2), M.stuck_seconds(3)] != [5.0, 5.0, 6.0]:
		e.append("stuck seconds")
	return e


func test_move_sets() -> Array:
	var e: Array = []
	var p1: Dictionary = M.weights(1, 500.0, 2, true, true)
	if p1.has("rain") or p1.has("escort") or p1.has("drum") or p1.has("burst"):
		e.append("Hongcao phase 1: %s" % [p1.keys()])
	if not M.weights(1, 500.0, 1, true, true).has("rain"):
		e.append("Omar has rain from phase 1")
	var p2: Dictionary = M.weights(2, 500.0, 2, true, true)
	if not (p2.has("rain") and p2.has("escort") and p2.has("drum")) or p2.has("burst"):
		e.append("phase 2: %s" % [p2.keys()])
	if not M.weights(3, 500.0, 2, false, false).has("burst"):
		e.append("phase 3 has no burst")
	var far: Dictionary = M.weights(1, 400.0, 2, false, false)
	if far["ram"] <= far["volley"]:
		e.append("ram not preferred when far")
	return e


func test_burst_gap() -> Array:
	for i in M.BURST_BOLTS:
		var off: float = absf(angle_difference(1.0, M.burst_angle(1.0, i)))
		if off < deg_to_rad(30.0) - 0.001:
			return ["bolt %d flies into the safe gap" % i]
	return []


func test_active_only_listed_episodes() -> Array:
	var e: Array = []
	for id in ["ep11_bachdang938", "ep17_bachdang1288", "ep07_maithucloan_phunghung", "ep15_lythuongkiet1077"]:
		var f := _fight(id)
		var want: bool = id.contains("bachdang")
		if f[1].active() != want or f[1].owns(f[2]) != want:
			e.append("%s active=%s" % [id, f[1].active()])
		if not want and (f[2].max_hp != 700.0 or f[1].clamp_damage(f[2], 9999.0) != 9999.0 or f[1].stuck_time(f[2], 8.0) != 8.0
				or not f[1].allow_retreat(f[2]) or f[1].phase_seconds("ebb", 22.0) != 22.0):
			e.append(id + " was changed by the module")
		f[0].free()
	return e


func test_hp_and_gate_module() -> Array:
	var e: Array = []
	for pair in [["ep11_bachdang938", 2200.0], ["ep17_bachdang1288", 2400.0]]:
		var f := _fight(pair[0])
		var mod: Node2D = f[1]
		var ship: Node2D = f[2]
		var full: float = pair[1]
		if not is_equal_approx(ship.max_hp, full) or not is_equal_approx(ship.hp, full):
			e.append("%s hp %s" % [pair[0], ship.max_hp])
		ship.stuck_t = 5.0
		ship.hp -= mod.clamp_damage(ship, 99999.0)
		if not is_equal_approx(ship.hp, full * 0.66):
			e.append("first huge hit left %s" % ship.hp)
		if mod.clamp_damage(ship, 99999.0) != 0.0:
			e.append("no invulnerability after the gate")
		mod.update(0.05)
		if ship.stuck_t > 0.0 or ship.immune_t < 2.9:
			e.append("the gate did not free the ship")
		mod.update(1.6)
		ship.hp -= mod.clamp_damage(ship, 99999.0)
		if not is_equal_approx(ship.hp, full * 0.33):
			e.append("second huge hit left %s" % ship.hp)
		mod.update(1.6)
		if mod.clamp_damage(ship, 99999.0) != 99999.0:
			e.append("the last phase cannot be finished")
		f[0].free()
	return e


func test_cycle_and_retreat() -> Array:
	var e: Array = []
	var f := _fight("ep17_bachdang1288")
	var mod: Node2D = f[1]
	var got := [mod.phase_seconds("prep", 16.0), mod.phase_seconds("rise", 20.0), mod.phase_seconds("high", 5.0), mod.phase_seconds("ebb", 22.0)]
	if got != [8.0, 10.0, 4.0, 30.0]:
		e.append("boss cycle %s" % [got])
	if mod.allow_retreat(f[2]):
		e.append("the flagship may retreat")
	f[0].boss = null
	if mod.phase_seconds("prep", 16.0) != 16.0:
		e.append("timing changed with no boss alive")
	f[0].free()
	return e


func test_stakes_guarantee() -> Array:
	var f := _fight("ep11_bachdang938")
	f[0].stakes_left = 1
	f[1].update(0.016)
	var n: int = f[0].stakes_left
	f[0].free()
	return [] if n == 6 else ["stakes in hand %d" % n]


func test_ram_into_stake() -> Array:
	var e: Array = []
	var f := _fight("ep11_bachdang938")
	var run: Node = f[0]
	var mod: Node2D = f[1]
	var ship: Node2D = f[2]
	var stake := Node2D.new()
	stake.position = Vector2(650, 360)
	run.add_child(stake)
	run.stakes = [stake]
	mod.move = "ram"
	mod.aim = Vector2.LEFT
	mod.state = "warn"
	mod.t = 0.05
	mod.t_full = 1.0
	run.tide = 0.9
	for i in 30:
		_step(run, mod, ship, 0.05)
	if run.impales != 0:
		e.append("snagged at high tide")
	ship.position = Vector2(900, 360)
	mod.move = "ram"
	mod.aim = Vector2.LEFT
	mod.state = "warn"
	mod.t = 0.05
	run.tide = 0.5
	for i in 6:
		_step(run, mod, ship, 0.13)  # fast-forwarded frames must not jump over the stake
	if run.impales != 1 or mod.windows != 1:
		e.append("ram did not snag: impales=%d windows=%d" % [run.impales, mod.windows])
	run.free()
	return e


func test_snagged_is_not_idle() -> Array:
	var f := _fight("ep11_bachdang938")
	f[2].stuck_t = 5.0
	for i in 100:
		_step(f[0], f[1], f[2], 0.05)
	var n: int = f[0].shots
	f[0].free()
	return [] if n >= 28 else ["only %d bolts in a 5 s window" % n]


## Both fights played through all three phases with a stand-in hero.
func test_fight_runs() -> Array:
	var e: Array = []
	for id in ["ep11_bachdang938", "ep17_bachdang1288"]:
		var f := _fight(id)
		var run: Node = f[0]
		var mod: Node2D = f[1]
		var ship: Node2D = f[2]
		var seen := {}
		for i in 12000:
			_step(run, mod, ship, 0.05)
			seen[mod.move] = true
			run.player.position = Vector2(300 + 200 * sin(i * 0.01), 360 + 120 * cos(i * 0.013))
			if i % 10 == 9:
				ship.hp -= mod.clamp_damage(ship, 3.0)
			if ship.hp <= 0.0:
				break
		if mod.phase != 3 or ship.hp > 0.0:
			e.append("%s stopped in phase %d with %s hp" % [id, mod.phase, ship.hp])
		if not (seen.has("ram") and seen.has("volley") and seen.has("burst") and seen.has("rain")):
			e.append("%s moves seen %s" % [id, seen.keys()])
		if run.banners.size() != 2:
			e.append("%s phase banners %s" % [id, run.banners])
		mod.on_kill(ship, false)
		var captured: bool = id == "ep17_bachdang1288"
		if (mod._cap_t > 0.0) != captured:
			e.append(id + " capture picture wrong")
		var last := str(run.banners.back())
		var loc: Node = root.get_node("Loc")
		if last != loc.t("bm_captured" if captured else "bm_slain"):
			e.append("%s defeat banner %s" % [id, last])
		run.free()
	return e


func test_opening() -> Array:
	var e: Array = []
	var f := _fight("ep11_bachdang938")
	var mod: Node2D = f[1]
	var ship: Node2D = f[2]
	for m in M.TIMES:
		mod.move = m
		mod.state = "act"
		mod.ram_n = 0
		mod._end_act(ship)
		if mod.opening() != (M.recover_time(m) >= 0.8 - 0.001) or (mod.opening() and not mod.overlay_active()):
			e.append("opening after " + m)
		if not is_equal_approx(mod.t, M.recover_time(m)):
			e.append("rest time changed after " + m)
	mod.move = "drum"
	mod.state = "warn"
	mod.t = 1.0
	mod.drum_taken = M.DRUM_INTERRUPT
	mod.think(ship, 0.05, f[0].player)
	if mod.state != "stagger" or not mod.opening() or not is_equal_approx(mod.t, M.DRUM_STAGGER):
		e.append("no opening on stagger")
	for i in 60:
		mod.think(ship, 0.05, f[0].player)
	if mod.opening():
		e.append("opening did not end")
	f[0].free()
	return e


func test_phase_ticks() -> Array:
	var e: Array = []
	var f := _fight("ep11_bachdang938")
	var run: Node = f[0]
	var mod: Node2D = f[1]
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(400, 24)
	run.add_child(bar)
	run.hud_boss = bar
	mod.update(0.05)
	mod.update(0.05)
	var xs: Array = bar.get_children().map(func(c): return c.position.x + 1.5)
	if xs.size() != 2 or not is_equal_approx(xs[0], 264.0) or not is_equal_approx(xs[1], 132.0):
		e.append("ticks at %s" % [xs])
	mod.on_spawn(f[2])
	if bar.get_child_count() != 0:
		e.append("ticks kept for a new boss")
	mod.update(0.05)
	mod.on_kill(f[2], false)
	if bar.get_child_count() != 0:
		e.append("ticks kept after the kill")
	run.free()
	return e


func test_strings_and_data() -> Array:
	var e: Array = []
	var strings: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/boss_moves.json"))
	for k in strings:
		if str(strings[k].get("vi", "")) == "" or str(strings[k].get("en", "")) == "":
			e.append("string %s misses a language" % k)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/bosses.json"))
	var fates := {"ep11_bachdang938": "slain", "ep17_bachdang1288": "captured", "ep16_diephong_mongnguyen": "slain",
		"ep18_lamson1418": "slain", "ep21_quangtrung1789": "fled"}
	for id in SMALL:
		fates[id] = "defeated"
	if data.size() != fates.size():
		e.append("bosses.json keys %s" % [data.keys()])
	for id in fates:
		if str(data.get(id, {}).get("fate", "")) != fates[id]:
			e.append(id + ": outcome contradicts the chronicles")
		if not strings.has(str(data.get(id, {}).get("sub", ""))):
			e.append(id + ": missing defeat line")
	return e
