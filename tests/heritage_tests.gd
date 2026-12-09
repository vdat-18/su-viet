extends SceneTree
## Headless unit tests for the heritage sites map (src/core/heritage.gd, src/data/heritage.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/heritage_tests.gd --quit-after 3000
## Exit code is non-zero when anything fails. Only touches the in-memory Save (restored afterwards).

var HG: GDScript = null
var MG: GDScript = null
var _pass := 0
var _fail := 0
var _data: Node
var D: Dictionary = {}


func _initialize() -> void:
	await process_frame
	HG = load("res://src/core/heritage.gd")
	MG = load("res://src/core/mapquiz_gen.gd")
	_data = root.get_node("Data")
	D = HG.load_data()
	var tests: Array[Callable] = [
		test_data_valid, test_count_and_labels, test_bach_dang_claims, test_visited_logic,
		test_filters, test_quiz_rounds, test_grade, test_record_quiz, test_no_bilingual_gaps, test_ui_strings, test_ui_loads,
	]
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


func _chk(errs: Array, cond: bool, what: String) -> void:
	if not cond:
		errs.append(what)


func _ep_ids() -> Array:
	var ids: Array = []
	for e: Dictionary in _data.episodes:
		ids.append(e["id"])
	return ids


func test_data_valid() -> Array:
	return HG.validate(D, _ep_ids())


func test_count_and_labels() -> Array:
	var e: Array = []
	var n: int = HG.sites(D).size()
	_chk(e, n >= 38 and n <= 45, "about 40 sites, got %d" % n)
	var seen := {}
	for s: Dictionary in HG.sites(D):
		seen[s["label"]] = true
	for l in HG.LABELS:
		_chk(e, seen.has(l), "label %s is used" % l)
	return e


## The excavated stake fields belong to 1288, not 938: the Bach Dang card must say so.
func test_bach_dang_claims() -> Array:
	var e: Array = []
	var s: Dictionary = HG.find(D, "bach_dang")
	_chk(e, not s.is_empty(), "bach_dang exists")
	if s.is_empty():
		return e
	for lang in ["vi", "en"]:
		var t: String = s["what"][lang]
		_chk(e, t.contains("1288") and t.contains("938"), "mentions both years (%s)" % lang)
	_chk(e, str(s["what"]["en"]).contains("belong to the 1288 battle"), "stake fields assigned to 1288")
	return e


func test_visited_logic() -> Array:
	var e: Array = []
	var s: Dictionary = HG.find(D, "co_loa")
	_chk(e, not HG.visited(s, {}), "locked at the start")
	_chk(e, HG.visited(s, {"ep02_aduongvuong": true}), "unlocked by its episode")
	_chk(e, not HG.visited(s, {"ep01_hongbang": true}), "other episode does not unlock")
	_chk(e, HG.visited(s, {}, true), "unlock-all opens everything")
	var bd: Dictionary = HG.find(D, "bach_dang")
	_chk(e, HG.visited(bd, {"ep17_bachdang1288": true}), "any listed episode unlocks")
	_chk(e, HG.visited_count(D, {}) == 0, "none at the start")
	_chk(e, HG.visited_count(D, {}, true) == HG.sites(D).size(), "all with unlock-all")
	_chk(e, HG.unlock_episode(s) == "ep02_aduongvuong", "unlock episode")
	return e


func test_filters() -> Array:
	var e: Array = []
	var all: Array = HG.filtered(D, "", false, {})
	_chk(e, all.size() == HG.sites(D).size(), "no filter = all")
	var total := 0
	for era: Dictionary in HG.eras(D):
		var l: Array = HG.filtered(D, era["id"], false, {})
		_chk(e, l.size() > 0, "era %s has sites" % era["id"])
		total += l.size()
	_chk(e, total == all.size(), "eras partition the sites")
	_chk(e, HG.filtered(D, "", true, {}).is_empty(), "only-visited is empty at the start")
	var v: Array = HG.filtered(D, "", true, {"ep02_aduongvuong": true})
	_chk(e, v.size() == 1 and v[0]["id"] == "co_loa", "only-visited keeps the unlocked one")
	return e


