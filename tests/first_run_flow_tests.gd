extends SceneTree
## Headless tests: the three steps of the first screen (src/ui/first_run.gd, docs/ui/03-lan-dau.md).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/first_run_flow_tests.gd --quit-after 3000
## Uses a scratch save path; the real save is not touched.

var _fail := 0
var _done := 0
var _save: Node
var _loc: Node
var _kit: GDScript


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_kit = load("res://src/ui/ui.gd")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var both: bool = _loc.bilingual
	_save.path = "user://_first_run_flow_tests_save.json"
	root.size = Vector2i(1280, 720)
	var tests: Array[Callable] = [test_steps, test_cancel, test_one_red, test_answers, test_calm, test_skip]
	for t in tests:
		var before := _fail
		_save.d = _save._defaults()
		_loc.set_language("vi")
		_loc.bilingual = false
		await t.call()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
	_loc.bilingual = both
	_loc.set_language("vi")
	_save.d = saved
	_save.path = saved_path
	_check(_done == tests.size(), "only %d of %d tests finished" % [_done, tests.size()])
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  " + what)


func _open(args := {}) -> Control:
	var n: Control = load("res://src/ui/first_run.gd").new()
	n.set("args", args)
	n.theme = _kit.make_theme()
	root.add_child(n)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(3)
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await _frames(2)


func _frames(k: int) -> void:
	for i in k:
		await process_frame


func _button(n: Control, id: String) -> Button:
	return n.find_child(id, true, false) as Button


func _press(n: Control, id: String) -> void:
	_button(n, id).pressed.emit()
	await _frames(2)


func _cancel() -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = "ui_cancel"
		e.pressed = down
		root.push_input(e)
	await _frames(2)


## The numbers of the slots that carry a seal.
func _seals(n: Control) -> Array:
	return [1, 2, 3].filter(func(i: int) -> bool: return n.find_child("Slot%d" % i, true, false).has_node("Seal"))


func _at(n: Control, step: int, what: String) -> void:
	_check(n.get("_step") == step, "%s: step %s, not %d" % [what, n.get("_step"), step])
	_check(_seals(n) == range(1, step), "%s: seals %s" % [what, _seals(n)])
	_check(_button(n, "Back").visible == (step > 1), what + ": Back shows only after step 1")
	_check(root.gui_get_focus_owner() == _button(n, "Go"), "%s: focus on %s" % [what, root.gui_get_focus_owner()])


func test_steps() -> void:
	var n: Control = await _open()
	_at(n, 1, "opened")
	await _press(n, "Go")
	_at(n, 2, "after one Go")
	await _press(n, "Go")
	_at(n, 3, "after two Go")
	_check(not (_save.d["seen"] as Array).has("first_run"), "not done before the third answer")
	await _press(n, "Go")
	_check(_seals(n) == [1, 2, 3], "the last answer is stamped too")
	_check((_save.d["seen"] as Array).has("first_run"), "done after the third answer")
	await _close(n)
	_done += 1


func test_cancel() -> void:
	var n: Control = await _open()
	await _cancel()
	_at(n, 1, "cancel on step 1")
	await _press(n, "Go")
	await _cancel()
	_at(n, 1, "cancel on step 2")
	await _press(n, "Go")
	await _press(n, "Go")
	await _press(n, "Back")
	_at(n, 2, "Back on step 3")
	await _close(n)
	_done += 1


func test_one_red() -> void:
	var red: StyleBox = _kit._button_boxes("primary")["normal"]
	for lang in ["vi", "en"]:
		for step in [1, 2, 3]:
			_loc.set_language(lang)
			var n: Control = await _open({"step": step})
			_at(n, step, "%s opened at %d" % [lang, step])
			var reds := n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
				return b.is_visible_in_tree() and b.get_theme_stylebox("normal") == red)
			_check(reds == [_button(n, "Go")], "%s step %d: %d red buttons" % [lang, step, reds.size()])
			await _close(n)
	_done += 1


## The answers survive going back and forth and are what gets saved.
func test_answers() -> void:
	var n: Control = await _open()
	await _press(n, "PairBoth")
	await _press(n, "Go")
	await _press(n, "ChoiceA")  # easy
	await _press(n, "Go")
	await _press(n, "ChoiceA")  # touch
	await _press(n, "Back")
	_check(_button(n, "ChoiceA").text.begins_with("✔ ") and not _button(n, "ChoiceB").text.begins_with("✔ "), "easy is still ticked")
	await _press(n, "Go")
	_check(_button(n, "ChoiceA").text.begins_with("✔ "), "touch is still ticked")
	await _press(n, "Go")
	for k in ["bilingual", "assist", "auto_attack", "touch"]:
		_check(_save.get_v(k, false) == true, "%s not saved" % k)
	await _close(n)
	_done += 1


## Reduced motion: nothing moves after a pick or a step.
func test_calm() -> void:
	_save.set_v("reduce_motion", true)
	var before := get_processed_tweens()
	var n: Control = await _open({"step": 2})
	await create_timer(0.4).timeout
	n.call("_pick", 0, true)
	await process_frame
	var left := get_processed_tweens().filter(func(t: Tween) -> bool: return t.is_running() and not before.has(t))
	_check(left.is_empty(), "%d tweens run after a pick" % left.size())
	await _press(n, "Go")
	for c in n.find_children("*", "Control", true, false):
		if c.offset_transform_scale != Vector2.ONE or c.offset_transform_rotation != 0.0:
			_check(str(c.name) == "Seal" or c.get_parent().name == "Seal", "%s is not at rest" % c.name)
	await _close(n)
	_done += 1


func test_skip() -> void:
	var n: Control = await _open({"step": 2})
	n.call("_pick", 0, true)
	await _press(n, "Skip")
	_check((_save.d["seen"] as Array).has("first_run") and not _save.get_v("assist", true), "Skip leaves with the defaults")
	await _close(n)
	_done += 1
