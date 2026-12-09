extends SceneTree
## Headless tests for src/core/village_logic.gd and the vl_ strings (the save is not touched).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/village_tests.gd --quit-after 3000

var L: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	L = load("res://src/core/village_logic.gd")
	var tests: Array[Callable] = [t_earned, t_place, t_remove_refunds, t_parse, t_step, t_ui_keys]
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


func t_earned() -> Array:
	var e: Array = []
	if L.earned({}) != L.GIFT:
		e.append("a new save gets only the gift")
	var s := {"done": {"a": true}, "stars": {"a": 3.0}, "quiz": {"a": {"right": 4, "wrong": 2}}, "merit": 10}
	if L.earned(s) != L.GIFT + 20 + 15 + 4 + 20:
		e.append("wrong sum %d" % L.earned(s))
	s["merit"] = 0
	s[L.PEAK_KEY] = 10
	if L.earned(s) != L.GIFT + 59:
		e.append("spending merit must not take rice back")
	if L.earned({"done": "junk", "stars": [], "quiz": {"a": 1}, "merit": -5}) != L.GIFT:
		e.append("junk save")
	return e


func t_place() -> Array:
	var v := {}
	if L.place(v, -1, "tre", 99) != "cell" or L.place(v, 24, "tre", 99) != "cell" or L.place(v, 0, "x", 99) != "item":
		return ["bad cell or item accepted"]
	if L.place(v, 0, "dinh", 59) != "rice" or not v.is_empty():
		return ["built without enough rice"]
	if L.place(v, 0, "dinh", 60) != "" or L.place(v, 0, "tre", 99) != "taken" or v != {0: "dinh"}:
		return ["placing failed: %s" % str(v)]
	return []


func t_remove_refunds() -> Array:
	var save := {"done": {"a": true, "b": true}}
	var v := {}
	var start: int = L.balance(save, v)
	L.place(v, 3, "da", start)
	if L.balance(save, v) != start - L.price("da"):
		return ["price not taken"]
	if not L.remove(v, 3) or L.remove(v, 3) or L.balance(save, v) != start:
		return ["no full refund"]
	return [] if L.balance({}, {0: "dinh", 1: "dinh"}) == 0 else ["balance below zero"]


func t_parse() -> Array:
	var v: Dictionary = L.parse(["tre@2", "dinh@0", "tre@2", "da@99", "nope@1", "tre@x", 7, "tre"])
	if v != {2: "tre", 0: "dinh"}:
		return ["junk kept: %s" % str(v)]
	if L.parse(L.serialize(v)) != v or L.parse(null) != {}:
		return ["round trip failed"]
	var tr: GDScript = load("res://src/core/transfer.gd")
	for it: Array in L.ITEMS:
		if not tr._is_id("%s@23" % it[0]):
			return ["entry cannot travel in a transfer code"]
	return []


func t_step() -> Array:
	if L.step(0, Vector2i.LEFT) != -1 or L.step(5, Vector2i.RIGHT) != -1 or L.step(0, Vector2i.DOWN) != L.COLS:
		return ["step wrong"]
	return []


func t_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/village.json"))
	var src := FileAccess.get_file_as_string("res://src/ui/village.gd")
	var re := RegEx.create_from_string("\"(vl_[a-z_]+)\"")
	for m in re.search_all(src):
		var k := m.get_string(1)
		if not k.ends_with("_") and not d.has(k):
			e.append("missing ui key " + k)
	for it: Array in L.ITEMS:
		for k: String in ["vl_n_" + it[0], "vl_f_" + it[0]]:
			if not d.has(k):
				e.append("missing ui key " + k)
	for k: String in d:
		if not k.begins_with("vl_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad entry " + k)
	return e
