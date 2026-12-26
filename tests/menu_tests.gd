extends SceneTree
## Headless tests for the title screen (src/ui/menu.gd): parts, clear picture, focus, language, opening, reduced looks.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/menu_tests.gd --quit-after 4000

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1558, 720)]
const PARTS: Array[String] = ["Scene", "Logo", "Seal", "ModeTag", "Play", "Nav", "MoreTools", "Utilities", "RankChip", "TodayTab", "HomeStrip"]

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
	var tests: Array[Callable] = [test_layout, test_no_shade_one_red, test_language, test_progress_line, test_opening, test_new_rank, test_reduced, test_plain, test_focus_links, test_safe_area, test_mode_tag, test_mode_sheet, test_mode_notice, test_mode_locked, test_more, test_few_words]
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
	MENU.set("_more", false)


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
				MENU.set("_more", true)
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
	MENU.set("_more", true)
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
	for n: String in ["Seal", "ModeTag", "Play", "Nav", "Utilities", "RankChip", "Today"]:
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
				e.append("%s: '%s' covers the rower, %s" % [key, b.text, _rect(b)])
		await _close(m)
	return e


func test_focus_links() -> Array:
	var e: Array = []
	MENU.set("_more", true)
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
	MENU.set("_more", true)
	for size in SIZES:
		var m := await _open(size)
		for n: String in ["Logo", "Play", "Nav", "Utilities", "RankChip", "Today"]:
			var r := _rect(_part(m, n))
			if r.position.x < 119.0 or r.end.x > size.x - 119.0 or r.end.y > size.y - 20.0:
				e.append("%d: %s %s" % [size.x, n, r])
		await _close(m)
	return e


## The title, the day's cards and the window tools come and go with one button; the choice lasts while the game runs.
func test_more() -> Array:
	var e: Array = []
	var m := await _open(SIZES[0])
	var more := _part(m, "MoreTools") as Button
	for on: bool in [false, true, false, true]:
		for n: String in ["RankChip", "Today"]:
			if _part(m, n).is_visible_in_tree() != on:
				e.append("%s, open %s" % [n, on])
		if more.has_meta("sel_prev") != on:
			e.append("the button does not show that it is open")
		if _part(m, "Nav").get_child(0).focus_neighbor_bottom.is_empty() == on:
			e.append("open %s: arrow down from the entries" % on)
		if on:
			break
		more.pressed.emit()
		await process_frame
	more.pressed.emit()
	more.pressed.emit()
	await _close(m)
	m = await _open(SIZES[0])
	if not _part(m, "RankChip").is_visible_in_tree():
		e.append("forgotten on the next visit")
	await _close(m)
	return e


## At most 25 words at first sight, one of them the button that matters.
func test_few_words() -> Array:
	var e: Array = []
	for lang: String in ["vi", "en"]:
		for full: bool in [false, true]:
			_fresh()
			_loc.lang = lang
			_save.d["learn_seen"] = true
			if full:
				_full()
			var m := await _open(SIZES[0])
			var n := 0
			for c: Control in m.find_children("*", "Control", true, false):
				if c.is_visible_in_tree() and (c is Label or c is Button):
					n += str(c.get("text")).replace("\n", " ").split(" ", false).size()
			print("      menu %s %s: %d words" % [lang, "with progress" if full else "new", n])
			if n > 25:
				e.append("%s full=%s: %d words" % [lang, full, n])
			await _close(m)
	return e


# ---- the two ways to play (docs/ui/17-hai-che-do.md) ----

func _choices(m: Control) -> Array:
	var row := _part(m, "Choices")
	return row.get_children() if row != null else []


func test_mode_tag() -> Array:
	var e: Array = []
	for lang: String in ["vi", "en"]:
		for on: bool in [true, false]:
			for pct: int in [100, 130]:
				_fresh()
				_full()
				_loc.lang = lang
				_save.d["learn"] = on
				_save.d["learn_seen"] = true
				_save.d["text_scale"] = pct
				var m := await _open(SIZES[0])
				var tag := _part(m, "ModeTag") as Button
				if not tag.text.contains(_loc.t("learn_study" if on else "learn_play")):
					e.append("tag says '%s'" % tag.text)
				if tag.size.y < 56.0 or _rect(tag).intersects(_rect(_part(m, "Play"))) or _rect(tag).intersects(_rect(_part(m, "Utilities"))):
					e.append("%s %d: tag at %s" % [lang, pct, _rect(tag)])
				if _part(m, "Play").find_valid_focus_neighbor(SIDE_TOP) != tag or tag.find_valid_focus_neighbor(SIDE_BOTTOM) != _part(m, "Play"):
					e.append("the keyboard does not reach the tag")
				await _close(m)
	return e


