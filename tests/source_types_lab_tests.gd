extends SceneTree
## Headless tests for "Phong tu lieu" (src/core/source_types_lab.gd, src/ui/source_types_lab.gd, src/data/ui/source_types_lab.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/source_types_lab_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).
## The UI is instantiated directly (the route is registered by the lead), so no scene change is needed.

var STL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	STL = load("res://src/core/source_types_lab.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_source_types_lab_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_cards_complete, test_unique_ids, test_every_bin_used, test_labels_and_flags, test_years_after, test_gap_class,
		test_deck, test_checks, test_ladder_data, test_ladder_scoring, test_stars, test_ui_keys, test_ui_full_run,
		test_ui_hotseat, test_ui_wrong_bin, test_touch_targets,
		test_no_answer_leaks, test_toanthu_claims, test_modern_and_approx, test_validation, test_ui_layout_and_guards,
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


func _bi(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")) != "" and str(d.get("en", "")) != ""


func test_cards_complete() -> Array:
	var e: Array = []
	var ids: Array = STL.all_ids()
	if ids.size() < 10 or ids.size() > 12:
		e.append("want 10-12 cards, have %d" % ids.size())
	for id in ids:
		var c: Dictionary = STL.card(id)
		if str(c.get("source", "")) == "":
			e.append("%s has no source" % id)
		if not STL.LABELS.has(str(c.get("confidence", ""))):
			e.append("%s has a bad confidence label" % id)
		for k in ["name", "text", "maker", "date_made", "event", "can_prove", "cannot_prove", "trap_prove", "trap_prove2", "over_claim", "also_true", "trap_cannot", "because"]:
			if not _bi(c.get(k)):
				e.append("%s: field %s is not bilingual" % [id, k])
		if not c.has("made_year") or not c.has("event_year"):
			e.append("%s lacks made_year / event_year (null is allowed)" % id)
		# the four texts of the 3-question check must differ, or two options would be the same
		var s := {}
		for k in ["can_prove", "cannot_prove", "trap_prove", "trap_prove2", "over_claim", "also_true", "trap_cannot"]:
			s[str(c[k]["en"])] = true
		if s.size() != 7:
			e.append("%s: check texts repeat" % id)
	return e


func test_unique_ids() -> Array:
	var e: Array = []
	var seen := {}
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STL.DATA_PATH))
	for c in raw["cards"]:
		if seen.has(c["id"]):
			e.append("duplicate id %s" % c["id"])
		seen[c["id"]] = true
	return e


func test_every_bin_used() -> Array:
	var e: Array = []
	for b in STL.BINS:
		if STL.ids_of_type(b).is_empty():
			e.append("bin %s has no card" % b)
	for id in STL.all_ids():
		if not STL.BINS.has(str(STL.card(id)["type"])):
			e.append("%s has an unknown type" % id)
	return e


func test_labels_and_flags() -> Array:
	var e: Array = []
	for id in STL.all_ids():
		var c: Dictionary = STL.card(id)
		# a modern picture is never period evidence: it is flagged, and it is a picture
		if bool(c["modern"]) and str(c["type"]) != "pictorial":
			e.append("%s is modern but not pictorial" % id)
		if str(c["type"]) == "pictorial" and not bool(c["modern"]):
			e.append("%s is a picture that is not flagged as a modern reconstruction" % id)
		if bool(c["modern"]) and str(c["confidence"]) == "true":
			e.append("%s is a modern reconstruction labelled plain true" % id)
		# anything the game invented carries the fiction label
		if str(c["maker"]["en"]).begins_with("Invented") and str(c["confidence"]) != "fiction":
			e.append("%s is invented but not labelled fiction" % id)
		# a written source made after the event says it is a later account (the UI computes this line)
		if str(c["type"]) == "written" and c["made_year"] != null and c["event_year"] != null:
			if int(c["made_year"]) <= int(c["event_year"]):
				e.append("%s written source dated before its event" % id)
	# legends are oral; the chronicle that wrote them is written and later than the telling
	if str(STL.card("legend_crossbow")["type"]) != "oral" or str(STL.card("toanthu_coloa")["type"]) != "written":
		e.append("legend must be oral and its chronicle written")
	if int(STL.card("toanthu_coloa")["made_year"]) != 1479:
		e.append("Toan thu must be dated 1479")
	if not str(STL.card("toanthu_coloa")["date_made"]["en"]).contains("1479 and later"):
		e.append("Toan thu date text must say 'compiled 1479 and later'")
	return e


