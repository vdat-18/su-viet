extends SceneTree
## Headless tests for the kit theme and carved blocks in ui.gd (docs/ui/01-ui-kit.md 4.3): label contrast on every
## button face, unchanged minimum sizes and margins at 100 / 115 / 130, shared boxes, motion rules, caption ink.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/ui_kit_tests.gd --quit-after 3000
## Uses a scratch save path; the real save is not touched.

const MIN_RATIO := 4.5
var Palette: GDScript  # loaded late: it names autoloads

var _pass := 0
var _fail := 0
var _save: Node
var UIS: GDScript


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_save.path = "user://ui_kit_test.json"
	_save.d = {"lang": "vi"}
	UIS = load("res://src/ui/ui.gd")
	Palette = load("res://src/core/palette.gd")
	_colours()
	await _sizes()
	_shared()
	await _motion()
	_labels()
	await _tapped_away()
	await _page()
	if FileAccess.file_exists(_save.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_save.path))
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  " + what)


func _contrast(fg: Color, bg: Color, what: String) -> void:
	var r: float = Palette.contrast_ratio(fg, bg)
	_check(fg.a == 1.0 and r >= MIN_RATIO, "%s: %.2f" % [what, r])


func _colours() -> void:
	var t: Theme = UIS.make_theme()
	var slots := ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color", "font_outline_color"]
	# what each face is painted with (the blocks are textures, so the colour cannot be read back)
	var block := {"font_color": UIS.PAPER_DARK, "font_focus_color": UIS.PAPER_DARK, "font_hover_color": UIS.GOLD_LIGHT,
		"font_pressed_color": UIS.INDIGO, "font_hover_pressed_color": UIS.INDIGO, "font_disabled_color": UIS.PAPER}
	var box_of := {"font_color": "normal", "font_focus_color": "normal", "font_hover_color": "hover", "font_pressed_color": "pressed",
		"font_hover_pressed_color": "hover_pressed", "font_disabled_color": "disabled"}
	for type: String in ["Button", "OptionButton", "CheckButton", "CheckBox"]:
		for s: String in slots:
			_check(t.has_color(s, type), "%s names %s" % [type, s])
		for s: String in block:
			var face: Color = block[s]
			if type != "Button":
				var sb: String = box_of[s]
				if not t.has_stylebox(sb, type):
					sb = "pressed"
				face = (t.get_stylebox(sb, type) as StyleBoxFlat).bg_color
			_contrast(t.get_color(s, type), face, "%s %s" % [type, s])
	_check(not t.has_stylebox("hover_pressed", "Button"), "Button hover_pressed falls back to pressed")
	_contrast(UIS.PAPER_LIGHT, UIS.RED, "primary label")
	_contrast(UIS.PAPER_LIGHT, UIS.RED_DEEP, "primary pressed label")
	for wash: Color in [UIS.WASH_RED, UIS.WASH_INDIGO, UIS.WASH_JADE, UIS.GOLD_LIGHT]:
		_contrast(UIS.INK, wash, "tone label")
		_contrast(UIS.RED_DEEP, wash.lightened(0.35), "tone hover label")
	for type: String in ["LineEdit", "TextEdit"]:
		_contrast(t.get_color("font_color", type), UIS.PAPER_LIGHT, type + " text")
		_contrast(t.get_color("font_placeholder_color", type), UIS.PAPER_LIGHT, type + " placeholder")
		_contrast(t.get_color("font_selected_color", type), t.get_color("selection_color", type), type + " selection")
	_contrast(t.get_color("font_color", "PopupMenu"), UIS.PAPER_LIGHT, "popup row")
	_contrast(t.get_color("font_hover_color", "PopupMenu"), UIS.GOLD_LIGHT, "popup hovered row")
	_contrast(t.get_color("font_color", "ProgressBar"), UIS.JADE, "progress label on the fill")
	for k: Array in [["grabber", "HSlider"], ["checked", "CheckBox"], ["unchecked", "CheckBox"], ["checked", "CheckButton"], ["arrow", "OptionButton"]]:
		_check(t.has_icon(k[0], k[1]), "%s has its own %s" % [k[1], k[0]])


