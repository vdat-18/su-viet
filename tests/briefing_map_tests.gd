extends SceneTree
## Headless tests: the printed map of the pre-battle briefing (src/game/briefing_map.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/briefing_map_tests.gd --quit-after 6000
## Uses a scratch save path; the real save is not touched.

const SIZE := Vector2(644, 268)

var MapScript: GDScript
var Terrain: GDScript
var Briefing: GDScript
var _fail := 0
var _save: Node


class FakeArmy extends RefCounted:
	func alive_count() -> int:
		return 6


class FakeSide extends RefCounted:
	var kind := "rescue"
	var folk: Array = [{"p": Vector2(900, 300)}, {"p": Vector2(1000, 800)}]


class FakeRun extends Node:
	var ep := {"id": "ep01_hongbang", "title": "T", "year": "938", "objective": "O"}
	var army = FakeArmy.new()
	var tide_mode := false
	var terrain = null
	var side = null
	var target = null
	var land := true
	var line_rule := false
	var player := Node2D.new()
	var WW := 2240.0
	var WH := 1260.0


func _initialize() -> void:
	await process_frame
	MapScript = load("res://src/game/briefing_map.gd")
	Terrain = load("res://src/game/terrain.gd")
	Briefing = load("res://src/game/briefing.gd")
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_briefing_map_tests_save.json"
	_save.d = _save._defaults()
	await _bare_run()
	await _march()
	await _reduced()
	await _goals()
	await _every_battlefield()
	_save.d = saved
	_save.path = saved_path
	print("---- %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fail += 1
		print("FAIL  " + what)


## A briefing that was never opened: only the data the map reads.
func _brief(run: FakeRun) -> Control:
	var b: Control = Briefing.new()
	run.player.position = Vector2(420, 630)
	b.run = run
	b.has_army = true
	b.face = b._enemy_face()
	return b


func _map(b: Control, size := SIZE) -> Control:
	var m: Control = MapScript.new()
	m.b = b
	m.size = size
	root.add_child(m)
	return m


func _drop(m: Control) -> void:
	m.b.run.player.free()
	m.b.run.free()
	m.b.free()
	m.free()


func _bare_run() -> void:
	for land: bool in [true, false]:
		var run := FakeRun.new()
		run.land = land
		var m := _map(_brief(run))
		m.refresh(false)
		await process_frame
		await process_frame
		_ok(m._to.size() == m.b.preview_spots().size() and m._to.size() == 6, "one piece per ally, land=%s" % land)
		_ok(m.prims > 0, "the ground is printed without terrain, land=%s" % land)
		_ok(m._ground.clip_contents and m._pieces.clip_contents, "terrain and pieces are clipped to the frame")
		_ok(Rect2(Vector2.ZERO, SIZE - Vector2(4, 4)).encloses(Rect2(m._ground.position, m._ground.size)), "the frame leaves room for the plate")
		_ok(m._tips.size() == m.b.enemy_dirs().size() and m._tips.size() > 0, "one arrow per way in")
		var area := Rect2(Vector2.ZERO, m._ground.size)
		for i in m._tips.size():
			_ok(area.has_point(m._tips[i]) and area.has_point(m._tips[i] - m._dirs[i] * m.ARROW), "whole arrow inside the frame")
		for c: Node in [m] + m.get_children():
			_ok(not c.is_processing() and not c.is_physics_processing(), "nothing runs every frame")
			_ok((c as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "taps go through the map")
		_drop(m)


func _march() -> void:
	var m := _map(_brief(FakeRun.new()))
	var drawn := {"ground": 0, "pieces": 0}
	m._ground.draw.connect(func(): drawn["ground"] += 1)
	m._pieces.draw.connect(func(): drawn["pieces"] += 1)
	m.refresh(true)
	_ok(m._tween != null and m._spot(0).is_equal_approx(m.b.run.player.position), "the allies start at the hero's side")
	await create_timer(0.7).timeout
	_ok(not m._tween.is_valid() and m._k == 1.0 and m._grow == 1.0, "the march ends by itself")
	_ok(m._spot(5).is_equal_approx(m._to[5]), "and at the posts")
	var follow: Vector2 = m._to[0]
	m.b.choice = "line"
	m.refresh(true)
	_ok(m._spot(0).is_equal_approx(follow), "the next march starts from the old post")
	_ok(m._grow == 1.0, "arrows grow only once")
	await create_timer(0.1).timeout
	var here: Vector2 = m._spot(0)
	m.b.choice = "follow"
	m.refresh(true)
	_ok(m._spot(0).is_equal_approx(here), "a change of mind turns the pieces where they are")
	await create_timer(0.7).timeout
	var rest: int = drawn["pieces"]
	await create_timer(0.3).timeout
	_ok(drawn["pieces"] == rest, "nothing redraws at rest")
	_ok(drawn["ground"] <= 1, "the ground is printed once, not %d times" % drawn["ground"])
	m.b.choice = "ambush"
	m.b.hide_spot = Vector2(700, 300)
	m.refresh(false)
	_ok(m._ring, "ambush shows its ring at once")
	_ok(m._to[0].distance_to(m._to[1]) * m._scale >= 12.0, "ambush pieces can be counted")
	m.b.simple = true
	m.refresh(true)
	_ok(m._to.is_empty(), "no allies in the short first briefing")
	_drop(m)


func _reduced() -> void:
	for key: String in ["reduce_motion", "low_fx"]:
		_save.d[key] = true
		var m := _map(_brief(FakeRun.new()))
		m.refresh(true)
		_ok(m._tween == null and m._k == 1.0 and m._grow == 1.0, "no motion with " + key)
		_ok(m._spot(3).is_equal_approx(m._to[3]), "allies jump to their posts with " + key)
		await process_frame
		_drop(m)
		_save.d[key] = false


func _goals() -> void:
	var run := FakeRun.new()
	run.side = FakeSide.new()
	var m := _map(_brief(run))
	m.refresh(false)
	_ok(m._folk.size() == 2, "villagers show with the rescue goal")
	run.side.kind = "dodge"
	m.refresh(false)
	_ok(m._folk.is_empty(), "villagers leave with it")
	_drop(m)


## Every real battlefield prints within the budget, at both widths of the spec.
func _every_battlefield() -> void:
	var worst := 0
	var seen := 0
	for ep: Dictionary in root.get_node("Data").episodes:
		var mode: Dictionary = ep.get("mode", {})
		var run := FakeRun.new()
		run.ep = ep
		run.land = str(mode.get("terrain", "water")) == "land"
		if str(mode.get("type", "waves")) == "tide_stakes" or str(mode.get("rule", "")) == "line":
			run.WW = 1280.0
			run.WH = 720.0
		elif not run.land:
			run.WH = 720.0
		root.add_child(run)
		var ter: Node = Terrain.new()
		run.add_child(ter)
		ter.setup(run, ep, Vector2(run.WW, run.WH))
		run.terrain = ter
		run.target = Node2D.new()
		run.add_child(run.target)
		run.target.position = Vector2(run.WW, run.WH) * 0.4
		for w: float in [640.0, 720.0]:
			var b := _brief(run)
			var m := _map(b, Vector2(w + 4.0, clampf(w * run.WH / run.WW, 180.0, 264.0) + 4.0))
			m.refresh(false)
			await process_frame
			await process_frame
			worst = maxi(worst, m.prims)
			_ok(m.prims > 0 and m.prims <= 250, "%s: %d draw calls" % [ep.get("id"), m.prims])
			var r := Rect2(m._name_spot(m._inside(run.player.position, m._top.size), Vector2(30, 18), m._top.size), Vector2(30, 18))
			_ok(Rect2(Vector2.ZERO, m._top.size).encloses(r), "%s: the hero's name is inside" % ep.get("id"))
			m.free()
			b.free()
		seen += 1
		run.player.free()
		run.free()
	_ok(seen > 0, "episodes found")
	print("battlefields %d, most ground draw calls %d" % [seen, worst])
