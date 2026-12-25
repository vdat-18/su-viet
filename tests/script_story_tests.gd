extends SceneTree
## Headless tests for "Chu cua nguoi Viet" (src/core/script_story.gd, src/ui/script_story.gd, src/data/script_story.json,
## src/data/ui/script_story.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/script_story_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var SS: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var Loc: Node


func _initialize() -> void:
	await process_frame
	SS = load("res://src/core/script_story.gd")
	_save = root.get_node("Save")
	Loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_script_story_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_nom_data, test_facts_data, test_accuracy_rules, test_nom_check, test_sorter_data, test_sorter_check,
		test_order, test_pages, test_state, test_ui_keys, test_screen_hub, test_screen_walk, test_screen_wrong,
		test_screen_order, test_glyph_guard, test_deterministic, test_review_fixes,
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


func _nonempty_bi(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")) != "" and str(d.get("en", "")) != ""


func test_nom_data() -> Array:
	var e: Array = []
	var n: int = SS.nom_entries().size()
	if n < 6 or n > 8:
		e.append("Nom entries must be 6-8, got %d" % n)
	var ids := {}
	for en in SS.nom_entries():
		var id := str(en["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		if (en["parts"] as Array).size() < 2:
			e.append("%s: needs parts" % id)
		var roles := {}
		for p in en["parts"]:
			roles[str(p["role"])] = true
			if str(p["glyph"]) == "" or str(p["reading"]) == "" or not _nonempty_bi(p["gloss"]) or not _nonempty_bi(p["mean"]):
				e.append("%s: part incomplete" % id)
		if not (roles.has("sound") and roles.has("meaning")):
			e.append("%s: needs one sound and one meaning part" % id)
		if (en["source"] as Array).is_empty() or str(en["source"][0]) == "":
			e.append("%s: no source" % id)
		if not SS.LABELS.has(str(en["label"])):
			e.append("%s: bad label" % id)
		if not ["high", "medium", "low"].has(str(en["confidence"])):
			e.append("%s: bad confidence" % id)
		if (en["decoys"] as Array).size() < 2:
			e.append("%s: needs 2 decoys" % id)
		if not _nonempty_bi(en["note"]) or not _nonempty_bi(en["meaning"]):
			e.append("%s: note/meaning" % id)
		# decoys must not read like the sound part or repeat a part glyph
		var seen := {}
		for p in en["parts"]:
			seen[str(p["glyph"])] = str(p["reading"])
		for d in en["decoys"]:
			if seen.has(str(d["glyph"])):
				e.append("%s: decoy repeats a part glyph" % id)
			for p in en["parts"]:
				if str(p["role"]) == "sound" and str(d["reading"]) == str(p["reading"]):
					e.append("%s: decoy has the same reading as the sound part" % id)
	return e


func test_facts_data() -> Array:
	var e: Array = []
	for f in SS.facts():
		var id := str(f["id"])
		if (f["source"] as Array).is_empty():
			e.append("%s: no source" % id)
		if not SS.LABELS.has(str(f["label"])):
			e.append("%s: bad label" % id)
		if not _nonempty_bi(f["text"]):
			e.append("%s: text" % id)
		if not SS.ROOMS.has(str(f["room"])):
			e.append("%s: bad room" % id)
	for r in ["han", "nom", "quocngu", "thennow"]:
		if SS.facts(r).is_empty():
			e.append("room without facts: " + r)
	return e


## Accuracy rules: quoc ngu is collective, Han Thuyen is a labelled legend, disputed items carry a warning label.
func test_accuracy_rules() -> Array:
	var e: Array = []
	var qn2: Dictionary = SS.fact("qn_2")
	var t := str(qn2["text"]["en"])
	for name in ["Pina", "Amaral", "Barbosa", "Rhodes", "Vietnamese assistants"]:
		if not t.contains(name):
			e.append("qn_2 must name %s" % name)
	if not str(qn2["text"]["vi"]).contains("tập thể"):
		e.append("qn_2 vi must say collective")
	# no fact credits Rhodes alone with inventing the script
	for f in SS.facts():
		var en := str(f["text"]["en"]).to_lower()
		if en.contains("invented quoc ngu") or en.contains("rhodes invented"):
			e.append("%s credits one person" % f["id"])
	var th: Dictionary = SS.fact("nom_3")
	if str(th["label"]) != "legend":
		e.append("Han Thuyen fact must be labelled legend")
	if not str(th["text"]["en"]).contains("legend"):
		e.append("Han Thuyen text must say legend")
	if str(SS.fact("nom_2")["label"]) != "disputed":
		e.append("Nom origin date must be disputed")
	if str(SS.fact("tn_1")["label"]) != "reconstruction" or str(SS.proverb()["label"]) != "reconstruction":
		e.append("proverb forms must be flagged as reconstruction")
	for f in SS.facts():
		var txt := str(f["text"]["en"]).to_lower()
		if (txt.contains("disputed") or txt.contains("legend")) and not SS.is_uncertain(str(f["label"])) and str(f["id"]) != "qn_7":
			e.append("%s mentions a dispute but is labelled true" % f["id"])
	for en in SS.sorter_items():
		if str(en["label"]) == "disputed" and not SS.is_uncertain(str(en["label"])):
			e.append("sorter disputed label")
	return e


func test_nom_check() -> Array:
	var e: Array = []
	for en in SS.nom_entries():
		var id := str(en["id"])
		for seed in [1, 2, 3]:
			var tiles: Array = SS.nom_tiles(id, seed)
			if tiles.size() != 4:
				e.append("%s: 4 tiles expected" % id)
				continue
			var si := -1
			var mi := -1
			for i in 4:
				if str(tiles[i]["role"]) == "sound":
					si = i
				elif str(tiles[i]["role"]) == "meaning":
					mi = i
			var r: Dictionary = SS.check_nom(id, si, mi, seed)
			if int(r["point"]) != 1 or not r["sound_ok"] or not r["meaning_ok"]:
				e.append("%s: right pair must score" % id)
			var sw: Dictionary = SS.check_nom(id, mi, si, seed)   # swapped roles
			if int(sw["point"]) != 0:
				e.append("%s: swapped roles must not score" % id)
			for i in 4:
				for j in 4:
					var x: Dictionary = SS.check_nom(id, i, j, seed)
					var want := 1 if (i == si and j == mi) else 0
					if int(x["point"]) != want:
						e.append("%s: point %d,%d" % [id, i, j])
	if int(SS.check_nom("nom_ba", 9, 0, 1)["point"]) != 0 or int(SS.check_nom("nope", 0, 1, 1)["point"]) != 0:
		e.append("out of range / unknown id must score 0")
	return e


func test_sorter_data() -> Array:
	var e: Array = []
	var answers := {}
	for it in SS.sorter_items():
		var id := str(it["id"])
		var a := str(it["answer"])
		answers[a] = true
		if not SS.SCRIPTS.has(a):
			e.append("%s: bad answer" % id)
		if not _nonempty_bi(it["text"]) or not _nonempty_bi(it["why"]):
			e.append("%s: text/why" % id)
		for s in SS.SCRIPTS:
			if s != a and not _nonempty_bi(it["wrong"].get(s, {})):
				e.append("%s: missing wrong-answer explanation for %s" % [id, s])
		if (it["source"] as Array).is_empty() or not SS.LABELS.has(str(it["label"])):
			e.append("%s: source/label" % id)
	if answers.size() != 3:
		e.append("every script must be the answer of some item")
	var texts := ""
	for it in SS.sorter_items():
		texts += str(it["text"]["en"]).to_lower()
	for k in ["decree", "poem", "newspaper"]:
		if not texts.contains(k) and not (k == "poem" and texts.contains("tale of kieu")):
			e.append("sorter must include a " + k)
	return e


func test_sorter_check() -> Array:
	var e: Array = []
	var total := 0
	for it in SS.sorter_items():
		var id := str(it["id"])
		for s in SS.SCRIPTS:
			var r: Dictionary = SS.check_sorter(id, s)
			if s == str(it["answer"]):
				total += int(r["point"])
				if not r["ok"]:
					e.append("%s: right answer rejected" % id)
			else:
				if r["ok"] or int(r["point"]) != 0:
					e.append("%s: wrong answer scored" % id)
				if (r["wrong"] as Dictionary).is_empty():
					e.append("%s: no explanation for %s" % [id, s])
	if total != SS.sorter_items().size():
		e.append("each item must score exactly once")
	if SS.check_sorter("s_chieu", "xx")["ok"]:
		e.append("unknown script must not score")
	return e


func test_order() -> Array:
	var e: Array = []
	for st in SS.STEPS:
		var tiles: Array = SS.order_tiles(st)
		if tiles.size() != 4:
			e.append("step %s needs 4 tiles" % st)
		for seed in range(1, 12):
			var o: Array = SS.order_shuffle(st, seed)
			var sorted := o.duplicate()
			sorted.sort()
			if sorted != [0, 1, 2, 3]:
				e.append("shuffle is not a permutation")
			if o == [0, 1, 2, 3]:
				e.append("shuffle already sorted (seed %d)" % seed)
		var taken: Array = []
		if SS.order_ok(st, taken, 1):
			e.append("first tap must be tile 0")
		for i in 4:
			if not SS.order_ok(st, taken, i):
				e.append("tile %d should be next" % i)
			taken.append(i)
		if not SS.order_done(st, taken) or SS.order_ok(st, taken, 0):
			e.append("finished step")
	var tn: Array = SS.order_tiles("qn")
	if str(tn[0]["label"]) != "uống" or str(tn[3]["label"]) != "nguồn":
		e.append("quoc ngu tiles must spell the proverb")
	return e


func test_pages() -> Array:
	var e: Array = []
	var nom: Array = SS.pages("nom", 1)
	var kinds := {}
	for p in nom:
		kinds[str(p["kind"])] = int(kinds.get(str(p["kind"]), 0)) + 1
	if int(kinds.get("nom", 0)) != SS.nom_entries().size():
		e.append("Nom room must hold every puzzle")
	if int(kinds.get("fact", 0)) != SS.facts("nom").size():
		e.append("Nom room must hold every fact")
	if str(nom[0]["kind"]) != "fact":
		e.append("a fact must come first")
	if SS.pages("sorter", 3).size() != SS.sorter_items().size():
		e.append("sorter pages")
	var tn: Array = SS.pages("thennow", 1)
	var ord := 0
	for p in tn:
		if str(p["kind"]) == "order":
			ord += 1
	if ord != 3:
		e.append("then-and-now needs 3 ordering steps")
	for r in SS.ROOMS:
		if SS.pages(r, 1).is_empty():
			e.append("empty room " + r)
	return e


func test_state() -> Array:
	var e: Array = []
	var s: Dictionary = SS.new_state()
	if SS.finished(s):
		e.append("new state is finished")
	SS.award(s, 1)
	SS.award(s, 0)
	SS.award(s, -3)
	if int(s["score"]) != 1:
		e.append("award only counts positive points")
	SS.stamp(s, "han")
	SS.stamp(s, "han")
	SS.stamp(s, "bogus")
	if (s["stamps"] as Array).size() != 1 or not SS.has_stamp(s, "han"):
		e.append("stamps")
	for r in SS.ROOMS:
		SS.stamp(s, r)
	if not SS.finished(s):
		e.append("finished after all stamps")
	if SS.max_score() != SS.nom_entries().size() + SS.sorter_items().size():
		e.append("max score")
	if not SS.playable():
		e.append("playable")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/script_story.json"))
	for k in d:
		if not str(k).begins_with("scr__"):
			e.append("key without scr__ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/script_story.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(scr__[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for r in SS.ROOMS:
		for k in ["scr__room_" + r, "scr__room_%s_d" % r]:
			if not d.has(k):
				e.append("missing " + k)
	for l in SS.LABELS:
		if not d.has("scr__label_" + l):
			e.append("missing label text " + l)
	for l in SS.UNCERTAIN:
		if not d.has("scr__uncertain_" + l):
			e.append("missing warning text " + l)
	for s in SS.SCRIPTS:
		if not d.has("scr__script_" + s):
			e.append("missing script name " + s)
	for s in SS.STEPS:
		for pre in ["scr__tn_h_", "scr__tn_ask_", "scr__tn_full_"]:
			if not d.has(pre + s):
				e.append("missing " + pre + s)
	for c in ["high", "medium", "low"]:
		if not d.has("scr__conf_" + c):
			e.append("missing conf " + c)
	for k in ["scr__btn", "scr__title", "scr__menu_title", "scr__blurb", "scr__draft"]:
		if not d.has(k):
			e.append("missing " + k)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/script_story.gd")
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
		if c is Button and not load("res://src/ui/ui.gd").is_back(c):
			out.append(c)
		out.append_array(_buttons(c))
	return out


func _texts(n: Node) -> Array:
	var out: Array = []
	if n is Label:
		out.append((n as Label).text)
	elif n is Button:
		out.append((n as Button).text)
	for c in n.get_children():
		out.append_array(_texts(c))
	return out


func test_screen_hub() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 3})
	var bs := _buttons(n)
	var rooms := 0
	for b in bs:
		if (b as Button).text.contains(Loc.t("scr__room_han")) or (b as Button).text.contains(Loc.t("scr__room_sorter")):
			rooms += 1
		if (b as Button).custom_minimum_size.y < 56.0:
			e.append("small touch target: %s" % (b as Button).text)
	if rooms < 2:
		e.append("hub must list the rooms")
	var all := " ".join(PackedStringArray(_texts(n)))
	if not all.contains(Loc.t("scr__draft")):
		e.append("draft flag must be shown on the hub")
	if not n.platform_idle():
		e.append("static screen must report idle")
	await _close(n)
	return e


## Walk every room answering everything right: full score, five stamps, saved.
func test_screen_walk() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 5})
	for r in SS.ROOMS:
		n.open_room(r)
		await process_frame
		var guard := 0
		while n._pi < n._pages.size() and guard < 60:
			guard += 1
			var pg: Dictionary = n._pages[n._pi]
			var kind := str(pg["kind"])
			if kind == "nom":
				var tiles: Array = SS.nom_tiles(str(pg["id"]), n._seed)
				var si := 0
				var mi := 0
				for i in tiles.size():
					if str(tiles[i]["role"]) == "sound":
						si = i
					elif str(tiles[i]["role"]) == "meaning":
						mi = i
				n.answer_nom(str(pg["id"]), si, mi)
			elif kind == "order":
				for k in 4:
					n.tap_order(str(pg["id"]), k)
			elif kind == "sorter":
				n.answer_sorter(str(pg["id"]), str(SS.sorter_item(str(pg["id"]))["answer"]))
			await process_frame
			var before: int = n._pi
			n._next()
			await process_frame
			if r != "sorter" and n._pi == before and before < n._pages.size():
				pass
			if before + 1 >= n._pages.size() and n._pi >= n._pages.size():
				break
	if int(n._state["score"]) != SS.max_score():
		e.append("score %d, want %d" % [n._state["score"], SS.max_score()])
	if not SS.finished(n._state):
		e.append("all rooms must be stamped")
	var st: Variant = _save.get_v("scr_stamps", [])
	if not (st is Array) or (st as Array).size() != SS.ROOMS.size():
		e.append("stamps not saved")
	if int(_save.get_v("scr_best", 0)) != SS.max_score():
		e.append("best score not saved")
	await _close(n)
	return e


