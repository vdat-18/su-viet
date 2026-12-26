extends SceneTree
## Headless tests for the mini-game shell (src/ui/game_shell.gd, docs/ui/14-khung-tro-choi-phu.md T1).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/game_shell_tests.gd --quit-after 9000

const SIZES := [Vector2i(1280, 720), Vector2i(1558, 720), Vector2i(844, 390)]  # the last is a raw small viewport
const LANGS := [["vi", false], ["en", false], ["vi", true]]
const TOUCH := 56.0
const EPS := 1.0

var S: GDScript
var U: GDScript
var PAL: GDScript
var PLAT: GDScript
var _save: Node
var _loc: Node
var _pass := 0
var _e: Array = []
var _fail := 0
var _vp: SubViewport
var _screen: Control
var _content: VBoxContainer
var _helped: Array = []
var _clicks := 0


func _initialize() -> void:
	await process_frame
	S = load("res://src/ui/game_shell.gd")
	U = load("res://src/ui/ui.gd")
	PAL = load("res://src/core/palette.gd")
	PLAT = load("res://src/core/platform.gd")
	if not S.can_instantiate():
		print("---- 1 failed: game_shell.gd does not compile")
		quit(1)
		return
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path := str(_save.path)
	var was := [_loc.lang, _loc.bilingual]
	_save.path = "user://_game_shell_tests_save.json"
	var tests: Array[Callable] = [test_tier, test_header_fit, test_strings, test_matrix, test_long_title, test_focus, test_help,
		test_help_keys, test_stat, test_bump, test_plaque_steps_aside, test_finish, test_buttons, test_not_won, test_skip, test_idle,
		test_reduced, test_two_columns, test_settles, test_plain_card, test_turned, test_broad_extra, test_cheer, test_contrast, test_nodes, test_plain_page]
	for t in tests:
		_save.d = _save._defaults()
		_loc.lang = "vi"
		_loc.bilingual = false
		_e = []
		await t.call()
		_close()
		for m: String in _e:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if _e.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	_loc.lang = was[0]
	_loc.bilingual = was[1]
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func ok(cond: bool, msg: String) -> void:
	if not cond:
		_e.append(msg)


# ---- a pretend game

func _open(size := Vector2i(1280, 720), title := "Hỏi nhanh 60 giây", opts := {}, body_button := true) -> void:
	_close()
	_vp = SubViewport.new()
	_vp.size = size
	root.add_child(_vp)
	_screen = Control.new()
	_screen.theme = U.make_theme()
	_vp.add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var o := {"help": _steps(), "keys": "Phím mũi tên trái / phải, hoặc A / D", "on_help": func(v: bool): _helped.append(v)}
	o.merge(opts, true)
	_helped = []
	_clicks = 0
	_content = S.open(_screen, title, "explore", o)
	if body_button:
		var b: Button = U.button("Đáp án", func(): _clicks += 1)
		b.name = "Answer"
		_content.add_child(b)


func _close() -> void:
	if is_instance_valid(_vp):
		_vp.free()
	_vp = null


func _steps() -> Array:
	return [{"vi": "Mỗi câu có hai đáp án. Chọn đáp án đúng thật nhanh.", "en": "Each question has two answers. Pick the right one fast."},
		{"vi": "Đúng liên tiếp thì được cộng thêm điểm.", "en": "Right answers in a row score extra."},
		{"vi": "Hết 60 giây thì dừng.", "en": "The round ends after 60 seconds."}]


func _intro_spec(more := {}) -> Dictionary:
	var d := {"steps": _steps(), "keys": "A / D", "best": "Kỷ lục: 24", "stars": 2, "stars_total": 3, "seal": "done",
		"start_text": "Bắt đầu", "start": func(): _clicks += 1, "note": "Bản nháp, chờ giáo viên duyệt."}
	d.merge(more, true)
	return d


