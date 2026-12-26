extends SceneTree
## Headless tests for the boss hooks of src/game/run.gd: the true / legend / fiction badge, the wall-leap watchdog,
## the flagship barks and the end hold (a scratch save path is used).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/run_boss_tests.gd --quit-after 3000

var _fail := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _initialize() -> void:
	await process_frame
	var R: GDScript = load("res://src/game/run.gd")
	var U: GDScript = load("res://src/game/unit.gd")
	var want := {"ep00_tiensu_dongson": "fiction", "ep01_hongbang": "legend", "ep11_bachdang938": "true",
		"ep21_quangtrung1789": "true", "ep27_doimoi1986": "", "ep25_dienbienphu1954": ""}
	for id: String in want:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/%s.json" % id))
		_check(R.boss_kind(d) == want[id], "badge %s: got '%s'" % [id, R.boss_kind(d)])
	_check(R.boss_kind({}) == "", "badge: no data shows nothing")
	var run: Node = R.new()
	var e: Node = U.new()
	var t := 0.0
	var leapt := false
	while t < 8.0 and not leapt:  # pushing at a wall: the distance never drops
		leapt = run._boss_leap(e, 0.1, 500.0, Vector2(80, 0))
		t += 0.1
	_check(leapt and t > 5.0, "a stalled boss leaps after 5 s (t=%.1f)" % t)
	e.free()
	e = U.new()
	var d := 900.0
	for i in 100:
		d -= 8.0
		_check(not run._boss_leap(e, 0.1, d, Vector2(80, 0)), "a boss that gets closer never leaps")
	e.free()
	e = U.new()
	leapt = false
	for i in 200:  # a hazard boss: 0.9 s planted every 2.5 s must not restart the stall clock
		e.wind_t = 0.5 if i % 25 < 9 else 0.0
		leapt = leapt or run._boss_leap(e, 0.1, 500.0, Vector2.ZERO if e.wind_t > 0.0 else Vector2(80, 0))
	_check(leapt, "warnings only pause the stall clock")
	e.retreating = true
	for i in 100:
		_check(not run._boss_leap(e, 0.1, 500.0 + i, Vector2(80, 0)), "a retreating boss never leaps")
	e.free()
	e = U.new()
	e.is_boss = true
	e.position = Vector2(900, 0)
	var goal := Node2D.new()
	var rule: Node2D = load("res://src/game/rules/vay_lan.gd").new()
	run.rule = rule
	run._hazard_ai(e, 0.1, goal)
	_check(e.wind_t == 0.0, "no lunge warning before the sally")
	rule.sally = true
	run._hazard_ai(e, 0.1, goal)
	_check(e.wind_t > 0.0, "the lunge is warned after the sally")
	rule.free()
	goal.free()
	e.free()
	run.free()
	_flagship_barks(U)
	await _end_hold()
	print("---- %s, %d failed" % ["done", _fail])
	quit(0 if _fail == 0 else 1)


## The flagship fights speak the episode's own lines (src/game/flagship_boss.gd).
func _flagship_barks(U: GDScript) -> void:
	var stub := GDScript.new()  # run.gd with the screen-wide banner silenced
	stub.source_code = "extends \"res://src/game/run.gd\"\nfunc _show_banner(_a: String, _b: String) -> void:\n\tpass\n"
	stub.reload()
	var save: Node = root.get_node("Save")
	var B: GDScript = load("res://src/game/flagship_boss.gd")
	for id: String in ["ep11_bachdang938", "ep16_diephong_mongnguyen", "ep17_bachdang1288", "ep18_lamson1418", "ep21_quangtrung1789",
			"ep00_tiensu_dongson", "ep02_aduongvuong", "ep05_batrieu", "ep10_duongdinhnghe931", "ep12_dinhbolinh",
			"ep13_lehoan981", "ep19c_namtien"]:
		var run: Node = stub.new()
		run.ep = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/%s.json" % id))
		run.bark_panel = PanelContainer.new()
		run.bark_pic = TextureRect.new()
		run.bark_text = RichTextLabel.new()
		run.player = U.new()
		var boss: Node = U.new()
		boss.is_boss = true
		boss.max_hp = 900.0
		boss.hp = 900.0
		var ctl: Node = B.new()
		ctl.setup(run)
		run.tide_mode = not bool(ctl.land)
		run.boss = boss
		var barks: Dictionary = run.ep["barks"]
		for n: int in [2, 3]:
			boss.hp -= ctl.clamp_damage(boss, 900.0)
			ctl._break_free(boss)
			if n == 2 or barks.has("boss3"):
				_check(_said(run, barks.get("boss%d" % n, []), "boss%d" % n), "%s: phase %d line and speaker" % [id, n])
			ctl.invuln_t = 0.0
		if not bool(ctl.land):
			run.bark_text.text = ""
			boss.stuck_t = 5.0
			ctl.update(0.1)
			_check(_said(run, barks.get("snag", []), "snag"), "%s: the first snag shows the snag line" % id)
			run.bark_text.text = ""
			boss.stuck_t = 0.0
			ctl.update(0.1)
			boss.stuck_t = 5.0
			ctl.update(0.1)
			_check(run.bark_text.text == "", "%s: a later snag stays quiet" % id)
		run.ep = {}
		ctl._say()
		_check("[b]" + root.get_node("Loc").t("bm_bark_who") in run.bark_text.text, "%s: no line falls back to the storyteller" % id)
		for node: Node in [ctl, boss, run.player, run.bark_panel, run.bark_pic, run.bark_text, run]:
			node.free()

	var r: Node = stub.new()
	r.ep = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/ep17_bachdang1288.json"))
	r.bark_panel = PanelContainer.new()
	r.bark_pic = TextureRect.new()
	r.bark_text = RichTextLabel.new()
	for key: String in ["prep", "rise", "high", "ebb"]:
		var n: int = r._bark_lines(key).size()
		for turn in n:
			var was := int(r._bark_next.get(key, -1))
			r.bark_text.text = ""
			r._bark(key)
			var b: Dictionary = r._bark_lines(key)[(int(r._bark_next[key]) - 1) % n]
			_check((r.bark_text.text != "") == (r.short_line(b, key) != "") and (was < 0 or int(r._bark_next[key]) == was + 1), "ep17 %s turn %d: the next line" % [key, turn])
		for b: Dictionary in r._bark_lines(key):   # what the books say is cut from the fight, not lost
			var text: String = root.get_node("Loc").pick(b["text"])
			_check(not text.contains("Toàn thư") or r.facts_kept.has(text), "ep17 %s keeps: %s" % [key, text])
	var done: Dictionary = save.d["done"]
	var had := done.duplicate()
	done.erase("ep11_bachdang938")
	for i in 4:
		r._bark("boss")
		_check(not "938" in r.bark_text.text and not r.facts_kept.any(func(x: String): return "938" in x), "the 938 memory is hidden before ep11 is done")
	done["ep11_bachdang938"] = true
	r._bark("boss")
	_check(r.facts_kept.any(func(x: String): return "938" in x), "the 938 memory shows once ep11 is done")
	save.d["done"] = had
	for node: Node in [r.bark_panel, r.bark_pic, r.bark_text, r]:
		node.free()


