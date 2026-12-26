extends SceneTree
## Long-session soak: in one process, start and leave many battles and menus and check that nodes, orphan nodes,
## objects and memory stop growing, and that time scale, pause, theme and input map are restored every time.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/soak_tests.gd --quit-after 3000
## More rounds (not limited by the suite's 3000 frames):  ... --quit-after 30000 -- --rounds=30
## The real save is never touched (a scratch save path is used).

const STEPS := 40        # battle steps of 0.1 s per battle
const WARMUP := 7        # rounds of warm-up: engine pools and caches level off at about the seventh round
const OBJ_SLACK := 40    # objects
const MEM_SLACK := 6 * 1024 * 1024  # bytes

var _fail := 0
var _save: Node
var _fx: Node
var _main: Node
var _theme: Theme
var _inputs := ""
var _links := ""
var _battles := 0
var _screens := 0


func _initialize() -> void:
	await process_frame
	Engine.max_fps = 0
	seed(938)
	_save = root.get_node("Save")
	_fx = root.get_node("Fx")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_soak_test_save.json"
	_save.d = _save._defaults()
	(_save.d["seen"] as Array).append("first_run")
	for k in ["music", "sfx"]:
		_save.set_v(k, 0.0)
	_save.set_v("voice", false)
	await _freeze_bank()
	await _soak()
	_save.d = saved
	_save.path = saved_path
	print("---- done, %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## Hit-stop budget, flash limit and shake cap (Fx), before any battle uses them.
func _freeze_bank() -> void:
	await _frames(5)  # the long first frame after loading would end the first freeze at once and use up the bank
	for low: bool in [false, true]:
		_save.set_v("low_fx", low)
		_fx._stops.clear()
		var frozen := 0.0
		var calls := 0
		var t0 := Time.get_ticks_usec()
		var last := t0
		while last - t0 < 1000000:
			_fx._frame_avg = 0.016  # a busy test machine must not switch the freezes off here
			if calls < 10 and last - t0 >= calls * 100000:
				calls += 1
				_fx.hitstop(0.1)
			var was_frozen: bool = Engine.time_scale < _fx.base_ts * 0.5
			OS.delay_msec(4)  # few frames: the whole suite has 3000
			await process_frame
			var now := Time.get_ticks_usec()
			if was_frozen:
				frozen += (now - last) / 1000000.0
			last = now
		# the timer ends on a frame, so each freeze may run one frame long
		_check(calls == 10, "freeze bank: %d calls made" % calls)
		_check(frozen > 0.1 and frozen <= 0.15 + 0.05, "freeze bank (low_fx %s): %.3f s frozen in one second" % [low, frozen])
		var booked := 0.0
		for s: Vector2 in _fx._stops:
			booked += s.y
		_check(booked <= 0.1501, "freeze bank: %.3f s booked" % booked)
		await create_timer(0.15, true, false, true).timeout
		_check(is_equal_approx(Engine.time_scale, _fx.base_ts), "freeze bank: time_scale %f" % Engine.time_scale)
	_save.set_v("low_fx", false)
	# ordinary hits, kills and hurts never freeze; a finisher does, but not while frames are slow
	_fx._stops.clear()
	_fx._frame_avg = 0.016
	for weak: float in [0.035, 0.05, 0.06]:
		_fx.hitstop(weak)
		_check(is_equal_approx(Engine.time_scale, _fx.base_ts), "an ordinary hit (%.3f) froze the picture" % weak)
	_fx._frame_avg = 0.026
	_fx.hitstop(0.25)
	_check(is_equal_approx(Engine.time_scale, _fx.base_ts), "a freeze was made while frames were slow")
	_fx._frame_avg = 0.016
	_fx.hitstop(0.07)
	_check(Engine.time_scale < _fx.base_ts * 0.5, "a finisher did not freeze the picture")
	await create_timer(0.2, true, false, true).timeout
	_check(is_equal_approx(Engine.time_scale, _fx.base_ts), "finisher: time_scale %f" % Engine.time_scale)
	_fx._frame_avg = 0.016
	for i in 40:
		OS.delay_msec(35)
		await process_frame
	_check(_fx._frame_avg > 0.025, "slow frames not noticed: %.4f s" % _fx._frame_avg)
	# overlapping: a leftover timer must not cut a newer slow motion short, and the speed always comes back
	_fx._stops.clear()
	_fx._frame_avg = 0.016
	_fx.hitstop(0.08)
	Engine.time_scale = _fx.base_ts  # what a screen change does
	_fx.slowmo(0.4, 0.2)
	_fx.hitstop(0.1)
	await create_timer(0.1, true, false, true).timeout
	_check(is_equal_approx(Engine.time_scale, _fx.base_ts * 0.4), "an old hit-stop ended a newer slow motion")
	await create_timer(0.25, true, false, true).timeout
	_check(is_equal_approx(Engine.time_scale, _fx.base_ts), "overlap: time_scale %f" % Engine.time_scale)
	var ok := 0
	for i in 10:
		ok += int(_fx.flash_ok())
	_check(ok == 3, "flash_ok allowed %d flashes at once" % ok)
	_fx._flashes.clear()
	_save.set_v("reduce_motion", true)
	_check(not _fx.flash_ok(), "flash_ok under reduced motion")
	_save.set_v("reduce_motion", false)
	_fx.shake(99.0)
	_check(_fx.shake_amount <= 16.0, "shake %.1f above the cap" % _fx.shake_amount)
	_fx.shake_amount = 0.0
	_fx._stops.clear()


## [route, args, how to leave]
func _round() -> Array:
	var b := {"no_brief": true, "helper_asked": true, "difficulty": "normal"}
	var battle := func(ep: String, extra: Dictionary, how: String) -> Array:
		var a := b.duplicate()
		a["episode"] = ep
		a.merge(extra, true)
		return ["run", a, how]
	return [
		battle.call("ep00_tiensu_dongson", {}, "pause"),
		["menu", {}, ""],
		battle.call("ep11_bachdang938", {"boss_only": true}, "hold"),
		["boss_rush", {}, ""],
		battle.call("ep21_quangtrung1789", {"coop": true}, "plain"),
		["settings", {"back": "menu"}, ""],
		battle.call("ep15_lythuongkiet1077", {}, "lose"),
		["results", {"episode": "ep15_lythuongkiet1077", "win": false}, ""],
		battle.call("ep17_bachdang1288", {}, "upgrades"),
		["timeline", {}, ""],
		battle.call("ep01_hongbang", {"short": true}, "win"),
		["codex", {"back": "settings"}, ""],
		battle.call("ep04_haibatrung", {"mutators": ["fog", "fast", "horde"]}, "slow"),
		["mutators", {}, ""],
		battle.call("ep16_diephong_mongnguyen", {"endless": true}, "pause"),
		["mastery", {}, ""],
	]


func _soak() -> void:
	var rounds := 10
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rounds="):
			rounds = maxi(WARMUP + 1, int(a.substr(9)))
	_main = load("res://src/main.tscn").instantiate()
	root.add_child(_main)
	await _frames(3)
	_theme = _main.ui.theme
	await _leave("start")
	_inputs = _input_state()
	_links = _link_state()
	var base := {}
	for i in rounds:
		for c: Array in _round():
			await _visit(c)
		await _leave("round %d" % (i + 1))
		var m := _measure()
		print("round %d: battles %d, screens %d, frame %d, %d ms, %s" % [i + 1, _battles, _screens, Engine.get_process_frames(), Time.get_ticks_msec(), str(m)])
		if i == WARMUP - 1:
			base = m
		elif i >= WARMUP:
			_check(m.nodes <= base.nodes, "round %d: nodes grew %d -> %d" % [i + 1, base.nodes, m.nodes])
			_check(m.orphans <= base.orphans, "round %d: orphan nodes grew %d -> %d" % [i + 1, base.orphans, m.orphans])
			_check(m.objects <= base.objects + OBJ_SLACK, "round %d: objects grew %d -> %d" % [i + 1, base.objects, m.objects])
			_check(m.memory <= base.memory + MEM_SLACK, "round %d: memory grew %d -> %d" % [i + 1, base.memory, m.memory])
	if rounds * _round().size() / 2 < 30:
		_check(false, "fewer than 30 battle cycles")


func _visit(c: Array) -> void:
	var route: String = c[0]
	var how: String = c[2]
	_main._swap(route, (c[1] as Dictionary).duplicate(true))
	await _frames(3)
	var r: Node = _main.current
	_check(is_instance_valid(r) and r.get_script().resource_path == _main.SCENES[route], "%s did not open" % route)
	if route != "run":
		_screens += 1
		await _frames(3)
		_restored(route)
		return
	_battles += 1
	r.state = "play"
	r.tut = -1
	r.set_process(false)  # stepped here, so a battle covers the same game time at any frame rate
	for i in STEPS:
		if r.state != "play":
			break
		if is_instance_valid(r.modal):
			break
		r._process(0.1)
		if i % 10 == 9:
			for e in r.enemies.duplicate().slice(0, 2):
				if is_instance_valid(e) and e != r.boss:
					r._damage_enemy(e, 9999.0, false)
			await process_frame
	await _frames(2)
	match how:
		"pause":
			if r.state == "play" and not is_instance_valid(r.modal):
				r._open_pause()
		"upgrades":
			if r.state == "play" and not is_instance_valid(r.modal):
				r._open_upgrades()
		"win", "lose":
			if r.state == "play":
				r._end_run(how == "win")  # left before the delayed results screen
		"hold":
			Engine.time_scale = _fx.base_ts * 0.3
			paused = true
		"slow":
			_fx.slowmo(0.4, 0.05)
	await _frames(3)


## Back to the menu, then everything a battle may have changed must be as before.
func _leave(tag: String) -> void:
	_main._swap("menu", {})
	await _frames(8)
	for t: Node in _main.toast_box.get_children():
		t.free()  # toasts expire by the clock, so how many are up depends on the machine
	await _frames(2)
	_restored(tag)


func _restored(tag: String) -> void:
	_check(is_equal_approx(Engine.time_scale, _fx.base_ts), "%s: time_scale %f" % [tag, Engine.time_scale])
	_check(not paused, "%s: tree still paused" % tag)
	_check(_main.ui.theme == _theme and root.theme == null, "%s: theme changed" % tag)
	if _inputs != "":
		var now := _input_state()
		_check(now == _inputs, "%s: input map changed: %s" % [tag, _diff(_inputs, now, ";")])
		_inputs = now
		if _main.current.get_script().resource_path != _main.SCENES["menu"]:
			return  # another screen holds its own connections while it is open
		var l := _link_state()
		_check(l == _links, "%s: signal connections changed: %s" % [tag, _diff(_links, l, " ")])
		_links = l


func _diff(a: String, b: String, sep: String) -> String:
	var x := Array(a.split(sep))
	var y := Array(b.split(sep))
	return "was %s now %s" % [x.filter(func(e): return not y.has(e)), y.filter(func(e): return not x.has(e))]


## Every action of the input map with its events (order ignored; menus add the gamepad A / B again after a battle).
func _input_state() -> String:
	var out: PackedStringArray = []
	for a in InputMap.get_actions():
		if a == &"special":
			continue  # run.gd rebuilds it for every battle (right mouse only where there are no stakes)
		var ev: PackedStringArray = []
		for e in InputMap.action_get_events(a):
			ev.append("%s@%d" % [e.as_text(), e.device])
		ev.sort()
		out.append("%s=%s" % [a, ",".join(ev)])
	out.sort()
	return ";".join(out)


## Connections on the long-lived objects (autoloads and the window): a screen that does not let go piles them up.
func _link_state() -> String:
	var out: PackedStringArray = []
	var objs: Array = [self, root]
	for n in root.get_children():
		if n != _main:
			objs.append(n)
	for o: Object in objs:
		for s in o.get_signal_list():
			var n := o.get_signal_connection_list(s.name).size()
			if n > 0 and not (o == self and s.name in ["process_frame", "node_added", "node_removed"]):
				out.append("%s.%s:%d" % [o.name if o is Node else "tree", s.name, n])
	for s in ["node_added", "node_removed"]:
		out.append("tree.%s:%d" % [s, get_signal_connection_list(s).size()])
	out.sort()
	return " ".join(out)


func _measure() -> Dictionary:
	return {
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"memory": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
	}
