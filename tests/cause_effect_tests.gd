extends SceneTree
## Headless tests for "Nhan - Qua" (src/core/cause_effect.gd, src/data/cause_effect.json, src/ui/cause_effect.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/cause_effect_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var CE: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _data: Node


func _initialize() -> void:
	await process_frame
	CE = load("res://src/core/cause_effect.gd")
	_save = root.get_node("Save")
	_data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_ce_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_chains_valid, test_reasons_valid, test_ui_keys, test_era_coverage,
		test_session_deterministic, test_link_round, test_missing_round, test_why_session,
		test_mastered_last, test_screen_chain, test_screen_why,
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


func _ep_ids() -> Array:
	var ids: Array = []
	for ep in _data.episodes:
		ids.append(str(ep["id"]))
	return ids


func test_counts() -> Array:
	var e: Array = []
	if CE.chains().size() < 24:
		e.append("only %d chains" % CE.chains().size())
	if CE.reasons().size() < 12:
		e.append("only %d reasons" % CE.reasons().size())
	return e


func test_chains_valid() -> Array:
	var e: Array = []
	var ids := _ep_ids()
	var seen := {}
	for c in CE.chains():
		e.append_array(CE.validate_chain(c, ids))
		if seen.has(c["id"]):
			e.append("duplicate chain id %s" % c["id"])
		seen[c["id"]] = true
	return e


