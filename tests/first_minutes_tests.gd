extends SceneTree
## Headless tests: the first-run "one language or both" question and the short first-battle briefing.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/first_minutes_tests.gd --quit-after 3000
## Uses a scratch save path; the real save is not touched.

var Briefing: GDScript
var FirstRun: GDScript
var _fail := 0
var _save: Node
var _loc: Node


class FakeArmy extends RefCounted:
	func alive_count() -> int:
		return 6


class FakeRun extends Node:
	var ep := {"id": "ep01_hongbang", "title": "T", "year": "938", "objective": "O"}
	var army = FakeArmy.new()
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

	func _update_tutorial(_d: float) -> void:
		pass

	func set_coop(on: bool) -> void:
		coop = Node.new() if on else null

	func set_difficulty(d: String) -> void:
		diff = d


func _initialize() -> void:
	await process_frame
	Briefing = load("res://src/game/briefing.gd")
	FirstRun = load("res://src/ui/first_run.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_first_minutes_tests_save.json"
	await _language_choice()
	await _short_briefing()
	_save.d = saved
	_save.path = saved_path
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fail += 1
		print("FAIL  " + what)


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion())


func _first_run(touch: bool) -> Control:
	_save.d = _save._defaults()
	_save.d["touch"] = touch
	var s: Control = FirstRun.new()
	root.add_child(s)
	await process_frame
	return s


func _language_choice() -> void:
	var one: String = _loc.t("fr_lang_one")
	for touch in [true, false]:
		var s := await _first_run(touch)
		var ticked := "✔ " + one
		_ok(_buttons(s).any(func(b): return b.text == ticked), "preselection, touch=%s" % touch)
		s.queue_free()
	for pick in [false, true]:
		var s := await _first_run(not pick)
		s.call("_pick", 2, pick)
		await process_frame
		s.call("_go", true)
		_ok(_save.d["bilingual"] == pick and _loc.bilingual == pick, "saved choice both=%s" % pick)
		s.queue_free()
	# Skip keeps one language, whatever was tried before and on every device
	var s := await _first_run(true)
	s.call("_pick", 2, true)
	await process_frame
	s.call("_go", false)
	_ok(not _save.d["bilingual"] and not _loc.bilingual, "skip: one language")
	s.queue_free()


func _briefing(run: FakeRun) -> Control:
	var host := Control.new()
	host.size = Vector2(1558, 720)  # 844x390 under canvas_items / expand
	root.add_child(host)
	run.player.position = Vector2(500, 600)
	host.add_child(run)
	var b: Control = Briefing.new()
	host.add_child(b)
	b.call("open", run)
	for i in 4:
		await process_frame
	return b


func _key(b: Control, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.pressed = true
	b.call("_input", ev)


func _short_briefing() -> void:
	_save.d = _save._defaults()
	var run := FakeRun.new()
	var b := await _briefing(run)
	var all := _buttons(b)
	_ok(all.size() == 1 and all[0] == b.get("_go"), "fresh save shows only Start, got %d" % all.size())
	_ok((b.call("preview_spots") as Array).is_empty(), "no unexplained ally dots")
	for k in [KEY_T, KEY_P, KEY_1, KEY_2, KEY_3, KEY_I]:
		_key(b, k)
	_ok(run.diff == "normal" and run.coop == null and b.get("choice") == "follow", "hidden hotkeys do nothing")
	var pan: Control = b.get("_pan")
	var shown := pan.size * pan.scale
	_ok(shown.x <= 1558.0 and shown.y <= 720.0, "fits 844x390: %s" % shown)
	b.get_parent().queue_free()

	_save.d["seen"].append("tutorial_controls")
	var b2 := await _briefing(FakeRun.new())
	_ok((b2.get("_btns") as Dictionary).size() == 3 and b2.get("_more") != null, "formations and the way to the details return")
	b2.call("show_details", true)
	_ok((b2.get("_btns") as Dictionary).size() == 3 and b2.get("_chip") != null, "chips and formations return")
	b2.get_parent().queue_free()

	_save.d = _save._defaults()
	_save.d["tutorial_off"] = true
	var b3 := await _briefing(FakeRun.new())
	b3.call("show_details", true)
	_ok(b3.get("_chip") != null, "tutorial turned off: full briefing")
	b3.get_parent().queue_free()
