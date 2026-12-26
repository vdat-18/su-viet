extends SceneTree
## Headless tests for "Con nước đầu tiên" (src/game/first_tide.gd): played by small robots through step().
## Run:  bash tools/godot.sh --headless --path . -s res://tests/first_tide_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

const DT := 1.0 / 30.0
const LINES := ["look", "bounce", "lure", "bump", "glide", "hush", "low", "again", "stuck", "broke"]

var FT: GDScript
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node
var _fx: Node


class Router extends Node:
	var went: Array = []
	var _busy := false
	func goto(scene: String, a: Dictionary) -> void:
		went.append([scene, a])


func _initialize() -> void:
	await process_frame
	FT = load("res://src/game/first_tide.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_fx = root.get_node("Fx")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var saved_main: Variant = _fx.main
	var saved_lang: String = _loc.lang
	_save.path = "user://_first_tide_tests_save.json"
	var tests: Array[Callable] = [test_strings, test_shooter_sees_every_beat, test_nobody_plays, test_rest_at_low_water,
		test_breaks_only_from_shots, test_small_child, test_never_pinned, test_hostile_players,
		test_rammed, test_only_caught_when_low, test_no_way_through, test_ram_grace, test_finger_is_no_mouse, test_skip_anywhere, test_skip_too_early, test_pauses, test_then_args, test_keys, test_mouse_and_pad,
		test_touch, test_few_words, test_fits, test_reduced_motion, test_page, test_resize, test_step_is_cheap]
	for c in tests:
		_save.d = _save._defaults()
		_loc.lang = "vi"
		var errs: Array = await c.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [c.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % c.get_method())
	_release()
	_loc.lang = saved_lang
	_save.d = saved
	_save.path = saved_path
	_fx.main = saved_main
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _open(args: Dictionary = {}, size := Vector2(1280, 720)) -> Control:
	var host := Control.new()
	host.theme = load("res://src/ui/ui.gd").make_theme()
	host.size = size
	root.add_child(host)
	var s: Control = FT.new()
	s.args = args
	s.set_process(false)
	host.add_child(s)
	s.set_process(false)
	await process_frame
	return s


func _close(s: Control) -> void:
	_release()
	var host := s.get_parent()
	root.remove_child(host)
	host.free()


func _release() -> void:
	for a in ["attack", "move_left", "move_right", "move_up", "move_down", "dash"]:
		Input.action_release(a)


func _steer(way: Vector2) -> void:
	_release_moves()
	if way.x > 0.3: Input.action_press("move_right")
	if way.x < -0.3: Input.action_press("move_left")
	if way.y > 0.3: Input.action_press("move_down")
	if way.y < -0.3: Input.action_press("move_up")


func _release_moves() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)


## Plays to the page with `brain(scene)` steering; returns the lines that were said, in order.
func _play(s: Control, brain: Callable, watch := Callable()) -> Array:
	var said: Array = [s.line_key]
	for i in 4000:
		brain.call(s)
		s.step(DT)
		if watch.is_valid():
			watch.call(s)
		if s.line_key != said[-1]:
			said.append(s.line_key)
		if s.phase == FT.PAGE:
			break
	_release()
	return said


## Someone who gets it: rows over the stakes when the ship is on this side, shoots the rest of the time.
func _good(s: Control) -> void:
	Input.action_press("attack")
	var off: Vector2 = s.player.position - s.ship.position
	if s.bounces >= 3 and s.phase != FT.HUSH and s.phase != FT.STUCK and s._should_cross():
		_steer(Vector2(-s._side, 0))
	elif off.length() < 260.0 and s.phase < FT.STUCK:
		_steer((off.normalized() + off.normalized().orthogonal() * 0.8).normalized())
	else:
		_steer(Vector2.ZERO)


## A small child: reacts late, holds a key for a moment and lets go again, taps slowly, often looks away, and does only
## what the pictures show (arrows on the water: row that way; the attack key or the red ring: shoot).
func _child(s: Control) -> void:
	var beat := fmod(s.t, 4.0)
	_release()
	if s.t < 5.0 or beat > 2.6:
		return
	if s._should_cross():
		_steer(Vector2(-s._side, 0))
	elif s.phase == FT.STUCK or s.phase == FT.TRY:
		if fmod(s.t, 0.5) < 0.1:
			Input.action_press("attack")