func test_reasons_valid() -> Array:
	var e: Array = []
	var ids := _ep_ids()
	var seen := {}
	for r in CE.reasons():
		e.append_array(CE.validate_reason(r, ids))
		if seen.has(r["id"]):
			e.append("duplicate reason id %s" % r["id"])
		seen[r["id"]] = true
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/ui/cause_effect.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	for k in d:
		if not str(k).begins_with("ce_"):
			e.append("key without ce_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	# every ce_ key used by the screen exists
	var src := FileAccess.get_file_as_string("res://src/ui/cause_effect.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(ce_[a-z_]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	if not d.has("ce_outcome_success") or not d.has("ce_outcome_fail"):
		e.append("outcome keys missing")
	return e


func test_era_coverage() -> Array:
	var e: Array = []
	var used := {}
	for c in CE.chains():
		for s in c["sources"]:
			used[str(s)] = true
	for want in ["ep01_hongbang", "ep11_bachdang938", "ep18_lamson1418", "ep21_quangtrung1789", "ep25_dienbienphu1954", "ep27_doimoi1986"]:
		if not used.has(want):
			e.append("no chain cites %s" % want)
	return e


func test_session_deterministic() -> Array:
	var e: Array = []
	var a: Array = CE.session(5, 6)
	var b: Array = CE.session(5, 6)
	if a.size() != 6:
		e.append("session size %d" % a.size())
	for i in a.size():
		if str(a[i]["chain"]["id"]) != str(b[i]["chain"]["id"]) or str(a[i]["type"]) != str(b[i]["type"]):
			e.append("same seed differs at %d" % i)
	var ids := {}
	for r in a:
		ids[str(r["chain"]["id"])] = true
	if ids.size() != a.size():
		e.append("duplicate chains in one session")
	if str(a[0]["type"]) != "link" or str(a[1]["type"]) != "missing":
		e.append("rounds should alternate link / missing")
	return e


func test_link_round() -> Array:
	var e: Array = []
	for s in 40:
		for r in CE.session(s, 8):
			if str(r["type"]) != "link":
				continue
			var causes: Array = r["causes"]
			var effects: Array = r["effects"]
			var n: int = r["chain"]["events"].size()
			if causes.size() != effects.size() or causes.size() < 2 or causes.size() > 3:
				e.append("bad pair count %d" % causes.size())
			for c in causes:
				if not effects.has(int(c) + 1):
					e.append("cause %d has no effect card" % c)
				if int(c) < 0 or int(c) >= n - 1:
					e.append("cause idx out of range")
				if not CE.is_pair(int(c), int(c) + 1) or CE.is_pair(int(c), int(c) + 2) or CE.is_pair(int(c) + 1, int(c)):
					e.append("is_pair wrong")
	return e


func test_missing_round() -> Array:
	var e: Array = []
	for s in 40:
		for r in CE.session(s, 8):
			if str(r["type"]) != "missing":
				continue
			var opts: Array = r["options"]
			if opts.size() != 3:
				e.append("options %d" % opts.size())
			var oks := 0
			var texts := {}
			for o in opts:
				if o["ok"]:
					oks += 1
				texts[str(o["text"]["vi"])] = true
			if oks != 1 or texts.size() != 3:
				e.append("need 1 right and 3 distinct options (%d/%d)" % [oks, texts.size()])
			var n: int = r["chain"]["events"].size()
			var h: int = r["hole"]
			if h < 1 or h > n - 2:
				e.append("hole %d out of middle" % h)
			for o in opts:
				if o["ok"] and str(o["text"]["vi"]) != str(r["chain"]["events"][h]["vi"]):
					e.append("right option is not the hidden event")
				if not o["ok"]:
					for ev in r["chain"]["events"]:
						if str(ev["vi"]) == str(o["text"]["vi"]):
							e.append("distractor is an event of the same chain")
	return e


func test_why_session() -> Array:
	var e: Array = []
	var q: Array = CE.why_session(3, 12)
	if q.size() != 12:
		e.append("why session size %d" % q.size())
	for r in q:
		var oks := 0
		for o in r["options"]:
			if o["ok"]:
				oks += 1
		if r["options"].size() != 3 or oks != 1:
			e.append("why question %s needs 3 options, 1 right" % r["reason"]["id"])
	return e


func test_mastered_last() -> Array:
	var e: Array = []
	var done := {}
	var all: Array = CE.chains()
	for i in 10:
		done[str(all[i]["id"])] = true
	for s in 10:
		for r in CE.session(s, 6, done):
			if done.has(str(r["chain"]["id"])):
				e.append("mastered chain shown while fresh ones remain")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/cause_effect.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_chain() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "chain", "seed": 11, "n": 4})
	var runs0 := int(_save.get_v("ce_runs", 0))
	for i in 4:
		var r: Dictionary = n.rounds[i]
		if str(r["type"]) == "link":
			# a wrong pair first (cause idx c with the wrong effect), then all right pairs
			var cs: Array = r["causes"]
			var ef: Array = r["effects"]
			var wrong_e := -1
			for x in ef:
				if int(x) != int(cs[0]) + 1:
					wrong_e = int(x)
			n.pick("c", int(cs[0]))
			if n.pick("e", wrong_e):
				e.append("wrong pair accepted")
			for c in cs:
				n.pick("c", int(c))
				if not n.pick("e", int(c) + 1):
					e.append("right pair rejected")
			if n.mistakes != 1:
				e.append("mistake count %d" % n.mistakes)
		else:
			var opts: Array = r["options"]
			var good := 0
			for k in opts.size():
				if opts[k]["ok"]:
					good = k
			if not n.choose(good):
				e.append("right option rejected")
		if not n.answered:
			e.append("round %d not solved" % i)
		await process_frame
		await process_frame
		n.advance()
		await process_frame
	if not n.finished:
		e.append("session did not finish")
	if int(_save.get_v("ce_runs", 0)) != runs0 + 1:
		e.append("ce_runs not counted")
	var d: Variant = _save.get_v("ce_done", {})
	if not (d is Dictionary) or (d as Dictionary).size() < 1:
		e.append("ce_done not saved")
	n.queue_free()
	await process_frame
	return e


func test_screen_why() -> Array:
	var e: Array = []
	var n: Control = await _open({"mode": "why", "seed": 2, "n": 3})
	for i in 3:
		var r: Dictionary = n.rounds[i]
		var wrong := 0
		for k in r["options"].size():
			if not r["options"][k]["ok"]:
				wrong = k
		if n.choose(wrong):
			e.append("wrong option accepted")
		if n.choose(0):
			e.append("second answer accepted")
		await process_frame
		await process_frame
		n.advance()
		await process_frame
	if not n.finished:
		e.append("why session did not finish")
	var w: Variant = _save.get_v("ce_why", {})
	if w is Dictionary and (w as Dictionary).size() != 0:
		e.append("wrong answers must not be marked done")
	n.queue_free()
	await process_frame
	return e
