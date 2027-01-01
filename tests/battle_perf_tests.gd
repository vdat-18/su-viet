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
			test_separation_pushes_apart, test_marks_and_bars_clear, test_warnings_every_frame, test_map_memo_is_exact, test_free_leaves_no_orphan,
			test_quick_walls_are_exact, test_quick_search_is_exact, test_quick_separation_is_exact]:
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


## The sprite and the bar are canvas items of their own: whatever was drawn over them must still go away.
func test_marks_and_bars_clear(errs: Array) -> void:
	var layer := Node2D.new()
	root.add_child(layer)
	for plain: bool in [true, false]:
		var u = load("res://src/game/unit.gd").new()
		if plain:
			u.tex = root.get_node("Fx").tex("spr_enemy_small")
		u.bars = layer
		root.add_child(u)
		var last := {"ring": false, "wind": false}
		u.draw.connect(func():
			last["ring"] = u.stuck_t > 0.0
			last["wind"] = u.wind_t > 0.0)
		await _frames(4)
		for what: String in ["stuck_t", "wind_t"]:
			u.set(what, 1.0)
			await _frames(4)
			_eq(errs, last["ring"] or last["wind"], true, "%s is drawn (sprite %s)" % [what, plain])
			u.set(what, 0.0)
			await _frames(3)
			_eq(errs, last["ring"] or last["wind"], false, "%s is wiped when it ends (sprite %s)" % [what, plain])
		u.hp = u.max_hp * 0.5
		await _frames(2)
		_eq(errs, u._bar_on, true, "a hurt unit has a bar")
		u.visible = false
		await _frames(2)
		_eq(errs, u._bar_on, false, "a hidden unit has none")
		u.visible = true
		u.hp = u.max_hp
		await _frames(2)
		_eq(errs, u._bar_on, false, "a healed unit has none")
		u.queue_free()
	layer.queue_free()


## Warnings and hit marks are drawn in every frame, under low effects too.
func test_warnings_every_frame(errs: Array) -> void:
	var save: Node = root.get_node("Save")
	for low: bool in [false, true]:
		save.set_v("low_fx", low)
		var r: Node = await _make_run(false)
		_count_draws(r.overlay)
		r._spawn(r.KINDS.keys()[0], Vector2(700, 360))
		var e = r.enemies[-1]
		e.charge_dir = Vector2.RIGHT
		e.charge_t = 1.4
		var from: int = _draws[r.overlay]
		for i in 10:
			e.charge_t = 1.4
			r._redraw_overlay(1.0 / 60.0)
			await process_frame
		var got: int = int(_draws[r.overlay]) - from
		if got < 9:
			errs.append("low_fx %s: the warning lane was drawn %d times in 10 frames" % [low, got])
		e.charge_t = 0.0
		r.hitfx.update(10.0)
		for i in 3:
			r._redraw_overlay(1.0 / 60.0)
			await process_frame
		_eq(errs, r._ov_was, false, "nothing left to warn of")
		r.queue_free()
		await _frames(2)
	save.set_v("low_fx", false)


## A replay takes the map from the first visit: the same grids, and none of another map or of a changed one.
func test_map_memo_is_exact(errs: Array) -> void:
	var T: GDScript = load("res://src/game/terrain.gd")
	var world := Vector2(2240, 1260)
	var grids := ["g_speed", "g_cover", "g_hidden", "nav_block"]
	var checked := 0
	for ep: Dictionary in root.get_node("Data").episodes:
		T._memo.clear()
		var fresh = T.new()
		root.add_child(fresh)
		fresh.setup(null, ep, world)
		if fresh.solids.is_empty():
			fresh.free()
			continue
		checked += 1
		var again = T.new()
		root.add_child(again)
		again.setup(null, ep, world)
		for g: String in grids:
			_eq(errs, again.get(g) == fresh.get(g) and not fresh.get(g).is_empty(), true, "%s: %s on a replay" % [ep["id"], g])
		again.solids.remove_at(0)   # what a rule may do to its map
		again.g_speed = PackedFloat32Array()
		again._bake()
		again._build_nav()
		var warm: Array = grids.map(func(g): return again.get(g))
		T._memo.clear()
		again._bake()
		again._build_nav()
		_eq(errs, warm == grids.map(func(g): return again.get(g)), true, "%s: a changed map is worked out again" % ep["id"])
		fresh.free()
		again.free()
	_eq(errs, checked > 5, true, "maps with walls were compared")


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


