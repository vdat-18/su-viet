extends SceneTree
## Headless tests for the upgrade card face (src/ui/card_face.gd, docs/ui/10-the-nang-cap-va-cau-do.md task 1).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/card_face_tests.gd --quit-after 3000
## Non-zero exit code on failure. The real save is never touched (a scratch save path is used).

const PATH := "res://src/ui/card_face.gd"

var F: GDScript = null
var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	F = load(PATH)
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_card_face_tests_save.json"
	_save.d = _save._defaults()
	var tests: Array[Callable] = [test_data_emblems, test_rules, test_odd_cards, test_frames, test_contrast,
		test_shapes, test_crown_draws, test_decorate, test_no_literals]
	for t in tests:
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	_save.d = saved
	_save.path = saved_path
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _cards() -> Array:
	var boons: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/boons.json"))
	var ups: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/upgrades.json"))
	return (boons["boons"] as Array) + (ups["upgrades"] as Array)


func test_data_emblems() -> Array:
	var e: Array = []
	var cards := _cards()
	if cards.size() < 60:
		e.append("only %d cards read" % cards.size())
	for u: Dictionary in cards:
		var got: PackedStringArray = F.emblems_of(u)
		if got.size() < 1 or got.size() > 2:
			e.append("%s has %d emblems" % [u["id"], got.size()])
		for kind in got:
			if not F.EMBLEMS.has(kind):
				e.append("%s: unknown emblem %s" % [u["id"], kind])
		if F.inks_of(u).size() != got.size():
			e.append("%s: fills and emblems differ in number" % u["id"])
		if not u.has("tags") and got[0] == "drum":
			e.append("%s falls through to the default emblem" % u["id"])
	return e


func test_rules() -> Array:
	var e: Array = []
	for row: Array in [
		[{"tags": ["lua", "song"]}, ["flame", "wave"]], [{"tags": ["trong"], "heal": 5}, ["drum"]], [{"tags": ["bong"]}, ["shadow"]],
		[{"heal": 40}, ["heart"]], [{"add": {"regen": 1.0}}, ["heart"]], [{"mul": {"dash_cd": 0.8}}, ["wind"]],
		[{"mul": {"merit_mul": 1.3}}, ["coin"]], [{"mul": {"stuck_bonus": 1.4}}, ["stake"]], [{"stakes": 4}, ["stake"]],
		[{"set": {"fire_stake": true}}, ["stake"]], [{"add": {"pierce": 1}}, ["blade"]], [{"mul": {"other": 2}}, ["drum"]],
	]:
		if Array(F.emblems_of(row[0])) != row[1]:
			e.append("%s gives %s" % [row[0], F.emblems_of(row[0])])
	return e


func test_odd_cards() -> Array:
	var e: Array = []
	for u: Dictionary in [{}, {"id": "c1", "name": {}, "desc": {}}, {"tags": []}, {"tags": ["new_tag"]}, {"tags": null, "mul": 3},
			{"tags": ["lua", "song", "bong"], "rarity": "mythic"}]:
		var n: int = F.emblems_of(u).size()
		if n < 1 or n > 2 or F.inks_of(u).size() != n:
			e.append("bad result for %s" % u)
	return e


func test_frames() -> Array:
	var e: Array = []
	var seen := {}
	for rarity in ["common", "rare", "duo"]:
		for on: bool in [false, true]:
			var s: StyleBoxFlat = F.frame(rarity, on)
			if s != F.frame(rarity, on):
				e.append("%s %s is not cached" % [rarity, on])
			seen[s] = true
			for side in 4:
				if s.get_margin(side) != 14.0:
					e.append("%s %s margin %d is %s" % [rarity, on, side, s.get_margin(side)])
	if seen.size() != 6:
		e.append("%d different frames, not 6" % seen.size())
	if F.frame("mythic") != F.frame("common"):
		e.append("an unknown rarity has no common frame")
	return e


func test_contrast() -> Array:
	var e: Array = []
	var P: GDScript = load("res://src/core/palette.gd")
	for tag in ["lua", "song", "trong", "bong", ""]:
		var ground: Color = F.tag_ink(tag)
		var c: float = P.contrast_ratio(ground, F.motif_ink(ground))
		if c < 3.0:
			e.append("emblem on '%s' has contrast %.2f" % [tag, c])
	return e


func test_shapes() -> Array:
	var e: Array = []
	for kind in F.EMBLEMS:
		var parts: Array = F.unit_parts(kind)
		if parts.is_empty():
			e.append("%s has no shape" % kind)
		for part: Array in parts:
			for p: Vector2 in part[0]:
				if not Rect2(-0.01, -0.01, 1.02, 1.02).has_point(p):
					e.append("%s leaves the unit square at %s" % [kind, p])
			if part[1] != F.CUT_LINE:
				for side: float in [32.0, 44.0]:
					var px := PackedVector2Array()
					for p: Vector2 in part[0]:
						px.append(p * side)
					if Geometry2D.triangulate_polygon(px).is_empty():
						e.append("%s cannot be triangulated at %d" % [kind, side])
	return e


func test_crown_draws() -> Array:
	var e: Array = []
	var box := VBoxContainer.new()
	box.size = Vector2(312, 400)
	root.add_child(box)
	var n := [0]
	for u: Dictionary in [{"tags": ["lua"]}, {"tags": ["bong", "lua"], "rarity": "duo"}, {"heal": 5, "rarity": "rare"}]:
		for h: float in [F.CROWN_H, F.CROWN_H_TIGHT]:
			var c: Control = F.crown(u, 1, h)
			c.draw.connect(func(): n[0] += 1)
			if c.mouse_filter != Control.MOUSE_FILTER_IGNORE or c.focus_mode != Control.FOCUS_NONE:
				e.append("the crown takes input")
			box.add_child(c)
			if c.custom_minimum_size != Vector2(0, h):
				e.append("crown size is %s" % c.custom_minimum_size)
	await process_frame
	await process_frame
	await process_frame
	if n[0] != 6:
		e.append("%d draws for 6 crowns" % n[0])
	box.queue_free()
	return e


func test_decorate() -> Array:
	var e: Array = []
	for row: Array in [["common", 0], ["rare", 1], ["duo", 2]]:
		if F.lozenges(row[0]) != row[1]:
			e.append("%s has %d lozenges" % [row[0], F.lozenges(row[0])])
		var pn := PanelContainer.new()
		pn.custom_minimum_size = Vector2(340, 380)
		pn.add_theme_stylebox_override("panel", F.frame(row[0]))
		F.decorate(pn, row[0])
		if pn.draw.get_connections().size() != mini(row[1], 1):
			e.append("%s: wrong decoration" % row[0])
		root.add_child(pn)
		await process_frame
		await process_frame
		pn.queue_free()
	return e


func test_no_literals() -> Array:
	return ["colour literal in card_face.gd"] if FileAccess.get_file_as_string(PATH).contains("Color(\"") else []
