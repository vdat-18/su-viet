extends SceneTree
## Idle cost, round 2: screens expose platform_idle() (true while nothing animates) and campaign_maps stops redrawing at rest.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/idle_cost2_tests.gd --quit-after 3000

var _fail := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  " + what)


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(844, 390)
	for n: String in ["memory", "battle_puzzle", "keymap_screen", "campaign_maps", "party", "folk_games", "courier",
			"bronze_cast", "tide_game", "crossbow", "wall_defense"]:
		var sc: Control = load("res://src/ui/%s.gd" % n).new()
		_check(sc.has_method("platform_idle"), n + " has platform_idle")
		sc.free()
	# a campaign viewer that is not playing must not redraw per frame
	var cm: Control = load("res://src/ui/campaign_maps.gd").new()
	cm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(cm)
	await process_frame
	var camps: Array = load("res://src/core/campaign_maps.gd").campaigns()
	if not camps.is_empty():
		cm.call("open", str((camps[0] as Dictionary)["id"]))
		await process_frame
		var CMS: GDScript = load("res://src/core/campaign_maps.gd")
		var camp: Dictionary = cm.get("camp")
		var clear := -1
		var marked := -1
		for si in int(cm.call("steps_count")):
			if CMS.marks_at(camp, si).is_empty():
				clear = si if clear < 0 else clear
			else:
				marked = si if marked < 0 else marked
		if clear >= 0:
			cm.set("step", clear)
		cm.set("t", 1.0)
		cm.set("playing", false)
		var cv: Control = cm.get("_canvas")
		var n := [0]
		cv.draw.connect(func(): n[0] += 1)
		for i in 30:
			cm.call("tick", 0.016)
			await process_frame
		_check(n[0] == 0, "campaign view at rest redraws %d times in 30 frames" % n[0])
		if clear >= 0:
			_check(bool(cm.call("platform_idle")), "campaign at rest without marks is idle")
		cm.set("playing", true)
		_check(not bool(cm.call("platform_idle")), "campaign playing is not idle")
		cm.set("playing", false)
		if marked >= 0 and not load("res://src/core/access.gd").reduce_motion():
			cm.set("step", marked)
			_check(not bool(cm.call("platform_idle")), "campaign with pulsing marks is not idle")
	else:
		print("campaign ids helper not found - redraw check skipped")
	print("---- idle_cost2: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)
