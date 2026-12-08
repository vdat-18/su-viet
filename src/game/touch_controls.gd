extends Control
## On-screen controls for phones and tablets: left virtual stick, right buttons (attack, dash, stake).

var move_vec := Vector2.ZERO
var attack_down := false
var dash_pressed := false
var stake_pressed := false
var show_stake := true

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _atk_id := -1


func _ready() -> void:
	UI.full(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# touch drives these actions; stop emulated mouse clicks from also firing them
	for a in ["attack", "stake"]:
		for e in InputMap.action_get_events(a):
			if e is InputEventMouseButton:
				InputMap.action_erase_event(a, e)


func _size_v() -> Vector2:
	return get_viewport_rect().size


func _btn(name: String) -> Vector3:
	var s := _size_v()
	match name:
		"attack": return Vector3(s.x - 130, s.y - 130, 90)
		"dash": return Vector3(s.x - 280, s.y - 90, 66)
		"stake": return Vector3(s.x - 100, s.y - 290, 66)
	return Vector3.ZERO


func _hit(name: String, p: Vector2) -> bool:
	var b := _btn(name)
	return p.distance_to(Vector2(b.x, b.y)) <= b.z + 12.0


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			if _hit("attack", p):
				attack_down = true
				_atk_id = event.index
			elif _hit("dash", p):
				dash_pressed = true
			elif show_stake and _hit("stake", p):
				stake_pressed = true
			elif p.x < _size_v().x * 0.5 and _stick_id == -1:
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
		var s := _size_v()
		draw_arc(Vector2(150, s.y - 150), 90.0, 0.0, TAU, 40, Color(ink, 0.25), 3.0)
	for n in ["attack", "dash", "stake"]:
		if n == "stake" and not show_stake:
			continue
		var b := _btn(n)
		var c := Vector2(b.x, b.y)
		var col := Color(0.72, 0.2, 0.12, 0.55) if n == "attack" else (Color(0.17, 0.23, 0.4, 0.55) if n == "dash" else Color(0.85, 0.63, 0.17, 0.6))
		draw_circle(c, b.z, col)
		draw_arc(c, b.z, 0.0, TAU, 40, ink, 4.0)
		var f: Font = UI.FONT_STRONG
		var label := Loc.t("tc_" + n)
		var sz := 26
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string_outline(f, c + Vector2(-w * 0.5, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, UI.INK)
		draw_string(f, c + Vector2(-w * 0.5, 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, UI.PAPER)
