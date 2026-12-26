extends SceneTree
## Headless tests for the collection screens' kit (src/ui/collect_kit.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/collect_kit_tests.gd --quit-after 3000

const KINDS := ["true", "legend", "fiction"]
const WEAPONS := ["cung", "giao", "cheo"]
const FLAGS := ["low_fx", "high_contrast", "dyslexia", "text_scale"]
var _pass := 0
var _fail := 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  ", what)


## No node may swallow a tap or a drag, or take focus.
func _quiet(n: Node, what: String) -> void:
	if n is Control:
		_check(n.mouse_filter != Control.MOUSE_FILTER_STOP, "%s: %s lets taps through" % [what, n.get_class()])
		_check(n.focus_mode == Control.FOCUS_NONE, "%s: %s takes no focus" % [what, n.get_class()])
	for c in n.get_children(true):
		_quiet(c, what)


func _flow(kit: GDScript, count: int) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.size = Vector2(320, 10)
	for i in count:
		var c := Control.new()
		c.custom_minimum_size = Vector2(100, 40 if i != 1 else 60)
		f.add_child(c)
	kit.plank(f)
	return f


func _initialize() -> void:
	await process_frame
	var kit: GDScript = load("res://src/ui/collect_kit.gd")
	var ui: GDScript = load("res://src/ui/ui.gd")
	var palette: GDScript = load("res://src/core/palette.gd")
	var loc: Node = root.get_node("Loc")
	var save: Node = root.get_node("Save")
	var old_lang: String = loc.lang
	var old := {}
	for k: String in FLAGS:
		old[k] = save.d.get(k)
		save.d.erase(k)

	# strings
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/collect_kit.json"))
	for k: String in ["ck_locked_n", "ck_new_n", "ck_new", "ck_more_cmd", "ck_master", "ck_replay", "ck_era_pos"]:
		_check(table.has(k), k + " exists")
	for k: String in table:
		var e: Dictionary = table[k]
		_check(k.begins_with("ck_"), k + ": prefix")
		_check(str(e.get("vi", "")) != "" and str(e.get("en", "")) != "", k + ": vi and en")
		_check(str(e.vi).count("%d") == str(e.en).count("%d"), k + ": same numbers")
	loc.lang = "en"
	_check(kit.counted("ck_locked_n", 1) == "1 more card waiting", "singular")
	_check(kit.counted("ck_locked_n", 9) == "9 more cards waiting", "plural")
	for k: String in ["ck_new_n", "ck_more_cmd"]:
		_check(kit.counted(k, 1).begins_with("1 "), k + ": singular exists")
	loc.lang = "vi"

	# baked textures
	var prints := {}
	for kind: String in KINDS:
		for on: bool in [true, false]:
			var t: Texture2D = kit.kind_tex(kind, 18, on)
			_check(t != null and t == kit.kind_tex(kind, 18, on), "kind_tex %s: cached" % kind)
			_check(t.get_size() == Vector2(18, 18), "kind_tex %s: size in units" % kind)
			prints[hash(t.get_image().get_data())] = true
		var s: StyleBox = kit.stamp_box(kind)
		_check(s is StyleBoxTexture and s == kit.stamp_box(kind), "stamp_box %s: baked and shared" % kind)
		_check(s.get_minimum_size() == Vector2(20, 20), "stamp_box %s: margins" % kind)
		var im: Image = (s as StyleBoxTexture).texture.get_image()
		_check(im.get_pixel(48, 48).is_equal_approx(kit.kind_wash(kind)) or im.get_pixel(48, 48).to_html() == kit.kind_wash(kind).to_html(), "stamp_box %s: wash" % kind)
		for bite: Vector2i in [Vector2i(48, 4), Vector2i(48, 91), Vector2i(4, 48), Vector2i(91, 48)]:
			_check(im.get_pixelv(bite).a < 0.1, "stamp_box %s: bitten at %s" % [kind, bite])
	_check(prints.size() == 6, "six different marks")
	_check(kit.kind_tex("nope") == null, "unknown kind has no mark")
	_check(kit.blank_box() == kit.blank_box(), "blank_box shared")
	prints.clear()
	for id: String in WEAPONS:
		var t: Texture2D = kit.weapon_tex(id)
		_check(t != null and t == kit.weapon_tex(id) and t.get_size() == Vector2(40, 40), "weapon_tex %s" % id)
		prints[hash(t.get_image().get_data())] = true
	_check(prints.size() == 3 and kit.weapon_tex("nope") == null, "three different weapons")

	# contrast
	for kind: String in KINDS:
		for bg: Color in [ui.PAPER, ui.PAPER_LIGHT]:
			_check(palette.contrast_ratio(kit.kind_ink(kind), bg) >= 4.5, "kind_ink %s on %s" % [kind, bg.to_html()])
		_check(palette.contrast_ratio(ui.INK, kit.kind_wash(kind)) >= 4.5, "ink on wash " + kind)
	var well: Color = ui.PAPER_LIGHT.lerp(ui.INK, 0.07)
	_check(palette.contrast_ratio(ui.INK_SOFT, well) >= 4.5, "soft ink on a well")

	# nodes, in both languages and text sizes
	for lang: String in ["vi", "en"]:
		loc.lang = lang
		for scale: int in [100, 130]:
			save.d["text_scale"] = scale
			var at := "%s %d%%" % [lang, scale]
			var host := VBoxContainer.new()
			host.size = Vector2(600, 0)
			host.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(host)
			for kind: String in KINDS:
				var slip: Control = kit.kind_slip(kind)
				host.add_child(slip)
				var word: Label = slip.get_meta("label")
				_check(word.text == loc.t("kind_" + kind) and not word.text.begins_with("kind_"), "%s: word of %s" % [at, kind])
				_check(slip.get_child_count() == 2, "%s: shape and word of %s" % [at, kind])
				_check(slip.get_combined_minimum_size().x <= 164.0, "%s: slip %s fits a stamp" % [at, kind])
				var lone: Control = kit.kind_slip(kind, false)
				host.add_child(lone)
				_check(lone.get_meta("label").get_theme_color("font_color") == ui.INK_SOFT, "off slip is dull")
				var washed: Control = kit.kind_slip(kind, true, true)
				host.add_child(washed)
				_check(washed.get_meta("label").get_theme_color("font_color") == ui.INK, "slip on a wash is ink")
			var small: Control = kit.shelf_head("938 - Bạch Đằng", 2, 10)
			var large: Control = kit.shelf_head("938 - Bạch Đằng", 2, 15)
			host.add_child(small)
			host.add_child(large)
			_check(small.get_child(1).has_meta("done"), at + ": coins on a short shelf")
			_check(large.get_child(1) is Label and large.get_child(1).text == "2/15", at + ": numbers on a long shelf")
			_check(small.get_combined_minimum_size().y >= 54.0, at + ": shelf height")
			var row: Control = kit.locked_row(9)
			host.add_child(row)
			_check(row.get_combined_minimum_size().y >= 44.0, at + ": locked row height")
			var plain_card: PanelContainer = ui.card(ui.label("x"))
			var card: PanelContainer = ui.card(ui.label("x"))
			for i in 2:
				kit.spine(card, "legend")  # twice does the same as once
			host.add_child(card)
			_check(card.get_theme_stylebox("panel").content_margin_left == plain_card.get_theme_stylebox("panel").content_margin_left + 10.0, at + ": room for the spine, shared card untouched")
			_check(card.draw.get_connections().size() == 1, at + ": one spine")
			plain_card.free()
			var rod: Control = kit.roller()
			host.add_child(rod)
			_check(rod.visible and rod.get_combined_minimum_size().y == 16.0, at + ": roller height")
			await process_frame
			await process_frame
			_check(host.size.x <= 600.0, at + ": nothing forces the width")
			_quiet(host, at)
			host.free()
	save.d.erase("text_scale")

	# thumbnails: loaded on demand, once; none in low effects
	var head: Control = kit.shelf_head("x", 1, 2, "bg_river", false)
	root.add_child(head)
	var frame: Control = head.get_meta("thumb")
	_check(frame.custom_minimum_size == Vector2(72, 54) and not frame.has_meta("tex"), "empty frame first")
	var fx: Node = root.get_node("Fx")
	var art := ""
	for f in DirAccess.get_files_at("res://assets/art"):
		if f.get_extension() in ["webp", "png", "jpg"]:
			art = f.get_basename()
			if fx.tex(art) != null:
				break
	frame.set_meta("art", art)
	kit.load_thumb(head)
	kit.load_thumb(head)
	_check(frame.has_meta("tex"), "picture loaded (%s)" % art)
	await process_frame
	await process_frame
	head.free()
	save.d["low_fx"] = true
	head = kit.shelf_head("x", 1, 2, art)
	_check(not head.has_meta("thumb"), "no picture in low effects")
	kit.load_thumb(head)
	head.free()
	save.d.erase("low_fx")

	# planks
	var flow := _flow(kit, 5)
	root.add_child(flow)
	await process_frame
	await process_frame
	var rows: PackedFloat32Array = kit.plank_rows(flow)
	_check(rows.size() == 2 and rows[0] == 60.0 and rows[1] == 116.0, "one board per row: %s" % rows)
	_check(flow.draw.get_connections().size() == 1, "planks painted")
	kit.plank(flow)
	_check(flow.draw.get_connections().size() == 1, "planks only once")
	flow.free()
	for flag: String in ["low_fx", "high_contrast", "dyslexia"]:
		save.d[flag] = true
		flow = _flow(kit, 2)
		_check(flow.draw.get_connections().is_empty() and flow.get_theme_constant("v_separation") == 16, "no planks with " + flag)
		flow.free()
		if flag != "low_fx":
			var rod: Control = kit.roller()
			_check(not rod.visible and rod.custom_minimum_size.y == 0.0, "no roller with " + flag)
			rod.free()
		save.d.erase(flag)

	# weapon on a button follows the label colour, also when selected
	var b: Button = kit.weapon_icon(ui.button("x", func(): pass), "giao")
	root.add_child(b)
	await process_frame
	await process_frame
	_check(b.icon != null and b.get_theme_color("icon_normal_color") == b.get_theme_color("font_color"), "weapon icon in label colour")
	ui.selected(b)
	await process_frame
	_check(b.get_theme_color("icon_normal_color") == b.get_theme_color("font_color"), "weapon icon follows selection")
	b.free()

	for k: String in FLAGS:
		if old[k] == null:
			save.d.erase(k)
		else:
			save.d[k] = old[k]
	loc.lang = old_lang
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