func _end_spec(more := {}) -> Dictionary:
	var d := {"won": true, "head": "Hết giờ!", "score": 18, "best": "Kỷ lục: 24", "stars": 3, "stars_total": 3,
		"stats": ["Đúng 14/17 · Chuỗi dài nhất 6"],
		"learn": ["[color=#3f6b3a]● Thật[/color] " + "Một dòng sử của trò chơi, đủ dài để phải xuống dòng trên thẻ. ".repeat(3), "Dòng thứ hai."],
		"buttons": [["Màn tiếp", func(): _clicks += 1, "primary", "Next"], ["Thoát", func(): pass, "quiet"],
			["Chia sẻ", func(): pass, "", "Share"], ["Chơi lại", func(): pass, "", "Again"]]}
	d.merge(more, true)
	return d


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _sec(t: float) -> void:
	await create_timer(t).timeout


func _nd(n: String) -> Control:
	return _screen.find_child(n, true, false) as Control


func _all(n: Node, cls: String) -> Array:
	return n.find_children("*", cls, true, false).filter(func(c): return (c as Control).is_visible_in_tree())


func _window() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(_vp.size)).grow(EPS)


func _check_layout(what: String) -> void:
	var row: Control = _content.get_parent().get_child(0)
	ok(absf(row.size.y * row.get_global_transform().get_scale().y - TOUCH) <= EPS or row.get_global_transform().get_scale().y < 1.0,
		"%s: header is %s high" % [what, row.size.y])
	ok(_window().encloses(row.get_global_rect()), "%s: header leaves the window %s" % [what, row.get_global_rect()])
	ok(U.is_back(row.get_child(0)), what + ": the first header child is the back button")
	for b: Button in _all(_screen, "Button"):
		ok(b.size.y >= TOUCH - 0.1, "%s: button '%s' is %s high" % [what, b.text, b.size.y])
		if not _in_scroll(b):
			ok(_window().encloses(b.get_global_rect()), "%s: button '%s' leaves the window %s" % [what, b.text, b.get_global_rect()])
	for n: String in ["ShellIntro", "ShellEnd", "ShellHelpCard", "ShellSeal"]:
		var c := _nd(n)
		if c != null:
			ok(_window().encloses(c.get_global_rect()), "%s: %s leaves the window %s" % [what, n, c.get_global_rect()])


func _in_scroll(n: Node) -> bool:
	while n != _screen:
		if n is ScrollContainer:
			return true
		n = n.get_parent()
	return false


func _red() -> int:
	var b: Button = U.primary(U.button("x", func(): pass))
	var face := b.get_theme_stylebox("normal")
	b.free()
	return _all(_screen, "Button").filter(func(b): return b.get_theme_stylebox("normal") == face).size()


# ---- pure helpers

func test_tier() -> void:
	for r: Array in [[false, true, 3, 3, ""], [true, false, -1, 0, "done"], [true, true, -1, 0, "best"], [true, false, 3, 3, "best"],
			[true, false, 2, 3, "good"], [true, false, 1, 3, "done"], [true, true, 1, 3, "good"], [true, false, 0, 3, "done"],
			[true, true, -1, 3, "best"], [true, false, 1, 1, "best"]]:
		var got: String = S.tier(r[0], r[1], r[2], r[3])
		ok(got == r[4], "tier%s = %s" % [r, got])


func test_header_fit() -> void:
	var segs := [120.0, 80.0, 90.0]
	var o: Dictionary = S.header_fit(1200.0, 300.0, 180.0, 0.0, segs)
	ok(o == {"rule": true, "big_title": true, "help_words": true, "help": true, "segs": 3}, "roomy: %s" % o)
	o = S.header_fit(1200.0, 300.0, 0.0, 0.0, [])
	ok(o["rule"] and not o["help"] and o["segs"] == 0, "bare: %s" % o)
	# gives way one thing at a time, in this order
	var order: Array = []
	var last: Dictionary = S.header_fit(2000.0, 300.0, 180.0, 60.0, segs)
	for w in range(2000, 100, -1):
		var now: Dictionary = S.header_fit(float(w), 300.0, 180.0, 60.0, segs)
		for k: String in now:
			if now[k] != last[k]:
				order.append(k)
		last = now
	ok(order == ["rule", "big_title", "help_words", "segs", "segs", "help", "segs"], "order: %s" % [order])
	for w: float in [1500.0, 1200.0, 900.0, 764.0]:
		o = S.header_fit(w, 300.0, 180.0, 0.0, segs)
		ok(S._header_need(o, 300.0, 180.0, 0.0, segs) <= w, "fits %s: %s" % [w, o])


