extends SceneTree
## Headless tests for the hub's shelves, tones, "tried" progress and today's pick (src/core/explore_logic.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hub_progress_tests.gd --quit-after 3000

const JUNK := [null, 5, "codex", {"a": 1}, [1, null, "", ["x"], {"b": 2}]]

var EL: GDScript
var _main: Array
var _more: Array
var _catalog: Array
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	EL = load("res://src/core/explore_logic.gd")
	var c: Dictionary = (load("res://src/ui/explore.gd") as GDScript).get_script_constant_map()
	_main = c["MAIN"]
	_more = c["MORE"]
	_catalog = (load("res://src/core/picker_logic.gd") as GDScript).call("catalog")
	var tests: Array[Callable] = [t_tried, t_progress, t_teaser, t_tones, t_featured_day, t_featured_tried, t_featured_edge, t_strings]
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


func _ok(e: Array, cond: bool, msg: String) -> void:
	if not cond:
		e.append(msg)


## Every favourite and shelf entry of the real hub.
func _entries() -> Array:
	var out: Array = _main.duplicate()
	for sec in _more:
		if sec[0] != "hub_adults":
			out.append_array(sec[1])
	for id in EL.group_ids():
		out.append_array(EL.group_entries(id, false))
	return out


func t_tried() -> Array:
	var e: Array = []
	var a: Array = EL.mark_tried([], "codex")
	_ok(e, a == ["codex"], "first mark")
	_ok(e, EL.mark_tried(a, "codex") == a, "marking twice must change nothing")
	_ok(e, EL.mark_tried(a, "album") == ["codex", "album"], "second route goes last")
	_ok(e, a == ["codex"], "the saved list must not be edited in place")
	_ok(e, EL.mark_tried(["x", 3, "x", null, ""], "y") == ["x", "y"], "junk and duplicates must go")
	_ok(e, EL.mark_tried(["x"], "") == ["x"], "empty route is not recorded")
	for j in JUNK:
		_ok(e, EL.mark_tried(j, "codex") == ["codex"], "junk save: %s" % [j])
		_ok(e, not EL.is_tried(j, "codex"), "junk counts as tried: %s" % [j])
	_ok(e, EL.is_tried(a, "codex") and not EL.is_tried(a, "album"), "is_tried")
	return e


func t_progress() -> Array:
	var e: Array = []
	var list := [["k1", "a"], ["k2", "b"], ["k3", "a"], ["k4", "c", "desc"]]
	_ok(e, EL.progress(list, ["a", "zzz"]) == Vector2i(1, 3), "unique routes, unknown ones ignored")
	_ok(e, EL.progress(list, ["a", "b", "c"]) == Vector2i(3, 3), "full")
	_ok(e, EL.progress([], ["a"]) == Vector2i.ZERO, "no entries")
	for j in JUNK:
		_ok(e, EL.progress(list, j) == Vector2i(0, 3), "junk save: %s" % [j])
	return e


func t_teaser() -> Array:
	var e: Array = []
	var list := [["k1", "a"], ["k2", "b"], ["k3", "c"], ["k4", "d"]]
	_ok(e, EL.teaser(list) == ["k1", "k2", "k3"], "three label keys")
	_ok(e, EL.teaser(list, 9).size() == 4, "short list")
	_ok(e, EL.teaser([]) == [], "empty list")
	return e


func t_tones() -> Array:
	var e: Array = []
	var known := ["jade", "red", "indigo"]
	_ok(e, EL.shelf_ids().size() == 8 and EL.shelf_ids()[0] == "hub_learn", "8 shelves, Learn first")
	for id in EL.shelf_ids():
		_ok(e, known.has(EL.get("TONES").get(id)), "shelf without tone: " + id)
	for it in _main:
		_ok(e, known.has(EL.get("MAIN_TONES").get(it[1])), "favourite without tone: " + it[1])
	_ok(e, EL.get("MAIN_TONES").size() == _main.size(), "MAIN_TONES has routes that are not favourites")
	for tone in known:
		_ok(e, EL.get("MAIN_TONES").values().count(tone) == 4, "4 favourites per column: " + tone)
	var map: Dictionary = EL.tone_map(_main, _more)
	for it in _entries():
		_ok(e, known.has(map.get(it[1])), "entry without tone: " + it[1])
	_ok(e, map.get("tutor") == "jade" and map.get("jigsaw") == "red" and map.get("river") == "indigo", "shelf tones")
	_ok(e, not map.has("privacy_page"), "the adults row has no tone")
	return e


