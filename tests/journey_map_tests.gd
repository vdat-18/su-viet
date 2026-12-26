extends SceneTree
## Journey map: gold road, seals, selected tag, sheet buttons, success sequence (docs/ui/05, T1 and T2).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/journey_map_tests.gd --quit-after 6000

var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node
var _data: Node
var _ui: GDScript
var _scr: GDScript
var _view: SubViewport


## Stands in for main.gd: remembers where a button wanted to go.
class FakeMain extends Node:
	var ui: Control
	var current: Node
	var went: Array = []

	func goto(scene: String, a: Dictionary = {}) -> void:
		went.append([scene, a.duplicate(true)])


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  ", what)


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	_ui = load("res://src/ui/ui.gd")
	_scr = load("res://src/ui/journey.gd")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = _save.path
	_save.path = "user://journey_map_test.json"
	await _t_two_done()
	await _t_fresh_and_full()
	await _t_sequence()
	await _t_skip()
	await _t_reduced()
	await _t_asked()
	await _t_two_modes()
	await _t_fits()
	await _t_fits(false)
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _reset(done: int) -> void:
	_save.d = _save._defaults()
	_save.set_v("lang", "vi")
	_loc.lang = "vi"
	_finish_lessons(done)


func _finish_lessons(done: int) -> void:
	for i in done:
		var id := str(_data.episodes[i]["id"])
		_save.d["done"][id] = true
		_save.d["stars"][id] = 1 + i % 3


func _open(args := {}, width := 1280, frames := 3) -> Control:
	_view = SubViewport.new()
	_view.size = Vector2i(width, 720)
	root.add_child(_view)
	var holder := Control.new()
	holder.theme = _ui.make_theme()
	holder.size = Vector2(width, 720)
	_view.add_child(holder)
	var j: Control = _scr.new()
	j.set("args", args)
	holder.add_child(j)
	_ui.full(j)
	for i in frames:
		await process_frame
	return j


func _close() -> void:
	_view.queue_free()
	await process_frame


func _forget() -> void:
	_scr.set("_known_done", -1)


func _seal_count(j: Control) -> int:
	return (j._seals as Array).filter(func(s: Variant) -> bool: return s != null and s.visible).size()


func _button(j: Control, text: String) -> Button:
	for b: Button in j._card.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func _lit(j: Control) -> Array:
	var out: Array = []
	for i in j._tags.size():
		if j._tags[i].get_theme_stylebox("normal") is StyleBoxFlat:
			out.append(i)
	return out


func _t_two_done() -> void:
	_forget()
	_reset(2)
	var j := await _open()
	_check(_seal_count(j) == 2 and j._seals[0].get_parent() == j._nodes[0], "two finished lessons carry a seal")
	_check(is_equal_approx(j._walked.size.x, j._centre(2).x), "gold road ends at the next node")
	_check(_lit(j) == [2], "only the selected tag is indigo: %s" % str(_lit(j)))
	_check(_button(j, _loc.t("jr_play")) != null and _button(j, _loc.t("jr_replay")) == null, "next lesson: Play")
	_check(j._celebrated == -1, "nothing to celebrate on the first visit")
	for i in 30:
		await process_frame
	_check(j._pics[0] != null and j._pics[1] != null and j._pics[2] == null and j._pics[3] == null, "pictures only for finished lessons")
	var flag := Rect2(j._flag.position, j._flag.size)
	_check(flag.position.y >= j.BANNER_H, "flag clear of the era plates: %s" % str(flag))
	# a finished lesson
	j._select(0, true)
	var go := _button(j, _loc.t("jr_goto_next") % 3)
	_check(_button(j, _loc.t("jr_replay")) != null and go != null and _lit(j) == [0], "finished lesson: Play again and a way to the next one")
	_check(j._nodes[2].focus_neighbor_bottom.is_empty() and not j._nodes[0].focus_neighbor_bottom.is_empty(), "down from the node reaches the sheet")
	go.pressed.emit()
	_check(j._selected == 2 and _view.gui_get_focus_owner() == _button(j, _loc.t("jr_play")), "'go to lesson 3' selects it and focuses Play")
	# a locked lesson
	j._select(5, true)
	_check(_button(j, _loc.t("jr_play")) == null and _button(j, _loc.t("jr_goto_next") % 3) != null, "locked lesson: only the way back to the next one")
	var most := 0
	for b: Button in j._nodes:
		most = maxi(most, b.find_children("*", "Control", true, false).size() + 3)  # + itself, tag, status line
	_check(most <= 6, "at most 6 controls per node, got %d" % most)
	await _close()


