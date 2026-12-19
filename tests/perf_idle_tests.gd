extends SceneTree
## Idle-cost checks for the screens that used to work every frame (journey pulse, memory clock, mute button, web guard, platform).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/perf_idle_tests.gd --quit-after 3000

var _fail := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  " + what)


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(844, 390)
	# journey: 60 simulated frames redraw the pulse at most ~20 times a second
	var j: Control = load("res://src/ui/journey.gd").new()
	j.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(j)
	await process_frame
	await process_frame
	var pulse: Control = j.get("_pulse")
	if pulse == null:
		print("journey has no pulse here (everything done?) - skipped")
	else:
		var flagged := 0
		j.set("_since_draw", 0.0)
		for i in 60:
			var before: float = j.get("_since_draw")
			j._process(1.0 / 60.0)
			if float(j.get("_since_draw")) < before + 1.0 / 60.0 - 0.0001:
				flagged += 1
		_check(flagged <= 22, "journey flags %d redraws in 60 frames (want <= 22)" % flagged)
	j.queue_free()
	# memory: label text is rewritten once per second, not per frame
	var m: Control = load("res://src/ui/memory.gd").new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(m)
	await process_frame
	m.set("_running", true)
	m.set("_finished", false)
	var lbl: Label = m.get("_stats_time")
	var changes := 0
	var last := lbl.text
	for i in 120:
		m._process(1.0 / 60.0)
		if lbl.text != last:
			changes += 1
			last = lbl.text
	_check(changes <= 3, "memory clock label changed %d times in 2 s (want <= 3)" % changes)
	m.queue_free()
	# mute button / webguard / platform: no per-frame processing, a timer instead
	var mb: Node = load("res://src/ui/mute_button.gd").new()
	root.add_child(mb)
	await process_frame
	_check(not mb.is_processing(), "mute button must not process every frame")
	_check(mb.get_children().any(func(c): return c is Timer), "mute button needs a timer")
	mb.queue_free()
	var wg: Node = load("res://src/core/webguard.gd").new()
	root.add_child(wg)
	await process_frame
	_check(not wg.is_processing(), "webguard must not process every frame")
	wg.queue_free()
	var pl: Node = root.get_node_or_null("PlatformSetup")
	if pl != null:
		_check(not pl.is_processing(), "platform must not process every frame")
	print("---- perf idle: %d fail" % _fail)
	quit(0 if _fail == 0 else 1)