func test_strings() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/first_tide.json"))
	for k: String in d:
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("%s lacks a language" % k)
	for k: String in LINES:
		if not d.has("ft_" + k):
			e.append("no line for " + k)
	for lang in ["vi", "en"]:
		if not str(d["ft_page_title"][lang]).contains("938"):
			e.append("the year is missing")
	if not str(d["ft_page_true"]["vi"]).contains("Ngô Quyền"):
		e.append("the true line must name Ngô Quyền")
	return e


func test_shooter_sees_every_beat() -> Array:
	var e: Array = []
	var s := await _open()
	if s.ship.position.distance_to(s.player.position) > 1000.0 or not s.ship.visible:
		e.append("the ship must be in sight at once")
	var hurt_early := [false]
	var said := _play(s, _good, func(x: Control):
		if x.phase < FT.STUCK and x.ship.hp < x.ship.max_hp: hurt_early[0] = true)
	if s.phase != FT.PAGE or s.t > 60.0:
		e.append("phase %d after %.0f s" % [s.phase, s.t])
	if s.bounces < 3 or hurt_early[0]:
		e.append("arrows must bounce and never hurt before the ship is caught")
	var at := -1
	for k in ["look", "glide", "hush", "low", "stuck", "broke"]:
		if said.find(k) <= at:
			if not (k == "low" and not said.has("low")):   # caught while the water still fell: then no such line
				e.append("beat %s out of order in %s" % [k, said])
		else:
			at = said.find(k)
	print("      good player: %.1f s, %s" % [s.t, said])
	_close(s)
	return e


## Nobody there: the ship lies off, nothing is hit and nothing happens by itself; the pictures keep asking. Whoever
## comes back finds everything as slow as at the start.
func test_nobody_plays() -> Array:
	var e: Array = []
	var s := await _open()
	var bumped := false
	var asked := 0
	for i in 3000:
		s.step(DT)
		bumped = bumped or s.player.immune_t > 0.0 or s.player.vel.length() > 1.0
		if s._hint != "" and (s.phase == FT.TRY or s._trail.visible):
			asked += 1
	if s.phase != FT.LURE or s.glided or s.tide < FT.HIGH or s.ship.hp < s.ship.max_hp:
		e.append("something happened by itself: phase %d, tide %.2f, hull %.0f" % [s.phase, s.tide, s.ship.hp])
	if bumped:
		e.append("the ship must leave a resting boat alone")
	if asked < 2900:
		e.append("the pictures were there for only %d of 3000 steps" % asked)
	if s._hurry():
		e.append("waiting must not make the ship faster")
	var from: float = s.t
	var said := _play(s, _good)
	if s.phase != FT.PAGE or s.t - from > 60.0 or not said.has("stuck"):
		e.append("coming back: phase %d, %.0f s, %s" % [s.phase, s.t - from, said])
	_close(s)
	return e


## Resting at low water, too: the ship comes no nearer than the edge of the stakes and is not caught.
func test_rest_at_low_water() -> Array:
	var e: Array = []
	for side: float in [-1.0, 1.0]:
		var s := await _open()
		s.glided = true
		s.tide = FT.LOW_TIDE
		s.ship.position = s._field + Vector2(260.0 * side, 0)
		s.player.position = s._field + Vector2(75.0 * side, 60)   # close to the stakes, but not over them
		s._set_phase(FT.LOW)
		var asked := false
		for i in 1200:
			s.step(DT)
			asked = asked or s._trail.visible and s._hint.begins_with("move")
		if s.phase != FT.LOW or s.again > 0 or not asked:
			e.append("side %d: phase %d, again %d, asked %s" % [side, s.phase, s.again, asked])
		_play(s, _good)
		if s.phase != FT.PAGE:
			e.append("side %d: cannot go on" % side)
		_close(s)
	return e


## Caught, but only the player's arrows break it.
func test_breaks_only_from_shots() -> Array:
	var e: Array = []
	var s := await _open()
	s.tide = 0.2
	s._impale()
	for i in 1500:
		s.step(DT)
	if s.phase != FT.STUCK or s.ship.hp < s.ship.max_hp or not s._hint.begins_with("attack"):
		e.append("alone: phase %d, hull %.0f, hint %s" % [s.phase, s.ship.hp, s._hint])
	Input.action_press("attack")
	for i in 240:
		s.step(DT)
	if s.phase == FT.STUCK:
		e.append("8 s of arrows do not break it, hull %.0f" % s.ship.hp)
	_close(s)
	return e


