extends SceneTree
## Headless tests for "Doi dap su than" (src/core/envoy_duel_logic.gd, src/data/envoy_duel.json, src/ui/envoy_duel.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/envoy_duel_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).
## Proofs: every scenario has exactly one path to full marks; the competent (best-path) player wins all 8;
## the do-nothing player never finishes; a bot that always picks the first reply loses the later scenarios.

var EV: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	EV = load("res://src/core/envoy_duel_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_envoy_duel_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [
		test_counts, test_data_valid, test_text_clean, test_ui_keys, test_rules, test_assist, test_unique_perfect,
		test_deterministic, test_competent_bot, test_idle, test_first_reply_bot, test_tone_bots, test_difficulty,
		test_screen_home, test_screen_play,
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


func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""


func test_counts() -> Array:
	var e: Array = []
	if EV.count() != 8:
		e.append("need 8 scenarios, have %d" % EV.count())
	for i in EV.count():
		var n: int = EV.rounds_n(i)
		if n < 4 or n > 5:
			e.append("scenario %d has %d rounds (need 4-5)" % [i, n])
	return e


func test_data_valid() -> Array:
	var e: Array = []
	var ids := {}
	var labels := ["true", "anecdote", "legend", "disputed"]
	for i in EV.count():
		var sc: Dictionary = EV.scenario(i)
		var id := str(sc["id"])
		if ids.has(id):
			e.append("duplicate id " + id)
		ids[id] = true
		if not labels.has(str(sc["label"])):
			e.append("%s: bad label" % id)
		for k in ["name", "setting", "instruction", "mood"]:
			if not _bi_ok(sc[k]):
				e.append("%s: %s needs vi+en" % [id, k])
		if int(sc["face0"]) < 3:
			e.append("%s: face0 too low" % id)
		var g: Dictionary = sc["gather"]
		if not _bi_ok(g["prompt"]) or (g["options"] as Array).size() != 3:
			e.append("%s: gather needs a prompt and 3 options" % id)
		var keys := 0
		for o in g["options"]:
			if not _bi_ok(o["text"]) or not _bi_ok(o["note"]):
				e.append("%s: gather option needs text+note" % id)
			if bool(o["key"]):
				keys += 1
		if keys != 1:
			e.append("%s: exactly one key source needed, have %d" % [id, keys])
		for ri in EV.rounds_n(i):
			var rd: Dictionary = sc["rounds"][ri]
			var tag := "%s r%d" % [id, ri]
			if not ["couplet", "riddle", "provocation", "protocol"].has(str(rd["kind"])):
				e.append(tag + ": bad kind")
			if not ["instruction", "mood", "clue"].has(str(rd["need"])):
				e.append(tag + ": bad need")
			if not _bi_ok(rd["challenge"]) or not _bi_ok(rd["why"]):
				e.append(tag + ": challenge/why need vi+en")
			var reps: Array = rd["replies"]
			if reps.size() != 3:
				e.append(tag + ": need 3 replies")
				continue
			var best := 0
			var tones := {}
			for rp in reps:
				if not _bi_ok(rp["text"]):
					e.append(tag + ": reply needs vi+en")
				if not ["B", "F", "P"].has(str(rp["grade"])):
					e.append(tag + ": bad grade")
				if str(rp["grade"]) == "B":
					best += 1
				tones[str(rp["tone"])] = true
			if best != 1:
				e.append("%s: %d best replies (need exactly 1)" % [tag, best])
			if tones.size() != 3:
				e.append(tag + ": the 3 replies must have 3 different tones")
		var db: Dictionary = sc["debrief"]
		if not _bi_ok(db["real"]) or not _bi_ok(db["trad"]) or (db["sources"] as Array).is_empty():
			e.append("%s: debrief needs real, trad and sources" % id)
		# anecdote scenarios must mark traditional wording on at least one reply or in the debrief text
		if str(sc["label"]) == "anecdote":
			var tr := 0
			for rd in sc["rounds"]:
				for rp in rd["replies"]:
					if bool(rp.get("trad", false)):
						tr += 1
			if tr == 0:
				e.append("%s: anecdote scenario has no reply marked 'trad'" % id)
	if EV.couplet().is_empty() or (EV.couplet()["steps"] as Array).size() < 3:
		e.append("couplet card missing")
	# the best reply must be spread over all three positions
	var pos := [0, 0, 0]
	for i in EV.count():
		for ri in EV.rounds_n(i):
			pos[EV.best_index(i, ri)] += 1
	print("  best-reply positions: %s" % str(pos))
	for p in pos:
		if int(p) < 5:
			e.append("best-reply positions are unbalanced: %s" % str(pos))
			break
	# every tone is the best answer somewhere
	var tone_best := {}
	for i in EV.count():
		for ri in EV.rounds_n(i):
			var t: String = str(EV.scenario(i)["rounds"][ri]["replies"][EV.best_index(i, ri)]["tone"])
			tone_best[t] = int(tone_best.get(t, 0)) + 1
	print("  tone of best replies: %s" % str(tone_best))
	if tone_best.size() != 3:
		e.append("each tone must be the best reply somewhere")
	return e


func test_text_clean() -> Array:
	## No emoji / symbols outside Latin + Vietnamese and basic punctuation; no insulting words about peoples.
	var e: Array = []
	var raw := FileAccess.get_file_as_string("res://src/data/envoy_duel.json") + FileAccess.get_file_as_string("res://src/data/ui/envoy_duel.json")
	for ch in raw:
		var c := ch.unicode_at(0)
		if c > 0x2000 and c != 0x2014 and c != 0x2013 and c != 0x2019 and c != 0x00B7:
			e.append("suspicious character U+%04X" % c)
			break
		if c >= 0x4E00 and c <= 0x9FFF:
			e.append("CJK characters would show as boxes")
			break
	for bad in ["barbar", "mọi rợ", "man di", "giặc Tàu", "bọn "]:
		if raw.to_lower().contains(bad.to_lower()):
			e.append("disrespectful wording: " + bad)
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var ui_src := FileAccess.get_file_as_string("res://src/ui/envoy_duel.gd")
	var ui_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/envoy_duel.json"))
	if not (ui_data is Dictionary):
		return ["ui json does not parse"]
	for k in ui_data:
		if not str(k).begins_with("env_"):
			e.append("key without env_ prefix: " + str(k))
		if not _bi_ok(ui_data[k]):
			e.append("key needs vi+en: " + str(k))
	var re := RegEx.new()
	re.compile("Loc[.]t[(]\"(env_[a-z_]+)\"")
	for m in re.search_all(ui_src):
		var k: String = m.get_string(1)
		if not k.ends_with("_") and not (ui_data as Dictionary).has(k):
			e.append("string key used but missing: " + k)
	for k in ["env_kind_couplet", "env_kind_riddle", "env_kind_provocation", "env_kind_protocol", "env_tone_humble", "env_tone_sharp", "env_tone_firm",
			"env_label_true", "env_label_anecdote", "env_label_legend", "env_label_disputed"]:
		if not (ui_data as Dictionary).has(k):
			e.append("missing dynamic key " + k)
	return e


func test_rules() -> Array:
	var e: Array = []
	var s: Dictionary = EV.new_run(0, false)
	if int(s["face"]) != 7 or int(s["pres"]) != 0:
		e.append("start state wrong")
	if EV.choose(s, 0) != {}:
		e.append("a reply before gathering must be refused")
	if EV.gather(s, 9) == "":
		e.append("bad source index must be refused")
	var key: int = EV.key_index(0)
	if EV.gather(s, key) != "" or int(s["pres"]) != 2:
		e.append("the key source gives +2 prestige")
	if EV.gather(s, 0) == "":
		e.append("a second gather must be refused")
	var b: int = EV.best_index(0, 0)
	var r: Dictionary = EV.choose(s, b)
	if str(r["grade"]) != "B" or int(s["pres"]) != 5 or int(s["face"]) != 7:
		e.append("best reply: +3 prestige and no face lost")
	# a poor reply costs 3 face, a fair one costs 1 face and gives 1 prestige
	var poor := -1
	var fair := -1
	var reps: Array = EV.scenario(0)["rounds"][1]["replies"]
	for i in 3:
		if str(reps[i]["grade"]) == "P":
			poor = i
		if str(reps[i]["grade"]) == "F":
			fair = i
	var s2: Dictionary = EV.new_run(0, false)
	EV.gather(s2, 0)
	EV.choose(s2, EV.best_index(0, 0))
	var f0 := int(s2["face"])
	var p0 := int(s2["pres"])
	EV.choose(s2, fair)
	if int(s2["face"]) != f0 - 1 or int(s2["pres"]) != p0 + 1:
		e.append("fair reply must cost 1 face and give 1 prestige")
	var s3: Dictionary = EV.new_run(0, false)
	EV.gather(s3, 0)
	EV.choose(s3, EV.best_index(0, 0))
	f0 = int(s3["face"])
	EV.choose(s3, poor)
	if int(s3["face"]) != f0 - 3:
		e.append("poor reply must cost 3 face")
	# losing: face reaches 0 ends the run at once
	var s4: Dictionary = EV.new_run(3, false)
	EV.gather(s4, 0)
	var guard := 0
	while not bool(s4["finished"]) and guard < 10:
		var rp: Array = EV.scenario(3)["rounds"][int(s4["round"])]["replies"]
		var pi := 0
		for i in 3:
			if str(rp[i]["grade"]) == "P":
				pi = i
		EV.choose(s4, pi)
		guard += 1
	if not bool(s4["finished"]) or bool(s4["won"]) or EV.stars(s4) != 0:
		e.append("all-poor must end in defeat with 0 stars")
	if EV.choose(s4, 0) != {}:
		e.append("no replies after the run ended")
	return e


func test_assist() -> Array:
	var e: Array = []
	for i in EV.count():
		if EV.face_start(i, true) != EV.face_start(i, false) + 2:
			e.append("assist must add 2 face")
	var a: Dictionary = EV.bot(2, 0, "", false)
	var b: Dictionary = EV.bot(2, 0, "", true)
	if int(b["face"]) <= int(a["face"]):
		e.append("assist must leave more face for the same picks")
	return e


func test_unique_perfect() -> Array:
	var e: Array = []
	var line := ""
	for i in EV.count():
		var n: int = EV.perfect_paths(i)
		line += "%d " % n
		if n != 1:
			e.append("scenario %d has %d paths to full marks (need exactly 1)" % [i, n])
		var s: Dictionary = EV.play(i, EV.key_index(i), EV.best_picks(i), false)
		if not bool(s["won"]) or EV.stars(s) != 3 or EV.score(s) != EV.max_pres(i):
			e.append("scenario %d: the best path must give 3 stars and the maximum prestige" % i)
	print("  paths to full marks per scenario: %s" % line)
	return e


func test_deterministic() -> Array:
	var e: Array = []
	for i in EV.count():
		var a: Dictionary = EV.bot(i, 1)
		var b: Dictionary = EV.bot(i, 1)
		if str(a) != str(b):
			e.append("scenario %d not deterministic" % i)
	return e


func test_competent_bot() -> Array:
	var e: Array = []
	var out := ""
	for i in EV.count():
		var s: Dictionary = EV.play(i, EV.key_index(i), EV.best_picks(i), false)
		out += "S%d:%d/%d " % [i + 1, EV.score(s), EV.max_pres(i)]
		if not bool(s["won"]):
			e.append("competent bot lost scenario %d" % i)
		# even with the wrong source, an otherwise perfect player still wins 2 stars or more (a hard but fair game)
		var wrong: int = (int(EV.key_index(i)) + 1) % 3
		var w: Dictionary = EV.play(i, wrong, EV.best_picks(i), false)
		if not bool(w["won"]) or EV.stars(w) == 3:
			e.append("scenario %d: skipping the key source must not give 3 stars (stars %d)" % [i, EV.stars(w)])
	print("  competent bot prestige: %s" % out)
	return e


func test_idle() -> Array:
	var e: Array = []
	for i in EV.count():
		var s: Dictionary = EV.new_run(i, false)
		if bool(s["finished"]) or bool(s["won"]) or EV.stars(s) != 0 or EV.score(s) != 0:
			e.append("a do-nothing player must not win or score (scenario %d)" % i)
	# a player who gathers but never answers does not win either
	var s2: Dictionary = EV.new_run(0, false)
	EV.gather(s2, 0)
	if bool(s2["finished"]) or EV.stars(s2) != 0:
		e.append("gathering alone must not finish the run")
	print("  do-nothing player: finished=false, 0 stars in all 8 scenarios")
	return e


func test_first_reply_bot() -> Array:
	var e: Array = []
	var line := ""
	var losses_late := 0
	for i in EV.count():
		var s: Dictionary = EV.bot(i, 0)
		line += "S%d:%s(face %d,pres %d) " % [i + 1, "win" if bool(s["won"]) else "LOSE", int(s["face"]), int(s["pres"])]
		if i >= 2 and not bool(s["won"]):
			losses_late += 1
		if bool(s["won"]) and EV.stars(s) == 3:
			e.append("first-reply bot must never reach 3 stars (scenario %d)" % i)
	print("  first-reply bot: %s" % line)
	if losses_late < 5:
		e.append("first-reply bot should lose most of scenarios 3-8 (lost %d of 6)" % losses_late)
	var s1: Dictionary = EV.bot(7, 0)
	if bool(s1["won"]):
		e.append("first-reply bot must lose the last scenario")
	return e


func test_tone_bots() -> Array:
	var e: Array = []
	for t in ["humble", "sharp", "firm"]:
		var line := ""
		var wins := 0
		for i in EV.count():
			var s: Dictionary = EV.bot(i, 0, t)
			if bool(s["won"]):
				wins += 1
			if EV.stars(s) == 3:
				e.append("a single-tone bot (%s) reached 3 stars in scenario %d" % [t, i])
			line += "%s " % ("W" if bool(s["won"]) else "L")
		print("  always-%s bot: %s (wins %d/8)" % [t, line, wins])
		if wins == 8:
			e.append("always-%s bot wins everything: tone alone must not be enough" % t)
	return e


func test_difficulty() -> Array:
	var e: Array = []
	var line := ""
	var prev_face := 99
	var prev_rounds := 0
	for i in EV.count():
		var f: int = int(EV.scenario(i)["face0"])
		var n: int = EV.rounds_n(i)
		line += "S%d(face %d, rounds %d) " % [i + 1, f, n]
		if f > prev_face:
			e.append("starting face must not rise (scenario %d)" % i)
		prev_face = f
		if n < prev_rounds - 1:
			e.append("rounds must not fall (scenario %d)" % i)
		prev_rounds = n
	print("  difficulty ladder: %s" % line)
	if int(EV.scenario(0)["face0"]) <= int(EV.scenario(7)["face0"]) or EV.rounds_n(7) < EV.rounds_n(0):
		e.append("the last scenario must be harder than the first")
	return e


func _open(args: Dictionary) -> Control:
	var scr: GDScript = load("res://src/ui/envoy_duel.gd")
	var n: Control = scr.new()
	n.set("args", args)
	root.add_child(n)
	await process_frame
	return n


func test_screen_home() -> Array:
	var e: Array = []
	var n: Control = await _open({})
	if n._stage != "home":
		e.append("home not shown")
	if n.unlocked(1):
		e.append("scenario 2 must be locked at first")
	if not n.unlocked(0):
		e.append("scenario 1 must be open")
	n.dismiss_help()
	await process_frame
	if not bool(_save.get_v("env_seen_help", false)):
		e.append("help flag not saved")
	n.set_assist(true)
	if not bool(_save.get_v("env_assist", false)):
		e.append("assist flag not saved")
	n.set_assist(false)
	n.queue_free()
	await process_frame
	return e


func test_screen_play() -> Array:
	var e: Array = []
	var n: Control = await _open({"scenario": 0})
	if n.s.is_empty() or n._stage != "brief":
		e.append("scenario did not start at the briefing")
		return e
	n._show_gather()
	await process_frame
	if n.pick(0) != {}:
		e.append("a reply must be refused before the source is chosen")
	if n.do_gather(EV.key_index(0)) != "":
		e.append("gather refused")
	n._show_round()
	await process_frame
	var guard := 0
	while n._stage == "round" and guard < 10:
		var r: int = int(n.s["round"])
		var res: Dictionary = n.pick(EV.best_index(0, r))
		if res.is_empty():
			e.append("pick refused")
			break
		if n.pick(0) != {}:
			e.append("a second pick in the same round must be refused")
		n.advance()
		await process_frame
		guard += 1
	if n._stage != "result":
		e.append("result screen not reached (stage %s)" % n._stage)
	var best: Variant = _save.get_v("env_stars", {})
	if not (best is Dictionary) or int((best as Dictionary).get("nhu_nguyet_1077", 0)) != 3:
		e.append("3 stars not saved: %s" % str(best))
	if not n.unlocked(1):
		e.append("scenario 2 must unlock after a win")
	# play a losing run through the UI too
	n.open_scenario(2)
	n._show_gather()
	n.do_gather(0)
	n._show_round()
	guard = 0
	while n._stage == "round" and guard < 10:
		var reps: Array = EV.scenario(2)["rounds"][int(n.s["round"])]["replies"]
		var pi := 0
		for i in 3:
			if str(reps[i]["grade"]) == "P":
				pi = i
		n.pick(pi)
		n.advance()
		await process_frame
		guard += 1
	if n._stage != "result" or bool(n.s["won"]):
		e.append("all-poor UI run must reach a defeat result")
	n.queue_free()
	await process_frame
	return e
