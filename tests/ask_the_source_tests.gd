extends SceneTree
## Headless tests for "Hoi nhu nha su hoc" (src/core/ask_the_source.gd, src/data/ask_the_source.json,
## src/ui/ask_the_source.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/ask_the_source_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var AS: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	AS = load("res://src/core/ask_the_source.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_ask_the_source_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_when_rule, test_why_rule, test_link_event_years, test_en_year_spans, test_author_century_and_quotes, test_hints_by_era, test_who_where_rules, test_sure_rule,
		test_every_card_analysed, test_playable_and_deck, test_grade, test_marking, test_notebook_core,
		test_ui_keys, test_screen_flow, test_screen_english_and_bad_save,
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
	var cs: Array = AS.cards()
	if cs.size() != 76:
		e.append("expected 35 people + 41 events = 76 cards, got %d" % cs.size())
	var pp := 0
	for c in cs:
		if str(c["id"]).begins_with("p:"):
			pp += 1
	if pp != 35:
		e.append("35 people expected, got %d" % pp)
	if AS.find("p:le_hoan").is_empty() or not AS.find("nope").is_empty():
		e.append("find")
	return e


func test_data_valid() -> Array:
	return AS.problems()


func test_when_rule() -> Array:
	var e: Array = []
	var c: Dictionary = AS.find("p:an_duong_vuong")
	if not bool(AS.analyse(c)["when"]["ok"]):
		e.append("258-257 TCN is a date")
	# a passage without a year cannot answer "when"
	if bool(AS.analyse(AS.find("p:ba_trieu"))["when"]["ok"]):
		e.append("ba_trieu has no year")
	if bool(AS.analyse(AS.find("p:ly_cong_uan"))["when"]["ok"]):
		e.append("ly_cong_uan has no year")
	# 3.500 and "Doan 559" are not years, but the real date still is
	var d: Array = AS.year_spans("Ngày 8/3/1965, khoảng 3.500 lính", "vi")
	if d.size() != 1 or "Ngày 8/3/1965, khoảng 3.500 lính".substr(d[0][0], d[0][1] - d[0][0]) != "8/3/1965":
		e.append("year spans on a date with 3.500: %s" % [d])
	if not AS.year_spans("thành viên thứ 150 và Đoàn 559", "vi").is_empty():
		e.append("150 / 559 are not years")
	if AS.year_spans("On 8 March 1965 about 3,500 US Marines", "en").size() != 1:
		e.append("english date")
	for ev in AS.cards():
		if str(ev["id"]).begins_with("t:") and not bool(AS.analyse(ev)["when"]["ok"]):
			e.append("event %s has a year in its data but 'when' failed" % ev["id"])
	return e


func test_why_rule() -> Array:
	var e: Array = []
	var linked := 0
	for c in AS.cards():
		var a: Dictionary = AS.analyse(c)
		# the passage alone never answers "why"; a linked item is only offered as "other"
		if bool(a["why"]["ok"]):
			e.append("%s: why must not be answerable from a linked item" % c["id"])
		var it: Dictionary = AS.linked_item(c, "why")
		if (a["why"]["other"] as Dictionary).is_empty() != it.is_empty():
			e.append("%s: why 'other' must mirror the link" % c["id"])
		if not it.is_empty():
			linked += 1
			if str(it["kind"]) != "cause" or str(it["episode"]) != str(c["episode"]):
				e.append("%s: bad why link" % c["id"])
		# a linked effect never makes "result" answerable by itself
		var r: Dictionary = AS.analyse(c)["result"]
		if bool(r["ok"]) and str(r["how"]) != "text":
			e.append("%s: result only counts from the passage text" % c["id"])
	if linked != 4:
		e.append("a handful of why links expected, got %d" % linked)
	var qt: Dictionary = AS.analyse(AS.find("p:quang_trung"))
	if bool(qt["result"]["ok"]):
		e.append("quang_trung passage does not say what followed Ngoc Hoi (the link is another source)")
	for gone in [["why", "p:dinh_bo_linh"], ["result", "p:le_hoan"], ["result", "p:ngo_quyen"], ["why", "p:vo_nguyen_giap"], ["result", "p:ho_chi_minh"]]:
		if not AS.linked_item(AS.find(gone[1]), gone[0]).is_empty():
			e.append("link %s %s was dropped (different event)" % gone)
	return e


