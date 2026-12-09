extends SceneTree
## Headless tests for "Soan do" (src/core/quiz_pack.gd, src/ui/quiz_maker.gd, src/data/quiz_maker_samples.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/quiz_maker_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var QP: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	QP = load("res://src/core/quiz_pack.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_qm_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_ui_keys, test_samples, test_item_rules, test_roundtrip, test_reject_bad_codes,
		test_reject_oversized, test_session, test_merge, test_screen_flow, test_screen_import,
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


func _good(n: int = 0) -> Dictionary:
	return {"q": "Cau hoi so %d ve lich su?" % n, "a": ["Mot", "Hai", "Ba"], "c": 1, "e": "Vi vay"}


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/quiz_maker.json"))
	for k in d:
		if not str(k).begins_with("qm_"):
			e.append("key without qm_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(qm_[a-z_]+)\"")
	for f in ["res://src/ui/quiz_maker.gd"]:
		for m in rx.search_all(FileAccess.get_file_as_string(f)):
			if not d.has(m.get_string(1)):
				e.append("screen uses missing key %s" % m.get_string(1))
	# every error key the core can return exists
	for k in ["qm_err_shape", "qm_err_q_short", "qm_err_q_long", "qm_err_a_count", "qm_err_a_empty", "qm_err_a_long",
			"qm_err_a_dup", "qm_err_c_none", "qm_err_e_long", "qm_err_too_many", "qm_err_q_dup", "qm_err_toolong",
			"qm_err_empty", "qm_err_format", "qm_err_version", "qm_err_checksum", "qm_err_data", "qm_err_nodata", "qm_err_toomany"]:
		if not d.has(k):
			e.append("missing %s" % k)
	if not str(d["qm_notice"]["vi"]).contains("chưa được trò chơi kiểm chứng"):
		e.append("notice wording")
	return e


func test_samples() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		var s: Array = QP.samples(lang)
		if s.size() != 5:
			e.append("%s: %d samples" % [lang, s.size()])
	return e


func test_item_rules() -> Array:
	var e: Array = []
	if not QP.check_item(_good())["ok"]:
		e.append("good item rejected")
	var cases := {
		"short q": {"q": "abc", "a": ["x1", "x2", "x3"], "c": 0},
		"long q": {"q": "x".repeat(201), "a": ["x1", "x2", "x3"], "c": 0},
		"2 answers": {"q": "Cau hoi dai du?", "a": ["x1", "x2"], "c": 0},
		"5 answers": {"q": "Cau hoi dai du?", "a": ["a1", "a2", "a3", "a4", "a5"], "c": 0},
		"blank answer": {"q": "Cau hoi dai du?", "a": ["x1", " ", "x3"], "c": 0},
		"dup answers": {"q": "Cau hoi dai du?", "a": ["Ab", "ab", "x3"], "c": 0},
		"no correct": {"q": "Cau hoi dai du?", "a": ["x1", "x2", "x3"], "c": -1},
		"correct out of range": {"q": "Cau hoi dai du?", "a": ["x1", "x2", "x3"], "c": 3},
		"long answer": {"q": "Cau hoi dai du?", "a": ["x".repeat(81), "x2", "x3"], "c": 0},
		"long explanation": {"q": "Cau hoi dai du?", "a": ["x1", "x2", "x3"], "c": 0, "e": "x".repeat(301)},
		"wrong types": {"q": 5, "a": "abc", "c": "x"},
		"answer not string": {"q": "Cau hoi dai du?", "a": [1, 2, 3], "c": 0},
	}
	for k in cases:
		if QP.check_item(cases[k])["ok"]:
			e.append("accepted: %s" % k)
	if QP.check_item("text")["ok"] or QP.check_item(null)["ok"]:
		e.append("non-dictionary accepted")
	var r: Dictionary = QP.check_item({"q": "  Ai\n\tlà   vua?​ ", "a": ["A  b", "C", "D"], "c": 0.0})
	if not r["ok"] or r["item"]["q"] != "Ai là vua?":
		e.append("text not cleaned: %s" % str(r))
	return e


