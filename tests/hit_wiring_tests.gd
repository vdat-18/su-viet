extends SceneTree
## The battle uses the hit marks (hit_fx.gd) and the HUD moments (battle_hud_fx.gd): marks on a blow, the danger frame,
## the boss plate, and the seal that holds a cleared wave for a breath without touching time, health or meters.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hit_wiring_tests.gd --quit-after 12000
## The real save is never touched (a scratch save path is used).

const LAND := "ep25_dienbienphu1954"

var _fail := 0
var _done := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_hit_wiring_tests_save.json"
	root.size = Vector2i(1280, 720)
	var all := [test_marks, test_low_health, test_boss, test_seal, test_seal_skip, test_no_seal, test_titles_fit]
	for t: Callable in all:
		var before := _fail
		_save.d = _save._defaults()
		_save.d["tutorial_off"] = true
		await t.call()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
	_save.d = saved
	_save.path = saved_path
	_check(_done == all.size(), "only %d of %d sections finished" % [_done, all.size()])
	print("---- hit wiring: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _make(episode := LAND) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": episode, "no_brief": true, "helper_asked": true, "difficulty": "normal"})
	root.add_child(r)
	for i in 3:
		await process_frame
	r.state = "play"
	r.tut = -1
	r.set_process(false)
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	await process_frame
	await process_frame


func _foe(r: Node, kind := "light") -> Node2D:
	r._spawn(kind, r.player.position + Vector2(200, 0))
	var e: Node2D = r.enemies.back()
	e.max_hp = 1000.0
	e.hp = 1000.0
	e.armor = 0.0
	return e


## Wave 1 beaten, on an empty field.
func _clear_wave(r: Node) -> void:
	for e in r.enemies.duplicate():
		r._remove_enemy(e, false)
	r.wave_queue.clear()
	r.phase = "rise"
	r.phase_t = 5.0
	r.boss_cycle = false


func test_marks() -> void:
	var r := await _make()
	var fx = r.hitfx
	fx.clear()
	var e := _foe(r)
	r._damage_enemy(e, 12.0)
	r._damage_enemy(e, 12.0)
	_check(fx.active() and r.texts.is_empty() and r.parts.is_empty(), "a blow marks hitfx, not the old arrays")
	_check(fx.live(fx.CUTS) == 2 and fx.live(fx.CHIPS) == 6 and fx.live(fx.STARS) == 0, "cuts and chips")
	_check(fx.live(fx.NUMBERS) == 1, "two quick hits are one number")
	r._damage_enemy(e, 5.0, false, false, {"src": "melee", "finisher": true})
	_check(fx.live(fx.STARS) == 1, "a finisher shows the sun")
	fx.clear()
	e.hp = 1.0
	r._damage_enemy(e, 5.0, false, false, {"src": "melee", "finisher": true})
	_check(fx.live(fx.STARS) == 0 and fx.live(fx.BLOTS) == 1, "no sun over a fallen man")
	fx.clear()
	_save.d["low_fx"] = true
	r._particle(r.player.position, Color.WHITE, 9)
	_check(fx.live(fx.CHIPS) == 3, "low effects: thinned once, not twice (%d)" % fx.live(fx.CHIPS))
	_save.d["low_fx"] = false
	fx.clear()
	r._perfect_dodge()
	_check(fx.live(fx.RINGS) == 1 and fx.live(fx.WORDS) == 2, "perfect dodge: a ring and two words")
	r.combo = 24
	r.combo_t = 1.0
	r._paper_f = 2
	await _draw(r)
	_check(r._combo_text == "x24" and r._combo_w > 0.0, "combo drawn")
	await _free(r)
	_done += 1


func _draw(r: Node) -> void:
	r.overlay.queue_redraw()
	await process_frame
	await process_frame


func test_low_health() -> void:
	var r := await _make()
	r._update_hud()
	_check(not r.hudfx.frame.visible, "no frame at full health")
	r._hurt_player(5.0)
	_check(r.hudfx.frame.visible, "a hurt lights the frame")
	r.player.hp = r.player.max_hp * 0.2
	r._update_hud()
	_check(r.hudfx.warn_mark.visible, "low health shows the mark")
	r.state = "quiz"
	r._process(0.016)
	_check(not r.hudfx.warn_mark.visible, "no alarm behind a panel")
	r.state = "play"
	r._update_hud()
	r._end_run(false)
	_check(not r.hudfx._low and not r.hudfx.frame.visible, "the end clears the HUD layer")
	await _free(r)
	_done += 1