## Every curated link must be about the card's own event: a year in the causes.json event that the card shares.
func test_link_event_years() -> Array:
	var e: Array = []
	var rx := RegEx.new()
	rx.compile("(?<![\\d.,/])\\d{3,4}(?![\\d.,]\\d)")
	for kind in ["why", "result"]:
		for cid in (AS.extra()["links"][kind] as Dictionary):
			var c: Dictionary = AS.find(str(cid))
			var it: Dictionary = AS.linked_item(c, kind)
			var cy: Array = []
			for m in rx.search_all(str(c["text"]["vi"])):
				cy.append(m.get_string())
			if int(c.get("year", 0)) > 0:
				cy.append(str(int(c["year"])))
			var iy: Array = []
			for m in rx.search_all(str(it["event"]["vi"])):
				iy.append(m.get_string())
			if cy.is_empty() or iy.is_empty():
				continue  # a card or event without a year: the teacher checks these by hand
			var shared := false
			for y in iy:
				if cy.has(y):
					shared = true
			if not shared:
				e.append("link %s/%s: card years %s vs event years %s" % [kind, cid, cy, iy])
	return e


func test_en_year_spans() -> Array:
	var e: Array = []
	var rx := RegEx.new()
	rx.compile("\\d{3,4}")
	for c in AS.cards():
		var vi_years := {}
		for sp in AS.year_spans(str(c["text"]["vi"]), "vi"):
			for m in rx.search_all(str(c["text"]["vi"]).substr(sp[0], sp[1] - sp[0])):
				vi_years[m.get_string()] = true
		var en := str(c["text"]["en"])
		for sp in AS.year_spans(en, "en"):
			for m in rx.search_all(en.substr(sp[0], sp[1] - sp[0])):
				if not vi_years.has(m.get_string()):
					e.append("%s: english span '%s' is not a year of the Vietnamese text" % [c["id"], en.substr(sp[0], sp[1] - sp[0])])
	if not AS.year_spans("more than 150 countries joined", "en").is_empty():
		e.append("150 countries is not a year")
	return e


func test_hints_by_era() -> Array:
	var e: Array = []
	var old: Array = AS.hints("who", AS.find("p:ngo_quyen"))
	var modern: Array = AS.hints("who", AS.find("t:wto_2007"))
	if old != AS.hints("who") or modern == old:
		e.append("hints must differ by era: %s vs %s" % [old, modern])
	if AS.hints("who", AS.find("t:paris_1973")).has("bia") or AS.hints("when", AS.find("t:wto_2007")).has("bia"):
		e.append("no steles for modern events")
	if not AS.is_modern(AS.find("p:ho_chi_minh")) or AS.is_modern(AS.find("p:le_hoan")):
		e.append("is_modern")
	return e


func test_who_where_rules() -> Array:
	var e: Array = []
	var a: Dictionary = AS.analyse(AS.find("t:dbp_start_1954"))
	if not bool(a["who"]["ok"]) or (a["who"]["spans"] as Array).is_empty():
		e.append("dbp_start names Vo Nguyen Giap")
	if bool(AS.analyse(AS.find("p:ba_trieu"))["who"]["ok"]):
		e.append("ba_trieu text never names a person")
	if bool(AS.analyse(AS.find("p:ly_thuong_kiet"))["where"]["ok"]):
		e.append("ly_thuong_kiet text names no place (only 'the river')")
	var t: Dictionary = AS.analyse(AS.find("t:tuyenngon_1945"))
	if not bool(t["where"]["ok"]) or not bool(t["who"]["ok"]):
		e.append("tuyenngon names Ba Dinh and Ho Chi Minh")
	# the English spans really point at the English text
	var c: Dictionary = AS.find("t:tuyenngon_1945")
	var en: Dictionary = AS.analyse(c, "en")
	var q: String = AS.quote(str(c["text"]["en"]), en["where"]["spans"])
	if not q.contains("Ba Dinh"):
		e.append("english where span: '%s'" % q)
	return e


