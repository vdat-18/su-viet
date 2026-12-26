extends SceneTree
## Headless tests for the album (src/ui/album.gd): new-stamp seals, uncut blocks, card sheet, sizes.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/album_tests.gd --quit-after 6000

const SIZES := [Vector2i(1280, 720), Vector2i(1558, 720)]
var _pass := 0
var _fail := 0
var _save: Node
var _ui: GDScript
var _view: SubViewport


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL  ", what)


func _open(args: Dictionary = {}, size := Vector2i(1280, 720), frames := 8) -> Control:
	_view = SubViewport.new()
	_view.size = size
	root.add_child(_view)
	var holder := Control.new()
	holder.theme = _ui.make_theme()
	holder.size = Vector2(size)
	_view.add_child(holder)
	var n: Control = load("res://src/ui/album.gd").new()
	n.args = args
	_ui.full(n)
	holder.add_child(n)
	for i in frames:
		await process_frame
	return n


func _shut() -> void:
	_view.free()
	await process_frame


func _reset(cards: Array, seen: Variant = null) -> void:
	_save.d = _save._defaults()
	_save.d["codex"] = cards.duplicate()
	if seen != null:
		_save.d["album_seen"] = seen


func _named(n: Node, what: String) -> Array:
	return n.find_children(what + "*", "", true, false)


func _stamps(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("card"))