## terrain.blocks() and los() answer from small squares; the answer is that of asking every solid.
func test_quick_walls_are_exact(errs: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for round_ in 6:
		var T = load("res://src/game/terrain.gd").new()
		T.world = Vector2(2240, 1260) if round_ % 2 == 0 else Vector2(1600, 4000)
		for i in 14:
			var at := Vector2(rng.randf() * T.world.x, rng.randf() * T.world.y)
			var to := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60, 500)
			var r := rng.randf_range(10, 62)
			var round := i % 2 == 0
			T.solids.append({"kind": 0 if round else 1, "a": at, "b": at if round else to, "r": r,
				"box": Rect2(at, Vector2.ZERO).expand(at if round else to).grow(r)})
		T._bucket_solids()
		var odd := 0
		for i in 4000:
			var p := Vector2(rng.randf_range(-60, T.world.x + 60), rng.randf_range(-60, T.world.y + 60))
			if T.blocks(p) != _hit(T, p):
				odd += 1
			var wide := rng.randf_range(8, 70)
			var quick: Vector2 = T.push_out(p, wide)
			var map: PackedByteArray = T._fine
			T._fine = PackedByteArray()
			if T.push_out(p, wide) != quick:
				odd += 1
			T._fine = map
		for i in 1500:
			var a := Vector2(rng.randf_range(-20, T.world.x + 20), rng.randf_range(-20, T.world.y + 20))
			var b := a + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0, 900)
			var n := int(a.distance_to(b) / 22.0)
			var open := true
			for k in range(1, n):
				open = open and not _hit(T, a.lerp(b, float(k) / float(n)))
			if T.los(a, b) != open:
				odd += 1
		_eq(errs, odd, 0, "answers that differ in map %d" % round_)
		T.free()


func _hit(T, p: Vector2) -> bool:
	for s: Dictionary in T.solids:
		var c: Vector2 = s["a"] if s["kind"] == 0 else Geometry2D.get_closest_point_to_segment(p, s["a"], s["b"])
		if p.distance_squared_to(c) < float(s["r"]) * float(s["r"]):
			return true
	return false


## terrain._bfs() against the loop it was written out from.
func test_quick_search_is_exact(errs: Array) -> void:
	var T = load("res://src/game/terrain.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for round_ in 24:
		var w := rng.randi_range(1, 60)
		var h := rng.randi_range(1, 40)
		var blocked := PackedByteArray()
		for i in w * h:
			blocked.append(1 if rng.randf() < 0.32 else 0)
		var from := rng.randi() % (w * h)
		for diag: bool in [true, false]:
			var dist := PackedInt32Array()
			dist.resize(w * h)
			dist.fill(-1)
			dist[from] = 0
			var q := [from]
			while not q.is_empty():
				var c: int = q.pop_front()
				for o: Vector2i in (T.N8 if diag else T.N4):
					var x := c % w + o.x
					var y := c / w + o.y
					if x < 0 or y < 0 or x >= w or y >= h or dist[y * w + x] >= 0 or blocked[y * w + x] == 1:
						continue
					if o.x != 0 and o.y != 0 and (blocked[c / w * w + x] == 1 or blocked[y * w + c % w] == 1):
						continue
					dist[y * w + x] = dist[c] + 1
					q.append(y * w + x)
			_eq(errs, T._bfs(blocked, w, h, from, diag) == dist, true, "search %d" % round_)
	T.free()


## run._separate() against the plain loop over all pairs, to the last bit.
func test_quick_separation_is_exact(errs: Array) -> void:
	var run = load("res://src/game/run.gd").new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for round_ in 60:
		var wide := [60.0, 300.0, 1400.0][round_ % 3] as float
		var at := PackedVector2Array()
		var size: Array[float] = []
		var stuck: Array[bool] = []
		run.enemies.clear()
		for i in rng.randi_range(2, 48):
			var u = load("res://src/game/unit.gd").new()
			u.position = Vector2(rng.randf() * wide, rng.randf() * wide * 0.6)
			u.radius = rng.randf_range(16, 60)
			u.stuck_t = 1.0 if rng.randf() < 0.1 else 0.0
			run.enemies.append(u)
			at.append(u.position)
			size.append(u.radius)
			stuck.append(u.stuck_t > 0.0)
		for i in at.size():
			for j in range(i + 1, at.size()):
				var least := (size[i] + size[j]) * 0.8
				var dv := at[i] - at[j]
				var d := sqrt(dv.length_squared())
				if dv.length_squared() >= least * least or d <= 0.01:
					continue
				var push := dv / d * (least - d) * 0.5
				if not stuck[i]:
					at[i] += push
				if not stuck[j]:
					at[j] -= push
		run._separate()
		for i in at.size():
			if run.enemies[i].position != at[i]:
				errs.append("round %d: %s stands at %s, not %s" % [round_, i, run.enemies[i].position, at[i]])
				break
		for u in run.enemies:
			u.free()
	run.enemies.clear()
	run.free()
