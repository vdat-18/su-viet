extends SceneTree
## Headless tests for the battle HUD atlas (src/game/hud_skin.gd): sprites, bar fills, plates and button faces.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/hud_skin_sprites_tests.gd --quit-after 3000
## Add  -- --dump=C:/some/folder/atlas.png  to write the atlas to a PNG and look at it.
## The real save is never touched (a scratch save path is used).

var _pass := 0
var _fail := 0
var _save: Node
var HS: GDScript
var U: GDScript


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  " + what)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_hud_skin_sprites_tests_save.json"
	_save.d = _save._defaults()
	HS = load("res://src/game/hud_skin.gd")   # loaded late: it needs the Sfx autoload through UI
	U = load("res://src/ui/ui.gd")
	_old_pieces()
	_sprites()
	_bars_and_plates()
	await _buttons()
	_check(HS.map_ready(), "the minimap pieces still fit after everything else")
	_check(HS._y + HS._row <= HS.AH, "the atlas shelf stays inside the texture")
	print("atlas used down to y %d of %d" % [HS._y + HS._row, HS.AH])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dump="):
			HS._img.save_png(a.trim_prefix("--dump="))
	_save.d = saved
	_save.path = saved_path
	print("%d passed, %d failed" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)


## The pieces a battle bakes, old look and new, so that room for them is part of the test.
func _old_pieces() -> void:
	for k: Array in [["heart", 30.0], ["heart", 26.0], ["coin", 26.0], ["stake", 26.0], ["stake", 40.0], ["shield", 26.0]]:
		HS.icon(k[0], k[1]).free()
	var track := Color(0, 0, 0, 0.55)
	for c: Color in [track, Color("d8402a"), Color("3b6fb5"), Color("6b4a2a"), U.RED, U.GOLD, Color("d55e00")]:
		HS.box(c, U.INK, 8, 2, 0)
	HS.box(track, U.INK, 4, 1, 0)
	HS.box(Color("e8b020"), U.INK, 4, 1, 0)
	HS.box(Color(U.PAPER, 0.94), U.RED, 14, 4, 16)
	HS.button(Button.new()).free()
	var b = HS.box(Color(0, 0, 0, 0.5), Color.WHITE, 12, 2, 12)
	_check(b.region.size == Vector2(56, 56) and b.ts == 2.0, "a radius-12 box is still 56 px at 2x")


func _sprites() -> void:
	var area := 0
	var seen: Array[Rect2i] = []
	for key: String in ["loz", "coin_done", "coin_now", "coin_todo", "drum", "crest", "disc", "ring4", "ring2", "loz_open", "loz_done", "drum_l"]:
		var r: Rect2i = HS.sprite(key)
		_check(r.size.x > 0 and r.size.y > 0, key + ": has a region")
		_check(HS.sprite(key) == r, key + ": the region is cached")
		_check(Rect2i(0, 0, HS.AW, HS.AH).encloses(r), key + ": inside the atlas")
		_check(not HS._img.get_region(r).is_invisible(), key + ": something was painted")
		for o in seen:
			_check(not o.intersects(r), key + ": overlaps another sprite")
		seen.append(r)
		area += r.size.x * r.size.y
	_check(HS.SPRITES.size() == seen.size(), "every sprite is covered here")
	_check(area <= HS.AW * HS.AH / 4, "sprites use at most a quarter of the atlas, got %d px" % area)
	_check(not HS._dirty, "sprites are uploaded when first used")
	_check(HS.sprite("nope").size.x == 0, "an unknown key gives an empty region")
	var img: Image = HS._img
	var at := func(key: String, u: Vector2) -> Color:
		var r: Rect2i = HS.sprite(key)
		return img.get_pixelv(r.position + Vector2i(Vector2(r.size) * u))
	var mid := Vector2(0.5, 0.5)
	_check((at.call("disc", mid) as Color).is_equal_approx(Color.WHITE), "the disc is white, for tinting")
	_check((at.call("ring4", mid) as Color).a == 0.0, "a ring is hollow")
	_check((at.call("coin_done", mid) as Color).a < 0.1, "the old coin has a hole")
	_check((at.call("coin_now", mid) as Color).a > 0.9, "the current pip has a centre dot")
	_check((at.call("coin_todo", mid) as Color).a == 0.0, "the pip to come is hollow")
	_check((at.call("loz", mid) as Color).a > 0.9 and (at.call("loz_open", mid) as Color).a == 0.0, "filled and hollow lozenge")