func _rect(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


func _key(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	_view.push_input(e)


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var loc: Node = root.get_node("Loc")
	var data: Node = root.get_node("Data")
	_ui = load("res://src/ui/ui.gd")
	var old: Dictionary = (_save.d as Dictionary).duplicate(true)
	var old_path: String = _save.path
	var old_lang: String = loc.lang
	var old_two: bool = loc.bilingual
	_save.path = "user://_album_tests_save.json"
	loc.lang = "vi"
	loc.bilingual = false
	var eps: Array = data.episodes
	var ids: Array = eps[0]["codex"].map(func(c): return str(c["id"]))
	var all: Array = data.codex.keys()

	# new stamps are sealed once
	for still: bool in [false, true]:
		var tag := " (reduced motion)" if still else ""
		_reset(ids.slice(0, 3), 1)
		_save.d["reduce_motion"] = still
		var a := await _open({}, SIZES[0], 0)
		_check(_named(a, "NewSeal").all(func(s): return s.visible) == still, "seals wait for the page unless motion is reduced" + tag)
		_check(_named(a, "NewSeal").size() == 2, "two seals for two new cards" + tag)
		for i in 8:
			await process_frame
		_check(_named(a, "NewSeal").all(func(s): return [ids[1], ids[2]].has(s.get_parent().get_meta("card"))), "seals sit on the new cards" + tag)
		_check(_named(a, "NewSeal").all(func(s): return s.position.x + s.size.x * 0.5 > s.get_parent().size.x * 0.6 and s.position.x + s.size.x <= s.get_parent().size.x + 8.0), "seals are on the top right corner" + tag)
		_check(_named(a, "NewChip").size() == 1, "chip counts the new cards" + tag)
		_check(int(_save.d["album_seen"]) == 3, "album_seen is stored" + tag)
		await create_timer(0.9).timeout
		_check(_named(a, "NewSeal").all(func(s): return s.visible and s.modulate.a == 1.0), "seals rest in place" + tag)
		_check(_stamps(a).all(func(b): return b.offset_transform_scale.is_equal_approx(Vector2.ONE)), "stamps rest at full size" + tag)
		await _shut()
		a = await _open()
		_check(_named(a, "NewSeal").is_empty() and _named(a, "NewChip").is_empty(), "a second visit shows no seal" + tag)
		await _shut()

	# odd counters
	for bad: Variant in [99, -4, "x", 3.0]:
		_reset(ids.slice(0, 3), bad)
		var a := await _open({}, SIZES[0], 2)
		_check(int(_save.d["album_seen"]) == 3, "album_seen %s is repaired" % str(bad))
		await _shut()
	_reset(all)
	var vet := await _open({}, SIZES[0], 2)
	_check(vet._new.is_empty(), "an old full save is not all new")
	await _shut()

	# opens on the era of the newest card; an era argument wins; a far shelf is scrolled to
	var last_ep: Dictionary = eps[-1]
	_reset([ids[0], str(last_ep["codex"][-1]["id"])], 1)
	var far := await _open()
	_check(far._era == far._eras.size() - 1, "opens on the era of the newest card")
	var sealed: Array = _named(far, "NewSeal")
	_check(sealed.size() == 1 and _rect(far._scroll).grow(1.0).encloses(_rect(sealed[0].get_parent())), "the new stamp is in view")
	await _shut()
	_reset([ids[0], str(last_ep["codex"][-1]["id"])], 1)
	far = await _open({"era": 0})
	_check(far._era == 0 and _named(far, "NewSeal").is_empty(), "era argument wins")
	far._set_era(999)
	await process_frame
	_check(far._era == far._eras.size() - 1 and _named(far, "NewSeal").size() == 1, "the seal waits on its own page")
	_check(far._next.disabled and not far._prev.disabled, "no later era after the last")
	await _shut()

	# four new at once: three seals
	_reset(ids.slice(0, 4), 0)
	var many := await _open()
	_check(_named(many, "NewSeal").size() == mini(3, ids.size()), "at most three seals")
	await _shut()

	# the card sheet: focus, Esc, scrim, history text word for word
	_reset(ids.slice(0, 2), 2)
	var n := await _open()
	var found: Button = _stamps(n).filter(func(b): return b.get_meta("card") == ids[0])[0]
	var blank: Button = _stamps(n).filter(func(b): return b.get_meta("card") == ids[2])[0]
	_check(n.find_children("*", "Label", true, false).all(func(l): return l.text != "?" and l.text != "???"), "no question marks")
	_check(found.get_theme_stylebox("normal") != blank.get_theme_stylebox("normal"), "found and not found differ in shape")
	for b: Button in [found, blank]:
		_check(b.find_children("*", "Label", true, false).any(func(l): return l.text == loc.t("kind_" + str(data.codex[b.get_meta("card")].get("kind", "true")))), "truth label is written on the stamp")
		b.grab_focus()
		b.pressed.emit()
		await process_frame
		_check(is_instance_valid(n._overlay), "a tap opens the sheet")
		var f := _view.gui_get_focus_owner()
		_check(f != null and n._overlay.is_ancestor_of(f), "focus goes into the sheet")
		for act: String in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next"]:
			_key(act)
		_check(_view.gui_get_focus_owner() == f, "focus stays in the sheet")
		_key("ui_cancel")
		await process_frame
		_check(n._overlay == null and _view.gui_get_focus_owner() == b, "Esc closes the sheet and focus returns to the stamp")
	found.pressed.emit()
	await process_frame
	var words: Array = n._overlay.find_children("*", "RichTextLabel", true, false).map(func(r): return r.text)
	_check(words.has(loc.both(eps[0]["codex"][0]["body"])), "body text is untouched")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = false
	n._overlay.gui_input.emit(click)
	_check(n._overlay == null, "a tap beside the sheet closes it")
	# pages turn with the keyboard
	_key("ui_page_down")
	_check(n._era == 1, "page down turns the page")
	_key("ui_page_up")
	_check(n._era == 0, "page up turns back")
	await _shut()

	# sizes: every button big enough, inside the page; nothing on a stamp is cut
	for full: bool in [false, true]:
		for cfg: Array in [["vi", 100], ["en", 130], ["vi", 130]]:
			for size: Vector2i in SIZES:
				for tab: String in ["stamps", "badges"]:
					_reset(all if full else ids.slice(0, 2), 0)
					_save.d["text_scale"] = cfg[1]
					loc.lang = cfg[0]
					var s := await _open({"tab": tab, "era": 0}, size)
					_sizes(s, size, "%s %s %d%% %d%s" % [tab, cfg[0], cfg[1], size.x, " full" if full else ""])
					await _shut()

	_save.d = old
	_save.path = old_path
	loc.lang = old_lang
	loc.bilingual = old_two
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _sizes(s: Control, size: Vector2i, tag: String) -> void:
	var small := 0
	var out := 0
	for b: Button in s.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree():
			continue
		var r := _rect(b)
		small += int(r.size.x < 55.5 or r.size.y < 55.5)
		out += int(r.position.x < -1.0 or r.end.x > size.x + 1.0)
	_check(small == 0, "%s: %d small buttons" % [tag, small])
	_check(out == 0, "%s: %d buttons cut sideways" % [tag, out])
	var stamps := _stamps(s)
	if stamps.is_empty():
		_check(s._grid.columns == (4 if size.x >= 1500 else 3), tag + ": badge columns")
		return
	var top: float = stamps[0].global_position.y
	var row := (stamps[0].get_parent() as Control).get_children().filter(func(b): return is_equal_approx(b.global_position.y, top)).size()
	var held := (stamps[0].get_parent() as Control).get_child_count()
	if s.find_children("*", "MarginContainer", false, false)[0].scale.x == 1.0:
		_check(row == mini(held, 7 if size.x >= 1500 else 6), "%s: %d stamps in a row" % [tag, row])
	var cut := 0
	for b: Button in stamps:
		for l: Label in b.find_children("*", "Label", true, false):
			if l.max_lines_visible < 0:  # truth label: all of it, inside the stamp
				cut += int(l.get_visible_line_count() < l.get_line_count() or not Rect2(Vector2.ZERO, b.size).grow(0.5).encloses(Rect2(l.get_parent().position + l.position, l.size)))
	_check(cut == 0, "%s: %d truth labels cut" % [tag, cut])