func test_small_child() -> Array:
	var e: Array = []
	for w: float in [1280.0, 1728.0]:
		var s := await _open({}, Vector2(w, 720))
		var said := _play(s, _child)
		print("      small child at %d: %.1f s, %s" % [w, s.t, said])
		if s.phase != FT.PAGE or s.t > 60.0:
			e.append("at %d: phase %d after %.0f s" % [w, s.phase, s.t])
		_close(s)
	return e


## Whoever just holds the key the arrows on the water point to gets over the stakes, wherever the ship lies.
func test_never_pinned() -> Array:
	var e: Array = []
	var worst := 0.0
	var s := await _open()
	for boat: Vector2 in [Vector2(-392, 292), Vector2(-392, 0), Vector2(-392, -200), Vector2(-250, 100)]:
		for by: Vector2 in [Vector2(-270, 243), Vector2(-160, 0), Vector2(-160, -150), Vector2(-250, 100), Vector2(-200, 240)]:
			for turn: float in [0.0, PI * 0.5, PI, PI * 1.25]:
				for side: float in [1.0, -1.0]:
					s.again = 0
					s._awake = 0.0
					s.tide = FT.LOW_TIDE
					s._pins.clear()
					s._set_phase(FT.LOW)
					s.player.immune_t = 0.0
					s.player.vel = Vector2.ZERO
					s._chase = false
					s._side = -side
					s.ship.position = s._field + by * Vector2(side, 1)
					s.ship.heading = turn
					s.player.position = s._field + boat * Vector2(side, 1)
					var sec := 0.0
					while s.phase == FT.LOW and s._side != side and sec < 15.0:
						_steer(Vector2(side, 0))
						s.step(DT)
						sec += DT
					worst = maxf(worst, sec)
					if s._side != side:
						e.append("boat %s, ship %s turned %.1f, side %d: phase %d after %.0f s" % [boat, by, turn, side, s.phase, sec])
	print("      longest way over: %.1f s" % worst)
	_close(s)
	return e.slice(0, 8)


## Corner sitters, ship huggers, random rowers: always on the water, never set back twice, and the way on stays open.
func test_hostile_players() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var brains := {
		"corner": func(_x): _steer(Vector2(-1, -1)),
		"right side": func(x): _steer(Vector2(x._field.x + 330.0 - x.player.position.x, 1.0).normalized()),
		"hugger": func(x): _steer((x.ship.position - x.player.position).normalized()),
		"random": func(_x): if rng.randf() < 0.1: _steer(Vector2.from_angle(rng.randf() * TAU)),
	}
	for w: float in [1280.0, 1728.0]:
		for n: String in brains:
			var s := await _open({}, Vector2(w, 720))
			var out := 0
			for i in 1200:
				(brains[n] as Callable).call(s)
				s.step(DT)
				var p: Vector2 = s.player.position
				if p.x < s._bank(p.y, 0) or p.x > s._bank(p.y, 1) or p.y < 0.0 or p.y > 720.0: out += 1
			if out > 0:
				e.append("%s left the river" % n)
			var from: float = s.t
			_play(s, _good)
			if s.phase != FT.PAGE or s.t - from > 60.0:
				e.append("%s at %d: phase %d, %.0f s after he understood" % [n, w, s.phase, s.t - from])
			if s.again > FT.MAX_AGAIN:
				e.append("%s: water rose %d times" % [n, s.again])
			_close(s)
	return e


## Rammed while the tide falls: the water comes back, nothing is lost, it goes on.
func test_rammed() -> Array:
	var e: Array = []
	var s := await _open()
	s.glided = true
	s._set_phase(FT.LOW)
	s.tide = 0.3
	s._pt = FT.GRACE
	s.ship.position = s._field + Vector2(-300, 0)
	s._ship_v = 90.0
	s.player.position = s.ship.position + Vector2(-90, 0)
	s.ship.heading = PI
	for i in 40:
		s.step(DT)
		if s.phase == FT.RISE:
			break
	if s.phase != FT.RISE or s.line_key != "again" or s.player.immune_t <= 0.0:
		e.append("ram: phase %d, line %s" % [s.phase, s.line_key])
	var top := 0.0
	for i in 90:
		s.step(DT)
		top = maxf(top, s.tide)
	if top < FT.HIGH:
		e.append("the water must rise again, got %.2f" % top)
	if s.player.hp < s.player.max_hp:
		e.append("no health is lost here")
	var said := _play(s, _good)
	if s.phase != FT.PAGE or not said.has("stuck"):
		e.append("must go on to the end")
	_close(s)
	return e