## Sizes measured on the kit before the repaint. Only the four agreed changes may differ: scrollbar 8 -> 10,
## slider coin 16 -> 32, tick box 16 -> 28, popup rows.
func _sizes() -> void:
	var before := {
		100: {"button": Vector2(119, 56), "primary": Vector2(119, 56), "tall": Vector2(119, 103.2), "raw": Vector2(73, 47.2), "switch": Vector2(189, 55.2), "panel": Vector2(37, 87), "line": Vector2(108, 40), "bar": Vector2(4, 32), "option": 40.0, "check": 56.0},
		115: {"button": Vector2(131, 56), "primary": Vector2(131, 56), "tall": Vector2(131, 108), "raw": Vector2(79, 51.2), "switch": Vector2(199, 55.2), "panel": Vector2(37, 95), "line": Vector2(120, 44), "bar": Vector2(4, 36), "option": 44.0, "check": 56.0},
		130: {"button": Vector2(147, 56), "primary": Vector2(147, 56.2), "tall": Vector2(147, 123), "raw": Vector2(86, 56.2), "switch": Vector2(212, 56.2), "panel": Vector2(37, 105), "line": Vector2(136, 49), "bar": Vector2(4, 41), "option": 49.0, "check": 56.2},
	}
	for pct: int in before:
		_save.d["text_scale"] = pct
		var host := Control.new()
		host.theme = UIS.make_theme()
		root.add_child(host)
		var nop := func() -> void: pass
		var raw := Button.new()
		raw.text = "Thử"
		var sw := CheckButton.new()
		sw.text = "Phụ đề"
		var chk := CheckBox.new()
		chk.text = "Phụ đề"
		var opt := OptionButton.new()
		opt.add_item("Lớp 4")
		var made := {"button": UIS.button("Bắt đầu", nop), "primary": UIS.primary(UIS.button("Bắt đầu", nop)), "tall": UIS.button("Bắt đầu\nhai\nba", nop),
			"raw": raw, "switch": sw, "panel": UIS.panel(UIS.label("x")), "line": LineEdit.new(), "bar": ProgressBar.new(), "option": opt, "check": chk}
		for k: String in made:
			host.add_child(made[k])
		await process_frame
		for k: String in made:
			var got: Vector2 = (made[k] as Control).get_combined_minimum_size()
			var want: Variant = before[pct][k]
			var ok: bool = got.is_equal_approx(want) if want is Vector2 else is_equal_approx(got.y, want)
			_check(ok, "%s at %d is %s, was %s" % [k, pct, got, want])
		var v := 19.2 if pct == 100 else 12.0
		for s: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var b: StyleBox = (made["button"] as Button).get_theme_stylebox(s)
			_check(is_equal_approx(b.content_margin_top + b.content_margin_bottom, v) and is_equal_approx(b.content_margin_left + b.content_margin_right, 32.0), "%s margins at %d" % [s, pct])
		host.queue_free()
	_save.d["text_scale"] = 100


func _shared() -> void:
	var nop := func() -> void: pass
	var a: Button = UIS.primary(UIS.button("a", nop))
	var b: Button = UIS.primary(UIS.button("b", nop))
	for s: String in ["normal", "hover", "pressed"]:
		_check(a.get_theme_stylebox(s) == b.get_theme_stylebox(s), "primary shares its %s box" % s)
	_check(not a.has_theme_color_override("font_disabled_color"), "a disabled primary keeps the readable disabled ink")
	var t1: Theme = UIS.make_theme()
	var t2: Theme = UIS.make_theme()
	_check(t1.get_stylebox("normal", "Button") == t2.get_stylebox("normal", "Button"), "themes share the block")
	_check(t1.get_stylebox("panel", "PanelContainer") == t2.get_stylebox("panel", "PanelContainer"), "themes share the sheet")
	for kind: String in ["default", "primary", "selected", "quiet", "tone_red", "tone_indigo", "tone_jade", "tone_gold"]:
		var d: Dictionary = UIS._button_boxes(kind)
		for s: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			_check(d.get(s) is StyleBox and is_equal_approx((d[s] as StyleBox).get_minimum_size().y, 19.2), "%s has a %s face of the same size" % [kind, s])
	var sunk: StyleBox = UIS._button_boxes()["pressed"]
	_check(sunk.content_margin_top > sunk.content_margin_bottom, "the label sinks with the face")
	_save.d["high_contrast"] = true
	_check(UIS._button_boxes()["normal"] != t1.get_stylebox("normal", "Button") and UIS.frame() != t1.get_stylebox("panel", "PanelContainer"), "high contrast has its own faces")
	_save.d["high_contrast"] = false
	a.free()
	b.free()


