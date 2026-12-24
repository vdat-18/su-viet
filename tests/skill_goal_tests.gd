extends SceneTree
## Headless tests for the skill side goals (src/game/objectives.gd): what is offered, counters from the
## module hooks, the permanent mark and the briefing buttons.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/skill_goal_tests.gd --quit-after 3000

var _fail := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _initialize() -> void:
	await process_frame
	var save: Node = root.get_node("Save")
	save.path = "user://skill_goal_tests.json"
	var O: GDScript = load("res://src/game/objectives.gd")
	var R: GDScript = load("res://src/game/run.gd")
	var U: GDScript = load("res://src/game/unit.gd")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/side_objectives.json"))
	var want: Dictionary = data["_skill"]
	# every episode: two feasible skill goals, snag only on stake levels
	var tides := 0
	for f in DirAccess.get_files_at("res://src/data/episodes"):
		if not f.ends_with(".json") or not f.begins_with("ep"):
			continue
		var ep: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/" + f))
		var mode: Dictionary = ep.get("mode", {})
		var tide: bool = mode.get("type", "waves") == "tide_stakes"
		var got: Array = O.feasible(mode, tide, want)
		_check(got.size() >= 2, "%s has two skill goals: %s" % [f, got])
		_check(got.has("snag") == tide, "%s: snag only with stakes" % f)
		tides += int(tide)
	_check(tides > 0, "a stake level exists")
	_check(O.feasible({"waves": [{"light": 3, "heavy": 1}]}, true, want) == ["dodge"], "one heavy boat: no multi-boat snag")
	_check(O.feasible({"waves": []}, false, want).is_empty(), "no waves, nothing offered")

	# first battle: nothing extra; later: episode goal plus two
	save.d["runs"] = 1
	var run: Node = _run(R, "ep03_trieuda")
	var side: Node = O.new()
	side.run = run
	side.setup(run)
	_check(side.offers().is_empty(), "hidden on the very first battle")
	side.free()
	save.d["runs"] = 5
	side = O.new()
	side.setup(run)
	var base: String = side.kind
	_check(side.offers().size() == (3 if base != "" else 2), "offers %s" % [side.offers()])
	_check(O.last_skill == "", "the episode goal is chosen by default")
	run.args = {"mutators": ["fog"]}
	var m: Node = O.new()
	m.setup(run)
	_check(m.offers().is_empty(), "not offered in a mutator challenge")
	m.free()
	run.args = {}

	# counters rise from the hooks run.gd sends
	run.side = side
	side.pick("dodge")
	_check(side.kind == "dodge" and O.last_skill == "dodge" and not side.done(), "dodge picked")
	for i in 3:
		run._hook("on_perfect_dodge")
	_check(side.got == 3 and side.done(), "three perfect dodges")
	_check("3" in side.title() and "3/3" in side.hud_text(), "title and hud: %s | %s" % [side.title(), side.hud_text()])
	side.pick("finisher")
	var e: Node = U.new()
	e.hp = 5.0
	run._hook("on_hit", [e, 1.0, {"src": "melee", "finisher": true}])
	e.hp = 0.0
	run._hook("on_hit", [e, 1.0, {"src": "melee", "finisher": false}])
	_check(side.got == 0, "only a finisher that defeats counts")
	for i in 3:
		run._hook("on_hit", [e, 9.0, {"src": "arrow", "finisher": true}])
	_check(side.done(), "three finisher kills")
	side.pick("snag")
	_check(side.kind == "finisher", "a goal that was not offered cannot be picked")
	side.pick(base)
	_check(side.kind == base and O.last_skill == "", "back to the episode goal")
	side.free()
	run.free()

	run = _run(R, "ep11_bachdang938")
	side = O.new()
	side.setup(run)
	run.side = side
	side.pick("snag")
	var a: Node = U.new()
	var b: Node = U.new()
	a.hp = 50.0
	b.hp = 50.0
	run.enemies.append(a)
	run.enemies.append(b)
	a.stuck_t = 5.0
	run._hook("on_impale", [a, null])
	a.stuck_t = 0.0
	b.stuck_t = 5.0
	run._hook("on_impale", [b, null])
	_check(side.got == 1 and not side.done(), "one boat after another is not a multi-boat snag")
	a.stuck_t = 5.0
	run._hook("on_impale", [a, null])
	_check(side.done(), "two boats held at once")

	# permanent mark
	save.d.erase("skill_marks")
	_check(O.add_mark("ep11_bachdang938", "snag") and O.has_mark("ep11_bachdang938", "snag"), "mark stored")
	_check(not O.add_mark("ep11_bachdang938", "snag"), "stored once")
	_check(not O.add_mark("ep11_bachdang938", "") and not O.add_mark("ep11_bachdang938", "rescue"), "only skill goals leave a mark")

	# the briefing buttons switch the goal
	var brief: Control = load("res://src/game/briefing.gd").new()
	var box := VBoxContainer.new()
	root.add_child(box)
	brief.run = run
	side.pick("")
	brief._build_goals(box, side.offers())
	_check(brief._goal_btns.size() == side.offers().size(), "one button per goal")
	_check((brief._goal_btns["snag"] as Button).text.begins_with("★"), "an earned goal shows its mark")
	(brief._goal_btns["dodge"] as Button).pressed.emit()
	_check(side.kind == "dodge", "button picks the goal")
	box.free()
	brief.free()
	a.free()
	b.free()
	e.free()
	side.free()
	run.free()
	DirAccess.remove_absolute("user://skill_goal_tests.json")
	print("---- %s, %d failed" % ["done", _fail])
	quit(0 if _fail == 0 else 1)


func _run(R: GDScript, id: String) -> Node:
	var run: Node = R.new()
	run.ep = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/%s.json" % id))
	run.mode = run.ep["mode"]
	run.tide_mode = run.mode.get("type", "waves") == "tide_stakes"
	return run