func test_strings() -> void:
	for k: String in ["shell_help", "shell_got_it", "shell_learned", "shell_seal_done", "shell_seal_good", "shell_seal_best", "tip_shell_help"]:
		var e: Dictionary = _loc._ui.get(k, {})
		ok(str(e.get("vi", "")) != "" and str(e.get("en", "")) != "", k)


# ---- layout

func test_matrix() -> void:
	for size: Vector2i in SIZES:
		for lang: Array in LANGS:
			for scale: int in [100, 115, 130]:
				_loc.lang = lang[0]
				_loc.bilingual = lang[1]
				_save.d["text_scale"] = scale
				var at := "%s %s %d%%" % [size, lang, scale]
				_open(size)
				for s: Array in [["score", "coin", "12 điểm"], ["life", "heart", "3"], ["time", "", "0:42"]]:
					(S.stat(_content, s[0], s[1]) as Label).text = s[2]
				await _frames(4)
				_check_layout(at + " play")
				ok(_nd("ShellPlaque").visible and _nd("ShellHelp").visible, at + ": plaque and help show")
				_nd("Answer").free()
				S.intro(_content, _intro_spec())
				await _frames(6)
				_check_layout(at + " intro")
				ok(_nd("ShellStart") != null and _red() == 1, at + " intro: one red button")
				_content.get_child(0).free()
				S.finish(_content, _end_spec())
				await _frames(6)
				_check_layout(at + " end")
				ok(_red() == 1, at + " end: %d red buttons" % _red())
				(_nd("ShellHelp") as Button).pressed.emit()
				await _frames(4)
				_check_layout(at + " help")


func test_long_title() -> void:
	for size: Vector2i in SIZES:
		_open(size, "Một cái tên trò chơi rất dài về lịch sử")
		var l: Label = S.stat(_content, "score", "coin")
		l.text = "12 điểm"
		(S.stat(_content, "time") as Label).text = "0:42"
		await _frames(4)
		var row: Control = _content.get_parent().get_child(0)
		ok(row.size.y <= TOUCH + EPS, "row height at %s" % size)
		if size.x >= 1280:
			ok(l.is_visible_in_tree() and _window().encloses(row.get_global_rect()), "score stays at %s" % size)
		var before := [row.size, (_nd("ShellPlaque") as Control).size]
		_content.get_meta("shell").fit()
		await _frames(3)
		ok(before == [row.size, (_nd("ShellPlaque") as Control).size], "fitting twice changes nothing at %s" % size)


func test_two_columns() -> void:
	_open(Vector2i(1558, 720))
	var o: Button = U.button("Dễ", func(): pass)
	S.intro(_content, _intro_spec({"extra": o}))
	await _frames(5)
	var card := _nd("ShellIntro")
	ok(absf(card.size.x - S.CARD_W_WIDE) <= EPS, "wide card %s" % card.size)
	var start := _nd("ShellStart")
	ok(start.size.y >= 84.0 and start.global_position.x > card.get_global_rect().get_center().x, "start under the right thumb")
	ok(o.global_position.x > _nd("ShellSteps").get_global_rect().end.x, "options stand beside the steps")
	card.get_parent().free()
	S.finish(_content, _end_spec())
	await _frames(5)
	ok(_nd("Next").global_position.y < _nd("Again").global_position.y, "main action on top")
	_open()
	S.finish(_content, _end_spec())
	await _frames(5)
	ok(absf(_nd("ShellEnd").size.x - 760.0) <= EPS, "desktop card %s" % _nd("ShellEnd").size)
	ok(_nd("Next").global_position.x > _nd("Again").global_position.x, "main action last in the row")
	ok(absf(_nd("Next").size.x - _nd("Share").size.x) <= EPS, "equal widths")


