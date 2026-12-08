extends SceneTree
## Headless check for the strategy codex screen (src/ui/tactics_codex.gd, data src/data/tactics_codex.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/tactics_codex_check.gd --quit-after 3000
## The route "tactics_codex" may not be registered in src/main.gd yet, so the screen is instantiated by hand
## under a Control. Exit code is non-zero when anything fails. The save is never written.

const SCRIPT := "res://src/ui/tactics_codex.gd"
var _pass := 0
var _fail := 0
var _loc: Node
var _save: Node


func _initialize() -> void:
	await process_frame
	_loc = root.get_node("Loc")
	_save = root.get_node("Save")
	var before := JSON.stringify(_save.d)
	var tests: Array[Callable] = [test_data_valid, test_questions, test_quiz_ids, test_episode_lookup, test_ui_keys]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	await _screen_test()
	if before != JSON.stringify(_save.d):
		_fail += 1
		print("FAIL  save was modified")
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _chk(errs: Array, cond: bool, what: String) -> void:
	if not cond:
		errs.append(what)


func _logic() -> Control:
	var s: Control = Control.new()
	s.set_script(load(SCRIPT))
	s.call("load_data")
	return s


func test_data_valid() -> Array:
	var e: Array = []
	var s := _logic()
	for m in s.call("validate"):
		e.append(m)
	_chk(e, (s.call("items") as Array).size() >= 10, "at least 10 items")
	s.free()
	return e


func test_questions() -> Array:
	var e: Array = []
	var s := _logic()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for it in s.call("items"):
		var q: Dictionary = s.call("question_for", str(it["id"]), rng)
		var ch: Array = q["choices"]
		_chk(e, ch.size() == 4, "%s: 4 choices" % it["id"])
		_chk(e, ch.has(q["answer"]), "%s: answer among the choices" % it["id"])
		var uniq := {}
		for c in ch:
			uniq[c] = true
		_chk(e, uniq.size() == ch.size(), "%s: choices are unique" % it["id"])
		# the clue must not contain the strategy's own name (it would give the answer away)
		var nm := str((it["name"] as Dictionary)["vi"]).to_lower()
		_chk(e, not str(q["clue"]["vi"]).to_lower().contains(nm), "%s: clue leaks the name" % it["id"])
	_chk(e, (s.call("question_for", "nope") as Dictionary).is_empty(), "unknown id gives an empty question")
	s.free()
	return e


func test_quiz_ids() -> Array:
	var e: Array = []
	var s := _logic()
	var ids: Array = s.call("quiz_ids", 6)
	_chk(e, ids.size() == 6, "6 ids")
	var uniq := {}
	for i in ids:
		uniq[i] = true
	_chk(e, uniq.size() == 6, "ids unique")
	_chk(e, (s.call("quiz_ids", 99) as Array).size() == (s.call("items") as Array).size(), "capped at the item count")
	s.free()
	return e


func test_episode_lookup() -> Array:
	var e: Array = []
	var s := _logic()
	var names: Array = []
	for it in s.call("items_for_episode", "ep17_bachdang1288"):
		names.append(it["id"])
	_chk(e, names.has("coc_ngam") and names.has("cat_tiep_te"), "ep17 lists coc_ngam and cat_tiep_te")
	_chk(e, (s.call("items_for_episode", "ep01_hongbang") as Array).is_empty(), "ep01 has none")
	var same: Dictionary = s.get("_same")
	_chk(e, same.get("a") == "ep11_bachdang938" and same.get("b") == "ep17_bachdang1288", "938 vs 1288 cross-link")
	s.free()
	return e


