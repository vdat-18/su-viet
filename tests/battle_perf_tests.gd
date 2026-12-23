extends SceneTree
## Headless tests for the battle performance round: terrain line-of-sight reuse, Unit redraw gating,
## co-op shot handling and difficulty rescale (src/game/terrain.gd, unit.gd, run.gd, coop.gd).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/battle_perf_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

var _pass := 0
var _fail := 0
var _save: Node
var _draws := {}


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_battle_perf_tests_save.json"
	_save.d = _save._defaults()
	for t in [test_los_cache, test_unit_redraw_gating, test_coop_downed_corpse_does_not_soak_shots, test_coop_difficulty_rescales_p2,
			test_separation_pushes_apart, test_free_leaves_no_orphan]:
		var errs: Array = []
		await t.call(errs)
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


func _eq(errs: Array, got: Variant, want: Variant, what: String) -> void:
	if got != want:
		errs.append("%s: got %s want %s" % [what, str(got), str(want)])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func test_los_cache(errs: Array) -> void:
	var T = load("res://src/game/terrain.gd").new()
	T.solids = [{"kind": 0, "a": Vector2(300, 0), "r": 30.0}]
	for bx in 6:
		T.buckets[Vector2i(bx, 0)] = [0]
		T.buckets[Vector2i(bx, -1)] = [0]
	_eq(errs, T.los(Vector2(0, 0), Vector2(600, 0)), false, "wall blocks the line")
	_eq(errs, T.los(Vector2(0, 0), Vector2(200, 0)), true, "short line is clear")
	# uncached key 0 is always fresh
	_eq(errs, T._los_cached(0, Vector2(0, 0), Vector2(600, 0)), false, "key 0 blocked")
	_eq(errs, T._los_cached(0, Vector2(0, 0), Vector2(200, 0)), true, "key 0 clear")
	# with a key the answer is reused for LOS_REUSE_FRAMES frames
	_eq(errs, T._los_cached(7, Vector2(0, 0), Vector2(600, 0)), false, "key 7 first call blocked")
	_eq(errs, T._los_cached(7, Vector2(0, 0), Vector2(200, 0)), false, "key 7 reused, still the old answer")
	_eq(errs, T._los_cached(8, Vector2(0, 0), Vector2(200, 0)), true, "another key is independent")
	await _frames(T.LOS_REUSE_FRAMES + 2)
	_eq(errs, T._los_cached(7, Vector2(0, 0), Vector2(200, 0)), true, "key 7 refreshed after the reuse window")
	T.free()


func _count_draws(u: Node2D) -> void:
	_draws[u] = 0
	u.draw.connect(func(): _draws[u] = int(_draws[u]) + 1)


func test_unit_redraw_gating(errs: Array) -> void:
	var still = load("res://src/game/unit.gd").new()
	var walker = load("res://src/game/unit.gd").new()
	var hurt = load("res://src/game/unit.gd").new()
	for u in [still, walker, hurt]:
		u.land = true
		root.add_child(u)
		_count_draws(u)
	walker.vel = Vector2(120, 0)
	await _frames(3)   # first draws
	var s0: int = _draws[still]
	var w0: int = _draws[walker]
	var h0: int = _draws[hurt]
	hurt.flash = 1.0
	await _frames(20)
	var ds: int = int(_draws[still]) - s0
	var dw: int = int(_draws[walker]) - w0
	var dh: int = int(_draws[hurt]) - h0
	if ds != 0:
		errs.append("a standing unit redrew %d times in 20 frames" % ds)
	if dw < 6 or dw > 14:
		errs.append("a walking unit should redraw at about 30 Hz, got %d in 20 frames" % dw)
	if dh < 4:
		errs.append("a flashing unit must redraw while it fades, got %d" % dh)
	# a change of what is drawn triggers exactly a redraw
	var before: int = _draws[still]
	still.hp = 5.0
	await _frames(2)
	if int(_draws[still]) <= before:
		errs.append("a health change did not redraw")
	before = _draws[still]
	still.heading = 1.0
	await _frames(2)
	if int(_draws[still]) <= before:
		errs.append("a heading change did not redraw")
	for u in [still, walker, hurt]:
		u.queue_free()


func _make_run(coop_on: bool) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": "ep11_bachdang938", "coop": coop_on})
	root.add_child(r)
	await _frames(2)
	return r


func test_coop_downed_corpse_does_not_soak_shots(errs: Array) -> void:
	var r: Node = await _make_run(true)
	if r.coop == null:
		errs.append("co-op did not attach")
		r.queue_free()
		return
	r.state = "play"
	r.player.hp = 0.0
	r.coop.unit.position = r.player.position   # hero 2 stands on the corpse, reviving
	r.coop.unit.hp = r.coop.unit.max_hp
	var hp2: float = r.coop.unit.hp
	var p = load("res://src/game/proj.gd").new()
	p.team = 1
	p.position = r.player.position
	p.dmg = 10.0
	p.life = 2.0
	p.radius = 9.0
	r.layer_proj.add_child(p)
	r.projs.append(p)
	r._update_projs(0.0)
	if not (r.coop.unit.hp < hp2):
		errs.append("the shot was eaten by the downed hero 1: hero 2 hp %s -> %s" % [hp2, r.coop.unit.hp])
	r.queue_free()
	await _frames(2)


func test_coop_difficulty_rescales_p2(errs: Array) -> void:
	var r: Node = await _make_run(true)
	if r.coop == null:
		errs.append("co-op did not attach")
		r.queue_free()
		return
	for d in ["easy", "hard", "normal"]:
		r.set_difficulty(d)
		_eq(errs, r.coop.unit.max_hp, r.player.max_hp, "max hp of hero 2 after " + d)
		_eq(errs, r.coop.unit.hp, r.player.hp, "hp of hero 2 after " + d)
	r.queue_free()
	await _frames(2)


func test_separation_pushes_apart(errs: Array) -> void:
	var r: Node = await _make_run(false)
	r.state = "play"
	for e in r.enemies.duplicate():
		r._remove_enemy(e, false)
	var a = load("res://src/game/unit.gd").new()
	var b = load("res://src/game/unit.gd").new()
	for u in [a, b]:
		u.radius = 20.0
		u.speed = 0.0
		r.layer_units.add_child(u)
		r.enemies.append(u)
	a.position = Vector2(500, 300)
	b.position = Vector2(510, 300)
	r._update_enemies(0.0)
	var d: float = a.position.distance_to(b.position)
	if d < 31.0:
		errs.append("overlapping enemies were not pushed apart (distance %s)" % d)
	r.queue_free()
	await _frames(2)


func test_free_leaves_no_orphan(errs: Array) -> void:
	await _frames(3)
	var before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var r: Node = await _make_run(false)
	r.queue_free()
	await _frames(4)
	var after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if after > before:
		errs.append("freeing a battle scene left %d orphan node(s)" % (after - before))
