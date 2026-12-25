extends SceneTree
## Headless tests for the opt-in kit widgets (src/ui/ui_parts.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/ui_parts_tests.gd --quit-after 3000

const IGNORE := Control.MOUSE_FILTER_IGNORE

var P: GDScript
var UIK: GDScript
var PAL: GDScript
var _pass := 0
var _fail := 0
var _save: Node
var _host: Control
var _e: Array = []


func _initialize() -> void:
	await process_frame
	P = load("res://src/ui/ui_parts.gd")
	UIK = load("res://src/ui/ui.gd")
	PAL = load("res://src/core/palette.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_ui_parts_tests_save.json"
	var tests: Array[Callable] = [test_types, test_surfaces, test_badge_contrast, test_seal, test_plain_modes, test_heading,
		test_selected, test_tone_quiet, test_icons, test_progress, test_enter, test_stamp, test_reduced, test_back]
	for t in tests:
		_save.d = _save._defaults()
		_host = Control.new()
		_host.size = Vector2(1280, 720)
		_host.theme = UIK.make_theme()
		root.add_child(_host)
		_e = []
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
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func ok(cond: bool, msg: String) -> void:
	if not cond:
		_e.append(msg)


func _btn(text := "Sử Ký") -> Button:
	var b: Button = UIK.button(text, func(): pass)
	_host.add_child(b)
	return b


func test_types() -> void:
	var made := {
		"card": P.card(Label.new(), "jade"), "well": P.well(Label.new()), "lacquer": P.lacquer(Label.new()),
		"badge": P.badge("Mới"), "seal": P.seal("MỚI\nNEW"), "band": P.band(), "bar": P.bar(), "pips": P.pips(3, 6),
	}
	for k: String in made:
		var c: Control = made[k]
		_host.add_child(c)
		ok(c.mouse_filter == IGNORE, k + " must not catch the mouse")
	for k: String in ["card", "well", "lacquer", "badge"]:
		ok(made[k] is PanelContainer and made[k].get_child_count() == 1, k + " wraps its child")
	ok(P.card().get_child_count() == 0, "card without a child")
	ok(made["band"] is TextureRect and made["bar"] is ProgressBar, "band / bar types")
	await process_frame


func test_surfaces() -> void:
	var a: StyleBox = P.card().get_theme_stylebox("panel")
	ok(a == P.card().get_theme_stylebox("panel"), "cards share one box")
	var pads := {}
	for t: String in ["", "red", "indigo", "jade", "gold", "selected", "locked"]:
		var s: StyleBoxFlat = P.card(null, t).get_theme_stylebox("panel")
		pads[s.get_minimum_size()] = true
		ok(PAL.contrast_ratio(UIK.INK, s.bg_color) >= 4.5, "ink on card " + t)
		ok(PAL.contrast_ratio(UIK.INK_SOFT, s.bg_color) >= 4.5, "soft ink on card " + t)
	ok(pads.size() == 1, "every card tone has the same padding")
	_save.d["high_contrast"] = true
	ok((P.card().get_theme_stylebox("panel") as StyleBoxFlat).shadow_size == 0, "no plate in high contrast")
	ok((P.lacquer(null).get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a == 1.0, "opaque lacquer in high contrast")


func test_badge_contrast() -> void:
	for r: String in ["indigo", "red", "green", "jade", "gold", "unknown"]:
		var b: PanelContainer = P.badge("x", r)
		var l: Label = b.get_child(0)
		var bg: Color = (b.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
		ok(PAL.contrast_ratio(l.get_theme_color("font_color"), bg) >= 4.5, "badge " + r)
		ok(b.get_combined_minimum_size().y >= 28.0, "badge height")


func test_seal() -> void:
	ok(P.seal("A", 20).custom_minimum_size.x >= 56.0, "seal minimum 56")
	for text: String in ["MỚI\nNEW", "XONG", "Đã hoàn thành", "MỚI"]:
		var s: Control = P.seal(text)
		var box := VBoxContainer.new()
		box.size = Vector2(300, 200)
		_host.add_child(box)
		box.add_child(s)
		await process_frame
		var inner: Control = s.get_meta("inner")
		ok(is_equal_approx(inner.rotation_degrees, -4.0), "a container must not reset the tilt")
		ok(absf(inner.position.x + inner.size.x * 0.5 - s.size.x * 0.5) < 1.0 and is_equal_approx(inner.size.x, inner.size.y), "inner stays square and centred")
		var l: Label = inner.get_child(inner.get_child_count() - 1)
		ok(l.get_theme_font_size("font_size") >= 16, "seal type size")
		ok(l.get_minimum_size().x <= inner.size.x * 0.82 and l.get_minimum_size().y <= inner.size.y, "'%s' fits: %s in %s" % [text, l.get_minimum_size(), inner.size])


func test_plain_modes() -> void:
	for mode: String in ["high_contrast", "dyslexia"]:
		_save.d["high_contrast"] = mode == "high_contrast"
		_save.d["dyslexia"] = mode == "dyslexia"
		var b: TextureRect = P.band()
		ok(b.texture == null and not b.visible, "band is a no-op: " + mode)
		var l: Label = P.misprint(UIK.label("Tên", 38))
		ok(not l.has_theme_color_override("font_shadow_color"), "misprint is a no-op: " + mode)
		_host.add_child(P.seal("MỚI"))
		await process_frame
	_save.d = _save._defaults()
	_save.d["low_fx"] = true
	ok(not P.misprint(UIK.label("Tên", 38)).has_theme_color_override("font_shadow_color"), "no misprint in low effects")


func test_heading() -> void:
	var h1: Label = P.heading("Khám phá", UIK.T_H1)
	ok(h1.get_theme_constant("shadow_offset_x") == 2 and h1.get_theme_constant("shadow_offset_y") == 3, "H1 plate offset")
	ok(h1.get_theme_color("font_shadow_color") == UIK.GOLD, "H1 plate is gold")
	ok(P.misprint(UIK.label("x", 84)).get_theme_constant("shadow_offset_x") == 4, "display plate offset")
	ok(not P.heading("x").has_theme_color_override("font_shadow_color"), "H2 is one ink")
	ok(not P.misprint(UIK.label("x", 22)).has_theme_color_override("font_shadow_color"), "body text never misprinted")
	ok(P.heading("x", UIK.T_H3).get_theme_font("font") == UIK.FONT_STRONG, "H3 is SemiBold")


func test_selected() -> void:
	for wrap: Callable in [func(b): return b, func(b): return UIK.primary(b), func(b): return P.tone(b, "red")]:
		var b: Button = wrap.call(_btn())
		var min_y := b.get_combined_minimum_size().y
		var before := _look(b)
		ok(P.selected(b) == b, "returns the button")
		P.selected(b)  # twice is the same as once
		ok(not b.disabled and b.focus_mode == Control.FOCUS_ALL, "stays enabled and focusable")
		ok(b.get_theme_color("font_color") == UIK.PAPER_LIGHT and b.get_theme_color("font_hover_color") == UIK.PAPER_LIGHT, "light label")
		ok(b.get_theme_stylebox("normal") == b.get_theme_stylebox("hover"), "hover stays sunk")
		ok(b.get_combined_minimum_size().y == min_y, "height unchanged")
		P.selected(b, false)
		ok(_look(b) == before, "deselect restores the old look")
		P.selected(b, false)
	ok(PAL.contrast_ratio(UIK.PAPER_LIGHT, UIK.INDIGO) >= 4.5, "selected contrast")
	await process_frame


func _look(b: Button) -> Array:
	var out: Array = [b.icon]
	for k: String in ["normal", "hover", "pressed", "hover_pressed"]:
		out.append(b.get_theme_stylebox(k) if b.has_theme_stylebox_override(k) else null)
	for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		out.append(b.get_theme_color(k) if b.has_theme_color_override(k) else null)
	return out


func test_tone_quiet() -> void:
	for scale: int in [100, 115, 130]:
		_save.d["text_scale"] = scale
		var plain := _btn().get_theme_stylebox("normal").get_minimum_size()
		for t: String in ["red", "indigo", "jade", "gold"]:
			var b: Button = P.tone(_btn(), t)
			ok(b.get_theme_stylebox("normal").get_minimum_size().is_equal_approx(plain), "tone %s margins at %d" % [t, scale])
			ok(b.get_theme_stylebox("normal") == P.tone(_btn(), t).get_theme_stylebox("normal"), "tones share boxes")
		var q: Button = P.quiet(_btn())
		ok(q.get_theme_stylebox("normal").get_minimum_size().is_equal_approx(plain), "quiet margins at %d" % scale)
		ok(P.selected(_btn()).get_theme_stylebox("normal").get_minimum_size().is_equal_approx(plain), "selected margins at %d" % scale)
	var b := _btn()
	P.tone(b, "nope")
	ok(not b.has_theme_stylebox_override("normal") or UIK.fs(22) != 22, "unknown tone changes nothing")
	for w: Color in [UIK.WASH_RED, UIK.WASH_INDIGO, UIK.WASH_JADE, UIK.GOLD_LIGHT]:
		ok(PAL.contrast_ratio(UIK.INK, w) >= 4.5, "ink on wash")
	var c: Button = P.selected(_btn())
	P.tone(c, "jade")
	ok(c.get_theme_color("font_color") == UIK.PAPER_LIGHT, "tone on a selected button keeps it selected")
	P.selected(c, false)
	ok(c.get_theme_stylebox("normal") == P.tone(_btn(), "jade").get_theme_stylebox("normal"), "and shows after deselect")


func test_icons() -> void:
	var hits := [0]
	var b: Button = P.button_icon("back", "Quay lại", func(): hits[0] += 1, Vector2(150, 56))
	_host.add_child(b)
	ok(b.text == "Quay lại" and b.custom_minimum_size == Vector2(150, 56), "text and size kept")
	b.pressed.emit()
	ok(hits[0] == 1, "callback runs")
	var none: Button = P.button_icon("no_such_icon", "x", func(): pass)
	_host.add_child(none)
	ok(none.icon == null, "unknown icon gives a plain button")
	if b.icon == null:
		print("note: SKIN.icon has no 'back' yet, tint checks skipped")
		return
	await process_frame
	ok(b.icon.get_width() == 28, "icon drawn at 28 units, not at its baked size")
	ok(b.get_theme_color("icon_normal_color") == b.get_theme_color("font_color"), "icon follows the label")
	UIK.primary(b)
	ok(b.get_theme_color("icon_normal_color") == b.get_theme_color("font_color"), "also after primary()")
	var old := b.icon
	P.selected(b)
	ok(b.icon != old and b.get_theme_color("icon_hover_color") == UIK.PAPER_LIGHT, "selected shows a light tick")
	P.selected(b, false)
	ok(b.icon == old, "icon returns")


func test_progress() -> void:
	for r: String in ["", "jade", "gold", "bad", "gold_lacquer", "lacquer"]:
		var p: ProgressBar = P.bar(r)
		p.size = Vector2(200, 20)
		p.value = 50
		_host.add_child(p)
		ok(p.get_combined_minimum_size().y == 20.0 and not p.show_percentage, "bar height " + r)
	ok((P.bar("gold").get_theme_stylebox("fill") as StyleBoxFlat).bg_color == UIK.GOLD, "gold fill")
	ok((P.bar("gold_lacquer").get_theme_stylebox("fill") as StyleBoxFlat).bg_color == UIK.GOLD, "gold fill on lacquer")
	var c: Control = P.pips(2, 6)
	_host.add_child(c)
	ok(c.custom_minimum_size == Vector2(24 * 6 - 6, 18), "pips size %s" % c.custom_minimum_size)
	ok(P.pips(0, 0).custom_minimum_size.x == 0.0, "no pips")
	await process_frame


func test_enter() -> void:
	for kind: String in ["rise", "pop", "fade"]:
		var c := Control.new()
		c.size = Vector2(100, 40)
		c.modulate.a = 0.8
		P.enter(c, kind)  # before the tree: starts on entry
		ok(c.modulate.a > 0.7, "waits for the tree")
		_host.add_child(c)
		ok(c.has_meta("fx_tw") and c.modulate.a == 0.0, kind + " starts from clear")
		P.enter(c, kind)  # a restart must not lose the real alpha
		var at := c.position
		await create_timer(0.35).timeout
		ok(is_equal_approx(c.modulate.a, 0.8), kind + " ends at its own alpha, got %f" % c.modulate.a)
		ok(c.offset_transform_position == Vector2.ZERO and c.offset_transform_scale == Vector2.ONE, kind + " ends at rest")
		ok(not c.has_meta("fx_tw") and not c.offset_transform_enabled and c.position == at, kind + " leaves nothing behind")
	var b := _btn()
	P.enter(b)
	await create_timer(0.3).timeout
	ok(b.offset_transform_enabled, "a button keeps its press motion")


func test_stamp() -> void:
	var s: Control = P.seal("MỚI")
	_host.add_child(s)
	P.stamp(s)
	ok(s.has_meta("fx_tw") and s.offset_transform_scale.x > 1.5, "stamp starts large")
	await create_timer(0.4).timeout
	ok(s.offset_transform_scale == Vector2.ONE and is_zero_approx(s.offset_transform_rotation) and not s.has_meta("fx_tw"), "stamp lands")


func test_reduced() -> void:
	for k: String in ["reduce_motion", "low_fx"]:
		_save.d = _save._defaults()
		_save.d[k] = true
		var c := Control.new()
		_host.add_child(c)
		var n := get_processed_tweens().size()
		for kind: String in ["rise", "pop", "fade"]:
			P.enter(c, kind, 0.1)
		P.stamp(c)
		ok(get_processed_tweens().size() == n and not c.has_meta("fx_tw"), "no tween under " + k)
		ok(c.modulate.a == 1.0 and c.offset_transform_scale == Vector2.ONE, "shown at once under " + k)


func test_back() -> void:
	var b := Button.new()
	ok(not P.is_back(b) and not P.is_back(null), "plain button")
	b.text = "< Về"
	ok(P.is_back(b), "legacy text")
	b.text = "Về"
	b.set_meta("back", true)
	ok(P.is_back(b), "meta")
	b.free()