func test_ui_keys() -> Array:
	var e: Array = []
	var f := FileAccess.open("res://src/data/ui/tactics_codex.json", FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	_chk(e, d is Dictionary, "ui file parses")
	if d is Dictionary:
		for k in d:
			var v: Variant = d[k]
			_chk(e, v is Dictionary and str(v.get("vi", "")) != "" and str(v.get("en", "")) != "", "string " + str(k))
			_chk(e, _loc._ui.has(k), "Loc loaded " + str(k))
			for ch in str(v.get("vi", "")) + str(v.get("en", "")):
				_chk(e, ch.unicode_at(0) < 0x2000 or ch.unicode_at(0) > 0x1F000 or ch == "–", "no emoji in " + str(k))
	for k in ["tc_title", "tc_lab_true", "tc_lab_disputed", "tc_lab_game", "tc_quiz_title", "tc_wrong"]:
		_chk(e, _loc._ui.has(k), "key present " + k)
	return e


func _count_text(n: Node, needle: String) -> int:
	var c := 0
	if (n is Label and (n as Label).text.contains(needle)) or (n is Button and (n as Button).text.contains(needle)):
		c += 1
	for ch in n.get_children():
		c += _count_text(ch, needle)
	return c


func _screen_test() -> void:
	var errs: Array = []
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(holder)
	var screen: Control = Control.new()
	screen.set_script(load(SCRIPT))
	screen.set("args", {"item": "coc_ngam"})
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(screen)
	await process_frame
	await process_frame
	_chk(errs, screen.get("_cur") == "coc_ngam", "opens on the requested item")
	_chk(errs, _count_text(screen, "Cọc ngầm theo thủy triều") >= 1, "item name shown")
	_chk(errs, _count_text(screen, _loc._ui["tc_h_same"]["vi"]) == 1, "coc_ngam shows the 938 vs 1288 cross-link")
	_chk(errs, _count_text(screen, _loc._ui["tc_compare"]["vi"]) == 1, "compare button shown")
	_chk(errs, _count_text(screen, _loc._ui["tc_draft"]["vi"]) == 1, "draft note shown")
	for it in screen.call("items"):
		screen.call("show_item", str(it["id"]))
		await process_frame
		_chk(errs, screen.get("_cur") == it["id"], "show_item %s" % it["id"])
		if str(it["id"]) != "coc_ngam":
			_chk(errs, _count_text(screen, _loc._ui["tc_h_same"]["vi"]) == 0, "%s has no cross-link block" % it["id"])
	# one-question check on an item
	screen.call("start_quiz", ["phuc_kich"])
	await process_frame
	_chk(errs, _count_text(screen, _loc._ui["tc_which"]["vi"]) == 1, "question shown")
	_chk(errs, screen.call("_answer", "phuc_kich"), "right answer accepted")
	_chk(errs, not screen.call("_answer", "du_hang"), "second answer ignored")
	_chk(errs, screen.get("_score") == 1, "score is 1")
	screen.call("_on_next")
	await process_frame
	_chk(errs, _count_text(screen, _loc._ui["tc_score"]["vi"].replace("%d", "1", ).replace("%d", "1")) == 1, "single-question score screen")
	# wrong answer shows the right one
	screen.call("start_quiz", ["du_hang"])
	await process_frame
	_chk(errs, not screen.call("_answer", "tien_phat"), "wrong answer rejected")
	_chk(errs, _count_text(screen, "Dụ hàng bằng thư") >= 1, "feedback names the right answer")
	# full mixed round, all correct
	screen.call("start_quiz")
	await process_frame
	var ids: Array = screen.get("_quiz")
	_chk(errs, ids.size() == 6, "mixed round has 6 questions")
	for i in ids.size():
		_chk(errs, screen.call("_answer", str(ids[i])), "answer %d" % i)
		screen.call("_on_next")
		await process_frame
	_chk(errs, screen.get("_score") == 6, "perfect score")
	# English mode renders too
	_loc.set_language("en")
	screen.call("show_item", "than_toc")
	await process_frame
	_chk(errs, _count_text(screen, "Lightning march") >= 1, "English name shown in en mode")
	_loc.set_language("vi")
	holder.queue_free()
	await process_frame
	for m in errs:
		_fail += 1
		print("FAIL  screen: %s" % m)
	if errs.is_empty():
		_pass += 1
		print("PASS  screen")