func test_years_after() -> Array:
	var e: Array = []
	var cases := [[938, 1084, 146], [-179, -91, 88], [-179, 1479, 1657], [-1, 1, 1], [1288, 1288, 0], [1288, 2000, 712]]
	for c in cases:
		var got: int = STL.years_after(int(c[0]), int(c[1]))
		if got != int(c[2]):
			e.append("years_after(%d, %d) = %d, want %d" % [c[0], c[1], got, c[2]])
	return e


func test_gap_class() -> Array:
	var e: Array = []
	var want := {"shiji": "close", "linhnam": "much_later", "toanthu_coloa": "much_later", "legend_crossbow": "undated",
		"coloa_dig": "undated", "stake_fields": "close", "toanthu_1288": "later", "tutri": "later", "toanthu_938": "later",
		"nam_quoc": "undated", "modern_map": "later", "dongson_letter": "undated"}
	for id in want:
		var got: String = STL.gap_class(STL.card(id))
		if got != want[id]:
			e.append("%s gap class %s, want %s" % [id, got, want[id]])
	return e


func test_deck() -> Array:
	var e: Array = []
	for seed in [1, 2, 3, 17, 99, 12345]:
		var d: Array = STL.make_deck(seed)
		if d.size() != STL.DECK_LEN:
			e.append("seed %d deck size %d" % [seed, d.size()])
		var types := {}
		var uniq := {}
		for id in d:
			types[str(STL.card(id)["type"])] = true
			uniq[id] = true
		if types.size() != STL.BINS.size():
			e.append("seed %d deck misses a bin" % seed)
		if uniq.size() != d.size():
			e.append("seed %d deck repeats a card" % seed)
		if STL.make_deck(seed) != d:
			e.append("seed %d deck not deterministic" % seed)
		var ck: Array = STL.pick_checks(d, seed)
		if ck.size() != STL.CHECKS:
			e.append("seed %d wants %d checks, got %d" % [seed, STL.CHECKS, ck.size()])
		for id in ck:
			if not d.has(id):
				e.append("check card not in deck")
	for id in STL.all_ids():
		var t := str(STL.card(id)["type"])
		if not STL.bin_ok(id, t):
			e.append("%s is not ok in its own bin" % id)
		for b in STL.BINS:
			if b != t and STL.bin_ok(id, b):
				e.append("%s ok in the wrong bin %s" % [id, b])
	return e


func test_checks() -> Array:
	var e: Array = []
	for id in STL.all_ids():
		var chk: Dictionary = STL.make_check(id, 5)
		var qs: Array = chk["qs"]
		if qs.size() != 3:
			e.append("%s: %d questions" % [id, qs.size()])
			continue
		var right: Array = []
		var wrong: Array = []
		for q in qs:
			var n: int = (q["options"] as Array).size()
			if int(q["answer"]) < 0 or int(q["answer"]) >= n:
				e.append("%s: answer index out of range" % id)
			right.append(int(q["answer"]))
			wrong.append((int(q["answer"]) + 1) % n)
		if STL.score_check(chk, right) != 3:
			e.append("%s: perfect answers do not score 3" % id)
		if STL.score_check(chk, wrong) != 0:
			e.append("%s: wrong answers score" % id)
		if STL.score_check(chk, [right[0]]) != 1:
			e.append("%s: partial answers" % id)
		# q2 right option is can_prove, q3 right option is cannot_prove
		var c: Dictionary = STL.card(id)
		if str(qs[1]["options"][int(qs[1]["answer"])]["text"]["en"]) != str(c["can_prove"]["en"]):
			e.append("%s: q2 right option is not can_prove" % id)
		if str(qs[2]["options"][int(qs[2]["answer"])]["text"]["en"]) != str(c["over_claim"]["en"]):
			e.append("%s: q3 right option is not over_claim" % id)
		# q1 answer is the computed gap class
		if str(qs[0]["options"][int(qs[0]["answer"])]["key"]) != STL.gap_class(c):
			e.append("%s: q1 answer is not the gap class" % id)
		# the three options of q2 / q3 are different
		for qi in [1, 2]:
			var seen := {}
			for o in qs[qi]["options"]:
				seen[str(o["text"]["en"])] = true
			if seen.size() != 3:
				e.append("%s: q%d options repeat" % [id, qi + 1])
	return e