func test_roundtrip() -> Array:
	var e: Array = []
	var items: Array = []
	for i in 60:
		items.append(_good(i))
	items[0]["q"] = "Ngô Quyền đánh thắng quân Nam Hán năm nào?"
	items[0]["a"] = ["938", "1010", "1288", "1789"]
	var code: String = QP.pack(items)
	if not code.begins_with("SVQ1."):
		e.append("code tag")
	var r: Dictionary = QP.unpack(code)
	if not r["ok"] or r["items"].size() != 60:
		e.append("roundtrip failed: %s" % str(r.get("err")))
	elif r["items"][0]["a"][3] != "1789" or r["items"][0]["q"] != items[0]["q"]:
		e.append("roundtrip altered text")
	# whitespace / line breaks from a chat app are tolerated
	var broken: String = code.substr(0, 30) + "\n " + code.substr(30)
	if not QP.unpack(broken)["ok"]:
		e.append("code with line break rejected")
	if QP.pack([]) != "":
		e.append("empty set should give no code")
	return e


func test_reject_bad_codes() -> Array:
	var e: Array = []
	var code: String = QP.pack([_good(1), _good(2)])
	var bad: Array = ["", "   ", "hello", "SVQ1", "SVQ1.1.2.3", "SVQ2.10.abcdef12.AAAA", "SVX1.10.abcdef12.AAAA",
		"SVQ1.10.abcdef12.!!!!", "SVQ1.99999999.abcdef12.AAAA", "SVQ1.10.zzzzzzzz.AAAA", "SVT1.10.abcdef12.AAAA",
		"<script>alert(1)</script>", "SVQ1.10.abcdef12.AAAA.extra"]
	for b in bad:
		if QP.unpack(b)["ok"]:
			e.append("accepted: %s" % b)
	# flipped character in the payload fails the checksum or the decode
	var pos := code.length() - 5
	var flipped: String = code.substr(0, pos) + ("A" if code[pos] != "A" else "B") + code.substr(pos + 1)
	if QP.unpack(flipped)["ok"]:
		e.append("tampered code accepted")
	# truncated code
	if QP.unpack(code.substr(0, code.length() - 10))["ok"]:
		e.append("truncated code accepted")
	# a correct checksum over JSON with an invalid item must still be rejected
	var evil := _forge({"v": 1, "q": [["Cau hoi dai du?", ["a1", "a2"], 0, ""]]})
	if QP.unpack(evil)["ok"]:
		e.append("forged item with 2 answers accepted")
	if QP.unpack(_forge({"v": 1, "q": [["Cau hoi dai du?", ["a1", "a2", "a3"], 7, ""]]}))["ok"]:
		e.append("forged item with bad correct index accepted")
	if QP.unpack(_forge({"v": 1, "q": [{"q": 1}]}))["ok"]:
		e.append("forged item with wrong shape accepted")
	if QP.unpack(_forge({"v": 1, "q": []}))["ok"]:
		e.append("empty list accepted")
	if QP.unpack(_forge([1, 2, 3]))["ok"]:
		e.append("non-dictionary JSON accepted")
	if not QP.unpack(_forge({"v": 1, "q": [["Cau hoi dai du?", ["a1", "a2", "a3"], 2, ""]]}))["ok"]:
		e.append("forge helper broken: a valid forged code was rejected")
	return e


## A code with a valid checksum around arbitrary JSON, to prove the content check is independent.
func _forge(v: Variant) -> String:
	var raw := JSON.stringify(v).to_utf8_buffer()
	var check := raw.get_string_from_utf8().sha256_text().substr(0, 8)
	var b64 := Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").replace("=", "")
	return "SVQ1.%d.%s.%s" % [raw.size(), check, b64]


