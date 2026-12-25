extends SceneTree
## Headless tests for the living title picture (src/ui/title_scene.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/title_scene_tests.gd --quit-after 3000

const VIEWS: Array[Vector2] = [Vector2(1280, 720), Vector2(1400, 720), Vector2(1558, 720), Vector2(1728, 720)]

var TS: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	TS = load("res://src/ui/title_scene.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_title_scene_tests_save.json"
	var tests: Array[Callable] = [test_fit, test_tree, test_steps_do_not_grow, test_rest_and_wake, test_hidden_and_focus, test_reduced, test_plain_modes, test_switch_off_while_open, test_birds]
	for t in tests:
		_save.d = _save._defaults()
		_save.d["reduce_motion"] = false
		_save.d["low_fx"] = false
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _make() -> Control:
	var s: Control = TS.new()
	root.add_child(s)
	await process_frame
	return s


func _drop(s: Control) -> void:
	s.queue_free()
	await process_frame


func test_fit() -> Array:
	var e: Array = []
	var a: Dictionary = TS.fit(Vector2(1280, 720))
	if absf(a.k - 1.25) > 0.001 or not (a.off as Vector2).is_equal_approx(Vector2(0, -80)):
		e.append("1280x720: %s" % a)
	var b: Dictionary = TS.fit(Vector2(1558, 720))
	if absf(b.off.y + 188.6) > 0.5:
		e.append("1558x720: %s" % b)
	for w in range(1280, 1729, 16):
		var f: Dictionary = TS.fit(Vector2(w, 720))
		if f.off.y > 0.001 or f.off.y < 720 - 683 * f.k - 0.001 or f.off.x > 0.001:
			e.append("gap at width %d: %s" % [w, f])
	for v in VIEWS:
		var areas: Array[Rect2] = TS.keep_clear(v)
		if areas.size() != 2 or areas[0].position.y < 419.0:
			e.append("rower not held under the buttons at %s: %s" % [v, areas])
	return e


func test_tree() -> Array:
	var e: Array = []
	var s := await _make()
	for n in ["Art", "Live", "Beat"]:
		if s.get_node_or_null(n) == null:
			e.append("missing " + n)
	if s.mouse_filter != Control.MOUSE_FILTER_IGNORE or s.get_node("Live").mouse_filter != Control.MOUSE_FILTER_IGNORE:
		e.append("the picture must not take clicks")
	if not s.get_node("Beat").is_stopped():
		e.append("the beat must not start by itself in headless runs")
	if s.is_processing() or s.size.x <= 0:
		e.append("processing, or no size")
	await _drop(s)
	return e


func test_steps_do_not_grow() -> Array:
	var e: Array = []
	var s := await _make()
	s.step()
	await process_frame
	var kids := s.get_child_count()
	var objects := Performance.get_monitor(Performance.OBJECT_COUNT)
	for i in 200:
		s.step()
	if s.get_child_count() != kids or Performance.get_monitor(Performance.OBJECT_COUNT) != objects:
		e.append("steps create nodes or objects")
	await _drop(s)
	return e


func test_rest_and_wake() -> Array:
	var e: Array = []
	var s := await _make()
	var beat: Timer = s.get_node("Beat")
	s.wake()
	for i in 79:
		s.step()
	if beat.is_stopped():
		e.append("stopped too early")
	s.step()
	if not beat.is_stopped():
		e.append("still running after 80 quiet beats")
	var ev := InputEventKey.new()
	ev.keycode = KEY_F9
	ev.pressed = true
	root.push_input(ev)
	if beat.is_stopped() or s.quiet != 0:
		e.append("input did not wake it")
	await _drop(s)
	return e


func test_hidden_and_focus() -> Array:
	var e: Array = []
	var s := await _make()
	var beat: Timer = s.get_node("Beat")
	s.wake()
	s.hide()
	if not beat.is_stopped():
		e.append("runs while hidden")
	s.wake()
	if not beat.is_stopped():
		e.append("woke while hidden")
	s.show()
	s.wake()
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	if not beat.is_stopped():
		e.append("runs without focus")
	await _drop(s)
	return e


func test_reduced() -> Array:
	var e: Array = []
	for key in ["reduce_motion", "low_fx"]:
		_save.d["reduce_motion"] = false
		_save.d["low_fx"] = false
		_save.d[key] = true
		var s := await _make()
		if s.find_children("*", "Timer", true, false).size() != 0:
			e.append("%s: a Timer exists" % key)
		s.wake()
		if s.tick != 0 or s.birds_on or not TS.live_drawn():
			e.append("%s: should show the still first plate" % key)
		await _drop(s)
	return e


func test_plain_modes() -> Array:
	var e: Array = []
	for key in ["high_contrast", "dyslexia"]:
		_save.d["high_contrast"] = false
		_save.d["dyslexia"] = false
		_save.d[key] = true
		if TS.live_drawn() or TS.live_allowed():
			e.append("%s: marks drawn over the picture" % key)
	return e


func test_switch_off_while_open() -> Array:
	var e: Array = []
	var s := await _make()
	s.wake()
	for i in 30:
		s.step()
	_save.d["reduce_motion"] = true
	s.step()
	if not s.get_node("Beat").is_stopped() or s.tick != 0 or s.birds_on:
		e.append("did not settle when motion was switched off")
	await _drop(s)
	return e


func test_birds() -> Array:
	var e: Array = []
	var s := await _make()
	for i in 11:
		s.step()
	if s.birds_on:
		e.append("birds before beat 12")
	s.step()
	if not s.birds_on:
		e.append("no birds at beat 12")
	while s.tick < 80:
		s.step()
	# the resting frame after 20 s has the flock on the sun (centre 719, 383, radius 100)
	if not s.birds_on or (s.bird_at as Vector2).distance_to(Vector2(719, 383)) > 100.0:
		e.append("resting frame: birds at %s" % s.bird_at)
	while s.birds_on and s.tick < 400:
		s.step()
	var gone: int = s.tick
	while not s.birds_on and s.tick < 400:
		s.step()
	if s.tick - gone != 40:
		e.append("pause between flights is %d" % (s.tick - gone))
	await _drop(s)
	return e
