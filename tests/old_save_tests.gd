extends SceneTree
## Old saves still work (backlog 9.5): a save as commit 34b674e wrote it, half-written saves and wrong-typed
## saves all load and open the hub, episode select, a battle, results, mastery and the codex.
## Run: bash tools/godot.sh --headless --path . -s res://tests/old_save_tests.gd --quit-after 3000
## Script errors do not stop a suite by themselves: tools/run_tests.sh fails on any "SCRIPT ERROR" line.
## Only user://_old_save_tests/ is written.

const DIR := "user://_old_save_tests/"

var _save: Node
var _data: Node
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_data = root.get_node("Data")
	var profiles: GDScript = load("res://src/core/profiles.gd")
	var saved_dir: String = profiles.dir
	profiles.dir = DIR
	DirAccess.make_dir_recursive_absolute(DIR)
	_clear()

	await _test_old_save()
	await _test_wrong_types()
	_test_half_written()
	_test_bad_index(profiles)

	_clear()
	DirAccess.remove_absolute(DIR)
	profiles.dir = saved_dir
	_save.path = DIR + "gone/save.json"  # nothing more may reach a real save
	_save._dirty = false
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  " + what)


func _clear() -> void:
	var da := DirAccess.open(DIR)
	if da:
		for f in da.get_files():
			da.remove(f)


func _write(text: String, name := "save.json") -> void:
	var f := FileAccess.open(DIR + name, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _load(text: String) -> void:
	_clear()
	_write(text)
	_save.load_profile(DIR + "save.json")


## The keys and shapes 34b674e wrote. It had no difficulty / mastery / secrets / skill_marks / bilingual toggle.
func _old_save() -> Dictionary:
	var e0 := str(_data.episodes[0]["id"])
	var e1 := str(_data.episodes[1]["id"])
	var card := str(_data.codex.keys()[0])
	return {
		"lang": "vi", "bilingual": true, "music": 0.3, "sfx": 0.6, "voice": false, "shake": false, "assist": true,
		"touch": false, "nickname": "An", "class_code": "", "teacher_pin": "1234", "ai_enabled": false,
		"codex": [card], "done": {e0: true, e1: true}, "stars": {e0: 3, e1: 2}, "seen": ["first_run", "tutorial_controls"],
		"merit": 250, "unlocks": ["cung", "giao"], "weapon": "giao", "heat": 1, "perm": {"hp": 2},
		"runs": 7, "wins": 5, "deaths": 2, "kills": 190, "play_seconds": 1234.5,
		"quiz": {e0: {"right": 4, "wrong": 1}}, "qlog": [{"q": "q1", "ok": true}], "unlock_all": false, "tutor_questions": 3,
		"class_lesson": "", "class_nick": "", "class_results": [], "class_watch": "",
		"teacher_lesson": "", "teacher_lesson_sel": [], "teacher_lesson_story": true, "teacher_import": "",
		"adapt": {e1: {"losses": 1}}, "badges": ["first_win"], "seasons_done": [], "endless_best": {"ly": 6},
		"cosmetic": {"owned": []}, "daily_streak": 2, "daily_last": 20000, "br_best": {e0: 41.5}, "br_runs": 2,
		"km_touch_size": "l", "pt_limit": 0, "hr_seen": [], "low_fx": false, "text_scale": 100,
		"some_future_key": {"a": 1},
	}


func _test_old_save() -> void:
	var old := _old_save()
	_load(JSON.stringify(old))
	_check(_save.recovered == "", "old save flagged as " + _save.recovered)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(old))
	for k: String in parsed:
		# JSON has floats only, so compare the text form of both sides after one round trip
		var now: Variant = JSON.parse_string(JSON.stringify(_save.d.get(k)))
		_check(now == parsed[k], "old value lost: %s was %s now %s" % [k, parsed[k], now])
	_check(load("res://src/core/difficulty.gd").current() == "easy", "old assist save is not easy")
	await _open_all("old")
	_save.save()
	_save.load_profile(DIR + "save.json")
	for k: String in ["done", "stars", "codex", "unlocks", "perm"]:
		var now: Variant = JSON.parse_string(JSON.stringify(_save.d.get(k)))
		var want: Variant = parsed[k]
		if k == "codex":  # playing may add cards, never remove
			_check((want as Array).all(func(c): return (now as Array).has(c)), "codex lost after play")
		else:
			_check(now == want, "after play and reload: %s = %s" % [k, now])
	_check(int(_save.d["merit"]) >= 250 and int(_save.d["kills"]) >= 190, "progress counters went down")


