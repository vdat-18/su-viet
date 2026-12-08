extends SceneTree
## Headless tests for src/core/spotdiff_gen.gd and the spot-the-difference screen (nothing is saved).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/spotdiff_tests.gd --quit-after 3000

var G: GDScript = null
var UIS: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	G = load("res://src/core/spotdiff_gen.gd")
	UIS = load("res://src/ui/spotdiff.gd")
	var tests: Array[Callable] = [t_deterministic, t_spots, t_only_inside, t_flat, t_all_art, t_screen, t_ui_keys]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _noise() -> Image:
	var img := Image.create_empty(592, 395, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in range(0, 395, 8):
		for x in range(0, 592, 8):
			img.fill_rect(Rect2i(x, y, 8, 8), Color(rng.randf(), rng.randf(), rng.randf()))
	return img


func t_deterministic() -> Array:
	var src := _noise()
	var before := src.get_data()
	var a: Dictionary = G.make(src, 42)
	var b: Dictionary = G.make(src, 42)
	var c: Dictionary = G.make(src, 43)
	var e: Array = []
	if a["spots"] != b["spots"] or a["image"].get_data() != b["image"].get_data():
		e.append("same seed differs")
	if a["spots"] == c["spots"]:
		e.append("other seed gave the same spots")
	if src.get_data() != before:
		e.append("source was changed")
	return e


func _check_spots(img: Image, made: Dictionary) -> Array:
	var e: Array = []
	var s: Array = made["spots"]
	if s.size() != 5:
		return ["%d spots" % s.size()]
	for i in s.size():
		var c := Vector2i(s[i]["x"], s[i]["y"])
		var r: int = s[i]["r"]
		if not Rect2i(Vector2i.ZERO, img.get_size()).encloses(Rect2i(c - Vector2i(r, r), Vector2i(2 * r, 2 * r))):
			e.append("spot %d off the picture" % i)
		for j in i:
			if Vector2(c).distance_to(Vector2(s[j]["x"], s[j]["y"])) < r + s[j]["r"]:
				e.append("spots %d and %d overlap" % [i, j])
		var sum := 0.0
		var n := 0
		var core := int(r * 0.8)
		for dy in range(-core, core + 1):
			for dx in range(-core, core + 1):
				if dx * dx + dy * dy > core * core:
					continue
				var p := c + Vector2i(dx, dy)
				sum += absf(img.get_pixelv(p).get_luminance() - made["image"].get_pixelv(p).get_luminance())
				n += 1
		if sum / n < 0.045:
			e.append("spot %d (%s) too faint: %.3f" % [i, s[i]["kind"], sum / n])
	return e


func t_spots() -> Array:
	var src := _noise()
	var e: Array = []
	for k in 20:
		e.append_array(_check_spots(src, G.make(src, k)))
	return e


func t_only_inside() -> Array:
	var src := _noise()
	var made: Dictionary = G.make(src, 5)
	for y in src.get_height():
		for x in src.get_width():
			if src.get_pixel(x, y) == made["image"].get_pixel(x, y):
				continue
			if not made["spots"].any(func(s): return Vector2(x, y).distance_to(Vector2(s["x"], s["y"])) <= s["r"]):
				return ["changed pixel outside every circle at %d,%d" % [x, y]]
	return []


func t_flat() -> Array:
	var src := Image.create_empty(592, 395, false, Image.FORMAT_RGB8)
	src.fill(Color("808080"))
	var made: Dictionary = G.make(src, 1)
	src.convert(Image.FORMAT_RGBA8)
	return _check_spots(src, made)


func t_all_art() -> Array:
	var e: Array = []
	var data: Node = root.get_node("Data")
	var n := 0
	for ep: Dictionary in data.episodes:
		var keys: Array = UIS.art_keys(ep)
		if keys.is_empty():
			continue
		var img: Image = UIS.load_picture(keys[0])
		if img == null:
			e.append("cannot read " + str(keys[0]))
			continue
		n += 1
		for m in _check_spots(img, G.make(img, n)):
			e.append("%s: %s" % [keys[0], m])
	if n == 0:
		e.append("no episode art")
	return e


func t_screen() -> Array:
	var e: Array = []
	var s: Control = UIS.new()
	s.args = {"episode": "ep01_hongbang", "seed": 3}
	root.add_child(s)
	if s._spots.size() != 5 or s._count.text != "0/5":
		e.append("start state " + s._count.text)
	if s.tap(Vector2(-500, -500)) or s._found.size() != 0:
		e.append("a miss counted")
	s.give_hint()
	if s._pics[1].hint.is_empty():
		e.append("no hint ring")
	for i in s._spots.size():
		if not s.tap(s._centre(i)):
			e.append("spot %d not marked" % i)
		if s.tap(s._centre(i)):
			e.append("spot %d marked twice" % i)
	if s._count.text != "5/5" or s._caption.get_child_count() != 2 or not s._hint_btn.disabled:
		e.append("finish state " + s._count.text)
	s.new_game()
	var pic: Control = s._pics[1]
	var send := func(action: String):
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.keycode = {"ui_left": KEY_LEFT, "ui_right": KEY_RIGHT, "ui_accept": KEY_ENTER}[action]
		pic._gui_input(ev)
	send.call("ui_accept")
	var mid: Vector2 = pic.cursor
	send.call("ui_right")
	if mid.x < 0 or pic.cursor.x <= mid.x or s._pics[0].cursor != pic.cursor:
		e.append("keyboard aim does not move")
	pic.aim(s._centre(0))
	send.call("ui_accept")
	if s._found.size() != 1:
		e.append("keyboard accept does not mark")
	s.new_game()
	if s._count.text != "0/5" or s._caption.get_child_count() != 0:
		e.append("new game not reset")
	s.free()
	return e


func t_ui_keys() -> Array:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/spotdiff.json"))
	if not (d is Dictionary):
		return ["bad JSON"]
	var e: Array = []
	for k: String in d:
		if not k.begins_with("sd_") or str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			e.append("bad key " + k)
	return e
