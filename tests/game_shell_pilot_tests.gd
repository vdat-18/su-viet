extends SceneTree
## Headless tests for the first games on the mini-game shell (docs/ui/14-khung-tro-choi-phu.md T2):
## blitz (round game), match_three (level ladder), spotdiff (board game).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/game_shell_pilot_tests.gd --quit-after 9000

const SIZES := [Vector2i(1280, 720), Vector2i(1558, 720), Vector2i(844, 390)]
const TOUCH := 56.0

var S: GDScript
var U: GDScript
var PLAT: GDScript
var _save: Node
var _loc: Node
var _vp: SubViewport
var _g: Control
var _e: Array = []
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	S = load("res://src/ui/game_shell.gd")
	U = load("res://src/ui/ui.gd")
	PLAT = load("res://src/core/platform.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path := str(_save.path)
	var was := [_loc.lang, _loc.bilingual]
	_save.path = "user://_game_shell_pilot_save.json"
	for t: Callable in [test_steps, test_blitz_intro, test_blitz_play, test_blitz_help, test_blitz_end, test_blitz_zero, test_blitz_empty,
			test_levels, test_levels_focus, test_match_play, test_match_card, test_match_end, test_spotdiff, test_layout]:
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


func _open(game: String, args := {}, size := Vector2i(1280, 720)) -> void:
	_close()
	_vp = SubViewport.new()
	_vp.size = size
	root.add_child(_vp)
	_g = (load("res://src/ui/%s.gd" % game) as GDScript).new()
	_g.set("args", args)
	_g.theme = U.make_theme()
	_g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp.add_child(_g)
	await _frames(4)


func _close() -> void:
	if is_instance_valid(_vp):
		_vp.free()
	_vp = null


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _nd(n: String) -> Control:
	return _g.find_child(n, true, false) as Control


func _shown(cls: String) -> Array:
	return _g.find_children("*", cls, true, false).filter(func(c): return (c as Control).is_visible_in_tree())


func _seals() -> int:
	return _g.find_children("ShellSeal*", "Control", true, false).size()


func _segments() -> int:
	return _g.find_children("ShellStat_*", "Control", true, false).filter(func(c): return (c as Control).is_visible_in_tree()).size()


func _red() -> int:
	var b: Button = U.primary(U.button("x", func(): pass))
	var face := b.get_theme_stylebox("normal")
	b.free()
	return _shown("Button").filter(func(c): return c.get_theme_stylebox("normal") == face).size()


func _answer(right: bool) -> void:
	var at: int = (_g._opts as Array).find(int(_g._cur["answer"]))
	_g._answer(at if right else 1 - at)


# ---- shell helper

func test_steps() -> void:
	ok(S.steps(["Có 60 giây. Mỗi câu chọn một đáp án. Đúng liên tiếp được thưởng!"]) ==
		["Có 60 giây.", "Mỗi câu chọn một đáp án.", "Đúng liên tiếp được thưởng!"], "one step per sentence")
	ok(S.steps(["Ở TP. Hồ Chí Minh có cầu. Xem đi", "Hai."]) == ["Ở TP. Hồ Chí Minh có cầu.", "Xem đi", "Hai."], "abbreviations stay whole")
	ok(S.steps(["Gồm 3. 4 ô, v.v. rồi thôi."]) == ["Gồm 3. 4 ô, v.v. rồi thôi."], "no capital, no new sentence")
	ok(S.steps(["Một. Hai.\n[i]One. Two.[/i]"]).size() == 1, "marked up text stays whole")
	for lang: String in ["vi", "en"]:
		_loc.lang = lang
		for keys: Array in [["bz_intro"], ["m3_intro", "m3_intro2"], ["sd_intro"]]:
			var texts: Array = keys.map(func(k): return _loc.t(k))
			ok(" ".join(S.steps(texts)) == " ".join(texts), "%s %s: words were lost" % [lang, keys])


# ---- blitz

func test_blitz_intro() -> void:
	await _open("blitz")
	ok(_nd("ShellIntro") != null and _nd("ShellStart") != null, "intro card with a start button")
	ok(_nd("ShellStart").has_focus(), "start is ready for Enter")
	ok(_seals() == 0 and _nd("ShellBest") == null, "nothing earned yet")
	_save.set_v("bz_best", 12)
	await _open("blitz")
	ok(_seals() == 1 and _nd("ShellBest") != null, "record and seal of an earlier visit")


func test_blitz_play() -> void:
	await _open("blitz")
	_g._start()
	await _frames(4)
	ok(_nd("ShellIntro") == null, "intro is gone")
	ok(_nd("ShellPlaque").is_visible_in_tree() and _segments() == 3, "three readouts, got %d" % _segments())
	ok(_g._time_lbl.text == "1:00", "clock shows %s" % _g._time_lbl.text)
	_answer(true)
	ok(_g._score == 1 and _g._score_lbl.text.contains("1") and _g._combo_lbl.text.contains("1"), "right answer is counted")
	_answer(false)
	ok(_g._combo == 0 and _g._missed.size() == 1, "missed question is kept for the end")
	await _frames(3)
	_g._time_left = 9.5
	_g._process(0.0)
	ok(_g._time_lbl.text == "0:10" and _g._time_lbl.get_theme_color("font_color") == U.RED_LIGHT, "last ten seconds in red")


func test_blitz_help() -> void:
	await _open("blitz")
	_g._start()
	await _frames(3)
	(_nd("ShellHelp") as Button).pressed.emit()
	await _frames(2)
	var left: float = _g._time_left
	_g._process(5.0)
	ok(_g._time_left == left, "the clock runs behind the rules")
	_g._answer(0)
	ok(_g._asked == 0 and not _g._q_lbl.is_visible_in_tree(), "the question waits too")
	(_nd("ShellHelpClose") as Button).pressed.emit()
	await _frames(2)
	_g._process(0.5)
	ok(_g._time_left < left and _g._q_lbl.is_visible_in_tree(), "closing goes on with the round")


func test_blitz_end() -> void:
	await _open("blitz")
	_g._start()
	for i in 4:
		_answer(true)
	for i in 5:
		_answer(false)
	_g._end()
	await _frames(4)
	ok(_nd("ShellEnd") != null and _seals() == 1, "end card with one seal, got %d" % _seals())
	ok(not _nd("ShellPlaque").is_visible_in_tree(), "the score is on the card, not twice")
	ok(int(_save.get_v("bz_best", 0)) == _g._score and _g._score > 4, "record saved")
	ok(_nd("ShellLearn") != null and _g.LEARN_MAX == 3, "missed questions come back with their answers")
	ok(_red() == 1, "one red button")
	(_nd("Again") as Button).pressed.emit()
	await _frames(4)
	ok(_g._playing and _nd("ShellEnd") == null and _segments() == 3, "play again")
	await _open("blitz")
	_g._end()  # as the smoke driver calls it
	await _frames(2)
	ok(_nd("ShellEnd") != null, "end card without a round")


func test_blitz_zero() -> void:
	await _open("blitz")
	_g._start()
	_answer(false)
	_g._end()
	await _frames(3)
	ok(_seals() == 0 and int(_save.get_v("bz_best", 0)) == 0, "no seal and no record for nothing")


func test_blitz_empty() -> void:
	await _open("blitz")
	_g._pool = []
	_g._intro(0)
	await _frames(3)
	ok(_nd("ShellIntro") != null and _nd("ShellStart") == null, "nothing to start without questions")


# ---- match three

func test_levels() -> void:
	await _open("match_three", {"fast": true})
	ok(_nd("ShellIntro") != null and not _nd("ShellPlaque").is_visible_in_tree(), "level card, no empty plaque")
	ok(_red() == 0, "the levels are the buttons")
	var grid: GridContainer = _g.find_children("*", "GridContainer", true, false)[0]
	ok(grid.get_child_count() == _g.MT.level_count(), "a button per level")
	ok((grid.get_child(0) as Button).has_focus() and (grid.get_child(1) as Button).disabled, "level 1 is open and first")
	ok(str(grid.get_child(0).get_meta("tip")).contains("\n"), "goal and moves in the tooltip")
	ok(_nd("ShellSteps").global_position.x > grid.get_global_rect().end.x, "rules stand beside the levels")
	var all := 0
	for i in _g.MT.level_count():
		all += 3
		_save.set_v("m3_stars", (_save.get_v("m3_stars", {}) as Dictionary).merged({"n_" + _g._lid(i): 3}, true))
	_g._show_home()
	await _frames(3)
	ok(all == 36 and _seals() == 1, "every star won: the seal is on the card")


## A pupil who comes back finds the next level on screen, not the top of the list.
func test_levels_focus() -> void:
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1558, 720)]:
		_save.set_v("m3_stars", {})
		await _open("match_three", {}, size)
		var st := {}
		for i in _g.MT.level_count() - 1:
			st["n_" + _g._lid(i)] = 1
		_save.set_v("m3_stars", st)
		await _open("match_three", {}, size)
		await _frames(6)
		var held := _vp.gui_get_focus_owner()
		var grid: GridContainer = _g.find_children("*", "GridContainer", true, false)[0]
		ok(held == grid.get_child(-1), "the newest level has the focus")
		var sc: Control = grid
		while not sc is ScrollContainer:
			sc = sc.get_parent()
		ok(sc.get_global_rect().grow(2.0).encloses(held.get_global_rect()), "and is in view at %s: %s in %s" % [size, held.get_global_rect(), sc.get_global_rect()])


