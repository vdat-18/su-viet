extends SceneTree
## Headless tests for "Trieu dinh" (src/core/court_logic.gd, src/data/court_swipe.json, src/ui/court_swipe.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/court_swipe_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var CT: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var Loc: Node


func _initialize() -> void:
	await process_frame
	CT = load("res://src/core/court_logic.gd")
	_save = root.get_node("Save")
	Loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var saved_lang: String = str(Loc.lang)
	_save.path = "user://_tdn_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_data, test_text, test_refs, test_illus, test_determinism, test_no_repeat, test_follow, test_wise, test_always, test_record, test_screen]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	Loc.lang = saved_lang
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d fail" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func test_data() -> Array:
	var e: Array = []
	if CT.setting_ids().size() != 4:
		e.append("4 settings expected")
	for sid in CT.setting_ids():
		if CT.cards_of(sid).size() != 30:
			e.append("%s should have 30 cards, has %d" % [sid, CT.cards_of(sid).size()])
	if CT.cards().size() < 120:
		e.append("need 120+ cards")
	if CT.endings().size() != 32:
		e.append("32 endings expected")
	var ids := {}
	for c: Dictionary in CT.cards():
		if ids.has(c["id"]):
			e.append("duplicate id " + str(c["id"]))
		ids[c["id"]] = true
	return e


func test_text() -> Array:
	var e: Array = []
	for c: Dictionary in CT.cards():
		var strs: Array = [c["who"], c["text"], c["fact"], c["L"]["t"], c["R"]["t"]]
		for d in strs:
			for l in ["vi", "en"]:
				var t := str((d as Dictionary).get(l, ""))
				if t == "" or t.length() >= 120:
					e.append("%s bad %s text (%d)" % [c["id"], l, t.length()])
		for side in ["L", "R"]:
			var fx: Array = c[side]["fx"]
			var nz := 0
			for v in fx:
				if int(v) != 0:
					nz += 1
			if fx.size() != 4 or nz < 1 or nz > 3:
				e.append("%s %s touches %d meters" % [c["id"], side, nz])
	for en in CT.endings():
		if str(en["vi"]) == "" or str(en["en"]) == "":
			e.append("ending text missing " + str(en["id"]))
	for s: Dictionary in CT.settings():
		if (s["facts"] as Array).size() < 4:
			e.append("setting facts missing " + str(s["id"]))
	return e


func test_refs() -> Array:
	var e: Array = []
	var flags := {}
	for c: Dictionary in CT.cards():
		for side in ["L", "R"]:
			if c[side].has("flag"):
				flags[str(c[side]["flag"])] = true
	for c: Dictionary in CT.cards():
		if c.has("need") and not flags.has(str(c["need"])):
			e.append("%s needs flag %s that nothing sets" % [c["id"], c["need"]])
		if CT.setting(str(c["set"])).is_empty():
			e.append("unknown set " + str(c["id"]))
	for sid in CT.setting_ids():
		for k in 8:
			if CT.ending(CT.ending_id(sid, k / 2, k % 2 == 1)).is_empty():
				e.append("missing ending %s %d" % [sid, k])
	return e


func test_illus() -> Array:
	var e: Array = []
	for sid in CT.setting_ids():
		var n := 0
		for c: Dictionary in CT.cards_of(sid):
			if bool(c.get("illus", false)):
				n += 1
				if not str(c["fact"]["vi"]).begins_with("Minh họa") or not str(c["fact"]["en"]).begins_with("Illustration"):
					e.append("illus card fact not labelled: " + str(c["id"]))
		if n > 8:
			e.append("%s has %d illustrative cards (max 8 of 30)" % [sid, n])
	if CT.illus_share() >= 0.3:
		e.append("illustrative share too high")
	return e


func test_determinism() -> Array:
	var e: Array = []
	var a: Dictionary = CT.play("tran", 77, "wise")
	var b: Dictionary = CT.play("tran", 77, "wise")
	if a["played"] != b["played"] or a["m"] != b["m"]:
		e.append("same seed must give the same reign")
	var c: Dictionary = CT.play("tran", 78, "wise")
	if a["played"] == c["played"]:
		e.append("different seeds should differ")
	return e


