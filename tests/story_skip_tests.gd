extends SceneTree
## A new player reaches the first battle with one press, and the skipped story stays readable.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/story_skip_tests.gd --quit-after 3000

const Wait := preload("res://tests/support/wait.gd")

var _fail := 0


func _initialize() -> void:
	await process_frame
	var fx: Node = root.get_node("Fx")
	var data: Node = root.get_node("Data")
	var loc: Node = root.get_node("Loc")
	var main: Node = (load("res://src/main.gd") as GDScript).new()
	root.add_child(main)
	await process_frame
	var first := str(data.next_episode()["id"])
	for c: Array in [[{"beats": "prologue", "then": "play_next"}, "button"],
			[{"beats": "prologue", "then": "play_next"}, "esc"],
			[{"episode": first, "beats": "intro", "then": "run"}, "button"]]:
		var save: Node = root.get_node("Save")
		(save.d["codex"] as Array).clear()
		await _go(main, fx, "story", c[0], "story.gd")
		var n: Control = main.current
		var b: Button = n._skip
		var beats: Array = n._beats.duplicate()
		if c[0]["then"] == "play_next":
			beats.append_array(data.episode(first).get("intro", []))
		_check(b.text == loc.t("btn_skip_story"), "label " + b.text)
		_check(b.focus_mode == Control.FOCUS_ALL and b.is_visible_in_tree(), "focusable")
		_check(n.get_node(n.focus_next) == b, "Tab reaches it")
		if c[1] == "button":
			b.pressed.emit()
		else:
			var ev := InputEventAction.new()
			ev.action = "ui_cancel"
			ev.pressed = true
			n._unhandled_input(ev)
		await _arrive(main, "run.gd")
		_check(main.current.get_script().resource_path.ends_with("run.gd"), "battle after " + str(c))
		_check(str(main.current.args.get("episode", "")) == first, "first episode")
		for beat: Dictionary in beats:
			for cid in beat.get("unlock", []):
				_check(save.has_codex(str(cid)), "skipped card unlocked " + str(cid))
	# history is still there
	await _go(main, fx, "listen", {}, "listen.gd")
	var listen: Node = main.current
	for id in ["_prologue", first]:
		var k: int = listen.find_entry(id)
		_check(k >= 0 and not listen.entries[k]["locked"], "readable " + id)
	# other ways into a story keep the plain Skip
	await _go(main, fx, "story", {"episode": first, "beats": "intro", "then": "watch"}, "story.gd")
	_check(main.current._skip.text == loc.t("btn_skip"), "plain skip when watching")
	print("---- story skip: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


## Wait for the screen change (fade out, swap, fade in) to finish; goto is ignored while one is running.
func _arrive(main: Node, script: String) -> void:
	await Wait.until(self, func() -> bool:
		return not main._busy and is_instance_valid(main.current) and main.current.get_script().resource_path.ends_with(script))


func _go(main: Node, fx: Node, scene: String, args: Dictionary, script: String) -> void:
	await Wait.until(self, func() -> bool: return not main._busy)
	fx.goto(scene, args)
	await _arrive(main, script)


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  " + msg)