func test_match_play() -> void:
	await _open("match_three", {"level": 5, "fast": true})
	ok(_segments() == 2 and _g._moves_lbl.text.contains(str(_g.s["moves_left"])), "moves and score in the plaque")
	ok(_g._goal_rows.size() == (_g.s["goals"] as Array).size(), "a bar per goal")
	var mv: Array = _g.MT.best_move(_g.s)
	_g.try_swap(mv[0], mv[1])
	ok(_g._score_lbl.text.contains(str(_g.s["score"])), "score follows the board")
	var have := 0
	for gl: Dictionary in _g.s["goals"]:
		have += mini(_g.MT.progress(_g.s, gl), int(gl["n"]))
	var bars := 0.0
	for r: Dictionary in _g._goal_rows:
		bars += (r["bar"] as ProgressBar).value
	ok(absf(bars - have) < 0.5, "bars follow the board")


func test_match_card() -> void:
	await _open("match_three", {"level": 2, "fast": true})
	_g.s["card_every"] = 1
	var mv: Array = _g.MT.valid_moves(_g.s)
	_g.try_swap(mv[0][0], mv[0][1])
	await _frames(3)
	ok(_nd("ShellIntro") == _g._card_panel and not _g._board.is_visible_in_tree(), "the history card takes the place of the board")
	ok(_vp.gui_get_focus_owner() is Button and not U.is_back(_vp.gui_get_focus_owner()), "an answer has the focus")
	_g.answer_card(true)
	await _frames(3)
	ok(_nd("ShellEnd") != null and _seals() == 0 and _red() == 1, "explanation, no seal for a card")
	_g.close_card()
	await _frames(3)
	ok(_nd("ShellEnd") == null and _g._board.is_visible_in_tree() and _segments() == 2, "back to the board")


