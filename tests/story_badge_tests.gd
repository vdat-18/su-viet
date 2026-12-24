extends SceneTree
## Headless tests for the truth badges of the story screen (every beat, 1280x720 and 844x390).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/story_badge_tests.gd --quit-after 3000

var _fail := 0


func _initialize() -> void:
	await process_frame
	var data: Node = root.get_node("Data")
	var loc: Node = root.get_node("Loc")
	# 844x390 under canvas_items + expand is a 1558x720 logical screen
	var screens := [Vector2(1280, 720), Vector2(720.0 * 844.0 / 390.0, 720)]
	var badged := 0
	var plain := 0
	for lang in ["vi", "en"]:
		loc.lang = lang
		for screen: Vector2 in screens:
			for ep: Dictionary in data.episodes:
				for part in ["intro", "outro"]:
					var n: Control = (load("res://src/ui/story.gd") as GDScript).new()
					n.set("args", {"episode": ep["id"], "beats": part})
					n.set_anchors_preset(Control.PRESET_TOP_LEFT)
					root.add_child(n)
					n.size = screen
					var beats: Array = ep.get(part, [])
					for i in beats.size():
						n._show(i)
						await process_frame
						var want: Array = []
						for cid in beats[i].get("unlock", []):
							want.append(str(data.codex.get(str(cid), {}).get("kind", "")))
						var got: Array = n.beat_kinds(beats[i])
						var where := "%s %s %d %s %s" % [ep["id"], part, i, lang, screen]
						for k in ["true", "legend", "fiction"]:
							_check((k in want) == (k in got), where + " kinds " + str(got))
						var shown: Array = n._badges.get_children()
						_check(shown.size() == got.size(), where + " badge count")
						badged += 1 if not shown.is_empty() else 0
						plain += 1 if shown.is_empty() else 0
						for l: Label in shown:
							var r := l.get_global_rect()
							_check(Rect2(Vector2.ZERO, screen).encloses(r), where + " off screen " + str(r))
					n.queue_free()
					await process_frame
	_check(badged > 0 and plain > 0, "expected both badged and plain beats")
	print("---- story badges: %d badged, %d plain, %d failed" % [badged, plain, _fail])
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_fail += 1
		if _fail <= 10:
			print("FAIL  " + msg)
