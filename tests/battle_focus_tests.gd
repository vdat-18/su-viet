extends SceneTree
## Headless tests for the battle fairness fixes and module hooks of src/game/run.gd and src/game/proj.gd:
## auto-pause on focus loss, the longest battle step, swept shot hits, difficulty on the defend target,
## the elites / events / secrets hooks, the boss end hold and the rotating barks.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/battle_focus_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_battle_focus_test_save.json"
	_save.d = _save._defaults()
	for t in [test_auto_pause, test_step_and_shots, test_defend_damage, test_hooks, test_end_hold, test_barks]:
		var before := _fail
		await t.call()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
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


func _make_run(extra := {}) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	var a := {"episode": "ep00_tiensu_dongson", "no_brief": true, "helper_asked": true, "difficulty": "normal"}
	a.merge(extra, true)
	r.set("args", a)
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


func _enemy(r: Node, kind: String, at: Vector2) -> Node:
	r._spawn(kind, at)
	var e: Node = r.enemies.back()
	e.position = at
	e.spawn_t = 0.0
	e.hp = 5000.0
	e.max_hp = 5000.0
	return e


func _modals(r: Node) -> int:
	var n := 0
	for c in r.ui.get_children():
		if c is Control and (c as Control).z_index == r.MODAL_Z:
			n += 1
	return n


func test_auto_pause() -> void:
	var r: Node = await _make_run()
	r.set_process(true)
	await _frames(3)
	Input.action_press("move_left")
	r.dash_buf = 0.1
	r.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	r.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(r.state == "pause" and r.modal != null and _modals(r) == 1, "focus-out twice gives one pause menu (%d)" % _modals(r))
	_check(not Input.is_action_pressed("move_left") and r.dash_buf == 0.0, "held input is released")
	var t: float = r.time_total
	await _frames(20)
	r.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _frames(5)
	_check(r.time_total == t and r.state == "pause", "the battle stays frozen, also after focus returns")
	await _free(r)
	r = await _make_run()
	r.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(r.state == "pause", "application paused also pauses")
	await _free(r)
	r = await _make_run()
	r.state = "quiz"
	r.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(r.state == "quiz" and r.modal == null, "only a running battle pauses")
	await _free(r)


func test_step_and_shots() -> void:
	var r: Node = await _make_run()
	r.boons = null
	var at: Vector2 = r.player.position + Vector2(300, 0)
	var e := _enemy(r, "light", at)
	var p: Node = r._hero_proj(Vector2.RIGHT, 760.0, 10.0, {"src": "arrow", "finisher": false, "dash_strike": false})
	p.position = at - Vector2(40, 0)
	p._process(0.5)
	_check(is_equal_approx(p.position.x, at.x + 36.0), "a shot moves at most 0.1 s in one step (x %.0f)" % (p.position.x - at.x))
	_check(p.position.distance_to(at) > e.radius + p.radius, "the arrow ended past the enemy")
	r._update_projs(0.1)
	_check(e.hp < 5000.0, "a long step still hits")
	r.projs_clear()
	var hp: float = r.player.hp
	r.player.hurt_cd = 0.0
	r._enemy_shot(e, r.player.position, 1, 0.0, 10.0, 760.0)
	var q: Node = r.projs.back()
	q.position = r.player.position + Vector2(40, 0)
	q.vel = Vector2(-760, 0)
	q._process(0.5)
	r._update_projs(0.1)
	_check(r.player.hp < hp, "a long step still hits the hero")
	r.projs_clear()
	e.position = r.player.position + Vector2(250, 0)
	e.wind_kind = "archer"
	e.wind_t = 0.6
	var t: float = r.time_total
	r._process(0.5)
	_check(is_equal_approx(r.time_total - t, 0.1), "the battle step is clamped to 0.1 (%.2f)" % (r.time_total - t))
	_check(e.wind_t >= 0.5 - 0.001, "a wind-up advances by at most 0.1 (%.2f left)" % e.wind_t)
	await _free(r)


