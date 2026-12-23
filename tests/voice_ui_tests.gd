extends SceneTree
## Headless tests for the narration-arrival hooks of the screens (voice_ready) and the bedtime Space key.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/voice_ui_tests.gd --quit-after 3000

var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	var tests: Array[Callable] = [test_listen_no_restart, test_listen_picker_stable, test_story_hook, test_bedtime_space]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _open(path: String, args: Dictionary) -> Control:
	root.size = Vector2i(1280, 720)
	var n: Control = (load(path) as GDScript).new()
	n.set("args", args)
	n.set_anchors_preset(Control.PRESET_TOP_LEFT)
	n.size = Vector2(1280, 720)
	root.add_child(n)
	n.size = Vector2(1280, 720)
	await process_frame
	await process_frame
	return n


func test_listen_no_restart() -> Array:
	var e: Array = []
	var n: Control = await _open("res://src/ui/listen.gd", {})
	var k := -1
	for i in n.entries.size():
		var ent: Dictionary = n.entries[i]
		if not ent["locked"] and int(ent["voiced"]) > 0 and (ent["beats"] as Array).size() <= i:
			k = i
			break
	if k < 0:
		print("  (no voiced unlocked entry with index >= beat count: skipped)")
	else:
		n.play_entry(k)
		await process_frame
		var bi: int = n.bi
		n._bt = 4.0
		n.voice_ready()
		if bi != n.bi or float(n._bt) != 4.0:
			e.append("voice_ready restarted the playing beat (bt=%s)" % str(n._bt))
	n.queue_free()
	await process_frame
	return e


func test_listen_picker_stable() -> Array:
	var e: Array = []
	var n: Control = await _open("res://src/ui/listen.gd", {})
	var before: Node = n._pick_sc
	n.voice_ready()
	if before == null or n._pick_sc != before:
		e.append("picker was rebuilt although no recording count changed")
	n.queue_free()
	await process_frame
	return e


func test_story_hook() -> Array:
	var e: Array = []
	var scr: GDScript = load("res://src/ui/story.gd")
	var n: Control = scr.new()
	if not n.has_method("voice_ready"):
		e.append("story has no voice_ready")
	n.free()
	return e


func test_bedtime_space() -> Array:
	var e: Array = []
	var n: Control = await _open("res://src/ui/bedtime.gd", {"playlist": "dung_nuoc"})
	if not n.in_player:
		e.append("player did not open")
	else:
		var was: bool = n.playing
		var ev := InputEventKey.new()
		ev.keycode = KEY_SPACE
		ev.physical_keycode = KEY_SPACE
		ev.pressed = true
		root.push_input(ev)
		var up: InputEventKey = ev.duplicate()
		up.pressed = false
		root.push_input(up)
		await process_frame
		if n.playing == was:
			e.append("Space did not toggle once (playing stayed %s)" % str(was))
	n.queue_free()
	await process_frame
	return e