func test_only_caught_when_low() -> Array:
	var e: Array = []
	for td: float in [0.95, 0.7, 0.5, 0.2]:
		var s := await _open()
		s.tide = td
		s.player.position = Vector2(s._field.x - 330.0, s._field.y)
		s.ship.position = s._field + Vector2(230, 0)
		s._set_phase(FT.LOW if td < 0.6 else FT.LURE)
		for i in 100:
			s.step(DT)
		var caught: bool = s.phase == FT.STUCK or s.phase == FT.BREAK
		if caught != (td < FT.DRAFT):
			e.append("tide %.2f caught=%s phase=%d" % [td, caught, s.phase])
		if not caught and not s.glided:
			e.append("tide %.2f: the hull should have passed over a stake" % td)
		if caught and s._pins.is_empty():
			e.append("caught on nothing")
		_close(s)
	return e


## Whatever the course, a hull that crosses the row of stakes at low water is caught.
func test_no_way_through() -> Array:
	var e: Array = []
	var s := await _open()
	for deg in range(-60, 61, 5):
		for y in range(-150, 211, 12):
			for side: float in [1.0, -1.0]:
				s._pins.clear()
				s._set_phase(FT.LOW)
				s.tide = 0.2
				var way := Vector2.from_angle(deg_to_rad(deg)) * side
				var from: Vector2 = s._field + Vector2(0, y) - way * 260.0
				s.ship.heading = way.angle()
				s._chase = true
				s.player.position = s._field + Vector2(0, y) + way * 900.0
				s._side = signf(way.x)
				for i in 60:
					s.ship.position = from + way * i * 9.0
					s._ship_v = 0.0
					s._step_ship(0.001)
					if s.phase == FT.STUCK:
						break
				if s.phase != FT.STUCK:
					e.append("slips through at %d degrees, height %d" % [deg, y])
				elif s._pins.is_empty():
					e.append("caught on nothing at %d degrees, height %d" % [deg, y])
	_close(s)
	return e.slice(0, 5)


## The ship often lies next to the boat when the stakes come up: that first touch does not bring the water back.
func test_ram_grace() -> Array:
	var e: Array = []
	var s := await _open()
	s.glided = true
	s._set_phase(FT.LOW)
	s.tide = 0.3
	s.ship.position = s._field + Vector2(-300, 0)
	s._ship_v = 90.0
	s.player.position = s.ship.position + Vector2(-90, 0)
	s.ship.heading = PI
	for i in 30:
		s.step(DT)
	if s.phase != FT.LOW or s.player.immune_t <= 0.0:
		e.append("a ram right after the stakes show: phase %d, immune %.1f" % [s.phase, s.player.immune_t])
	_close(s)
	return e


func test_finger_is_no_mouse() -> Array:
	var e: Array = []
	var s := await _open()
	var f := InputEventScreenTouch.new()
	f.pressed = true
	f.position = Vector2(200, 500)
	s._input(f)
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(20, 0)
	s._input(m)
	if s._dev != "touch" or s._skip.text.contains("Esc"):
		e.append("a sliding finger became a %s: %s" % [s._dev, s._skip.text])
	_close(s)
	return e


func test_skip_anywhere() -> Array:
	var e: Array = []
	for p in [FT.TRY, FT.LURE, FT.RISE, FT.HUSH, FT.LOW, FT.STUCK, FT.BREAK, FT.PAGE]:
		var r := Router.new()
		_fx.main = r
		var s := await _open()
		(_save.d["seen"] as Array).erase(FT.SEEN)
		if p == FT.PAGE:
			s._open_page()
		else:
			s._set_phase(p)
			if not s._skip.is_visible_in_tree() or s._skip.size.y < 56.0:
				e.append("no Skip button in phase %d" % p)
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.physical_keycode = KEY_ESCAPE
		ev.pressed = true
		s._input(ev)
		s.leave()   # a second press while the screen changes
		if r.went.size() != 1 or r.went[0][0] != "run" or r.went[0][1] != {"episode": "ep11_bachdang938"}:
			e.append("phase %d went to %s" % [p, r.went])
		if not (_save.d["seen"] as Array).has("first_tide"):
			e.append("not marked as seen")
		_close(s)
		r.free()
		_fx.main = null
	return e


