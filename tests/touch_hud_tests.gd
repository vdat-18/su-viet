extends SceneTree
## Phone battle HUD: the touch practice ring, and a spoken line that covers no control.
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
	for t in [test_ring, test_line_clear, test_glass, test_words_in_3d]:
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


## A fighter under a button can be seen: that button turns to glass, and back again when he has gone.
func test_glass() -> void:
	var r := await _make()
	var tc: Control = r.touch
	var b: Vector3 = tc._btn("special")
	var on: Array[Vector2] = [Vector2(b.x, b.y)]
	var off: Array[Vector2] = [Vector2(400, 300)]
	tc.fighters_at(on)
	tc.fade(1.0)
	_check(is_equal_approx(tc.special.modulate.a, tc.CLEAR) and tc.faces.modulate.a == 1.0, "only the special is glass")
	tc.fighters_at(off)
	tc.fade(1.0)
	_check(tc.special.modulate.a == 1.0, "and full again")
	await _free(r)


func _set_left(on: bool) -> void:
	_save.d["km_touch_hand"] = "left" if on else "right"


func test_line_clear() -> void:
	_save.d["touch"] = true
	for size in [Vector2i(1280, 720), Vector2i(844, 390)]:
		root.size = size
		for lefty in [false, true]:
			_set_left(lefty)
			var r: Node = await _make("ep11_bachdang938")
			r.tut = -1
			r.phase = "prep"
			r._show_boss_bar({"name": {"vi": "Tướng địch", "en": "Enemy commander"}})
			for phase in ["prep", "rise", "high", "ebb", "waves"]:
				r.tide_mode = phase != "waves"
				r.phase = phase
				r.cycle = 0
				await _refresh(r)
				r.clear_say()
				r.say_line("ngo_quyen", "Ngô Quyền", "Giữ vững hàng ngũ, chờ nước rút rồi đánh!")
				r._place_bark()
				await process_frame
				var tag := "%s lefty=%s %s" % [size, lefty, phase]
				var p: Control = r.bark_panel
				_check(p.visible, tag + ": the line shows")
				var box := p.get_global_rect()
				_check(Rect2(Vector2.ZERO, r.get_viewport_rect().size).encloses(box) and box.size.y < 190.0, tag + ": on screen " + str(box))
				var others: Array = [r.hud_top, r.hud_tb, r.hud_boss, r.hud_boss_name]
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


## 3D view: words over a place come back into the picture and out from under the plates, the small map and the thumb buttons.
func test_words_in_3d() -> void:
	_save.d["touch"] = true
	root.size = Vector2i(844, 390)
	_set_left(false)
	var r: Node = await _make("ep00_tiensu_dongson")
	await _refresh(r)
	r.call("_note_hud_rects")
	var x = load("res://src/view3d/extras.gd").new()
	x.run = r
	var screen := Rect2(0, 0, float(r.VW), float(r.H))
	var half := 90.0
	var under := 0
	var moved := 0
	for ix in 27:
		for iy in 13:
			var at := Vector2(screen.size.x * ix / 26.0, screen.size.y * iy / 12.0)
			x.said.clear()
			var to: Vector2 = x.fit(screen, at, half, 30.0, 18.0)
			moved += int(to != at)
			var words := Rect2(to.x - half, to.y - 30.0, half * 2.0, 48.0)
			if not screen.encloses(words):
				under += 1
			for h: Rect2 in r._hud_rects:
				if h.grow(-12.5).intersects(words):
					under += 1
	_check(r._hud_rects.size() > 5 and moved > 20, "the words of the 3D view make way for the HUD (%d rects, %d moved)" % [r._hud_rects.size(), moved])
	_check(under == 0, "words of the 3D view stay readable: %d places left under the HUD" % under)
	x.said.clear()
	_check(x.fit(screen, screen.get_center() + Vector2(-120, 0), half, 30.0, 18.0) == screen.get_center() + Vector2(-120, 0), "words in the open stay where they are")
	x.fit(screen, screen.get_center() + Vector2(-100, 5), half, 30.0, 18.0)
	_check(x.said.size() == 2 and not x.said[0].grow(-0.5).intersects(x.said[1]), "two words over one spot do not lie on each other")
	await _free(r)