func test_screen_wrong() -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	var n: Control = await _open({"seed": 7, "room": "nom"})
	var idx := 0
	while str(n._pages[idx]["kind"]) != "nom":
		idx += 1
	n._pi = idx
	n._render()
	await process_frame
	var id := str(n._pages[idx]["id"])
	var tiles: Array = SS.nom_tiles(id, n._seed)
	var sound := 0
	var meaning := 0
	for i in 4:
		if str(tiles[i]["role"]) == "sound":
			sound = i
		if str(tiles[i]["role"]) == "meaning":
			meaning = i
	# a swapped answer scores nothing and shows the explanation with its label and source
	n.answer_nom(id, meaning, sound)
	await process_frame
	if int(n._state["score"]) != 0:
		e.append("swapped parts must not score")
	var all := " ".join(PackedStringArray(_texts(n)))
	if not all.contains(Loc.t("scr__src")):
		e.append("explanation must show sources")
	n.answer_nom(id, sound, meaning)   # a second answer is ignored
	if int(n._state["score"]) != 0:
		e.append("a second answer must be ignored")
	n.open_room("sorter")
	await process_frame
	var sid := str(n._pages[0]["id"])
	var right := str(SS.sorter_item(sid)["answer"])
	var wrong := "han" if right != "han" else "nom"
	n.answer_sorter(sid, wrong)
	await process_frame
	var t2 := " ".join(PackedStringArray(_texts(n)))
	if not t2.contains(Loc.pick(SS.sorter_item(sid)["wrong"][wrong])):
		e.append("wrong sorter answer must show its explanation")
	if int(n._state["score"]) != 0:
		e.append("wrong sorter answer scored")
	await _close(n)
	return e