func test_mode_sheet() -> Array:
	var e: Array = []
	_save.d["learn_seen"] = true
	for pct: int in [100, 130]:
		_save.d["text_scale"] = pct
		_save.d["learn"] = true
		var m := await _open(SIZES[0])
		var tag := _part(m, "ModeTag") as Button
		tag.pressed.emit()
		await process_frame
		await process_frame
		var c := _choices(m)
		if c.size() != 2:
			return ["%d cards" % c.size()]
		if not is_equal_approx(c[0].size.x, c[1].size.x) or not is_equal_approx(c[0].size.y, c[1].size.y):
			e.append("the two cards are not equal: %s %s" % [c[0].size, c[1].size])
		for b: Button in c:
			if not Rect2(Vector2.ZERO, Vector2(SIZES[0])).encloses(_rect(b)):
				e.append("card off screen")
			if (b.get_node("Sub") as Label).get_line_count() > 2:
				e.append("cut text")
		if m.get_viewport().gui_get_focus_owner() != c[1]:
			e.append("the current mode has no focus")
		if c[0].find_valid_focus_neighbor(SIDE_RIGHT) != c[1] or c[1].find_valid_focus_neighbor(SIDE_BOTTOM) != c[1]:
			e.append("arrows leave the sheet")
		var esc := InputEventAction.new()
		esc.action = "ui_cancel"
		esc.pressed = true
		_part(m, "ModeSheet")._input(esc)
		await process_frame
		if _part(m, "ModeSheet") != null or m.get_viewport().gui_get_focus_owner() != tag or _save.d["learn"] != true:
			e.append("Esc does not just close the sheet")
		tag.pressed.emit()
		(_choices(m)[0] as Button).pressed.emit()
		await process_frame
		if _save.d["learn"] != false or _part(m, "ModeSheet") != null:
			e.append("just play was not chosen")
		await _close(m)
	return e


## Told once, after the opening; it keeps the mode unless the player says otherwise.
func test_mode_notice() -> Array:
	var e: Array = []
	for pick: String in ["Keep", "Try"]:
		_fresh()
		_save.d["runs"] = 3
		var m := await _open(SIZES[0])
		if _part(m, "ModeSheet") != null:
			e.append("the notice does not wait for the opening")
		await create_timer(1.1).timeout
		var b := _part(m, pick) as Button
		if b == null:
			return ["no notice"]
		b.pressed.emit()
		if _part(m, "ModeSheet") == null or _save.d.get("learn_seen", false):
			e.append("a press meant for the screen below answered the notice")
		await create_timer(0.4).timeout
		b.pressed.emit()
		await process_frame
		if _save.d.get("learn", true) != (pick == "Keep") or _save.d.get("learn_seen") != true or _part(m, "ModeSheet") != null:
			e.append(pick + ": wrong mode kept")
		await _close(m)
		m = await _open(SIZES[0])
		await create_timer(1.1).timeout
		if _part(m, "ModeSheet") != null:
			e.append("told twice")
		await _close(m)
	return e


func test_mode_locked() -> Array:
	var e: Array = []
	_save.d["runs"] = 3
	_save.d["learn"] = false
	_save.d["class_code"] = "ABC"
	var m := await _open(SIZES[0])
	var tag := _part(m, "ModeTag") as Button
	if not tag.text.contains(_loc.t("learn_study")):
		e.append("a class plays '%s'" % tag.text)
	tag.pressed.emit()
	var c := _choices(m)
	if c.size() != 1:
		e.append("the mode can be changed in a class")
	(c[0] as Button).pressed.emit()
	if _save.d["learn"] != false or _save.d.get("learn_seen", false):
		e.append("the choice from before the class is lost")
	await _close(m)
	return e
