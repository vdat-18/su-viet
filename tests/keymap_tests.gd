extends SceneTree
## Headless tests for src/core/keymap.gd (defaults, presets, conflicts, swap, sanitise, save round trip, InputMap).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/keymap_tests.gd --quit-after 3000
## The real save is restored afterwards.

var K: GDScript
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	K = load("res://src/core/keymap.gd")
	_save = root.get_node("Save")
	var before := JSON.stringify(_save.d)
	for t in [test_defaults, test_presets, test_conflict_swap, test_last_key, test_sanitize, test_roundtrip, test_apply, test_touch, test_strings, test_screen]:
		var errs: Array = []
		t.call(errs)
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = JSON.parse_string(before)
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _eq(errs: Array, got: Variant, want: Variant, what: String) -> void:
	if got != want:
		errs.append("%s: got %s want %s" % [what, str(got), str(want)])


func test_defaults(errs: Array) -> void:
	var d = K.default_data()
	_eq(errs, K.key_of(d, "move_up", 0), KEY_W, "w")
	_eq(errs, K.key_of(d, "pause", 0), KEY_ESCAPE, "esc")
	_eq(errs, K.pad_of(d, "pause"), JOY_BUTTON_START, "start")
	_eq(errs, K.detect_preset(d), "wasd", "preset")
	_eq(errs, K.is_locked("pause", 0), true, "locked")
	for a in K.ACTIONS:
		if K.key_count(d, a) < 1:
			errs.append("no key for " + a)


func test_presets(errs: Array) -> void:
	for p in K.PRESETS:
		var d = K.preset_data(p)
		_eq(errs, K.detect_preset(d), p, "detect " + p)
		var copy = K.sanitize(K.to_dict(d))
		_eq(errs, copy["keys"], d["keys"], "sanitize keeps " + p)  # a preset has no clash
	_eq(errs, K.key_of(K.preset_data("lefty"), "move_left", 0), KEY_J, "lefty J")
	_eq(errs, K.key_of(K.preset_data("arrows"), "move_left", 0), KEY_LEFT, "arrows")


func test_conflict_swap(errs: Array) -> void:
	var d = K.default_data()
	_eq(errs, K.key_conflict(d, "attack", 0, KEY_E), "stake", "conflict found")
	_eq(errs, K.set_key(d, "attack", 0, KEY_E), "conflict", "no swap")
	_eq(errs, K.key_of(d, "attack", 0), KEY_J, "unchanged")
	_eq(errs, K.set_key(d, "attack", 0, KEY_E, true), "ok", "swap")
	_eq(errs, K.key_of(d, "attack", 0), KEY_E, "attack E")
	_eq(errs, K.key_of(d, "stake", 0), KEY_J, "stake J")
	_eq(errs, K.set_key(d, "attack", 0, KEY_ESCAPE), "blocked", "esc blocked")
	_eq(errs, K.set_key(d, "pause", 0, KEY_Q), "locked", "pause slot 1 locked")
	_eq(errs, K.set_key(d, "pause", 1, KEY_ESCAPE), "blocked", "esc not on slot 2")
	_eq(errs, K.set_key(d, "dash", 0, KEY_SPACE), "same", "same")
	_eq(errs, K.set_pad(d, "attack", JOY_BUTTON_A), "conflict", "pad conflict")
	_eq(errs, K.set_pad(d, "attack", JOY_BUTTON_A, true), "ok", "pad swap")
	_eq(errs, K.pad_of(d, "dash"), JOY_BUTTON_X, "dash got X")


func test_last_key(errs: Array) -> void:
	var d = K.default_data()
	_eq(errs, K.set_key(d, "cmd_follow", 0, 0), "last", "cannot clear only key")
	_eq(errs, K.set_key(d, "attack", 1, 0), "ok", "clear second")
	_eq(errs, K.set_key(d, "attack", 0, 0), "last", "last key")
	_eq(errs, K.set_pad(d, "pause", -1), "last", "pause pad kept")
	_eq(errs, K.set_pad(d, "stake", -1), "ok", "other pad clearable")
	# swap that would empty another action is refused
	_eq(errs, K.set_key(d, "attack", 1, KEY_1, true), "last", "swap would empty cmd_follow")
	_eq(errs, K.key_of(d, "cmd_follow", 0), KEY_1, "cmd_follow intact")


