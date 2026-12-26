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
	var old: Dictionary = K.from_dict({"keys": {"attack": [KEY_Q, 0]}, "pad": {}})
	var sk: int = K.key_of(old, "special", 0)
	_check(sk != 0 and sk != KEY_Q and K.key_conflict(old, "special", 0, sk) == "", "old Q save: special gets a free key")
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
				_check_p2_hits(run)
		run.queue_free()
		await process_frame
		await process_frame

	save.set_v("coop", false)   # built in parts under main.gd's cover, as on the web
	var parts: Node = load("res://src/game/run.gd").new()
	parts.args = {"no_brief": true}
	parts.staged = true
	root.add_child(parts)
	await parts.built
	_check(_has_key(KEY_R) and not _has_key(KEY_Q), "battle built in parts uses R, not Q")
	parts.queue_free()
	await process_frame
	await process_frame

	save.d = JSON.parse_string(before)
	K.apply_saved()
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


## Hero 2's normal hits fill the shared meter, its specials do not, and both knocks take the knock_mul boon.
func _check_p2_hits(run: Node) -> void:
	var CL: GDScript = load("res://src/core/combat_logic.gd")
	var cp = run.coop
	_check(run.boons != null, "boons attached")
	if run.boons == null:
		return
	run.boons.taken.append("song_knock")
	for old in run.enemies:
		old.queue_free()
	run.enemies.clear()
	var e = load("res://src/game/unit.gd").new()
	e.team = 1
	e.kind = "light"
	e.max_hp = 100000.0
	e.hp = e.max_hp
	e.radius = 20.0
	e.land = run.land
	e.tex = run.player.tex
	e.tex_h = run.player.tex_h
	run.layer_units.add_child(e)
	run.enemies.append(e)

	for w in ["cung", "giao", "cheo"]:
		run.weapon = w
		run.meter = 0.0
		e.position = cp.unit.position + Vector2(60, 0)
		var first: int = run.projs.size()
		cp._attack(true)
		if run.WEAPONS[w]["melee"]:
			_check(run.meter > 0.0, "p2 melee hit charges meter " + w)
		else:
			var p = run.projs[first]
			_check(bool(p.get_meta("info", {}).get("meter", false)), "p2 arrow charges meter " + w)
			p.position = e.position
			run._update_projs(0.0)
			_check(run.meter > 0.0, "p2 arrow hit fills meter " + w)

	for w in ["giao", "cheo"]:
		run.weapon = w
		run.meter = 100.0
		e.position = cp.unit.position + Vector2(60, 0)
		e.knock = Vector2.ZERO
		var hp: float = e.hp
		cp.use_special()
		if w == "giao":
			for i in 30:
				cp._drive(1.0 / 60.0)
		var base: float = CL.LUNGE_KNOCK if w == "giao" else CL.SWEEP_KNOCK
		_check(e.hp < hp and run.meter == 0.0, "p2 special hits without refill " + w)
		_check(is_equal_approx(e.knock.length(), base * 1.5), "p2 knock boon " + w)


func _has_key(code: int) -> bool:
	for e in InputMap.action_get_events("special"):
		if e is InputEventKey and e.physical_keycode == code:
			return true
	return false


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])
