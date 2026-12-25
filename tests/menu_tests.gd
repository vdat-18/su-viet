extends SceneTree
## Headless tests for the title screen (src/ui/menu.gd): parts, clear picture, focus, language, opening, reduced looks.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/menu_tests.gd --quit-after 4000

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1558, 720)]
const PARTS: Array[String] = ["Scene", "Logo", "Seal", "Subtitle", "Play", "Nav", "Utilities", "RankChip", "TodayTab", "HomeStrip"]

var MENU: GDScript
var TS: GDScript
var _ui: GDScript
var _save: Node
var _loc: Node
var _data: Node
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	MENU = load("res://src/ui/menu.gd")
	TS = load("res://src/ui/title_scene.gd")
	_ui = load("res://src/ui/ui.gd")
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_data = root.get_node("Data")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	var saved_lang: String = str(_loc.lang)
	_save.path = "user://_menu_tests_save.json"
	var tests: Array[Callable] = [test_layout, test_no_shade_one_red, test_language, test_progress_line, test_opening, test_new_rank, test_reduced, test_plain, test_focus_links, test_safe_area]
	for t in tests:
		_fresh()
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	_loc.lang = saved_lang
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _fresh() -> void:
	_save.d = _save._defaults()
	_save.d["reduce_motion"] = false
	_save.d["low_fx"] = false
	_save.d["text_scale"] = 100
	_loc.lang = "vi"
	MENU.set("_printed", true)
	MENU.set("_last_rank", [])


func _full() -> void:
	for ep: Dictionary in _data.episodes:
		_save.d["done"][str(ep["id"])] = true
	_save.d["runs"] = 9


func _open(size: Vector2i, wait := 6) -> Control:
	var sv := SubViewport.new()
	sv.size = size
	root.add_child(sv)
	var holder := Control.new()
	holder.theme = _ui.make_theme()
	holder.size = Vector2(size)
	sv.add_child(holder)
	var m: Control = MENU.new()
	holder.add_child(m)
	_ui.full(m)
	for i in wait:
		await process_frame
	return m


func _close(m: Control) -> void:
	m.get_viewport().queue_free()
	await process_frame


func _part(m: Control, n: String) -> Control:
	return m.find_child(n, true, false) as Control