func test_ladder_data() -> Array:
	var e: Array = []
	var lads: Array = STL.ladders()
	if lads.is_empty():
		e.append("no ladder")
	for lad in lads:
		var cards: Array = lad["cards"]
		if cards.size() != STL.LADDER_LEN:
			e.append("ladder %s has %d cards" % [lad["id"], cards.size()])
		for id in cards:
			if STL.card(id).is_empty():
				e.append("ladder %s names unknown card %s" % [lad["id"], id])
			elif int(STL.card(id)["event_year"] if STL.card(id)["event_year"] != null else -99999) != int(lad["event_year"]):
				e.append("ladder %s: card %s is about another event" % [lad["id"], id])
		var ans: Array = STL.ladder_order(cards, int(lad["event_year"]))
		var prev := -999999
		for id in ans:
			var my: int = int(STL.card(id)["made_year"])
			if my <= prev:
				e.append("ladder %s answer not ordered by date" % lad["id"])
			prev = my
	for seed in [1, 2, 3, 4, 5, 6]:
		var l: Dictionary = STL.make_ladder(seed)
		if l["ids"] == l["answer"]:
			e.append("seed %d: ladder starts already solved" % seed)
		var a: Array = (l["ids"] as Array).duplicate()
		a.sort()
		var b: Array = (l["answer"] as Array).duplicate()
		b.sort()
		if a != b:
			e.append("seed %d: ladder ids differ from the answer" % seed)
	return e


func test_ladder_scoring() -> Array:
	var e: Array = []
	var l: Dictionary = STL.make_ladder(1, 0)
	var ans: Array = l["answer"]
	if STL.score_ladder(ans, ans) != 3:
		e.append("right order must score 3")
	var rev := ans.duplicate()
	rev.reverse()
	if STL.score_ladder(rev, ans) != 1:   # the middle card stays
		e.append("reversed order must score 1, got %d" % STL.score_ladder(rev, ans))
	if STL.score_ladder([], ans) != 0:
		e.append("empty placement must score 0")
	return e


func test_stars() -> Array:
	var e: Array = []
	var mx: int = STL.max_points(8, 4)
	if mx != 8 + 12 + 3:
		e.append("max points %d" % mx)
	var cases := [[23, 3], [20, 3], [19, 2], [14, 2], [13, 1], [9, 1], [8, 0], [0, 0]]
	for c in cases:
		var got: int = STL.stars(int(c[0]), mx)
		if got != int(c[1]):
			e.append("stars(%d/%d) = %d, want %d" % [c[0], mx, got, c[1]])
	if STL.stars(5, 0) != 0:
		e.append("stars with max 0")
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/source_types_lab.json"))
	for k in d:
		if not str(k).begins_with("srt__"):
			e.append("key without srt__ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/source_types_lab.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(srt__[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for b in STL.BINS:
		for pre in ["srt__bin_", "srt__bind_"]:
			if not d.has(pre + str(b)):
				e.append("missing " + pre + str(b))
	for k in STL.GAP_CLASSES:
		if not d.has("srt__gk_" + k):
			e.append("missing gap key " + k)
	for k in ["q_when", "q_prove", "q_cannot"]:
		if not d.has("srt__" + k):
			e.append("missing question key " + k)
	for k in ["srt__btn", "srt__title", "srt__menu_title", "srt__blurb", "srt__note"]:
		if not d.has(k):
			e.append("missing " + k)
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/source_types_lab.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func _close(n: Control) -> void:
	n.queue_free()
	await process_frame


## Plays every step correctly; returns [screen, errors] with the result screen showing.
func _play_perfect(n: Control, e: Array) -> void:
	n.start()
	await process_frame
	var guard := 0
	while not n._pool.is_empty() and guard < 30:
		guard += 1
		n.select_card(str(n._pool[0]))
		n.place(str(STL.card(str(n._pool[0]))["type"]))
		await process_frame
		n._after_sort()
		await process_frame
	if n._phase != "check":
		e.append("did not reach the check phase (phase %s)" % n._phase)
		return
	guard = 0
	while n._phase == "check" and guard < 60:
		guard += 1
		var q: Dictionary = (n._chk["qs"] as Array)[n._qi]
		n.answer_q(int(q["answer"]))
		await process_frame
		n._next_q()
		await process_frame
	if n._phase != "ladder":
		e.append("did not reach the ladder (phase %s)" % n._phase)
		return
	n._lad_cur = (n._ladder["answer"] as Array).duplicate()
	n.ladder_submit()
	await process_frame
	n._result()
	await process_frame


func test_ui_full_run() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 7})
	await _play_perfect(n, e)
	if n.total_points() != n.max_points():
		e.append("perfect play scored %d of %d" % [n.total_points(), n.max_points()])
	if STL.stars(n.total_points(), n.max_points()) != 3:
		e.append("perfect play is not 3 stars")
	if n.best_stars() != 3:
		e.append("best stars not saved (%d)" % n.best_stars())
	if int(_save.get_v("srt_runs", 0)) != 1:
		e.append("run counter not 1")
	await _close(n)
	return e


