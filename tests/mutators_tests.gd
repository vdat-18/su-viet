extends SceneTree
## Headless tests for the mutator challenge (src/core/mutator_logic.gd, src/game/mutators.gd, src/ui/mutators.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/mutators_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var ML: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	ML = load("res://src/core/mutator_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_mu_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_ids, test_clean, test_multiplier, test_numbers, test_score_stars, test_record_isolated, test_ui_keys, test_screen, test_module]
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
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func test_ids() -> Array:
	var e: Array = []
	var ids: Array = ML.ids()
	if ids.size() < 6 or ids.size() > 8:
		e.append("need 6-8 mutators, got %d" % ids.size())
	for id in ids:
		if float(ML.def(id)["bonus"]) <= 0.0:
			e.append("%s has no bonus" % id)
	return e


func test_clean() -> Array:
	var e: Array = []
	if ML.clean(["fast", "fast", "nope"]) != ["fast"]:
		e.append("dedupe / unknown filter")
	if ML.clean(ML.ids()).size() != 3:
		e.append("max 3")
	if ML.parse("fog, fast,zzz").size() != 2:
		e.append("parse")
	return e


func test_multiplier() -> Array:
	var e: Array = []
	if not is_equal_approx(ML.multiplier([]), 1.0):
		e.append("empty multiplier")
	if not is_equal_approx(ML.multiplier(["fog", "fast"]), 1.5):
		e.append("fog+fast = %s" % ML.multiplier(["fog", "fast"]))
	if ML.multiplier(["fog", "fast", "brittle", "horde"]) != ML.multiplier(["fog", "fast", "brittle"]):
		e.append("4th pick must be ignored")
	return e


func test_numbers() -> Array:
	var e: Array = []
	if ML.ally_keep(6, ["fewallies"]) != 3 or ML.ally_keep(1, ["fewallies"]) != 1 or ML.ally_keep(0, ["fewallies"]) != 0 or ML.ally_keep(6, []) != 6:
		e.append("ally_keep")
	if ML.horde_extra(10, ["horde"]) != 5 or ML.horde_extra(10, []) != 0:
		e.append("horde_extra")
	if ML.speed_mul(["fast"]) <= 1.0 or ML.speed_mul([]) != 1.0:
		e.append("speed_mul")
	if ML.hurt_mul(["brittle"]) <= 1.0 or ML.hp_mul(["onelife"]) >= 1.0:
		e.append("hurt / hp")
	if ML.time_limit(4) <= ML.time_limit(2):
		e.append("time limit grows with waves")
	return e


func test_score_stars() -> Array:
	var e: Array = []
	if ML.score(100, 10, true, ["fog", "fast"]) != int(round((100.0 + 30.0 + 100.0) * 1.5)):
		e.append("win score")
	if ML.score(100, 10, false, []) >= ML.score(100, 10, true, []):
		e.append("loss must score less")
	if ML.stars(false, 1.0, ["fog"]) != 0:
		e.append("loss = 0 stars")
	if ML.stars(true, 0.2, ["fog"]) != 1 or ML.stars(true, 0.9, ["fog"]) != 2 or ML.stars(true, 0.9, ["fog", "fast", "horde"]) != 3:
		e.append("stars")
	return e


func test_record_isolated() -> Array:
	var e: Array = []
	var done0: Dictionary = (_save.d["done"] as Dictionary).duplicate()
	var stars0: Dictionary = (_save.d["stars"] as Dictionary).duplicate()
	var merit0 := int(_save.d["merit"])
	var r1: Dictionary = ML.record("ep01_hongbang", true, 50, 5, 0.9, ["fog", "fast"])
	if not r1["new_best"] or ML.best("ep01_hongbang") != int(r1["score"]):
		e.append("best not saved")
	var r2: Dictionary = ML.record("ep01_hongbang", false, 1, 0, 0.0, ["fog"])
	if r2["new_best"] or ML.best("ep01_hongbang") != int(r1["score"]):
		e.append("lower score replaced the best")
	if ML.best_stars("ep01_hongbang") != int(r1["stars"]) or ML.total_stars() != int(r1["stars"]):
		e.append("stars")
	if int(_save.get_v("mu_runs", 0)) != 2 or int(_save.get_v("mu_wins", 0)) != 1:
		e.append("run counters")
	if _save.d["done"] != done0 or _save.d["stars"] != stars0 or int(_save.d["merit"]) != merit0:
		e.append("campaign progress changed")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/mutators.json"))
	for k in d:
		if not str(k).begins_with("mu_"):
			e.append("key without mu_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	for id in ML.ids():
		if not d.has("mu_n_" + id) or not d.has("mu_d_" + id):
			e.append("missing name / description for %s" % id)
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(mu_[a-z_]+)\"")
	for f in ["res://src/ui/mutators.gd", "res://src/game/mutators.gd"]:
		for m in rx.search_all(FileAccess.get_file_as_string(f)):
			var key: String = m.get_string(1)
			if not key.ends_with("_") and not d.has(key):
				e.append("%s uses missing key %s" % [f, key])
	return e


func test_screen() -> Array:
	var e: Array = []
	var scr: GDScript = load("res://src/ui/mutators.gd")
	var n: Control = scr.new()
	var first := str(root.get_node("Data").episodes[0]["id"])
	n.set("args", {"episode": first})
	root.add_child(n)
	await process_frame
	if n.open_eps.is_empty() or n.episode_id() != first:
		e.append("episode not preselected")
	if n.start():
		e.append("start accepted with no mutator")
	for id in ["fog", "fast", "brittle"]:
		if not n.toggle(id):
			e.append("toggle %s refused" % id)
	if n.toggle("horde"):
		e.append("4th mutator accepted")
	if n.picked.size() != 3:
		e.append("picked %d" % n.picked.size())
	var a: Dictionary = n.build_args()
	if str(a["episode"]) != first or (a["mutators"] as Array).size() != 3:
		e.append("build_args")
	n.toggle("fog")
	if n.picked.has("fog"):
		e.append("untoggle")
	n.step(1)
	n.queue_free()
	await process_frame
	return e


func test_module() -> Array:
	var e: Array = []
	var scr: GDScript = load("res://src/game/mutators.gd")
	if scr == null or not scr.can_instantiate():
		return ["module does not load"]
	var m = scr.new()
	if not m.has_method("on_end") or not m.has_method("setup") or not m.has_method("update"):
		e.append("hooks missing")
	m.free()
	return e