## Esc while the screen change still runs: main drops that change, so the press must not use up the exit.
func test_skip_too_early() -> Array:
	var e: Array = []
	var r := Router.new()
	_fx.main = r
	var s := await _open()
	r._busy = true
	s.leave()
	if s._left or not r.went.is_empty() or (_save.d["seen"] as Array).has("first_tide"):
		e.append("left during the screen change")
	r._busy = false
	s.leave()
	if r.went.size() != 1:
		e.append("the next press does not leave: %s" % [r.went])
	_close(s)
	r.free()
	_fx.main = null
	return e


## The play-time reminder pauses the tree; main itself never pauses.
func test_pauses() -> Array:
	var s := await _open()
	var ok: bool = s.process_mode == Node.PROCESS_MODE_PAUSABLE
	_close(s)
	return [] if ok else ["keeps running under the play-time reminder"]


func test_then_args() -> Array:
	var e: Array = []
	var r := Router.new()
	_fx.main = r
	var to := {"episode": "ep11_bachdang938", "beats": "intro", "then": "run"}
	var s := await _open({"then": "story", "then_args": to})
	s._open_page()
	if s._go.text != _loc.t("btn_continue"):
		e.append("the button must not promise a battle before a story")
	s.leave()
	if r.went != [["story", to]]:
		e.append("went to %s" % [r.went])
	_close(s)
	r.free()
	_fx.main = null
	return e


func test_keys() -> Array:
	var e: Array = []
	var s := await _open()
	var x0: float = s.player.position.x
	Input.action_press("move_right")
	Input.action_press("attack")
	for i in 6:
		s.step(DT)
	if s.player.position.x < x0 + 15.0:
		e.append("no control in the first 0.2 s: %.1f" % (s.player.position.x - x0))
	if s._shots < 1:
		e.append("the attack key does not shoot")
	elif (s._projs[0].vel as Vector2).normalized().dot((s.ship.position - s.player.position).normalized()) < 0.95:
		e.append("without a mouse the arrows must go for the ship")
	_close(s)
	return e


func test_mouse_and_pad() -> Array:
	var e: Array = []
	var s := await _open()
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	s._input(m)
	if not s._wants_attack() or s._dev != "mouse":
		e.append("the mouse button does not attack")
	m.pressed = false
	s._input(m)
	if s._wants_attack():
		e.append("the attack goes on after the button is up")
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_X
	j.pressed = true
	if not j.is_action("attack"):
		e.append("gamepad X should be the attack")
	s._input(j)
	if s._dev != "gamepad":
		e.append("gamepad not noticed")
	s.step(DT)
	if not str(s._hint).ends_with("gamepad"):
		e.append("the hint should show the gamepad, shows " + str(s._hint))
	_close(s)
	return e


func test_touch() -> Array:
	var e: Array = []
	_save.d["touch"] = true
	var s := await _open({}, Vector2(1558, 720))
	if s.touch == null:
		return ["no touch controls"]
	if s.touch.special.visible or s.touch.show_stake:
		e.append("only what is used here may show")
	if s.touch.tut_step != 0:
		e.append("the stick should be ringed first")
	s.touch.move_vec = Vector2(1, 0)
	s.touch.attack_down = true
	var x0: float = s.player.position.x
	for i in 30:
		s.step(DT)
	if s.player.position.x < x0 + 60.0 or s._shots < 2:
		e.append("stick or attack button does nothing")
	if s._hint != "":
		e.append("no keycaps on a phone")
	s.touch.attack_down = false
	s._open_page()
	if s.touch.visible or bool(s.touch.gate.call()):
		e.append("the touch controls must be gone on the page")
	_close(s)
	# touch that shows up later, on a machine that did not say it has any
	_save.d["touch"] = false
	s = await _open()
	var had: bool = s.touch != null
	var ev := InputEventScreenTouch.new()
	ev.pressed = true
	ev.position = Vector2(200, 500)
	s._input(ev)
	if s.touch == null:
		e.append("first touch must bring the controls (had=%s)" % had)
	_close(s)
	return e