func test_ui_hotseat() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 3, "players": 2})
	await _play_perfect(n, e)
	if n.total_points() != n.max_points():
		e.append("hot-seat perfect play scored %d of %d" % [n.total_points(), n.max_points()])
	if int(n._pts[0]) <= 0 or int(n._pts[1]) <= 0:
		e.append("both players should score: %s" % str(n._pts))
	if n._players != 2:
		e.append("players arg ignored")
	await _close(n)
	return e


func test_ui_wrong_bin() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 11})
	n.start()
	await process_frame
	var id := str(n._pool[0])
	var right := str(STL.card(id)["type"])
	var wrong := "oral" if right != "oral" else "written"
	n.select_card(id)
	n.place(wrong)
	await process_frame
	if n.total_points() != 0:
		e.append("a wrong bin scored")
	if n._fb_ok:
		e.append("wrong bin reported as ok")
	if n._pool.has(id):
		e.append("placed card stays in the pool")
	# a second drop while feedback is showing must be ignored
	var before: int = n._pool.size()
	n.select_card(str(n._pool[0]))
	n.place(right)
	if n._pool.size() != before:
		e.append("placement accepted while feedback is shown")
	# a card that is not in the pool cannot be placed
	n._after_sort()
	n.select_card(id)
	if n._sel != "":
		e.append("a placed card can be selected again")
	await _close(n)
	return e


func _all_buttons(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Button and not load("res://src/ui/ui.gd").is_back(c):
			out.append(c)
		_all_buttons(c, out)


func test_touch_targets() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 5})
	var bs: Array = []
	_all_buttons(n, bs)
	for b in bs:
		if b.custom_minimum_size.y < 56.0:
			e.append("small target on home: %s" % b.text)
	n.start()
	await process_frame
	bs = []
	_all_buttons(n, bs)
	for b in bs:
		if b.custom_minimum_size.y < 56.0:
			e.append("small target in sorting: %s" % b.text)
	if not n.platform_idle():
		e.append("platform_idle should be true")
	await _close(n)
	return e