## A text that wraps only beside the scrollbar must not show and hide the bar for ever.
func test_settles() -> void:
	for size: Vector2i in [Vector2i(1558, 720), Vector2i(1280, 720)]:
		for n in range(14, 60):
			_open(size, "Hỏi nhanh", {}, false)
			var own: Label = U.label("ta và nó " + "cùng đi ".repeat(n), U.T_BODY)  # no width of its own
			S.finish(_content, {"won": true, "head": "Xong", "stars": 2, "score": 5, "stats": ["Đúng 3/4"],
				"learn": ["a"], "body": own, "buttons": [["Thoát", func(): pass, "quiet"]]})
			var sorts := [0]
			var box: Container = _nd("ShellEnd").get_parent()
			await _frames(3)
			box.sort_children.connect(func(): sorts[0] += 1)
			await _frames(4)
			ok(sorts[0] <= 2, "%d words at %s: still laying out (%d)" % [n * 2, size, sorts[0]])
			ok(own.size.x > 300.0, "%d words at %s: text is %.0f wide" % [n * 2, size, own.size.x])


## Won, but no stars, score or seal: no empty tween is left behind.
func test_plain_card() -> void:
	_open()
	S.finish(_content, {"won": true, "head": "Xong", "seal": "", "buttons": [["Thoát", func(): pass, "quiet"]]})
	await _frames(4)
	ok(_nd("ShellEnd").get_parent()._show == null, "nothing to play")


func test_turned() -> void:
	_open(Vector2i(1280, 720))
	S.intro(_content, _intro_spec({"extra": U.button("Dễ", func(): pass)}))
	await _frames(4)
	_nd("ShellStart").grab_focus()
	for size: Vector2i in [Vector2i(1558, 720), Vector2i(1280, 720)]:
		_vp.size = size
		await _frames(5)
		_check_layout("turned to %s" % size)
		ok(absf(_nd("ShellIntro").size.x - (S.CARD_W_WIDE if size.x > 1500 else 760.0)) <= EPS, "card width after turning")
		ok(_vp.gui_get_focus_owner() == _nd("ShellStart"), "focus after turning")


func test_broad_extra() -> void:
	for size: Vector2i in SIZES:
		_open(size, "Trò chơi", {}, false)
		var grid := GridContainer.new()
		grid.columns = 5
		for i in 30:
			grid.add_child(U.button("Màn %d" % (i + 1), func(): pass, Vector2(110, 64)))
		S.intro(_content, {"steps": _steps(), "extra": grid})
		await _frames(6)
		_check_layout("levels %s" % size)
		ok((_vp.gui_get_focus_owner() as Button).text == "Màn 1", "without a start button the first level has the focus")
		ok(_in_scroll(grid), "levels scroll inside the card")
		ok((grid.get_parent().get_parent() as ScrollContainer).scroll_vertical == 0, "the rules are not scrolled away")
		var beside := _nd("ShellSteps").global_position.x > grid.global_position.x + 300.0
		ok(beside == (size.x > 1500), "rules beside the levels only on a wide canvas (%s)" % size)
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1558, 720)]:  # and back when the phone is turned
		_vp.size = size
		await _frames(6)
		_check_layout("levels turned %s" % size)
		ok(_nd("ShellSteps").is_visible_in_tree() and _all(_screen, "GridContainer").size() == 1, "nothing is lost at %s" % size)


# ---- behaviour

