extends SceneTree
## The pause sheet: fits the battle canvas at every text size, full-size sliders, leaving asks once and forgets.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/pause_look_tests.gd --quit-after 6000
## The real save is never touched (a scratch save path is used).

var _fail := 0
var _save: Node
var _loc: Node
var _done := 0


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_pause_look_tests_save.json"
	root.size = Vector2i(1280, 720)
	for t: Callable in [test_fits, test_leave, test_sound_helper, test_walk]:
		var before := _fail
		_save.d = _save._defaults()
		_loc.lang = "vi"
		await t.call()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
	_loc.lang = "vi"
	_save.d = saved
	_save.path = saved_path
	_check(_done == 4, "only %d of 4 sections finished" % _done)
	print("---- pause look: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _make() -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": "ep01_hongbang", "no_brief": true, "helper_asked": true, "difficulty": "normal"})
	root.add_child(r)
	for i in 3:
		await process_frame
	r.state = "play"
	r.tut = -1
	r.set_process(false)
	r.helper_avail = true
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	await process_frame
	await process_frame


func _sheet(r: Node) -> Control:
	return r.modal.get_child(1).get_child(0)


func _by_text(r: Node, key: String) -> Button:
	for b: Button in r.modal.find_children("*", "Button", true, false):
		if b.text == _loc.t(key):
			return b
	return null


func test_fits() -> void:
	var r: Node = await _make()
	for lang in ["vi", "en"]:
		for size in [100, 115, 130]:
			for mode in ["keys", "pad", "touch"]:
				_loc.lang = lang
				_save.d["text_scale"] = size
				r.hud_touchy = mode == "touch"
				r.pad_last = mode == "pad"
				r._open_pause()
				for i in 4:
					await process_frame
				var tag := "%s %d %s" % [lang, size, mode]
				var s := _sheet(r)
				_check(s.size.x <= 1264.0 and s.size.y <= 704.0, "%s: the sheet fits (%s)" % [tag, s.size])
				if size == 100:
					_check(s.size.x <= 740.0, "%s: about 720 wide (%s)" % [tag, s.size])
				for c: Control in r.modal.find_children("*", "Button", true, false) + r.modal.find_children("*", "HSlider", true, false):
					_check(c.size.y >= 56.0 and c.size.x >= 56.0, "%s: %s is a full target (%s)" % [tag, c, c.size])
					_check(s.get_global_rect().encloses(c.get_global_rect()), "%s: %s inside the sheet" % [tag, c])
				# armed leave button: the longer question still fits
				var leave := _by_text(r, "pause_quit")
				leave.grab_focus()
				leave.pressed.emit()
				await process_frame
				await process_frame
				_check(s.size.y <= 704.0, "%s: fits while asking (%s)" % [tag, s.size])
				for l: Label in r.modal.find_children("*", "Label", true, false):
					_check(not l.text.contains("{n}") and not l.text.contains("1/3") and l.text != "", "%s: clean line '%s'" % [tag, l.text])
				r._pause_back.call()
				await process_frame
	_done += 1
	await _free(r)


func test_leave() -> void:
	var r: Node = await _make()
	r._open_pause()
	await process_frame
	var b := _by_text(r, "pause_quit")
	b.grab_focus()
	b.pressed.emit()
	_check(b.text == _loc.t("pause_confirm") and r.modal != null, "the first press asks")
	_by_text(r, "btn_resume").grab_focus()
	_check(b.text == _loc.t("pause_quit") and not b.get_meta("sure") and b.icon != null, "moving on forgets it")
	b.grab_focus()
	b.pressed.emit()
	_check(r.modal != null and b.text == _loc.t("pause_confirm"), "then it asks again")
	_check(not r.modal.find_children("*", "Button", true, false).any(func(x: Button): return x.text == _loc.t("pause_help")), "no toast button for the controls")
	r._pause_back.call()
	_check(r.state == "play" and r.modal == null, "back in the same frame")
	_done += 1
	await _free(r)


func test_sound_helper() -> void:
	var r: Node = await _make()
	r._open_pause()
	await process_frame
	var hs: Array = r.modal.find_children("*", "HSlider", true, false)
	_check(hs.size() == 2, "two sliders")
	(hs[1] as HSlider).value = 0.35
	_check(is_equal_approx(float(_save.get_v("sfx", 0.5)), 0.35), "effects volume saved")
	_check((hs[1].get_parent().get_child(2) as Label).text == "35%", "percent follows")
	var hb := _by_text(r, "helper_off")
	hb.pressed.emit()
	_check(r.helper and hb.text == _loc.t("helper_on") and hb.has_meta("sel_prev"), "help on looks selected")
	hb.pressed.emit()
	_check(not r.helper and hb.text == _loc.t("helper_off") and not hb.has_meta("sel_prev"), "help off again")
	r._pause_back.call()
	_done += 1
	await _free(r)


func test_walk() -> void:
	var r: Node = await _make()
	r._open_pause()
	await process_frame
	var first := root.gui_get_focus_owner()
	_check(first == _by_text(r, "btn_resume"), "Resume has the focus")
	var seen := {}
	var at := first
	for i in 9:
		seen[at] = true
		at = at.find_valid_focus_neighbor(SIDE_BOTTOM)
	_check(seen.size() == 9 and at == first, "down visits all 9 controls and comes round (%d)" % seen.size())
	r._pause_back.call()
	_done += 1
	await _free(r)