func t_featured_day() -> Array:
	var e: Array = []
	var list := _entries()
	var first: Dictionary = EL.featured(list, _catalog, 20000, [])
	_ok(e, first == EL.featured(list, _catalog, 20000, []), "same day, same pick")
	_ok(e, first.keys() == ["label_key", "route", "minutes", "type"], "shape: %s" % [first])
	_ok(e, first.get("minutes") is int and first["minutes"] > 0, "minutes")
	_ok(e, ["learn", "story", "game"].has(first.get("type")), "type")
	# any size of list, 31 and 62 included, gives another pick every day of a week
	for n in range(7, 70):
		var small: Array = []
		var cat: Array = []
		for i in n:
			small.append(["k%d" % i, "r%d" % i])
			cat.append({"route": "r%d" % i, "minutes": 5.0, "type": "game"})
		var seen := {}
		for d in 7:
			seen[EL.featured(small, cat, 20000 + d, [])["route"]] = true
		_ok(e, seen.size() == 7, "%d entries: only %d picks in 7 days" % [n, seen.size()])
	return e


func t_featured_tried() -> Array:
	var e: Array = []
	var list := _entries()
	var tried: Array = []
	var pick: Dictionary = EL.featured(list, _catalog, 20000, tried)
	for it in list:
		if it[1] != pick["route"]:
			_ok(e, EL.featured(list, _catalog, 20000, [it[1]]) == pick, "trying %s changed today's pick" % it[1])
	var own: Dictionary = pick
	var steps := 0
	while not tried.has(pick["route"]) and steps < 300:
		tried = EL.mark_tried(tried, pick["route"])
		pick = EL.featured(list, _catalog, 20000, tried)
		steps += 1
	var in_catalog := {}
	for c in _catalog:
		for it in list:
			if it[1] == c["route"]:
				in_catalog[it[1]] = true
	_ok(e, steps == in_catalog.size(), "a tried entry came back early: %d of %d" % [steps, in_catalog.size()])
	_ok(e, pick == own, "all tried: back to the day's own pick")
	return e


func t_featured_edge() -> Array:
	var e: Array = []
	_ok(e, EL.featured([], _catalog, 1, []) == {}, "no entries")
	_ok(e, EL.featured([["k", "a"]], [], 1, []) == {}, "no catalog")
	_ok(e, EL.featured([["k", "nowhere"]], _catalog, 1, []) == {}, "no match")
	_ok(e, EL.featured([["k", "a"]], [null, 3, {}, {"route": 4}], 1, []) == {}, "junk catalog")
	_ok(e, EL.featured(_entries(), _catalog, -5, []).has("route"), "negative day")
	for j in JUNK:
		_ok(e, EL.featured(_entries(), _catalog, 9, j) == EL.featured(_entries(), _catalog, 9, []), "junk save: %s" % [j])
	return e


func t_strings() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/hub.json"))
	for k in ["hub_shelves", "hub_tried", "hub_f_all", "hub_seal_new", "hub_seal_tried", "hub_more", "hub_less"]:
		for l in ["vi", "en"]:
			_ok(e, str(d.get(k, {}).get(l, "")) != "", "missing %s %s" % [k, l])
	for l in ["vi", "en"]:
		_ok(e, str(d["hub_tried"][l]).count("%d") == 2, "hub_tried needs two numbers: " + l)
	return e
