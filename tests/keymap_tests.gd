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
	var stub := GDScript.new()  # the screen reports through Fx.main.toast
	stub.source_code = "extends Control\nfunc toast(_t = \"\", _c = null) -> void:\n\tpass\n"
	stub.reload()
	var main: Control = stub.new()
	root.add_child(main)
	root.get_node("Fx").main = main
	for t in [test_defaults, test_presets, test_conflict_swap, test_last_key, test_sanitize, test_roundtrip, test_apply, test_touch, test_strings, test_screen, test_modal, test_tabs, test_touch_preview, test_layout]:
		var errs: Array = []
		await t.call(errs)
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = JSON.parse_string(before)
	_save.save()  # the screen tests run long enough for an autosave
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
	_save.d.erase("km_touch_hand")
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
	scr._input(_key(KEY_Q))  # Q belongs to the special
	_eq(errs, scr._conf_box.visible, true, "Q is taken")
	scr._do_swap()
	_eq(errs, scr.data["keys"]["attack"][1], KEY_Q, "bound Q")
	_eq(errs, InputMap.action_has_event("attack", _key(KEY_Q)), true, "applied live")
	scr._begin("attack", 1)
	scr._guard = 0.0
	scr._input(_key(KEY_U))  # a free key needs no question
	_eq(errs, scr.data["keys"]["attack"][1], KEY_U, "bound U")
	_eq(errs, scr._scrim.visible, false, "prompt closed")
	scr._use_preset("lefty")
	_eq(errs, scr.data["keys"]["move_up"][0], KEY_I, "preset applied")
	scr._reset()
	_eq(errs, K.detect_preset(scr.data), "wasd", "reset")
	scr.queue_free()


func _open(args: Dictionary = {}) -> Control:
	K.apply(K.default_data())
	_save.d.erase("km_keys")
	_save.d.erase("km_pad")
	var scr: Control = load("res://src/ui/keymap_screen.gd").new()
	scr.args = args
	scr.theme = root.get_node("UI").make_theme() if root.has_node("UI") else load("res://src/ui/ui.gd").make_theme()
	scr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(scr)
	return scr


func test_modal(errs: Array) -> void:
	var scr := _open({"tab": "keys"})
	await process_frame
	await process_frame
	var box: Button = scr._btns["attack:0"]
	scr._begin("attack", 0)
	await process_frame
	var scrim: Control = scr._scrim
	_eq(errs, scrim.is_visible_in_tree() and scrim.is_ancestor_of(scr._listen_box), true, "prompt is inside the scrim")
	_eq(errs, scrim.get_global_rect(), scr.get_global_rect(), "scrim covers the screen")
	_eq(errs, scrim.mouse_filter, Control.MOUSE_FILTER_STOP, "scrim takes the taps")
	_eq(errs, box.button_pressed, true, "the box is marked")
	var fo := root.gui_get_focus_owner()
	_eq(errs, fo != null and scr._listen_box.is_ancestor_of(fo), true, "focus is in the prompt")
	for side in 4:
		var n := fo.find_valid_focus_neighbor(side)
		_eq(errs, n == null or scrim.is_ancestor_of(n), true, "focus cannot leave, side %d" % side)
	scr._guard = 0.0
	scr._input(_key(KEY_E))
	_eq(errs, scrim.visible and scr._conf_box.visible and not scr._listen_box.visible, true, "conflict in the same layer")
	_eq(errs, box.button_pressed, true, "still marked while asking")
	scr._input(_key(KEY_ESCAPE))
	_eq(errs, scrim.visible, false, "scrim gone")
	_eq(errs, box.button_pressed or box.toggle_mode or box.has_meta("sel_prev"), false, "box is a plain key again")
	_eq(errs, root.gui_get_focus_owner() == box, true, "focus is back on the box")
	scr._begin("attack", 2)
	_eq(errs, scr._pips.visible, true, "gamepad prompt counts down")
	scr._process(1.5)
	_eq(errs, scr._pips.get_meta("done"), 7, "one pip less")
	scr._process(9.0)
	_eq(errs, scrim.visible, false, "times out")
	scr.queue_free()
	await process_frame


