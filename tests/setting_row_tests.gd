extends SceneTree
## Headless tests for the settings row kit (src/ui/setting_row.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/setting_row_tests.gd --quit-after 3000

const LONG := "Chế độ dễ đọc: chữ cách rộng hơn, không chữ nghiêng, dòng thưa hơn"
const SIZES: Array = [["text", "Ngôn ngữ và chữ", "book"], ["sound", "Âm thanh", "sound_on"], ["play", "Cách chơi", "play"],
	["see", "Dễ đọc, dễ nhìn", "lantern"], ["save", "Sao lưu", "scroll"], ["adult", "Người lớn", "gear"]]

var SR: GDScript
var UIK: GDScript
var _save: Node
var _loc: Node
var _host: Control
var _e: Array = []
var _pass := 0
var _fail := 0
var _got: Array = []


func _initialize() -> void:
	await process_frame
	SR = load("res://src/ui/setting_row.gd")
	UIK = load("res://src/ui/ui.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var was := [_loc.lang, _loc.bilingual]
	_save.path = "user://_setting_row_tests_save.json"
	var tests: Array[Callable] = [test_layout, test_switch, test_slider, test_choice, test_choice_wrap, test_rail,
		test_proof, test_saved, test_saved_reduced, test_widths]
	for t in tests:
		_save.d = _save._defaults()
		_loc.lang = "vi"
		_loc.bilingual = true
		_e = []
		_got = []
		_new_host(1280)
		await t.call()
		_host.free()
		for m in _e:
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


func _new_host(w: float) -> void:
	_host = Control.new()
	_host.size = Vector2(w, 720)
	_host.theme = UIK.make_theme()
	root.add_child(_host)


func _frames(n := 3) -> void:
	for i in n:
		await process_frame


func _cb(v: Variant) -> void:
	_got.append(v)


## A settings page in small: rail, rows column and proof at the real widths, on both canvases and three text sizes.
func test_layout() -> void:
	for w: float in [1280.0, 1558.0]:
		for pct: int in [100, 115, 130]:
			for lang: String in ["vi", "en"]:
				for easy: bool in [false, true]:
					_host.free()
					_save.set_v("text_scale", pct)
					_save.set_v("dyslexia", easy)
					_loc.lang = lang
					_new_host(w)
					var at := "%d %d%% %s%s" % [w, pct, lang, " easy" if easy else ""]
					var dims: Vector2 = SR.widths(w)
					var rail: VBoxContainer = SR.rail(SIZES, "text", _cb)
					rail.size.x = dims.x
					_host.add_child(rail)
					var rows := VBoxContainer.new()
					rows.add_theme_constant_override("separation", SR.ROW_GAP)
					var col_w := w - 80.0 - dims.x - 20.0 - 36.0 - 16.0 - dims.y
					rows.size.x = col_w
					_host.add_child(rows)
					rows.add_child(SR.title("Ngôn ngữ và chữ"))
					rows.add_child(SR.switch(LONG, true, _cb))
					rows.add_child(SR.slider("Hiệu ứng", "sfx", Callable(), "good"))
					rows.add_child(SR.choice("Cỡ chữ", [[100, "100%"], [115, "115%"], [130, "130%"]], pct, _cb))
					rows.add_child(SR.choice("Độ khó", [["e", "Dễ", 150], ["n", "Thường", 150], ["h", "Khó", 150], ["x", "Anh hùng", 150]], "n", _cb))
					rows.add_child(SR.link("Chuyển tiến trình", func(): pass))
					rows.add_child(SR.note("Mọi thay đổi được lưu ngay."))
					var card: PanelContainer = SR.proof()
					card.custom_minimum_size.x = dims.y
					_host.add_child(card)
					await _frames()
					ok(rail.size.x <= dims.x + 0.5, "%s rail is %d wide" % [at, rail.size.x])
					ok(rail.size.y <= 600.0, "%s rail is %d high" % [at, rail.size.y])
					ok(rows.size.x <= col_w + 0.5, "%s rows are %d wide, room %d" % [at, rows.size.x, col_w])
					ok(card.size.x <= dims.y + 0.5, "%s proof is %d wide" % [at, card.size.x])
					# the 600 high sheet less its margins (22), the title over the row and one gap
					var room: float = 600.0 - 22.0 - (rows.get_child(0) as Control).size.y - 8.0
					ok(card.size.y <= room, "%s proof is %d high, room %d" % [at, card.size.y, room])
					for b: Control in _host.find_children("*", "BaseButton", true, false) + _host.find_children("*", "Slider", true, false):
						ok(b.size.x >= 56.0 and b.size.y >= 56.0, "%s %s is only %s" % [at, b, b.size])
						if b is Button:
							ok(not (b as Button).disabled, "%s a button is disabled" % at)


func test_switch() -> void:
	var c: CheckButton = SR.switch("Rung màn hình", true, _cb)
	_host.add_child(c)
	var d: CheckButton = SR.switch("Khác", false, _cb)
	_host.add_child(d)
	await _frames()
	ok(c.button_pressed and not d.button_pressed and _got.is_empty(), "start state")
	ok(c.size.y >= 64.0, "row is %d high" % c.size.y)
	c.button_pressed = false
	ok(_got == [false], "callback got %s" % str(_got))
	ok((c.get_theme_stylebox("pressed") as StyleBoxFlat).bg_color.a == 0.0, "an 'on' row must not look like a filled button")
	ok(c.get_theme_stylebox("normal") == d.get_theme_stylebox("normal"), "style boxes are shared")


func test_slider() -> void:
	_save.set_v("music", 0.7)
	var n := [0]
	var r: HBoxContainer = SR.slider("Nhạc", "music", func(): n[0] += 1, "good")
	_host.add_child(r)
	await _frames()
	var s: HSlider = r.get_meta("slider")
	var v: Label = r.get_meta("value")
	var wait: Timer = r.find_children("*", "Timer", true, false)[0]
	ok(v.text == "70%", "value reads " + v.text)
	var x := v.position.x
	s.value = 1.0
	ok(v.text == "100%" and n[0] == 1 and is_equal_approx(_save.get_v("music"), 1.0), "a step saves, shows and calls back")
	ok(not wait.is_stopped(), "a keyboard step plays the sample a moment later")
	await _frames()
	ok(is_equal_approx(v.position.x, x), "the number must not push the slider")
	s.drag_started.emit()
	s.value = 0.0
	ok(wait.is_stopped(), "no sample during a drag")
	s.drag_ended.emit(true)
	ok(wait.is_stopped() and v.text == "0%", "drag end plays at once")
	var plain: HBoxContainer = SR.slider("Nhạc", "music", Callable(), "", 96.0)
	plain.size.x = 340.0
	_host.add_child(plain)
	await _frames()
	ok(plain.size.x <= 340.5 and (plain.get_meta("slider") as Control).size.y >= 56.0, "narrow slider: %s" % plain.size)


func _pressed(flow: Node) -> int:
	return flow.find_children("*", "Button", true, false).filter(func(b): return b.button_pressed).size()


func test_choice() -> void:
	var f: HFlowContainer = SR.choice("", [["vi", "VI"], ["en", "EN"], ["x", "Lam và vàng", 200]], "vi", _cb, "PaletteRow")
	_host.add_child(f)
	await _frames()
	ok(f.name == "PaletteRow" and f.get_child_count() == 3, "no label: the box holds only the buttons")
	ok(_pressed(f) == 1 and (f.get_child(0) as Button).button_pressed, "one current choice")
	await _frames()
	ok((f.get_child(0) as Control).find_valid_focus_neighbor(SIDE_RIGHT) == f.get_child(1)
		and (f.get_child(2) as Control).find_valid_focus_neighbor(SIDE_LEFT) == f.get_child(1), "left / right walk along the options")
	var w := (f.get_child(1) as Control).size.x
	(f.get_child(1) as Button).pressed.emit()
	(f.get_child(1) as Button).pressed.emit()
	await _frames()
	ok(_got == ["en"], "callback once per change, got %s" % str(_got))
	ok(_pressed(f) == 1 and f.get_child(1).has_meta("sel_prev") and not f.get_child(0).has_meta("sel_prev"), "the mark moved")
	ok(is_equal_approx((f.get_child(1) as Control).size.x, w), "a chosen block keeps its width")


func test_choice_wrap() -> void:
	var opts := [["a", "Dễ", 150], ["b", "Thường", 150], ["c", "Khó", 150], ["d", "Anh hùng", 150]]
	var f: HFlowContainer = SR.choice("Độ khó", opts, "a", _cb)
	f.size.x = 1000.0
	_host.add_child(f)
	await _frames()
	var l: Control = f.get_child(0)
	ok(is_equal_approx(f.get_child(1).position.y, l.position.y), "wide: one line")
	f.size.x = 544.0
	await _frames(6)
	ok(f.get_child(1).position.y > l.position.y and is_zero_approx(f.get_child(1).position.x), "tight: the words take their own line")
	ok(f.size.x <= 544.5, "tight: box is %d wide" % f.size.x)
	f.size.x = 1000.0
	await _frames(6)
	ok(is_equal_approx(f.get_child(1).position.y, l.position.y), "wide again: one line")


func test_rail() -> void:
	var r: VBoxContainer = SR.rail(SIZES, "sound", _cb)
	_host.add_child(r)
	await _frames()
	for it: Array in SIZES:
		ok(r.has_node("Tab_" + str(it[0])), "Tab_%s is missing" % it[0])
	ok(_pressed(r) == 1 and (r.get_node("Tab_sound") as Button).button_pressed, "current tab")
	(r.get_node("Tab_see") as Button).pressed.emit()
	(r.get_node("Tab_see") as Button).pressed.emit()
	ok(_got == ["see"] and (r.get_node("Tab_see") as Button).button_pressed and _pressed(r) == 1, "tab change")


func _texts(n: Node) -> String:
	var out := ""
	for l: Label in n.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			out += l.text + "|"
	return out


func test_proof() -> void:
	var c: PanelContainer = SR.proof()
	_host.add_child(c)
	await _frames()
	ok(c.find_child("Preview", true, false) != null, "Preview is missing")
	ok(c.find_child("ProofSeal", true, false) != null, "ProofSeal is missing")
	ok("Hai Bà Trưng" in _texts(c) and "Trung sisters" in _texts(c), "both languages: " + _texts(c))
	_loc.bilingual = false
	SR.proof_refresh(c)
	ok(not "Trung sisters" in _texts(c), "one language")
	_save.set_v("music", 0.25)
	SR.proof_refresh(c)
	var bars := c.find_children("*", "ProgressBar", true, false)
	ok(bars.size() == 2 and is_equal_approx(bars[0].value, 0.25), "the bar follows the volume")
	_save.set_v("cb_marks", false)
	SR.proof_refresh(c)
	ok("Đúng" in _texts(c) and "Sai" in _texts(c), "the words stay without the shapes")


func test_saved() -> void:
	var c: PanelContainer = SR.proof()
	_host.add_child(c)
	await _frames()
	var inner: Control = c.find_child("ProofSeal", true, false).get_meta("inner")
	var box: StyleBoxFlat = c.get_theme_stylebox("panel")
	ok(inner.modulate.a == 0.0, "not stamped before a change")
	SR.proof_saved(c)
	ok(inner.offset_transform_scale.x > 1.0 and box.shadow_offset.x > 3.0 and inner.modulate.a == 1.0, "stamp and plate start")
	var tw: Tween = c.get_meta("saved_tw")
	SR.proof_saved(c)
	ok(c.get_meta("saved_tw") == tw, "at most one stamp per 0.6 s")
	await create_timer(0.5).timeout
	ok(not tw.is_running() and inner.offset_transform_scale == Vector2.ONE and box.shadow_offset == Vector2(3, 3), "rest pose")


func test_saved_reduced() -> void:
	for k: String in ["reduce_motion", "low_fx"]:
		_save.d = _save._defaults()
		_save.set_v(k, true)
		var c: PanelContainer = SR.proof()
		_host.add_child(c)
		var inner: Control = c.find_child("ProofSeal", true, false).get_meta("inner")
		var box: StyleBoxFlat = c.get_theme_stylebox("panel")
		SR.proof_saved(c)
		for i in 5:
			ok(inner.offset_transform_scale == Vector2.ONE and inner.offset_transform_rotation == 0.0 and box.shadow_offset == Vector2(3, 3), k + ": nothing may move")
			await process_frame
		await create_timer(0.3).timeout
		ok(inner.modulate.a == 1.0, k + ": the seal still shows")


func test_widths() -> void:
	ok(SR.widths(1280.0) == Vector2(264, 320) and SR.widths(1558.0) == Vector2(300, 400) and SR.widths(1728.0) == Vector2(300, 400), "widths")
