extends SceneTree
## Headless tests for mid-battle events (src/game/events.gd, src/data/events.json) against a stand-in battle.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/event_tests.gd --quit-after 3000

const FAKE_RUN := """
extends Node2D
var boss_only := false
var endless := false
var short := false
var boss_cycle := false
var args := {"seed": 5}
var ep := {"id": "x"}
var mode := {"terrain": "land"}
var cycles := 3
var cycle := 1
var side = null
var diff := "normal"
var land := true
var WW := 2240.0
var WH := 1260.0
var tut := -1
var phase := "rise"
var enemies: Array = []
var player = null
var army = null
var terrain = null
var cam = null
var group_id := 0
var run_merit := 0
var coop = null
func _bank_top(): return 80.0
func _bank_bot(): return 640.0
func _entry_point(): return Vector2(2000, 600)
func _float_text(_p, _t, _c, _b = false): pass
func _spawn(kind, at):
	var u = load("res://src/game/unit.gd").new()
	u.kind = kind
	u.position = at
	add_child(u)
	enemies.append(u)
"""
const FAKE_ARMY := "extends RefCounted\nvar added := 0\nfunc reinforce(n): added += n; return n\n"

var E: GDScript
var U: GDScript
var data: Dictionary
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	E = load("res://src/game/events.gd")
	U = load("res://src/game/unit.gd")
	data = E.read_data()
	for t: Callable in [test_seed, test_filters, test_one_per_battle, test_cart, test_free, test_flank, test_flank_rout, test_second_hero, test_cycle_done, test_strings]:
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


func _make(id: String, land := true) -> Array:
	var run = _script(FAKE_RUN).new()
	root.add_child(run)
	run.land = land
	run.mode = {"terrain": "land" if land else "water"}
	run.WH = 1260.0 if land else 720.0
	run.player = U.new()
	run.player.position = Vector2(600, 400)
	run.player.hp = 50.0
	run.player.max_hp = 100.0
	run.add_child(run.player)
	var ev = E.new()
	run.add_child(ev)
	ev.setup(run)
	ev.plan = {"id": id, "wave": 1, "delay": 3.0}
	return [run, ev]


func _begin(ev) -> void:
	ev.on_wave_start(1)
	ev.update(3.1)


func test_seed() -> Array:
	var e: Array = []
	var ctx: Dictionary = E.context({"terrain": "land"}, 3)
	var ids := {}
	var waves := {}
	for s in 200:
		var a: Dictionary = E.pick(s, data, ctx)
		if a != E.pick(s, data, ctx):
			e.append("seed %d gives two different events" % s)
		ids[a["id"]] = true
		waves[a["wave"]] = true
		if not a["wave"] in [1, 2]:
			e.append("wave index %d" % a["wave"])
	if ids.size() != 3 or waves.size() != 2:
		e.append("seeds should reach every event and both waves: %s %s" % [ids, waves])
	var m := _make("cart")
	var first: Dictionary = E.pick(5, data, E.context(m[0].mode, 3))
	var ev2 = E.new()
	m[0].add_child(ev2)
	ev2.setup(m[0])
	if ev2.plan != first:
		e.append("args seed must decide the plan: %s %s" % [ev2.plan, first])
	m[0].free()
	return e


func test_filters() -> Array:
	var e: Array = []
	var seen := {}
	for f in DirAccess.get_files_at("res://src/data/episodes"):
		if not f.begins_with("ep") or not f.ends_with(".json"):
			continue
		var ep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/" + f))
		var mode: Dictionary = ep.get("mode", {})
		var pool: Array = E.eligible(data, E.context(mode, 3))
		if mode.get("type", "") == "tide_stakes" and not pool.is_empty():
			e.append(f + ": no events on tide levels")
		if mode.get("rule", "") == "line" and not pool.is_empty():
			e.append(f + ": no events while a line must be held")
		for id in pool:
			seen[id] = true
	if seen.size() != 3:
		e.append("every event must be reachable in some episode")
	if E.eligible(data, E.context({"terrain": "land"}, 3, "rescue")).has("free"):
		e.append("free must not double the rescue side goal")
	if not E.pick(1, data, E.context({"terrain": "land"}, 1)).is_empty():
		e.append("a one-wave battle has no event")
	return e


func test_one_per_battle() -> Array:
	var e: Array = []
	var m := _make("free")
	var ev = m[1]
	ev.on_wave_start(0)
	ev.update(30.0)
	if ev.state != "":
		e.append("never on wave 1")
	m[0].tut = 1
	ev.on_wave_start(1)
	ev.update(30.0)
	if ev.state != "":
		e.append("not during the controls practice")
	m[0].tut = -1
	ev.update(3.1)
	ev.update(25.0)
	ev.on_wave_start(1)
	ev.update(30.0)
	if ev.state != "missed":
		e.append("only one event per battle: " + ev.state)
	m[0].free()
	var m2 := _make("free")
	m2[0].boss_only = true
	var b = E.new()
	m2[0].add_child(b)
	b.setup(m2[0])
	if not b.plan.is_empty():
		e.append("none in a boss duel")
	m2[0].free()
	return e


func test_cart() -> Array:
	var e: Array = []
	for land in [true, false]:
		var m := _make("cart", land)
		var run = m[0]
		var ev = m[1]
		_begin(ev)
		if ev.state != "on" or ev.pos.distance_to(ev.goal) < 200.0:
			e.append("cart not set up: %s %s -> %s" % [ev.state, ev.pos, ev.goal])
		var at: Vector2 = ev.pos
		run.player.position = at + Vector2(900, 0)
		ev.update(1.0)
		if ev.pos != at:
			e.append("cart moved alone")
		for i in 180:
			run.player.position = ev.pos
			ev.update(0.1)
		if ev.state != "done" or run.player.hp != 75.0:
			e.append("escort land=%s: %s hp %s" % [land, ev.state, run.player.hp])
		run.free()
	var m2 := _make("cart")
	_begin(m2[1])
	m2[0].player.position = Vector2(-2000, 0)
	m2[1].update(19.0)
	if m2[1].state != "on":
		e.append("expired too early")
	m2[1].update(1.1)
	if m2[1].state != "missed" or m2[0].player.hp != 50.0:
		e.append("cart must expire without any penalty")
	m2[0].free()
	return e


