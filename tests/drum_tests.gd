extends SceneTree
## Headless tests for src/core/drum_logic.gd and the drum strings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/drum_tests.gd --quit-after 3000

var L: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/drum_logic.gd")
	var tests: Array[Callable] = [t_length, t_pattern, t_grows, t_judge, t_ui_keys, t_screen_loads]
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


func t_length() -> Array:
	var ok: bool = L.length_for(1) == 2 and L.length_for(2) == 3 and L.length_for(99) == L.MAX_LEN
	return [] if ok else ["wrong lengths"]


func t_pattern() -> Array:
	var rng := RandomNumberGenerator.new()
	for seed_i in 200:
		rng.seed = seed_i
		var p: Array = L.make_pattern(9, rng)
		if p.size() != L.length_for(9):
			return ["size %d" % p.size()]
		for i in p.size():
			if p[i] < 0 or p[i] >= L.PADS:
				return ["pad out of range: %s" % str(p)]
			if i >= 2 and p[i] == p[i - 1] and p[i] == p[i - 2]:
				return ["three in a row: %s" % str(p)]
	return []


func t_grows() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var p: Array = L.make_pattern(1, rng)
	for level in range(2, 15):
		var q: Array = L.make_pattern(level, rng, p)
		if q.size() != L.length_for(level):
			return ["level %d size %d" % [level, q.size()]]
		if q.size() > p.size() and q.slice(0, p.size()) != p:
			return ["level %d does not keep the earlier beats" % level]
		p = q
	return []


func t_judge() -> Array:
	var p := [0, 3, 1]
	var cases := [[[], "more"], [[0], "more"], [[0, 3], "more"], [[0, 3, 1], "done"],
		[[1], "wrong"], [[0, 3, 2], "wrong"], [[0, 3, 1, 0], "wrong"]]
	var errs: Array = []
	for c in cases:
		if L.judge(p, c[0]) != c[1]:
			errs.append("%s -> %s" % [str(c[0]), L.judge(p, c[0])])
	return errs


func t_ui_keys() -> Array:
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/drum.json"))
	if not table is Dictionary:
		return ["drum.json does not parse"]
	var errs: Array = []
	var re := RegEx.create_from_string("\"(dr_[a-z_]+)\"")
	for m in re.search_all(FileAccess.get_file_as_string("res://src/ui/drum.gd")):
		var k := m.get_string(1)
		if not k.ends_with("_") and not table.has(k):
			errs.append("missing key " + k)
	for k: String in table:
		if not k.begins_with("dr_") or str(table[k].get("vi", "")) == "" or str(table[k].get("en", "")) == "":
			errs.append("bad entry " + k)
	for i in L.PADS:
		if not table.has("dr_pad_%d" % i):
			errs.append("missing pad label %d" % i)
	return errs


func t_screen_loads() -> Array:
	var s: GDScript = load("res://src/ui/drum.gd")
	if s == null or not s.can_instantiate():
		return ["drum.gd does not compile"]
	for i in L.PADS:
		var w: AudioStreamWAV = s.make_sound(i)
		if w.data.size() < 1000:
			return ["pad %d has no sound" % i]
	return []