func test_defend_damage() -> void:
	var r: Node = await _make_run()
	if r.target == null:
		r._make_target()
	var diff: GDScript = load("res://src/core/difficulty.gd")
	var loss := {}
	for id in ["normal", "easy"]:
		r.dm = diff.mult(id)
		for x in r.enemies.duplicate():
			r._remove_enemy(x, false)
		var e := _enemy(r, "light", r.target.position + Vector2(20, 0))
		e.contact_dmg = 10.0
		r.target.hp = 400.0
		r._update_enemies(0.016)
		loss[id] = 400.0 - r.target.hp
	_check(is_equal_approx(loss["normal"], 7.0), "normal target damage unchanged (%.2f)" % loss["normal"])
	_check(is_equal_approx(loss["easy"], loss["normal"] * 0.6), "easy removes 0.6x (%.2f)" % loss["easy"])
	await _free(r)


func test_hooks() -> void:
	var stub := GDScript.new()
	stub.source_code = "extends Node2D\nvar run\nvar calls: Array = []\nfunc on_wave_start(c): calls.append(c)\n"
	stub.reload()
	var r: Node = await _make_run()
	for n in ["elites", "events", "secrets"]:
		if not ResourceLoader.exists("res://src/game/%s.gd" % n):
			_check(r.get(n) == null, n + " is off when its file is missing")
		var m: Node = stub.new()
		r.set(n, m)
		r.add_child(m)
		r._hook("on_wave_start", [7])
		_check(m.calls == [7], n + " gets the common hooks")
	await _free(r)
	r = await _make_run({"boss_only": true})
	_check(r.elites == null and r.events == null and r.secrets == null, "not in a boss duel")
	await _free(r)


func test_end_hold() -> void:
	var stub := GDScript.new()
	stub.source_code = "extends Node2D\nvar got: Array = []\nfunc hold_end(go: Callable) -> bool:\n\tgot.append(go)\n\treturn true\n"
	stub.reload()
	for win in [true, false]:
		var r: Node = await _make_run()
		var m: Node = stub.new()
		r.add_child(m)
		r.bossctl = m
		r._end_run(win)
		r._end_run(win)
		_check(m.got.size() == (1 if win else 0), "hold_end is asked once, on a win only (win %s: %d)" % [win, m.got.size()])
		if win and not m.got.is_empty():
			_check((m.got[0] as Callable).is_valid(), "go is callable")
		await _free(r)


func test_barks() -> void:
	var r: Node = await _make_run()
	r.clear_say()   # the opening banner is gone: a line does not wait for it
	var line := func(s: String, after := "") -> Dictionary:
		var d := {"who": "ngo_quyen", "name": {"vi": "A", "en": "A"}, "text": {"vi": s, "en": s}}
		if after != "":
			d["after"] = after
		return d
	r.ep = {"barks": {"high": [line.call("one"), line.call("two"), line.call("memory", "ep11_bachdang938")]}}
	var said := func() -> String:
		r._bark("high")
		for s in ["one", "two", "memory"]:
			if r.bark_text.text.contains(s):
				return s
		return ""
	var got: Array = []
	for i in 4:
		got.append(said.call())
	_check(got[0] != got[1] and got[0] == got[2] and got[1] == got[3] and not got.has("memory"), "lines rotate, the after line stays hidden %s" % str(got))
	var starts := {}
	for i in 64:
		r._bark_next.clear()
		starts[said.call()] = true
	_check(starts.size() == 2, "a key said once a battle can open with either line %s" % str(starts.keys()))
	(_save.d["done"] as Dictionary)["ep11_bachdang938"] = true
	r._bark_next.clear()
	got = []
	for i in 4:
		got.append(said.call())
	_check(got == ["memory", "one", "two", "memory"], "once the episode is done its line comes first %s" % str(got))
	await _free(r)