func _words(text: String) -> int:
	var n := 0
	for w in text.split(" ", false):
		for ch in w:
			if ch.to_lower() != ch.to_upper():
				n += 1
				break
	return n


## At most 12 words on screen during play: Hà's line, Skip and the two touch buttons.
func test_few_words() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for k: String in LINES:
			var n := _words(_loc.t("ft_" + k)) + _words(_loc.t("btn_skip")) + _words(_loc.t("tc_attack")) + _words(_loc.t("tc_dash"))
			n = maxi(n, _words(_loc.t("ft_" + k)) + _words(_loc.t("btn_skip")) + 1)   # keyboard, gamepad: "Skip (Esc)"
			if n > 12:
				e.append("%s %s: %d words" % [lang, k, n])
	return e


func _inside(c: Control, sz: Vector2) -> bool:
	return Rect2(Vector2(-1, -1), sz + Vector2(2, 2)).encloses(c.get_global_rect())


func test_fits() -> Array:
	var e: Array = []
	for pct in [100, 130]:
		_save.d["text_scale"] = pct
		for touchy in [false, true]:
			_save.d["touch"] = touchy
			for lang in ["vi", "en"]:
				_loc.lang = lang
				var sz := Vector2(1558, 720) if touchy else Vector2(1280, 720)
				var tag := "%d%% %s %s" % [pct, lang, sz]
				var s := await _open({}, sz)
				for k: String in LINES:
					s._tell(k)
					await process_frame
					if s._say_box.size.y > 124.0 or not _inside(s._say_box, sz):
						e.append("%s: line %s needs %s" % [tag, k, s._say_box.size])
				for pair in [[s._say_box, s._cut], [s._cut, s._skip]]:
					if (pair[0] as Control).get_global_rect().intersects((pair[1] as Control).get_global_rect()):
						e.append("%s: plates overlap" % tag)
				s._open_page()
				await process_frame
				await process_frame
				if not _inside(s.page, sz) or not _inside(s._go, sz):
					e.append("%s: page %s" % [tag, s.page.get_global_rect()])
				_close(s)
	return e


func test_reduced_motion() -> Array:
	var e: Array = []
	_save.d["reduce_motion"] = true
	var s := await _open()
	var said := _play(s, _good, func(x: Control):
		if x._world.position != Vector2.ZERO or x.ship.rotation != 0.0: e.append("something shakes"))
	if s.phase != FT.PAGE or not said.has("stuck"):
		e.append("must play the same: %s" % [said])
	_close(s)
	return e.slice(0, 3)


func test_page() -> Array:
	var e: Array = []
	var s := await _open()
	s._open_page()
	if not s._go.disabled:
		e.append("the button must wait a moment")
	await create_timer(0.8).timeout
	if s._go.disabled or not s._go.has_focus():
		e.append("the button must be ready and focused")
	var text := ""
	for l in s.page.find_children("*", "Label", true, false):
		text += (l as Label).text + "|"
	for need in [_loc.t("kind_true"), _loc.t("kind_fiction"), _loc.t("ft_page_true"), _loc.t("ft_page_fiction"), _loc.t("ft_page_ask")]:
		if not text.contains(need):
			e.append("page lacks: " + need)
	if not s._skip.text.contains("Esc"):
		e.append("Skip must say its key, says " + s._skip.text)
	if s._skip.visible:
		e.append("Skip has no use on the page")
	_close(s)
	return e


func test_resize() -> Array:
	var e: Array = []
	var s := await _open()
	for i in 60:
		_good(s)
		s.step(DT)
	(s.get_parent() as Control).size = Vector2(1700, 720)
	await process_frame
	if not _inside(s._skip, Vector2(1700, 720)) or absf(s._field.x - 850.0) > 1.0:
		e.append("the river did not follow the window")
	_play(s, _good)
	if s.phase != FT.PAGE:
		e.append("stuck after a resize")
	_close(s)
	return e


func test_step_is_cheap() -> Array:
	var s := await _open()
	var n := 0
	var us := 0
	while s.phase != FT.PAGE and n < 4000:
		_good(s)
		var t0 := Time.get_ticks_usec()
		s.step(DT)
		us += Time.get_ticks_usec() - t0
		n += 1
	_release()
	var mean := us / float(n)
	print("      step: %.0f us on average" % mean)
	_close(s)
	return [] if mean < 1000.0 else ["step takes %.0f us" % mean]
