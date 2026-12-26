extends SceneTree
## Layout matrix of the results screen (docs/ui/11-ket-qua.md T3): language x win / loss x class code x canvas x text
## scale, each with a sparse and a full result. Also turns the phone while the screen is open.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/result_layout_tests.gd --quit-after 9000

const DIR := "user://_rl_tests/"
const EP := "ep17_bachdang1288"  # has a commander's fate, so the win has every block
const SIZES := [Vector2i(1280, 720), Vector2i(1558, 720)]  # the second is the canvas of an 844x390 phone
const SCALES := [100, 115, 130]
const TOUCH := 56.0
const MIN_READ := 96.0  # least height of the reading area
const EPS := 1.0

var _fail := 0
var _cases := 0
var _save: Node
var _loc: Node
var _data: Node
var _ui: GDScript
var _results: GDScript


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	_ui = load("res://src/ui/ui.gd")
	_results = load("res://src/ui/results.gd")
	DirAccess.make_dir_recursive_absolute(DIR)
	_save.path = DIR + "save.json"
	for lang: String in ["vi", "en"]:
		for win: bool in [true, false]:
			for code: bool in [false, true]:
				for size: Vector2i in SIZES:
					for scale: int in SCALES:
						for full: bool in [false, true]:
							await _case(lang, win, code, size, scale, full)
	for scale: int in SCALES:
		await _turned(scale)
	for lang: String in ["vi", "en"]:
		for win: bool in [true, false]:
			for size: Vector2i in SIZES:
				for scale: int in SCALES:
					for full: bool in [false, true]:
						await _play_case(lang, win, size, scale, full)
	await _play_in_class()
	_check(_cases == 96, "only %d of 96 cases ran" % _cases)
	var da := DirAccess.open(DIR)
	for f in da.get_files():
		da.remove(f)
	DirAccess.remove_absolute(DIR)
	print("---- result layout: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _open(lang: String, win: bool, code: bool, size: Vector2i, scale: int, full: bool, play := false) -> Array:
	_loc.lang = lang
	_loc.bilingual = true
	_save.d = _save._defaults()
	_save.d["text_scale"] = scale
	_save.d["merit"] = 500
	if code:
		_save.d["class_lesson"] = _results.CL.encode_lesson([EP], true)
		_save.d["class_nick"] = "LAN3"
	var args := {"episode": EP, "win": win, "stars": 3 if win else 0, "quiz_total": 3, "quiz_right": 1, "time": 95,
		"kills": 12, "merit": 20, "cause": "" if win else "target"}
	if play:  # what run.gd sends from a battle in "Chơi thôi"
		_save.d["learn"] = false
		args.merge({"learn": false, "quiz_total": 0, "quiz_right": 0, "best_combo": 23}, true)
	if full:
		var missed: Array = _data.quiz.slice(0, 2).map(func(q): return str(q["id"]))
		args.merge({"kills": 188, "stuck_kills": 46, "merit": 1240, "time": 1295, "helper": true, "bonus": win,
			"side": _side(), "difficulty": "easy", "missed": missed, "scrolls": _data.codex.keys().slice(0, 2)}, true)
	var vp := SubViewport.new()
	vp.size = size
	root.add_child(vp)
	var c: Control = _results.new()
	c.set("args", args)
	c.theme = _ui.make_theme()
	vp.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if full:  # the two web-only buttons, which no headless run gets by itself
		for key: String in ["wg_shot_btn", "share_btn"].slice(0, 2 if win else 1):
			var b: Button = _ui.quiet(c._step("", key, func(): pass, 150))
			b.custom_minimum_size = Vector2(280 if size.x >= 1500 else 150, 56)
			c._next.add_child(b)
	await _settle()
	return [vp, c]


## The page fits large text over a few frames.
func _settle() -> void:
	for i in 10:
		await process_frame


## The longest side goal there is in this language (the sentences of game/objectives.gd).
func _side() -> String:
	var best := ""
	for key: String in ["side_rescue", "side_officers", "side_keep_allies", "side_no_hurt_target", "side_scrolls", "skg_dodge", "skg_finisher", "skg_snag"]:
		_check(_loc._ui.has(key), "no side goal text " + key)
		var text: String = _loc.t(key).replace("%d", "12").replace("%%", "%")
		if text.length() > best.length():
			best = text
	return best


func _case(lang: String, win: bool, code: bool, size: Vector2i, scale: int, full: bool) -> void:
	_cases += 1
	var tag := "%s %s code=%s %d %d%% %s" % [lang, "win" if win else "loss", code, size.x, scale, "full" if full else "short"]
	var s: Array = await _open(lang, win, code, size, scale, full)
	var c: Control = s[1]
	_layout(c, size, tag)
	var made: Array = _save.get_v("class_results", [])
	_check(made.size() == (1 if code else 0), tag + ": %d class results" % made.size())
	if code and not made.is_empty():
		_check(c.find_children("*", "Label", true, false).any(func(l): return l.text == str(made[0]["code"])), tag + ": class code not shown")
	_check(c.platform_idle() or win, tag + ": a loss is not idle")
	var main: Button = c._steps[0]
	_check(main.text == _loc.t("btn_next_ep" if win else "btn_retry"), "%s: main action is '%s'" % [tag, main.text])
	_check(s[0].gui_get_focus_owner() == main, tag + ": main action has no focus")
	for state: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
		var face: StyleBoxFlat = main.get_theme_stylebox("normal") as StyleBoxFlat
		if face != null:
			_check(_contrast(main.get_theme_color(state), face.bg_color) >= 4.5, "%s: main label pale (%s)" % [tag, state])
	s[0].queue_free()
	await process_frame


## "Chơi thôi": the same layout rules, no quiz row, the history closed behind one line and whole once opened.
func _play_case(lang: String, win: bool, size: Vector2i, scale: int, full: bool) -> void:
	var tag := "play %s %s %d %d%% %s" % [lang, "win" if win else "loss", size.x, scale, "full" if full else "short"]
	var s: Array = await _open(lang, win, false, size, scale, full, true)
	var c: Control = s[1]
	_layout(c, size, tag)
	var ep: Dictionary = _data.episode(EP)
	_check(not _shows(c, _loc.t("res_quiz")) and not _shows(c, "0/0"), tag + ": a quiz row")
	_check(_shows(c, "23"), tag + ": best combo not in the ledger")
	_check(c._steps[0].text == _loc.t("btn_next_ep" if win else "btn_retry"), tag + ": wrong main action")
	_check(s[0].gui_get_focus_owner() == c._steps[0], tag + ": main action has no focus")
	_check(not c._steps.any(func(b): return b.text in [_loc.t("btn_codex"), _loc.t("btn_tutor")]), tag + ": lessons among the next steps")
	var line: Button = c.find_child("TrueStoryLine", true, false)
	var more: Control = c.find_child("TrueStory", true, false)
	if line == null or more == null:
		_check(false, tag + ": no true story line")
	else:
		var fact: String = _loc.pick(ep["recap"][0])
		_check(line.text == _loc.t("learn_true_story") and line.is_visible_in_tree(), tag + ": the line is not shown")
		_check(not more.visible and not _shows(c, fact) and not _shows(c, _loc.t("recap_title")), tag + ": history not folded")
		line.pressed.emit()
		await _settle()
		_layout(c, size, tag + " open")
		_check(_shows(c, _loc.t("recap_title")), tag + ": no recap when opened")
		for p: Dictionary in ep["recap"]:
			_check(_shows(c, _loc.pick(p)), tag + ": a recap line is missing")
		var source := str(ep["codex"][0]["source"]).get_slice(";", 0).strip_edges()
		_check(source != "" and _shows(c, source), tag + ": no source")
		if win:
			_check(_shows(c, _loc.t("lv_fate")) and _shows(c, _loc.t("kind_true")), tag + ": fate or its label missing")
		var sc: ScrollContainer = c.find_child("ReadSheet", true, false).get_child(0)
		_check(absf(more.global_position.y - sc.global_position.y) <= 24.0, "%s: opened %.0f px off" % [tag, more.global_position.y - sc.global_position.y])
		line.pressed.emit()
		await _settle()
		_check(not more.visible and sc.scroll_vertical == 0, tag + ": does not close")
	s[0].queue_free()
	await process_frame


## A lesson of someone who normally just plays is a learning lesson, and the class pages say so.
func _play_in_class() -> void:
	var s: Array = await _open("vi", true, true, SIZES[0], 100, false, true)
	_check(s[1].find_child("TrueStoryLine", true, false) == null and _shows(s[1], _loc.t("recap_title")), "class: history folded")
	s[0].queue_free()
	for learn: bool in [true, false]:
		for mode: String in ["join", "class"]:
			for scale: int in SCALES:
				_save.d["learn"] = learn
				_save.d["text_scale"] = scale
				var vp := SubViewport.new()
				vp.size = SIZES[0]
				root.add_child(vp)
				var c: Control = _results.CL.new()
				c.set("args", {"mode": mode})
				c.theme = _ui.make_theme()
				vp.add_child(c)
				c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				await _settle()
				var line: Control = c.find_child("ModeLine", true, false)
				_check((line == null) == learn, "%s, learn=%s: wrong mode line" % [mode, learn])
				if line != null:
					_check(line.get("text") == _loc.t("learn_locked"), mode + ": wrong words")
					_check(Rect2(Vector2.ZERO, Vector2(SIZES[0])).encloses(line.get_global_rect()), "%s %d%%: mode line off the page" % [mode, scale])
				vp.queue_free()
				await process_frame


## Is this text on the screen (scrolled away counts, folded does not)?
func _shows(c: Control, text: String) -> bool:
	for l: Control in c.find_children("*", "Label", true, false) + c.find_children("*", "RichTextLabel", true, false):
		var has: String = l.get_parsed_text() if l is RichTextLabel else l.text
		if l.is_visible_in_tree() and has.contains(text):
			return true
	return false


## A phone turned with the screen open: the buttons move between row and column, focus stays.
func _turned(scale: int) -> void:
	var s: Array = await _open("vi", true, true, SIZES[0], scale, true)
	for i in [1, 0]:
		s[0].size = SIZES[i]
		await _settle()
		_layout(s[1], SIZES[i], "turned to %d %d%%" % [SIZES[i].x, scale])
		_check(s[0].gui_get_focus_owner() == s[1]._steps[0], "turned to %d: focus lost" % SIZES[i].x)
	s[0].queue_free()
	await process_frame


func _layout(c: Control, size: Vector2i, tag: String) -> void:
	var canvas := Rect2(Vector2.ZERO, Vector2(size)).grow(EPS)
	var sheet: Control = c.find_child("PrintSheet", true, false)
	var read: Control = c.find_child("ReadSheet", true, false)
	var next: Control = c.find_child("NextStep", true, false)
	if sheet == null or read == null or next == null:
		_check(false, tag + ": a part is missing")
		return
	var scroller: ScrollContainer = read.get_child(0)
	for part: Control in [sheet, read, next, scroller]:
		_check(canvas.encloses(part.get_global_rect()), "%s: %s outside %s" % [tag, part.name, part.get_global_rect()])
	_check(scroller.get_global_rect().size.y >= MIN_READ - EPS, "%s: %.0f left to read in" % [tag, scroller.get_global_rect().size.y])
	_check(scroller.get_child(0).size.x <= scroller.size.x + EPS, tag + ": text wider than its scroller")

	_check((next is VBoxContainer) == (size.x >= 1500), tag + ": wrong shape of the next steps")
	_check(next.get_child(0) == c._steps[0], tag + ": main action is not first")
	# global sizes on purpose: a page that shrinks to fit its large text (UI._fit_page) shrinks the touch targets too
	var buttons := c.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
	for i in buttons.size():
		var b: Button = buttons[i]
		var r := b.get_global_rect()
		_check(r.size.y >= TOUCH - 0.5, "%s: '%s' is %.0f high" % [tag, b.text, r.size.y])
		_check(b.size.x + EPS >= b.get_combined_minimum_size().x, "%s: '%s' squeezed" % [tag, b.text])
		if scroller.is_ancestor_of(b):
			_check(r.position.x >= scroller.global_position.x - EPS and r.end.x <= scroller.get_global_rect().end.x + EPS, "%s: '%s' off the sheet" % [tag, b.text])
			continue
		_check(canvas.encloses(r), "%s: '%s' outside %s" % [tag, b.text, r])
		for j in range(i + 1, buttons.size()):
			if not scroller.is_ancestor_of(buttons[j]):
				_check(not r.grow(-EPS).intersects(buttons[j].get_global_rect()), "%s: '%s' over '%s'" % [tag, b.text, buttons[j].text])

	# the parts stand beside or under each other
	var parts: Array = [sheet]
	parts.append_array(c._right.get_children())
	if not parts.has(next):
		parts.append(next)
	for i in parts.size():
		for j in range(i + 1, parts.size()):
			_check(not parts[i].get_global_rect().grow(-EPS).intersects(parts[j].get_global_rect()), "%s: %s over %s" % [tag, parts[i].name, parts[j].name])

	# nothing on the award print is cut off, and the portrait is still a portrait
	var paper := sheet.get_global_rect().grow(EPS)
	for l: Control in sheet.find_children("*", "Label", true, false) + sheet.find_children("*", "RichTextLabel", true, false):
		if not l.is_visible_in_tree() or _in_seal(l, sheet):
			continue
		_check(paper.encloses(l.get_global_rect()), "%s: '%s' off the print" % [tag, l.get("text")])
		_check(l.size.y + EPS >= l.get_combined_minimum_size().y, "%s: '%s' cut" % [tag, l.get("text")])
	_check((sheet.find_child("Plate", true, false) as Control).size.y >= 109.0, tag + ": no room for the portrait")

	# a frame never stands inside another frame
	var frame: StyleBox = c.theme.get_stylebox("panel", "PanelContainer")
	for p: Control in c.find_children("*", "PanelContainer", true, false):
		if p.get_theme_stylebox("panel") != frame:
			continue
		var up := p.get_parent()
		while up != c:
			_check(not (up is PanelContainer and up.get_theme_stylebox("panel") == frame), "%s: frame %s inside frame %s" % [tag, p.name, up.name])
			up = up.get_parent()


func _in_seal(l: Node, sheet: Node) -> bool:
	var seal := sheet.find_child("Seal", true, false)
	return seal != null and (seal == l or seal.is_ancestor_of(l))


func _contrast(a: Color, b: Color) -> float:
	var x := a.srgb_to_linear().get_luminance() + 0.05
	var y := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(x, y) / minf(x, y)
