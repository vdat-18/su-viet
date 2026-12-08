extends SceneTree
## Headless tests for src/core/jigsaw_logic.gd and the jg_ strings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/jigsaw_tests.gd --quit-after 3000

var L: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/jigsaw_logic.gd")
	var tests: Array[Callable] = [t_shuffle, t_solvable_by_swaps, t_move, t_solved, t_region, t_best, t_ui_keys]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func t_shuffle() -> Array:
	var rng := RandomNumberGenerator.new()
	for seed_v in 300:
		rng.seed = seed_v
		for s: Vector2i in L.SIZES:
			var b: Array = L.shuffle(s.x * s.y, rng)
			var sorted := b.duplicate()
			sorted.sort()
			if sorted != L.solved_board(s.x * s.y):
				return ["not a permutation: %s" % str(b)]
			if L.correct_count(b) != 0:
				return ["a piece starts at home: %s" % str(b)]
	return []


func t_solvable_by_swaps() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 100:
		var b: Array = L.shuffle(24, rng)
		var n := 0
		for pos in b.size():
			if L.move(b, pos, b.find(pos)):
				n += 1
		if not L.is_solved(b) or n > 23:
			return ["not solved in n-1 swaps"]
	return []


func t_move() -> Array:
	var b := [1, 0, 2]
	for bad: Array in [[0, 0], [-1, 1], [0, 3]]:
		if L.move(b, bad[0], bad[1]) or b != [1, 0, 2]:
			return ["invalid move %s changed the board" % str(bad)]
	if not L.move(b, 0, 1) or b != [0, 1, 2]:
		return ["swap failed: %s" % str(b)]
	return []


func t_solved() -> Array:
	if L.is_solved([]) or L.is_solved([1, 0]) or not L.is_solved([0, 1, 2]):
		return ["is_solved wrong"]
	return [] if L.is_correct([0, 2, 1], 0) and not L.is_correct([0, 2, 1], 1) else ["is_correct wrong"]


func t_region() -> Array:
	var e: Array = []
	for s: Vector2i in L.SIZES:
		var last: Rect2 = L.region(Vector2(1280, 853), s, s.x * s.y - 1)
		if not last.end.is_equal_approx(Vector2(1280, 853)):
			e.append("%s: last piece ends at %s" % [L.key(s), str(last.end)])
		var r := last.size.x / last.size.y
		if r < 0.85 or r > 1.18:
			e.append("%s: tile not square-ish (%f)" % [L.key(s), r])
	return e


func t_best() -> Array:
	var old := {"3x2": 6}
	if L.with_best(old, "3x2", 9)["3x2"] != 6 or L.with_best(old, "3x2", 4)["3x2"] != 4 or old["3x2"] != 6:
		return ["keeps the fewest and leaves the input alone"]
	return [] if L.with_best(null, "6x4", 30) == {"6x4": 30} else ["junk input"]


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/jigsaw.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/jigsaw.gd")
	var re := RegEx.create_from_string("\"(jg_[a-z_]+)\"")
	for m in re.search_all(src):
		if not d.has(m.get_string(1)):
			e.append("missing ui key " + m.get_string(1))
	for k: String in d:
		if not k.begins_with("jg_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	return e
