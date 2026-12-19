extends SceneTree
## Headless tests for "Nhap vai: mot ngay xua" (src/core/role_story_logic.gd, src/data/role_story.json, src/ui/role_story.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/role_story_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var RS: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	RS = load("res://src/core/role_story_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_role_story_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_data, test_graph_sound, test_validator_catches, test_every_ending_reachable, test_bots_always_end,
		test_back_one_step, test_gates_and_clamp, test_pack_roundtrip, test_diary, test_facts_vs_data,
		test_ui_keys, test_screen_home, test_screen_play, test_screen_end_and_diary, test_screen_resume,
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


func _passages(i: int) -> int:
	var n := 0
	for k in RS.story(i)["nodes"]:
		if not (RS.story(i)["nodes"][k] as Dictionary).has("route"):
			n += 1
	return n


func test_data() -> Array:
	var e: Array = []
	if RS.count() != 4:
		e.append("need 4 stories, have %d" % RS.count())
	for need_id in ["scholar", "port", "courier", "bronze"]:
		if RS.index_of(need_id) < 0:
			e.append("missing story " + need_id)
	for i in RS.count():
		var st: Dictionary = RS.story(i)
		var id := str(st["id"])
		for k in ["name", "who", "start", "nodes"]:
			if not st.has(k):
				e.append("%s lacks %s" % [id, k])
		var p := _passages(i)
		if p < 15 or p > 25:
			e.append("%s has %d passages (want 15-25)" % [id, p])
		var ne: int = RS.end_ids(i).size()
		if ne < 3 or ne > 4:
			e.append("%s has %d endings (want 3-4)" % [id, ne])
		for nid in st["nodes"]:
			var n: Dictionary = st["nodes"][nid]
			if n.has("choices"):
				var cc: int = (n["choices"] as Array).size()
				if cc < 2 or cc > 3:
					e.append("%s/%s has %d choices (want 2-3)" % [id, nid, cc])
				for c: Dictionary in n["choices"]:
					for sk in c.get("effects", {}):
						if not RS.STATS.has(sk):
							e.append("%s/%s unknown stat %s" % [id, nid, sk])
			if n.has("text"):
				var sentences := 0
				for ch in str(n["text"]["vi"]):
					if ch == "." or ch == "!" or ch == "?":
						sentences += 1
				if sentences < 1 or sentences > 5:
					e.append("%s/%s: %d sentences (want a short 2-4)" % [id, nid, sentences])
				if str(n["text"]["vi"]).length() > 420:
					e.append("%s/%s: passage too long" % [id, nid])
	# the stories mark their characters as invented and the bronze one as imagined
	if not str(RS.story(RS.index_of("bronze"))["who"]["vi"]).contains("tưởng tượng"):
		e.append("bronze story must say it is imagined")
	for i in RS.count():
		var w := str(RS.story(i)["who"]["vi"]) + str(RS.story(i)["who"]["en"])
		if not (w.contains("hư cấu") and w.contains("invented")):
			e.append("story %d must say its character is invented" % i)
	return e


func test_graph_sound() -> Array:
	var e: Array = []
	for i in RS.count():
		for m in RS.validate(i):
			e.append("%s: %s" % [RS.story(i)["id"], m])
		var rep: Dictionary = RS.explore(i)
		print("  %s: %d (passage, stats) states, %d endings" % [RS.story(i)["id"], int(rep["states"]), (rep["ends"] as Dictionary).size()])
	return e