func test_sanitize(errs: Array) -> void:
	var bad := {"keys": {"pause": [KEY_Q, 0], "attack": [0, 0], "dash": [KEY_J, KEY_ESCAPE], "move_up": "junk"}, "pad": {"pause": -1, "attack": 999}}
	K.sanitize(bad)
	_eq(errs, K.key_of(bad, "pause", 0), KEY_ESCAPE, "pause esc forced")
	_eq(errs, K.pad_of(bad, "pause"), JOY_BUTTON_START, "pause pad forced")
	for a in K.ACTIONS:
		if K.key_count(bad, a) < 1:
			errs.append("empty " + a)
	var seen := {}
	for a in K.ACTIONS:
		for c in K.preset_data("wasd")["keys"][a]:
			pass
	for a in K.ACTIONS:
		for i in 2:
			var c = K.key_of(bad, a, i)
			if c != 0 and seen.has(c) :
				errs.append("duplicate key %d" % c)
			seen[c] = true
	_eq(errs, K.from_dict("garbage")["keys"], K.default_data()["keys"], "garbage gives defaults")


func test_roundtrip(errs: Array) -> void:
	var d = K.preset_data("lefty")
	K.set_key(d, "attack", 0, KEY_Y)
	K.save_data(d)
	_save.d = JSON.parse_string(JSON.stringify(_save.d))  # as if reloaded from disk (ints become floats)
	var back = K.load_saved()
	_eq(errs, back["keys"], d["keys"], "keys survive")
	_eq(errs, back["pad"], d["pad"], "pad survives")
	_eq(errs, str(_save.get_v("km_preset")), "custom", "preset name")


func test_apply(errs: Array) -> void:
	var d = K.preset_data("arrows")
	K.apply(d)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_Z
	_eq(errs, InputMap.action_has_event("attack", ev), true, "Z attacks")
	ev.physical_keycode = KEY_J
	_eq(errs, InputMap.action_has_event("attack", ev), false, "J no longer attacks")
	ev.physical_keycode = KEY_ESCAPE
	_eq(errs, InputMap.action_has_event("pause", ev), true, "Esc pauses")
	var mouse := false
	for e in InputMap.action_get_events("attack"):
		if e is InputEventMouseButton:
			mouse = true
	_eq(errs, mouse, true, "mouse event kept")
	_eq(errs, InputMap.has_action("cmd_charge"), true, "cmd action exists")
	K.apply(K.default_data())
	ev.physical_keycode = KEY_J
	_eq(errs, InputMap.action_has_event("attack", ev), true, "back to J")


func test_touch(errs: Array) -> void:
	_save.d.erase("km_touch_size")
	_eq(errs, K.touch_scale(), 1.0, "default M")
	K.set_touch_size("l")
	_eq(errs, K.touch_scale(), 1.2, "L")
	K.set_touch_size("zzz")
	_eq(errs, K.touch_size(), "l", "bad size ignored")
	_eq(errs, K.touch_left_handed(), false, "right default")
	K.set_touch_left_handed(true)
	_eq(errs, K.touch_left_handed(), true, "left")


func test_strings(errs: Array) -> void:
	for a in K.ACTIONS:
		if K.text("km_act_" + a) == "km_act_" + a:
			errs.append("missing string for " + a)
	for p in K.PRESETS:
		if K.text("km_preset_" + p).begins_with("km_"):
			errs.append("missing preset string " + p)
	var lines = K.pad_layout_lines(K.default_data())
	_eq(errs, lines.size(), K.PAD_ACTIONS.size() + 1, "pad lines")


func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	e.pressed = true
	return e


func test_screen(errs: Array) -> void:
	K.apply(K.default_data())
	_save.d.erase("km_keys")
	_save.d.erase("km_pad")
	var scr: Control = load("res://src/ui/keymap_screen.gd").new()
	root.add_child(scr)
	await process_frame
	scr._begin("attack", 0)
	_eq(errs, scr._listen_box.visible, true, "prompt visible")
	scr._guard = 0.0
	scr._input(_key(KEY_ESCAPE))
	_eq(errs, scr._listen_box.visible, false, "esc cancels")
	_eq(errs, scr.data["keys"]["attack"][0], KEY_J, "unchanged after cancel")
	scr._begin("attack", 0)
	scr._guard = 0.0
	scr._input(_key(KEY_E))  # conflict with stake
	_eq(errs, scr._conf_box.visible, true, "conflict shown")
	scr._do_swap()
	_eq(errs, scr.data["keys"]["attack"][0], KEY_E, "swapped")
	_eq(errs, scr.data["keys"]["stake"][0], KEY_J, "stake took J")
	scr._begin("attack", 1)
	scr._guard = 0.0
	scr._input(_key(KEY_Q))
	_eq(errs, scr.data["keys"]["attack"][1], KEY_Q, "bound Q")
	_eq(errs, InputMap.action_has_event("attack", _key(KEY_Q)), true, "applied live")
	scr._use_preset("lefty")
	_eq(errs, scr.data["keys"]["move_up"][0], KEY_I, "preset applied")
	scr._reset()
	_eq(errs, K.detect_preset(scr.data), "wasd", "reset")
	scr.queue_free()