func _bars_and_plates() -> void:
	var f = HS.bar_fill(U.RED, U.RED_LIGHT)
	var img: Image = HS._img
	var p := Vector2i(f.region.position)
	_check(f.region.size == Vector2(40, 40), "bar fill baked at 2x")
	_check(img.get_pixelv(p + Vector2i(20, 7)).is_equal_approx(U.RED_LIGHT), "bar fill has its stripe")
	_check(img.get_pixelv(p + Vector2i(20, 20)).is_equal_approx(U.RED), "bar fill is flat below the stripe")
	_check(HS.bar_fill(U.RED, U.RED_LIGHT).region == f.region, "bar fill is cached")
	_check(HS.bar_fill(U.RED).region != f.region and HS.bar_fill(U.GOLD).get("ts") == 2.0, "no stripe given: a lighter line of its own colour")
	_check(HS.bar_track().get("ts") == 2.0 and HS.map_frame().get("ts") == 2.0 and HS.board(0).get("ts") == 2.0, "well, map frame and board come from the atlas")
	_contrast()
	var alpha := func(kind: String) -> float:
		var pl: PanelContainer = HS.plate(Control.new(), kind)
		var sb = pl.get_theme_stylebox("panel")
		var a: float = HS._img.get_pixelv(Vector2i(sb.region.get_center())).a
		pl.free()
		return a
	_check(absf(alpha.call("") - 0.88) < 0.02 and absf(alpha.call("rim") - 0.88) < 0.02, "rim plate fill 0.88")
	_check(absf(alpha.call("bare") - 0.78) < 0.02, "bare plate fill 0.78")
	_save.d["high_contrast"] = true
	_check(alpha.call("bare") > 0.99 and alpha.call("rim") > 0.99, "plates are opaque in high contrast")
	_check(absf(alpha.call("") - 0.88) < 0.02, "the default plate is unchanged")
	_save.d["high_contrast"] = false


## The brown board must not read worse than the black one (HUD_BG at 0.82) did, whatever lies behind it.
func _contrast() -> void:
	for under: Color in [Color("c9d66a"), Color("fbf3dd"), Color("2f86a0"), Color("20283c")]:
		var was := under.lerp(U.HUD_BG, 0.82).srgb_to_linear().get_luminance()
		var now := under.lerp(HS.LACQUER, HS.LACQUER_A).srgb_to_linear().get_luminance()
		for ink: Color in [U.PAPER, U.GOLD, U.GOLD_LIGHT, U.JADE_LIGHT, U.RED_LIGHT]:
			var l := ink.srgb_to_linear().get_luminance() + 0.05
			print("%s on %s: was %.1f, now %.1f" % [ink.to_html(false), under.to_html(false), l / (was + 0.05), l / (now + 0.05)])
			_check(l / (now + 0.05) >= 4.5, "%s on the board over %s: %.1f" % [ink.to_html(false), under.to_html(false), l / (now + 0.05)])


func _buttons() -> void:
	for kind: String in ["", "block", "primary"]:
		var b: Button = HS.button(Button.new(), kind)
		b.text = "x"
		b.toggle_mode = true
		root.add_child(b)
		await _frames(2)
		_check(b.z_index == 1 and b.get_child_count() == 1, kind + ": one face child, button on z 1")
		var size0 := b.get_combined_minimum_size()
		var face: Control = b.get_child(0)
		_check(face.get_meta("state", "") == "normal", kind + ": starts normal")
		b.button_pressed = true
		await _frames(2)
		_check(face.get_meta("state", "") == "pressed", kind + ": toggled on shows the pressed face")
		_check(b.get_combined_minimum_size() == size0, kind + ": pressing does not change the size")
		b.free()
	var img: Image = HS._img
	for e: Array in [["block", "normal", U.PAPER_DARK], ["block", "pressed", U.INDIGO], ["primary", "normal", U.RED], ["primary", "pressed", U.RED_DEEP]]:
		var d: Dictionary = {}
		for k: String in HS._btn:
			if k.begins_with(e[0] + "|"):
				d = HS._btn[k]
		_check(img.get_pixelv(Vector2i(d[e[1]].region.get_center())).is_equal_approx(e[2]), "%s %s face colour" % [e[0], e[1]])
	# drawing through every helper raises no error and reports success
	var c := Control.new()
	var ok: Array[bool] = []
	c.draw.connect(func():
		ok.append(HS.draw_sprite(c, "crest", Rect2(0, 0, 14, 16), Color.WHITE, true))
		ok.append(HS.draw_sprite(c, "drum", Rect2(0, 0, 120, 120), U.GOLD))
		ok.append(HS.draw_round(c, "ring4", Vector2(90, 90), 60.0, U.INK))
		ok.append(not HS.draw_sprite(c, "nope", Rect2(0, 0, 9, 9))))
	root.add_child(c)
	await _frames(2)
	_check(ok.size() >= 4 and not ok.has(false), "sprites draw")
	c.free()
