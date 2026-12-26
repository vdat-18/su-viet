extends SceneTree
## Award print of the results screen (docs/ui/11-ket-qua.md T1): what a win and a loss show, the printing sequence.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/result_print_tests.gd --quit-after 6000

const SHEET := 600.0  # height the results screen gives the sheet

var _fail := 0
var _save: Node
var _loc: Node
var _ui: GDScript
var _print: GDScript


class Listener extends Node:
	var got := 0

	func _unhandled_input(e: InputEvent) -> void:
		if e is InputEventKey and e.is_pressed():
			got += 1


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	_loc = root.get_node("Loc")
	_ui = load("res://src/ui/ui.gd")
	_print = load("res://src/ui/result_print.gd")
	DirAccess.make_dir_recursive_absolute("user://_rp_tests/")
	_save.path = "user://_rp_tests/save.json"
	_save.d = _save._defaults()
	for k in ["res_seal", "res_stars_of", "res_t_kills", "res_t_stuck", "res_t_quiz", "res_t_combo"]:
		var e: Dictionary = _loc._ui.get(k, {})
		_check(str(e.get("vi", "")) != "" and str(e.get("en", "")) != "", "no VI/EN for " + k)
	await _content()
	await _sequence()
	await _fits()
	_cover()
	print("result_print_tests: %d failed" % _fail)
	quit(1 if _fail else 0)