func test_match_end() -> void:
	for won: bool in [true, false]:
		await _open("match_three", {"level": 0, "fast": true})
		_g.s["won"] = won
		_g.s["finished"] = true
		_g._finish()
		await _frames(4)
		ok(_nd("ShellEnd") != null and _nd("ShellStars") != null and _nd("ShellLearn") != null, "stars and facts, won %s" % won)
		ok(_seals() == (1 if won else 0) and _red() == 1, "won %s: %d seals, %d red buttons" % [won, _seals(), _red()])
		ok(_shown("Button").any(func(b): return b.text == _loc.t("m3_next")) == won, "next level only after a win")


# ---- spot the difference

func test_spotdiff() -> void:
	await _open("spotdiff", {"seed": 3})
	ok(_segments() == 1 and _red() == 0, "one readout, nothing red while looking")
	for i in _g._spots.size():
		_g.tap(_g._centre(i))
	await _frames(4)
	ok(_seals() == 1 and _nd("ShellEnd") == null, "a seal on the picture, no card over it")
	ok(_g._pics[1].is_visible_in_tree() and _g._next_btn.has_focus() and _red() == 1, "next picture is the red button")
	_g._next_btn.pressed.emit()
	await _frames(4)
	ok(_seals() == 0 and _g._new_btn.is_visible_in_tree() and not _g._next_btn.is_visible_in_tree(), "a new picture has no seal")
	ok(_vp.gui_get_focus_owner() == _g._new_btn, "the focus is not lost")