func test_quiz_rounds() -> Array:
	var e: Array = []
	var a: Array = HG.quiz_rounds(D, 7)
	var b: Array = HG.quiz_rounds(D, 7)
	_chk(e, a.size() == 6, "6 questions")
	var ids := {}
	for i in a.size():
		ids[a[i]["id"]] = true
		_chk(e, a[i]["id"] == b[i]["id"], "same seed, same order")
	_chk(e, ids.size() == 6, "all different")
	var c: Array = HG.quiz_rounds(D, 8)
	var same := true
	for i in a.size():
		same = same and a[i]["id"] == c[i]["id"]
	_chk(e, not same, "another seed changes the order")
	return e


func test_grade() -> Array:
	var e: Array = []
	var size := Vector2(430, 430)
	var s: Dictionary = HG.find(D, "thang_long")
	var exact: Vector2 = MG.project(s["lat"], s["lon"], size)
	var g: Dictionary = HG.grade(s, exact, size)
	_chk(e, g["stars"] == 3 and g["points"] == 100 and g["km"] < 1.0, "exact pin = 3 stars")
	var far: Vector2 = MG.project(10.77, 106.7, size)
	_chk(e, HG.grade(s, far, size)["stars"] == 0, "Saigon is far from Thang Long")
	_chk(e, HG.uncertain(HG.find(D, "hat_mon")) and not HG.uncertain(s), "disputed sites get the wide tolerance")
	return e


func test_record_quiz() -> Array:
	var e: Array = []
	var save: Node = root.get_node("Save")
	var saved: Dictionary = {}
	for k in ["hr_best", "hr_runs", "hr_seen"]:
		if save.d.has(k):
			saved[k] = save.d[k]
	save.d.erase("hr_best")
	save.d.erase("hr_runs")
	save.d.erase("hr_seen")
	_chk(e, HG.record_quiz(300), "first score is a new best")
	_chk(e, not HG.record_quiz(200), "lower score is not")
	_chk(e, HG.best() == 300, "best kept")
	_chk(e, int(save.get_v("hr_runs", 0)) == 2, "runs counted")
	HG.mark_seen("co_loa")
	HG.mark_seen("co_loa")
	_chk(e, (save.get_v("hr_seen", []) as Array).count("co_loa") == 1, "seen once")
	for k in ["hr_best", "hr_runs", "hr_seen"]:
		save.d.erase(k)
		if saved.has(k):
			save.d[k] = saved[k]
	return e


func test_no_bilingual_gaps() -> Array:
	var e: Array = []
	for s: Dictionary in HG.sites(D):
		for k in ["name", "where", "era_text", "what", "fun", "clue"]:
			_chk(e, str(s[k]["en"]).length() >= 2 and str(s[k]["vi"]).length() >= 2, "%s.%s" % [s["id"], k])
		_chk(e, str(s["what"]["vi"]).length() < 600, "%s: what is short enough for a card" % s["id"])
	return e


func test_ui_strings() -> Array:
	var e: Array = []
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/heritage.json"))
	_chk(e, j is Dictionary, "strings parse")
	if not (j is Dictionary):
		return e
	for k in j:
		_chk(e, str(k).begins_with("hr_"), "key prefix %s" % k)
		_chk(e, j[k].has("vi") and j[k].has("en"), "%s has vi and en" % k)
	for l in HG.LABELS:
		_chk(e, j.has("hr_label_" + l), "label string %s" % l)
	for v in ["all", "north", "delta", "central", "south"]:
		_chk(e, j.has("hr_view_" + v), "view string %s" % v)
	return e


func test_ui_loads() -> Array:
	var e: Array = []
	var scr: Variant = load("res://src/ui/heritage.gd")
	_chk(e, scr is GDScript and (scr as GDScript).can_instantiate(), "heritage.gd parses")
	return e
