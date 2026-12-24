extends SceneTree
## Battle HUD cues: "special ready" label, rebound key in the hint, low-health pulse, hazard wind-up tokens, no overlap.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hud_cue_tests.gd --quit-after 3000

var _fail := 0


func _initialize() -> void:
	await process_frame
	var save: Node = root.get_node("Save")
	var before := JSON.stringify(save.d)
	for size in [Vector2i(1280, 720), Vector2i(844, 390)]:
		for touch in [false, true]:
			await _run(save, size, touch)
	await _tokens()
	save.d = JSON.parse_string(before)
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  " + what)


func _make(episode := "ep00_tiensu_dongson") -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": episode, "no_brief": true, "helper_asked": true})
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


func _refresh(r: Node) -> void:
	r._hud_text_ms = -1000
	r._update_hud()


func _run(save: Node, size: Vector2i, touch: bool) -> void:
	var tag := "%dx%d touch=%s" % [size.x, size.y, touch]
	root.size = size
	save.d["touch"] = touch
	save.d["reduce_motion"] = false
	save.d["low_fx"] = false
	var r: Node = await _make()
	r.meter = 50.0
	_refresh(r)
	_check(not r.hud_ready.visible, tag + ": no label before the meter is full")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F
	InputMap.action_erase_events("special")
	InputMap.action_add_event("special", ev)
	r.meter = 100.0
	_refresh(r)
	_check(r.hud_ready.visible, tag + ": label when full")
	_check(r.hud_ready.text.ends_with("[F]") != r.hud_touchy, tag + ": label key: " + r.hud_ready.text)
	_check(r.hud_touchy or r.hud_hint.text.contains("F "), tag + ": hint key: " + r.hud_hint.text)
	_check(not r.hud_hint.text.contains("{key}"), tag + ": placeholder left")
	for i in 3:
		await process_frame
	var font_w: float = r.hud_ready.get_theme_font("font").get_string_size(r.hud_ready.text, HORIZONTAL_ALIGNMENT_LEFT, -1, r.hud_ready.get_theme_font_size("font_size")).x
	_check(font_w <= r.hud_meter.size.x, tag + ": label wider than the meter")
	if tag == "1280x720 touch=false":
		var p: Node = r.hud_meter
		while p.get_parent() != r.ui:
			p = p.get_parent()
		print("plate ", (p as Control).get_global_rect(), " label ", r.hud_ready.get_global_rect())
	var plate: Control = r.hud_meter
	while plate.get_parent() != r.ui:
		plate = plate.get_parent()
	var mine := plate.get_global_rect()
	for c in r.ui.get_children():
		if c == plate or not (c is Control) or not c.visible or c == r.touch or c == r.bark_panel:
			continue
		var other: Rect2 = (c as Control).get_global_rect()
		_check(not mine.intersects(other), "%s: top plate %s overlaps %s %s" % [tag, mine, c, other])
	if r.touch:
		for n in ["attack", "dash", "stake", "special"]:
			var b: Vector3 = r.touch._btn(n)
			_check(not mine.intersects(Rect2(b.x - b.z, b.y - b.z, b.z * 2.0, b.z * 2.0)), tag + ": plate over " + n)
	r.player.hp = r.player.max_hp * 0.2
	_refresh(r)
	_check(r.hud_hp.modulate != Color.WHITE, tag + ": pulse when low")
	save.d["reduce_motion"] = true
	_refresh(r)
	var tint: Color = r.hud_hp.modulate
	await create_timer(0.15).timeout
	_refresh(r)
	_check(tint != Color.WHITE and r.hud_hp.modulate == tint, tag + ": steady tint with reduce motion")
	r.player.hp = r.player.max_hp * 0.5
	_refresh(r)
	_check(r.hud_hp.modulate == Color.WHITE, tag + ": restored above 30%")
	r.meter = 0.0
	_refresh(r)
	_check(not r.hud_ready.visible, tag + ": label gone after use")
	await _free(r)


func _tokens() -> void:
	var cl: GDScript = load("res://src/core/combat_logic.gd")
	var r: Node = await _make()
	r._spawn("heavy", r.player.position + Vector2(500, 0))
	var boss: Node = r.enemies.back()
	boss.set_meta("hazard", true)
	boss.wind_kind = "hazard"
	boss.wind_t = 5.0
	boss.spawn_t = 99.0
	for i in 5:
		r._spawn("archer", r.player.position + Vector2(300, -200 + i * 90))
		var e: Node = r.enemies.back()
		e.spawn_t = 0.0
		e.shoot_cd = 0.0
	r._update_enemies(0.016)
	var n: int = r.enemies.filter(func(u): return u.wind_t > 0.0 and u.wind_kind == "archer").size()
	_check(n == cl.tokens(r.diff), "hazard wind-up took an archer token: %d of %d" % [n, cl.tokens(r.diff)])
	await _free(r)
