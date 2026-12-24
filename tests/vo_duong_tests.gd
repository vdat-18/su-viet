extends SceneTree
## Headless tests for the "Vo duong / How to fight" screen.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/vo_duong_tests.gd --quit-after 3000

var _fail := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL ", what)


func _initialize() -> void:
	await process_frame
	var run_src := FileAccess.get_file_as_string("res://src/game/run.gd")
	_check(run_src.contains("dash_t = 0.2"), "DASH_T mirror: run.gd dash length changed")
	var scr: GDScript = load("res://src/ui/vo_duong.gd")
	_check(load("res://src/main.gd").SCENES.has("vo_duong"), "route in SCENES")
	var loc: Node = root.get_node("Loc")
	for lang in ["vi", "en"]:
		loc.lang = lang
		var s: Control = scr.new()
		root.add_child(s)
		await process_frame
		for w in s.WEAPON_IDS:
			for tp in s.TOPICS:
				s.set_weapon(w)
				s.show_topic(tp)
				var lines: Array = s.lines_for(tp, w)
				_check(not lines.is_empty(), "%s %s %s empty" % [lang, w, tp])
				for l in lines:
					var text := str(l[0])
					_check(not text.contains("vd_") and not text.contains("%s") and not text.contains("%d") and text != "", "%s %s %s bad line: %s" % [lang, w, tp, text])
				await process_frame
		s.set_weapon("giao")
		var fin := str(s.lines_for("finisher", "giao")[0][0])
		_check(fin.contains(str(s.CL.FINISH["giao"]["every"])), "finisher number comes from CombatLogic")
		s.queue_free()
		await process_frame
	print("VO_DUONG %d failed" % _fail)
	quit(0 if _fail == 0 else 1)
