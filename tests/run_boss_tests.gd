extends SceneTree
## Headless tests for the boss hooks of src/game/run.gd: the true / legend / fiction badge and the wall-leap watchdog.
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
				_check(_said(run, barks.get("boss%d" % n, [])), "%s: phase %d line and speaker" % [id, n])
			ctl.invuln_t = 0.0
		if not bool(ctl.land):
			run.bark_text.text = ""
			boss.stuck_t = 5.0
			ctl.update(0.1)
			_check(_said(run, barks.get("snag", [])), "%s: the first snag shows the snag line" % id)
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
	var last := {}
	for cycle in 3:
		for key: String in ["prep", "rise", "high", "ebb"]:
			r._bark(key)
			_check(r.bark_text.text != last.get(key, ""), "ep17 %s cycle %d: no immediate repeat" % [key, cycle])
			last[key] = r.bark_text.text
	var done: Dictionary = save.d["done"]
	var had := done.duplicate()
	done.erase("ep11_bachdang938")
	for i in 4:
		r._bark("boss")
		_check(not "938" in r.bark_text.text, "the 938 memory is hidden before ep11 is done")
	done["ep11_bachdang938"] = true
	r._bark("boss")
	_check("938" in r.bark_text.text, "the 938 memory shows once ep11 is done")
	save.d["done"] = had
	for node: Node in [r.bark_panel, r.bark_pic, r.bark_text, r]:
		node.free()


## The bark panel shows one of these lines under its speaker's name and portrait.
func _said(run: Node, list: Array) -> bool:
	var loc: Node = root.get_node("Loc")
	var fx: Node = root.get_node("Fx")
	for b: Dictionary in list:
		if run.bark_text.text == "[b]" + loc.pick(b["name"]) + "[/b]\n" + loc.both(b["text"]) and run.bark_pic.texture == fx.tex("p_" + str(b["who"])):
			return true
	return false
