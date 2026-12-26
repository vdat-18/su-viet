extends SceneTree
## Headless tests for the settings page (src/ui/settings.gd): tabs, one sheet, the proof, saved values.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/settings_tabs_tests.gd --quit-after 6000

const TABS := ["text", "sound", "play", "see", "save", "adult"]


## Stands in for main.gd: remembers where the page wanted to go.
class FakeMain extends Node:
	const SCENES := {"settings": "res://src/ui/settings.gd"}
	var ui: Control
	var toast_box: Control
	var current: Node
	var went: Array = []

	func goto(scene: String, args: Dictionary = {}) -> void:
		went.append([scene, args.duplicate(true)])


var _save: Node
var _loc: Node
var _fx: Node
var _uik: GDScript
var _main: FakeMain
var _host: Control
var _page: Control
var _e: Array = []
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_fx = root.get_node("Fx")
	_uik = load("res://src/ui/ui.gd")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var was := [_loc.lang, _loc.bilingual, _fx.main]
	_save.path = "user://_settings_tabs_tests_save.json"
	_main = FakeMain.new()
	root.add_child(_main)
	_fx.main = _main
	var tests: Array[Callable] = [test_tabs, test_switch_tab, test_no_lost_setting, test_bilingual, test_language,
		test_access_apply, test_return_tab, test_sliders, test_difficulty, test_reduce_motion, test_fields, test_play_mode, test_play_mode_class, test_fit]
	for t in tests:
		_save.d = _save._defaults()
		_loc.lang = "vi"
		_loc.bilingual = false
		_main.went = []
		_e = []
		await t.call()
		_close()
		for m in _e:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if _e.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_fx.main = was[2]
	_main.free()
	_save.d = saved
	_save.path = saved_path
	_loc.lang = was[0]
	_loc.bilingual = was[1]
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func ok(cond: bool, msg: String) -> void:
	if not cond:
		_e.append(msg)


func _close() -> void:
	if _host != null:
		_host.free()
		_host = null


func _open(args: Dictionary, w := 1280.0) -> void:
	_close()
	_host = Control.new()
	_host.size = Vector2(w, 720)
	_host.theme = _uik.make_theme()
	root.add_child(_host)
	_page = load("res://src/ui/settings.gd").new()
	_page.args = args
	_uik.full(_page)
	_host.add_child(_page)
	_main.ui = _host
	_main.current = _page
	await _frames(6)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _node(n: String) -> Node:
	return _page.find_child(n, true, false)


func _seal_shown() -> bool:
	return ((_node("ProofSeal") as Control).get_meta("inner") as Control).modulate.a > 0.0


func _proof_text() -> String:
	var out := ""
	for l: Label in _node("Proof").find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			out += l.text + "\n"
	return out


func test_tabs() -> void:
	for id: String in TABS:
		await _open({"tab": id})
		ok(_node("Scroll") is ScrollContainer and _node("Proof") != null, id + ": no Scroll or Proof")
		ok(_page.find_children("Tab_*", "Button", true, false).size() == 6, id + ": not 6 tabs")
		ok((_node("Tab_" + id) as Button).button_pressed, id + ": its tab is not marked")
		ok((_node("Tab_" + id) as Button).has_focus(), id + ": its tab has no focus")
		var on: Array = _page.find_children("Tab_*", "Button", true, false).filter(func(b: Button) -> bool: return b.button_pressed)
		ok(on.size() == 1, id + ": %d tabs marked" % on.size())
		ok(_node("Rows").get_child_count() >= 4, id + ": too few rows")
		var sheets: Array = _page.find_children("*", "PanelContainer", true, false).filter(
			func(p: PanelContainer) -> bool: return p.get_theme_stylebox("panel") == _uik.frame())
		ok(sheets.size() == 1, id + ": %d sheets" % sheets.size())
		ok(not (_node("Scroll") as Node).is_ancestor_of(_node("Proof")), id + ": the proof scrolls away")
	await _open({"tab": "nonsense"})
	ok((_node("Tab_text") as Button).button_pressed, "an unknown tab does not open the first one")


func test_switch_tab() -> void:
	await _open({"back": "timeline"})
	var proof := _node("Proof")
	var tab := _node("Tab_sound") as Button
	tab.grab_focus()
	tab.pressed.emit()
	await _frames(2)
	ok(_page.args == {"back": "timeline", "tab": "sound"}, "args are %s" % _page.args)
	ok(_page.find_children("*", "HSlider", true, false).size() == 2, "no sliders on the sound tab")
	ok(_page.find_children("Rows*", "VBoxContainer", true, false).size() == 1, "old rows are still there")
	ok(_node("Proof") == proof, "the proof was rebuilt")
	ok(tab.has_focus(), "focus left the tab")
	ok(not _seal_shown(), "looking at a tab is not a saved change")