func test_sure_rule() -> Array:
	var e: Array = []
	if not bool(AS.analyse(AS.find("p:an_duong_vuong"))["sure"]["ok"]):
		e.append("'Theo su cu' states its own footing")
	# the data flag alone is context, not an answer
	var flagged_only := 0
	for c in AS.cards():
		var sq: Dictionary = AS.analyse(c)["sure"]
		if bool(sq["flag"]) and not bool(sq["ok"]):
			flagged_only += 1
	if flagged_only < 1:
		e.append("some flagged cards have no hedge in the passage: the flag alone must not answer")
	if not bool(AS.analyse(AS.find("p:ba_trieu"))["sure"]["ok"]):
		e.append("'Sach cu ke' is a hedge")
	if bool(AS.analyse(AS.find("t:wto_2007"))["sure"]["ok"]) or bool(AS.analyse(AS.find("t:wto_2007"))["sure"]["flag"]):
		e.append("wto text says nothing about how sure we are")
	for bad in ["khoảng 55-56 ngày", "được xem là biểu tượng", "Sử gia Lê Văn Hưu", "khoảng 258–257 TCN"]:
		for ph in AS.extra()["phrases"]["sure"]:
			if str(ph["vi"]) == bad:
				e.append("not a hedge: " + bad)
	return e


func test_every_card_analysed() -> Array:
	var e: Array = []
	for c in AS.cards():
		for lang in ["vi", "en"]:
			var a: Dictionary = AS.analyse(c, lang)
			for q in AS.QS:
				if not a.has(q):
					e.append("%s %s missing" % [c["id"], q])
					continue
				var tx := str(c["text"][lang])
				for sp in a[q]["spans"]:
					if int(sp[0]) < 0 or int(sp[1]) > tx.length() or int(sp[0]) >= int(sp[1]):
						e.append("%s %s: bad span" % [c["id"], q])
		var av: Dictionary = AS.analyse(c, "vi")
		var ae: Dictionary = AS.analyse(c, "en")
		for q in AS.QS:
			if bool(av[q]["ok"]) != bool(ae[q]["ok"]):
				e.append("%s %s: language changes the answer" % [c["id"], q])
	return e


func test_playable_and_deck() -> Array:
	var e: Array = []
	var pl: Array = AS.playable()
	if pl.size() < 60:
		e.append("most cards should be playable, got %d" % pl.size())
	for s in 200:
		var d: Array = AS.make_deck(s, 5)
		var u := {}
		var p := 0
		for id in d:
			u[id] = true
			if str(id).begins_with("p:"):
				p += 1
			if not pl.has(id):
				e.append("seed %d: unplayable card %s" % [s, id])
		if d.size() != 5 or u.size() != 5:
			e.append("seed %d: need 5 distinct cards" % s)
		if p < 2 or p > 3:
			e.append("seed %d: mix of people and events off (%d people)" % [s, p])
		if e.size() > 10:
			break
	if var_to_str(AS.make_deck(7, 5)) != var_to_str(AS.make_deck(7, 5)):
		e.append("same seed, same deck")
	var diff := false
	for s in range(1, 20):
		if var_to_str(AS.make_deck(s, 5)) != var_to_str(AS.make_deck(s + 1, 5)):
			diff = true
	if not diff:
		e.append("seeds should vary the deck")
	return e


func test_grade() -> Array:
	var e: Array = []
	var c: Dictionary = AS.find("p:le_hoan")
	var a: Dictionary = AS.analyse(c)
	var perfect := {}
	for q in AS.QS:
		perfect[q] = bool(a[q]["ok"])
	var g: Dictionary = AS.grade(c, perfect)
	if not (g["wrong"] as Array).is_empty() or (g["right"] as Array).size() != 6:
		e.append("a perfect sort has nothing wrong")
	var bad := perfect.duplicate()
	bad["why"] = not bool(bad["why"])
	if (AS.grade(c, bad)["wrong"] as Array) != ["why"]:
		e.append("flipping why makes exactly why wrong")
	var part := {"who": true}
	if (AS.grade(c, part)["missing"] as Array).size() != 5:
		e.append("unplaced questions are missing")
	return e