## The validator itself must notice broken graphs (orphan, missing target, loop, dead end, gated-only, bad route).
func test_validator_catches() -> Array:
	var e: Array = []
	var good := {"text": {"vi": "a.", "en": "a."}}
	var ch := func(nx: String) -> Dictionary: return {"text": {"vi": "x", "en": "x"}, "next": nx}
	var end_fact := {"vi": "f", "en": "f"}
	var mk_end := func(id: String) -> Dictionary: return {"text": {"vi": "k.", "en": "k."}, "end": {"id": id, "title": end_fact, "fact": end_fact}}
	var cases := {
		"orphan": {"start": "a", "nodes": {"a": {"text": good["text"], "choices": [ch.call("b"), ch.call("b")]}, "b": mk_end.call("e1"), "z": mk_end.call("e2")}},
		"missing": {"start": "a", "nodes": {"a": {"text": good["text"], "choices": [ch.call("b"), ch.call("nowhere")]}, "b": mk_end.call("e1")}},
		"loop": {"start": "a", "nodes": {"a": {"text": good["text"], "choices": [ch.call("b"), ch.call("c")]}, "b": {"text": good["text"], "choices": [ch.call("a"), ch.call("c")]}, "c": mk_end.call("e1")}},
		"gated": {"start": "a", "nodes": {"a": {"text": good["text"], "choices": [{"text": {"vi": "x", "en": "x"}, "next": "b", "req": {"know": 3}}, {"text": {"vi": "y", "en": "y"}, "next": "b", "req": {"know": 3}}]}, "b": mk_end.call("e1")}},
		"unreachable_end": {"start": "a", "nodes": {"a": {"text": good["text"], "choices": [{"text": {"vi": "x", "en": "x"}, "next": "b"}, {"text": {"vi": "y", "en": "y"}, "next": "b"}]}, "b": {"route": [{"if": {"know": 5}, "next": "e1"}, {"next": "e2"}]}, "e1": mk_end.call("x1"), "e2": mk_end.call("x2")}},
		"route_no_fallback": {"start": "a", "nodes": {"a": {"text": good["text"], "choices": [ch.call("b"), ch.call("b")]}, "b": {"route": [{"if": {"know": 1}, "next": "e1"}]}, "e1": mk_end.call("x1")}},
		"no_english": {"start": "a", "nodes": {"a": {"text": {"vi": "a.", "en": ""}, "choices": [ch.call("b"), ch.call("b")]}, "b": mk_end.call("e1")}},
	}
	var stories: Array = RS.data()["stories"]
	for name in cases:
		var bad: Dictionary = cases[name]
		bad["id"] = "bad_" + name
		bad["name"] = good["text"]
		stories.append(bad)
		var errs: Array = RS.validate(stories.size() - 1)
		stories.pop_back()
		if errs.is_empty():
			e.append("validator accepted a broken story: " + name)
	# and a sound tiny story passes
	var ok := {"id": "ok", "name": good["text"], "start": "a", "nodes": {"a": {"text": good["text"], "choices": [ch.call("b"), ch.call("b")]}, "b": mk_end.call("e1")}}
	stories.append(ok)
	var errs2: Array = RS.validate(stories.size() - 1)
	stories.pop_back()
	if not errs2.is_empty():
		e.append("validator rejected a sound story: %s" % str(errs2))
	if RS.count() != 4:
		e.append("test left a story behind")
	return e


func test_every_ending_reachable() -> Array:
	var e: Array = []
	for i in RS.count():
		var rep: Dictionary = RS.explore(i)
		for eid in RS.end_ids(i):
			if not (rep["ends"] as Dictionary).has(eid):
				e.append("%s: ending %s unreachable" % [RS.story(i)["id"], eid])
		if not (rep["stuck"] as Array).is_empty():
			e.append("%s: stuck at %s" % [RS.story(i)["id"], str(rep["stuck"])])
	return e


func test_bots_always_end() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	for i in RS.count():
		var seen: Dictionary = {}
		var longest := 0
		for sd in 400:
			rng.seed = 1000 + sd
			var run: Dictionary = RS.play_bot(i, rng, 0.15 if sd % 2 == 0 else 0.0)
			if not RS.finished(run):
				e.append("%s seed %d did not finish" % [RS.story(i)["id"], sd])
				break
			seen[str(run["end"])] = true
			longest = maxi(longest, int(run["steps"]))
		print("  %s: random readers found %d/%d endings, longest %d steps" % [RS.story(i)["id"], seen.size(), RS.end_ids(i).size(), longest])
		if seen.size() < 2:
			e.append("%s: random readers see too few endings (%d)" % [RS.story(i)["id"], seen.size()])
		if longest > 25:
			e.append("%s: a path of %d steps is too long" % [RS.story(i)["id"], longest])
	return e


