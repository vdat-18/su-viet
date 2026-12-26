extends SceneTree
## The merit shop: one sheet, one red action, price as a coin, owned state in jade with a mark, and buying still works.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/shop_look_tests.gd --quit-after 6000
## The real save is never touched (a scratch save path is used).

var _fail := 0
var _done := 0
var _save: Node
var _loc: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_shop_look_tests_save.json"
	root.size = Vector2i(1280, 720)
	for t: Callable in [test_one_action, test_buy_levels, test_buy_weapon, test_poor, test_heroes, test_fits]:
		var before := _fail
		_save.d = _save._defaults()
		_loc.lang = "vi"
		_loc.bilingual = false
		await t.call()
		print("%s  %s" % ["PASS" if _fail == before else "FAIL", t.get_method()])
	_loc.lang = "vi"
	_loc.bilingual = false
	_save.d = saved
	_save.path = saved_path
	_check(_done == 6, "only %d of 6 sections finished" % _done)
	print("---- shop look: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  ", what)


func _open() -> Control:
	var s: Control = load("res://src/ui/shop.gd").new()
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(s)
	for i in 4:
		await process_frame
	return s


func _close(s: Node) -> void:
	s.queue_free()
	await process_frame
	await process_frame


func _part(s: Control, part: String) -> Node:
	return s._detail.get_node_or_null(part)


func test_one_action() -> void:
	_save.d["merit"] = 200
	var s := await _open()
	var buys := s.find_children("Buy", "Button", true, false)
	_check(buys.size() == 1, "exactly one buy button (%d)" % buys.size())
	_check(not (buys[0] as Button).disabled, "it can be pressed")
	_check(_part(s, "Price") != null, "the price is shown with its coin")
	_check(s._merit_lbl.text.contains("200"), "the purse shows the merit")
	var backs := s.find_children("*", "Button", true, false).filter(func(b): return load("res://src/ui/ui_parts.gd").is_back(b))
	_check(backs.size() == 1, "one back button")
	_check(s._rows.size() == root.get_node("Data").perms.size() + s.HeroAlly.all().size(), "a row for every good and hero")
	for id: String in s._rows:
		var over: Control = s._rows[id].get_node("over")
		_check(over.get_global_rect().encloses((over.get_child(0) as Control).get_global_rect()), "the picture of %s is inside its row" % id)
	s._rows["w_giao"].pressed.emit()
	await process_frame
	_check(s._sel == "w_giao" and _save.get_v("merit") == 200, "choosing a row spends nothing")
	_check(s._rows["w_cheo"].find_valid_focus_neighbor(SIDE_RIGHT) == s._buy_btn, "right arrow reaches the buy button")
	_check(s._buy_btn.find_valid_focus_neighbor(SIDE_LEFT) == s._rows["w_giao"], "left arrow goes back to the chosen row")
	_check((s._rows["w_giao"].get_node("over/Arrow") as Control).visible, "the chosen row is marked")
	_check(not (s._rows["hp"].get_node("over/Arrow") as Control).visible, "the old one is not")
	_done += 1
	await _close(s)


func test_buy_levels() -> void:
	_save.d["merit"] = 1000
	var s := await _open()
	var spent := 0
	for i in 5:
		s._rows["hp"].pressed.emit()
		var b: Button = s._buy_btn
		b.grab_focus()
		b.pressed.emit()
		spent += 20 * (i + 1)
		await process_frame
		_check(_save.perm_level("hp") == i + 1, "level %d" % (i + 1))
		_check(int(_save.get_v("merit")) == 1000 - spent, "merit after level %d" % (i + 1))
		_check(root.gui_get_focus_owner() == (s._buy_btn if i < 4 else s._rows["hp"]), "the keyboard keeps its place after level %d" % (i + 1))
	_check(s._buy_btn == null and _part(s, "State") != null, "full: a state plate, no button")
	_check(s._rows["hp"].get_meta("hub")["tone"] == "jade", "full: the row is jade")
	_done += 1
	await _close(s)


func test_buy_weapon() -> void:
	_save.d["merit"] = 40
	var s := await _open()
	s._rows["w_giao"].pressed.emit()
	s._buy_btn.pressed.emit()
	await process_frame
	_check((_save.get_v("unlocks") as Array).has("giao"), "the spear is unlocked")
	_check(int(_save.get_v("merit")) == 0, "it cost 40")
	var words := (s._rows["w_giao"] as Node).find_children("*", "Label", true, false).map(func(l): return l.text)
	_check(words.has(_loc.t("owned")), "the row says owned (%s)" % [words])
	_done += 1
	await _close(s)


func test_poor() -> void:
	_save.d["merit"] = 5
	var s := await _open()
	_check(s._buy_btn.disabled, "too little merit: the button rests")
	var words := " ".join(s._detail.find_children("*", "Label", true, false).map(func(l): return l.text))
	_check(words.contains("15"), "it says how much is missing (%s)" % words)
	s._buy(s._items["hp"], 20)
	_check(int(_save.get_v("merit")) == 5 and _save.perm_level("hp") == 0, "nothing is bought")
	_done += 1
	await _close(s)


func test_heroes() -> void:
	_save.mark_done("ep11_bachdang938", 3)
	var s := await _open()
	for h: Dictionary in s.HeroAlly.all():
		var art: Array = s._hero_art(h)
		_check(root.get_node("Fx").tex_thumb(art[0], 64) != null, "picture for %s" % h["id"])
		s._rows[h["id"]].pressed.emit()
		await process_frame
		_check(s._buy_btn == null, "heroes are not sold")
		var words: Array = s._detail.find_children("*", "Label", true, false).map(func(l): return l.text)
		_check(words.has(_loc.t("ally_shop_note")), "the made-up-skill note stays with %s" % h["id"])
		_check(words.has(_loc.t("ally_ready")) == (h["id"] == "ngo_quyen"), "state of %s" % h["id"])
	_done += 1
	await _close(s)


func test_fits() -> void:
	_save.d["merit"] = 30
	for lang in ["vi", "en"]:
		for both in [false, true]:
			for size in [100, 115, 130]:
				_loc.lang = lang
				_loc.bilingual = both
				_save.d["text_scale"] = size
				var s := await _open()
				for id: String in ["hp", "stakes", "reroll", "trung_trac", "ho_nguyen_trung", "nguyen_hue"]:
					s._rows[id].pressed.emit()
					for i in 3:
						await process_frame
					var tag := "%s both=%s %d %s" % [lang, both, size, id]
					var end: Rect2 = (s._detail.get_parent() as Control).get_global_rect()
					_check(end.end.y <= 712.0 and end.end.x <= 1272.0, "%s: the card is on screen (%s)" % [tag, end])
					_check(s._detail.scale.x > 0.0 and end.size.y > 300.0, "%s: readable" % tag)
				for id: String in s._rows:
					var b: Button = s._rows[id]
					_check(b.size.y >= 56.0, "%s row target" % id)
					var status: Control = b.get_node("over/Status")
					var f: Font = b.get_theme_font("font")
					var fsz := b.get_theme_font_size("font_size")
					var sb := b.get_theme_stylebox("normal")
					var room := b.size.x - sb.get_minimum_size().x
					var tall := f.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, room, fsz).y
					_check(tall <= status.position.y - 4.0, "%s %d: name of %s clear of its status (%s, %s)" % [lang, size, id, tall, status.position.y])
				await _close(s)
	_done += 1
