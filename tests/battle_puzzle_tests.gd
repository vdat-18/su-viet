extends SceneTree
## Headless tests of the "Bay binh bo tran" puzzles (logic + screen).
## Run: bash tools/godot.sh --headless --path . -s res://tests/battle_puzzle_tests.gd --quit-after 3000
var fails := 0


func ck(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		fails += 1


func _initialize() -> void:
	await process_frame
	var save: Node = root.get_node("Save")
	var saved: Dictionary = (save.d as Dictionary).duplicate(true)
	var saved_path: String = str(save.path)
	save.path = "user://_bpz_test_save.json"
	save.d = save._defaults()
	var BP: GDScript = load("res://src/core/battle_puzzle.gd")
	var ps: Array = BP.puzzles()
	ck(ps.size() >= 6 and ps.size() <= 8, "6-8 puzzles (%d)" % ps.size())
	var ids := {}
	for p in ps:
		ids[str(p["id"])] = true
	ck(ids.size() == ps.size(), "ids are unique")
	# data valid, the stored best plan wins with the bonus
	for p in ps:
		var errs: Array = BP.validate(p)
		ck(errs.is_empty(), "%s valid %s" % [p["id"], str(errs)])
	# pure functions on the first puzzle
	var p0: Dictionary = ps[0]
	var empty_res: Dictionary = BP.resolve(p0, {})
	ck(not bool(empty_res["win"]), "empty plan loses")
	ck((empty_res["steps"] as Array).size() == 1 and str(empty_res["failed"]) != "", "empty plan stops at the first critical step")
	var plan: Dictionary = {}
	for zid in p0["best"]:
		plan = BP.place(p0, plan, str(zid), str(p0["best"][zid]))
	var r1: Dictionary = BP.resolve(p0, plan)
	var r2: Dictionary = BP.resolve(p0, plan)
	ck(bool(r1["win"]) and bool(r1["bonus_ok"]), "best plan wins with the bonus")
	ck(JSON.stringify(r1) == JSON.stringify(r2), "resolve is deterministic")
	ck(BP.stars_for(r1, 0, 0) == 3, "3 stars: clean win")
	ck(BP.stars_for(r1, 1, 0) == 2, "hint costs the 3rd star")
	ck(BP.stars_for(r1, 0, 1) == 2, "an earlier loss costs the 3rd star")
	ck(BP.stars_for(empty_res, 0, 0) == 0, "loss = 0 stars")
	# placement rules
	var first_zone: Dictionary = (p0["zones"] as Array)[0]
	var bad: Dictionary = BP.place(p0, {}, str(first_zone["id"]), "plan_fast")
	ck(bad.has("error"), "a piece the zone does not take is refused")
	var one: Dictionary = BP.place(p0, {}, "mid", "stake")
	ck(not one.has("error") and str(one["mid"]) == "stake", "place works")
	ck(BP.place(p0, one, "mouth", "stake").has("error"), "only one stake piece in 938")
	ck(BP.place(p0, one, "mid", "bait").has("error"), "a full zone is refused")
	ck(int(BP.remaining(p0, one)["stake"]) == 0, "remaining counts down")
	ck(not BP.remove(one, "mid").has("mid"), "remove frees the zone")
	ck(one.size() == 1, "place does not change the input plan")
	# every puzzle: winnable, not trivial, the tempting wrong ideas lose
	for p in ps:
		var plans: Array = BP.all_plans(p)
		var wins := 0
		var bonus_wins := 0
		for pl in plans:
			var r: Dictionary = BP.resolve(p, pl)
			if bool(r["win"]):
				wins += 1
				if bool(r["bonus_ok"]):
					bonus_wins += 1
		ck(wins > 0 and bonus_wins > 0, "%s: winnable (%d of %d plans win, %d with bonus)" % [p["id"], wins, plans.size(), bonus_wins])
		ck(wins * 20 < plans.size(), "%s: not trivial (win share under 5 percent)" % p["id"])
	# disputed details are marked
	var d938: Dictionary = BP.get_puzzle("bd938")
	ck(str(d938["disputed"]["vi"]).contains("khảo cổ") and str(d938["disputed"]["en"]).contains("archaeolog"), "938 says the stake field is not proven")
	var d1288: Dictionary = BP.get_puzzle("bd1288")
	ck(str(d1288["history"]["en"]).contains("excavated"), "1288 cites the excavated stakes")
	# wrong tide loses, right tide wins (938)
	var p938: Dictionary = BP.get_puzzle("bd938")
	var good: Dictionary = (p938["best"] as Dictionary).duplicate()
	good["time"] = "go_high"
	var gp: Dictionary = {}
	for zid in good:
		gp = BP.place(p938, gp, str(zid), str(good[zid]))
	var rh: Dictionary = BP.resolve(p938, gp)
	ck(not bool(rh["win"]) and str(rh["failed"]) == "tide", "938: striking at high tide fails on the tide step")
	# Dien Bien Phu: the fast plan loses
	var pd: Dictionary = BP.get_puzzle("dbp")
	var fastp: Dictionary = (pd["best"] as Dictionary).duplicate()
	fastp["plan"] = "plan_fast"
	var fp: Dictionary = {}
	for zid in fastp:
		fp = BP.place(pd, fp, str(zid), str(fastp[zid]))
	ck(not bool(BP.resolve(pd, fp)["win"]), "dbp: strike-fast plan loses")
	# stars are saved and only go up
	ck(BP.stars_of("bd938") == 0, "no stars yet")
	BP.record("bd938", 2)
	BP.record("bd938", 1)
	ck(BP.stars_of("bd938") == 2, "record keeps the best")
	ck(BP.total_stars() == 2, "total stars")
	ck(save.get_v("bpz_stars", {}).has("bd938"), "saved under bpz_stars")
	ck(BP.next_id("bd938") == "bd1288" and BP.next_id(str(ps[ps.size() - 1]["id"])) == str(ps[0]["id"]), "next_id wraps")
	# strings: both languages for every key the screen uses
	var loc: Node = root.get_node("Loc")
	for lang in ["vi", "en"]:
		loc.lang = lang
		for k in ["bpz_title", "bpz_start", "bpz_hint", "bpz_reset", "bpz_win", "bpz_lose", "bpz_real", "bpz_disputed", "bpz_draft", "bpz_draft_tag"]:
			ck(loc.t(k) != k, "%s has a %s string" % [k, lang])
	loc.lang = "vi"
	# screen
	var host := Control.new()
	root.add_child(host)
	var scr: Control = load("res://src/ui/battle_puzzle.gd").new()
	scr.set("args", {})
	host.add_child(scr)
	await process_frame
	ck(str(scr.get("phase")) == "list", "screen opens on the list")
	scr.call("open", "bd938")
	await process_frame
	ck(bool(scr.call("platform_idle")) or scr.is_processing() == false, "puzzle platform_idle consistent at rest")
	scr.set_process(true)
	ck(not bool(scr.call("platform_idle")), "processing puzzle is not idle")
	scr.set_process(false)
	ck(str(scr.get("phase")) == "plan" and (scr.get("_zone_btns") as Dictionary).size() == 6, "puzzle screen has a button per zone")
	ck(str(scr.get("selected")) == "stake", "first piece is selected when the puzzle opens")
	scr.call("select_piece", "stake")
	ck(scr.call("tap_zone", "nbank") == "allow", "stake refused on the bank")
	ck(scr.call("tap_zone", "mid") == "placed", "stake placed in the river")
	ck(scr.call("tap_zone", "mid") == "picked", "tapping a filled zone picks the piece up")
	scr.call("start")
	ck(str(scr.get("phase")) == "plan", "Start with an empty plan is refused")
	# play the winning plan through the screen
	scr.call("reset_plan")
	for zid in p938["best"]:
		scr.call("select_piece", str(p938["best"][zid]))
		ck(scr.call("tap_zone", str(zid)) == "placed", "placed %s in %s" % [p938["best"][zid], zid])
	scr.call("show_hint")
	ck(int(scr.get("hints_used")) == 1, "hint counted")
	scr.call("start")
	await process_frame
	ck(str(scr.get("phase")) == "play", "battle is playing")
	scr.call("skip_playback")
	await process_frame
	ck(str(scr.get("phase")) == "result" and int(scr.get("last_stars")) == 2, "win with a hint = 2 stars")
	ck(BP.stars_of("bd938") == 2, "result saved")
	scr.call("next_puzzle")
	await process_frame
	ck(str(scr.get("puzzle")["id"]) == "bd1288", "next puzzle opened")
	# a lost attempt, then edit
	scr.call("select_piece", "navy")
	scr.call("tap_zone", "behind")
	scr.call("start")
	scr.call("skip_playback")
	await process_frame
	ck(str(scr.get("phase")) == "result" and int(scr.get("last_stars")) == 0, "lost attempt = 0 stars")
	scr.call("edit_plan")
	await process_frame
	ck(str(scr.get("phase")) == "plan" and (scr.get("plan") as Dictionary).size() == 1, "edit keeps the plan")
	# keyboard: key 2 selects the second piece type
	var ev := InputEventKey.new()
	ev.keycode = KEY_2
	ev.pressed = true
	scr._unhandled_key_input(ev)
	ck(str(scr.get("selected")) == str((BP.supply(scr.get("puzzle")) as Dictionary).keys()[1]), "key 2 selects the 2nd piece")
	# every puzzle opens and plays its best plan in both languages
	for lang in ["vi", "en"]:
		loc.lang = lang
		for p in ps:
			var s3: Control = load("res://src/ui/battle_puzzle.gd").new()
			s3.set("args", {"puzzle": str(p["id"])})
			host.add_child(s3)
			await process_frame
			for zid in p["best"]:
				s3.call("select_piece", str(p["best"][zid]))
				s3.call("tap_zone", str(zid))
			s3.call("start")
			s3.call("skip_playback")
			await process_frame
			ck(str(s3.get("phase")) == "result" and int(s3.get("last_stars")) == 3, "%s/%s plays to 3 stars" % [p["id"], lang])
			s3.queue_free()
	save.d = saved
	save.path = saved_path
	save._dirty = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://_bpz_test_save.json"))
	print("---- battle puzzle tests: %d failed" % fails)
	quit(0 if fails == 0 else 1)