func test_reject_oversized() -> Array:
	var e: Array = []
	if QP.unpack("A".repeat(QP.MAX_CODE_CHARS + 5000))["ok"]:
		e.append("huge code accepted")
	if QP.unpack(" ".repeat(500000))["ok"]:
		e.append("huge blank text accepted")
	var rows: Array = []
	for i in QP.MAX_ITEMS + 1:
		rows.append(["Cau hoi so %d dai du?" % i, ["a1", "a2", "a3"], 0, ""])
	var r: Dictionary = QP.unpack(_forge({"v": 1, "q": rows}))
	if r["ok"] or r["err"] != "qm_err_toomany":
		e.append("61 items accepted: %s" % str(r.get("err")))
	# declared raw length above the cap: refused before any decompression
	if QP.unpack("SVQ1.%d.abcdef12.AAAA" % (QP.MAX_RAW + 1))["ok"]:
		e.append("oversized raw length accepted")
	# a "zip bomb": tiny payload claiming a size that does not match
	var bomb := PackedByteArray()
	bomb.resize(QP.MAX_RAW)
	var b64 := Marshalls.raw_to_base64(bomb.compress(FileAccess.COMPRESSION_DEFLATE)).replace("+", "-").replace("/", "_").replace("=", "")
	if QP.unpack("SVQ1.100.abcdef12.%s" % b64)["ok"]:
		e.append("size mismatch accepted")
	# pack never emits more than MAX_ITEMS
	var many: Array = []
	for i in 80:
		many.append(_good(i))
	var u: Dictionary = QP.unpack(QP.pack(many))
	if not u["ok"] or u["items"].size() != QP.MAX_ITEMS:
		e.append("pack should cap at %d items" % QP.MAX_ITEMS)
	return e


func test_session() -> Array:
	var e: Array = []
	var items: Array = []
	for i in 8:
		items.append(_good(i))
	items[0]["a"] = ["w", "x", "y", "z"]
	items[0]["c"] = 2
	var a: Array = QP.session(items, 4)
	var b: Array = QP.session(items, 4)
	if a.size() != 8:
		e.append("session size %d" % a.size())
	for i in a.size():
		if a[i]["q"] != b[i]["q"] or a[i]["opts"] != b[i]["opts"]:
			e.append("same seed differs")
		var src: Dictionary = items[a[i]["src"]]
		if a[i]["opts"][a[i]["ok"]] != src["a"][src["c"]]:
			e.append("right option does not point to the right answer")
		if (a[i]["opts"] as Array).size() != (src["a"] as Array).size():
			e.append("option count changed")
	var moved := false
	for s in 20:
		var r: Array = QP.session([items[0]], s)
		if int(r[0]["ok"]) != 2:
			moved = true
	if not moved:
		e.append("answers never shuffled")
	if QP.session(items, 1, 3).size() != 3:
		e.append("n limit ignored")
	return e


func test_merge() -> Array:
	var e: Array = []
	var base: Array = [_good(1), _good(2)]
	var m: Dictionary = QP.merge(base, [_good(2), _good(3)])
	if m["items"].size() != 3 or m["added"] != 1 or m["skipped"] != 1:
		e.append("merge counts %s" % str(m))
	var full: Array = []
	for i in QP.MAX_ITEMS:
		full.append(_good(i))
	if QP.merge(full, [_good(500)])["items"].size() != QP.MAX_ITEMS:
		e.append("merge exceeded the limit")
	return e