func _content() -> void:
	for n in 4:
		var p: Control = _open({"win": true, "stars": n})
		for part in ["Plate", "Seal", "Caption", "Stars", "Ledger"]:
			_check(_find(p, part) != null, "win %d has no %s" % [n, part])
		_check(_find(p, "Stars").get_child_count() == 3 + n, "star blocks for %d" % n)
		_check(_find(p, "Stars").accessibility_name == _loc.t("res_stars_of") % n, "caption for %d" % n)
		_check(p.find_children("*", "", true, false).size() <= 50, "too many nodes")
		for c: Control in _find(p, "Plate").find_children("*", "Control", true, false) + _find(p, "Stars").get_children():
			_check(c.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s takes the mouse" % c.name)
		p.free()
	var lost: Control = _open({"win": false, "stars": 2})
	for part in ["Seal", "Stars"]:
		_check(_find(lost, part) == null, "loss shows " + part)
	_check(_find(lost, "Ledger") != null, "loss has no ledger")
	_check(lost.is_done(), "loss runs a sequence")
	lost.free()
	var bare: Control = _open({"win": false, "rows": []})
	_check(_find(bare, "Ledger") == null, "ledger without rows")
	var anon: Control = _open({"who_name": ""})
	_check(_find(anon, "Caption") == null and _find(anon, "Plate") != null, "a caption without a name")
	anon.free()
	bare.free()
	var none: Control = _print.make({})
	root.add_child(none)
	await process_frame
	none.free()


func _sequence() -> void:
	var p: Control = _open({"win": true, "stars": 2})
	_check(not p.is_done(), "2 star win is done at once")
	_check(p._seal.modulate.a == 0.0 and p._keys[0].modulate.a == 0.0, "stars or seal shown before they are printed")
	await create_timer(1.3).timeout
	_check(p.is_done(), "2 star win still running after 1.3 s")
	_final(p, "played")
	_check(not p.is_processing_input(), "still listens")
	p.free()

	p = _open({"win": true, "stars": 3})
	await create_timer(1.15).timeout
	_check(p._burst != null and not p.is_done(), "no burst on 3 stars")
	await create_timer(1.6).timeout
	_check(p.is_done(), "burst never ends")
	_final(p, "burst")
	p.free()

	p = _open({"win": true, "stars": 3})
	var ear := Listener.new()
	root.add_child(ear)
	await process_frame
	var move := InputEventMouseMotion.new()
	root.push_input(move)
	_check(not p.is_done(), "mouse move skips")
	var k := InputEventKey.new()
	k.keycode = KEY_A
	k.pressed = true
	root.push_input(k)
	await process_frame
	_check(p.is_done(), "key does not finish it")
	_check(ear.got == 1, "key was swallowed")
	_final(p, "skipped")
	ear.free()
	p.free()

	for key in ["reduce_motion", "low_fx"]:
		_save.d[key] = true
		p = _open({"win": true, "stars": 3})
		_check(p.is_done(), key + ": not done at once")
		_final(p, key)
		await process_frame
		p.free()
		_save.d.erase(key)


func _final(p: Control, what: String) -> void:
	var shown: Array = _find(p, "Ledger").find_children("*", "Label", true, false).map(func(l): return l.text)
	for number in ["12", "4", "3/4", "+20", "1:35"]:
		_check(shown.has(number), "%s: %s is not the final number in %s" % [what, number, shown])
	for c: Control in p._fills + p._keys + [p._seal]:
		_check(is_equal_approx(c.modulate.a, 1.0), what + ": not opaque")
		_check(c.offset_transform_scale.is_equal_approx(Vector2.ONE) and is_zero_approx(c.offset_transform_rotation), what + ": not at rest")
	_check(p.offset_transform_position.is_zero_approx(), what + ": sheet not back")


## The fullest sheet stays inside its height, the seal text inside the seal.
func _fits() -> void:
	_save.d["reduce_motion"] = true
	for lang in ["vi", "en"]:
		for bi in [false, true]:
			for scale in [100, 115, 130]:
				for wide in [false, true]:
					_loc.lang = lang
					_loc.bilingual = bi
					_save.d["text_scale"] = scale
					var tag := "%s bi=%s %d wide=%s" % [lang, bi, scale, wide]
					var p: Control = _open({"win": true, "stars": 3, "wide": wide, "extras": [
						["%s: %s ✓" % [_loc.t("res_side_done"), "Cứu dân làng" if lang == "vi" else "Save the villagers"], _ui.GREEN, 22],
						["★ " + _loc.t("skg_mark_new"), _ui.RED, 22],
						[_loc.t("helper_used"), _ui.INDIGO, 18]]})
					for i in 4:
						await process_frame
					p.reset_size()  # wrapped labels asked for one-letter lines before the first layout
					p.size = Vector2(p.custom_minimum_size.x, SHEET)
					await process_frame
					_check(p.size.x <= (401.0 if wide else 381.0), "%s: width %s" % [tag, p.size.x])
					_check(p.size.y <= SHEET + 1.0, "%s: height %s" % [tag, p.size.y])
					if scale == 100 and not wide:
						_check(p._pct == 100, tag + ": normal text was shrunk")
					var row: Control = _find(p, "Stars")
					var star: Control = p._fills[1]
					_check(absf(star.position.x + star.size.x * 0.5 - row.size.x * 0.5) < 1.0 and star.size == Vector2(64, 64), tag + ": middle star off centre")
					var seal: Control = _find(p, "Seal")
					_check(_find(seal, "SealStar") != null and seal.accessibility_name == _loc.t("res_seal"), "the seal is empty")
					_check(Rect2(Vector2.ZERO, _find(p, "Plate").size).encloses(seal.get_rect()), "%s: seal %s off the plate" % [tag, seal.get_rect()])
					if lang == "vi" and not bi:
						print("%s: text %d%%, tight %s, height %d" % [tag, p._pct, p._tight, p.get_combined_minimum_size().y])
					p.free()
	_save.d["text_scale"] = 130
	var plain: Control = _open({"win": true, "stars": 3, "rows": [[_loc.t("res_t_kills"), "12", "blade"], [_loc.t("res_t_quiz"), "3/4", "book"], [_loc.t("hud_merit"), "+20", "coin"], [_loc.t("res_time"), "1:35", "clock"]]})
	_check(plain._pct == 130, "an ordinary win shrinks the big text")
	plain.free()
	_save.d["text_scale"] = 100
	_save.d.erase("reduce_motion")


func _cover() -> void:
	for to in [Vector2(344, 110), Vector2(344, 200), Vector2(344, 480)]:
		var r: Rect2 = _print._cover(Vector2(640, 640), to)
		_check(Rect2(0, 0, 640, 640).grow(0.1).encloses(r) and is_equal_approx(r.size.aspect(), to.aspect()), "crop %s" % r)


func _open(over: Dictionary) -> Control:
	var d := {"win": true, "stars": 3, "who": "be_lua", "who_name": "Bé Lúa", "wide": false, "extras": [], "rows": [
		[_loc.t("res_t_kills"), "12", "blade"], [_loc.t("res_t_stuck"), "4", "stake"], [_loc.t("res_t_quiz"), "3/4", "book"],
		[_loc.t("hud_merit"), "+20", "coin"], [_loc.t("res_time"), "1:35", "clock"]]}
	d.merge(over, true)
	var p: Control = _print.make(d)
	p.theme = _ui.make_theme()
	root.add_child(p)
	p.size = Vector2(p.custom_minimum_size.x, SHEET)
	return p


func _find(p: Node, n: String) -> Node:
	return p.find_child(n, true, false)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
		printerr("FAIL: " + what)
