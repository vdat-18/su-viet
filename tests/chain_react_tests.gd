extends SceneTree
## Headless tests for "Vi sao... roi sao?" (src/core/chain_react.gd, src/data/chain_react.json, src/ui/chain_react.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/chain_react_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var CR: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	CR = load("res://src/core/chain_react.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_chain_react_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_chain_validation, test_validator_catches_errors, test_no_ambiguous_distractor,
		test_hedged_wording, test_sources_exist, test_session_deterministic, test_session_slots,
		test_points, test_ui_keys, test_screen_flow, test_screen_wrong_answer, test_screen_progress,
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
	if CR.count() != 8:
		e.append("need exactly 8 chains, have %d" % CR.count())
	if CR.ids().size() != CR.count():
		e.append("ids() mismatch")
	if CR.find("trung").is_empty() or not CR.find("nope").is_empty():
		e.append("find()")
	return e


func test_chain_validation() -> Array:
	return CR.validate_all()


## The validator itself must reject broken chains, otherwise the test above proves nothing.
func test_validator_catches_errors() -> Array:
	var e: Array = []
	var good: Dictionary = CR.find("trung").duplicate(true)
	if not CR.validate(good).is_empty():
		e.append("a good chain was rejected")
	var c: Dictionary = good.duplicate(true)
	c["before"]["wrong"][0].erase("why")
	if CR.validate(c).is_empty():
		e.append("missing why is not caught")
	c = good.duplicate(true)
	c["before"]["wrong"][0]["t"] = 10.0   # earlier than the pivot: could be a real cause
	if CR.validate(c).is_empty():
		e.append("a wrong 'before' that is earlier than the pivot is not caught")
	c = good.duplicate(true)
	c["after"]["wrong"][1]["t"] = 2000.0  # later than the pivot: could be a real result
	if CR.validate(c).is_empty():
		e.append("a wrong 'after' that is later than the pivot is not caught")
	c = good.duplicate(true)
	c["sources"] = [c["sources"][0]]
	if CR.validate(c).is_empty():
		e.append("one source is not caught")
	c = good.duplicate(true)
	c["before"]["right"]["link"] = "caused"
	if CR.validate(c).is_empty():
		e.append("unknown link kind is not caught")
	c = good.duplicate(true)
	c["after"]["wrong"].remove_at(1)
	if CR.validate(c).is_empty():
		e.append("only two options is not caught")
	c = good.duplicate(true)
	c["after"]["wrong"][0]["why"]["en"] = ""
	if CR.validate(c).is_empty():
		e.append("empty English why is not caught")
	return e


## Wrong "before" options are later than the pivot, wrong "after" options earlier, the right ones on the correct
## side: so no distractor can also be a correct answer, whatever the pupil's reading.
func test_no_ambiguous_distractor() -> Array:
	var e: Array = []
	for c in CR.chains():
		var pt := float(c["pivot"]["t"])
		var rb: Dictionary = CR.right(c, "before")
		var ra: Dictionary = CR.right(c, "after")
		if not float(rb["t"]) < pt:
			e.append("%s: right 'before' not earlier" % c["id"])
		if not float(ra["t"]) > pt:
			e.append("%s: right 'after' not later" % c["id"])
		for i in [1, 2]:
			var wb: Dictionary = CR.option(c, "before", i)
			var wa: Dictionary = CR.option(c, "after", i)
			if not float(wb["t"]) > pt:
				e.append("%s: wrong 'before' %d could be a cause" % [c["id"], i])
			if not float(wa["t"]) < pt:
				e.append("%s: wrong 'after' %d could be a result" % [c["id"], i])
			if str(wb["why"]["vi"]).strip_edges() == "" or str(wa["why"]["vi"]).strip_edges() == "":
				e.append("%s: a wrong option has no reason" % c["id"])
		# the three texts of a slot differ
		for slot in ["before", "after"]:
			var seen := {}
			for o in CR.options_of(c, slot):
				seen[str(o["vi"])] = true
			if seen.size() != 3:
				e.append("%s.%s: duplicate option texts" % [c["id"], slot])
		# the explanation never claims more than the weakest link in the chain
		var kinds := [CR.link_of(c, "before"), CR.link_of(c, "after")]
		var ex := str(c["explain"]["vi"]).to_lower()
		if kinds.has("tiep_theo") and ex.contains("là nguyên nhân duy nhất") and not ex.contains("không"):
			e.append("%s: explanation overclaims" % c["id"])
	return e


