extends SceneTree
## Headless tests for the "Bang hom nay" strip (src/core/streak_logic.gd, src/ui/home_strip.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/home_strip_tests.gd --quit-after 3000

var SL: GDScript = null
var HS: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	SL = load("res://src/core/streak_logic.gd")
	HS = load("res://src/ui/home_strip.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_hs_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_basic, test_freeze, test_reset_keeps_best, test_clock_back, test_simulation, test_milestones_once, test_strip, test_routes]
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


func test_basic() -> Array:
	var e: Array = []
	var s := {}
	var r: Dictionary = SL.touch(s, 100)
	if r["streak"] != 1: e.append("first day should be 1")
	SL.touch(s, 100)
	if s["ps_streak"] != 1: e.append("same day changed streak")
	SL.touch(s, 101)
	if s["ps_streak"] != 2: e.append("next day should be 2")
	return e


func test_freeze() -> Array:
	var e: Array = []
	var s := {}
	SL.touch(s, 100)
	SL.touch(s, 101)
	var r: Dictionary = SL.touch(s, 103)  # missed 102
	if not r["used_freeze"] or s["ps_streak"] != 3 or s["ps_freezes"] != 1: e.append("one missed day should use a card: %s" % str(r))
	SL.touch(s, 105)
	if s["ps_freezes"] != 0 or s["ps_streak"] != 4: e.append("second card")
	SL.touch(s, 107)
	if s["ps_streak"] != 1: e.append("no card: reset to 1, got %d" % s["ps_streak"])
	return e


func test_reset_keeps_best() -> Array:
	var e: Array = []
	var s := {}
	for d in range(100, 110):
		SL.touch(s, d)
	SL.touch(s, 200)
	if s["ps_streak"] != 1 or s["ps_best"] != 10: e.append("best lost: %s" % str(s))
	if SL.live(s, 300) != 0: e.append("stale streak should show 0")
	return e


func test_clock_back() -> Array:
	var e: Array = []
	var s := {}
	SL.touch(s, 100)
	SL.touch(s, 101)
	SL.touch(s, 50)
	if s["ps_streak"] != 2 or s["ps_last_day"] != 101: e.append("clock back changed state: %s" % str(s))
	if SL.live(s, 50) != 2: e.append("live with past clock")
	return e


func test_simulation() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	for seed_i in 20:
		rng.seed = 1000 + seed_i
		var s := {}
		var day := 20000
		var rewards := {}
		var best_seen := 0
		for i in 200:
			day += 1 + (rng.randi() % 3 if rng.randf() < 0.3 else 0)
			if rng.randf() < 0.03:
				day -= rng.randi_range(1, 5)  # clock set back
			var r: Dictionary = SL.touch(s, day)
			if int(s["ps_streak"]) < 0 or int(s["ps_freezes"]) < 0 or int(s["ps_freezes"]) > 2:
				e.append("bad state %s" % str(s))
				return e
			if int(s["ps_best"]) < best_seen or int(s["ps_best"]) < int(s["ps_streak"]):
				e.append("best went down")
				return e
			best_seen = int(s["ps_best"])
			for m: int in r["rewards"]:
				if rewards.has(m):
					e.append("milestone %d paid twice" % m)
					return e
				rewards[m] = true
			if SL.live(s, day) < 0: e.append("live < 0")
	return e


func test_milestones_once() -> Array:
	var e: Array = []
	var s := {}
	var got: Array = []
	for d in range(1, 105):
		got.append_array(SL.touch(s, d)["rewards"])
	if got != [3, 7, 14, 30, 60, 100]: e.append("rewards %s" % str(got))
	if SL.next_milestone(100) != 0 or SL.next_milestone(5) != 7: e.append("next_milestone")
	# JSON round trip (floats)
	var back: Variant = JSON.parse_string(JSON.stringify(s))
	if SL.touch(back, 106)["rewards"] != []: e.append("float save repaid")
	return e


func test_strip() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			root.size = size
			var host := Control.new()
			host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var vb := VBoxContainer.new()
			host.add_child(vb)
			root.add_child(host)
			var strip: Control = HS.build(vb)
			await process_frame
			await process_frame
			if strip.size.y > 150.0 or strip.get_combined_minimum_size().y > 150.0:
				e.append("strip too tall %s at %s" % [str(strip.size.y), str(size)])
			var n := 0
			for b in strip.find_children("*", "Button", true, false):
				n += 1
				if (b as Button).size.y < 56.0: e.append("button < 56 px at %s" % str(size))
				if (b as Button).text.contains("hs_"): e.append("missing string in %s" % (b as Button).text)
			if n != 5: e.append("expected 5 cards, got %d" % n)
			host.queue_free()
			await process_frame
	root.get_node("Loc").lang = "vi"
	return e


func test_routes() -> Array:
	var e: Array = []
	var src := FileAccess.get_file_as_string("res://src/main.gd")
	for r in ["story", "daily", "word_guess", "today", "game_picker"]:
		if not src.contains('"%s": "res://' % r): e.append("route %s missing in main.gd SCENES" % r)
	var strs := FileAccess.get_file_as_string("res://src/ui/home_strip.gd")
	for r in ["story", "daily", "word_guess", "today", "game_picker"]:
		if not strs.contains('"%s"' % r): e.append("route %s unused" % r)
	for m in [3, 7, 14, 30, 60, 100]:
		if root.get_node("Loc").t("hs_title_%d" % m) == "hs_title_%d" % m: e.append("title %d missing" % m)
	return e
