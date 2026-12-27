extends SceneTree
## The Vietnamese-typing filter of the Windows build (src/core/telex.gd): text sent by UniKey instead of W, S, J... becomes
## the key again and never sticks. The first tests run on a fake clock, the last ones through the real Input and a battle.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/telex_tests.gd --quit-after 6000
## UniKey itself is not run here: the events are made the way Godot's Windows code would make them.
## The real save is never touched (a scratch save path is used).


## Writes down the keys it presses instead of sending them.
class Probe extends "res://src/core/telex.gd":
	var out: Array[String] = []
	var clock := 1000

	func _send(k: String, down: bool) -> void:
		out.append(("+" if down else "-") + ("_" if k == " " else k))

	func got() -> String:
		var s := " ".join(out)
		out.clear()
		return s

	func run(ms: int) -> void:   # 60 frames a second
		for i in ceili(ms / 16.0):
			clock += 16
			step(clock)

	func feed(e: InputEventKey) -> void:   # what passes through is written down too
		if not take(e, clock):
			var k := OS.get_keycode_string(e.keycode).to_lower()
			out.append(("+" if e.pressed else "-") + ({"backspace": "back", "space": "_"}.get(k, k) as String))


class Ear extends Node:
	var heard: Array = []

	func _input(e: InputEvent) -> void:
		if e is InputEventKey:
			heard.append(e)


var _fail := 0
var _ok := 0
var p: Probe


func _initialize() -> void:
	await process_frame
	var save := root.get_node("Save")
	var saved: Dictionary = (save.d as Dictionary).duplicate(true)
	var saved_path: String = str(save.path)
	save.path = "user://_telex_test_save.json"
	save.d = save._defaults()
	for t: Callable in [test_w, test_marks, test_doubles, test_words, test_vni, test_release, test_rest, test_plain_keyboard, test_input, test_text_field, test_battle]:
		p = Probe.new()
		await t.call()
		p.free()
	save.d = saved
	save.path = saved_path
	print("---- %d ok, %d fail" % [_ok, _fail])
	quit(0 if _fail == 0 else 1)


func _is(got: Variant, want: Variant, what: String) -> void:
	if got == want:
		_ok += 1
	else:
		_fail += 1
		print("FAIL  %s: got '%s', wanted '%s'" % [what, got, want])


