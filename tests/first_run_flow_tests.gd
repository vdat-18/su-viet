extends SceneTree
## Headless tests: the three steps of the first screen (src/ui/first_run.gd, docs/ui/03-lan-dau.md).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/first_run_flow_tests.gd --quit-after 3000
## Uses a scratch save path; the real save is not touched.

var _fail := 0
var _done := 0
var _save: Node
var _loc: Node
var _kit: GDScript
var _learn: GDScript


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_kit = load("res://src/ui/ui.gd")
	_learn = load("res://src/core/learn.gd")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var both: bool = _loc.bilingual
	_save.path = "user://_first_run_flow_tests_save.json"
	root.size = Vector2i(1280, 720)
	var tests: Array[Callable] = [test_steps, test_cancel, test_one_red, test_answers, test_calm, test_skip,
		test_mode_waits, test_just_play, test_learn, test_mode_keys, test_mode_fits]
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
	# step 2 without an answer: the cards are the way on, so no Continue, and the focus must not sit on a card
	var waits: bool = step == 2 and n.get("_mode") == -1
	_check(_button(n, "Go").visible != waits, what + ": Continue shows unless the two cards wait for an answer")
	var focus := _button(n, "PairNormal" if waits else "Go")
	_check(root.gui_get_focus_owner() == focus, "%s: focus on %s" % [what, root.gui_get_focus_owner()])


func test_steps() -> void:
	var n: Control = await _open()
	_at(n, 1, "opened")
	await _press(n, "Go")
	_at(n, 2, "after one Go")
	await _press(n, "ChoiceB")
	_at(n, 3, "after Play and learn")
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
	await _press(n, "ChoiceB")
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
			_check(reds == ([] if step == 2 else [_button(n, "Go")]), "%s step %d: %d red buttons" % [lang, step, reds.size()])
			await _close(n)
	_done += 1


## The answers survive going back and forth and are what gets saved.
func test_answers() -> void:
	var n: Control = await _open()
	await _press(n, "PairBoth")
	await _press(n, "Go")
	await _press(n, "PairEasy")
	_at_mode(n, -1, "the small pair is not the answer")
	await _press(n, "ChoiceB")  # play and learn
	await _press(n, "ChoiceA")  # touch
	await _press(n, "Back")
	_at(n, 2, "Back with an answer")
	_at_mode(n, 1, "Play and learn is still ticked")
	_check(_ticked(n, "PairEasy") and not _ticked(n, "PairNormal"), "easy is still ticked")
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
	_check(_ticked(n, "PairEasy") and not _ticked(n, "PairNormal"), "the pick shows")
	var left := get_processed_tweens().filter(func(t: Tween) -> bool: return t.is_running() and not before.has(t))
	_check(left.is_empty(), "%d tweens run after a pick" % left.size())
	await _press(n, "ChoiceB")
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
	_check(_learn.on() and not _learn.chosen(), "Skip does not answer for the player: learn mode, notice still to come")
	await _close(n)
	_done += 1


func _ticked(n: Control, id: String) -> bool:
	return _button(n, id).text.begins_with("✔ ")


## Which of the two mode cards is ticked: -1 neither, 0 just play, 1 play and learn.
func _at_mode(n: Control, mode: int, what: String) -> void:
	_check(_ticked(n, "ChoiceA") == (mode == 0) and _ticked(n, "ChoiceB") == (mode == 1), "%s: ticks %s %s" % [what, _ticked(n, "ChoiceA"), _ticked(n, "ChoiceB")])


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
	await _frames(3)


## Two equal cards, each with a painting and one line; neither is chosen for the player.
func test_mode_waits() -> void:
	for lang in ["vi", "en"]:
		_loc.set_language(lang)
		var n: Control = await _open({"step": 2})
		_at_mode(n, -1, lang + " opened")
		var a := _button(n, "ChoiceA")
		var b := _button(n, "ChoiceB")
		_check(a.text == _loc.t("learn_play") and b.text == _loc.t("learn_study"), "%s: names %s, %s" % [lang, a.text, b.text])
		_check(a.size.is_equal_approx(b.size), "%s: equal size, not %s and %s" % [lang, a.size, b.size])
		_check(a.icon != null and b.icon != null and a.icon != b.icon, lang + ": each card has its own picture")
		_check((a.get_node("Second") as Label).text == _loc.t("learn_play_d") and (b.get_node("Second") as Label).text == _loc.t("learn_study_d"), lang + ": one line each")
		_check(not _learn.chosen(), "nothing is saved before an answer")
		await _close(n)
	_done += 1


