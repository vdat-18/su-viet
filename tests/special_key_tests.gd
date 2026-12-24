extends SceneTree
## Headless tests: rebindable special key (src/core/keymap.gd) survives run.gd's own setup, and co-op hero 2's special.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/special_key_tests.gd --quit-after 3000
## Use a scratch APPDATA; the save is restored in memory afterwards.

var _fail := 0


func _initialize() -> void:
	await process_frame
	var K: GDScript = load("res://src/core/keymap.gd")
	var save: Node = root.get_node("Save")
	var before := JSON.stringify(save.d)

	var d: Dictionary = K.default_data()
	_check(K.key_of(d, "special", 0) == KEY_Q and K.pad_of(d, "special") == -1, "default Q, no button")
	_check(K.key_of(d, "p2_special", 0) == KEY_SLASH, "p2 default /")
	_check(K.key_of(K.from_dict({"keys": {"attack": [KEY_Q, 0]}, "pad": {}}), "attack", 0) == KEY_Q, "old Q binding kept")
	_check(K.set_key(d, "special", 0, KEY_R) == "ok", "rebind R")
	K.save_data(d)
	K.apply(d)

	for coop in [false, true]:
		save.set_v("coop", coop)
		var run: Node = load("res://src/game/run.gd").new()
		run.args = {"coop": coop, "no_brief": true}
		root.add_child(run)
		await process_frame
		var tag := "coop " if coop else "solo "
		_check(_has_key(KEY_R) and not _has_key(KEY_Q), tag + "battle uses R, not Q")
		var mouse := false
		var trig := false
		for e in InputMap.action_get_events("special"):
			mouse = mouse or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT)
			trig = trig or (e is InputEventJoypadMotion and e.axis == JOY_AXIS_TRIGGER_RIGHT)
		_check(trig, tag + "right trigger kept")
		_check(mouse != bool(run.tide_mode), tag + "right mouse kept")
		if coop:
			_check(run.coop != null, "coop attached")
			if run.coop != null:
				for w in ["cung", "giao", "cheo"]:
					run.weapon = w
					run.meter = 100.0
					var projs: int = run.projs.size()
					var n: int = run.specials
					run.coop.use_special()
					_check(run.meter == 0.0 and run.specials == n + 1, "p2 spends meter " + w)
					if w == "cung":
						_check(run.projs.size() > projs, "p2 arrows")
					if w == "giao":
						var at: Vector2 = run.coop.unit.position
						for i in 30:
							run.coop._drive(1.0 / 60.0)
						_check(run.coop.sp_t <= 0.0 and run.coop.unit.position != at, "p2 lunge moves and ends")
		run.queue_free()
		await process_frame
		await process_frame

	save.d = JSON.parse_string(before)
	K.apply_saved()
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _has_key(code: int) -> bool:
	for e in InputMap.action_get_events("special"):
		if e is InputEventKey and e.physical_keycode == code:
			return true
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