func _all_labels(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Label:
			out.append((c as Label).text)
		_all_labels(c, out)


func _starts_negative(t: String) -> bool:
	for p in ["It cannot", "It does not", "It is not", "Khong", "Không"]:
		if t.begins_with(p):
			return true
	return false


## Wording must not give the answer away: same form for every option, no shared options between q2 and q3, right is not always the longest.
func test_no_answer_leaks() -> Array:
	var e: Array = []
	var longest2 := 0
	var longest3 := 0
	var n := 0
	for id in STL.all_ids():
		for seed in [1, 2, 3]:
			var qs: Array = STL.make_check(id, seed)["qs"]
			var t2: Array = []
			var t3: Array = []
			for o in qs[1]["options"]:
				t2.append(str(o["text"]["en"]))
			for o in qs[2]["options"]:
				t3.append(str(o["text"]["en"]))
			for t in t2 + t3:
				if _starts_negative(t):
					e.append("%s: option starts with a negation: %s" % [id, t])
			for t in t2:
				if t3.has(t):
					e.append("%s: q2 and q3 share an option" % id)
			var r2 := str(qs[1]["options"][int(qs[1]["answer"])]["text"]["en"]).length()
			var r3 := str(qs[2]["options"][int(qs[2]["answer"])]["text"]["en"]).length()
			var l2 := 0
			var l3 := 0
			for t in t2:
				l2 = maxi(l2, t.length())
			for t in t3:
				l3 = maxi(l3, t.length())
			n += 1
			if r2 >= l2:
				longest2 += 1
			if r3 >= l3:
				longest3 += 1
	if longest2 * 2 > n or longest3 * 2 > n:
		e.append("the right option is the longest too often (q2 %d, q3 %d of %d)" % [longest2, longest3, n])
	# q1 options are shuffled per seed
	var orders := {}
	for seed in range(1, 12):
		var keys: Array = []
		for o in STL.make_check("shiji", seed)["qs"][0]["options"]:
			keys.append(str(o["key"]))
		orders[",".join(keys)] = true
	if orders.size() < 3:
		e.append("q1 options are not shuffled")
	return e


func test_toanthu_claims() -> Array:
	var e: Array = []
	var c: Dictionary = STL.card("toanthu_coloa")
	for k in ["text", "can_prove"]:
		for lang in ["vi", "en"]:
			var t := str(c[k][lang])
			if t.contains("179"):
				e.append("Toan thu %s (%s) states the year 179 as its own date" % [k, lang])
	return e


func test_modern_and_approx() -> Array:
	var e: Array = []
	if str(STL.card("modern_map")["confidence"]) != "reconstruction":
		e.append("modern map must be labelled reconstruction")
	if not bool(STL.card("stake_fields").get("approx", false)):
		e.append("stake_fields is a century date and must be flagged approx")
	var n: Control = await _open({"seed": 2})
	var g: String = n.gap_line(STL.card("modern_map"))
	if g.contains("712") or g.contains("2000"):
		e.append("modern map gap shows a false number: %s" % g)
	await _close(n)
	return e


func test_validation() -> Array:
	var e: Array = []
	if not STL.playable():
		e.append("shipped data must be playable")
	if not STL.make_check("no_such_card", 1).is_empty():
		e.append("unknown card must give an empty check")
	# ladder_order must not crash on an unknown id
	var o: Array = STL.ladder_order(["shiji", "no_such_card"], -179)
	if o.size() != 2:
		e.append("ladder_order dropped a card")
	for lad in STL.ladders():
		for id in lad["cards"]:
			if STL.card(id).get("made_year") == null:
				e.append("ladder card %s has no made_year" % id)
	return e


func test_ui_layout_and_guards() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 9})
	n.start()
	await process_frame
	if n._tap_ok():
		e.append("a freshly built page must ignore taps (double-tap guard)")
	n._lock_until = 0
	if not n._tap_ok():
		e.append("taps must work after the guard time")
	# bins are not inside the scrolling list
	var bs: Array = []
	_all_buttons(n, bs)
	var bin_name: String = str(root.get_node("Loc").t("srt__bin_oral"))
	var found := false
	for b in bs:
		if (b as Button).text == bin_name:
			found = true
			var p: Node = b.get_parent()
			while p != null and p != n:
				if p is ScrollContainer:
					e.append("bins are inside the scroll area")
				p = p.get_parent()
	if not found:
		e.append("bin button not found")
	# tapping a bin with no card gives a hint, scores nothing
	n.place("oral")
	if n._msg == null or n._msg.text == "":
		e.append("no hint when a bin is tapped without a card")
	if n.total_points() != 0:
		e.append("score changed without a card")
	# a cancelled drag does not select a card
	var first := str(n._pool[0])
	var src := FileAccess.get_file_as_string("res://src/ui/source_types_lab.gd")
	var dstart := src.find("func _drag_card")
	var dbody := src.substr(dstart, src.find("func _can_drop_card") - dstart)
	if dbody.contains("_sel ="):
		e.append("_drag_card selects a card (a cancelled drag would leave an invisible selection)")
	# selected card is marked with a symbol, not only a colour
	n.select_card(first)
	await process_frame
	bs = []
	_all_buttons(n, bs)
	var marked := false
	for b in bs:
		if (b as Button).text.begins_with("> "):
			marked = true
	if not marked:
		e.append("selected card has no text marker")
	# no raw data paths on any screen
	var ls: Array = []
	_all_labels(n, ls)
	for t in ls:
		if str(t).contains("two_views") or str(t).contains("docs/research"):
			e.append("developer path shown to the pupil: %s" % t)
	# feedback: a checked card hides its gap line
	var chk_id := str(n._checks[0])
	n._pool.erase(chk_id)
	n._pool.append(chk_id)
	n.select_card(chk_id)
	n.place("oral")
	await process_frame
	ls = []
	_all_labels(n, ls)
	var gl: String = n.gap_line(STL.card(chk_id))
	for t in ls:
		if str(t) == gl and STL.gap_class(STL.card(chk_id)) != "undated":
			e.append("sort feedback leaks the time gap of a checked card")
	await _close(n)
	return e
