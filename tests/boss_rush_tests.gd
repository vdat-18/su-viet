extends SceneTree
## Headless tests for the boss arena (src/core/boss_rush_logic.gd, src/ui/boss_rush.gd, src/data/ui/boss_rush.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/boss_rush_tests.gd --quit-after 3000
## The real save is never touched. The battle side (run.gd args.boss_only) is checked with the bot on every episode.

var BR: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node
var _data: Node


func _initialize() -> void:
	await process_frame
	BR = load("res://src/core/boss_rush_logic.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_boss_rush_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_bosses, test_unlock, test_chain, test_args, test_records, test_strings, test_screen]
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


func test_bosses() -> Array:
	var e: Array = []
	var bs: Array = BR.bosses()
	if bs.size() != _data.episodes.size():
		e.append("every episode has a boss (%d bosses, %d episodes)" % [bs.size(), _data.episodes.size()])
	var ids := {}
	for b in bs:
		if ids.has(b["id"]):
			e.append("duplicate " + str(b["id"]))
		ids[b["id"]] = true
		if _loc.pick(b["name"]) == "" or int(b["hp"]) <= 0:
			e.append("bad boss " + str(b["id"]))
	return e


func test_unlock() -> Array:
	var e: Array = []
	_save.set_v("unlock_all", false)
	_save.set_v("done", {})
	var u: Array = BR.unlocked_bosses()
	if u.size() != 1 or str(u[0]["id"]) != str(_data.episodes[0]["id"]):
		e.append("only the first boss is open in a new game (%d)" % u.size())
	_save.set_v("done", {str(_data.episodes[0]["id"]): true})
	if BR.unlocked_bosses().size() != 2:
		e.append("clearing an episode opens the next boss")
	if BR.boss_id_ok(str(_data.episodes[5]["id"])):
		e.append("a locked boss must be refused")
	_save.set_v("unlock_all", true)
	if BR.unlocked_bosses().size() != _data.episodes.size():
		e.append("unlock_all opens every boss")
	_save.set_v("unlock_all", false)
	_save.set_v("done", {})
	return e


func test_chain() -> Array:
	var e: Array = []
	var ids: Array = ["a", "b", "c", "d", "e"]
	var c1: Array = BR.pick_chain(ids, 7)
	if c1.size() != 3 or c1 != BR.pick_chain(ids, 7):
		e.append("3 bosses, deterministic for a seed")
	var seen := {}
	for x in c1:
		seen[x] = true
	if seen.size() != 3:
		e.append("distinct bosses")
	var variety := {}
	for s in 40:
		variety[str(BR.pick_chain(ids, s))] = true
	if variety.size() < 5:
		e.append("different seeds give different chains")
	if BR.pick_chain(["a", "b"], 1).size() != 2 or not BR.pick_chain([], 1).is_empty():
		e.append("fewer unlocked bosses: shorter chain")
	return e


func test_args() -> Array:
	var e: Array = []
	var a: Dictionary = BR.solo_args("ep03_trieuda", "explore")
	if not bool(a["boss_only"]) or a["episode"] != "ep03_trieuda" or a["br_back"] != "explore" or a["back"] != "boss_rush":
		e.append("solo args")
	var c: Dictionary = BR.chain_args(["x", "y", "z"], "menu")
	if c["episode"] != "x" or c["chain"].size() != 3 or int(c["chain_i"]) != 0 or not bool(c["boss_only"]):
		e.append("chain args")
	if not BR.chain_args([], "menu").is_empty():
		e.append("empty chain")
	return e


func test_records() -> Array:
	var e: Array = []
	_save.set_v("br_best", {})
	_save.set_v("merit", 5)
	var done_before: Dictionary = (_save.get_v("done") as Dictionary).duplicate()
	var r: Dictionary = BR.finish("epX", true, 60.0)
	if not r["new_best"] or BR.best("epX") != 60.0:
		e.append("first win is a best")
	r = BR.finish("epX", true, 80.0)
	if r["new_best"] or BR.best("epX") != 60.0:
		e.append("a slower win keeps the best")
	r = BR.finish("epX", true, 45.5)
	if not r["new_best"] or BR.best("epX") != 45.5:
		e.append("a faster win replaces it")
	r = BR.finish("epY", false, 10.0)
	if BR.best("epY") != 0.0 or r["win"]:
		e.append("a loss records no time")
	if int(_save.get_v("br_runs")) != 4 or int(_save.get_v("br_wins")) != 3:
		e.append("run / win counters")
	if int(_save.get_v("merit")) != 5 or (_save.get_v("done") as Dictionary) != done_before:
		e.append("the campaign must not change")
	if BR.fmt_time(75.0) != "1:15":
		e.append("fmt_time")
	return e


func test_strings() -> Array:
	var e: Array = []
	for k in ["br_title", "br_intro", "br_chain", "br_chain_note", "br_best_chain", "br_need_more", "br_list", "br_hp", "br_best",
			"br_fight", "br_locked", "br_win", "br_lose", "br_time", "br_new_best", "br_again", "br_note"]:
		if _loc.t(k) == k:
			e.append("missing string " + k)
	return e


func test_screen() -> Array:
	var e: Array = []
	_save.set_v("unlock_all", false)
	_save.set_v("done", {})
	var scr: GDScript = load("res://src/ui/boss_rush.gd")
	var n: Control = scr.new()
	n.set("args", {"back": "menu"})
	root.add_child(n)
	await process_frame
	if n.start_solo(str(_data.episodes[7]["id"])):
		e.append("a locked boss cannot be started")
	if n.start_chain():
		e.append("the chain needs two open bosses")
	n.queue_free()
	var n2: Control = scr.new()
	n2.set("args", {"result": {"win": true, "time": 70.0, "best": 70.0, "new_best": true, "key": "ep00"}})
	root.add_child(n2)
	await process_frame
	n2.queue_free()
	await process_frame
	return e