# ---- every state on every canvas

func test_layout() -> void:
	var states := {
		"blitz intro": ["blitz", {}, func(): pass],
		"blitz play": ["blitz", {}, func(): _g._start(); _answer(false)],
		"blitz end": ["blitz", {}, func(): _g._start(); _answer(true); _answer(false); _g._end()],
		"levels": ["match_three", {}, func(): pass],
		"match play": ["match_three", {"level": 5, "fast": true}, func(): pass],
		"match end": ["match_three", {"level": 5, "fast": true}, func(): _g.s["won"] = true; _g._finish()],
		"spotdiff": ["spotdiff", {"seed": 3}, func(): pass],
		"spotdiff won": ["spotdiff", {"seed": 3}, func():
			for i in _g._spots.size():
				_g.tap(_g._centre(i))],
	}
	for size: Vector2i in SIZES:
		for look: Array in [["vi", false, 0], ["en", false, 0], ["vi", true, 2]]:
			_loc.lang = look[0]
			_loc.bilingual = look[1]
			_save.set_v("text_scale", 130 if look[2] == 2 else 100)
			if size.y < 600 and look[2] == 2:
				continue  # a real phone has a canvas 720 units high
			for what: String in states:
				await _open(states[what][0], states[what][1], size)
				(states[what][2] as Callable).call()
				await _frames(6)
				_check("%s %s %s" % [what, size, look])


func _check(what: String) -> void:
	var win := Rect2(Vector2.ZERO, Vector2(_vp.size)).grow(1.0)
	ok(U.is_back(_nd("Back")), what + ": back button")
	var k := _nd("Back").get_global_transform().get_scale().y
	for b: Button in _shown("Button"):
		ok(b.size.y >= TOUCH - 0.1, "%s: '%s' is %s high" % [what, b.text, b.size.y])
		var held := false
		var n: Node = b
		while n != _g:
			held = held or n is ScrollContainer
			n = n.get_parent()
		if not held:
			ok(win.encloses(b.get_global_rect()), "%s: '%s' leaves the window %s" % [what, b.text, b.get_global_rect()])
	ok(k > 0.93, "%s: the page had to shrink to %.2f" % [what, k])
	ok(_red() <= 1, "%s: %d red buttons" % [what, _red()])
	ok(_seals() <= 1, "%s: %d seals" % [what, _seals()])
	for n: String in ["ShellIntro", "ShellEnd", "ShellSeal", "ShellPlaque"]:
		var c := _nd(n)
		if c != null and c.is_visible_in_tree():
			ok(win.encloses(c.get_global_rect()), "%s: %s leaves the window %s" % [what, n, c.get_global_rect()])
