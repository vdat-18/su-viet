extends SceneTree
## "Vo duong" plays each demo twice, then rests: no node processes and the replay button is offered. Reduced motion
## shows the resting frame at once, without the button. On a phone canvas the demo stands beside its text.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/vo_duong_idle_tests.gd --quit-after 100000

var _pass := 0
var _fail := 0
var _save: Node
var _ui: GDScript
var _platform: GDScript


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", what)


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_ui = load("res://src/ui/ui.gd")
	_platform = load("res://src/core/platform.gd")
	var loc: Node = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path := str(_save.path)
	_save.path = "user://_vo_duong_idle_tests_save.json"
	_save.d = _save._defaults()
	loc.lang = "vi"
	loc.bilingual = false
	await _plays_then_rests()
	await _layouts()
	_line_roles(loc)
	await _still()
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _open(size: Vector2i, args := {}) -> Control:
	var sv := SubViewport.new()
	sv.size = size
	root.add_child(sv)
	var holder := Control.new()
	holder.theme = _ui.make_theme()
	holder.size = Vector2(size)
	sv.add_child(holder)
	var s: Control = load("res://src/ui/vo_duong.gd").new()
	s.args = args
	holder.add_child(s)
	_ui.full(s)
	for i in 6:
		await process_frame
	return s


func _close(s: Control) -> void:
	s.get_viewport().queue_free()
	await process_frame


func _rect(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


func _plays_then_rests() -> void:
	var s := await _open(Vector2i(1280, 720))
	_check(not s.platform_idle(), "a demo plays on arrival")
	_check(not s._replay.is_visible_in_tree(), "no replay button while it plays")
	s.show_topic("strike")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		await process_frame
	_check(s.platform_idle(), "idle 6 s after a topic change")
	var d: Dictionary = _platform.scan(s)
	_check(int(d["processing"]) == 0, "nothing processes at rest: %s" % str(d.get("who", "")))
	_check(int(d["tweens"]) == 0 and int(d["timers"]) == 0, "no tween or timer at rest")
	_check(s._replay.is_visible_in_tree(), "replay is offered at rest")
	_check(is_equal_approx(s._demo.t, s._demo.key_frame() * s._demo.PERIOD), "it rests on the key frame")
	s._replay.grab_focus()
	s._replay.pressed.emit()
	_check(not s.platform_idle() and not s._replay.visible, "replay plays again and hides")
	_check(s.get_viewport().gui_get_focus_owner() == s._topic_btns["strike"], "focus goes back to the topic")
	# whole loops, counted without waiting
	for w: String in s.WEAPON_IDS:
		for tp: String in s.TOPICS:
			s.set_weapon(w)
			s.show_topic(tp)
			var played := 0.0
			while s._demo.is_processing() and played < 20.0:
				s._demo._process(0.1)
				played += 0.1
			_check(played > 4.6 and played < 5.1, "%s %s plays two loops, took %.1f" % [w, tp, played])
			await process_frame
	await _close(s)


func _layouts() -> void:
	for scale in [100, 130]:
		_save.set_v("text_scale", scale)
		for size: Vector2i in [Vector2i(1280, 720), Vector2i(1558, 720)]:
			var s := await _open(size, {"weapon": "cheo", "topic": "stake"})
			var tag := "%d at %d%%" % [size.x, scale]
			var demo := _rect(s._demo)
			var text := _rect(s._scroll)
			if size.x >= 1500:
				_check(demo.end.x <= text.position.x and demo.size.y > 300.0, tag + ": demo beside the text, full height")
			else:
				_check(demo.end.y <= text.position.y and text.size.y > 150.0, tag + ": demo over the text, text has room: %s" % text)
			_check(Rect2(Vector2.ZERO, Vector2(size)).encloses(demo) and text.end.x <= size.x, tag + ": on screen")
			s._demo._process(99.0)
			for i in 3:
				await process_frame
			var r := _rect(s._replay)
			_check(demo.encloses(r) and r.size.y >= 55.5, tag + ": replay button inside the demo: %s in %s" % [r, demo])
			for tp: String in s.TOPICS:
				s.show_topic(tp)
				await process_frame
				var d: Control = s._demo
				var foe_end: float = d._foe.x + d._fig * 0.5
				_check(foe_end < r.position.x - demo.position.x or d._foe.y + 4.0 < r.position.y - demo.position.y, tag + ": foe clear of the replay button")
			await _close(s)
	_save.set_v("text_scale", 100)


func _line_roles(loc: Node) -> void:
	var s: Control = load("res://src/ui/vo_duong.gd").new()
	root.add_child(s)
	var roles := func(tp: String) -> Array:
		return s.lines_for(tp, "cung").map(func(l: Array) -> String: return l[3])
	_check(roles.call("attack") == ["rule", "rule", "key_now", "key", "key", "note"], "attack roles: %s" % str(roles.call("attack")))
	_check("special" in roles.call("special"), "special line keeps its role")
	_check("history" in roles.call("stake") and not "note" in roles.call("stake"), "history line on stakes")
	_check("fam_bong" in roles.call("boons"), "families are marked")
	var now: String = _platform.input_hint()
	var first: String = str(s.lines_for("attack", "cung")[2][0])
	_check(first.begins_with(loc.t({"keyboard": "vd_keys", "gamepad": "vd_pad", "touch": "vd_touch"}[now]).get_slice("%", 0)), "input in use comes first")
	loc.bilingual = true
	_check(roles.call("stake").count("history") == 2, "second language of the history stays in its well")
	_check("other" in roles.call("attack"), "second language under a rule")
	loc.bilingual = false
	s.queue_free()


func _still() -> void:
	for key: String in ["reduce_motion", "low_fx"]:
		_save.set_v(key, true)
		var s := await _open(Vector2i(1280, 720))
		for tp: String in s.TOPICS:
			s.show_topic(tp)
			_check(s.platform_idle(), "%s: %s is still at once" % [key, tp])
			_check(int(_platform.scan(s)["processing"]) == 0, "%s: %s nothing processes" % [key, tp])
			await process_frame
		_check(s._replay == null and s.find_children("*", "Button", true, false).all(func(b: Button) -> bool: return b.text != root.get_node("Loc").t("ck_replay")), key + ": no replay button")
		await _close(s)
		_save.set_v(key, false)