func test_focus() -> void:
	var act: Button = U.button("Gợi ý", func(): pass)
	_open(Vector2i(1280, 720), "Trò chơi", {"action": act})
	await _frames(3)
	ok(_vp.gui_get_focus_owner() == _nd("Answer"), "first focus is the game's button, not %s" % _vp.gui_get_focus_owner())
	ok(_nd("ShellHelp").focus_mode == Control.FOCUS_ALL and act.focus_mode == Control.FOCUS_ALL, "help and action are reachable")
	_nd("Answer").free()
	S.intro(_content, _intro_spec())
	await _frames(2)
	ok(_vp.gui_get_focus_owner() == _nd("ShellStart"), "start holds the focus")


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		_vp.push_input(e)


func test_help() -> void:
	_open()
	await _frames(3)
	var help := _nd("ShellHelp") as Button
	help.grab_focus()
	help.pressed.emit()
	help.pressed.emit()
	await _frames(3)
	ok(_helped == [true], "on_help(true) once: %s" % [_helped])
	ok(_nd("ShellHelpSheet") != null and _nd("ShellSteps") != null, "the sheet shows the steps")
	ok(_vp.gui_get_focus_owner() == _nd("ShellHelpClose"), "focus is inside")
	(_nd("ShellHelpClose") as Button).pressed.emit()
	await _frames(2)
	ok(_nd("ShellHelpSheet") == null and _helped == [true, false], "closed: %s" % [_helped])
	ok(_vp.gui_get_focus_owner() == help, "focus returns to the help button")
	_open(Vector2i(1280, 720), "Trò", {"help": []})
	ok(_nd("ShellHelp") == null, "no steps, no help button")


func test_help_keys() -> void:
	_open()
	await _frames(3)
	for k: Key in [KEY_ESCAPE, KEY_ENTER]:
		(_nd("ShellHelp") as Button).pressed.emit()
		await _frames(2)
		_key(KEY_TAB)
		ok(_vp.gui_get_focus_owner() == _nd("ShellHelpClose"), "focus is trapped")
		_key(k)
		await _frames(2)
		ok(_nd("ShellHelpSheet") == null, "closes with %s" % OS.get_keycode_string(k))
	ok(_clicks == 0, "no key reached the game")
	(_nd("ShellHelp") as Button).pressed.emit()
	await _frames(2)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(12, 700)
	_vp.push_input(e)
	await _frames(2)
	ok(_nd("ShellHelpSheet") == null, "a tap beside the sheet closes it")


func test_stat() -> void:
	_open()
	ok(not _nd("ShellPlaque").visible, "no plaque before the first readout")
	var a: Label = S.stat(_content, "score", "coin")
	ok(S.stat(_content, "score") == a, "same id, same label")
	for i in ["star", "book", "no_such_icon", ""]:
		ok(S.stat(_content, "x" + str(i), i) is Label, "icon '%s'" % i)
	ok(_nd("ShellStat_score") != null and a.get_theme_color("font_color") == U.GOLD_LIGHT, "first readout is gold")
	a.text = "7"
	await _frames(2)
	var w := a.size.x
	a.text = "8"
	await _frames(2)
	ok(a.size.x == w, "a readout keeps its width")


func test_bump() -> void:
	_open()
	var l: Label = S.stat(_content, "score", "coin")
	S.bump(null)
	for i in 3:
		S.bump(l)
	await _frames(1)
	var seg: Control = l.get_meta("seg")
	ok((seg.get_meta("shell_tw") as Tween).is_running(), "bump runs")
	await _sec(0.35)
	ok(seg.offset_transform_scale == Vector2.ONE, "bump comes to rest")


func test_plaque_steps_aside() -> void:
	_open()
	S.stat(_content, "score", "coin")
	await _frames(2)
	var card: Control = S.intro(_content, _intro_spec())
	await _frames(2)
	ok(not _nd("ShellPlaque").visible, "hidden while a card is up")
	card.get_parent().queue_free()
	S.finish(_content, _end_spec())
	await _frames(3)
	ok(not _nd("ShellPlaque").visible, "still hidden when one card follows another")
	_nd("ShellEnd").get_parent().queue_free()
	await _frames(3)
	ok(_nd("ShellPlaque").visible, "back in play")


