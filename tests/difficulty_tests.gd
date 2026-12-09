extends SceneTree
## Headless tests for the difficulty ladder (src/core/difficulty.gd, src/data/ui/difficulty.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/difficulty_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used). The battle side (run.gd) is measured with the bot,
## see docs/modules.md.

var D: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	D = load("res://src/core/difficulty.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_difficulty_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_ids, test_normal_is_identity, test_easy_is_old_assist, test_ladder_monotonic,
		test_current_and_assist, test_store, test_helpers, test_strings]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func test_ids() -> Array:
	var e: Array = []
	if D.IDS != ["easy", "normal", "hard", "hero"]:
		e.append("ids")
	for id in D.IDS:
		var m: Dictionary = D.mult(id)
		for k in ["speed", "damage", "hp", "count", "ally", "hero", "drop", "player_hp", "merit"]:
			if not m.has(k) or float(m[k]) <= 0.0:
				e.append("%s lacks %s" % [id, k])
	if D.clean("bogus") != "normal" or D.clean(null) != "normal":
		e.append("unknown id must clean to normal")
	return e


func test_normal_is_identity() -> Array:
	var e: Array = []
	for k in D.mult("normal"):
		if not is_equal_approx(float(D.mult("normal")[k]), 1.0):
			e.append("normal.%s must be exactly 1.0 (the game as it was)" % k)
	return e


func test_easy_is_old_assist() -> Array:
	var e: Array = []
	var m: Dictionary = D.mult("easy")
	if m["speed"] != 0.75 or m["damage"] != 0.6 or m["player_hp"] != 1.4:
		e.append("easy must equal the old assist option (0.75 / 0.6 / 1.4)")
	if D.merit_gain(100, "easy") != 100:
		e.append("easy gives no merit bonus (same progress rules as assist)")
	return e


func test_ladder_monotonic() -> Array:
	var e: Array = []
	var up := ["speed", "damage", "hp", "count", "merit"]
	var down := ["ally", "drop"]
	for i in range(1, D.IDS.size()):
		var a: Dictionary = D.mult(D.IDS[i - 1])
		var b: Dictionary = D.mult(D.IDS[i])
		for k in up:
			if float(b[k]) < float(a[k]):
				e.append("%s.%s should not be below %s" % [D.IDS[i], k, D.IDS[i - 1]])
		for k in down:
			if float(b[k]) > float(a[k]):
				e.append("%s.%s should not be above %s" % [D.IDS[i], k, D.IDS[i - 1]])
	for id in ["hard", "hero"]:
		if float(D.mult(id)["speed"]) <= 1.0 or float(D.mult(id)["hp"]) <= 1.0 or float(D.mult(id)["damage"]) <= 1.0:
			e.append("%s must be harder than normal" % id)
		if float(D.mult(id)["merit"]) < 1.0:
			e.append("merit bonus must never reduce")
	return e


func test_current_and_assist() -> Array:
	var e: Array = []
	_save.d.erase("difficulty")
	_save.set_v("assist", false)
	if D.current() != "normal":
		e.append("default is normal")
	_save.set_v("assist", true)
	if D.current() != "easy":
		e.append("an old save with assist on maps to easy")
	_save.set_v("difficulty", "hard")
	if D.current() != "hard":
		e.append("the difficulty key wins over assist")
	_save.set_v("difficulty", "nonsense")
	if D.current() != "easy":
		e.append("a bad value falls back to the assist mapping")
	return e


func test_store() -> Array:
	var e: Array = []
	D.store("hero")
	if str(_save.get_v("difficulty")) != "hero" or bool(_save.get_v("assist", true)):
		e.append("hero stored, assist off")
	D.store("easy")
	if not bool(_save.get_v("assist", false)):
		e.append("easy keeps the old assist flag on")
	D.store("zzz")
	if D.current() != "normal":
		e.append("unknown id stores normal")
	return e


func test_helpers() -> Array:
	var e: Array = []
	if D.scale_count(0, 2.0) != 0 or D.scale_count(1, 0.1) != 1 or D.scale_count(5, 1.2) != 6 or D.scale_count(5, 1.0) != 5:
		e.append("scale_count (rounded, min 1 when present)")
	for id in D.IDS:
		for base in [0, 1, 10, 109]:
			if D.merit_gain(base, id) < base:
				e.append("merit never reduced (%s %d)" % [id, base])
	if D.merit_gain(100, "hard") <= 100 or D.merit_gain(100, "hero") <= D.merit_gain(100, "hard"):
		e.append("hard / hero earn a small bonus")
	if D.merit_gain(100, "hero") > 150:
		e.append("the bonus is small")
	return e


func test_strings() -> Array:
	var e: Array = []
	for k in ["dfc_title", "dfc_label", "dfc_chip", "dfc_merit_note", "dfc_bonus", "dfc_badge_hard", "dfc_badge_hero"]:
		if _loc.t(k) == k:
			e.append("missing string " + k)
	for id in D.IDS:
		for k in ["dfc_" + id, "dfc_d_" + id]:
			if _loc.t(k) == k:
				e.append("missing string " + k)
	return e
