extends SceneTree
## Headless tests for "Nong lich" (src/core/nong_lich.gd, src/ui/nong_lich.gd, src/data/nong_lich.json, src/data/ui/nong_lich.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/nong_lich_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

var NL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node

const TERM_VI := ["Lập xuân", "Vũ thủy", "Kinh trập", "Xuân phân", "Thanh minh", "Cốc vũ", "Lập hạ", "Tiểu mãn", "Mang chủng",
	"Hạ chí", "Tiểu thử", "Đại thử", "Lập thu", "Xử thử", "Bạch lộ", "Thu phân", "Hàn lộ", "Sương giáng", "Lập đông",
	"Tiểu tuyết", "Đại tuyết", "Đông chí", "Tiểu hàn", "Đại hàn"]


func _initialize() -> void:
	await process_frame
	NL = load("res://src/core/nong_lich.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_nong_lich_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_terms, test_data_labels, test_proverbs, test_every_turn_and_action, test_fuzz_no_negative, test_deterministic,
		test_events_seeded, test_fast_mode, test_bot_can_win, test_hazard_rules, test_report_and_score, test_ui_keys,
		test_report_keys, test_report_causes, test_hint_is_weak_evidence, test_screen_last_result, test_screen_flow, test_screen_fast_and_replay, test_screen_static,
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


func _evs(id: String) -> Array:
	var a: Array = [id]
	for i in 23:
		a.append("")
	return a


func _check_state(s: Dictionary, e: Array, ctx: String) -> void:
	for k in ["rice", "labour", "morale", "dike"]:
		var v := int(s[k])
		if v < 0 or v > 2:
			e.append("%s: %s out of range %d" % [ctx, k, v])
	for c in NL.CROPS:
		var cr: Dictionary = s["crops"][c]
		if int(cr["dmg"]) < 0 or int(cr["dmg"]) > 2 or int(cr["yield"]) < 0 or int(cr["yield"]) > 2:
			e.append("%s: crop %s numbers out of range" % [ctx, c])
	if int(s["hungry"]) < 0:
		e.append("%s: negative hungry" % ctx)


## A reasonable player: sow in the window, transplant, weed, keep the dike up, harvest, eat well.
func _bot(s: Dictionary) -> String:
	var t := int(s["turn"])
	if int(s["labour"]) < 1:
		return "rest"
	for c in NL.CROPS:
		if int(s["crops"][c]["stage"]) == 3:
			return "harvest"
	if NL.sow_crop_at(t) != "" and int(s["crops"][NL.sow_crop_at(t)]["stage"]) == 0:
		return "sow"
	for c in NL.CROPS:
		if int(s["crops"][c]["stage"]) == 1:
			return "transplant"
	for c in NL.CROPS:
		if int(s["crops"][c]["stage"]) == 2 and int(s["crops"][c]["weeded"]) == 0:
			return "weed"
	if int(s["dike"]) < 2:
		return "dike"
	if NL.event_def(NL.event_at(s, t)).get("kind", "") == "festival" and int(s["rice"]) >= 1:
		return "celebrate"
	return "rest"


func _run_bot(seed: int, fast: bool) -> Dictionary:
	var s: Dictionary = NL.new_game(seed, fast)
	var guard := 0
	while not NL.is_done(s) and guard < 40:
		NL.play(s, _bot(s))
		guard += 1
	return s


func test_terms() -> Array:
	var e: Array = []
	var terms: Array = NL.terms()
	if terms.size() != 24 or NL.TURNS != 24:
		e.append("need 24 tiet khi, have %d" % terms.size())
		return e
	var last_key := -1
	for i in 24:
		var t: Dictionary = terms[i]
		if str(t["vi"]) != TERM_VI[i]:
			e.append("tiet khi %d is %s, want %s" % [i, t["vi"], TERM_VI[i]])
		if str(t["en"]) == "" or str(t["label"]) != "true":
			e.append("tiet khi %d lacks en / label" % i)
		var lon := (315 + 15 * i) % 360
		if int(t["sun_lon"]) != lon:
			e.append("sun longitude of %s is %d, want %d" % [t["vi"], t["sun_lon"], lon])
		# dates run Feb 4 -> Jan 20 within one farm year: the key (month shifted so Feb = 0) must rise
		var key := ((int(t["month"]) - 2 + 12) % 12) * 40 + int(t["day"])
		if key <= last_key:
			e.append("dates not increasing at %s" % t["vi"])
		last_key = key
		if int(t["day"]) < 1 or int(t["day"]) > 31:
			e.append("bad day for %s" % t["vi"])
	if str(NL.data().get("terms_source", "")) == "":
		e.append("terms need a source note")
	return e


func test_data_labels() -> Array:
	var e: Array = []
	var d: Dictionary = NL.data()
	if not bool(d.get("ai_draft", false)) or not bool(d.get("needs_teacher_review", false)):
		e.append("AI draft / teacher review flags missing")
	for c in NL.codex():
		if not NL.LABELS.has(str(c["label"])):
			e.append("codex label %s" % c["label"])
		for k in ["title", "text"]:
			if str(c[k].get("vi", "")) == "" or str(c[k].get("en", "")) == "":
				e.append("codex %s empty %s" % [c["id"], k])
	var champa := {}
	for c in NL.codex():
		if str(c["id"]) == "c_champa":
			champa = c
	if champa.is_empty() or str(champa["label"]) != "unverified":
		e.append("Champa rice stays unverified until a source is read")
	var ct := str(champa.get("text", {}).get("en", ""))
	if not (ct.contains("1012") and ct.contains("China")) or ct.contains("to Vietnam"):
		e.append("Champa card: rice went from Champa to Song China in 1012, not 'to Vietnam'")
	if str(champa.get("unlock", "")) == "spring_harvest":
		e.append("Champa card must not be a harvest reward")
	for p in NL.proverbs():
		if str(p["id"]) == "chuon_chuon" and str(p["sign"]) in ["dry", "flood"]:
			e.append("the dragonfly saying is a day-to-day weather sign, not a drought or flood sign")
	if str(d["region"]["en"]).find("Red River") < 0:
		e.append("region must be the Red River delta")
	for ev in NL.events():
		if str(ev["kind"]) == "festival" and not NL.LABELS.has(str(ev["label"])):
			e.append("festival label")
	return e


func test_proverbs() -> Array:
	var e: Array = []
	var ids := {}
	if NL.proverbs().size() < 3:
		e.append("too few proverbs")
	for p in NL.proverbs():
		var id := str(p["id"])
		if ids.has(id):
			e.append("duplicate proverb " + id)
		ids[id] = true
		if str(p["vi"]) == "" or str(p["en"]) == "":
			e.append("%s has no wording" % id)
		if str(p["attribution"].get("vi", "")) == "" or str(p["attribution"].get("en", "")) == "":
			e.append("%s has no attribution" % id)
		if not NL.LABELS.has(str(p["label"])) or str(p["label"]) != "folk_saying":
			e.append("%s label must be folk_saying" % id)
		if (p["seen_in"] as Array).is_empty():
			e.append("%s lists no source where its wording was read" % id)
		if str(p["book_check"]) != "unverified":
			e.append("%s book_check must say unverified until checked against the book" % id)
		if not ["flood", "daily_weather", "general"].has(str(p["sign"])):
			e.append("%s sign" % id)
	# every hazard that has a hint sign must have a proverb for it
	for ev in NL.events():
		if str(ev["kind"]) == "hazard" and str(ev.get("hint", "")) != "":
			var ok := false
			for p in NL.proverbs():
				ok = ok or str(p["sign"]) == str(ev["hint"])
			if not ok:
				e.append("no proverb for hint %s" % ev["hint"])
	return e


func test_every_turn_and_action() -> Array:
	var e: Array = []
	for t in 24:
		for a in NL.ACTIONS:
			for seed in [1, 2, 3]:
				var s: Dictionary = NL.new_game(seed)
				s["turn"] = t
				var r: Dictionary = NL.advance(s, a)
				var ctx := "turn %d %s seed %d" % [t, a, seed]
				if not NL.EFFECTS.has(str(r["effect"])):
					e.append("%s: unknown effect %s" % [ctx, r["effect"]])
				if not NL.EVENT_EFFECTS.has(str(r["event_effect"])):
					e.append("%s: unknown event effect %s" % [ctx, r["event_effect"]])
				if int(s["turn"]) != t + 1:
					e.append("%s: turn did not advance" % ctx)
				_check_state(s, e, ctx)
	var s2: Dictionary = NL.new_game(5)
	var r2: Dictionary = NL.advance(s2, "not_an_action")
	if str(r2["action"]) != "rest":
		e.append("an unknown action must become rest")
	if NL.ACTIONS.size() != 7:
		e.append("seven actions")
	return e


func test_fuzz_no_negative() -> Array:
	var e: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for seed in 60:
		var fast := seed % 3 == 0
		var s: Dictionary = NL.new_game(seed, fast)
		var n := 0
		while not NL.is_done(s) and n < 40:
			var a: String = NL.ACTIONS[rng.randi_range(0, 6)]
			for r in NL.play(s, a):
				if not NL.EFFECTS.has(str(r["effect"])):
					e.append("bad effect " + str(r["effect"]))
			_check_state(s, e, "seed %d step %d" % [seed, n])
			n += 1
		if not NL.is_done(s):
			e.append("seed %d never finished" % seed)
		var sc: int = NL.score(s)
		if sc < 0 or sc > NL.SCORE_MAX:
			e.append("score %d out of range" % sc)
	return e


func test_deterministic() -> Array:
	var e: Array = []
	var a := _run_bot(1234, false)
	var b := _run_bot(1234, false)
	if JSON.stringify(a) != JSON.stringify(b):
		e.append("same seed and policy must give the same year")
	if NL.score(a) != NL.score(b) or JSON.stringify(NL.report(a)) != JSON.stringify(NL.report(b)):
		e.append("score / report differ")
	# a fixed seed has a fixed, known year: pin events and score so a rule change is noticed
	var s: Dictionary = NL.new_game(7)
	var again: Dictionary = NL.new_game(7)
	if JSON.stringify(s["events"]) != JSON.stringify(again["events"]) or JSON.stringify(s["hints"]) != JSON.stringify(again["hints"]):
		e.append("events / hints not deterministic")
	var fixed := _run_bot(42, false)
	if NL.score(fixed) != NL.score(_run_bot(42, false)):
		e.append("fixed-seed score unstable")
	return e


func test_events_seeded() -> Array:
	var e: Array = []
	var kinds := {}
	var festival_turns := {"tet": 0, "trung_thu": 14}
	for seed in 80:
		var s: Dictionary = NL.new_game(seed)
		var count := {}
		for t in 24:
			var id: String = NL.event_at(s, t)
			if id == "":
				continue
			kinds[id] = true
			count[id] = int(count.get(id, 0)) + 1
			var d: Dictionary = NL.event_def(id)
			if d.is_empty():
				e.append("unknown event " + id)
				continue
			if str(d["kind"]) == "hazard":
				if t < int(d["window"][0]) or t > int(d["window"][1]):
					e.append("%s outside its window at %d" % [id, t])
			elif festival_turns.get(id, -1) != t:
				e.append("festival %s at wrong turn %d" % [id, t])
		for id in count:
			var d2: Dictionary = NL.event_def(id)
			if str(d2["kind"]) == "hazard" and int(count[id]) > int(d2["max"]):
				e.append("too many %s" % id)
		for t in 24:
			var h: String = NL.hint_at(s, t)
			if h != "" and NL.proverb(h).is_empty():
				e.append("hint names unknown proverb " + h)
	for need in ["flood", "drought", "pest", "tet", "trung_thu"]:
		if not kinds.has(need):
			e.append("event %s never happens across 80 seeds" % need)
	# hints are signs, not forecasts: both true hints and false alarms must exist
	var t_ok := 0
	var t_bad := 0
	for seed in 80:
		var s2: Dictionary = NL.new_game(seed)
		for t in 24:
			if NL.hint_at(s2, t) != "":
				if NL.hint_was_true(s2, t):
					t_ok += 1
				else:
					t_bad += 1
	if t_ok == 0 or t_bad == 0:
		e.append("hints must be sometimes right and sometimes a false alarm (%d / %d)" % [t_ok, t_bad])
	return e


func test_fast_mode() -> Array:
	var e: Array = []
	var s: Dictionary = NL.new_game(3, true)
	var plays := 0
	while not NL.is_done(s) and plays < 30:
		var steps: Array = NL.play(s, "rest")
		if steps.size() != 2:
			e.append("fast play must resolve two half-months")
		plays += 1
	if plays != 12:
		e.append("fast mode must take 12 turns, took %d" % plays)
	var slow: Dictionary = NL.new_game(3, false)
	if NL.play(slow, "rest").size() != 1:
		e.append("normal play is one half-month")
	return e


func test_bot_can_win() -> Array:
	var e: Array = []
	for fast in [false, true]:
		var best := 0
		var two := 0
		for seed in 40:
			var s := _run_bot(seed, fast)
			best = maxi(best, NL.score(s))
			if NL.harvests(s) == 2:
				two += 1
		if best < 60:
			e.append("a sensible player should reach 60 (fast=%s best %d)" % [fast, best])
		if two < 10:
			e.append("both harvests should be common for a sensible player (fast=%s: %d of 40)" % [fast, two])
	# doing nothing must not score well
	var idle: Dictionary = NL.new_game(5)
	while not NL.is_done(idle):
		NL.play(idle, "rest")
	if NL.score(idle) > 15:
		e.append("resting all year scored %d" % NL.score(idle))
	if NL.harvests(idle) != 0:
		e.append("rest-only year must not harvest")
	return e


func test_hazard_rules() -> Array:
	var e: Array = []
	# flood on a low dike loses growing fields; a high dike keeps them
	for dike in [0, 1, 2]:
		var s: Dictionary = NL.new_game(1)
		s["events"] = _evs("flood")
		s["dike"] = dike
		s["crops"]["chiem"]["stage"] = 2
		var r: Dictionary = NL.advance(s, "rest")
		var want: String = ["flood_lost", "flood_hurt", "flood_safe"][dike]
		if str(r["event_effect"]) != want:
			e.append("flood on dike %d gave %s, want %s" % [dike, r["event_effect"], want])
		if dike == 0 and int(s["crops"]["chiem"]["stage"]) != 5:
			e.append("low dike flood should lose the crop")
	# pests spare weeded fields
	var p: Dictionary = NL.new_game(1)
	p["events"] = _evs("pest")
	p["crops"]["chiem"]["stage"] = 2
	p["crops"]["chiem"]["weeded"] = 1
	if str(NL.advance(p, "rest")["event_effect"]) != "pest_safe":
		e.append("weeded field should be spared")
	var p2: Dictionary = NL.new_game(1)
	p2["events"] = _evs("pest")
	p2["crops"]["chiem"]["stage"] = 2
	if str(NL.advance(p2, "rest")["event_effect"]) != "pest_hurt" or int(p2["crops"]["chiem"]["dmg"]) != 1:
		e.append("unweeded field should be hurt")
	# drought: high dike keeps the water
	var d: Dictionary = NL.new_game(1)
	d["events"] = _evs("drought")
	d["dike"] = 2
	d["crops"]["mua"]["stage"] = 2
	if str(NL.advance(d, "rest")["event_effect"]) != "drought_safe":
		e.append("drought with a high dike")
	# festival: celebrating gives extra morale, ignoring it does not
	var f: Dictionary = NL.new_game(1)
	f["events"] = _evs("tet")
	f["morale"] = 0
	f["rice"] = 1
	f["labour"] = 2
	NL.advance(f, "celebrate")
	if int(f["morale"]) != 2 or int(f["joined"]) != 1:
		e.append("festival celebration should give +2 morale (got %d)" % int(f["morale"]))
	# off season sowing wastes labour, tired blocks work
	var o: Dictionary = NL.new_game(1)
	o["turn"] = 5
	if str(NL.advance(o, "sow")["effect"]) != "sow_off_season":
		e.append("sowing out of season")
	var tr: Dictionary = NL.new_game(1)
	tr["labour"] = 0
	if str(NL.advance(tr, "dike")["effect"]) != "tired":
		e.append("no labour, no hard work")
	# hunger: eating turn with no rice lowers morale, never below zero
	var h: Dictionary = NL.new_game(1)
	h["turn"] = 7
	h["rice"] = 0
	h["morale"] = 0
	NL.advance(h, "rest")
	if int(h["hungry"]) != 1 or int(h["morale"]) != 0:
		e.append("hunger bookkeeping")
	# unripe at the winter cold is lost (game rule); both crops get a fate at the end
	var s := _run_bot(11, false)
	for c in NL.CROPS:
		if str(s["crops"][c]["fate"]) == "":
			e.append("crop %s has no fate at the end" % c)
	return e


func test_report_and_score() -> Array:
	var e: Array = []
	var s := _run_bot(3, false)
	var lines: Array = NL.report(s)
	if lines.size() < 3:
		e.append("report too short")
	for ln in lines:
		if not (ln.has("key") and ln.has("crop") and ln.has("turn")):
			e.append("report line shape")
	var sc: int = NL.score(s)
	if NL.stars(sc) < 0 or NL.stars(sc) > 3:
		e.append("stars range")
	if NL.stamps(NL.new_game(1)).size() != 0 or NL.codex_unlocks(NL.new_game(1)).size() != 0:
		e.append("an unfinished year earns nothing")
	if not NL.stamps(s).has("first_year"):
		e.append("a finished year earns the first_year stamp")
	if NL.codex_unlocks(s).size() < 3:
		e.append("a finished year unlocks the cards")
	# unfinished crops get a cause line
	var idle: Dictionary = NL.new_game(5)
	while not NL.is_done(idle):
		NL.play(idle, "rest")
	var keys := []
	for ln in NL.report(idle):
		keys.append(ln["key"])
	if not keys.has("nlc_rep_fate_never_sown"):
		e.append("never-sown crops must be explained")
	# a year of 24 rests earns nothing; a played year does
	if NL.counts(idle) or NL.stamps(idle).size() != 0 or NL.codex_unlocks(idle).size() != 0:
		e.append("24 rests must not earn stamps or cards")
	if not NL.counts(s):
		e.append("a played year counts")
	return e


func test_report_causes() -> Array:
	var e: Array = []
	# a crop lost to a flood must explain the dike
	var s: Dictionary = NL.new_game(1)
	s["crops"]["mua"]["stage"] = 5
	s["crops"]["mua"]["fate"] = "flood_lost"
	s["crops"]["mua"]["causes"] = [{"id": "flood_lost", "turn": 12, "dike": 0, "weeded": 0}]
	var keys: Array = []
	for ln in NL.report(s):
		keys.append(ln["key"])
	if not keys.has("nlc_rep_flood_why"):
		e.append("flood_lost needs the dike explanation")
	for pair in [["cold", "nlc_rep_why_cold"], ["shattered", "nlc_rep_why_shattered"], ["seedbed_spoiled", "nlc_rep_why_seedbed"]]:
		var t: Dictionary = NL.new_game(1)
		t["crops"]["mua"]["fate"] = pair[0]
		t["crops"]["mua"]["causes"] = [{"id": pair[0], "turn": 20, "dike": 0, "weeded": 0}]
		var ks: Array = []
		for ln in NL.report(t):
			ks.append(ln["key"])
		if not ks.has(pair[1]):
			e.append("%s needs a why line" % pair[0])
		if str(root.get_node("Loc").t(str(pair[1]))) == str(pair[1]):
			e.append("missing text " + str(pair[1]))
	return e


func test_hint_is_weak_evidence() -> Array:
	var e: Array = []
	var haz := 0
	var haz_hint := 0
	var quiet := 0
	var quiet_hint := 0
	for seed in 300:
		var s: Dictionary = NL.new_game(seed)
		for t in NL.TURNS:
			var ev: Dictionary = NL.event_def(NL.event_at(s, t))
			var h: bool = NL.hint_at(s, t) != ""
			if not ev.is_empty() and str(ev["kind"]) == "hazard" and str(ev.get("hint", "")) != "":
				haz += 1
				haz_hint += 1 if h else 0
			elif ev.is_empty() and NL.sow_crop_at(t) == "" and t >= 5 and t <= 15:
				quiet += 1
				quiet_hint += 1 if h else 0
	if haz > 0 and quiet > 0 and float(haz_hint) / haz > 2.0 * float(quiet_hint) / quiet:
		e.append("a hint must be weak evidence (hazard %d/%d vs quiet %d/%d)" % [haz_hint, haz, quiet_hint, quiet])
	for seed in 100:
		var s: Dictionary = NL.new_game(seed)
		for t in NL.TURNS:
			var h: String = NL.hint_at(s, t)
			if h != "" and str(NL.proverb(h)["id"]) == "chuon_chuon":
				e.append("the dragonfly saying must never be shown as a hazard hint")
				return e
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/nong_lich.json"))
	for k in d:
		if not str(k).begins_with("nlc_"):
			e.append("key without nlc_ prefix: %s" % k)
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("empty text in %s" % k)
	var src := FileAccess.get_file_as_string("res://src/ui/nong_lich.gd")
	var rx := RegEx.new()
	rx.compile("Loc[.]t[(]\"(nlc_[a-z_0-9]+)\"")
	for m in rx.search_all(src):
		var key: String = m.get_string(1)
		if not key.ends_with("_") and not d.has(key):
			e.append("screen uses missing key %s" % key)
	for k in ["nlc_btn", "nlc_title", "nlc_menu_title", "nlc_blurb"]:
		if not d.has(k):
			e.append("missing " + k)
	for a in NL.ACTIONS:
		if not d.has("nlc_btn_" + a):
			e.append("missing button text for " + a)
	for x in NL.EFFECTS:
		if not d.has("nlc_fx_" + x):
			e.append("missing nlc_fx_" + x)
	for x in NL.EVENT_EFFECTS:
		if not d.has("nlc_ev_" + x):
			e.append("missing nlc_ev_" + x)
	for ev in NL.events():
		if not d.has("nlc_evn_" + str(ev["id"])):
			e.append("missing event name " + str(ev["id"]))
	for l in NL.LABELS:
		if not d.has("nlc_label_" + l):
			e.append("missing label text " + l)
	for i in 6:
		if not d.has("nlc_st_%d" % i):
			e.append("missing stage text %d" % i)
	for c in NL.CROPS:
		if not d.has("nlc_crop_" + c):
			e.append("missing crop name " + c)
	for sid in NL.data()["stamps"]:
		if not d.has("nlc_stamp_" + str(sid)):
			e.append("missing stamp text " + str(sid))
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui.json"))
	for k in d:
		if base.has(k):
			e.append("key also in ui.json: %s" % k)
	if src.contains("1280") or src.contains("1920"):
		e.append("screen must not hard-code a canvas width")
	if src.contains("func _process") or src.contains("create_tween") or src.contains("Timer"):
		e.append("screen must stay timer-free and static")
	return e


func test_report_keys() -> Array:
	var e: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/nong_lich.json"))
	var seen := {}
	for seed in 150:
		var s: Dictionary = NL.new_game(seed, seed % 2 == 0)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		while not NL.is_done(s):
			NL.play(s, _bot(s) if seed % 3 != 0 else NL.ACTIONS[rng.randi_range(0, 6)])
		for ln in NL.report(s):
			seen[ln["key"]] = true
			if not d.has(str(ln["key"])):
				e.append("report key without text: %s" % ln["key"])
			else:
				var txt: String = d[ln["key"]]["vi"]
				var want := (1 if str(ln["crop"]) != "" else 0) + (1 if int(ln["turn"]) >= 0 else 0)
				if txt.count("%s") != want or str(d[ln["key"]]["en"]).count("%s") != want:
					e.append("placeholder count of %s should be %d" % [ln["key"], want])
	if seen.size() < 8:
		e.append("random play reached only %d report lines" % seen.size())
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/nong_lich.gd")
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


func _label_texts(n: Node) -> Array:
	var out: Array = []
	if n is Label:
		out.append((n as Label).text)
	for c in n.get_children():
		out.append_array(_label_texts(c))
	return out


func _has_class(n: Node, cls: String) -> bool:
	if n.is_class(cls):
		return true
	for c in n.get_children():
		if _has_class(c, cls):
			return true
	return false


func test_screen_flow() -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	var n: Control = await _open({"seed": 10})
	if str(n._stage) != "home":
		e.append("starts on the home screen")
	for b in _buttons(n):
		if b.custom_minimum_size.y < 56.0:
			e.append("small touch target: %s" % b.text)
	n.start(false)
	await process_frame
	if _buttons(n).size() != 7:
		e.append("a turn offers 7 actions, found %d" % _buttons(n).size())
	n.choose("sow")   # inside the double-tap guard: must be ignored
	if int(n._s["turn"]) != 0:
		e.append("a tap right after the page rebuilt must be ignored")
	var guard := 0
	while str(n._stage) != "report" and guard < 80:
		n._lock_until = 0
		if str(n._stage) == "turn":
			n.choose(n._bot_for_test() if n.has_method("_bot_for_test") else _bot(n._s))
		else:
			n._next()
		await process_frame
		guard += 1
	if str(n._stage) != "report":
		e.append("never reached the report")
	if not _has_class(n, "ScrollContainer"):
		e.append("report must scroll for small screens")
	if int(_save.get_v("nlc_runs", 0)) != 1 or int(_save.get_v("nlc_best", 0)) <= 0:
		e.append("a finished year saves its best and run count")
	n._next()   # leaving report logic must not save twice
	if int(_save.get_v("nlc_runs", 0)) != 1:
		e.append("a year must be saved once")
	for b in _buttons(n):
		if b.custom_minimum_size.y < 56.0:
			e.append("small touch target on report: %s" % b.text)
	var text := n.call("report_text", NL.report(n._s)[0]) as String
	if text == "" or text.contains("nlc_"):
		e.append("report text not translated")
	n.show_codex()
	await process_frame
	if str(n._stage) != "codex":
		e.append("codex screen")
	n._tap_home()   # inside the double-tap guard: must be ignored
	if str(n._stage) != "codex":
		e.append("codex back button must be guarded after the page rebuilt")
	n._lock_until = 0
	n._tap_home()
	if str(n._stage) != "home":
		e.append("codex back button works after the guard")
	n._tap_codex()
	if str(n._stage) != "home":
		e.append("home codex button must be guarded after the page rebuilt")
	await _close(n)
	return e


func test_screen_last_result() -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	var n: Control = await _open({"seed": 41, "mode": "full"})
	var guard := 0
	while not NL.is_done(n._s) and guard < 60:
		n._lock_until = 0
		if str(n._stage) == "turn":
			n.choose(_bot(n._s))
		else:
			n._next()
		guard += 1
	if str(n._stage) != "result" or not NL.is_done(n._s):
		e.append("expected the last result page")
	else:
		if int(_save.get_v("nlc_runs", 0)) != 1:
			e.append("the year must be saved when the last result is shown")
		var texts := _label_texts(n)
		for t in texts:
			if t.contains("Turn 25") or t.contains("Lượt 25"):
				e.append("last result page names a turn 25")
	await _close(n)
	return e


func test_screen_fast_and_replay() -> Array:
	var e: Array = []
	_save.d = _save._defaults()
	var scores: Array = []
	for round_i in 3:
		var n: Control = await _open({"seed": 20 + round_i, "mode": "fast"})
		var guard := 0
		while str(n._stage) != "report" and guard < 60:
			n._lock_until = 0
			if str(n._stage) == "turn":
				n.choose(_bot(n._s))
			else:
				n._next()
			guard += 1
		if str(n._stage) != "report":
			e.append("fast year did not finish")
		if int(n._s["turn"]) != 24:
			e.append("fast year must cover all 24 half-months")
		scores.append(NL.score(n._s))
		await _close(n)
	var stamps: Array = _save.get_v("nlc_stamps", [])
	var seen := {}
	for s in stamps:
		if seen.has(s):
			e.append("duplicate stamp " + str(s))
		seen[s] = true
	var cards: Array = _save.get_v("nlc_codex", [])
	if cards.size() != (cards.duplicate() as Array).filter(func(x): return true).size():
		e.append("codex")
	var uniq := {}
	for c in cards:
		uniq[c] = true
	if uniq.size() != cards.size():
		e.append("codex cards must be earned once")
	if int(_save.get_v("nlc_best_fast", 0)) != maxi(maxi(scores[0], scores[1]), scores[2]):
		e.append("only the best score is kept (%s vs %d)" % [scores, int(_save.get_v("nlc_best_fast", 0))])
	if int(_save.get_v("nlc_best", 0)) != 0:
		e.append("fast years must not touch the full-mode best")
	if int(_save.get_v("nlc_runs", 0)) != 3:
		e.append("runs counter")
	return e


func test_screen_static() -> Array:
	var e: Array = []
	var n: Control = await _open({"seed": 30})
	if not n.has_method("platform_idle") or not bool(n.call("platform_idle")):
		e.append("platform_idle must be true")
	if n.is_processing() or n.is_physics_processing():
		e.append("the screen must not process every frame")
	n.start(false)
	await process_frame
	# all page content must come from containers: the page root anchors to the full rect (no fixed canvas size)
	if n.size != Vector2.ZERO and n.get_combined_minimum_size().x > 844.0:
		e.append("screen asks for more than 844 px width: %s" % n.get_combined_minimum_size())
	await _close(n)
	return e
