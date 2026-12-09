extends SceneTree
## Headless tests for "Tim diem sai thoi dai" (src/core/anachron.gd, src/data/anachron.json, src/ui/anachron.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/anachron_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var AN: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	AN = load("res://src/core/anachron.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_an_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_scenes_valid, test_ui_keys, test_era_coverage, test_no_emoji,
		test_session_deterministic, test_item_order, test_grade, test_streak_order,
		test_screen_random, test_screen_streak, test_screen_era,
	]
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


func _era_ids() -> Array:
	var ids: Array = []
	for e in AN.eras():
		ids.append(str(e["id"]))
	return ids


func test_counts() -> Array:
	var e: Array = []
	if AN.scenes().size() < 14:
		e.append("only %d scenes" % AN.scenes().size())
	return e


func test_scenes_valid() -> Array:
	var e: Array = []
	var seen := {}
	var ids := _era_ids()
	for s in AN.scenes():
		e.append_array(AN.validate_scene(s, ids))
		if seen.has(str(s["id"])):
			e.append("duplicate scene id %s" % s["id"])
		seen[str(s["id"])] = true
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/anachron.json"))
	for k in d:
		if not str(k).begins_with("an_"):
			e.append("key without an_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/anachron.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(an_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not d.has(key):
			e.append("screen uses missing key %s" % key)
	return e


func test_era_coverage() -> Array:
	var e: Array = []
	var used := {}
	for s in AN.scenes():
		used[str(s["era"])] = true
	for id in _era_ids():
		if not used.has(id):
			e.append("era %s has no scene" % id)
	for need in ["dongson", "doimoi"]:
		if not used.has(need):
			e.append("missing %s" % need)
	return e


func test_no_emoji() -> Array:
	var e: Array = []
	var txt := FileAccess.get_file_as_string("res://src/data/anachron.json") + FileAccess.get_file_as_string("res://src/data/ui/anachron.json")
	for i in txt.length():
		if txt.unicode_at(i) >= 0x2190 and txt.unicode_at(i) < 0x1F000 or txt.unicode_at(i) >= 0x1F000:
			e.append("exotic symbol U+%X at %d" % [txt.unicode_at(i), i])
			break
	return e


func test_session_deterministic() -> Array:
	var e: Array = []
	var a: Array = AN.session(5, 6, {})
	var b: Array = AN.session(5, 6, {})
	if a != b:
		e.append("same seed, different session")
	if a.size() != 6:
		e.append("session size %d" % a.size())
	var done := {}
	for s in AN.scenes():
		done[str(s["id"])] = true
	done.erase("tran")
	if AN.session(3, 3, done)[0] != "tran":
		e.append("unsolved scene not first")
	return e


func test_item_order() -> Array:
	var e: Array = []
	var s: Dictionary = AN.scenes()[0]
	var o: Array = AN.item_order(s, 9)
	var sorted := o.duplicate()
	sorted.sort()
	if sorted != range((s["items"] as Array).size()):
		e.append("order is not a permutation")
	if o != AN.item_order(s, 9):
		e.append("order not deterministic")
	return e


func test_grade() -> Array:
	var e: Array = []
	var s: Dictionary = AN.scenes()[0]
	var bads: Array = []
	var goods: Array = []
	for i in (s["items"] as Array).size():
		(bads if s["items"][i]["bad"] else goods).append(i)
	var r: Dictionary = AN.grade(s, bads)
	if not r["perfect"] or r["hits"] != bads.size() or r["points"] != bads.size() * 10:
		e.append("perfect guess graded wrong: %s" % str(r))
	r = AN.grade(s, bads + [goods[0]])
	if r["perfect"] or r["wrong"] != 1:
		e.append("wrong tap not counted")
	r = AN.grade(s, [bads[0]])
	if r["perfect"] or r["missed"] != bads.size() - 1:
		e.append("missed not counted")
	r = AN.grade(s, [goods[0], goods[1]])
	if r["points"] != 0:
		e.append("points must not go below 0")
	return e


func test_streak_order() -> Array:
	var e: Array = []
	var o: Array = AN.streak_order(4, 40)
	if o.size() != 40:
		e.append("streak order size %d" % o.size())
	for i in range(1, o.size()):
		if o[i] == o[i - 1]:
			e.append("same scene twice in a row at %d" % i)
			break
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/anachron.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


## Display positions of the anachronisms / the items that fit in the current scene.
func _positions(n: Control, want_bad: bool) -> Array:
	var out: Array = []
	for pos in n.order.size():
		if bool(n.scene["items"][n.order[pos]]["bad"]) == want_bad:
			out.append(pos)
	return out


func test_screen_random() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "random", "seed": 11, "n": 3})
	var runs0 := int(_save.get_v("an_runs", 0))
	if n.submit() != {}:
		e.append("empty submit accepted")
	for i in 3:
		for p in _positions(n, true):
			n.toggle(p)
		if i == 1:
			# one wrong tap too: not perfect
			var g := _positions(n, false)
			n.toggle(g[0])
		var r: Dictionary = n.submit()
		if r.is_empty():
			e.append("submit returned nothing")
		elif bool(r["perfect"]) == (i == 1):
			e.append("grade mismatch in scene %d" % i)
		n.toggle(0)  # ignored after checking
		await process_frame
		n.advance()
		await process_frame
	if not n.finished:
		e.append("not finished")
	if int(_save.get_v("an_runs", 0)) != runs0 + 1:
		e.append("an_runs not counted")
	if (_save.get_v("an_done", {}) as Dictionary).size() != 2:
		e.append("an_done should hold 2 perfect scenes")
	if int(_save.get_v("an_best_random", 0)) < 20:
		e.append("best random score not saved")
	n.queue_free()
	return e


func test_screen_streak() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "streak", "seed": 5})
	for i in 2:
		for p in _positions(n, true):
			n.toggle(p)
		n.submit()
		await process_frame
		n.advance()
		await process_frame
	if n.streak != 2 or n.finished:
		e.append("streak should be 2 and running, got %d" % n.streak)
	n.toggle(_positions(n, false)[0])
	n.submit()
	await process_frame
	n.advance()
	await process_frame
	if not n.finished:
		e.append("streak did not stop at the first mistake")
	if int(_save.get_v("an_best_streak", 0)) != 2:
		e.append("best streak not saved")
	n.queue_free()
	return e


func test_screen_era() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "era", "era": "ly"})
	if n.scene_ids != ["ly"]:
		e.append("era scenes wrong: %s" % str(n.scene_ids))
	for p in _positions(n, true):
		n.toggle(p)
	n.submit()
	await process_frame
	n.advance()
	await process_frame
	if not n.finished:
		e.append("era run not finished")
	n.queue_free()
	var h: Control = await _open({})
	h.queue_free()
	return e
