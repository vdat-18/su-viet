extends SceneTree
## Results voices: commander fate after a win, companion encouragement after a loss, phone layout.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/result_voice_tests.gd --quit-after 3000

const DIR := "user://_rv_tests/"
const SIZES := [Vector2i(1280, 720), Vector2i(1558, 720)]  # the second is the canvas of an 844x390 phone

var _fail := 0
var _save: Node
var _loc: Node
var _data: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	var R: GDScript = load("res://src/ui/results.gd")
	DirAccess.make_dir_recursive_absolute(DIR)
	_save.path = DIR + "save.json"
	_save.d = _save._defaults()

	for cause in ["hero", "target", "line", "rule", ""]:
		var seen := {}
		for n in R.LOSS_LINES:
			var key: String = R.loss_key(cause, n)
			var line: Dictionary = _loc._ui.get(key, {})
			_check(str(line.get("vi", "")) != "" and str(line.get("en", "")) != "", "no VI/EN for " + key)
			seen[key] = true
		_check(seen.size() == R.LOSS_LINES, "lines do not rotate for '%s'" % cause)

	for ep: Dictionary in _data.episodes:
		var who: Dictionary = R.companion(ep)
		_check(str(who["who"]) not in ["ngo_quyen", "hoang_thao"], "historical companion in " + str(ep["id"]))
		_check(_loc.pick(who["name"]) != "", "unnamed companion in " + str(ep["id"]))

	var M: GDScript = load("res://src/core/mastery_logic.gd")
	var facts: Dictionary = M.facts()
	for id: String in facts:
		_check(not (M.commander(_data.episode(id), facts).get("fate", {}) as Dictionary).is_empty(), "entry never shown: " + id)

	var no_fate := ""
	for ep: Dictionary in _data.episodes:
		if not facts.has(str(ep["id"])):
			no_fate = str(ep["id"])
			break
	for lang in ["vi", "en"]:
		_loc.lang = lang
		_loc.bilingual = true
		var fate: Dictionary = facts["ep17_bachdang1288"]
		for size: Vector2i in SIZES:
			var won: Array = await _screen(R, "ep17_bachdang1288", true, "", size)
			var text := _text(won[1])
			var more: Button = (won[1] as Control).find_child("ReadMore", true, false)
			_check(more != null, "no way to the whole fate (%s)" % lang)
			if more != null:
				more.pressed.emit()
			var whole := _text(won[1])
			_check(whole.contains(fate["vi"]) and whole.contains(fate["en"]), "ep17 win lacks the fate (%s)" % lang)
			_check(whole.contains(_loc.t("kind_true")), "the whole fate lost its truth badge")
			_check(text.contains(_loc.t("kind_true")), "fate lacks its truth badge")
			_check(not text.contains(_loc.t("lv_game_line")), "win shows a loss line")
			_inside(won[1], Vector2(size))
			won[0].queue_free()
			var lost: Array = await _screen(R, "ep17_bachdang1288", false, "target", size)
			text = _text(lost[1])
			_check(text.contains(_loc.t("lv_game_line")) and not text.contains(fate["vi"]), "loss panel wrong (%s)" % lang)
			var f: Control = lost[0].gui_get_focus_owner()
			_check(f is Button and (f as Button).text == _loc.t("btn_retry"), "retry not focused after a loss")
			_inside(lost[1], Vector2(size))
			lost[0].queue_free()
		var none: Array = await _screen(R, no_fate, true, "", SIZES[0])
		_check(not _text(none[1]).contains(_loc.t("lv_fate")), "panel without an entry: " + no_fate)
		none[0].queue_free()
		await process_frame

	var da := DirAccess.open(DIR)
	for f in da.get_files():
		da.remove(f)
	DirAccess.remove_absolute(DIR)
	print("---- result voices: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _screen(R: GDScript, ep: String, win: bool, cause: String, size: Vector2i) -> Array:
	var vp := SubViewport.new()
	vp.size = size
	root.add_child(vp)
	var c: Control = R.new()
	c.set("args", {"episode": ep, "win": win, "cause": cause, "stars": 2, "quiz_total": 3, "quiz_right": 1})
	c.theme = load("res://src/ui/ui.gd").make_theme()
	vp.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 8:
		await process_frame
	return [vp, c]


func _text(n: Node) -> String:
	var out := ""
	if n is RichTextLabel:
		out = (n as RichTextLabel).text
	elif n is Label:
		out = (n as Label).text
	for ch in n.get_children():
		out += "\n" + _text(ch)
	return out


func _inside(n: Node, size: Vector2) -> void:
	for ch in n.get_children():
		if ch is ScrollContainer or (ch is Button and (ch as Button).is_visible_in_tree()):
			var r: Rect2 = (ch as Control).get_global_rect()
			_check(Rect2(Vector2.ZERO, size).grow(1.0).encloses(r), "%s %s outside %s" % [ch.get_class(), r, size])
		if not ch is ScrollContainer:
			_inside(ch, size)
