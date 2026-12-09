extends SceneTree
## Headless tests for src/core/surprise.gd and the sp_ strings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/surprise_tests.gd --quit-after 3000

var L: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/surprise.gd")
	var tests: Array[Callable] = [t_available, t_pick, t_weighting, t_remember, t_targets, t_ui_keys]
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


func _ids(list: Array) -> Array:
	return list.map(func(a): return a["id"])


func t_available() -> Array:
	var fresh := _ids(L.available({"reached": 0}))
	if fresh.has("review") or fresh.has("order") or fresh.has("picquiz") or not fresh.has("jigsaw"):
		return ["new player list wrong: %s" % str(fresh)]
	if _ids(L.available({"reached": 2})).has("order") or not _ids(L.available({"reached": 3})).has("order"):
		return ["order needs 3 reached lessons"]
	return ["daily offered after it is done"] if _ids(L.available({"reached": 3, "daily_done": true})).has("daily") else []


func t_pick() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var list: Array = L.available({"reached": 3})
	for i in 500:
		if ["drum", "who"].has(L.pick(list, [], rng, ["drum", "who"])["id"]):
			return ["picked an avoided activity"]
	if L.pick([list[0]], [], rng, [list[0]["id"]]) != list[0]:
		return ["must fall back when everything is avoided"]
	return [] if L.pick([], [], rng) == {} else ["empty list"]


func t_weighting() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var list: Array = L.available({"reached": 3})
	var n := {}
	for i in 20000:
		var id: String = L.pick(list, ["jigsaw", "drum"], rng)["id"]
		n[id] = int(n.get(id, 0)) + 1
	if n.size() != list.size():
		return ["some activity never picked"]
	return [] if n["drum"] < n["jigsaw"] and n["jigsaw"] * 3 < n["memory"] else ["weights wrong: %s" % str(n)]


func t_remember() -> Array:
	var old := ["a", "b"]
	if L.remember(old, "a") != ["b", "a"] or old != ["a", "b"] or L.remember(null, "x") != ["x"]:
		return ["order or input wrong"]
	var r: Array = []
	for i in 20:
		r = L.remember(r, str(i))
	return [] if r.size() == L.KEEP and r.back() == "19" else ["not capped"]


## Every target is a real route whose screen reads args.back.
func t_targets() -> Array:
	var e: Array = []
	var main := FileAccess.get_file_as_string("res://src/main.gd")
	for a: Dictionary in L.ACTIVITIES:
		var m := RegEx.create_from_string("\"%s\": \"(res://[^\"]+)\"" % a["route"]).search(main)
		if m == null:
			e.append("unknown route " + a["route"])
		elif not FileAccess.get_file_as_string(m.get_string(1)).contains("args.get(\"back\""):
			e.append("ignores args.back: " + a["route"])
		if L.target_args(a)["back"] != "surprise" or (a.get("args", {}) as Dictionary).has("back"):
			e.append("back arg wrong: " + a["id"])
	return e


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/surprise.json"))
	var want := ["sp_title", "sp_play", "sp_other"]
	for a: Dictionary in L.ACTIVITIES:
		want.append_array(["sp_n_" + a["id"], "sp_d_" + a["id"]])
	for k: String in want:
		if not d.has(k):
			e.append("missing ui key " + k)
	for k: String in d:
		for lang in ["vi", "en"]:
			var s := str(d[k].get(lang, ""))
			if s == "":
				e.append("empty " + k)
			for i in s.length():
				if s.unicode_at(i) >= 0x2000:
					e.append("symbol in " + k)
	return e
