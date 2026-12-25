extends SceneTree
## Headless tests for the hidden evidence cache (src/game/secrets.gd, src/data/ui/secrets.json).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/secret_tests.gd --quit-after 3000

const FAKE_RUN := """
extends Node2D
const MODAL_Z := 20
var WW := 2240.0
var WH := 1260.0
var ep: Dictionary = {}
var terrain = null
var player = null
var layer_stakes = null
var state := "play"
var modal: Control = null
var ui: Control
var tut := -1
var bot := false
var dash_t := 0.0
var target = null
var coop = null
func _float_text(_p, _t, _c, _b = false): pass
func _release_input(): pass
"""
const SAVE := "user://_secret_save.json"

var S: GDScript
var T: GDScript
var sv: Node
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	S = load("res://src/game/secrets.gd")
	T = load("res://src/game/terrain.gd")
	sv = root.get_node("Save")
	var real: String = sv.path
	sv.load_profile(SAVE)
	for t: Callable in [test_every_episode_reachable, test_screen_sized_none, test_dash_opens_and_pays_once, test_second_hero_dash, test_strings]:
		sv.set_v("secrets", [])
		var errs: Array = await t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	sv.load_profile(real)
	for f in [SAVE, SAVE + ".bak"]:
		DirAccess.remove_absolute(f)
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _episodes() -> Array:
	return root.get_node("Data").episodes


func _make(ep: Dictionary, size: Vector2, with_terrain := true) -> Array:
	var s := GDScript.new()
	s.source_code = FAKE_RUN
	s.reload()
	var run = s.new()
	root.add_child(run)
	run.ep = ep
	run.WW = size.x
	run.WH = size.y
	run.ui = Control.new()
	run.add_child(run.ui)
	if with_terrain:
		run.terrain = T.new()
		run.terrain.set("run", run)
		run.add_child(run.terrain)
		run.terrain.setup(run, ep, size)
	run.player = Node2D.new()
	run.add_child(run.player)
	var at: Vector2 = run.terrain.player_start() if with_terrain else Vector2.ZERO
	run.player.position = at if at != Vector2.ZERO else Vector2(300, size.y * 0.5)
	var sec = S.new()
	sec.run = run
	run.add_child(sec)
	sec.setup(run)
	return [run, sec]


func _size(ep: Dictionary) -> Vector2:
	return Vector2(2240, 1260 if str(ep.get("mode", {}).get("terrain", "water")) == "land" else 720)


func test_every_episode_reachable() -> Array:
	var errs: Array = []
	for ep: Dictionary in _episodes():
		var m := _make(ep, _size(ep))
		var run = m[0]
		var sec = m[1]
		var id := str(ep["id"])
		if sec.spot == Vector2.INF:
			errs.append(id + ": no cache")
		else:
			var from: Vector2 = run.player.position
			if run.terrain.push_out(sec.spot, 18.0).distance_to(sec.spot) > 0.1 or run.terrain.blocks(sec.spot):
				errs.append(id + ": inside an obstacle")
			if sec.spot.distance_to(from) < S.MIN_FAR or not Rect2(Vector2.ZERO, _size(ep)).has_point(sec.spot):
				errs.append(id + ": bad spot %s" % str(sec.spot))
			var w := int(ceil(run.WW / T.CELL))
			var h := int(ceil(run.WH / T.CELL))
			var blocked: PackedByteArray = run.terrain._block_grid(T.CELL, T.CLEAR)
			var dist: PackedInt32Array = run.terrain._bfs(blocked, w, h, run.terrain._free_cell(blocked, w, h, from), false)
			if dist[int(sec.spot.y / T.CELL) * w + int(sec.spot.x / T.CELL)] < 0:
				errs.append(id + ": unreachable")
			if sec.find_spot(id, from) != sec.spot:
				errs.append(id + ": not seeded")
			if not S.KINDS.has(str(sec.card.get("kind", ""))) or not (ep["codex"] as Array).has(sec.card):
				errs.append(id + ": bad card")
		run.free()
	return errs