func test_back_one_step() -> Array:
	var e: Array = []
	var run: Dictionary = RS.new_run(0)
	if RS.can_back(run) or RS.back(run):
		e.append("cannot go back at the first passage")
	var n0 := str(run["node"])
	var s0: Dictionary = (run["stats"] as Dictionary).duplicate()
	RS.choose(run, 0)
	if not RS.can_back(run):
		e.append("should be able to go back after a choice")
	var n1 := str(run["node"])
	RS.choose(run, 0)
	RS.back(run)
	if str(run["node"]) != n1:
		e.append("back must undo exactly the last step")
	if RS.can_back(run) or RS.back(run):
		e.append("only one step back is kept")
	if str(run["node"]) == n0 or s0.hash() == 0:
		pass
	# stats are restored too
	var run2: Dictionary = RS.new_run(0)
	var before: Dictionary = (run2["stats"] as Dictionary).duplicate()
	RS.choose(run2, 0)
	RS.back(run2)
	if run2["stats"] != before or str(run2["node"]) != n0:
		e.append("back did not restore stats / passage")
	# back from an ending reopens the story
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var r3: Dictionary = RS.play_bot(1, rng)
	if not RS.finished(r3) or not RS.can_back(r3):
		e.append("finished run should allow back")
	RS.back(r3)
	if RS.finished(r3):
		e.append("back from an ending must reopen the story")
	return e


func test_gates_and_clamp() -> Array:
	var e: Array = []
	var st: Dictionary = RS.start_stats()
	RS.apply_effects(st, {"know": 9, "food": -9})
	if int(st["know"]) != RS.STAT_MAX or int(st["food"]) != 0:
		e.append("stats must clamp 0..%d: %s" % [RS.STAT_MAX, str(st)])
	if not RS.meets({"know": 3}, {"know": 3}) or RS.meets({"know": 2}, {"know": 3}):
		e.append("meets()")
	# a route picks by stats: the scholar gate sends a very learned reader to the pass ending
	var i: int = RS.index_of("scholar")
	var run: Dictionary = RS.new_run(i)
	run["node"] = "a16"
	run["stats"] = {"food": 0, "know": 5, "friend": 0, "brave": 3}
	RS._settle(run)
	if str(run["end"]) != "e1":
		e.append("knowledgeable reader should reach e1, got %s" % str(run["end"]))
	run["node"] = "a16"
	run["end"] = ""
	run["stats"] = {"food": 0, "know": 0, "friend": 0, "brave": 0}
	RS._settle(run)
	if str(run["end"]) != "e3":
		e.append("fallback ending should be e3, got %s" % str(run["end"]))
	return e


func test_pack_roundtrip() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var run: Dictionary = RS.new_run(2)
	RS.choose(run, 0)
	RS.choose(run, 1)
	var d: Dictionary = RS.pack(run)
	var json: Variant = JSON.parse_string(JSON.stringify(d))   # as Save would store it
	var back: Dictionary = RS.unpack(json)
	if back.is_empty() or str(back["node"]) != str(run["node"]) or back["stats"] != run["stats"] or int(back["story"]) != 2:
		e.append("pack/unpack lost the run: %s" % str(back))
	if not RS.can_back(back):
		e.append("the one-step snapshot must survive saving")
	for bad in [null, {}, {"story": "nope", "node": "x"}, {"story": "scholar", "node": "nowhere"}, {"story": "scholar", "node": "a16"}, "text", 5]:
		if not RS.unpack(bad).is_empty():
			e.append("unpack accepted junk: %s" % str(bad))
	# values out of range are clamped
	var wild: Dictionary = RS.unpack({"story": "scholar", "node": "a2", "stats": {"know": 99, "food": -4}})
	if wild.is_empty() or int(wild["stats"]["know"]) != RS.STAT_MAX or int(wild["stats"]["food"]) != 0:
		e.append("unpack must clamp stats")
	return e


