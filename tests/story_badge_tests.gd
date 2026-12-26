extends SceneTree
## Headless tests for the truth badges of the story screen (every beat, 1280x720 and 844x390).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/story_badge_tests.gd --quit-after 3000

var _fail := 0


func _initialize() -> void:
	await process_frame
	var data: Node = root.get_node("Data")
	var loc: Node = root.get_node("Loc")
	var save: Node = root.get_node("Save")
	save.d = save._defaults()  # "Previously..." is hidden once the episode before is done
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
						var want: Array = [str(beats[i].get("kind", ""))] if beats[i].has("kind") else []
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
						var ribbon: Control = n.get("_ribbon")
						var wants: bool = part == "intro" and not ep["id"] in ["ep00_tiensu_dongson", "ep01_hongbang"]
						_check((ribbon != null and ribbon.visible) == (wants and i == 0), where + " ribbon")
						if ribbon != null and ribbon.visible:
							var rr := ribbon.get_global_rect()
							var bottom: Control = n._name
							while not bottom is PanelContainer:
								bottom = bottom.get_parent()
							_check(Rect2(Vector2.ZERO, screen).encloses(rr), where + " ribbon off screen " + str(rr))
							_check(not rr.intersects(bottom.get_global_rect()), where + " ribbon covers the text " + str(rr))
					n.queue_free()
					await process_frame
	_check_speakers(data)
	_check(badged > 0 and plain > 0, "expected both badged and plain beats")
	print("---- story badges: %d badged, %d plain, %d failed" % [badged, plain, _fail])
	quit(0 if _fail == 0 else 1)


## Item 5.2: every battle speaker who is not the enemy commander also appears in the story,
## and the appended farewell is fiction, last, and after every older beat.
func _check_speakers(data: Node) -> void:
	var enemies := ["hoang_thao"]
	for ep: Dictionary in data.episodes:
		var id := str(ep["id"])
		var num := id.get_slice("_", 0)
		if not num in ["ep04", "ep11", "ep15", "ep16", "ep17", "ep18", "ep19", "ep19b", "ep20", "ep21"]:
			continue
		var story := {}
		for b: Dictionary in (ep["intro"] as Array) + (ep["outro"] as Array):
			story[b.get("who", "ong_su")] = true
		for v: Variant in (ep.get("barks", {}) as Dictionary).values():
			for b: Variant in (v if v is Array else [v]):
				if b is Dictionary and not b.get("who", "ong_su") in enemies:
					_check(story.has(b.get("who", "ong_su")), id + " speaker missing from story " + str(b.get("who")))
		var last: Dictionary = (ep["outro"] as Array).back()
		_check(last.get("kind", "") == "fiction" and last.get("who", "ong_su") != "ong_su", id + " farewell")


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_fail += 1
		if _fail <= 10:
			print("FAIL  " + msg)
