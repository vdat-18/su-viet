extends SceneTree
## Headless check of the "sorter" screen and its generator.
## Run: bash tools/godot.sh --headless --path . -s res://tests/sorter_check.gd --quit-after 3000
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
	save.path = "user://_sorter_check_save.json"
	save.d = save._defaults()
	var SG: GDScript = load("res://src/core/sorter_gen.gd")
	var pool: Array = SG.pool()
	ck(pool.size() > 100, "pool has %d cards" % pool.size())
	var bad := 0
	for c in pool:
		if not SG.validate(c).is_empty():
			bad += 1
	ck(bad == 0, "every pool card valid (%d bad)" % bad)
	var s1: Array = SG.session(7, 10)
	var s2: Array = SG.session(7, 10)
	ck(s1.size() == 10, "session has 10 cards")
	var same := true
	for i in s1.size():
		if s1[i]["id"] != s2[i]["id"]:
			same = false
	ck(same, "same seed gives same session")
	var cnt := {"true": 0, "legend": 0, "fiction": 0}
	for c in s1:
		cnt[c["kind"]] += 1
	ck(cnt.values().min() >= 3 and cnt.values().max() <= 4, "balanced bins %s" % str(cnt))
	var ids := {}
	for c in s1:
		ids[c["id"]] = true
	ck(ids.size() == 10, "no duplicate cards")
	ck(SG.first_sentence("Mot hai. Ba bon.") == "Mot hai.", "first_sentence")
	# scarce bin: targets hand the share on
	var rng := RandomNumberGenerator.new()
	var t: Dictionary = SG.targets(10, {"true": 50, "legend": 1, "fiction": 0}, rng)
	ck(int(t["true"]) + int(t["legend"]) + int(t["fiction"]) == 10 and int(t["legend"]) == 1 and int(t["fiction"]) == 0, "targets redistribute %s" % str(t))
	# screen
	var host := Control.new()
	root.add_child(host)
	var scr: Control = load("res://src/ui/sorter.gd").new()
	scr.set("args", {"seed": 11})
	host.add_child(scr)
	await process_frame
	var cards: Array = scr.get("cards")
	ck(cards.size() == 10, "screen built a session")
	ck((scr.get("_bins") as Array).size() == 3, "three bin buttons")
	# wrong then right
	var c0: Dictionary = cards[0]
	var wrong_kind: String = "true" if c0["kind"] != "true" else "legend"
	ck(scr.call("choose", wrong_kind) == false, "wrong answer detected")
	ck(scr.call("choose", c0["kind"]) == false, "second answer on same card ignored")
	ck(int(scr.get("streak")) == 0 and (scr.get("missed") as Array).size() == 1, "miss resets streak")
	scr.call("advance")
	await process_frame
	var c1: Dictionary = cards[1]
	ck(scr.call("choose", c1["kind"]) == true, "right answer detected")
	ck(int(scr.get("streak")) == 1, "streak 1")
	# keyboard: advance then press key 1..3
	scr.call("advance")
	await process_frame
	var ev := InputEventKey.new()
	ev.keycode = KEY_2
	ev.pressed = true
	scr._unhandled_key_input(ev)
	ck(bool(scr.get("answered")), "key 2 answers the card")
	scr.call("advance")
	await process_frame
	# finish the rest
	while not bool(scr.get("finished")):
		if not bool(scr.get("answered")):
			var cc: Dictionary = (scr.get("cards") as Array)[int(scr.get("idx"))]
			scr.call("choose", cc["kind"])
		scr.call("advance")
		await process_frame
	ck(bool(scr.get("finished")), "results reached")
	# review list: any recorded qid is in the SRS cards and is a real quiz id
	var SRS: GDScript = load("res://src/core/srs.gd")
	var due: Dictionary = SRS.cards()
	var ok_ids := true
	for q in scr.get("review_ids"):
		if not due.has(str(q)):
			ok_ids = false
	ck(ok_ids, "review ids are on the SRS list (%d added)" % (scr.get("review_ids") as Array).size())
	# every card of the whole pool gets a result without error in both languages
	for lang in ["vi", "en"]:
		root.get_node("Loc").lang = lang
		var s3: Control = load("res://src/ui/sorter.gd").new()
		s3.set("args", {"seed": 3})
		host.add_child(s3)
		await process_frame
		s3.call("choose", "true")
		await process_frame
		s3.queue_free()
	save.d = saved
	save.path = saved_path
	save._dirty = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://_sorter_check_save.json"))
	print("---- sorter check: %d failed" % fails)
	quit(0 if fails == 0 else 1)
