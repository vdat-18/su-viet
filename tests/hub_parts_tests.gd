extends SceneTree
## Headless tests for the hub parts (src/ui/hub_parts.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hub_parts_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used). HUB_ART_OUT=<folder> also writes the cut pictures.

const VI_LONG := "Hai nửa bản đồ và xưởng sử liệu ngày xưa"
var HP: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node
var _box: VBoxContainer
var _ended := false  # set by the last line of every test


func _initialize() -> void:
	await process_frame
	HP = load("res://src/ui/hub_parts.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_hub_parts_tests_save.json"
	_save.d = _save._defaults()
	for t: Callable in [t_art_files, t_art_tex, t_crop, t_blocks, t_shelf_state, t_press, t_featured, t_bake, t_low_fx]:
		var before := _fail
		_ended = false
		await t.call()
		ok(_ended, "%s stopped by a script error" % t.get_method())
		if _fail == before:
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func ok(c: bool, m: String) -> void:
	if not c:
		_fail += 1
		print("FAIL  ", m)


func _host(w: float) -> VBoxContainer:
	if _box != null:
		_box.free()
	_box = VBoxContainer.new()
	_box.theme = load("res://src/ui/ui.gd").make_theme()
	root.add_child(_box)
	_box.size = Vector2(w, 100)
	return _box


func _frames(n := 3) -> void:
	for i in n:
		await process_frame


func t_art_files() -> void:
	var all: Array = HP.ART.values() + HP.TONE_ART.values()
	ok(HP.ART.size() == 8 and HP.TONE_ART.size() == 3 and HP.ICONS.size() == 12, "table sizes")
	for a: Array in all:
		var f := FileAccess.open("res://assets/art/%s.webp" % a[0], FileAccess.READ)
		ok(f != null and f.get_length() > 40 * 1024, "%s is missing or a placeholder" % a[0])
	_ended = true


func t_art_tex() -> void:
	var out := OS.get_environment("HUB_ART_OUT")
	for a: Array in HP.ART.values() + HP.TONE_ART.values():
		var t: Texture2D = HP.art_tex(a[0], 150, 100, a[1])
		if t == null:
			ok(false, "%s: no texture" % a[0])
			continue
		ok(t.get_size() == Vector2(150, 100), "%s size %s" % [a[0], t.get_size()])
		var img := t.get_image()
		var e := img.get_size() - Vector2i.ONE
		for p: Vector2i in [Vector2i.ZERO, Vector2i(e.x, 0), Vector2i(0, e.y), e]:
			ok(img.get_pixelv(p).a < 0.05, "%s corner %s" % [a[0], p])
		ok(img.get_pixelv(e / 2).a == 1.0, "%s centre" % a[0])
		ok(HP.art_tex(a[0], 150, 100, a[1]) == t, "%s not cached" % a[0])
		if out != "":
			img.save_png("%s/%s.png" % [out, a[0]])
	ok(HP.art_tex("no_such_art", 150, 100) == null, "missing name")
	ok(HP.art_tex("", 150, 100) == null and HP.art_tex("title", 0, 0) == null, "bad arguments")
	_ended = true


func t_crop() -> void:
	for focus: Vector2 in [HP.PORTRAIT, HP.WHOLE, Vector2.ZERO, Vector2.ONE, Vector2(0.5, 0.5)]:
		for s: Vector2i in [Vector2i(512, 512), Vector2i(512, 341), Vector2i(300, 900)]:
			var r: Rect2i = HP.crop(s, 1.5, focus)
			ok(Rect2i(Vector2i.ZERO, s).encloses(r), "crop %s of %s leaves the picture" % [r, s])
			ok(absf(float(r.size.x) / r.size.y - 1.5) < 0.03, "crop %s shape" % r)
	_ended = true


func t_blocks() -> void:
	var ui: GDScript = load("res://src/ui/ui.gd")
	for pct: int in [100, 115, 130]:
		_save.d["text_scale"] = pct
		var host := _host(389)
		var got: Array = [
			HP.tile("Sử Ký", "Đọc thẻ lịch sử đã mở khóa trong hành trình", "codex", "jade", func(): pass, true),
			HP.tile(VI_LONG, "x", "game_picker", "red", func(): pass),
			HP.entry(VI_LONG, "indigo", func(): pass, true),
			HP.entry("Ô chữ", "", func(): pass),
			HP.shelf_card("puzzle", "Giải đố & Ghép hình", "Ghép bản đồ, Ô chữ…", "red", func(): pass, 3, 15),
			HP.shelf_card("quiz", "Đố vui", "", "red", func(): pass, 0, 15, true),
			HP.chip("book", "Học", "jade", func(): pass, true), HP.chip("", "Tất cả", "", func(): pass),
		]
		for b: Button in got:
			host.add_child(b)
		host.add_child(HP.column_head("Học", "jade"))
		await _frames()
		for b: Button in got:
			ok(b.text != "" and b.custom_minimum_size.y >= 56.0, "%s: text or height" % b.text)
			ok(b.size.x <= 390.0, "%s is %d wide at %d" % [b.text, b.size.x, pct])
			var over: Control = b.get_node_or_null("over")
			if over == null:
				continue
			# title area and what is reserved below it must hold the title
			var sb := b.get_theme_stylebox("normal")
			var lines := b.size.y - sb.content_margin_top - sb.content_margin_bottom
			ok(lines >= ui.FONT_STRONG.get_height(b.get_theme_font_size("font_size")) - 1.0, "%s: title clipped at %d" % [b.text, pct])
			for c: Control in over.get_children():
				ok(c.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s: child takes input" % b.text)
				ok(Rect2(Vector2.ZERO, over.size).grow(0.6).encloses(Rect2(c.position, c.size)), "%s: %s sticks out %s of %s at %d" % [b.text, c, Rect2(c.position, c.size), over.size, pct])
				if c is Label:
					ok(c.position.y >= b.size.y - sb.content_margin_bottom - 0.6, "%s: caption under the title at %d" % [b.text, pct])
		var long_: Button = got[2]
		ok(long_.size.y >= 60.0, "entry height")
	_save.d["text_scale"] = 100
	var host2 := _host(389)
	var t: Button = HP.tile("Sử Ký", "x", "codex", "jade", func(): pass)
	var s: Button = HP.shelf_card("quiz", "Đố vui", "x", "red", func(): pass, 0, 15)
	host2.add_child(t)
	host2.add_child(s)
	await _frames()
	ok(t.size.y <= 96.0 and s.size.y <= 128.0, "sizes at 100: tile %s shelf %s" % [t.size, s.size])
	ok(ui.hint_for(t) == "x", "tile hint")
	ok(t.get_theme_color("icon_normal_color") == ui.INK, "the tile icon is drawn in ink")
	_ended = true


func t_shelf_state() -> void:
	var host := _host(592)
	var n := [0]
	var b: Button = HP.shelf_card("action", "Hành động", "a, b, c…", "red", func(): n[0] += 1, 3, 15)
	host.add_child(b)
	await _frames()
	b.pressed.emit()
	ok(n[0] == 1, "callback")
	var shut := b.get_theme_stylebox("normal")
	HP.set_open(b, true)
	await _frames(20)
	var chev: Control = b.get_meta("chevron")
	await create_timer(0.15).timeout
	ok(b.get_theme_stylebox("normal") != shut and is_equal_approx(chev.rotation, PI * 0.5), "open look")
	_save.d["reduce_motion"] = true
	HP.set_open(b, false)
	ok(b.get_theme_stylebox("normal") == shut and chev.rotation == 0.0, "shut at once with reduced motion")
	HP.set_progress(b, 15, 15, true)
	_save.d["reduce_motion"] = false
	var bar: ProgressBar = b.get_meta("bar")
	ok(bar.value == 15.0 and bar.max_value == 15.0 and bool(bar.get_meta("full")), "full bar")
	ok((b.get_meta("count") as Label).text.contains("15"), "count text")
	HP.set_progress(b, 0, 0)
	ok((b.get_meta("bar") as ProgressBar).value == 0.0, "empty shelf")
	_ended = true


func t_press() -> void:
	var host := _host(389)
	var b: Button = HP.tile("Sử Ký", "x", "codex", "jade", func(): pass)
	host.add_child(b)
	await _frames()
	var l: Label = null
	for c in b.get_node("over").get_children():
		if c is Label:
			l = c
	var before := l.get_theme_color("font_color")
	b.toggle_mode = true
	b.set_pressed_no_signal(true)
	await _frames()
	ok(l.get_theme_color("font_color") == Color("fbf3dd"), "caption on the pressed face")
	b.set_pressed_no_signal(false)
	await _frames()
	ok(l.get_theme_color("font_color") == before, "caption colour comes back")
	_ended = true


func t_featured() -> void:
	for pct: int in [100, 130]:
		_save.d["text_scale"] = pct
		var host := _host(792)
		var c: PanelContainer = HP.featured_card({"label_key": "btn_codex", "route": "jigsaw", "minutes": 15, "type": "game"}, "puzzle", "red", func(): pass)
		host.add_child(c)
		await _frames()
		ok(c.size.x <= 792.5, "featured is %s at %d" % [c.size, pct])
		ok(c.get_meta("cta") is Button and HP.art_of(c).art == "s2_meet" and HP.art_of(c).focus == HP.WHOLE, "featured parts")
		ok(HP.art_of(c).has_node("seal"), "seal while new")
	_save.d["text_scale"] = 100
	var big: PanelContainer = HP.featured_card({"route": "jigsaw"}, "puzzle", "red", func(): pass, true, false, true)
	ok(HP.art_of(big).custom_minimum_size.x > 400.0, "panorama when nothing stands beside the card")
	big.free()
	var p: PanelContainer = HP.featured_card({}, "", "jade", func(): pass, false, true)
	ok(HP.art_of(p).art == "p_ong_su" and not HP.art_of(p).has_node("seal"), "empty item is safe")
	p.free()
	_ended = true


func t_bake() -> void:
	var host := _host(592)
	var a: Control = HP.art_frame(Vector2(150, 100), HP.ART["quiz"], "red")
	var gone: Control = HP.art_frame(Vector2(150, 100), HP.ART["folk"], "red")
	var none: Control = HP.art_frame(Vector2(150, 100), ["no_such_art", HP.WHOLE], "red")
	for f: Control in [a, gone, none]:
		host.add_child(f)
	var list := [a, gone, none]
	HP.bake_all(self, list)
	gone.free()
	await _frames(6)
	ok(a.tex != null and none.tex == null, "one picture per frame, freed and missing ones skipped")
	var again: Control = HP.art_frame(Vector2(150, 100), HP.ART["quiz"], "red")
	host.add_child(again)
	HP.bake_all(self, [again])
	ok(again.tex == a.tex, "a picture cut before is there at once")
	_ended = true


func t_low_fx() -> void:
	_save.d["low_fx"] = true
	var t: Texture2D = HP.art_tex("title", 150, 100)
	ok(t.get_size() == Vector2(150, 100) and t.get_image().get_size() == Vector2i(75, 50), "half-size cut")
	_save.d["low_fx"] = false
	_box.free()
	_box = null
	_ended = true
