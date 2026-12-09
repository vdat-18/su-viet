extends SceneTree
## Headless tests for src/core/quests.gd, the qs_ strings and the screen's button sizes.
## The logic tests use their own dictionaries; the screen test writes to the user save, so use a scratch APPDATA.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/quests_tests.gd --quit-after 3000

const MONDAY := 20794  # 2026-12-07

var Q: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	Q = load("res://src/core/quests.gd")
	var tests: Array[Callable] = [t_pick, t_progress, t_stamp_once, t_late_stamp, t_stickers_latch, t_junk, t_route, t_ui_keys]
	for t in tests:
		_report(t.get_method(), t.call())
	_report("t_screen", await t_screen())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _report(name: String, errs: Array) -> void:
	for m in errs:
		_fail += 1
		print("FAIL  %s: %s" % [name, m])
	if errs.is_empty():
		_pass += 1
		print("PASS  %s" % name)


## A save in which every quest of the week of `day` is finished.
func _full(day: int) -> Dictionary:
	var days := {}
	for i in 2:
		days[str(day + i)] = {"quiz": 5, "daily": 1, "battle": 2, "card": 2}
	return {"journal": {"days": days}, "codex": [], "done": {}, "stickers_placed": []}


func t_pick() -> Array:
	for w in 60:
		var start := MONDAY + w * 7
		for room: Dictionary in [{"cards": 50, "stickers": 5}, {"cards": 0, "stickers": 5}, {"cards": 0, "stickers": 0}]:
			var ids: Array = Q.pick(start, room)
			if ids != Q.pick(start, room) or ids.size() != 3:
				return ["not deterministic"]
			if ids[0] == ids[2] or ids[1] == ids[0] or ids[1] == ids[2]:
				return ["repeated quest %s" % str(ids)]
			for id in ["cards", "stickers"]:
				if ids.has(id) and int(room[id]) < int(Q.GOALS[id]):
					return ["impossible quest %s" % id]
	return []


func t_progress() -> Array:
	var s := {"codex": [], "done": {}}
	var r: Dictionary = Q.refresh(MONDAY, 100, s)
	if r["stamps"] != 0 or r["quests"].any(func(q): return q["have"] != 0 or q["done"]):
		return ["new player has progress: %s" % str(r)]
	s["journal"]["days"][str(MONDAY - 1)] = {"battle": 9, "quiz": 99, "daily": 1}
	r = Q.refresh(MONDAY, 100, s)
	return [] if r["quests"].all(func(q): return q["have"] == 0) else ["last week counted"]


func t_stamp_once() -> Array:
	for w in 4:
		var start := MONDAY + w * 7
		var s := _full(start)
		s["journal"]["codex_n"] = 0
		var r: Dictionary = Q.refresh(start + 1, 100, s)
		if r["quests"].any(func(q): return q["id"] == "stickers"):
			s["stickers_placed"] = ["a@1@1", "b@2@2"]
			r = Q.refresh(start + 1, 100, s)
		if r["stamps"] != 1:
			return ["no stamp in week %d: %s" % [w, str(r)]]
		var saved: Dictionary = JSON.parse_string(JSON.stringify(s))
		r = Q.refresh(start + 6, 100, saved)
		if r["stamps"] != 1 or r["fresh"]:
			return ["stamped twice after a reload: %s" % str(r)]
	return []


func t_late_stamp() -> Array:
	var s := {"codex": [], "done": {}, "stickers_placed": []}
	Q.refresh(MONDAY, 100, s)
	var full := _full(MONDAY)
	s["journal"]["days"] = full["journal"]["days"]
	s["stickers_placed"] = ["a@1@1", "b@2@2"]
	var r: Dictionary = Q.refresh(MONDAY + 7, 100, s)
	if r["stamps"] != 1 or not r["fresh"]:
		return ["finished week lost: %s" % str(r)]
	r = Q.refresh(MONDAY + 70, 100, s)
	return [] if r["stamps"] == 1 else ["an empty week changed the stamps"]


func t_stickers_latch() -> Array:
	var s := {"codex": [], "done": {}, "stickers_placed": []}
	var day := MONDAY
	while Q.pick(day, {"cards": 100, "stickers": 3})[2] != "stickers":
		day += 7
	Q.refresh(day, 100, s)
	s["stickers_placed"] = ["a@1@1", "b@2@2"]
	Q.refresh(day, 100, s)
	s["stickers_placed"] = []
	var q: Dictionary = Q.refresh(day, 100, s)["quests"][2]
	return [] if q["done"] and q["have"] == 2 else ["finished quest was undone: %s" % str(q)]


func t_junk() -> Array:
	for junk: Variant in [null, 5, "x", {}, {"week": MONDAY, "ids": ["nope"], "done": []}]:
		var r: Dictionary = Q.refresh(MONDAY, 0, {"quests": junk, "quests_stamps": junk})
		if r["quests"].size() != 3 or r["stamps"] != 0:
			return ["junk %s: %s" % [str(junk), str(r)]]
	return []


func t_route() -> Array:
	var main := FileAccess.get_file_as_string("res://src/main.gd")
	for id: String in Q.GOALS:
		for done: bool in [false, true]:
			for due: int in [0, 3]:
				var to: String = Q.route(id, done, due)
				if to == "" and not (id == "daily" and done):
					return ["%s has no route" % id]
				if to != "" and not main.contains("\"%s\": \"res://" % to):
					return ["unknown route " + to]
	return []


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/quests.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/quests.gd")
	var re := RegEx.create_from_string("\"(qs_[a-z0-9_]+)\"")
	for m in re.search_all(src):
		var k := m.get_string(1)
		if k != "qs_q_" and not d.has(k):
			e.append("missing ui key " + k)
	for id: String in Q.GOALS:
		if not d.has("qs_q_" + id):
			e.append("no text for quest " + id)
	for k: String in d:
		if not k.begins_with("qs_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	return e


func t_screen() -> Array:
	var screen: Control = load("res://src/ui/quests.gd").new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(screen)
	await process_frame
	await process_frame
	var buttons := screen.find_children("*", "Button", true, false)
	var e: Array = []
	if buttons.size() < 2:
		e.append("no action buttons")
	for b: Button in buttons:
		if b.size.x < 56 or b.size.y < 56:
			e.append("small target %s %s" % [b.text, str(b.size)])
	if screen.is_processing():
		e.append("per-frame work")
	screen.queue_free()
	return e
