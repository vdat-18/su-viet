extends SceneTree
## Headless tests for the "Easy to see, easy to use" panel (src/core/access_logic.gd, src/ui/access_panel.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/access_panel_tests.gd --quit-after 3000
## Also prints the contrast audit of the main UI palette (pairs under their WCAG minimum are listed).

var AL: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	AL = load("res://src/core/access_logic.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_access_panel_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_ratio_math, test_contrast_color, test_audit, test_save_roundtrip, test_reset, test_toast_theme, test_screen, test_strings]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d fail" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func test_ratio_math() -> Array:
	var e: Array = []
	if absf(AL.ratio(Color.BLACK, Color.WHITE) - 21.0) > 0.01:
		e.append("black on white should be 21")
	if absf(AL.ratio(Color.WHITE, Color.WHITE) - 1.0) > 0.001:
		e.append("same colour should be 1")
	# known value: #777777 on white = 4.48
	if absf(AL.ratio(Color("777777"), Color.WHITE) - 4.48) > 0.02:
		e.append("777 on white = %f" % AL.ratio(Color("777777"), Color.WHITE))
	if AL.ratio(Color(0, 0, 0, 0.5), Color.WHITE) >= AL.ratio(Color.BLACK, Color.WHITE):
		e.append("translucent must be lower")
	return e


func test_contrast_color() -> Array:
	var e: Array = []
	for c: Color in [Color("d9a12b"), Color("c88a12"), Color(AL.INK, 0.4), Color("b8321f"), Color.WHITE]:
		var f: Color = AL.contrast_color(c, AL.PAPER)
		if AL.ratio(f, AL.PAPER) < 4.5:
			e.append("contrast_color result too low for %s" % str(c))
		if f.a != 1.0:
			e.append("result not opaque")
	var d: Color = AL.contrast_color(Color("444444"), Color("1c1412"))
	if AL.ratio(d, Color("1c1412")) < 4.5:
		e.append("dark background not fixed")
	var same: Color = AL.contrast_color(AL.INK, AL.PAPER)
	if not same.is_equal_approx(AL.INK):
		e.append("passing colour must stay unchanged")
	return e


func test_audit() -> Array:
	var e: Array = []
	var rows: Array = AL.audit()
	print("---- contrast audit (%d pairs)" % rows.size())
	for r: Dictionary in rows:
		print("  %s %5.2f:1 (need %.1f)  %s" % ["ok  " if r["pass"] else "LOW ", r["ratio"], r["need"], r["use"]])
	# the core pairs of the UI must be fine
	for r: Dictionary in rows:
		var u: String = r["use"]
		if (u.begins_with("body text") or u.begins_with("secondary button: ") or u.begins_with("primary button: ")) and not r["pass"]:
			e.append("core pair below minimum: %s" % u)
	print("---- below minimum: %d" % AL.failures().size())
	return e


func test_save_roundtrip() -> Array:
	var e: Array = []
	var Access: GDScript = load("res://src/core/access.gd")
	var Panel: GDScript = load("res://src/ui/access_panel.gd")
	for s in AL.SIZE_LEVELS:
		_save.set_v("text_scale", s)
		if Access.text_scale() != s:
			e.append("text_scale %d not read back" % s)
	_save.set_v("high_contrast", true)
	if not Access.high_contrast():
		e.append("high contrast not read back")
	Access.set_reduce_motion(true)
	if not Access.reduce_motion() or _save.get_v("shake", true) != false or _save.get_v("motion", true) != false:
		e.append("reduce motion did not mirror into shake/motion")
	Access.set_reduce_motion(false)
	if _save.get_v("shake", false) != true:
		e.append("shake not restored")
	Panel.set_kid_mode(true)
	if not Panel.kid_mode() or not bool(_save.get_v("assist", false)):
		e.append("kid mode on")
	Panel.set_kid_mode(false)
	if Panel.kid_mode() or bool(_save.get_v("assist", true)):
		e.append("kid mode off")
	# survives a file round trip
	_save.set_v("voice", false)
	_save.save()
	var back: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(_save.path)))
	if not (back is Dictionary) or (back as Dictionary).get("voice", true) != false:
		e.append("voice not in the saved file")
	return e


func test_reset() -> Array:
	var e: Array = []
	var Panel: GDScript = load("res://src/ui/access_panel.gd")
	_save.set_v("text_scale", 130)
	_save.set_v("high_contrast", true)
	_save.set_v("voice", false)
	_save.set_v("ac_labels", false)
	Panel.set_kid_mode(true)
	Panel.reset_defaults()
	if not AL.is_default(Callable(_save, "get_v")):
		e.append("not default after reset")
	if Panel.kid_mode():
		e.append("kid mode still on")
	return e


func test_toast_theme() -> Array:
	var e: Array = []
	var stub := GDScript.new()
	stub.source_code = "extends Node\nvar ui: Control\nvar toast_box: Control\n"
	stub.reload()
	var m: Node = stub.new()
	m.set("ui", Control.new())
	m.set("toast_box", Control.new())
	var fx: Node = root.get_node("Fx")
	var old: Variant = fx.get("main")
	fx.set("main", m)
	(load("res://src/core/access.gd") as GDScript).apply(false)
	var t: Theme = (m.get("toast_box") as Control).theme
	if t == null or t != (m.get("ui") as Control).theme:
		e.append("toasts did not get the new theme")
	fx.set("main", old)
	(m.get("ui") as Control).free()
	(m.get("toast_box") as Control).free()
	m.free()
	return e


func test_screen() -> Array:
	var e: Array = []
	for lang in ["vi", "en"]:
		root.get_node("Loc").set_language(lang)
		for size in [Vector2i(844, 390), Vector2i(1280, 720)]:
			for sc in AL.SIZE_LEVELS:
				_save.set_v("text_scale", sc)
				_save.set_v("high_contrast", sc == 130)
				root.size = size
				var n: Control = (load("res://src/ui/access_panel.gd") as GDScript).new()
				n.set("args", {})
				n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				root.add_child(n)
				await process_frame
				await process_frame
				if not bool(n.call("_buttons_ok")):
					e.append("button < 56 px: %s %s %d" % [lang, str(size), sc])
				for cb in n.find_children("*", "CheckButton", true, false):
					if (cb as Control).size.y < 55.0:
						e.append("switch < 56 px: %s %s" % [lang, str(size)])
						break
				if n.find_child("Preview", true, false) == null:
					e.append("no preview")
				n.queue_free()
				await process_frame
	root.get_node("Loc").set_language("vi")
	_save.set_v("text_scale", 100)
	_save.set_v("high_contrast", false)
	return e


func test_strings() -> Array:
	var e: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/access_panel.json"))
	if not (d is Dictionary):
		return ["bad json"]
	for k: String in ["ac_btn", "ac_desc", "ac_title", "ac_reset"]:
		if not (d as Dictionary).has(k):
			e.append("missing " + k)
	return e
