extends SceneTree
## Headless tests: look and key handling of the quiz panel (docs/ui/10, task 3; finding V2).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/quiz_look_tests.gd --quit-after 3000
## Uses a scratch save path; the real save is not touched.

const CANVAS := Vector2(1280, 720)
const Q := {"id": "look_test", "q": {"vi": "Câu hỏi?", "en": "Question?"}, "answer": 1, "explain": {"vi": "Vì thế.", "en": "Because."},
	"choices": [{"vi": "Một", "en": "One"}, {"vi": "Hai", "en": "Two"}, {"vi": "Ba", "en": "Three"}, {"vi": "Bốn", "en": "Four"}]}

var _fail := 0
var _checks := 0
var _save: Node
var _loc: Node
var _answers := 0


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var both: bool = _loc.bilingual
	_save.path = "user://_quiz_look_tests_save.json"
	root.size = Vector2i(CANVAS)
	for t: Callable in [test_battle_keys, test_held_keys, test_mashing, test_chosen_keys, test_confidence_keys,
			test_look, test_hint, test_reduced_motion, test_phone_bilingual, test_boxes_shared]:
		var before := _fail
		_save.d = _save._defaults()
		_loc.bilingual = false
		await t.call()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
	_loc.bilingual = both
	_save.d = saved
	_save.path = saved_path
	print("---- %d checks, %d failed" % [_checks, _fail])
	quit(0 if _fail == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fail += 1
		print("FAIL  " + what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
	await _frames(2)


func _key(code: Key, down: bool, echo := false) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = down
	k.echo = echo
	Input.parse_input_event(k)
	Input.flush_buffered_events()


func _tap(code: Key) -> void:
	_key(code, true)
	await _frames(2)
	_key(code, false)
	await _frames(2)


func _open(q: Dictionary = Q) -> Control:
	_answers = 0
	var p: Control = load("res://src/ui/quiz_panel.gd").new()
	p.set("question", q)
	p.connect("answered", func(_right: bool): _answers += 1)
	root.add_child(p)
	await _frames(3)
	return p


func _close(p: Control) -> void:
	p.queue_free()
	await _frames(2)


func _focused_slot(p: Control) -> int:
	var list: Array = p.get("_buttons")
	for i in list.size():
		if list[i][1] == root.gui_get_focus_owner():
			return i
	return -1


## V2: movement and command keys tapped as the panel opens, and movement keys tapped later, never answer.
func test_battle_keys() -> void:
	var p := await _open()
	for code: Key in [KEY_A, KEY_D, KEY_W, KEY_S, KEY_1, KEY_2, KEY_3]:
		await _tap(code)
	_ok(_answers == 0, "a key tapped in the first moment answered")
	await _wait(0.7)
	for code: Key in [KEY_A, KEY_S, KEY_D, KEY_W]:
		await _tap(code)
		_ok(_answers == 0, "%s answered" % OS.get_keycode_string(code))
	_ok(_focused_slot(p) == 3, "D shows answer D, focus is on %d" % _focused_slot(p))
	await _tap(KEY_ENTER)
	_ok(_answers == 1, "Enter confirms the answer with the focus")
	await _close(p)


func test_held_keys() -> void:
	for code: Key in [KEY_A, KEY_D, KEY_1]:
		_key(code, true)
		var p := await _open()
		for i in 5:
			_key(code, true, true)
			await _wait(0.15)
		_key(code, false)
		await _frames(2)
		_ok(_answers == 0, "held %s answered" % OS.get_keycode_string(code))
		await _close(p)


## Enter (player two's attack) or Space hammered across the end of the guard must not answer.
func test_mashing() -> void:
	for code: Key in [KEY_ENTER, KEY_SPACE]:
		var p := await _open()
		for i in 7:
			await _tap(code)
			await _wait(0.12)
		_ok(_answers == 0, "hammered %s answered" % OS.get_keycode_string(code))
		await _wait(0.6)
		await _tap(code)
		_ok(_answers == 1, "%s answers after a pause" % OS.get_keycode_string(code))
		await _close(p)


func test_chosen_keys() -> void:
	for n in 4:
		var p := await _open()
		await _wait(0.6)
		await _tap((KEY_1 + n) as Key)
		_ok(_answers == 1, "key %d answers" % (n + 1))
		await _close(p)
	var p := await _open()
	await _wait(0.6)
	await _tap(KEY_DOWN)
	_ok(_focused_slot(p) == 1, "down goes to the second answer")
	await _tap(KEY_ENTER)
	_ok(_answers == 1, "arrow and Enter answer")
	await _close(p)
	p = await _open()  # a tap or click is live from the start
	((p.get("_buttons") as Array)[0][1] as Button).pressed.emit()
	_ok(_answers == 1, "a tapped answer counts at once")
	await _close(p)


func test_confidence_keys() -> void:
	load("res://src/core/confidence_logic.gd").set_enabled(true)
	var p := await _open()
	await _tap(KEY_2)
	_ok(p.get("_conf_box") != null, "an early 2 rated")
	await _wait(0.7)
	await _tap(KEY_S)
	_ok(p.get("_conf_box") != null, "S skipped the stars")
	await _tap(KEY_2)
	_ok(p.get("_conf_box") == null and int(p.get("_stars")) == 2 and _answers == 0, "2 gives two stars")
	await _close(p)


func test_look() -> void:
	var p := await _open()
	var letters := ""
	for pair in p.get("_buttons"):
		var b: Button = pair[1]
		var chips := b.find_children("Chip", "Control", false, false)
		_ok(chips.size() == 1, "one chip per answer")
		var chip: Control = chips[0]
		letters += str(chip.get_meta("letter"))
		_ok(chip.mouse_filter == Control.MOUSE_FILTER_IGNORE and chip.size == Vector2(40, 40), "chip %s" % chip.size)
		_ok(b.text == str((Q["choices"][pair[0]] as Dictionary)["vi"]), "answer text is '%s'" % b.text)
		_ok(b.size.y >= 64.0, "answer height %s" % b.size.y)
		_ok(b.get_theme_stylebox("normal").get_margin(SIDE_LEFT) >= 12.0 + 40.0 + 8.0, "text keeps off the chip")
	_ok(letters == "ABCD", "letters are " + letters)
	var next: Button = p.get("_next")
	_ok(next.get_theme_stylebox("normal") == load("res://src/ui/ui.gd")._button_boxes("primary")["normal"], "Continue is the red button")
	var card: Control = p.get("_fb_card")
	_ok(not card.is_visible_in_tree(), "no feedback card before the answer")
	var before: float = ((p.get("_buttons") as Array)[0][1] as Control).size.y
	p.call("_pick", 0)
	await _frames(8)
	_ok(card.is_visible_in_tree() and card.is_ancestor_of(p.get("_fb")), "feedback card holds the text")
	_ok((p.get("_scroll") as Control).get_global_rect().grow(1.0).has_point(card.global_position + Vector2(1, 1)), "feedback card is in view")
	_ok(is_equal_approx(((p.get("_buttons") as Array)[0][1] as Control).size.y, before), "a marked row keeps its height")
	await _wait(0.4)
	_ok(is_equal_approx(card.modulate.a, 1.0), "feedback card ends opaque")
	await _close(p)


func test_hint() -> void:
	var p := await _open()
	p.call("_use_hint")
	var off := 0
	for pair in p.get("_buttons"):
		var b: Button = pair[1]
		_ok(not b.disabled or is_equal_approx(b.modulate.a, 1.0) or b.has_meta("fx_tw"), "a struck answer is not faded")
		if b.disabled:
			off += 1
			_ok(bool(b.get_node("Chip").get_meta("off", false)) and pair[0] != 1, "struck answer has a dull chip and is wrong")
	_ok(off == 1, "%d answers struck out" % off)
	await _close(p)


func test_reduced_motion() -> void:
	_save.set_v("reduce_motion", true)
	var p := await _open()
	for pair in p.get("_buttons"):
		_ok(not (pair[1] as Control).has_meta("fx_tw") and (pair[1] as Control).modulate.a == 1.0, "answers are in place")
	p.call("_pick", 1)
	_ok(not (p.get("_fb_card") as Control).has_meta("fx_tw"), "feedback is in place")
	_ok((p.get("_portrait") as Control).offset_transform_rotation == 0.0, "portrait stays still")
	await _close(p)


## The longest question, both languages, on a phone and on a desktop, at both text sizes.
func test_phone_bilingual() -> void:
	_loc.bilingual = true
	var best: Dictionary = {}
	var most := 0
	for q: Dictionary in root.get_node("Data").quiz:
		var n := str(q).length()
		if n > most:
			most = n
			best = q
	for touch in [true, false]:
		for pct in [100, 130]:
			_save.set_v("touch", touch)
			_save.set_v("text_scale", pct)
			var p := await _open(best)
			await _wait(0.4)
			var tag := "[touch=%s %d]" % [touch, pct]
			var screen := Rect2(Vector2.ZERO, CANVAS).grow(0.5)
			_ok(screen.encloses((p.get("_panel") as Control).get_global_rect()), tag + " sheet on screen")
			p.call("_pick", int(best["answer"]))
			await _wait(0.4)
			var view := (p.get("_scroll") as Control).get_global_rect()
			var top: float = (p.get("_fb_card") as Control).global_position.y
			_ok(top >= view.position.y - 1.0 and top < view.end.y - 40.0, tag + " feedback card in view")
			_ok(screen.encloses((p.get("_next") as Control).get_global_rect()), tag + " Continue on screen")
			await _close(p)


func test_boxes_shared() -> void:
	var p := await _open()
	var was: StyleBox = ((p.get("_buttons") as Array)[0][1] as Button).get_theme_stylebox("normal")
	_ok(((p.get("_buttons") as Array)[1][1] as Button).get_theme_stylebox("normal") == was, "answers share a face")
	await _close(p)
	p = await _open()
	_ok(((p.get("_buttons") as Array)[0][1] as Button).get_theme_stylebox("normal") == was, "a second panel allocates no new face")
	await _close(p)