func test_free() -> Array:
	var e: Array = []
	var army = _script(FAKE_ARMY).new()
	var m := _make("free")
	var run = m[0]
	var ev = m[1]
	run.army = army
	_begin(ev)
	run.player.position = ev.pos
	for i in 30:
		ev.update(0.1)
	if ev.state != "done" or army.added != 1 or run.player.hp != 50.0:
		e.append("free: %s allies %d" % [ev.state, army.added])
	run.free()
	var m2 := _make("free")
	_begin(m2[1])
	m2[0].player.position = m2[1].pos + Vector2(900, 0)
	m2[1].update(21.0)
	if m2[1].state != "missed":
		e.append("free must expire")
	m2[0].free()
	return e


func test_flank() -> Array:
	var e: Array = []
	var m := _make("flank")
	var run = m[0]
	var ev = m[1]
	_begin(ev)
	if not run.enemies.is_empty():
		e.append("the party must be warned first")
	ev.update(E.WARN)
	ev.update(0.1)
	if run.enemies.size() != 3:
		e.append("party of 3, got %d" % run.enemies.size())
	for u in run.enemies.duplicate():
		run.enemies.erase(u)
		ev.on_kill(u)
	if ev.state != "done" or run.run_merit != E.MERIT:
		e.append("flank beaten: %s merit %d" % [ev.state, run.run_merit])
	run.free()
	var m2 := _make("flank")
	_begin(m2[1])
	m2[1].update(E.WARN)
	m2[1].update(20.0)
	if m2[1].state != "missed" or m2[0].run_merit != 0:
		e.append("flank must expire: " + m2[1].state)
	m2[0].free()
	return e


func test_flank_rout() -> Array:
	var e: Array = []
	var m := _make("flank")
	var run = m[0]
	var ev = m[1]
	_begin(ev)
	ev.update(E.WARN)
	ev.update(0.1)
	var men: Array = run.enemies.duplicate()
	run.enemies.erase(men[0])
	ev.on_kill(men[0])
	for u in [men[1], men[2]]:  # routed: removed without on_kill
		run.enemies.erase(u)
		u.free()
	ev.update(0.1)
	if ev.state != "done" or run.run_merit != E.MERIT:
		e.append("routed party counts as beaten: %s merit %d" % [ev.state, run.run_merit])
	run.free()
	return e


func test_second_hero() -> Array:
	var e: Array = []
	var holder := _script("extends Node\nvar unit = null\n")
	for id in ["free", "cart"]:
		var m := _make(id)
		var run = m[0]
		var ev = m[1]
		run.coop = holder.new()
		run.add_child(run.coop)
		run.coop.unit = U.new()
		run.coop.unit.hp = 50.0
		run.add_child(run.coop.unit)
		run.player.hp = 0.0
		_begin(ev)
		for i in 180:
			run.coop.unit.position = ev.pos
			ev.update(0.1)
		if ev.state != "done":
			e.append("%s with hero 2: %s" % [id, ev.state])
		run.free()
	return e


func test_cycle_done() -> Array:
	var e: Array = []
	var m := _make("cart")
	_begin(m[1])
	m[1].on_cycle_done(1)
	if m[1].state != "done":
		e.append("a cleared wave lets the cart through")
	if not m[1].held:
		e.append("its message waits for the panels to close")
	if m[1]._tick_t > 0.0:
		e.append("no tick under the panels")
	m[1].say_held()
	if m[1].held or m[1]._tick_t <= 0.0:
		e.append("the tick is shown once, when the field is clear")
	m[1].update(E.TICK + 0.1)
	if m[1]._tick_t > 0.0:
		e.append("the tick goes away")
	m[0].free()
	var m2 := _make("flank")
	_begin(m2[1])
	m2[1].on_cycle_done(1)
	if m2[1].state != "done" or m2[0].run_merit != 0:
		e.append("a party that never came pays nothing")
	m2[0].free()
	return e


func test_strings() -> Array:
	var e: Array = []
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/events.json"))
	for k in ["gev_note", "gev_cart", "gev_cart_water", "gev_free", "gev_flank"]:
		if not s.has(k):
			e.append("missing " + k)
	# one short order starts an event (it used to read "...!. ..."), nothing is said when it is missed
	var fx: Node = root.get_node("Fx")
	var was: Variant = fx.main
	fx.main = _script("extends Node\nvar said: Array = []\nfunc toast(t, _c = null) -> void:\n\tsaid.append(str(t))\n").new()
	var loc: Node = root.get_node("Loc")
	var lang: String = loc.lang
	loc.lang = "vi"
	var m := _make("flank")
	_begin(m[1])
	if fx.main.said != ["Địch đánh vòng!"]:
		e.append("event order: %s" % [fx.main.said])
	m[0].player.position = Vector2(-4000, 0)
	m[1].update(21.0)
	if m[1].state != "missed" or fx.main.said.size() != 1:
		e.append("a missed event is silent: %s" % [fx.main.said])
	m[0].free()
	fx.main.free()
	fx.main = was
	loc.lang = lang
	for k in s:
		if str(s[k].get("vi", "")) == "" or str(s[k].get("en", "")) == "":
			e.append(k + " lacks vi/en")
	return e
