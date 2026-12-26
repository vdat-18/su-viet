extends SceneTree
## Headless tests for the keyboard / gamepad / touch round: pre-battle briefing focus and the co-op chip rules,
## story and bedtime focus, the 56 px CheckBox target, the web reduce-motion default.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/focus_a11y_tests.gd --quit-after 3000
## Uses a scratch save path; the real save is not touched.

var Briefing: GDScript
var ACCESS: GDScript
var UIS: GDScript

var _pass := 0
var _fail := 0
var _save: Node


class FakeArmy extends RefCounted:
	func alive_count() -> int:
		return 6


class FakeRun extends Node:
	var ep := {"id": "ep01_hongbang", "title": "T", "year": "938", "objective": "O"}
	var army = null
	var tide_mode := false
	var terrain = null
	var side = null
	var target = null
	var land := true
	var line_rule := false
	var player := Node2D.new()
	var WW := 2000.0
	var WH := 1200.0
	var endless := false
	var boss_only := false
	var args := {}
	var diff := "normal"
	var coop = null
	var refuse_coop := false

	func set_coop(on: bool) -> void:
		if refuse_coop:
			return
		coop = Node.new() if on else null

	func set_difficulty(d: String) -> void:
		diff = d


func _initialize() -> void:
	await process_frame
	Briefing = load("res://src/game/briefing.gd")
	ACCESS = load("res://src/core/access.gd")
	UIS = load("res://src/ui/ui.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_focus_a11y_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_reduce_default, test_briefing_focus, test_coop_chip_rules, test_checkbox_target, test_story_focus]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d fail" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _briefing(run: FakeRun) -> Control:
	var host := Control.new()
	root.add_child(host)
	run.player.position = Vector2(500, 600)
	host.add_child(run)
	var b: Control = Briefing.new()
	host.add_child(b)
	b.call("open", run)
	return b


func test_reduce_default() -> Array:
	var e: Array = []
	if not ACCESS.default_reduce_motion(false, true):
		e.append("OS asks for reduced motion and no saved choice: should default on")
	if ACCESS.default_reduce_motion(true, true):
		e.append("a saved choice must win over the OS")
	if ACCESS.default_reduce_motion(false, false):
		e.append("no OS preference: stay off")
	ACCESS.apply_os_default()  # not web: must do nothing and not throw
	if _save.d.has("reduce_motion"):
		e.append("desktop run must not write reduce_motion")
	return e


func test_briefing_focus() -> Array:
	var e: Array = []
	var run := FakeRun.new()
	run.army = FakeArmy.new()
	var b := await _briefing(run)
	await process_frame
	await process_frame
	b.call("show_details", true)
	await process_frame
	await process_frame
	var go: Button = b.get("_go")
	if go == null or go.focus_mode != Control.FOCUS_ALL:
		e.append("start button must be focusable")
	elif root.gui_get_focus_owner() != go:
		e.append("start button should hold the focus on open")
	for k: String in b.get("_btns"):
		if (b.get("_btns")[k] as Button).focus_mode != Control.FOCUS_ALL:
			e.append("formation button %s is not focusable" % k)
	if (b.get("_chip") as Button).focus_mode != Control.FOCUS_ALL:
		e.append("difficulty chip is not focusable")
	b.get_parent().queue_free()
	return e


func test_coop_chip_rules() -> Array:
	var e: Array = []
	_save.set_v("coop", false)
	var run := FakeRun.new()
	run.args = {"mutators": ["x"]}
	var b := await _briefing(run)
	b.call("show_details", true)
	if b.get("_coop_chip") != null:
		e.append("co-op chip must not exist in a mutator battle")
	b.get_parent().queue_free()
	var run2 := FakeRun.new()
	run2.boss_only = true
	var b2 := await _briefing(run2)
	b2.call("show_details", true)
	if b2.get("_coop_chip") != null:
		e.append("co-op chip must not exist in a boss duel")
	b2.get_parent().queue_free()
	if load("res://src/core/coop_logic.gd").here_touch_only():
		return e  # touch-only host: the chip is hidden anyway
	var run3 := FakeRun.new()
	run3.refuse_coop = true
	var b3 := await _briefing(run3)
	b3.call("show_details", true)
	b3.call("_toggle_coop")
	if bool(_save.get_v("coop", false)):
		e.append("a refused co-op toggle must not be saved")
	run3.refuse_coop = false
	b3.call("_toggle_coop")
	if not bool(_save.get_v("coop", false)):
		e.append("an accepted co-op toggle should be saved")
	b3.get_parent().queue_free()
	return e


func test_checkbox_target() -> Array:
	var e: Array = []
	UIS.make_theme()  # installs the node_added hook
	var host := Control.new()
	root.add_child(host)
	var cb := CheckBox.new()
	cb.text = "x"
	host.add_child(cb)
	await process_frame
	if cb.get_combined_minimum_size().y < 56.0:
		e.append("CheckBox is %s px tall, want >= 56" % cb.get_combined_minimum_size().y)
	host.queue_free()
	return e


func test_story_focus() -> Array:
	var e: Array = []
	var s: Control = load("res://src/ui/story.gd").new()
	s.set("args", {"beats": "prologue", "then": "timeline"})
	root.add_child(s)
	await process_frame
	await process_frame
	if s.focus_mode != Control.FOCUS_ALL:
		e.append("story page must be focusable")
	elif root.gui_get_focus_owner() != s:
		e.append("story page should hold the focus on open")
	s.queue_free()
	return e