func _rect(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


func test_layout() -> Array:
	var e: Array = []
	for size in SIZES:
		for full: bool in [false, true]:
			for lang: String in ["vi", "en"]:
				_fresh()
				_loc.lang = lang
				if full:
					_full()
				var tag := "%d %s%s: " % [size.x, lang, " full" if full else ""]
				var m := await _open(size)
				for n in PARTS:
					if _part(m, n) == null:
						e.append(tag + "no node " + n)
				var clear: Array[Rect2] = TS.keep_clear(Vector2(size))
				var fit: Dictionary = TS.fit(Vector2(size))
				var horizon: float = 445.0 * float(fit["k"]) + (fit["off"] as Vector2).y
				var strip := _part(m, "HomeStrip")
				var outside := 0
				for b: Button in m.find_children("*", "Button", true, false):
					if not b.is_visible_in_tree():
						continue
					if strip.is_ancestor_of(b):
						continue
					outside += 1
					for r in clear:
						if _rect(b).intersects(r):
							e.append(tag + "'%s' covers the picture %s" % [b.text, r])
				if outside > 16:
					e.append(tag + "%d buttons outside the tray" % outside)
				# the low tray may reach the boat, never the face (down to 80 picture pixels under the hat top), the sun or the fleet, and it stays out of the mute corner
				var tray := _rect(_part(m, "Today"))
				if tray.position.y < clear[0].position.y + 80.0 * float(fit["k"]) or tray.position.y < horizon:
					e.append(tag + "the tray is too high: %s" % tray)
				if tray.position.x < 92.0 or tray.end.y > size.y:
					e.append(tag + "the tray is out of place: %s" % tray)
				if _rect(_part(m, "Logo")).end.x > _rect(_part(m, "Utilities")).position.x:
					e.append(tag + "the name runs into the tools")
				if m.get_viewport().gui_get_focus_owner() != _part(m, "Play"):
					e.append(tag + "Play has no focus")
				if m.find_children("*", "", true, false).size() > 110:
					e.append(tag + "%d nodes" % m.find_children("*", "", true, false).size())
				await _close(m)
	return e


func test_no_shade_one_red() -> Array:
	var e: Array = []
	var m := await _open(SIZES[0])
	for c: ColorRect in m.find_children("*", "ColorRect", true, false):
		if c.size.x >= SIZES[0].x and c.size.y >= SIZES[0].y:
			e.append("a shade lies over the picture")
	if m.get_child(0).name != "Scene":
		e.append("the picture is not at the back")
	var play := _part(m, "Play") as Button
	if play.text != _loc.t("btn_play"):
		e.append("fresh save: '%s'" % play.text)
	if _part(m, "NextLesson") != null:
		e.append("fresh save names a next lesson")
	await _close(m)
	return e


func test_language() -> Array:
	var e: Array = []
	for lang: String in ["vi", "en"]:
		_loc.lang = lang
		var m := await _open(SIZES[0])
		for i in 2:
			var b := _part(m, "Utilities").get_child(i) as Button
			if b.disabled:
				e.append(b.text + " looks locked")
			if b.has_meta("sel_prev") != (b.text.to_lower() == lang):
				e.append("%s: wrong mark on %s" % [lang, b.text])
			if b.text.to_lower() == lang:
				b.pressed.emit()  # the current language: nothing happens
		if _loc.lang != lang:
			e.append("language moved")
		await _close(m)
	return e


func test_progress_line() -> Array:
	var e: Array = []
	_save.d["runs"] = 1
	var m := await _open(SIZES[0])
	var play := _part(m, "Play") as Button
	var next := _part(m, "NextLesson") as Label
	if play.text != _loc.t("btn_continue"):
		e.append("'%s'" % play.text)
	if next == null or not next.text.contains(_loc.pick(_data.next_episode()["title"])):
		e.append("the next lesson is not named")
	elif not _rect(play).encloses(_rect(next)):
		e.append("the line leaves the block")
	await _close(m)
	return e


func test_opening() -> Array:
	var e: Array = []
	MENU.set("_printed", false)
	var m := await _open(SIZES[0], 1)
	var logo := _part(m, "Logo") as Label
	if logo.get_theme_color("font_color").a > 0.0 or logo.get_theme_color("font_outline_color").a > 0.0:
		e.append("the name does not start with the red plate alone")
	if (_part(m, "Play") as Button).disabled:
		e.append("Play waits for the opening")
	await create_timer(1.1).timeout
	if logo.get_theme_color("font_color") != _ui.PAPER or logo.get_theme_color("font_outline_color") != _ui.INK:
		e.append("the name is not finished")
	for n: String in ["Seal", "Subtitle", "Play", "Nav", "Utilities", "RankChip", "Today"]:
		if _part(m, n).modulate.a < 1.0 or _part(m, n).has_meta("fx_tw"):
			e.append(n + " is not at rest")
	await _close(m)
	m = await _open(SIZES[0], 1)
	logo = _part(m, "Logo") as Label
	if logo.get_theme_color("font_color").a < 1.0 or _part(m, "Play").modulate.a < 1.0 or _part(m, "Seal").has_meta("fx_tw"):
		e.append("the second visit plays the opening again")
	await _close(m)
	return e


func test_new_rank() -> Array:
	var e: Array = []
	var m := await _open(SIZES[0], 1)
	await _close(m)
	for i in 3:
		_save.d["done"][str(_data.episodes[i]["id"])] = true
	m = await _open(SIZES[0], 1)
	if not _part(m, "Seal").has_meta("fx_tw"):
		e.append("a new title is not stamped")
	await _close(m)
	m = await _open(SIZES[0], 1)
	if _part(m, "Seal").has_meta("fx_tw"):
		e.append("the same title is stamped twice")
	await _close(m)
	_save.path = "user://_menu_tests_other.json"  # another pupil with a higher title
	_full()
	m = await _open(SIZES[0], 1)
	if _part(m, "Seal").has_meta("fx_tw"):
		e.append("another pupil's title is taken for a new one")
	await _close(m)
	_save.path = "user://_menu_tests_save.json"
	return e


func test_reduced() -> Array:
	var e: Array = []
	for key: String in ["reduce_motion", "low_fx"]:
		_fresh()
		_save.d[key] = true
		MENU.set("_printed", false)
		var m := await _open(SIZES[0], 1)
		var logo := _part(m, "Logo") as Label
		if logo.get_theme_color("font_color").a < 1.0:
			e.append(key + ": the name is printed in passes")
		if logo.has_theme_color_override("font_shadow_color") == (key == "low_fx"):
			e.append(key + ": wrong red plate")
		for n: String in ["Seal", "Play", "Nav", "Today"]:
			if _part(m, n).has_meta("fx_tw") or _part(m, n).modulate.a < 1.0:
				e.append("%s: %s moves" % [key, n])
		if not m.find_children("*", "Timer", true, false).is_empty():
			e.append(key + ": a timer runs")
		await _close(m)
	return e


func test_plain() -> Array:
	var e: Array = []
	for key: String in ["high_contrast", "dyslexia"]:
		_fresh()
		_save.d[key] = true
		var m := await _open(SIZES[0])
		var logo := _part(m, "Logo") as Label
		if logo.get_theme_color("font_color") != _ui.INK or not logo.get_parent() is PanelContainer:
			e.append(key + ": the name is not plain ink on a card")
		if logo.has_theme_color_override("font_shadow_color"):
			e.append(key + ": red plate")
		for b: Button in _part(m, "Nav").get_children():
			if _rect(b).end.y > 420.0:
				e.append("%s: '%s' covers the rower" % [key, b.text])
		await _close(m)
	return e


func test_focus_links() -> Array:
	var e: Array = []
	var m := await _open(SIZES[0])
	var play := _part(m, "Play")
	var nav := _part(m, "Nav").get_children()
	var card := _part(m, "HomeStrip").get_child(0).get_child(0)
	if play.find_valid_focus_neighbor(SIDE_BOTTOM) != nav[0]:
		e.append("Play down")
	if play.find_valid_focus_neighbor(SIDE_RIGHT) != _part(m, "Utilities").get_child(0):
		e.append("Play right")
	for b: Control in nav:
		if b.find_valid_focus_neighbor(SIDE_BOTTOM) != card:
			e.append("%s down" % b.name)
	if (card as Control).find_valid_focus_neighbor(SIDE_TOP) != nav[0]:
		e.append("card up")
	await _close(m)
	return e


func test_safe_area() -> Array:
	var e: Array = []
	_save.d["safe_test"] = [60, 0, 60, 20]
	_save.d["text_scale"] = 115
	_full()
	for size in SIZES:
		var m := await _open(size)
		for n: String in ["Logo", "Play", "Nav", "Utilities", "RankChip", "Today"]:
			var r := _rect(_part(m, n))
			if r.position.x < 119.0 or r.end.x > size.x - 119.0 or r.end.y > size.y - 20.0:
				e.append("%d: %s %s" % [size.x, n, r])
		await _close(m)
	return e