func _open(args: Dictionary = {}) -> Control:
	var scr: GDScript = load("res://src/ui/quiz_maker.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("qm_items", [])
	_save.set_v("progress_probe", 1)
	var done_before: Variant = (_save.get_v("done", {}) as Dictionary).duplicate()
	var n: Control = await _open()
	# invalid input is refused and nothing is stored
	if n.save_item("Qu", ["a", "b", "c"], 0, "").is_empty():
		e.append("short question stored")
	if n.save_item("Cau hoi dai du?", ["a1", "a2", "a3"], -1, "").is_empty():
		e.append("question without right answer stored")
	if n.save_item("Cau hoi dai du?", ["a1", "a1", "a3"], 0, "").is_empty():
		e.append("duplicate answers stored")
	if n.items.size() != 0:
		e.append("invalid items were stored")
	# valid input; a blank 4th answer is simply unused
	var errs: Array = n.save_item("Ai dánh thắng quân Nam Hán?", ["Ngô Quyền", "Lê Hoàn", "Lý Bí", ""], 0, "Năm 938")
	if not errs.is_empty():
		e.append("valid item refused: %s" % str(errs))
	if n.items.size() != 1 or (n.items[0]["a"] as Array).size() != 3:
		e.append("item not stored with 3 answers")
	if not n.save_item("ai dánh thắng quân nam hán?", ["x1", "x2", "x3"], 0, "").has("qm_err_q_dup"):
		e.append("duplicate question not refused")
	if not n.save_item("Cau hoi thu hai dai du?", ["a1", "a2", "a3", "a4"], 3, "", -1).is_empty():
		e.append("second item refused")
	# edit in place
	n.save_item("Cau hoi thu hai sua lai?", ["a1", "a2", "a3", "a4"], 2, "", 1)
	if n.items.size() != 2 or n.items[1]["c"] != 2:
		e.append("edit did not replace")
	var saved: Variant = _save.get_v("qm_items", [])
	if not (saved is Array) or (saved as Array).size() != 2:
		e.append("qm_items not saved")
	# play through, answering the first one wrong
	n.start_play(3)
	if n.rounds.size() != 2:
		e.append("rounds %d" % n.rounds.size())
	var runs0 := int(_save.get_v("qm_runs", 0))
	for i in n.rounds.size():
		var r: Dictionary = n.rounds[i]
		var pick: int = int(r["ok"])
		if i == 0:
			pick = (int(r["ok"]) + 1) % (r["opts"] as Array).size()
		var ok: bool = n.choose(pick)
		if ok == (i == 0):
			e.append("choose result wrong at %d" % i)
		if n.choose(0):
			e.append("second answer accepted")
		n.advance()
		await process_frame
	if not n.finished or n.score != 1 or n.wrong.size() != 1:
		e.append("results wrong: finished=%s score=%d wrong=%d" % [n.finished, n.score, n.wrong.size()])
	if int(_save.get_v("qm_runs", 0)) != runs0 + 1 or int(_save.get_v("qm_best", -1)) != 50:
		e.append("qm_runs / qm_best not saved")
	# delete
	n.delete_item(0)
	if n.items.size() != 1:
		e.append("delete failed")
	# samples
	n.add_samples()
	if n.items.size() != 6:
		e.append("samples not added: %d" % n.items.size())
	n.add_samples()
	if n.items.size() != 6:
		e.append("samples added twice")
	# the official progress is untouched
	if str(_save.get_v("done", {})) != str(done_before) or _save.d.has("quiz") and (_save.get_v("quiz", {}) as Dictionary).size() != 0:
		e.append("official progress changed")
	n.queue_free()
	await process_frame
	return e


func test_screen_import() -> Array:
	var e: Array = []
	var src: Array = [_good(10), _good(11), _good(12)]
	_save.set_v("qm_items", [_good(10)])
	var n: Control = await _open()
	n.show_share()
	await process_frame
	n._import_box.text = "not a code"
	if n.check_import()["ok"]:
		e.append("junk accepted")
	if n.items.size() != 1:
		e.append("junk changed the set")
	n._import_box.text = QP.pack(src)
	if not n.check_import()["ok"]:
		e.append("valid code refused")
	if n.items.size() != 1:
		e.append("items changed before confirmation")
	if n.do_import() != 2 or n.items.size() != 3:
		e.append("import did not add 2 new questions")
	if (_save.get_v("qm_items", []) as Array).size() != 3:
		e.append("import not saved")
	n.queue_free()
	await process_frame
	return e
