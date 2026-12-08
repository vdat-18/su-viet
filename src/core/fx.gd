extends Node
## Cross-cutting helpers: navigation, input map, hit-stop, screen shake, texture cache.

var main: Node = null
var shake_amount := 0.0
var base_ts := 1.0   # debug: --ts=N speeds the game up for automated tests
var _tex: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ts="):
			base_ts = float(a.substr(5))
			Engine.time_scale = base_ts


func goto(scene: String, args: Dictionary = {}) -> void:
	if main:
		main.goto(scene, args)


func tex(name: String) -> Texture2D:
	if _tex.has(name):
		return _tex[name]
	var t: Texture2D = null
	for ext in ["webp", "png"]:
		var path := "res://assets/art/%s.%s" % [name, ext]
		if ResourceLoader.exists(path):
			t = load(path)
			break
	_tex[name] = t
	return t


func hitstop(seconds: float) -> void:
	if Engine.time_scale < base_ts * 0.5:
		return
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = base_ts


## Short slow motion (e.g. a perfect dodge). Uses real time so it always ends.
func slowmo(scale: float, seconds: float) -> void:
	if Engine.time_scale < base_ts * 0.5:
		return
	Engine.time_scale = base_ts * scale
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = base_ts


func shake(amount: float) -> void:
	if Save.get_v("shake", true) and not Save.get_v("low_fx", false):
		shake_amount = maxf(shake_amount, amount)


func _process(delta: float) -> void:
	shake_amount = move_toward(shake_amount, 0.0, delta * 40.0)


func _setup_input() -> void:
	_action("move_left", [KEY_A, KEY_LEFT])
	_action("move_right", [KEY_D, KEY_RIGHT])
	_action("move_up", [KEY_W, KEY_UP])
	_action("move_down", [KEY_S, KEY_DOWN])
	_action("dash", [KEY_SPACE, KEY_SHIFT])
	_action("attack", [KEY_J, KEY_K])
	_action("stake", [KEY_E, KEY_L])
	_action("pause", [KEY_ESCAPE, KEY_P])
	_mouse("attack", MOUSE_BUTTON_LEFT)
	_mouse("stake", MOUSE_BUTTON_RIGHT)
	_joy_button("dash", JOY_BUTTON_A)
	_joy_button("attack", JOY_BUTTON_X)
	_joy_button("stake", JOY_BUTTON_B)
	_joy_button("pause", JOY_BUTTON_START)
	_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_joy_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)


func _ensure(name: String) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name, 0.3)


func _action(name: String, keys: Array) -> void:
	_ensure(name)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(name, e)


func _mouse(name: String, b: int) -> void:
	_ensure(name)
	var e := InputEventMouseButton.new()
	e.button_index = b
	InputMap.action_add_event(name, e)


func _joy_button(name: String, b: int) -> void:
	_ensure(name)
	var e := InputEventJoypadButton.new()
	e.button_index = b
	InputMap.action_add_event(name, e)


func _joy_axis(name: String, axis: int, value: float) -> void:
	_ensure(name)
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMap.action_add_event(name, e)