func test_tabs(errs: Array) -> void:
	var scr := _open()
	await process_frame
	var want: int = scr._btns.size()
	_eq(errs, want, K.ACTIONS.size() * 2 + K.PAD_ACTIONS.size() + K.ACTIONS_P2.size() * 2, "every box is built")
	for t in scr.TABS:
		var id: String = t[0]
		scr._show_tab(id)
		_eq(errs, scr._btns.size(), want, "boxes stay on " + id)
		for k in scr._groups:
			_eq(errs, scr._groups[k].visible, k == id, "%s on tab %s" % [k, id])
			_eq(errs, scr._tab_btns[k].has_meta("sel_prev"), k == id, "mark of %s on tab %s" % [k, id])
	for p in K.PRESETS:
		scr._use_preset(p)
		_eq(errs, scr._preset_btns[p].has_meta("sel_prev"), true, "preset marked " + p)
	_eq(errs, scr._caps["move_up"].text, "I", "the picture follows the preset")
	scr._reset()
	scr.queue_free()
	await process_frame


func test_touch_preview(errs: Array) -> void:
	K.set_touch_size("m")
	K.set_touch_left_handed(false)
	var scr := _open({"tab": "touch"})
	await process_frame
	var a: Array = scr.touch_marks()
	scr._hand_btns["left"].pressed.emit()
	scr._size_btns["l"].pressed.emit()
	var b: Array = scr.touch_marks()
	_eq(errs, K.touch_left_handed() and K.touch_size() == "l", true, "choices saved")
	_eq(errs, a[0][1].x < 160.0 and b[0][1].x > 160.0, true, "stick changes side")
	_eq(errs, a[1][1].x > 160.0 and b[1][1].x < 160.0, true, "buttons change side")
	_eq(errs, b[1][2] > a[1][2], true, "larger buttons")
	scr.queue_free()
	await process_frame


## Every tab, both languages, both sizes, 100 and 130 percent: tall enough, inside the page, nothing wider than the list.
func test_layout(errs: Array) -> void:
	var ui: GDScript = load("res://src/ui/ui.gd")
	var was := root.size
	for wh: Vector2i in [Vector2i(1280, 720), Vector2i(844, 390)]:
		root.size = wh
		ui.fit_canvas(root)
		for lang: String in ["vi", "en"]:
			root.get_node("Loc").set_language(lang)
			for pct: int in [100, 130]:
				_save.d["text_scale"] = pct
				var scr := _open()
				for i in 4:
					await process_frame
				for t in scr.TABS:
					scr._show_tab(t[0])
					for i in 4:
						await process_frame
					var at := "%s %s %d %s" % [str(wh), lang, pct, t[0]]
					var page := Rect2(Vector2.ZERO, scr.size).grow(1.0)
					var list: ScrollContainer = scr._scroll
					if (list.get_child(0) as Control).get_combined_minimum_size().x > list.size.x + 1.0:
						errs.append("%s: list wider than the sheet (%d > %d)" % [at, (list.get_child(0) as Control).get_combined_minimum_size().x, list.size.x])
					for b: Control in scr.find_children("*", "BaseButton", true, false):
						if not b.is_visible_in_tree():
							continue
						if b.size.y < 55.5 or b.size.x < 55.5:
							errs.append("%s: small %s %s" % [at, b.text, str(b.size)])
						var rc := b.get_global_rect()
						if rc.position.x < -1.0 or rc.end.x > page.end.x or (not list.is_ancestor_of(b) and not page.encloses(rc)):
							errs.append("%s: off screen %s %s" % [at, b.text, str(rc)])
				for prompt in [["stake", 0], ["cmd_charge", 2]]:
					scr._begin(prompt[0], prompt[1])
					for i in 3:
						await process_frame
					if not Rect2(Vector2.ZERO, scr.size).grow(-20.0).encloses(scr._listen_box.get_global_rect()):
						errs.append("prompt too large %s" % str(scr._listen_box.get_global_rect()))
					scr._cancel_listen()
				scr.queue_free()
				await process_frame
	root.size = was
	root.get_node("Loc").set_language("vi")
