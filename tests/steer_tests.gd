extends SceneTree
## Steering and aim: how fast the hero answers the keys, opposite keys, the dash, corners, the aim of the attack key, the
## touch stick (src/core/steer.gd, src/game/run.gd, src/game/touch_controls.gd, coop.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/steer_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

const DT := 1.0 / 60.0
const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "attack", "dash", "special", "p2_left", "p2_right", "p2_up", "p2_down"]
var _fail := 0
var _save: Node
var r: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_steer_test_save.json"
	_save.d = _save._defaults()
	for t: Callable in [test_speed, test_opposite, test_dash, test_corners, test_modal, test_aim_key, test_aim_blade, test_aim_mouse, test_attack_over_button, test_coop, test_stick, test_thumb, test_taps]:
		var before := _fail
		await t.call()
		_keys_up()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
	_save.d = saved
	_save.path = saved_path
	print("---- done, %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _keys_up() -> void:
	for a: String in ACTIONS:
		if InputMap.has_action(a):
			Input.action_release(a)


func _hold(keys: Array) -> void:
	_keys_up()
	for a: String in keys:
		Input.action_press(a)


func _make(episode: String, args := {}) -> void:
	_keys_up()
	r = load("res://src/game/run.gd").new()
	var a := {"episode": episode, "no_brief": true, "helper_asked": true, "difficulty": "normal"}
	a.merge(args)
	r.set("args", a)
	root.add_child(r)
	for i in 3:
		await process_frame
	r.state = "play"
	r.tut = -1
	r.set_process(false)
	r.enemies.clear()
	if r.terrain:
		r.terrain.solids.clear()
		r.terrain.buckets.clear()
		r.terrain.g_speed = PackedFloat32Array()
	r.player.position = Vector2(700, 600 if r.land else 360)
	r.player.vel = Vector2.ZERO


func _free() -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	for i in 2:
		await process_frame


func _steps(sec: float) -> void:
	for i in roundi(sec / DT):
		r._update_player(DT)


func _foe(at: Vector2) -> Node2D:
	var u: Node2D = load("res://src/game/unit.gd").new()
	u.position = r.player.position + at
	u.hp = 1000.0
	u.max_hp = 1000.0
	r.layer_units.add_child(u)
	r.enemies.append(u)
	return u


func test_speed() -> void:
	for ep: String in ["ep18_lamson1418", "ep11_bachdang938"]:
		await _make(ep)
		var top: float = r.player.speed
		_hold(["move_right"])
		_steps(0.084)
		_check(r.player.vel.x > top * 0.98, "%s: full speed within 5 frames, %.0f" % [ep, r.player.vel.x])
		_hold(["move_left"])
		_steps(0.034)
		_check(r.player.vel.x < 0.0, ep + ": going back within 2 frames")
		_steps(0.05)
		_check(r.player.vel.x < -top * 0.95, "%s: full speed back within 5 frames, %.0f" % [ep, r.player.vel.x])
		var x: float = r.player.position.x
		_hold([])
		_steps(0.1)
		_check(r.player.vel == Vector2.ZERO and x - r.player.position.x < 12.0, "%s: stops in 0.1 s and 12 units, %.1f" % [ep, x - r.player.position.x])
		_hold(["move_right", "move_down"])
		_steps(0.3)
		_check(absf(r.player.vel.length() - top) < 1.0, ep + ": no faster on the diagonal")
		await _free()


func test_opposite() -> void:
	await _make("ep18_lamson1418")
	Input.action_press("move_right")
	_steps(0.2)
	Input.action_press("move_left")
	_steps(0.2)
	_check(r.player.vel.x < -200.0, "left pressed over right wins")
	Input.action_release("move_left")
	_steps(0.2)
	_check(r.player.vel.x > 200.0, "right, still held, takes over again")
	Input.action_press("move_up")
	Input.action_press("move_down")
	_steps(0.034)
	Input.action_release("move_up")
	Input.action_release("move_down")
	await _free()


func test_dash() -> void:
	await _make("ep18_lamson1418")
	r.player.heading = 0.0
	_hold(["move_up", "dash"])
	r._update_player(DT)
	_check(r.dash_t > 0.0 and r.player.vel.y < -700.0 and absf(r.player.vel.x) < 1.0, "the dash moves in the frame of the key, where the keys point: %s" % r.player.vel)
	_check(r.player.immune_t >= 0.2, "and protects at once")
	_hold([])
	_steps(0.5)
	r.dash_cd_t = 0.0
	_hold(["move_left"])
	_steps(0.05)
	_hold([])
	_steps(0.034)
	r.player.heading = 0.0   # an attack had turned the hero
	Input.action_press("dash")
	r._update_player(DT)
	_check(r.dash_dir.x < -0.99, "keys let go a moment ago still give the direction")
	await _free()


func _obstacles(list: Array) -> void:
	for s: Dictionary in list:
		s["box"] = Rect2(s["a"], Vector2.ZERO).expand(s["b"]).grow(s["r"])
	r.terrain.solids.assign(list)
	r.terrain._bucket_solids()


## Walks right from x 850 and tells how long it takes to pass x 1100 (INF = never) and how often it went backwards.
func _walk(y: float) -> Vector2:
	r.player.position = Vector2(850, y)
	r.player.vel = Vector2.ZERO
	_hold(["move_right"])
	var last := Vector2.RIGHT
	var flips := 0
	for i in 240:
		var p: Vector2 = r.player.position
		r._update_player(DT)
		var d: Vector2 = r.player.position - p
		if d.length() > 0.3:
			flips += int(d.dot(last) < 0.0)
			last = d
		if r.player.position.x > 1100.0:
			return Vector2(i * DT, flips)
	return Vector2(INF, flips)


func test_corners() -> void:
	await _make("ep18_lamson1418")
	for rad: float in [30.0, 45.0, 110.0]:
		_obstacles([{"kind": 0, "a": Vector2(1000, 600), "b": Vector2(1000, 600), "r": rad}])
		for off: float in [0.0, 4.0, -15.0]:
			var w := _walk(600.0 + off)
			_check(w.x < 1.9 and w.y == 0.0, "round a rock of %.0f hit %.0f off its middle: %.2f s, %d turns" % [rad, off, w.x, w.y])
	_obstacles([{"kind": 1, "a": Vector2(1000, 500), "b": Vector2(1000, 700), "r": 14.0}])
	_check(_walk(485.0).x < 1.3 and _walk(712.0).x < 1.3, "off the end of a wall")
	var flat := _walk(600.0)
	_check(flat.x == INF and absf(r.player.position.y - 600.0) < 2.0, "straight at a long wall: stands, does not drift")
	await _free()


func test_modal() -> void:
	await _make("ep18_lamson1418")
	r.set_process(true)
	r._open_pause()
	await process_frame
	_hold(["move_right"])
	for i in 5:
		await process_frame
	var x: float = r.player.position.x
	r._pause_back.call()
	await process_frame
	await process_frame
	_check(r.state == "play" and r.player.vel.x > 0.0 and r.player.position.x > x, "a key pressed behind the pause menu counts as soon as it closes")
	await _free()


func test_aim_key() -> void:
	await _make("ep18_lamson1418")
	r._aim_ms = -99999
	r.player.heading = 0.0
	_check(r._aim_dir().is_equal_approx(Vector2.RIGHT), "nobody there: ahead")
	var ahead := _foe(Vector2(260, 0))
	var behind := _foe(Vector2(-230, 0))
	_check(r._aim_dir().x > 0.99, "the one ahead before a slightly nearer one behind")
	behind.position = r.player.position + Vector2(-215, 0)
	_hold(["move_left"])
	r._update_player(DT)
	_keys_up()
	ahead.position = r.player.position + Vector2(230, 0)
	behind.position = r.player.position + Vector2(-230, 0)
	var turns := 0
	var last: Vector2 = r._aim_dir()
	for i in 40:   # two of them, first one a little nearer, then the other
		ahead.position = r.player.position + Vector2(230 + (15 if i % 2 else -15), 0)
		var d: Vector2 = r._aim_dir()
		turns += int(d.dot(last) < 0.0)
		last = d
	_check(turns == 0, "keeps its target: %d changes" % turns)
	ahead.position = r.player.position + Vector2(60, 0)
	_check(r._aim_dir().x > 0.99, "until another is clearly nearer")
	r.enemies.erase(ahead)
	ahead.free()
	_check(r._aim_dir().x < -0.99, "a target that is gone")
	r.tut = -1
	r.atk_cd = 0.0
	r.weapon = "cung"
	r.projs.clear()
	_hold(["attack"])
	r._update_player(DT)
	_check(r.projs.size() == 1 and r.projs[0].vel.x < 0.0, "the attack key shoots at him")
	await _free()


func test_aim_blade() -> void:
	await _make("ep18_lamson1418")
	r.weapon = "cheo"
	r._aim_ms = -99999
	_hold(["move_right"])
	var ahead := _foe(Vector2(170, 0))
	r._update_player(DT)
	_check(r._aim_dir().x > 0.99, "nobody in reach: the one ahead")
	var near := _foe(Vector2(-115, 0))
	near.position = r.player.position + Vector2(-100, 0)
	ahead.position = r.player.position + Vector2(170, 0)
	_check(r._aim_dir().x < -0.99, "a blade goes to whom it can reach, not on to its old target")
	r.weapon = "cung"
	r._aim_at = ahead
	_check(r._aim_dir().x > 0.99, "a bow keeps its target")
	await _free()


func test_aim_mouse() -> void:
	await _make("ep18_lamson1418")
	_foe(Vector2(-200, 0))
	_check(not r._aims_by_mouse(), "untouched mouse does not aim")
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(5, 0)
	r._note_aim(m)
	_check(not r._aims_by_mouse(), "a knock against the table neither")
	for i in 8:
		r._note_aim(m)
	_check(r._aims_by_mouse(), "a moving mouse aims")
	r._aim_ms = -99999
	r.state = "choice"
	for i in 8:
		r._note_aim(m)
	r.state = "play"
	_check(not r._aims_by_mouse(), "the way to a card does not")
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = true
	b.device = InputEvent.DEVICE_ID_EMULATION
	r._note_aim(b)
	_check(not r._aims_by_mouse(), "a finger is no mouse")
	b.device = 0
	r._note_aim(b)
	_check(r._aims_by_mouse(), "a click aims")
	await _free()


func test_attack_over_button() -> void:
	await _make("ep18_lamson1418")
	_foe(Vector2(200, 0))
	r.weapon = "cung"
	var full := Button.new()   # the pointer rests on a button of the HUD
	full.size = Vector2(1200, 700)
	full.z_index = 100
	r.ui.add_child(full)
	await process_frame
	root.notification(Node.NOTIFICATION_VP_MOUSE_ENTER)
	var m := InputEventMouseMotion.new()
	m.position = Vector2(300, 300)
	m.global_position = m.position
	root.push_input(m, true)
	await process_frame
	r.atk_cd = 0.0
	r.projs.clear()
	_hold(["attack"])
	r._update_player(DT)
	_check(root.gui_get_hovered_control() == full, "test: the button is hovered")
	_check(r.projs.size() == 1, "the attack key works wherever the pointer rests")
	await _free()


func test_coop() -> void:
	await _make("ep18_lamson1418", {"coop": true})
	if r.coop == null:
		_check(false, "coop attached")
		return
	var u: Node2D = r.coop.unit
	u.position = r.player.position + Vector2(0, 80)
	_hold(["p2_right"])
	for i in 5:
		r.coop._drive(DT)
	_check(u.vel.x > u.speed * 0.98, "hero 2: full speed within 5 frames")
	Input.action_press("p2_left")
	for i in 5:
		r.coop._drive(DT)
	_check(u.vel.x < -u.speed * 0.95, "hero 2: the later of two opposite keys wins")
	await _free()


func _touch(tc: Control, id: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = at
	e.pressed = down
	tc._input(e)


func _drag(tc: Control, id: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = at
	tc._input(e)


func test_stick() -> void:
	_save.d["touch"] = true
	for left in [false, true]:
		_save.d["km_touch_hand"] = "left" if left else "right"
		await _make("ep18_lamson1418")
		var tc: Control = r.touch
		tc.gate = Callable()
		var x0 := 900.0 if left else 60.0
		for start: Vector2 in [Vector2(x0, 200), Vector2(x0 + 200, 700), Vector2(x0 + 100, 400)]:
			_touch(tc, 3, start, true)
			_drag(tc, 3, start + Vector2(8, 0))
			_check(tc.move_vec == Vector2.ZERO, "dead zone")
			_drag(tc, 3, start + Vector2(30, 0))
			_check(tc.move_vec.x > 0.3 and tc.move_vec.x < 0.7, "slow walk in between")
			_drag(tc, 3, start + Vector2(54, 0))
			_check(is_equal_approx(tc.move_vec.x, 1.0), "full speed at 60% of the way")
			_drag(tc, 3, start + Vector2(300, 0))
			_drag(tc, 3, start + Vector2(240, 0))
			_check(tc.move_vec.x == 0.0 or tc.move_vec.x > 0.0 and tc.move_vec.x < 1.0, "the ring came along: 60 back is out of full speed, %s" % tc.move_vec)
			_drag(tc, 3, start + Vector2(150, 0))
			_check(tc.move_vec.x < -0.99, "and a little more turns round")
			_touch(tc, 3, start, false)
			_check(tc.move_vec == Vector2.ZERO, "let go")
		await _free()
	_save.d["km_touch_hand"] = "right"
	_save.d["touch"] = false


func test_thumb() -> void:
	_save.d["touch"] = true
	await _make("ep18_lamson1418")
	var tc: Control = r.touch
	var open := [false]
	tc.gate = func() -> bool: return open[0]
	_touch(tc, 2, Vector2(200, 500), true)
	_drag(tc, 2, Vector2(260, 500))
	_check(tc.move_vec == Vector2.ZERO, "a card is open: no steering")
	open[0] = true
	for x: float in [264.0, 330.0]:
		var e := InputEventScreenDrag.new()
		e.index = 2
		e.position = Vector2(x, 500)
		e.relative = Vector2(4, 0)
		tc._input(e)
	_check(tc.move_vec.x > 0.99, "the thumb that lies there steers once the card is gone: %s" % tc.move_vec)
	var b: Vector3 = tc._btn("attack")
	_touch(tc, 5, Vector2(b.x, b.y), true)
	tc.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(tc.move_vec == Vector2.ZERO and not tc.attack_down, "the app left with the fingers down: nothing sticks")
	await _free()
	_save.d["touch"] = false


func test_taps() -> void:
	_save.d["touch"] = true
	await _make("ep18_lamson1418")
	var tc: Control = r.touch
	tc.gate = Callable()
	var b: Vector3 = tc._btn("attack")
	_touch(tc, 1, Vector2(b.x, b.y - b.z - 25.0), true)
	_check(tc.attack_down, "a tap a little beside the attack button counts")
	_touch(tc, 1, Vector2.ZERO, false)
	_check(not tc.attack_down, "and ends")
	for n: String in ["attack", "dash", "stake", "special"]:
		b = tc._btn(n)
		_check(tc._button_at(Vector2(b.x, b.y)) == n or n == "stake" and not tc.show_stake, n + " under its own middle")
	_check(tc._button_at(Vector2(700, 200)) == "", "open ground is no button")
	await _free()
	_save.d["touch"] = false
