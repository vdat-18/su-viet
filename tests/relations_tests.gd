extends SceneTree
## Headless tests for "Mang luoi nhan vat" (src/core/relations.gd, src/data/relations.json, src/ui/relations.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/relations_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var RL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	RL = load("res://src/core/relations.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_rl_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_valid, test_names_match_people, test_ui_keys, test_known_links, test_layout,
		test_path, test_rel_session, test_path_session, test_mastered_last, test_screen_graph,
		test_screen_rel, test_screen_path,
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


func test_counts() -> Array:
	var e: Array = []
	if RL.people().size() < 60:
		e.append("only %d people" % RL.people().size())
	if RL.links().size() < 60:
		e.append("only %d links" % RL.links().size())
	for ty in RL.QUIZ_TYPES:
		var n := 0
		for l in RL.links():
			if l["type"] == ty:
				n += 1
		if n < 2:
			e.append("type %s used only %d times" % [ty, n])
	return e


func test_valid() -> Array:
	var e: Array = RL.validate()
	for p in RL.people():
		if RL.degree(str(p["id"])) == 0:
			e.append("person without link: %s" % p["id"])
	return e


func test_names_match_people() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/people.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	var by_id := {}
	for p in d["people"]:
		by_id[str(p["id"])] = p
	for p in RL.people():
		if p.has("pid"):
			if not by_id.has(str(p["pid"])):
				e.append("unknown pid %s" % p["pid"])
			elif str(by_id[str(p["pid"])]["name"]["vi"]) != str(p["name"]["vi"]):
				e.append("name differs from people.json: %s" % p["pid"])
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/ui/relations.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	for k in d:
		if not str(k).begins_with("rl_"):
			e.append("key without rl_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/relations.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(rl_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for t in RL.TYPES:
		if not d.has("rl_type_" + t):
			e.append("missing type string %s" % t)
	return e


func test_known_links() -> Array:
	var e: Array = []
	var want := [
		["duong_dinh_nghe", "ngo_quyen", "kin"], ["dinh_bo_linh", "dinh_lien", "parent"],
		["tran_lieu", "tran_hung_dao", "parent"], ["le_loi", "nguyen_trai", "ally"],
		["quang_trung", "nguyen_nhac", "sibling"], ["ho_chi_minh", "vo_nguyen_giap", "mentor"],
		["ly_cong_uan", "ly_thai_tong", "parent"], ["duong_van_nga", "le_hoan", "spouse"],
	]
	for w in want:
		var l: Dictionary = RL.link_between(w[0], w[1])
		if l.is_empty() or str(l["type"]) != w[2]:
			e.append("expected %s-%s = %s" % w)
	if str(RL.link_between("tran_thu_do", "tran_thai_tong").get("label", "")) != "disputed":
		e.append("Thu Do - Thai Tong kinship must be marked disputed")
	return e


func test_layout() -> Array:
	var e: Array = []
	var ids: Array = RL.ids_of_era("")
	var a: Dictionary = RL.layout(ids, RL.edges_within(ids))
	var b: Dictionary = RL.layout(ids, RL.edges_within(ids))
	if a.size() != ids.size():
		e.append("layout lost people")
	for id in ids:
		var p: Vector2 = a[id]
		if p != b[id]:
			e.append("layout not deterministic")
			break
		if p.x < 0.039 or p.x > 0.961 or p.y < 0.039 or p.y > 0.961 or is_nan(p.x) or is_nan(p.y):
			e.append("position out of range for %s: %s" % [id, p])
			break
	var small: Dictionary = RL.layout(["x"], [])
	if small["x"] != Vector2(0.5, 0.5):
		e.append("single node not centred")
	if not RL.layout([], []).is_empty():
		e.append("empty layout")
	return e


func test_path() -> Array:
	var e: Array = []
	var p: Array = RL.shortest_path("ngo_quyen", "ngo_xuong_van")
	if p != ["ngo_quyen", "ngo_xuong_van"]:
		e.append("direct path wrong: %s" % [p])
	p = RL.shortest_path("khuc_hao", "ngo_quyen")
	if p.size() != 3 or p[1] != "duong_dinh_nghe":
		e.append("Khuc Hao - Ngo Quyen should pass Duong Dinh Nghe: %s" % [p])
	if RL.shortest_path("ngo_quyen", "ngo_quyen") != ["ngo_quyen"]:
		e.append("self path")
	if RL.shortest_path("ngo_quyen", "nobody") != []:
		e.append("unknown person gives a path")
	return e


func test_rel_session() -> Array:
	var e: Array = []
	var a: Array = RL.rel_session(5, 8)
	var b: Array = RL.rel_session(5, 8)
	if a.size() != 8:
		e.append("size %d" % a.size())
	for i in a.size():
		if a[i]["key"] != b[i]["key"]:
			e.append("same seed differs")
		var oks := 0
		var types := {}
		for o in a[i]["options"]:
			types[o["type"]] = true
			if o["ok"]:
				oks += 1
				if o["type"] != a[i]["link"]["type"]:
					e.append("right option has wrong type")
		if a[i]["options"].size() != 4 or oks != 1 or types.size() != 4:
			e.append("need 4 distinct options with 1 right")
		if a[i]["link"]["label"] != "true":
			e.append("disputed link used in the quiz")
		var rt: String = a[i]["link"]["type"]
		if (rt == "ally" and types.has("mentor")) or (rt == "mentor" and types.has("ally")):
			e.append("confusable options")
	return e


func test_path_session() -> Array:
	var e: Array = []
	if RL.bridge_pairs().size() < 30:
		e.append("only %d bridge pairs" % RL.bridge_pairs().size())
	for s in 10:
		for q in RL.path_session(s, 6):
			var a: String = q["a"]
			var b: String = q["b"]
			if not RL.link_between(a, b).is_empty():
				e.append("A and B are linked directly")
			var c: Array = RL.common_neighbours(a, b)
			if c.size() != 1 or c[0] != q["mid"]:
				e.append("middle person not unique")
			var oks := 0
			for o in q["options"]:
				if o == q["mid"]:
					oks += 1
				elif not RL.link_between(str(o), a).is_empty() or not RL.link_between(str(o), b).is_empty():
					e.append("distractor linked to A or B")
			if q["options"].size() != 4 or oks != 1:
				e.append("need 4 options, 1 right")
			if RL.shortest_path(a, b).size() != 3:
				e.append("shortest path is not length 2")
	return e


func test_mastered_last() -> Array:
	var e: Array = []
	var done := {}
	var pool: Array = RL.rel_session(1, 100)
	for i in 10:
		done[str(pool[i]["key"])] = true
	for s in 8:
		for q in RL.rel_session(s, 6, done):
			if done.has(str(q["key"])):
				e.append("mastered question shown while fresh ones remain")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/relations.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_graph() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	n.focus_on("ngo_quyen")
	if n.focus_id != "ngo_quyen":
		e.append("focus not set")
	var seen: Variant = _save.get_v("rl_seen", {})
	if not (seen is Dictionary) or not (seen as Dictionary).has("ngo_quyen"):
		e.append("rl_seen not saved")
	n.set_era("ly")
	if n.shown_ids.size() == 0 or n.shown_ids.has("ngo_quyen"):
		e.append("era filter wrong")
	n.cycle(1)
	if n.focus_id == "":
		e.append("cycle did not focus")
	var first: String = n.focus_id
	n.cycle(-1)
	n.cycle(1)
	if n.focus_id != first:
		e.append("cycle not symmetric")
	n.set_era("")
	n.focus_on("le_hoan")
	if n.focus_id != "le_hoan":
		e.append("focus on le_hoan failed")
	n.set_era("hd")
	n.focus_on("ngo_quyen")  # outside the filter: jumps to all eras
	if n.focus_id != "ngo_quyen":
		e.append("focus outside the era filter failed")
	await process_frame
	n.queue_free()
	await process_frame
	return e


func test_screen_rel() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "rel", "seed": 4, "n": 3})
	var runs0 := int(_save.get_v("rl_runs", 0))
	for i in 3:
		var r: Dictionary = n.rounds[i]
		var wrong := 0
		var good := 0
		for k in r["options"].size():
			if r["options"][k]["ok"]:
				good = k
			else:
				wrong = k
		if i == 0:
			if n.choose(wrong):
				e.append("wrong option accepted")
			if n.choose(good):
				e.append("second answer accepted")
		else:
			if not n.choose(good):
				e.append("right option rejected")
		await process_frame
		await process_frame
		n.advance()
		await process_frame
	if not n.finished:
		e.append("session did not finish")
	if int(_save.get_v("rl_runs", 0)) != runs0 + 1:
		e.append("rl_runs not counted")
	var d: Variant = _save.get_v("rl_done", {})
	if not (d is Dictionary) or (d as Dictionary).size() != 2:
		e.append("rl_done should hold only the 2 clean answers")
	n.queue_free()
	await process_frame
	return e


func test_screen_path() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "path", "seed": 9, "n": 2})
	for i in 2:
		var r: Dictionary = n.rounds[i]
		var good := 0
		for k in r["options"].size():
			if r["options"][k] == r["mid"]:
				good = k
		if not n.choose(good):
			e.append("right person rejected")
		await process_frame
		await process_frame
		n.advance()
		await process_frame
	if not n.finished:
		e.append("session did not finish")
	n.queue_free()
	await process_frame
	return e
