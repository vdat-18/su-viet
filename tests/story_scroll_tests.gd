extends SceneTree
## Headless tests for the handscroll sheet (src/ui/story_scroll.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/story_scroll_tests.gd --quit-after 3000

const KEYS := ["high_contrast", "dyslexia", "low_fx", "reduce_motion"]
var _pass := 0
var _fail := 0
var _script: GDScript
var _save: Node


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  ", what)


## The sheet placed as story.gd places it, on a page `w` wide.
func _make(w: float) -> Array:
	var page := Control.new()
	root.add_child(page)
	page.size = Vector2(w, 720)
	var s: PanelContainer = _script.new()
	s.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	s.offset_top = -230
	s.offset_left = 40
	s.offset_right = -40
	s.offset_bottom = -26
	s.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var c := Control.new()
	s.add_child(c)
	page.add_child(s)
	await process_frame
	await process_frame
	return [page, s, c]


func _initialize() -> void:
	await process_frame
	_script = load("res://src/ui/story_scroll.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	for k: String in KEYS:
		_save.d.erase(k)

	for w: float in [1280.0, 1558.0]:
		var at := "%d wide: " % int(w)
		var made: Array = await _make(w)
		var s: Control = made[1]
		var c: Control = made[2]
		_check(s.get_global_rect().is_equal_approx(Rect2(40, 490, w - 80, 204)), at + "sheet placed")
		_check(c.get_rect().is_equal_approx(Rect2(38, 14, w - 80 - 76, 204 - 28)), at + "content inset 38 / 14")
		_check(s.get_global_rect().end.y + _script.OVER <= 716.0, at + "nothing past y 716")
		_check(s.plate, at + "plate on")
		_check(s.paper_rect().is_equal_approx(Rect2(12, 0, w - 80 - 24, 204)), at + "paper ends under the rods")
		s.open = 0.5
		_check(is_equal_approx(s.paper_rect().get_center().x, s.size.x / 2.0), at + "opens from the centre")
		_check(c.modulate.a == 0.0, at + "content waits for the paper")
		s.snap()
		_check(s.open == 1.0 and c.modulate.a == 1.0, at + "snap opens")
		s.open = 0.0
		_check(is_equal_approx(s.paper_rect().size.x, 24.0), at + "rods touch when rolled up")
		await process_frame  # draws it rolled up
		c.custom_minimum_size.y = 420
		await process_frame
		await process_frame
		_check(is_equal_approx(s.get_global_rect().end.y, 694.0) and s.size.y == 448.0, at + "grows upward")
		made[0].queue_free()

	var m: Array = await _make(1280.0)
	var s: Control = m[1]
	s.unroll(0.32)
	_check(s.open == 0.0 and s._tw != null, "unroll starts rolled up")
	s.unroll(0.32)
	await process_frame
	await process_frame
	_check(get_processed_tweens().size() == 1, "a second call replaces the first")
	await create_timer(0.5).timeout
	await process_frame
	_check(s.open == 1.0 and s._tw == null and get_processed_tweens().is_empty(), "unroll ends open, no tween left")
	s.unroll(5.0)
	s.snap()
	await process_frame
	_check(s.open == 1.0 and get_processed_tweens().is_empty(), "snap stops the unrolling")
	s.unroll(5.0)
	m[0].remove_child(s)
	_check(s.open == 1.0 and s._tw == null, "leaving the tree ends it")
	s.unroll(0.32)
	_check(s.open == 1.0 and s._tw == null, "outside the tree: open at once")
	s.free()
	m[0].queue_free()

	_save.d["low_fx"] = true
	m = await _make(1280.0)
	m[1].unroll(0.32)
	_check(m[1].open == 1.0 and m[1]._tw == null and m[2].modulate.a == 1.0, "low effects: open at once")
	m[0].queue_free()
	_save.d.erase("low_fx")
	for k: String in ["high_contrast", "dyslexia"]:
		_save.d[k] = true
		m = await _make(1280.0)
		_check(not m[1].plate, k + ": no plate")
		m[0].queue_free()
		_save.d.erase(k)

	_save.d = saved
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
