extends SceneTree
## Headless check of the "mapquiz" screen: builds it under a Control and plays a full session.
## Run: bash tools/godot.sh --headless --path . -s res://tests/mapquiz_check.gd --quit-after 3000
var fails := 0


func ck(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		fails += 1


func _initialize() -> void:
	await process_frame
	var save: Node = root.get_node("Save")
	var saved: Dictionary = (save.d as Dictionary).duplicate(true)
	var saved_path: String = str(save.path)
	save.path = "user://_mapquiz_check_save.json"
	save.d = save._defaults()
	var MG: GDScript = load("res://src/core/mapquiz_gen.gd")
	var host := Control.new()
	host.size = Vector2(1280, 720)
	root.add_child(host)
	var s: Control = load("res://src/ui/mapquiz.gd").new()
	s.args = {"seed": 3, "n": 10}
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(s)
	for i in 4:
		await process_frame
	ck(s.rounds.is_empty() and s._body.get_child_count() > 3, "picker shown first")
	s.start("")
	for i in 4:
		await process_frame
	ck(s.rounds.size() == 10, "10 rounds")
	ck(s._layer != null and s._layer.size.x > 100, "map layer has a size %s" % str(s._layer.size))
	ck(s.confirm().is_empty(), "confirm without a pin does nothing")
	var ev := InputEventKey.new()
	ev.keycode = KEY_RIGHT
	ev.pressed = true
	s._layer_input(ev)
	ck(s.pin.distance_to(s._layer.size * 0.5 + Vector2(6, 0)) < 0.1, "arrow key moves the pin 6 px")
	ev.shift_pressed = true
	ev.keycode = KEY_DOWN
	s._layer_input(ev)
	ck(s.pin.y > s._layer.size.y * 0.5 + 20, "shift + arrow moves further")
	var r0: Dictionary = s.rounds[0]
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = true
	mb.position = MG.project(r0["lat"], r0["lon"], s._layer.size)
	s._layer_input(mb)
	var res: Dictionary = s.confirm()
	ck(res.get("stars", -1) == 3 and res["points"] == 100, "click on the place = 3 stars, 100 points %s" % str(res))
	ck(s.confirm().is_empty(), "cannot confirm twice")
	ck(s.place_pin(Vector2(5, 5)) == false, "pin locked after the answer")
	ck(s.next(), "next round")
	for i in 3:
		await process_frame
	var r1: Dictionary = s.rounds[1]
	var far: Vector2 = Vector2.ZERO if MG.project(r1["lat"], r1["lon"], s._layer.size).y > s._layer.size.y * 0.5 else s._layer.size
	s.place_pin(far)
	res = s.confirm()
	ck(res.get("stars", -1) == 0, "far pin = 0 stars %s" % str(res))
	ck(s.missed.size() == 1 and (r1["qids"].is_empty() or s.review_ids.size() == 1), "miss recorded for review")
	s.next()
	for k in 8:
		for i in 3:
			await process_frame
		s.nudge(Vector2.ZERO)
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.pressed = true
		s._layer_input(enter)
		s._layer_input(enter)
	for i in 3:
		await process_frame
	ck(s.finished, "session finished after 10 rounds")
	ck(s.results.size() == 10, "10 results")
	ck(s.total_points >= 100, "points added up (%d)" % s.total_points)
	s.start("Thời Lý")
	for i in 3:
		await process_frame
	ck(not s.rounds.is_empty() and s.rounds.all(func(r): return r["era"] == "Thời Lý"), "era filter %d rounds" % s.rounds.size())
	save.d = saved
	save.path = saved_path
	print("---- mapquiz check: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