## A flagship falls: the battle is held about 3.5 s, a press after 1 s skips, the time scale comes back.
func _end_hold() -> void:
	var save: Node = root.get_node("Save")
	var fx: Node = root.get_node("Fx")
	var saved: Dictionary = (save.d as Dictionary).duplicate(true)
	var saved_path: String = str(save.path)
	var saved_main: Node = fx.main
	save.path = "user://_boss_hold_test_save.json"
	var stub := GDScript.new()
	stub.source_code = "extends Node\nvar went: Array = []\nfunc goto(s: String, _a: Dictionary = {}) -> void:\n\twent.append(s)\nfunc toast(_t, _c = null) -> void:\n\tpass\n"
	stub.reload()
	for c: Array in [["ep11_bachdang938", "key", false], ["ep17_bachdang1288", "", false], ["ep21_quangtrung1789", "tap", true], ["ep17_bachdang1288", "bot", false]]:
		var id: String = c[0]
		var how: String = c[1]
		save.d = save._defaults()
		save.d["low_fx"] = c[2]
		var main: Node = stub.new()
		fx.main = main
		var run: Node = load("res://src/game/run.gd").new()
		run.args = {"episode": id, "no_brief": true, "helper_asked": true, "difficulty": "normal"}
		root.add_child(run)
		await process_frame
		await process_frame
		run.set_process(false)
		run.state = "play"
		run.tut = -1
		run.bot = how == "bot"
		var ctl: Node = run.bossctl
		_check(ctl != null, "%s: flagship module attached" % id)
		run._spawn("boss", run.player.position + Vector2(200, 0))
		var boss: Node = run.enemies.back()
		run.boss = boss
		_check(not ctl.hold_end(func(): pass), "%s: no hold while the boss stands" % id)
		var at: Vector2 = boss.position
		run._kill(boss)
		run._enemy_shot(run.player, at, 1, 0.0, 5.0)
		run._end_run(true)
		if how == "bot":
			_check(ctl._hold < 0.0, "a bot run is not held")
			await create_timer(1.8, true, false, true).timeout
			_check(main.went == ["story"], "bot: the outro comes as before %s" % str(main.went))
		else:
			ctl.set_process(false)  # stepped by hand
			_check(ctl._hold == 0.0 and run.projs.is_empty() and run.cam.position == at, "%s: held, shots cleared, camera on him" % id)
			_check((Engine.time_scale < 1.0) != bool(c[2]), "%s: slow motion unless low effects (%.2f)" % [id, Engine.time_scale])
			var key := InputEventKey.new()
			key.keycode = KEY_SPACE
			key.pressed = true
			var tap := InputEventScreenTouch.new()
			tap.pressed = true
			var press: InputEvent = key if how == "key" else tap
			var t := 0.0
			while t < 2.0 and main.went.is_empty():
				ctl._process(0.05 * Engine.time_scale)
				t += 0.05
				if t < 0.9:
					ctl._input(press)
			_check(main.went.is_empty(), "%s: still in the battle at 2 s, early presses ignored" % id)
			_check(Engine.time_scale == 1.0, "%s: normal speed after the slow motion" % id)
			if how != "":
				ctl._input(press)
				_check(main.went == ["story"], "%s: a %s skips to the story %s" % [id, how, str(main.went)])
			while t < 4.0:
				ctl._process(0.05)
				t += 0.05
			ctl._input(press)
			_check(main.went == ["story"], "%s: in the story by 4 s, once %s" % [id, str(main.went)])
			_check(Engine.time_scale == 1.0, "%s: time scale restored" % id)
		run.queue_free()
		main.free()
		await process_frame
		await process_frame
	fx.main = saved_main
	save.d = saved
	save.path = saved_path


## The bark panel shows one of these lines under its speaker's name and portrait.
func _said(run: Node, list: Array, key: String) -> bool:
	var loc: Node = root.get_node("Loc")
	var fx: Node = root.get_node("Fx")
	for b: Dictionary in list:
		if run.bark_text.text == "[b]" + loc.pick(b["name"]) + "[/b]\n" + run.short_line(b, key) and run.bark_pic.texture == fx.tex("p_" + str(b["who"])):
			return true
	return false