## Every setting of the old one-scroll page is still on some tab.
func test_no_lost_setting() -> void:
	var need := ["Language", "PlayMode", "TextSize", "Difficulty", "Set_bilingual", "Set_dyslexia", "Set_voice", "Set_read_aloud",
		"Set_auto_attack", "Set_touch", "Set_cfw_on", "Set_high_contrast", "Set_cb_marks", "Set_reduce_motion", "Set_shake",
		"Set_low_fx", "Set_motion", "Set_ai_enabled", "Field_proxy_url", "Field_nickname", "Field_class_code", "Link_keymap",
		"Link_access_panel", "Link_data_saver", "Link_transfer", "Link_profiles", "Link_parent", "Link_privacy_page"]
	var seen := {}
	var words := ""
	for id: String in TABS:
		await _open({"tab": id})
		for n in _node("Rows").find_children("*", "Control", true, false):
			seen[str(n.name)] = true
			if n is Label:
				words += (n as Label).text + "\n"
	for n: String in need:
		ok(seen.has(n), n + " is on no tab")
	for k in ["draft_notice", "privacy_note"]:
		ok(words.contains(_loc.t(k)), k + " is not shown")


func test_bilingual() -> void:
	_save.set_v("bilingual", false)
	await _open({"tab": "text"})
	var before := _proof_text()
	(_node("Set_bilingual") as Button).button_pressed = true
	await _frames(1)
	ok(_save.get_v("bilingual") == true and _loc.bilingual, "bilingual is not stored")
	ok(_proof_text() != before, "the proof did not follow")
	ok(_seal_shown(), "no seal after a change")


func test_language() -> void:
	await _open({"back": "menu", "tab": "text"})
	var row := _node("Language")
	ok(row.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text) == ["VI", "EN"], "VI / EN texts changed")
	(row.find_children("*", "Button", true, false)[1] as Button).pressed.emit()
	ok(_loc.lang == "en" and _save.get_v("lang") == "en", "language is not stored")
	ok(_main.went == [["settings", {"back": "menu", "tab": "text", "_saved": true}]], "went to %s" % [_main.went])


func test_access_apply() -> void:
	_save.set_v("big_text", true)
	await _open({"back": "timeline", "tab": "text"})
	(_node("TextSize").find_children("*", "Button", true, false)[2] as Button).pressed.emit()
	ok(int(_save.get_v("text_scale")) == 130 and _save.get_v("big_text") == false, "text size is not stored")
	ok(_main.went.size() == 1 and _main.went[0][1] == {"back": "timeline", "tab": "text", "_saved": true}, "went to %s" % [_main.went])
	# the page built after it: same tab, seal shown once, flag gone
	for id: String in ["text", "see"]:
		await _open({"back": "timeline", "tab": id, "_saved": true})
		await create_timer(0.4).timeout
		ok(_seal_shown(), id + ": no seal after the rebuild")
		ok(_page.args == {"back": "timeline", "tab": id}, "args are %s" % _page.args)
	_main.went = []
	(_node("Set_high_contrast") as Button).button_pressed = true
	ok(_main.went.size() == 1 and _main.went[0][1].tab == "see", "contrast: went to %s" % [_main.went])


## The pages opened from here come back with no args.
func test_return_tab() -> void:
	await _open({"back": "timeline", "tab": "save"})
	(_node("Link_transfer") as Button).pressed.emit()
	ok(_main.went == [["transfer", {"back": "settings"}]], "went to %s" % [_main.went])
	await _open({})
	ok(_page.args == {"back": "timeline", "tab": "save"}, "came back to %s" % _page.args)
	await _open({})
	ok(_page.args == {"tab": "text"}, "the old place was used twice: %s" % _page.args)


func test_sliders() -> void:
	await _open({"tab": "sound"})
	var s := _page.find_children("*", "HSlider", true, false)[0] as HSlider
	s.drag_started.emit()
	s.value = 0.2
	ok(is_equal_approx(float(_save.get_v("music")), 0.2), "music is not stored")
	var bars: Array = _node("Proof").find_children("*", "ProgressBar", true, false)
	ok(is_equal_approx((bars[0] as ProgressBar).value, 0.2), "the proof bar did not follow the drag")
	ok(not _seal_shown(), "the seal came down during a drag")
	s.drag_ended.emit(true)
	ok(_seal_shown(), "no seal after letting go")


