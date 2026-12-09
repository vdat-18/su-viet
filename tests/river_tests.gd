extends SceneTree
## Headless tests for src/core/river_logic.gd and the rv_ strings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/river_tests.gd --quit-after 3000

var L: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/river_logic.gd")
	var tests: Array[Callable] = [t_run_length, t_rows_passable, t_gate, t_bump, t_lanes, t_questions, t_ui_keys]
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


## Whole runs with the shortest and longest gates end between 60 and 90 seconds.
func t_run_length() -> Array:
	for chars: int in [0, 400]:
		for seed_v in 40:
			var g: RefCounted = L.new(seed_v)
			var n := 0
			while g.phase != L.Phase.DONE and n < 10000:
				if g.step(1.0 / 60.0) & L.EV_GATE:
					g.open_gate(0, chars)
				n += 1
			if g.phase != L.Phase.DONE or g.time < 60.0 or g.time > L.MAX_TIME or g.gates < 3:
				return ["seed %d chars %d: time %f, gates %d" % [seed_v, chars, g.time, g.gates]]
	return []


## A boat that steers away from the nearest rocks can always finish without a bump.
func t_rows_passable() -> Array:
	for seed_v in 100:
		var g: RefCounted = L.new(seed_v)
		while g.phase != L.Phase.DONE:
			var near := 9.0
			for i in L.POOL:
				if g.rock_lane[i] >= 0 and g.rock_u[i] > -L.HIT_U:
					near = minf(near, g.rock_u[i])
			var blocked := {}
			for i in L.POOL:
				if g.rock_lane[i] >= 0 and absf(g.rock_u[i] - near) < 0.01:
					blocked[g.rock_lane[i]] = true
			if blocked.size() >= L.LANES:
				return ["seed %d: a row closes the river" % seed_v]
			if blocked.has(g.lane):
				for l in L.LANES:
					if not blocked.has(l):
						g.set_lane(l)
						break
			if g.step(1.0 / 60.0) & L.EV_GATE:
				g.open_gate(g.lane, 100)
		if g.bumps > 0:
			return ["seed %d: %d bumps" % [seed_v, g.bumps]]
	return []


func t_gate() -> Array:
	for ok: bool in [true, false]:
		var g: RefCounted = L.new(1)
		var ev := 0
		while not ev & L.EV_GATE:
			ev = g.step(0.05)
		var before: int = g.score
		g.open_gate(g.lane if ok else (g.lane + 1) % L.LANES, 100)
		while not ev & (L.EV_RIGHT | L.EV_WRONG):
			ev = g.step(0.05)
		if g.score - before != (L.GATE_POINTS if ok else 0) or g.right != int(ok) or g.gates != 1:
			return ["wrong score for ok=%s" % ok]
	return []


func t_bump() -> Array:
	var g: RefCounted = L.new(1)
	g.score = 5
	g.rock_lane[0] = 1
	g.rock_u[0] = 0.01
	g.rock_lane[1] = 1
	g.rock_u[1] = 0.02
	var ev: int = g.step(0.01)
	if not ev & L.EV_HIT or g.bumps != 1 or g.score != 5 or g.phase == L.Phase.DONE:
		return ["a bump costs nothing and counts once"]
	return []


func t_lanes() -> Array:
	var g: RefCounted = L.new(1)
	g.move(-5)
	var a: int = g.lane
	g.move(9)
	return [] if a == 0 and g.lane == 2 else ["lane not clamped"]


func t_questions() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var quiz: Array = []
	for id: String in JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/index.json")):
		var ep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/%s.json" % id))
		for q: Dictionary in ep.get("quiz", []):
			q["episode"] = id
			quiz.append(q)
	var reached := {str(quiz[-1]["episode"]): true}
	var order: Array = L.question_order(quiz, reached, r)
	if order.size() < 100:
		return ["only %d usable questions" % order.size()]
	if not reached.has(str(order[0]["episode"])):
		return ["reached lessons do not come first"]
	if str(L.question_order(quiz, {}, r)[0]["episode"]) != str(quiz[0]["episode"]):
		return ["a new player does not start with the first lesson"]
	for q: Dictionary in order:
		var g: Dictionary = L.gate_choices(q, r)
		var c: Array = g["choices"]
		if c.size() != 3 or c[g["answer"]] != q["choices"][int(q["answer"])] or c[0] == c[1] or c[1] == c[2] or c[0] == c[2]:
			return ["bad gate for %s" % q["id"]]
	return []


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/river.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/river.gd")
	var re := RegEx.create_from_string("\"(rv_[a-z_]+)\"")
	for m in re.search_all(src):
		if not d.has(m.get_string(1)):
			e.append("missing ui key " + m.get_string(1))
	for k: String in d:
		if not k.begins_with("rv_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	return e