func _test_wrong_types() -> void:
	var schema: GDScript = load("res://src/core/save_schema.gd")
	var keys: Array = _save._defaults().keys()
	for list: Array in [schema.NUMBERS, schema.BOOLS, schema.STRINGS, schema.ARRAYS, schema.DICTS]:
		keys.append_array(list)
	var junk: Array = [[1, "x"], {"z": [1]}, "abc", 5, null, true]
	for shift in junk.size():
		var bad := {}
		for i in keys.size():
			bad[keys[i]] = junk[(i + shift) % junk.size()]
		_load(JSON.stringify(bad))
		for k: String in schema.NUMBERS:
			if _save.d.has(k) and not (_save.d[k] is float):
				_check(false, "wrong-typed number kept: %s %s" % [k, _save.d[k]])
		_check(_save.d["done"] is Dictionary and str(_save.d["lang"]) in ["vi", "en"], "core not repaired %d" % shift)
		await _open_all("junk%d" % shift)
	# right container, junk inside
	var e0 := str(_data.episodes[0]["id"])
	_load(JSON.stringify({"lang": "zz", "done": {e0: "x"}, "stars": {e0: []}, "endless_best": {"ly": [1]},
		"adapt": {e0: 4}, "mastery": {"cung": "x"}, "skill_marks": {e0: 3}, "cosmetic": {"owned": 2, "band": []},
		"br_best": {e0: "x"}, "codex": [null, {}], "secrets": [null], "badges": [1]}))
	_check(str(_save.d["lang"]) in ["vi", "en"], "unknown language kept")
	await _open_all("nested")


func _test_half_written() -> void:
	var full := JSON.stringify(_old_save())
	for n in [0, 1, 20, full.length() / 2, full.length() - 1]:
		_load(full.substr(0, n))
		_check(int(_save.d["merit"]) == 0 and _save.d["done"] is Dictionary, "half-written at %d: no defaults" % n)
		# with a good backup the progress comes back
		_clear()
		_write(full, "save.json.bak")
		_write(full.substr(0, n))
		_save.load_profile(DIR + "save.json")
		_check(int(_save.d["merit"]) == 250 and _save.recovered == "restored",
			"half-written at %d: backup not used" % n)


func _test_bad_index(profiles: GDScript) -> void:
	for bad in ['{"active": [], "list": [{"slot": 1}]}', '{"active": 1, "list": [{"slot": {}}, {"slot": 1, "name": 5}]}']:
		_load("{}")
		_write(bad, "profiles.json")
		_check(profiles.active_slot() == 1 and profiles.count() == 1, "wrong-typed profile index " + bad)


## Hub, episode select, a battle, results, mastery and codex.
func _open_all(tag: String) -> void:
	var e0 := str(_data.episodes[0]["id"])
	var result := {"episode": e0, "win": true, "stars": 2, "kills": 3, "quiz_right": 1, "quiz_total": 2,
		"merit": 10, "time": 60, "best_combo": 4, "perfect_dodges": 1}
	for s in [["ui/menu", {}], ["ui/explore", {}], ["ui/journey", {}], ["ui/timeline", {}], ["ui/mastery", {}],
			["ui/mastery", {"tab": "weapons"}], ["ui/codex", {}], ["ui/results", result],
			["game/run", {"episode": e0, "no_brief": true}]]:
		var n: Node = load("res://src/%s.gd" % s[0]).new()
		n.set("args", (s[1] as Dictionary).duplicate())
		root.add_child(n)
		for i in 20:
			await process_frame
		var built := n.get_child_count() > 0
		if s[0] == "game/run":
			built = built and n.get("player") != null and n.get("hud") != null
		_check(built, "%s: %s did not build" % [tag, s[0]])
		n.queue_free()
		paused = false
		Engine.time_scale = 1.0
		await process_frame