func test_boss() -> void:
	for touch in [false, true]:
		_save.d["touch"] = touch
		var r := await _make()
		r.boss_cycle = true
		r._spawn("boss")
		r._update_hud()
		var fx: Node = r.hudfx
		_check(fx.plate.visible and r.hud_boss_name.visible and fx.band.visible, "touch=%s: plate and band with the boss" % touch)
		_check(not r.banner.text.contains("\n") and fx.sub_lbl.text == "", "a boss is announced by the name alone")
		if touch:
			var dash: Vector3 = r.touch.call("_btn", "dash")
			_check(fx.plate.position.x + fx.plate.size.x <= dash.x - dash.z, "plate clear of the dash button")
		r.bark_t = 3.0
		r.bark_panel.visible = true
		r._place_bark()
		_check(r.bark_panel.position.y + r.bark_panel.size.y <= fx.plate.position.y, "dialogue above the plate")
		r.boss.charge_t = 1.2
		r.boss.charge_dir = Vector2.LEFT
		await _draw(r)
		r._first["boss_down"] = true   # its toast needs the main scene
		var b: Node2D = r.boss
		b.hp = 0.0
		r._kill(b)
		_check(r.boss_dead and r.hitfx.live(r.hitfx.CHIPS) >= 24 and r._paper_f > 0, "commander down: chips and one paper flash")
		await create_timer(0.3).timeout
		_check(not r.hud_boss.visible and not fx.plate.visible, "the plate leaves")
		await _free(r)
	_done += 1


func test_seal() -> void:
	var r := await _make()
	r.cycle = 1   # wave 2: a quiz follows
	_clear_wave(r)
	r.mods["regen"] = 50.0
	r.meter = 100.0
	r.player.hp = 40.0
	var t0: float = r.time_total
	r._process(0.016)
	_check(r.state == "play" and r._seal_t > 0.0 and r.hudfx.seal_box != null, "the seal lands, no panel yet")
	t0 = r.time_total
	var left := 0.5
	while left > 0.0:
		r._process(0.05)
		left -= 0.05
	_check(r.state == "play" and r.modal == null, "still playing 0.5 s later")
	_check(is_equal_approx(r.time_total, t0) and is_equal_approx(r.player.hp, 40.0) and r.meter == 100.0, "clock, health and meter stand still")
	for i in 10:
		if r.state == "play":
			r._process(0.05)
	_check(r.state == "quiz" and r.modal != null and r.cycle == 2, "then the quiz (%s)" % r.state)
	await _free(r)
	_done += 1


func test_seal_skip() -> void:
	var r := await _make()
	r.cycle = 1
	_clear_wave(r)
	r._process(0.016)
	var press := InputEventAction.new()
	press.action = "attack"
	press.pressed = true
	r._process(0.1)
	r._input(press)
	r._process(0.05)
	_check(r.state == "play", "a blow still under way does not skip")
	r._process(0.1)
	r._process(0.1)
	r._input(press)
	r._process(0.05)
	_check(r.state == "quiz", "attack after 0.3 s skips")
	await _free(r)
	_done += 1


func test_no_seal() -> void:
	for how in ["bot", "survivors", "direct"]:
		var r := await _make()
		r.cycle = 1
		_clear_wave(r)
		match how:
			"bot":
				r.bot = true
				r._wave_cleared()
			"survivors":
				_foe(r)
				r._wave_cleared()
			"direct":
				r._cycle_done()
		_check(r.state == "quiz" and r._seal_t == 0.0 and r.hudfx.seal_box == null, how + ": the panel opens at once")
		r.bot = false
		await _free(r)
	_done += 1


## Every title of the band fits between minimap and orders at 30 or more.
func test_titles_fit() -> void:
	var f: Font = load("res://src/ui/ui.gd").title_font()
	for ep: Dictionary in root.get_node("Data").episodes:
		var boss: Dictionary = (ep.get("mode", {}) as Dictionary).get("boss", {})
		for d: Dictionary in [ep.get("title", {}), boss.get("name", {})]:
			for s: Variant in d.values():
				var w := f.get_string_size(str(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
				_check(w <= 776.0, "%s: \"%s\" is %.0f wide" % [ep["id"], s, w])
	_done += 1