static func key(code: Key, down := true, echo := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	e.echo = echo
	if down and code >= KEY_SPACE and code <= KEY_Z:
		e.unicode = char(code).to_lower().unicode_at(0)
	return e


## VK_PACKET with scan code 0, as display_server_windows.cpp reports it.
static func packet(c: String) -> Array:
	var out: Array = []
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_UNKNOWN
		e.physical_keycode = KEY_PAUSE
		e.pressed = down
		if down:
			e.unicode = c.unicode_at(0)
		out.append(e)
	return out


## The burst a tool sends: n Backspaces, then the text.
static func burst(n: int, text: String) -> Array:
	var out: Array = []
	for i in n:
		out.append_array([key(KEY_BACKSPACE), key(KEY_BACKSPACE, false)])
	for c in text:
		out.append_array(packet(c))
	return out


func _write(n: int, text: String) -> void:
	for e: InputEventKey in burst(n, text):
		p.feed(e)
	p.run(32)


func _down(k: String, echo := false) -> void:
	p.feed(key(OS.find_keycode_from_string(k), true, echo))


func _lift(k: String) -> void:
	p.feed(key(OS.find_keycode_from_string(k), false))


func _again() -> void:
	p.free()
	p = Probe.new()


func test_w() -> void:
	_write(0, "ư")
	_is(p.got(), "+w", "W alone")
	p.run(400)
	_write(1, "w")
	for i in 60:
		p.run(32)
		_down("W", i > 0)
	_is(p.got(), "", "its repeats press nothing twice")
	_lift("W")
	_is(p.got(), "-w", "let go")
	p.run(20000)
	_is(p.got(), "", "and quiet afterwards")
	_write(0, "Ư")
	_is(p.got(), "+w", "capital")


func test_marks() -> void:
	for x: String in ["ás", "àf", "ảr", "ãx", "ạj", "ăw", "âa"]:
		_again()
		_down("A")
		_lift("A")
		p.got()
		_write(1, x[0])
		_is(p.got(), "+" + x[1], "A then " + x)
		_lift(x[1].to_upper())
		_is(p.got(), "-" + x[1], "let go " + x)
	_again()
	_write(0, "ư")
	_down("A")
	p.got()
	_write(2, "ứa")
	_is(p.got(), "+s", "a tone on a letter with a mark")
	_lift("S")
	_lift("W")
	p.got()
	_write(2, "ựa")
	_is(p.got(), "+j", "one tone replaces another")
	_again()
	_down("A")
	p.got()
	_write(1, "a\u0301")
	_is(p.got(), "+s", "marks typed apart from the letter")
	for row: String in p.ROWS:   # every letter of the alphabet is known
		for i in range(3, 8):
			var had := row[2] if row[0] == " " else str(p.BARE[row.left(3)])
			_is(p.key_between(had, row[i], false), ["fsrxj"[i - 3], true], row[i])
			_is(p.key_between(had, row[i], true), ["21345"[i - 3], true], row[i] + " in VNI")


func test_doubles() -> void:
	for x: String in ["Dđ", "Aâ", "Eê", "Oô"]:
		_again()
		var k := x[0]
		_down(k)
		_lift(k)
		p.got()
		_write(1, x[1])
		_is(p.got(), "+" + k.to_lower(), k + " twice")
		_lift(k)
		p.got()
		_write(1, (k + k).to_lower())
		_is(p.got(), "+" + k.to_lower(), k + " a third time")
	_again()
	_down("D")
	p.got()
	_write(1, "đ")
	_write(1, "dd")
	_down("D", true)
	_is(p.got().replace("+d", ""), "", "D held")
	_lift("D")
	_is(p.got(), "-d", "D let go")


	for x: Array in [["ấ", "aá", "a"], ["ậ", "ạa", "a"], ["kdưế", "kdưeé", "e"], ["êá", "eaé", "e"], ["ấ", "âs", "s"], ["ắ", "áw", "w"]]:
		_is(p.key_between(x[0], x[1], false)[0], x[2], "a mark taken back: %s to %s" % [x[0], x[1]])


func test_words() -> void:
	_write(0, "ư")
	_down("A")
	_write(2, "ứa")
	for k: String in ["S", "W", "A"]:
		_lift(k)
	p.got()
	_write(2, "uwas ")
	_is(p.got(), "+_", "a word put back raw before Space is only a Space")
	_lift("Space")
	_is(p.got(), "-_", "Space let go")
	_again()
	_down("A")
	p.got()
	for e: InputEventKey in packet("\u202f"):
		p.feed(e)
	_write(2, "á")
	_is(p.got(), "+s", "a filler before the Backspaces")
	_again()
	for e: InputEventKey in burst(0, "ư") + burst(1, "ứ"):   # a slow frame brings two keys at once
		p.feed(e)
	p.run(32)
	_is(p.got(), "+w +s", "two keys in one frame")


func test_vni() -> void:
	_down("A")
	p.got()
	_write(1, "á")
	_lift("1")
	_is(p.got(), "+s -s +1 -1", "the release says it was 1")
	_write(1, "à")
	_is(p.got(), "+2", "from then on VNI")
	_lift("2")
	_is(p.got(), "-2", "let go")
	_write(1, "a")
	_is(p.got(), "+0", "0 takes the mark away")
	_lift("0")
	_down("D")
	_lift("D")
	p.got()
	_write(1, "đ")
	_is(p.got(), "+9", "D 9")
	_lift("9")
	p.got()
	for k: String in "WASDJ":
		_down(k)
		_lift(k)
	_is(p.got(), "+w -w +a -a +s -s +d -d +j -j", "the letters come through by themselves")
	_down("A")
	p.got()
	_write(1, "á")
	_lift("S")
	_is(p.got(), "+1 -1 +s -s", "switched back to Telex")
	_again()
	_down("A")
	_write(1, "á")
	_write(1, "a1")
	_is(p.got(), "+a +s -s +1", "the first digit held: its repeat shows it, S does not stay down")
	_lift("1")
	_is(p.got(), "-1", "and it is let go")
	_again()
	_down("A")
	_write(1, "á")
	p.got()
	for e: InputEventKey in burst(1, "a1") + [key(KEY_1, true, true)]:   # both repeats in one slow frame
		p.feed(e)
	p.run(32)
	_is(p.got(), "-s +1", "the same in one slow frame")
	_again()
	for k: String in "ASJ":
		_down(k)
		_lift(k)
	p.got()
	_write(3, "ásj")
	_lift("1")
	_is(p.got(), "+s -s +1 -1", "a first digit after a typed S: S does not stay down")
	_down("D")
	_lift("D")
	_down("Space")
	_lift("Space")
	_down("D")
	p.got()
	_write(1, "đ")
	_lift("D")
	p.run(500)
	_is(p.got(), "-d", "digits read, then Telex: the repeats of D are not a 9")
	_again()
	_down("A")
	_write(1, "á")
	_write(1, "à")
	_lift("1")
	_lift("2")
	_lift("A")
	_is(p.got(), "+a +s +f -s +1 -1 -f +2 -2 -a", "two first digits at once: none stays down")


func test_release() -> void:
	for e: InputEventKey in burst(0, "ư"):
		p.feed(e)
	_lift("W")
	_is(p.got(), "+w -w", "a tap shorter than a burst: the press is not left behind")
	p.run(3000)
	_write(0, "ư")
	p.got()
	p.run(1500)
	_is(p.got(), "", "still down")
	p.run(200)
	_is(p.got(), "-w", "no repeats: the release was lost")
	_write(0, "ư")
	p.got()
	p.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_is(p.got(), "-w", "window left")
	_write(0, "ư")
	p.run(300)
	_down("J")
	p.run(300)
	_lift("J")
	p.got()
	p.run(6000)
	_is(p.got(), "", "W stays while J comes and goes")
	_down("Shift")
	_lift("Shift")
	p.got()
	p.run(6000)
	_is(p.got(), "", "W stays after a dash with Shift, which ends its repeats")
	_lift("W")
	_is(p.got(), "-w", "W let go")


func test_rest() -> void:
	_down("A")
	p.got()
	_down("BackSpace")
	_is(p.got(), "", "a Backspace waits")
	p.run(64)
	_is(p.got(), "+back", "a real one")
	_lift("BackSpace")
	_is(p.got(), "-back", "and its release")
	_again()
	_write(0, "d")
	p.run(200)
	_is(p.got(), "+d -d", "on-screen keyboard: a tap")


func test_plain_keyboard() -> void:
	for k: String in ["W", "W", "A", "S", "D", "J", "S", "1", "2", "Space", "Escape", "Enter", "Left", "Shift", "BackSpace"]:
		_down(k)
		_is(p.out.size(), 1, k + " passes at once")
		_lift(k)
		_is(p.out.size(), 2, k + " is let go at once")
		p.got()
		if k != "BackSpace":
			_down("Escape")   # ends the word, as the real Backspace below must not follow a letter
			_lift("Escape")
			p.got()


func _send_all(events: Array) -> void:
	for e: InputEventKey in events:
		Input.parse_input_event(e)
	for i in 3:   # a timer alone may be used up by one long frame
		await process_frame
	await create_timer(0.08).timeout


func test_input() -> void:
	var ear := Ear.new()
	root.add_child(ear)
	var t: Node = load("res://src/core/telex.gd").new()
	root.add_child(t)
	await _send_all(burst(0, "ư"))
	_is(Input.is_action_pressed("move_up"), true, "Input: up is pressed")
	_is(ear.heard.size(), 1, "the game hears one key")
	await _send_all(burst(1, "ứ"))
	_is(Input.is_action_pressed("move_down") and Input.is_action_pressed("move_up"), true, "both are held")
	await _send_all([key(KEY_S, false), key(KEY_W, false)])
	_is(Input.is_action_pressed("move_down") or Input.is_action_pressed("move_up"), false, "both are let go")
	_is(ear.heard.any(func(e: InputEventKey) -> bool: return e.keycode in [KEY_BACKSPACE, KEY_UNKNOWN]), false, "no Backspace and no packet reaches the game")
	await _send_all(burst(0, "ư") + [key(KEY_W, false)])
	_is(Input.is_action_pressed("move_up") or Input.is_physical_key_pressed(KEY_W), false, "press and release in one frame do not stick")
	await _send_all(burst(0, "ư"))
	t.let_go()   # what a long hitch does; the repeats go on
	await _send_all([key(KEY_W, true, true)])
	_is(Input.is_action_pressed("move_up"), true, "a key let go too early comes back with its next repeat")
	await _send_all([key(KEY_W, false)])
	_is(Input.is_action_pressed("move_up"), false, "and goes with its release")
	await _send_all(burst(0, "ư"))
	t.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	await create_timer(0.05).timeout
	_is(Input.is_action_pressed("move_up"), false, "window left: up is let go")
	t.free()
	ear.free()


func test_text_field() -> void:
	var t: Node = load("res://src/core/telex.gd").new()
	root.add_child(t)
	var box := LineEdit.new()
	root.add_child(box)
	await _send_all(burst(0, "ư"))
	box.grab_focus()
	box.edit()
	await create_timer(0.05).timeout
	_is(Input.is_action_pressed("move_up"), false, "entering a text field lets go")
	await _send_all([key(KEY_T)] + burst(0, "ư") + burst(1, "ứ"))
	_is(box.text, "tứ", "typing in a text field")
	_is(Input.is_action_pressed("move_up") or Input.is_action_pressed("move_down"), false, "and nothing is pressed")
	box.free()
	t.free()
	Input.parse_input_event(key(KEY_T, false))
	await process_frame


func test_battle() -> void:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": "ep01_hongbang", "no_brief": true, "helper_asked": true, "difficulty": "normal"})
	root.add_child(r)
	var t: Node = load("res://src/core/telex.gd").new()
	root.add_child(t)
	for i in 3:
		await process_frame
	r.state = "play"
	r.tut = -1
	r.modal = null
	var from: Vector2 = r.player.position
	await _send_all(burst(0, "ư"))
	await create_timer(0.3).timeout
	_is(r.player.position.y < from.y - 15.0, true, "battle: the hero walks up")
	await _send_all([key(KEY_W, false), key(KEY_A), key(KEY_A, false)] + burst(1, "ạ"))
	_is(Input.is_action_pressed("attack"), true, "battle: J attacks")
	await _send_all([key(KEY_J, false)])
	_is(Input.is_action_pressed("attack"), false, "battle: J is let go")
	await create_timer(0.3).timeout
	var at: Vector2 = r.player.position
	await create_timer(0.2).timeout
	_is(r.player.position.distance_to(at) < 2.0, true, "battle: the hero stands still")
	r.queue_free()
	t.queue_free()
	await process_frame
