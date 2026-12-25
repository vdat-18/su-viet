extends SceneTree
## Phone battle HUD: the touch practice ring, the hint plate that covers no control, when the wave hint shows.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/touch_hud_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_touch_hud_test_save.json"
	_save.d = _save._defaults()
	for t in [test_ring, test_hint_clear, test_hint_when]:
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


func _make(episode := "ep00_tiensu_dongson") -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": episode, "no_brief": true, "helper_asked": true, "difficulty": "normal"})
	root.add_child(r)
	await _frames(3)
	r.state = "play"
	r.set_process(false)
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	await _frames(2)


func _refresh(r: Node) -> void:
	for i in 3:
		r._hud_text_ms = -1000
		r._update_hud()
		await process_frame


func test_ring() -> void:
	_save.d["touch"] = true
	for lefty in [false, true]:
		_set_left(lefty)
		var r: Node = await _make()
		var tc: Control = r.touch
		for step in 3:
			r.tut = step
			await _refresh(r)
			var want: Vector2 = tc._stick_home()
			if step > 0:
				var b: Vector3 = tc._btn("attack" if step == 1 else "dash")
				want = Vector2(b.x, b.y)
			_check(tc.ring != null and tc.ring.visible and tc.ring.position.is_equal_approx(want), "lefty=%s: ring on step %d" % [lefty, step])
			var half: float = tc.get_viewport_rect().size.x * 0.5
			_check((tc.ring.position.x < half) == ((step == 0) != lefty), "lefty=%s: step %d on the right side of the screen" % [lefty, step])
		_save.d["reduce_motion"] = true
		await _frames(3)
		_check(tc.ring.scale == Vector2.ONE, "static with reduced motion")
		_save.d["reduce_motion"] = false
		var skip: Button = r.tut_box.find_children("*", "Button", true, false)[0]
		skip.pressed.emit()
		_check(r.tut == -1 and not tc.ring.visible, "skip clears the ring at once")
		await _free(r)
	_set_left(false)


func _set_left(on: bool) -> void:
	_save.d["km_touch_hand"] = "left" if on else "right"


func test_hint_clear() -> void:
	_save.d["touch"] = true
	for size in [Vector2i(1280, 720), Vector2i(844, 390)]:
		root.size = size
		for lefty in [false, true]:
			_set_left(lefty)
			var r: Node = await _make("ep11_bachdang938")
			r.tut = -1
			r.phase = "prep"
			r.bark_t = 5.0
			r.bark_text.text = "[b]Ngô Quyền[/b]\n" + "Giữ vững hàng ngũ, chờ nước rút rồi đánh. ".repeat(2)
			r._show_boss_bar({"name": {"vi": "Tướng địch", "en": "Enemy commander"}})
			var longest := ""
			for key in ["hint_waves_t", "hint_prep_t", "hint_rise", "hint_high", "hint_ebb"]:
				var s: String = root.get_node("Loc").t(key)
				if s.length() > longest.length():
					longest = s
			for phase in ["prep", "rise", "high", "ebb", "waves"]:
				r.tide_mode = phase != "waves"
				r.phase = phase
				r.cycle = 0
				await _refresh(r)
				r._place_bark()
				var tag := "%s lefty=%s %s" % [size, lefty, phase]
				var p: Control = r.hud_hint_plate
				_check(p.visible and r.hud_hint.get_theme_font_size("font_size") >= 28, tag + ": hint shown at 28")
				var box := p.get_global_rect()
				_check(Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(box) and box.size.y < 190.0, tag + ": on screen " + str(box))
				var others: Array = [r.hud_top, r.hud_tb, r.bark_panel, r.hud_boss, r.hud_boss_name]
				if r.hud_info.visible:
					others.append(r.hud_info)
				if r.ready_btn.visible:
					others.append(r.ready_btn)
				for b in r.hud_cmd:
					others.append(b)
				others.append_array(r.ui.get_children().filter(func(n): return n.get("run") == r))  # minimap
				for c: Control in others:
					_check(not box.intersects(c.get_global_rect()), "%s: covers %s %s / %s" % [tag, c.get_class(), c.get_global_rect(), box])
				for n in ["attack", "dash", "stake", "special"]:
					var b: Vector3 = r.touch._btn(n)
					var near := Vector2(b.x, b.y).clamp(box.position, box.end)
					_check(near.distance_to(Vector2(b.x, b.y)) > b.z, "%s: covers %s" % [tag, n])
				var home: Vector2 = r.touch._stick_home()
				_check(home.clamp(box.position, box.end).distance_to(home) > 90.0, tag + ": covers the stick")
			await _free(r)
	_set_left(false)
	root.size = Vector2i(1280, 720)


func test_hint_when() -> void:
	for touch in [false, true]:
		_save.d["touch"] = touch
		for c in [[0, 0, 0, true], [1, 0, 0, true], [2, 0, 0, false], [1, 1, 0, false], [0, 0, 1, false]]:  # wins, deaths, wave index, shown
			_save.d["wins"] = c[0]
			_save.d["deaths"] = c[1]
			var r: Node = await _make()
			r.tut = -1
			r.tide_mode = false
			r.cycle = c[2]
			await _refresh(r)
			_check((r.hud_hint.text != "") == c[3], "touch=%s wins=%s deaths=%s wave %d: '%s'" % [touch, _save.d["wins"], _save.d["deaths"], c[2] + 1, r.hud_hint.text])
			if touch:
				_check(r.hud_hint_plate.visible == c[3], "no empty plate")
			r.tide_mode = true
			r.phase = "high"
			await _refresh(r)
			_check(r.hud_hint.text != "", "tide hints always show")
			r.tide_mode = false
			await _free(r)
	_save.d["wins"] = 0
	_save.d["deaths"] = 0