func test_finish() -> void:
	_open()
	S.finish(_content, _end_spec())
	await _frames(2)
	ok(not _nd("ShellSeal").visible, "the seal comes last")
	ok((_nd("ShellScore") as Label).text != "18", "the score counts up")
	ok(_vp.gui_get_focus_owner() == _nd("Next"), "main action has the focus at once")
	await _sec(1.4)
	ok(_nd("ShellSeal").visible and (_nd("ShellScore") as Label).text == "18", "ends on the real score")
	ok(_nd("ShellSeal").offset_transform_scale == Vector2.ONE, "seal at rest")
	var edge := _nd("ShellEnd").get_global_rect()
	ok(_nd("ShellSeal").get_global_rect().has_point(Vector2(edge.end.x, edge.position.y)), "seal lies over the corner")
	ok(_nd("ShellLearn") != null and _nd("ShellStats") != null and _nd("ShellStars") != null, "all blocks are there")


func test_buttons() -> void:
	var cb := func(): pass
	# [buttons, name of the red one]
	for r: Array in [[[["A", cb, "primary", "A"], ["B", cb, "primary", "B"]], "A"], [[["A", cb, "", "A"], ["B", cb, "quiet", "B"]], "A"],
			[[["A", cb, "quiet", "A"]], "A"], [[["A", cb], ["B", cb, "", "B"]], "B"], [[], ""]]:
		_open()
		S.finish(_content, {"won": false, "head": "x", "buttons": r[0]})
		await _frames(2)
		ok(_red() == mini((r[0] as Array).size(), 1), "one red button for %s" % [r[0]])
		if r[1] != "":
			ok(_vp.gui_get_focus_owner() == _nd(r[1]), "%s is the main one" % r[1])
	_open()
	S.finish(_content, {"won": false, "head": "x", "buttons": [["< Quay lại", cb, "quiet", "Out"], ["Chơi lại", cb]]})
	ok(not U.is_back(_nd("Out")), "no shell button counts as the page's back button")


func test_not_won() -> void:
	_open()
	S.finish(_content, _end_spec({"won": false, "stars": 0}))
	ok(_nd("ShellSeal") == null, "no seal")
	ok((_nd("ShellScore") as Label).text == "18", "score at once")
	var head: Label = _nd("ShellHead").find_children("*", "Label", true, false)[0]
	ok(head.get_theme_color("font_color") == U.INDIGO, "calm heading")


func test_skip() -> void:
	_open()
	S.finish(_content, _end_spec())
	await _frames(3)
	_key(KEY_Z)
	ok(_nd("ShellSeal").visible and (_nd("ShellScore") as Label).text == "18", "a press jumps to the end")
	for s: Control in _nd("ShellStars").get_children():
		ok((s.get_child(0) as Control).visible and (s.get_child(0) as Control).offset_transform_scale == Vector2.ONE, "stars are in")


func test_idle() -> void:
	for kind: String in ["play", "intro", "end", "cheer", "help"]:
		_open()
		S.stat(_content, "score", "coin")
		match kind:
			"intro": S.intro(_content, _intro_spec())
			"end": S.finish(_content, _end_spec())
			"cheer": S.cheer(_screen, _nd("Answer"), "best")
			"help": (_nd("ShellHelp") as Button).pressed.emit()
		await _sec(2.0)
		var d: Dictionary = PLAT.scan(_screen)
		ok(not PLAT.screen_busy(d), "%s is idle after 2 s: %s" % [kind, d])


func test_reduced() -> void:
	for key: String in ["reduce_motion", "low_fx"]:
		_save.d = _save._defaults()
		_save.d[key] = true
		_open()
		var l: Label = S.stat(_content, "score", "coin")
		S.finish(_content, _end_spec())
		ok(_nd("ShellSeal").visible and (_nd("ShellScore") as Label).text == "18", key + ": in place on frame 1")
		S.bump(l)
		ok(l.get_theme_color("font_color") == U.PAPER, key + ": bump is a colour change")
		S.cheer(_screen, _nd("Answer"), "good")
		for i in 12:
			await process_frame
			for c: Control in _screen.find_children("*", "Control", true, false):
				if not c.offset_transform_scale == Vector2.ONE or not c.offset_transform_position == Vector2.ZERO:
					ok(false, "%s: %s moves" % [key, c.name])
					return
		await _sec(0.2)
		ok(l.get_theme_color("font_color") == U.GOLD_LIGHT, key + ": colour comes back")