func test_difficulty() -> void:
	await _open({"tab": "play"})
	var about := _node("DifficultyAbout") as Label
	var before := about.text
	(_node("Difficulty").find_children("*", "Button", true, false)[0] as Button).pressed.emit()
	ok(_save.get_v("difficulty") == "easy" and _save.get_v("assist") == true, "difficulty is not stored")
	ok(about.text != before and about.text == _loc.t("dfc_d_easy"), "the description did not follow")


func test_reduce_motion() -> void:
	await _open({"tab": "see"})
	var calm := _node("Set_reduce_motion") as Button
	var shake := _node("Set_shake") as Button
	ok(shake.button_pressed, "shake is on at first")
	calm.button_pressed = true
	ok(not shake.button_pressed and _save.get_v("shake") == false, "shake does not mirror reduce motion")
	calm.button_pressed = false
	ok(shake.button_pressed and _save.get_v("shake") == true, "shake did not come back")


func test_fields() -> void:
	await _open({"tab": "adult"})
	var f := _node("Field_nickname") as LineEdit
	f.text = " Mai "
	f.text_changed.emit(f.text)
	ok(_save.get_v("nickname") == "Mai", "nickname is not stored")
	ok(not _seal_shown(), "the seal came down while typing")
	f.text_submitted.emit(f.text)
	ok(_seal_shown(), "no seal after typing")
	# leaving with an unfinished field must not reach a freed proof
	f.text_changed.emit("Lan")
	f.grab_focus()
	_close()


## One row with two equal choices in the first tab; it stores the mode and nothing else moves.
func test_play_mode() -> void:
	await _open({})
	var btns := _node("PlayMode").find_children("*", "Button", true, false)
	ok(btns.map(func(b: Button) -> String: return b.text) == [_loc.t("learn_play"), _loc.t("learn_study")], "wrong choices")
	ok((btns[1] as Button).button_pressed and not (btns[0] as Button).button_pressed, "does not start on play and learn")
	var about := _node("PlayModeAbout") as Label
	ok(about.text.contains(_loc.t("learn_study_d")) and about.text.contains(_loc.t("learn_set_note")), "the note is wrong: " + about.text)
	(btns[0] as Button).pressed.emit()
	ok(_save.get_v("learn") == false and _save.get_v("learn_seen") == true, "just play is not stored")
	ok(about.text.contains(_loc.t("learn_play_d")), "the note did not follow")
	ok(_seal_shown() and _main.went.is_empty(), "no seal, or the page was rebuilt")
	await _open({})
	btns = _node("PlayMode").find_children("*", "Button", true, false)
	ok((btns[0] as Button).button_pressed, "just play is not marked on the next visit")
	(btns[1] as Button).pressed.emit()
	ok(_save.get_v("learn") == true, "play and learn is not stored")


func test_play_mode_class() -> void:
	_save.set_v("learn", false)
	_save.set_v("class_code", "A1-2026")
	await _open({})
	ok(_node("PlayMode") == null, "a class can change the mode")
	ok(_node("PlayModeFixed") != null and (_node("PlayModeFixed") as Label).text.contains(_loc.t("learn_study")), "a class is not told its mode")
	ok(_save.get_v("learn") == false, "the player's own choice was lost")


## The page is not shrunk, and rail, rows and proof are inside the sheet at every text size.
func test_fit() -> void:
	for w: float in [1280.0, 1558.0]:
		for lang: String in ["vi", "en"]:
			for px: int in [100, 115, 130]:
				_loc.lang = lang
				_loc.bilingual = true
				_save.set_v("text_scale", px)
				for id: String in TABS:
					await _open({"tab": id}, w)
					var tag := "%s %d %s %d%%" % [id, int(w), lang, px]
					var m := _page.find_children("*", "MarginContainer", false, false)[0] as Control
					ok(m.scale.x >= 0.999, tag + ": page shrunk to %.2f" % m.scale.x)
					var body := _node("Body") as Control
					ok(body.get_global_rect().end.y <= 700.0, tag + ": ends at %d" % int(body.get_global_rect().end.y))
					var sc := _node("Scroll") as Control
					ok(sc.size.x >= 480.0, tag + ": rows only %d wide" % int(sc.size.x))
					var proof := _node("Proof") as Control
					ok(sc.get_global_rect().end.x <= proof.global_position.x, tag + ": rows run under the proof")