func test_screen_sized_none() -> Array:
	var m := _make(_episodes()[0], Vector2(1280, 720))
	var errs: Array = [] if m[1].spot == Vector2.INF and m[1].get_child_count() == 0 else ["cache on a screen-sized map"]
	m[0].free()
	return errs


func test_dash_opens_and_pays_once() -> Array:
	var errs: Array = []
	var ep: Dictionary = _episodes()[1]
	var m := _make(ep, _size(ep), false)
	var run = m[0]
	var sec = m[1]
	var spot: Vector2 = sec.spot
	var merit := int(sv.get_v("merit"))
	run.player.position = spot - Vector2(60, 0)
	sec.update(0.016)
	run.player.position = spot + Vector2(60, 0)  # walked over it: stays closed
	sec.update(0.016)
	await process_frame
	if run.modal != null:
		errs.append("opened without a dash")
	run.dash_t = 0.1
	run.player.position = spot - Vector2(60, 0)
	sec.update(0.016)
	await process_frame
	if run.modal == null or run.state != "pause":
		errs.append("dash did not open")
		run.free()
		return errs
	if int(sv.get_v("merit")) != merit + 10 or not (sv.get_v("secrets") as Array).has(ep["id"]):
		errs.append("reward not saved")
	var disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not (disk is Dictionary and (disk.get("secrets", []) as Array).has(ep["id"])):
		errs.append("not written to disk")
	var panel: Control = run.modal
	for r: Control in (panel.get_meta("scroll") as Node).find_children("*", "RichTextLabel", true, false):
		if r.mouse_filter != Control.MOUSE_FILTER_PASS:
			errs.append("card text blocks swipe scrolling")
	var wrong := "true" if str(sec.card["kind"]) != "true" else "fiction"
	sec.answer(panel, wrong)
	sec.answer(panel, str(sec.card["kind"]))
	var texts: Array = (panel.get_meta("box") as Node).find_children("*", "Label", true, false).map(func(l): return l.text)
	texts.append_array((panel.get_meta("box") as Node).find_children("*", "RichTextLabel", true, false).map(func(l): return l.get_parsed_text()))
	var loc: Node = root.get_node("Loc")
	if not texts.has(loc.t("sec_why_" + str(sec.card["kind"]))):
		errs.append("wrong answer not explained")
	sec.close(panel)
	if run.modal != null or run.state != "play":
		errs.append("did not return to the battle")
	run.free()
	var again := _make(ep, _size(ep), false)
	if again[1].spot != Vector2.INF:
		errs.append("cache came back")
	again[0].free()
	return errs


func test_second_hero_dash() -> Array:
	var ep: Dictionary = _episodes()[1]
	var m := _make(ep, _size(ep), false)
	var run = m[0]
	var sec = m[1]
	var s := GDScript.new()
	s.source_code = "extends Node\nvar unit = null\nvar dash_t := 0.0\n"
	s.reload()
	var coop = s.new()
	run.add_child(coop)
	coop.unit = load("res://src/game/unit.gd").new()
	coop.unit.hp = 50.0
	run.add_child(coop.unit)
	run.coop = coop
	coop.unit.position = sec.spot - Vector2(60, 0)
	sec.update(0.016)
	coop.dash_t = 0.1
	coop.unit.position = sec.spot + Vector2(60, 0)
	sec.update(0.016)
	await process_frame
	var errs: Array = [] if run.modal != null else ["hero 2's dash did not open"]
	run.free()
	return errs


func test_strings() -> Array:
	var errs: Array = []
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/ui/secrets.json"))
	for k in d:
		if str(d[k].get("vi", "")) == "" or str(d[k].get("en", "")) == "":
			errs.append("missing text: " + k)
	for k in S.KINDS:
		if not d.has("sec_why_" + k) or root.get_node("Loc").t("kind_" + k) == "kind_" + k:
			errs.append("missing label: " + k)
	return errs