func _t_fresh_and_full() -> void:
	_forget()
	_reset(0)
	var j := await _open()
	_check(j._pulse != null and _seal_count(j) == 0 and j.is_processing(), "fresh save: pulse, no seals")
	await _close()
	_forget()
	_reset(_data.episodes.size())
	j = await _open({}, 1558)
	_check(j._pulse == null and _seal_count(j) == _data.episodes.size(), "all done: every node sealed, no pulse")
	_check(is_equal_approx(j._walked.size.x, j._road.custom_minimum_size.x), "all done: the whole road is gold")
	_check(_button(j, _loc.t("jr_replay")) != null, "all done: Play again")
	await _close()


func _final(j: Control, next: int, tag: String) -> void:
	_check(_seal_count(j) == next, tag + ": all seals are down")
	_check(j._looks[next - 1] == "done" and j._looks[next] == "next", tag + ": nodes show their state")
	_check(is_equal_approx(j._walked.size.x, j._centre(next).x), tag + ": road inked to the next node")
	_check(j._pulse.visible and j._flag.visible and j._flag.offset_transform_position == Vector2.ZERO, tag + ": flag in place")
	_check(j._nodes[next].offset_transform_scale == Vector2.ONE, tag + ": next node at rest")
	_check(j._fx == null, tag + ": sequence over")


func _t_sequence() -> void:
	_forget()
	_reset(2)
	await _open()
	await _close()
	_finish_lessons(3)
	var j := await _open({}, 1280, 1)
	_check(j._looks[2] == "won" and j._looks[3] == "locked" and not j._flag.visible, "start pose before the first frame")
	await process_frame
	await process_frame
	_check(j._celebrated == 2 and j._fx != null, "celebrates the lesson just finished")
	_check(_button(j, _loc.t("jr_play")) != null, "Play is ready during the sequence")
	await create_timer(1.2).timeout
	_check(get_processed_tweens().is_empty(), "no tween left after 1.2 s")
	_final(j, 3, "after the sequence")
	await _close()
	j = await _open()
	_check(j._celebrated == -1, "only once")
	await _close()


func _t_skip() -> void:
	_forget()
	_reset(2)
	await _open()
	await _close()
	_finish_lessons(3)
	var j := await _open()
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	j._input(key)
	_final(j, 3, "skipped")
	await _close()


func _t_reduced() -> void:
	_forget()
	_reset(2)
	_save.set_v("reduce_motion", true)
	await _open()
	await _close()
	_finish_lessons(3)
	var j := await _open()
	_check(j._celebrated == 2, "reduced motion: still noticed")
	_final(j, 3, "reduced motion")
	_check(get_processed_tweens().is_empty(), "reduced motion: no tween at all")
	_check(not j.is_processing(), "reduced motion: still ring")
	j._goto_next()
	_check(get_processed_tweens().is_empty(), "reduced motion: 'go to' jumps")
	await _close()


func _t_asked() -> void:
	_forget()
	_reset(4)
	var j := await _open({"celebrate": str(_data.episodes[3]["id"])})
	_check(j._celebrated == 3, "args.celebrate works on the first visit")
	await _close()
	_forget()
	j = await _open({"celebrate": str(_data.episodes[9]["id"])})
	_check(j._celebrated == -1, "an unfinished lesson is not celebrated")
	await _close()
	_save.path = "user://journey_map_other.json"  # another pupil
	_finish_lessons(6)
	j = await _open()
	_check(j._celebrated == -1, "another pupil's progress is not news")
	await _close()
	_save.path = "user://journey_map_test.json"