func test_screen_order() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 2, "room": "thennow"})
	var idx := 0
	while str(n._pages[idx]["kind"]) != "order":
		idx += 1
	n._pi = idx
	n._render()
	await process_frame
	var step := str(n._pages[idx]["id"])
	if n.tap_order(step, 2):
		e.append("tile 2 cannot be first")
	if not n.tap_order(step, 0):
		e.append("tile 0 first")
	if n._taken != [0]:
		e.append("wrong tap must not change progress")
	for i in [1, 2, 3]:
		n.tap_order(step, i)
	await process_frame
	var all := " ".join(PackedStringArray(_texts(n)))
	if not all.contains(Loc.t("scr__tn_done")):
		e.append("done message")
	if not all.contains(Loc.t("scr__label_reconstruction")):
		e.append("reconstruction label must show")
	await _close(n)
	return e


func test_glyph_guard() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 1})
	if n.glyph_ok(""):
		e.append("empty is not a glyph")
	# whatever the font offers, a tile never shows a character the font lacks
	n.open_room("nom")
	for i in n._pages.size():
		var pg: Dictionary = n._pages[i]
		if str(pg["kind"]) != "nom":
			continue
		n._pi = i
		n._render()
		await process_frame
		var f := n.get_theme_default_font()
		for t in _texts(n):
			for ch in str(t):
				var code: int = ch.unicode_at(0)
				if code >= 0x2E80 and f != null and not f.has_char(code):
					e.append("a glyph the font lacks is shown: U+%X" % code)
	await _close(n)
	return e