func _motion() -> void:
	var b: Button = UIS.button("Thử", func() -> void: pass)
	root.add_child(b)
	_save.d["reduce_motion"] = true
	b.button_down.emit()
	await create_timer(0.2).timeout
	_check(b.offset_transform_scale == Vector2.ONE and not b.has_meta("tw"), "reduced motion: a press does not scale")
	b.button_up.emit()
	_save.d["reduce_motion"] = false
	b.button_down.emit()
	var first: Tween = b.get_meta("tw")
	await create_timer(0.25).timeout
	_check(b.offset_transform_scale.is_equal_approx(Vector2.ONE * 0.97), "a press sinks to 0.97 (%s)" % b.offset_transform_scale)
	b.button_up.emit()
	_check(b.get_meta("tw") != first and not first.is_valid(), "one tween per button")
	b.disabled = true
	b.button_up.emit()
	await create_timer(0.25).timeout
	_check(b.offset_transform_scale.is_equal_approx(Vector2.ONE), "a button disabled by its own press comes back to size")
	b.queue_free()


func _labels() -> void:
	for pair: Array in [[0.65, UIS.INK_SOFT], [0.5, UIS.INK_SOFT], [0.85, UIS.INK], [1.0, UIS.INK]]:
		var l: Label = UIS.label("x", 18, Color(UIS.INK, pair[0]))
		_check(l.get_theme_color("font_color") == pair[1], "ink at %s is opaque" % pair[0])
		l.free()
	var red: Label = UIS.label("x", 18, Color(UIS.RED, 0.5))
	_check(is_equal_approx(red.get_theme_color("font_color").a, 0.5), "other colours keep their alpha")
	red.free()
	_check(not UIS.kind_badge("legend").contains("a8761a"), "legend badge uses the readable gold")


class Errors extends Logger:
	var seen: Array[String] = []
	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		seen.append(code + " " + rationale)


## A finger taps a button and its screen closes before the press could count as a hold: no script error.
func _tapped_away() -> void:
	var b: Button = UIS.button("x", func(): pass)
	root.add_child(b)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.device = InputEvent.DEVICE_ID_EMULATION
	var log := Errors.new()
	OS.add_logger(log)
	UIS._hint_input(down, b)
	b.free()
	await create_timer(UIS.HOLD_SEC + 0.2, true, false, true).timeout
	OS.remove_logger(log)
	_check(log.seen.is_empty(), "a tap that removes its button leaves no error: " + str(log.seen))


func _page() -> void:
	var host := Control.new()
	root.add_child(host)
	UIS.page(host, "Khám phá")
	var back := host.find_child("Back", true, false) as Button
	_check(back != null and bool(back.get_meta("back", false)) and UIS.is_back(back), "the back button is marked")
	_check(back != null and back.custom_minimum_size == Vector2(150, 56), "the back button keeps its size")
	await create_timer(0.5).timeout
	for l: Node in host.find_children("*", "Label", true, false):
		if (l as Label).text == "Khám phá" and (l as Label).has_theme_color_override("font_shadow_color"):
			_check((l as Label).get_theme_constant("shadow_offset_x") == 2 and (l as Label).get_theme_constant("shadow_offset_y") == 3, "the title plate lands in register")
	host.queue_free()
	await process_frame
