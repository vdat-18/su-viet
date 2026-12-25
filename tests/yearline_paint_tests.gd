extends SceneTree
## Headless tests for the year ruler's paint (src/ui/yearline.gd): one era plate, one red button, cached drawing.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/yearline_paint_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

const FILE := "res://src/ui/yearline.gd"
var _pass := 0
var _fail := 0
var _save: Node
var _loc: Node
var _page: Control
var _ended := false  # set by the last line of every test


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var lang: String = str(_loc.lang)
	_save.path = "user://_yearline_paint_tests_save.json"
	_save.d = _save._defaults()
	root.size = Vector2i(1280, 720)
	for t: Callable in [t_source, t_era_plate, t_band_follows_handle, t_one_primary, t_zoom_button, t_steady_height, t_fits]:
		var before := _fail
		_ended = false
		await t.call()
		ok(_ended, "%s stopped by a script error" % t.get_method())
		if _fail == before:
			_pass += 1
			print("PASS  %s" % t.get_method())
	if _page != null:
		_page.free()
	_loc.lang = lang
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func ok(c: bool, m: String) -> void:
	if not c:
		_fail += 1
		print("FAIL  ", m)


func _open(year: int, w := 1280.0) -> Control:
	if _page != null:
		_page.free()
	_page = load(FILE).new()
	_page.set("args", {"year": year})
	_page.theme = load("res://src/ui/ui.gd").make_theme()
	root.add_child(_page)
	_page.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_page.size = Vector2(w, 720)
	for i in 6:
		await process_frame
	return _page


func _body(src: String, from: String) -> String:
	var i := src.find(from)
	var j := src.find("\n\tfunc ", i + 5)
	return src.substr(i, (j if j > 0 else src.length()) - i)


func t_source() -> void:
	var src := FileAccess.get_file_as_string(FILE).replace("\r\n", "\n")
	var re := RegEx.new()
	re.compile("func _process\\(|func _physics_process|Timer\\.new|create_timer|create_tween|set_process\\(true|set_physics_process\\(true")
	ok(re.search(src) == null, "the screen must stay still")
	ok(not src.contains("Color.WHITE"), "Color.WHITE is off the palette")
	var at := src.find("class Track")
	var paint := src.substr(at)
	for f in ["_draw", "_draw_bands", "_draw_episodes", "_draw_lives", "_draw_axis", "_draw_handle", "_mark", "_end_cap", "_born", "_died"]:
		var body := _body(paint, "\tfunc %s(" % f)
		ok(body.length() > 20, "%s not found" % f)
		ok(not body.contains("UI.box(") and not body.contains("PackedVector2Array("), "%s builds objects while drawing" % f)
	_ended = true


func t_era_plate() -> void:
	var p: Control = await _open(1288)
	var t: Control = p.get("_track")
	var labels: Array = t.get("_labels")
	ok(labels.size() == 1, "full view shows %d era plates" % labels.size())
	ok(not labels.is_empty() and str(labels[0]["text"]) == str(_loc.pick(p.call("_band_at", 1288)["name"])), "the plate names the era of 1288")
	p.call("_toggle_zoom")
	await process_frame
	labels = t.get("_labels")
	ok(labels.size() >= 1 and bool(labels[0]["now"]), "zoomed view keeps the current era's plate")
	for a: Dictionary in labels:
		ok(int(a["row"]) < 2, "plate in a third row")
		ok(float(a["x"]) >= 0.0 and float(a["x"]) + float(a["w"]) <= t.size.x, "plate off the track")
		for b: Dictionary in labels:
			ok(is_same(a, b) or a["row"] != b["row"] or a["x"] + a["w"] <= b["x"] or b["x"] + b["w"] <= a["x"], "plates overlap")
	_ended = true


func t_band_follows_handle() -> void:
	var p: Control = await _open(1288)
	var t: Control = p.get("_track")
	var stops: Array = p.get("_stops")
	for zoom in 2:
		for y: int in stops:
			p.call("_set_year", y)
			var bands: Array = p.get("_bands")
			ok(is_same(bands[int(t.get("_now"))], p.call("_band_at", y)), "solid band is not the era of %d" % y)
			ok((t.get("_labels") as Array).size() >= 1, "no era plate at %d" % y)
		p.call("_toggle_zoom")
	ok(absi(int(t.call("year_at", t.call("x_of", 1288))) - 1288) <= 1, "x_of / year_at round trip")
	ok(int(t.call("year_at", 10.0)) == -100000, "left end is the legend zone")
	_ended = true


func t_one_primary() -> void:
	var p: Control = await _open(1288)
	var face: StyleBox = load("res://src/ui/ui.gd").primary(Button.new()).get_theme_stylebox("normal")
	var n := 0
	for b: Button in p.find_children("*", "Button", true, false):
		if b.has_theme_stylebox_override("normal") and b.get_theme_stylebox("normal") == face:
			n += 1
	ok(n == 1, "%d primary buttons" % n)
	_ended = true


func t_zoom_button() -> void:
	var p: Control = await _open(1288)
	var b: Button = p.get("_btn_zoom")
	p.call("_toggle_zoom")
	ok(b.has_meta("sel_prev") and b.text == str(_loc.t("yl_zoom_out")), "zoomed: button reads as on")
	p.call("_toggle_zoom")
	ok(not b.has_meta("sel_prev") and b.text == str(_loc.t("yl_zoom_in")), "full view: button is plain again")
	_ended = true


func t_steady_height() -> void:
	var p: Control = await _open(1288)
	var t: Control = p.get("_track")
	var h := t.custom_minimum_size.y
	for y in [-200, 40, 938, 1400, 1975]:
		p.call("_set_year", y)
		ok(is_equal_approx(t.custom_minimum_size.y, h), "full view changes height at %d" % y)
	print("      track %.0f x %.0f" % [t.size.x, t.size.y])
	_ended = true


func t_fits() -> void:
	for lang: String in ["vi", "en"]:
		_loc.lang = lang
		for pct in [100, 115, 130]:
			_save.d["text_scale"] = pct
			var p: Control = await _open(1288)
			var row: Control = (p.get("_era_l") as Control).get_parent()
			var worst := 0.0
			for y: int in p.get("_stops"):
				p.call("_set_year", y)
				worst = maxf(worst, row.get_combined_minimum_size().x)
			ok(worst <= 1200.0, "%s %d%%: year and era line needs %.0f" % [lang, pct, worst])
	_loc.lang = "vi"
	_save.d.erase("text_scale")
	_ended = true