## "Overclaiming" guard: the right options never use causal verbs of their own; the connecting word comes only from
## the link kind, so a tiep_theo link can never read as "led to". Dan_toi is rare and must be justified.
func test_hedged_wording() -> Array:
	var e: Array = []
	var strong := 0
	var causal_words := ["dẫn tới", "dẫn đến", "gây ra", "khiến", "nên ", "vì vậy", "do đó"]
	var causal_en := ["led to", "caused", "because", "therefore", "so that"]
	for c in CR.chains():
		for slot in ["before", "after"]:
			var o: Dictionary = CR.right(c, slot)
			var vi := str(o["vi"]).to_lower()
			var en := str(o["en"]).to_lower()
			for w in causal_words:
				if vi.contains(w):
					e.append("%s.%s: option text carries its own causal wording (%s)" % [c["id"], slot, w])
			for w in causal_en:
				if en.contains(w):
					e.append("%s.%s: option text carries its own causal wording (%s)" % [c["id"], slot, w])
			if str(o["link"]) == "dan_toi":
				strong += 1
		for p in [c["pivot"]]:
			for w in causal_words:
				if str(p["vi"]).to_lower().contains(w):
					e.append("%s: pivot carries causal wording" % c["id"])
	if strong > 2:
		e.append("too many 'dan_toi' links (%d): say 'góp phần' unless the sources are explicit" % strong)
	# the three kinds all appear, so the pupil sees the difference
	var used := {}
	for c in CR.chains():
		used[CR.link_of(c, "before")] = true
		used[CR.link_of(c, "after")] = true
	for k in CR.LINKS:
		if not used.has(k):
			e.append("link kind never used: " + k)
	return e


func test_sources_exist() -> Array:
	var e: Array = []
	for c in CR.chains():
		var seen := {}
		for s in c["sources"]:
			var doc := str(s["doc"])
			seen[str(s["ref"])] = true
			if not FileAccess.file_exists("res://docs/research/%s.md" % doc) and not FileAccess.file_exists("res://src/data/episodes/%s.json" % doc):
				# docs/ may be excluded from the exported project; check the real folder too
				if not FileAccess.file_exists(ProjectSettings.globalize_path("res://docs/research/%s.md" % doc)):
					e.append("%s: source doc %s not found" % [c["id"], doc])
			if not str(s["ref"]).begins_with("http"):
				e.append("%s: source ref should be a URL" % c["id"])
		if seen.size() < 2:
			e.append("%s: the two sources must differ" % c["id"])
	return e


func test_session_deterministic() -> Array:
	var e: Array = []
	if JSON.stringify(CR.make_session(5, 8)) != JSON.stringify(CR.make_session(5, 8)):
		e.append("same seed must give the same session")
	if JSON.stringify(CR.make_session(5, 8)) == JSON.stringify(CR.make_session(6, 8)):
		e.append("different seeds should differ")
	var s: Array = CR.make_session(11, 8)
	var seen := {}
	for r in s:
		seen[str(r["id"])] = true
	if s.size() != 8 or seen.size() != 8:
		e.append("a session of 8 must hold 8 different chains")
	if CR.make_session(1, 3).size() != 3 or CR.make_session(1, 99).size() != CR.count():
		e.append("session size is capped by n and by the data")
	return e


func test_session_slots() -> Array:
	var e: Array = []
	var right_pos := {0: 0, 1: 0, 2: 0}
	for seed in 60:
		for r in CR.make_session(seed, 8):
			for slot in ["before", "after"]:
				var sl: Dictionary = r[slot]
				var o: Array = sl["order"]
				var sorted := o.duplicate()
				sorted.sort()
				if sorted != [0, 1, 2]:
					e.append("order must be a permutation of 0..2")
				if int(o[int(sl["answer"])]) != 0:
					e.append("answer must point at the right option (ref 0)")
				right_pos[int(sl["answer"])] += 1
	for p in right_pos:
		if right_pos[p] < 60:
			e.append("right option rarely at position %d (%d)" % [p, right_pos[p]])
	if CR.make_single("trung", 3).size() != 1 or not CR.make_single("zzz", 3).is_empty():
		e.append("make_single")
	return e