func test_cheer() -> void:
	_open()
	var board := ColorRect.new()
	board.custom_minimum_size = Vector2(500, 400)
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(board)
	await _frames(2)
	S.cheer(_screen, board, "")
	ok(_nd("ShellSeal") == null, "no tier, no seal")
	S.cheer(_screen, board, "best")
	S.cheer(_screen, board, "best")
	await _sec(0.7)
	ok(_screen.find_children("ShellSeal*", "", true, false).size() == 1, "one seal at most")
	var s := _nd("ShellSeal")
	ok(s.visible and s.get_global_rect().has_point(Vector2(board.get_global_rect().end.x, board.global_position.y)), "on the board's corner")
	ok(s.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the board stays usable")
	board.custom_minimum_size.x = 700
	await _frames(3)
	ok(s.get_global_rect().has_point(Vector2(board.get_global_rect().end.x, board.global_position.y)), "follows the board")
	S.cheer(_screen, board, "")
	ok(_nd("ShellSeal") == null, "taken away for a new deal")
	S.cheer(_screen, board, "done")
	board.free()
	await _frames(2)
	ok(_nd("ShellSeal") == null, "leaves with the board")


func test_contrast() -> void:
	var lacquer: Color = U.LACQUER
	for r: Array in [[U.GOLD_LIGHT, lacquer], [U.PAPER, lacquer], [U.RED, U.PAPER_LIGHT], [U.GREEN, U.PAPER_LIGHT], [U.INDIGO, U.PAPER_LIGHT],
			[U.INK, U.PAPER_LIGHT], [U.INK_SOFT, U.PAPER_LIGHT], [U.INK, U.GOLD], [U.PAPER_LIGHT, U.RED], [U.INK, U.PAPER_LIGHT.lerp(U.INK, 0.07)]]:
		ok(PAL.contrast_ratio(r[0], r[1]) >= 4.5, "%s on %s" % r)


func test_nodes() -> void:
	_open(Vector2i(1280, 720), "Trò", {}, false)
	for i in 3:
		S.stat(_content, "s%d" % i, "coin")
	var plaque := _nd("ShellPlaque").find_children("*", "", true, false).size()
	ok(plaque <= 11, "plaque: %d nodes" % plaque)
	S.intro(_content, _intro_spec())
	var n := _nd("ShellIntro").get_parent().find_children("*", "Control", true, false).size()
	ok(n <= 60, "intro: %d nodes" % n)
	_content.get_child(0).free()
	S.finish(_content, _end_spec())
	n = _nd("ShellEnd").get_parent().find_children("*", "Control", true, false).size()
	ok(n <= 66, "end: %d nodes" % n)  # 60 plus the fact lines
	await process_frame


## A game may show the cards before it moves to Shell.open(), and may place them in a plain Control.
func test_plain_page() -> void:
	_open()
	_screen.free()
	_screen = Control.new()
	_screen.theme = U.make_theme()
	_vp.add_child(_screen)
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	S.intro(_screen, _intro_spec())
	await _frames(4)
	ok(_window().encloses(_nd("ShellIntro").get_global_rect()) and _nd("ShellIntro").size.x >= 700.0, "card in a plain control")
	_nd("ShellIntro").get_parent().free()
	_content = U.page(_screen, "Trò", "explore")
	(S.stat(_content, "score", "coin") as Label).text = "3"
	S.finish(_content, _end_spec())
	await _frames(4)
	ok(_nd("ShellEnd") != null and _nd("ShellPlaque") != null, "stat and end card on a UI.page()")