func test_no_repeat() -> Array:
	var e: Array = []
	for sid in CT.setting_ids():
		for seed_v in 40:
			var s: Dictionary = CT.play(sid, seed_v, "wise")
			var p: Array = s["played"]
			for i in p.size():
				for j in range(maxi(0, i - 10), i):
					if p[i] == p[j]:
						e.append("%s seed %d repeats %s within 10 turns" % [sid, seed_v, p[i]])
						return e
	return e


func test_follow() -> Array:
	var e: Array = []
	var saw := 0
	for sid in CT.setting_ids():
		for seed_v in 60:
			var s: Dictionary = CT.play(sid, seed_v, "wise")
			var flags := {}
			for i in (s["played"] as Array).size():
				var c: Dictionary = CT.card(str(s["played"][i]))
				if c.has("need"):
					saw += 1
					if not flags.has(str(c["need"])):
						e.append("follow-up %s appeared without its flag" % c["id"])
				var opt: Dictionary = c[str(s["choices"][i])]
				if opt.has("flag"):
					flags[str(opt["flag"])] = true
	if saw < 20:
		e.append("follow-ups appear too rarely (%d)" % saw)
	return e


func test_wise() -> Array:
	var e: Array = []
	for sid in CT.setting_ids():
		var ok := 0
		for seed_v in 200:
			var s: Dictionary = CT.play(sid, seed_v, "wise")
			if bool(s["win"]):
				ok += 1
		print("  wise %s: %d/200" % [sid, ok])
		if ok < 190:
			e.append("%s wise survival %d/200 < 95%%" % [sid, ok])
	return e


func test_always() -> Array:
	var e: Array = []
	for sid in CT.setting_ids():
		for side in ["L", "R"]:
			var early := 0
			for seed_v in 200:
				var s: Dictionary = CT.play(sid, seed_v, side)
				if int(s["turn"]) < 25 and not bool(s["win"]):
					early += 1
			print("  always-%s %s: %d/200 die before 25" % [side, sid, early])
			if early <= 100:
				e.append("%s always-%s dies early only %d/200" % [sid, side, early])
	return e


func test_record() -> Array:
	var e: Array = []
	var s: Dictionary = CT.play("ly", 3, "R")
	var r: Dictionary = CT.record({}, {}, {}, s)
	if not r["new_best"] or not r["new_end"] or not (r["endings"] as Dictionary).has(s["end_id"]):
		e.append("record should note best and ending")
	var r2: Dictionary = CT.record(r["best"], r["wins"], r["endings"], s)
	if r2["new_best"] or r2["new_end"]:
		e.append("second identical reign is not new")
	if CT.lesson_unlocked({}) or not CT.lesson_unlocked({"ly": 1}):
		e.append("lesson unlock rule")
	return e


func test_screen() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		Loc.lang = lang
		for size in [Vector2(1280, 720), Vector2(844, 390)]:
			var host := Control.new()
			host.size = size
			root.add_child(host)
			var sc: Control = load("res://src/ui/court_swipe.gd").new()
			sc.size = size
			host.add_child(sc)
			await process_frame
			await process_frame
			# start a reign, make a few choices through the public API
			sc.start_reign("ly", 5)
			await process_frame
			for i in 3:
				sc.choose("R" if i % 2 == 0 else "L")
				await process_frame
			if not sc._buttons_ok():
				e.append("buttons under 56 px (%s %s)" % [lang, size])
			sc.start_reign("dinh_le", 9)
			var guard := 0
			while not bool(sc.s["over"]) and guard < 60:
				sc.choose("R")
				guard += 1
			await process_frame
			if not bool(sc.s["over"]) or str(sc.s["end_id"]) == "":
				e.append("reign should end with an ending")
			if not sc._buttons_ok():
				e.append("result buttons under 56 px (%s %s)" % [lang, size])
			host.queue_free()
	Loc.lang = "vi"
	if not (_save.get_v("tdn_endings", {}) as Dictionary).size() > 0:
		e.append("ending not saved")
	return e