## The red button follows the mode; in just play the story is one quiet button away.
func _t_two_modes() -> void:
	var fx := root.get_node("Fx")
	var was: Variant = fx.main
	var main := FakeMain.new()
	root.add_child(main)
	fx.main = main
	for learn: bool in [true, false]:
		_forget()
		_reset(2)
		_save.set_v("learn", learn)
		var j := await _open()
		for i in [2, 0]:  # the next lesson, a finished one
			j._select(i, true)
			var id := str(_data.episodes[i]["id"])
			var story := ["story", {"episode": id, "beats": "intro", "then": "run"}]
			var to: Array = story if learn else ["run", {"episode": id}]
			main.went = []
			_button(j, _loc.t("jr_replay" if i == 0 else "jr_play")).pressed.emit()
			_check(main.went == [to], "learn %s, lesson %d: Play went to %s" % [learn, i + 1, main.went])
			var hear := _button(j, _loc.t("learn_hear"))
			_check((hear == null) == learn, "learn %s, lesson %d: 'Hear the story' only in just play" % [learn, i + 1])
			if hear != null:
				main.went = []
				hear.pressed.emit()
				_check(main.went == [story], "Hear the story went to %s" % [main.went])
		_check(_button(j, _loc.t("jr_goto_next") % 3) != null, "learn %s: the way to the next lesson is still there" % learn)
		j._select(5, true)
		_check(_button(j, _loc.t("learn_hear")) == null, "a locked lesson has no story button")
		await _close()
	fx.main = was
	main.free()


## Every lesson's sheet fits its height, and every plate its text, in both languages and at the largest text size.
func _t_fits(learn := true) -> void:
	for cfg: Array in [["vi", 100, false], ["en", 115, false], ["vi", 130, false], ["en", 130, false], ["en", 130, true]]:
		for width: int in [1280, 1558]:
			for full: bool in [false, true]:
				_forget()
				_reset(_data.episodes.size() - 1 if full else 3)
				_loc.lang = cfg[0]
				_save.set_v("learn", learn)
				_save.set_v("text_scale", cfg[1])
				_save.set_v("dyslexia", cfg[2])
				for ep: Dictionary in _data.episodes:
					_save.d["seals"] = _save.d.get("seals", {})
					_save.d["seals"][str(ep["id"])] = {"best_diff": "hard", "side": true, "best_time": 1221}
				var tag := "%s %d%% %d%s" % [cfg[0], cfg[1], width, (" easy-read" if cfg[2] else "") + ("" if learn else " just play")]
				var j := await _open({}, width)
				var tall := 0.0
				var broad := 0.0
				for i in _data.episodes.size():
					j._select(i)
					await process_frame
					tall = maxf(tall, j._card.get_combined_minimum_size().y)
					broad = maxf(broad, j._card.get_combined_minimum_size().x)
					for l: Label in j._card.find_children("*", "Label", true, false):
						if l.get_line_count() > 1 and l.max_lines_visible > 0 and l.get_line_count() > l.max_lines_visible:
							_check(false, "%s: lesson %d title cut" % [tag, i + 1])
						if l.get_theme_font_size("font_size") < 18:
							_check(false, "%s: lesson %d type under 18" % [tag, i + 1])
				_check(tall <= 192.0, "%s: sheet %.0f high" % [tag, tall])
				_check(broad <= width - 80.0, "%s: sheet %.0f wide" % [tag, broad])
				_check(j.get_child(2).scale == Vector2.ONE, "%s: page is not shrunk" % tag)
				_check((j._card.get_parent() as Control).get_combined_minimum_size().y <= 600.0, "%s: page fits" % tag)
				for p: Node in j._road.get_children():
					if p is PanelContainer and p != j._flag:
						var l: Label = p.get_child(0)
						if l.get_line_count() > 2 or l.get_theme_font_size("font_size") < 18 or p.size.y > 60.5:
							_check(false, "%s: plate '%s' %d lines, size %d, %.0f high" % [tag, l.text, l.get_line_count(), l.get_theme_font_size("font_size"), p.size.y])
				for t: Label in j._tags:
					_check(t.position.y + t.size.y <= 384.0, "%s: tag inside the strip" % tag)
				await _close()