func test_deterministic() -> Array:
	var e: Array = []
	if SS.nom_tiles("nom_ba", 4) != SS.nom_tiles("nom_ba", 4) or SS.sorter_order(9) != SS.sorter_order(9):
		e.append("same seed, same order")
	var diff := false
	for s in range(1, 10):
		if SS.sorter_order(s) != SS.sorter_order(s + 1):
			diff = true
	if not diff:
		e.append("seeds must change the sorter order")
	return e


## Review fixes: score counted once per page, no answer leak, unverified Nom labels, tap lock, visible wrong-tap message.
func test_review_fixes() -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	var s: Dictionary = SS.new_state()
	SS.award(s, 1, "nom:nom_ba")
	SS.award(s, 1, "nom:nom_ba")
	if int(s["score"]) != 1:
		e.append("a page must score once")
	for en in SS.nom_entries():
		if str(en["label"]) == "true":
			e.append("%s: unsourced Nom entry must not be labelled true" % en["id"])
		for src in en["source"]:
			if str(src).contains("chua mo") or str(src).contains("chưa mở"):
				e.append("developer note visible in source of %s" % en["id"])
	if not SS.is_uncertain("unverified"):
		e.append("unverified must warn")
	var han2: String = str(SS.fact("han_2")["text"]["vi"])
	if han2.contains("1075 mở khoa thi") and han2.contains("Từ đó chữ Hán là con đường làm quan: thi Hương"):
		e.append("han_2 anachronism")
	var n: Control = await _open({"seed": 3, "room": "thennow"})
	var idx := 0
	while str(n._pages[idx]["kind"]) != "order":
		idx += 1
	n._pi = idx
	n._render()
	await process_frame
	if not n._locked():
		e.append("a page change must lock taps")
	var step := str(n._pages[idx]["id"])
	n._lock_until = 0
	n.tap_order(step, 2)
	await process_frame
	var tx := _texts(n)
	var fb_i := -1
	var tile_i := -1
	for i in tx.size():
		if str(tx[i]).contains(Loc.t("scr__tn_no")):
			fb_i = i
		if tile_i < 0 and str(tx[i]).contains("\n") :
			tile_i = i
	if fb_i < 0:
		e.append("wrong tap message missing")
	elif tile_i >= 0 and fb_i > tile_i:
		e.append("wrong tap message must sit above the tiles")
	# replaying a stamped room never lifts the score above the maximum
	var m: Control = await _open({"seed": 5})
	for round in 2:
		m.open_room("sorter")
		for pg in m._pages:
			m.answer_sorter(str(pg["id"]), str(SS.sorter_item(str(pg["id"]))["answer"]))
			m._answered = false
	if int(m._state["score"]) > SS.max_score() or int(m._state["score"]) != SS.sorter_items().size():
		e.append("replay score %d" % int(m._state["score"]))
	m._pi = m._pages.size() - 1
	m._room_done()
	if int(_save.get_v("scr_best", 0)) > SS.max_score():
		e.append("best above max")
	await _close(m)
	await _close(n)
	# relaunch restores the score with the stamps
	var r: Control = await _open({"seed": 5})
	if int(r._state["score"]) != SS.sorter_items().size():
		e.append("score must be restored on relaunch")
	await _close(r)
	return e