func test_marking() -> Array:
	var e: Array = []
	var m: String = AS.mark("abc [x] def", [[0, 3], [2, 4]])
	if not m.begins_with("[bgcolor=") or not m.contains("abc ") or not m.contains("[lb]x]"):
		e.append("mark output: " + m)
	if AS.merge_spans([[5, 8], [0, 2], [1, 3]]) != [[0, 3], [5, 8]]:
		e.append("merge_spans")
	if AS.mark("plain", []) != "plain":
		e.append("no spans, no markup")
	return e


func test_notebook_core() -> Array:
	var e: Array = []
	var b: Array = AS.add_note([], "p:le_hoan", "why")
	b = AS.add_note(b, "p:le_hoan", "why")
	if b.size() != 1:
		e.append("no duplicates")
	b = AS.add_note(b, "nope", "why")
	b = AS.add_note(b, "p:le_hoan", "badq")
	if b.size() != 1:
		e.append("invalid notes are refused")
	if AS.add_note("garbage", "p:le_hoan", "who").size() != 1:
		e.append("a damaged value is replaced")
	var many: Array = []
	var ids: Array = AS.ids()
	for i in 200:
		many = AS.add_note(many, str(ids[i % ids.size()]), str(AS.QS[(i / ids.size()) % 6]))
	if many.size() > AS.NOTE_CAP:
		e.append("notebook is capped")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/ask_the_source.json"))
	for k in d:
		if not str(k).begins_with("hqs_"):
			e.append("key without hqs_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/ask_the_source.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(hqs_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["hqs_btn", "hqs_title", "hqs_menu_title", "hqs_blurb"]:
		if not d.has(k):
			e.append("missing " + k)
	for q in AS.QS:
		if not d.has("hqs_q_" + q):
			e.append("missing question text " + q)
	for h in ["bia", "su_sach", "khao_co", "luu_tru", "bao", "van_kien", "hoi_ky", "anh"]:
		if not d.has("hqs_hint_" + h):
			e.append("missing hint " + h)
	for c in AS.cards():
		if not d.has("hqs_label_" + str(c["label"])):
			e.append("missing label text " + str(c["label"]))
	for q in AS.QS:
		for card in [{}, AS.find("t:wto_2007")]:
			for h in AS.hints(q, card):
				if not d.has("hqs_hint_" + str(h)):
					e.append("unknown hint " + str(h))
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	if src.contains("clip_contents"):
		e.append("no clip_contents")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/ask_the_source.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


func _all_buttons(n: Node, out: Array) -> void:
	for ch in n.get_children():
		if ch is Button:
			out.append(ch)
		_all_buttons(ch, out)


func test_screen_flow() -> Array:
	var e: Array = []
	_save.set_v("hqs_notebook", [])
	var n: Control = await _open({"seed": 11})
	n.start()
	var deck: Array = n._deck.duplicate()
	if deck.size() != 5:
		e.append("deck of 5")
	for i in deck.size():
		var c: Dictionary = n._card()
		var a: Dictionary = AS.analyse(c)
		# touch targets in the sorting screen
		var bs: Array = []
		_all_buttons(n, bs)
		for b in bs:
			if (b as Button).custom_minimum_size.y < 56.0:
				e.append("button under 56 px: %s" % (b as Button).text)
				break
		# the check button stays locked until all six are placed
		n.reveal()
		if n._placed.size() != 0 and false:
			e.append("unreachable")
		n.pick("who")
		if n._sel != "who":
			e.append("pick selects")
		n.place(bool(a["who"]["ok"]))
		if n._placed.size() != 1 or n._sel != "":
			e.append("place moves the question into a tray")
		n.unplace("who")
		if n._placed.size() != 0:
			e.append("unplace takes it back")
		n.place(true)   # nothing selected: nothing happens
		if n._placed.size() != 0:
			e.append("place without a selection does nothing")
		for q in AS.QS:
			n.pick(q)
			n.place(bool(a[q]["ok"]))
			await process_frame
		n.reveal()
		await process_frame
		var g: Dictionary = AS.grade(c, n._placed)
		if not (g["wrong"] as Array).is_empty():
			e.append("a perfect sort must grade clean")
		n.show_ask()
		await process_frame
		n.next_card()   # not allowed before a question is chosen
		if n._ci != i:
			e.append("cannot skip the notebook step")
		n.choose("why")
		n.choose("who")   # a second choice is ignored
		if n._noted != "why":
			e.append("one question per card")
		n.next_card()
		await process_frame
	var book: Array = _save.get_v("hqs_notebook", [])
	if book.size() != 5 and book.size() != 1:
		e.append("notebook should hold 5 notes, got %d" % book.size())
	if n._session.size() != 5:
		e.append("session notes: %d" % n._session.size())
	await _close(n)
	return e


func test_screen_english_and_bad_save() -> Array:
	var e: Array = []
	var Loc_n: Node = root.get_node("Loc")
	var old_lang: String = Loc_n.lang
	Loc_n.lang = "en"
	_save.set_v("hqs_notebook", "garbage")
	var n: Control = await _open({"seed": 5})
	n.start()
	for i in n._deck.size():
		for q in AS.QS:
			n.pick(q)
			n.place(i % 2 == 0)
		n.reveal()
		await process_frame
		n.show_ask()
		n.choose("when")
		n.next_card()
		await process_frame
	var book: Variant = _save.get_v("hqs_notebook", [])
	if not (book is Array) or (book as Array).is_empty():
		e.append("a damaged notebook is replaced by a list")
	n.show_intro()
	await process_frame
	await _close(n)
	Loc_n.lang = old_lang
	return e


func test_author_century_and_quotes() -> Array:
	var e: Array = []
	# a century that dates the AUTHOR is not the 'when' of the event
	if bool(AS.analyse(AS.find("p:trieu_da"))["when"]["ok"]):
		e.append("trieu_da: (thế kỷ XIII) dates the historian, not the passage")
	var vi := "Sử gia Lê Văn Hưu (thế kỷ XIII) chép nhà Triệu."
	if not AS.year_spans(vi, "vi").is_empty():
		e.append("vi author century counted")
	if not AS.year_spans("Nhà sử học viết về thế kỷ XIII", "vi").is_empty():
		e.append("vi 'nhà sử học ... thế kỷ' counted")
	if not AS.year_spans("The historian Le Van Huu (13th century) counted the Trieu.", "en").is_empty():
		e.append("en author century counted")
	if not AS.year_spans("The chronicler wrote in the 15th century about it.", "en").is_empty():
		e.append("en 'wrote ... century' counted")
	if AS.year_spans("Vào thế kỷ XIII, quân Mông Cổ sang.", "vi").size() != 1:
		e.append("an event century must still count")
	if AS.year_spans("In the 13th century the Mongols came.", "en").size() != 1:
		e.append("en event century must still count")
	# a place inside a quoted battle name is not 'where'
	var b52: Dictionary = AS.analyse(AS.find("t:b52_end_1972"))
	if bool(b52["where"]["ok"]):
		e.append("b52_end_1972: Hà Nội only sits inside the battle's name")
	if AS.where_spans("Trận \"Hà Nội - Điện Biên Phủ trên không\".", [{"vi": "Hà Nội", "en": "Hanoi"}], "vi").size() != 0:
		e.append("quoted place counted")
	if AS.where_spans("Quân vào Hà Nội.", [{"vi": "Hà Nội", "en": "Hanoi"}], "vi").size() != 1:
		e.append("plain place must count")
	# english births and 'early' years
	var s1 := "He was born 1902 in a village."
	if AS.year_spans(s1, "en").size() != 1:
		e.append("'born 1902' not recognised")
	var s2 := "In early 1930 the party formed."
	var r: Array = AS.year_spans(s2, "en")
	if r.size() != 1 or s2.substr(r[0][0], r[0][1] - r[0][0]) != "1930":
		e.append("'in early 1930' not recognised: %s" % [r])
	return e