func test_diary() -> Array:
	var e: Array = []
	var d: Dictionary = {}
	if RS.found_total(d) != 0 or RS.found_total(null) != 0:
		e.append("empty diary should be 0")
	d = RS.with_found(d, 0, "e1")
	d = RS.with_found(d, 0, "e1")
	d = RS.with_found(d, 0, "e2")
	d = RS.with_found(d, 1, "e4")
	d = RS.with_found(d, 1, "zzz")   # an unknown id is never counted
	if RS.found_in(d, 0) != 2 or RS.found_in(d, 1) != 1 or RS.found_total(d) != 3:
		e.append("diary counts wrong: %s" % str(d))
	var t: int = RS.total_ends()
	if t < 12:
		e.append("total endings %d (want at least 12)" % t)
	return e


## Every ending fact is short and mentions something that the repo data also holds (spot checks).
func test_facts_vs_data() -> Array:
	var e: Array = []
	var dl := FileAccess.get_file_as_string("res://src/data/daily_life.json")
	var all := ""
	for i in RS.count():
		for eid in RS.end_ids(i):
			var f: Dictionary = RS.end_node(i, eid)["end"]["fact"]
			all += str(f["vi"]) + str(f["en"])
			if str(f["vi"]).length() > 330 or str(f["vi"]).length() < 40:
				e.append("fact length %s/%s" % [RS.story(i)["id"], eid])
	for need_s in ["1075", "1149", "1288", "Ngọc Lũ", "Bình dân học vụ"]:
		if not all.contains(need_s):
			e.append("facts never mention " + need_s)
	for chk in ["1075", "1149", "Bình dân học vụ"]:
		var in_data := dl.contains(chk)
		if not in_data:
			var found := false
			for f in DirAccess.get_files_at("res://src/data"):
				if f.ends_with(".json") and FileAccess.get_file_as_string("res://src/data/" + f).contains(chk):
					found = true
					break
			if not found:
				e.append("repo data never mentions " + chk)
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/role_story.json"))
	for k in d:
		if not str(k).begins_with("rs_"):
			e.append("key without rs_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/role_story.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(rs_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for s in RS.STATS:
		if not d.has("rs_stat_" + s):
			e.append("missing stat name " + s)
	for i in RS.count():
		if not d.has("rs_era_" + str(RS.story(i)["id"])):
			e.append("missing era line for " + str(RS.story(i)["id"]))
	for k in ["rs_title", "rs_btn", "rs_desc"]:
		if not d.has(k):
			e.append("menu string " + k)
	return e


func _open(args: Dictionary, size: Vector2i = Vector2i(1280, 720)) -> Control:
	root.size = size
	var scr: GDScript = load("res://src/ui/role_story.gd")
	var n: Control = scr.new()
	n.set("args", args)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(n)
	await process_frame
	await process_frame
	return n


func test_screen_home() -> Array:
	var e: Array = []
	_save.set_v("rs_endings", {})
	_save.set_v("rs_run", {})
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			var n: Control = await _open({}, size)
			if not bool(n.call("_buttons_ok")):
				e.append("a home button is smaller than 56 px at %s %s" % [str(size), lang])
			var btns := n.find_children("*", "Button", true, false)
			if btns.size() < 5:
				e.append("home needs 4 story buttons + back, found %d" % btns.size())
			n.queue_free()
			await process_frame
	_loc.lang = "vi"
	return e


func test_screen_play() -> Array:
	var e: Array = []
	_save.set_v("rs_endings", {})
	_save.set_v("rs_run", {})
	for lang in ["vi", "en"]:
		_loc.lang = lang
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			for i in RS.count():
				var n: Control = await _open({"story": str(RS.story(i)["id"])}, size)
				if n.run.is_empty():
					e.append("story %d did not start" % i)
					n.queue_free()
					continue
				if not bool(n.call("_buttons_ok")):
					e.append("a play button is smaller than 56 px at %s %s" % [str(size), lang])
				var node0 := str(n.run["node"])
				if not n.pick(0):
					e.append("first choice refused")
				if str(n.run["node"]) == node0:
					e.append("choice did not move the story")
				var sv: Variant = _save.get_v("rs_run", {})
				if not (sv is Dictionary) or (sv as Dictionary).is_empty():
					e.append("progress was not saved")
				if not n.step_back() or str(n.run["node"]) != node0:
					e.append("back did not return to the previous passage")
				if n.step_back():
					e.append("second back must be refused")
				# walk to the end by always taking the last open choice
				var guard := 0
				while not RS.finished(n.run) and guard < 60:
					guard += 1
					var cs: Array = RS.choices(n.run)
					n.pick(cs.size() - 1)
				await process_frame
				if not RS.finished(n.run):
					e.append("story %d did not finish through the screen" % i)
				n.queue_free()
				await process_frame
	_loc.lang = "vi"
	return e


func test_screen_end_and_diary() -> Array:
	var e: Array = []
	_save.set_v("rs_endings", {})
	_save.set_v("rs_run", {})
	var n: Control = await _open({"story": "port"})
	var guard := 0
	while not RS.finished(n.run) and guard < 60:
		guard += 1
		n.pick(0)
	await process_frame
	var d: Variant = _save.get_v("rs_endings", {})
	if RS.found_in(d, RS.index_of("port")) != 1:
		e.append("the ending was not written to the diary: %s" % str(d))
	var sv: Variant = _save.get_v("rs_run", {})
	if sv is Dictionary and not (sv as Dictionary).is_empty():
		e.append("a finished story must not stay as 'in progress'")
	if not bool(n.call("_buttons_ok")):
		e.append("an ending button is smaller than 56 px")
	# the same ending twice is counted once
	n.start_story(RS.index_of("port"))
	guard = 0
	while not RS.finished(n.run) and guard < 60:
		guard += 1
		n.pick(0)
	if RS.found_in(_save.get_v("rs_endings", {}), RS.index_of("port")) != 1:
		e.append("same ending counted twice")
	# back from an ending reopens the story and saves progress again
	if not n.step_back() or RS.finished(n.run):
		e.append("back from the ending failed")
	var sv2: Variant = _save.get_v("rs_run", {})
	if not (sv2 is Dictionary) or (sv2 as Dictionary).is_empty():
		e.append("reopened story should be saved as in progress")
	n.queue_free()
	await process_frame
	return e


func test_screen_resume() -> Array:
	var e: Array = []
	_save.set_v("rs_run", {})
	var n: Control = await _open({"story": "courier"})
	n.pick(0)
	n.pick(0)
	var where := str(n.run["node"])
	var stats: Dictionary = (n.run["stats"] as Dictionary).duplicate()
	n.queue_free()
	await process_frame
	# "quit" and come back with the saved run
	var n2: Control = await _open({"resume": true})
	if n2.run.is_empty() or str(n2.run["node"]) != where or n2.run["stats"] != stats:
		e.append("resume lost the place")
	if not n2.run.is_empty() and not RS.can_back(n2.run):
		e.append("resume lost the back step")
	n2.queue_free()
	await process_frame
	# home offers a continue button
	var n3: Control = await _open({})
	var found := false
	for b in n3.find_children("*", "Button", true, false):
		if (b as Button).text.contains(str(RS.story(RS.index_of("courier"))["name"]["vi"])) and (b as Button).text.begins_with("Tiếp tục"):
			found = true
	if not found:
		e.append("home should offer to continue the saved story")
	n3.queue_free()
	await process_frame
	# a corrupt save must not crash
	_save.set_v("rs_run", {"story": "courier", "node": "does_not_exist"})
	var n4: Control = await _open({"resume": true})
	if not n4.run.is_empty():
		e.append("a corrupt run should be ignored")
	n4.queue_free()
	await process_frame
	return e