## Continue, the card: two taps, and the third is Start on the briefing. No prologue is used up.
func test_just_play() -> void:
	var n: Control = await _open()
	await _press(n, "Go")
	await _press(n, "ChoiceA")
	_check(_seals(n) == [1, 2, 3] and n.get("_gone"), "two taps and the ticket is done")
	_check(_learn.chosen() and not _learn.on(), "just play is saved")
	_check((_save.d["seen"] as Array).has("first_run") and not (_save.d["seen"] as Array).has("prologue"), "the prologue waits for learn mode")
	var ep := str(root.get_node("Data").next_episode()["id"])
	_check(_learn.route(ep) == ["run", {"episode": ep}], "straight to the battle")
	_check(not _save.get_v("assist", true), "difficulty as shown on the ticket")
	await _close(n)
	_save.d = _save._defaults()
	n = await _open({"step": 2})
	await _press(n, "PairEasy")
	await _press(n, "ChoiceA")
	_check(_save.get_v("assist", false) and _save.get_v("auto_attack", false) and not _learn.on(), "easy goes with just play too")
	await _close(n)
	_done += 1


func test_learn() -> void:
	var n: Control = await _open({"step": 2})
	await _press(n, "ChoiceB")
	_check(not _learn.chosen(), "saved at the end of the ticket")
	await _press(n, "Go")
	_check(_learn.chosen() and _learn.on(), "play and learn is saved")
	_check((_save.d["seen"] as Array).has("prologue"), "the prologue comes first, as before")
	await _close(n)
	_done += 1


## Keyboard (a pad sends the same ui_ actions): a doubled Enter picks nothing, both cards are one arrow away.
func test_mode_keys() -> void:
	var n: Control = await _open()
	await _key(KEY_ENTER)
	await _key(KEY_ENTER)
	_at(n, 2, "Enter twice")
	_at_mode(n, -1, "Enter twice")
	await _key(KEY_UP)
	_check(root.gui_get_focus_owner() == _button(n, "ChoiceB"), "up from Normal: %s" % root.gui_get_focus_owner())
	await _key(KEY_LEFT)
	_check(root.gui_get_focus_owner() == _button(n, "ChoiceA"), "left: %s" % root.gui_get_focus_owner())
	await _key(KEY_RIGHT)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	_check(root.gui_get_focus_owner() == _button(n, "Back"), "Back is below the pair: %s" % root.gui_get_focus_owner())
	await _key(KEY_UP)
	await _key(KEY_UP)
	_check((root.gui_get_focus_owner() as Button).name.begins_with("Choice"), "and back up to a card: %s" % root.gui_get_focus_owner())
	await _key(KEY_ENTER)
	_check(n.get("_mode") >= 0, "Enter on a card answers")
	await _close(n)
	_done += 1


## Both canvases, normal and 130% text, answered or not: the sheet keeps its size, words stay inside the cards and
## clear of the picture, and the picture stays large.
func test_mode_fits() -> void:
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1558, 720)]:
		for lang in ["vi", "en"]:
			for scale: int in [100, 130]:
				for mode: int in [-1, 1]:
					_save.set_v("text_scale", scale)
					_loc.set_language(lang)
					var sv := SubViewport.new()
					sv.size = size
					root.add_child(sv)
					var n: Control = load("res://src/ui/first_run.gd").new()
					n.set("args", {"step": 2})
					n.set("_mode", mode)
					n.theme = _kit.make_theme()
					sv.add_child(n)
					n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
					await _frames(6)
					var tag := "%s %s %d%% mode %d" % [size, lang, scale, mode]
					var sheet := n.find_child("Sheet", true, false) as Control
					_check(sheet.size.y <= 641.0, "%s: sheet grew to %s" % [tag, sheet.size.y])
					for id in ["ChoiceA", "ChoiceB"]:
						var b := _button(n, id)
						var l := b.get_node("Second") as Label
						var font := b.get_theme_font("font")
						var fsize := b.get_theme_font_size("font_size")
						_check(font.get_string_size(b.text, 0, -1, fsize).x <= b.size.x - 24.0, "%s: name of %s is on one line" % [tag, id])
						_check(l.get_line_count() <= 2 and l.get_line_count() * l.get_line_height() <= l.size.y + 1.0, "%s: note of %s: %d lines" % [tag, id, l.get_line_count()])
						_check(b.get_theme_stylebox("normal").content_margin_bottom >= l.size.y, "%s: name and note of %s apart" % [tag, id])
						var room := b.size.y - b.get_theme_stylebox("normal").get_minimum_size().y - font.get_height(fsize)
						_check(room >= 90.0, "%s: picture of %s only %d high" % [tag, id, room])
					sv.queue_free()
					await _frames(2)
	_done += 1