func test_points() -> Array:
	var e: Array = []
	if CR.round_points(true, true) != 2 or CR.round_points(true, false) != 1 or CR.round_points(false, false) != 0:
		e.append("round_points")
	if CR.session_max(8) != 16:
		e.append("session_max")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/chain_react.json"))
	for k in d:
		if not str(k).begins_with("chr_"):
			e.append("key without chr_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/chain_react.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(chr_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in CR.LINKS:
		for suffix in ["", "_note"]:
			if not d.has("chr_link_%s%s" % [k, suffix]):
				e.append("missing link text " + k + suffix)
	for k in CR.LABELS:
		if not d.has("chr_label_" + k):
			e.append("missing label text " + k)
	for k in ["chr_conf_high", "chr_conf_medium", "chr_btn", "chr_menu_title", "chr_blurb", "chr_note"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	# no emoji in any string or data text
	var rxe := RegEx.new()
	rxe.compile("[\\x{1F000}-\\x{1FAFF}\\x{2600}-\\x{27BF}]")
	for text in [FileAccess.get_file_as_string("res://src/data/ui/chain_react.json"), FileAccess.get_file_as_string("res://src/data/chain_react.json"), src]:
		if rxe.search(text) != null:
			e.append("emoji found")
	return e


func _loc() -> Node:
	return root.get_node("Loc")


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/chain_react.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func _buttons(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out.append_array(_buttons(c))
	return out


## Playing every chain right: 8 chains x 2 steps = 16 points, all marked done, result is saved.
func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("chr_done", {})
	_save.set_v("chr_best", 0)
	_save.set_v("chr_runs", 0)
	var n: Control = await _open({"seed": 4})
	n.start_session()
	await process_frame
	for i in 8:
		for step in 2:
			var r: Dictionary = n._session[n._ri]
			n.answer(int(r[n._slot_name()]["answer"]))
			await process_frame
			if step == 0 and n._step != 0:
				e.append("answer must not change the step by itself")
			n.next()
			await process_frame
	if n._score != 16 or n._perfect != 8:
		e.append("score %d / perfect %d (expected 16 / 8)" % [n._score, n._perfect])
	if int(_save.get_v("chr_best", 0)) != 16 or int(_save.get_v("chr_runs", 0)) != 1:
		e.append("result is not saved")
	if n.done_count() != 8:
		e.append("all chains should be marked done, got %d" % n.done_count())
	# every touch target is at least 56 px high
	n.show_home()
	await process_frame
	for b in _buttons(n):
		if (b as Button).custom_minimum_size.y < 56.0:
			e.append("home button under 56 px: %s" % (b as Button).text)
	n.start_session()
	await process_frame
	for b in _buttons(n):
		if (b as Button).custom_minimum_size.y < 56.0:
			e.append("round button under 56 px")
	await _close(n)
	return e


func test_screen_wrong_answer() -> Array:
	var e: Array = []
	_save.set_v("chr_done", {})
	_save.set_v("chr_best", 0)
	var n: Control = await _open({"seed": 7})
	n.start_one("lamson")
	await process_frame
	var r: Dictionary = n._session[0]
	var sl: Dictionary = r["before"]
	var wrong_pos := (int(sl["answer"]) + 1) % 3
	n.answer(wrong_pos)
	await process_frame
	n.answer(int(sl["answer"]))   # locked: a second press changes nothing
	if n._before_ok or n._score != 0:
		e.append("a wrong answer gives nothing and cannot be corrected")
	if n._picked != wrong_pos:
		e.append("picked position lost")
	# the 'wrong because' line is on screen
	var found := false
	var want: String = _loc().t("chr_wrong_because") % _loc().pick(CR.option(CR.find("lamson"), "before", int(sl["order"][wrong_pos]))["why"])
	for c in _labels(n):
		if (c as Label).text == want:
			found = true
	if not found:
		e.append("the wrong-because line is not shown")
	n.next()
	await process_frame
	if n._step != 1 or n._answered:
		e.append("next must open step 2")
	n.answer(int(r["after"]["answer"]))
	n.next()
	await process_frame
	if n.done_count() != 0:
		e.append("a chain with a wrong step must not count as done")
	if int(_save.get_v("chr_best", 0)) != 1:
		e.append("best score should be 1")
	await _close(n)
	return e


func _labels(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Label:
			out.append(c)
		out.append_array(_labels(c))
	return out


func test_screen_progress() -> Array:
	var e: Array = []
	_save.set_v("chr_done", {"trung": true, "nope": true})
	var n: Control = await _open({})
	if n.done_count() != 1:
		e.append("done_count ignores unknown ids, expected 1 got %d" % n.done_count())
	await _close(n)
	n = await _open({"id": "doimoi", "seed": 2})
	if n._session.size() != 1 or str(n._session[0]["id"]) != "doimoi":
		e.append("args id should open that chain")
	# the whole chain can be read: sentence() uses the link words
	var c: Dictionary = CR.find("doimoi")
	var s: String = n.sentence(c, "after")
	if not s.contains(_loc().t("chr_link_tiep_theo")):
		e.append("sentence() must use the link kind of the data")
	await _close(n)
	return e
