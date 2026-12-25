extends Control
## On-screen controls for phones and tablets: left virtual stick, right buttons (attack, dash, stake).

var move_vec := Vector2.ZERO
var attack_down := false
var dash_pressed := false
var stake_pressed := false
var special_pressed := false
var special_ready := false:          # run.gd: the meter is full
	set(v):
		if v != special_ready:
			special_ready = v
			queue_redraw()
var show_stake := true
var gate := Callable()               # run.gd: false while no battle input is wanted (modal, pause, intro)
var tut_step := -1:                  # run.gd: controls practice (0 move, 1 attack, 2 dash, -1 off); that control is ringed
	set(v):
		if v != tut_step:
			tut_step = v
			_update_ring()
var ring: Ring = null

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _atk_id := -1

const Haptics := preload("res://src/core/haptics.gd")
const SafeArea := preload("res://src/core/safe_area.gd")
const Keymap := preload("res://src/core/keymap.gd")
const MIN_PX := 96.0  # smallest button diameter on the real screen, whatever the window size
const MAX_R := 100.0
const Access := preload("res://src/core/access.gd")


## The practice highlight: drawn once, then only moved and scaled.
class Ring extends Node2D:
	var r := 0.0:
		set(v):
			if not is_equal_approx(v, r):
				r = v
				queue_redraw()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, UI.INK, 13.0)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1.0, 0.85, 0.3), 7.0)


func _ready() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_ring()
	# touch drives these actions; stop emulated mouse clicks from also firing them
	for a in ["attack", "stake"]:
		for e in InputMap.action_get_events(a):
			if e is InputEventMouseButton:
				InputMap.action_erase_event(a, e)


func _update_ring() -> void:
	set_process(tut_step >= 0)
	if tut_step >= 0 and ring == null:
		ring = Ring.new()
		add_child(ring)
	if ring != null:
		ring.visible = tut_step >= 0
		if tut_step >= 0:
			_process(0.0)


func _process(_delta: float) -> void:
	if tut_step < 0 or ring == null:
		return
	if tut_step == 0:
		ring.position = _stick_origin if _stick_id != -1 else _stick_home()
		ring.r = 102.0
	else:
		var b := _btn("attack" if tut_step == 1 else "dash")
		ring.position = Vector2(b.x, b.y)
		ring.r = b.z + 10.0
	var s := 1.0 if Access.reduce_motion() else 1.0 + 0.06 * sin(Time.get_ticks_msec() * 0.007)
	ring.scale = Vector2(s, s)


func _size_v() -> Vector2:
	return get_viewport_rect().size


## Screen pixels per canvas unit (the 1280x720 canvas is stretched with "keep" aspect).
func _k() -> float:
	var w := Vector2(get_window().size)
	var c := _size_v()
	return maxf(0.1, minf(w.x / c.x, w.y / c.y))


func _inset() -> Vector4:
	return SafeArea.insets(_size_v())


## Radius in canvas units: the design size, grown so the button is at least MIN_PX across on screen.
func _r(base: float) -> float:
	return clampf(maxf(base, MIN_PX * 0.5 / _k()), base, maxf(base, MAX_R)) * Keymap.touch_scale()


## Vector3(centre x, centre y, radius). Right-hand cluster clears the notch / home bar.
func _btn(name: String) -> Vector3:
	var s := _size_v()
	var m := _inset()
	var ra := _r(90.0)
	var rd := _r(66.0)
	var rs := _r(66.0)
	var ax := s.x - m.z - ra - 40.0
	var ay := s.y - m.w - ra - 40.0
	var rsp := _r(48.0)
	var v := Vector3.ZERO
	match name:
		"attack": v = Vector3(ax, ay, ra)
		"dash": v = Vector3(ax - ra - rd - 24.0, s.y - m.w - rd - maxf(0.0, 24.0 - (rd - 66.0)), rd)
		"stake": v = Vector3(s.x - m.z - rs - 34.0, ay - ra - rs - 24.0, rs)
		"special": v = Vector3(ax - ra - rd - 24.0, s.y - m.w - rd - maxf(0.0, 24.0 - (rd - 66.0)) - rd - rsp - 24.0, rsp)  # above dash
	if v != Vector3.ZERO and Keymap.touch_left_handed():
		v.x = s.x - v.x
	return v


## Centre of the idle stick ring.
func _stick_home() -> Vector2:
	var s := _size_v()
	var m := _inset()
	if Keymap.touch_left_handed():
		return Vector2(s.x - m.z - 150.0, s.y - m.w - 150.0)
	return Vector2(m.x + 150.0, s.y - m.w - 150.0)


func _hit(name: String, p: Vector2) -> bool:
	var b := _btn(name)
	return p.distance_to(Vector2(b.x, b.y)) <= b.z + 12.0


## Drop presses nobody has consumed yet, so they cannot fire in the next wave.
func clear_presses() -> void:
	dash_pressed = false
	stake_pressed = false
	special_pressed = false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			if gate.is_valid() and not bool(gate.call()):
				return  # this tap belongs to a card, quiz or pause button (releases below still count)
			if _hit("attack", p):
				Haptics.tap()
				attack_down = true
				_atk_id = event.index
			elif _hit("dash", p):
				Haptics.tap()
				dash_pressed = true
			elif show_stake and _hit("stake", p):
				Haptics.tap()
				stake_pressed = true
			elif _hit("special", p):
				if special_ready:
					Haptics.tap()
					special_pressed = true
			elif (p.x < _size_v().x * 0.5) != Keymap.touch_left_handed() and _stick_id == -1:
				_stick_id = event.index
				_stick_origin = p
				_stick_pos = p
		else:
			if event.index == _stick_id:
				_stick_id = -1
				move_vec = Vector2.ZERO
			if event.index == _atk_id:
				_atk_id = -1
				attack_down = false
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_id:
		_stick_pos = event.position
		var d := _stick_pos - _stick_origin
		move_vec = (d / 90.0).limit_length(1.0)
		queue_redraw()


func _draw() -> void:
	var ink := Color(0.23, 0.14, 0.09, 0.55)
	if _stick_id != -1:
		draw_circle(_stick_origin, 90.0, Color(1, 1, 1, 0.15))
		draw_arc(_stick_origin, 90.0, 0.0, TAU, 40, ink, 4.0)
		draw_circle(_stick_origin + move_vec * 90.0, 36.0, Color(0.72, 0.2, 0.12, 0.7))
	else:
		draw_arc(_stick_home(), 90.0, 0.0, TAU, 40, Color(ink, 0.25), 3.0)
	for n in ["attack", "dash", "stake", "special"]:
		if n == "stake" and not show_stake:
			continue
		var b := _btn(n)
		var c := Vector2(b.x, b.y)
		var col := Color(0.72, 0.2, 0.12, 0.55) if n == "attack" else (Color(0.17, 0.23, 0.4, 0.55) if n == "dash" else Color(0.85, 0.63, 0.17, 0.6))
		if n == "special":
			col = Color(0.93, 0.7, 0.12, 0.45) if special_ready else Color(0.3, 0.25, 0.2, 0.3)  # see-through: boats pass under it
		draw_circle(c, b.z, col)
		draw_arc(c, b.z, 0.0, TAU, 40, ink, 4.0)
		if n == "special" and special_ready:
			draw_arc(c, b.z - 5.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.3), 6.0)
		var f: Font = UI.FONT_STRONG
		var label := Loc.t("tc_" + n)
		var sz := 26
		if n == "special":
			sz = 22
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string_outline(f, c + Vector2(-w * 0.5, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, UI.INK)
		draw_string(f, c + Vector2(-w * 0.5, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, UI.PAPER)
