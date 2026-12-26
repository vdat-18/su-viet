extends SceneTree
## Headless tests for the swaying reeds and grass (src/game/terrain.gd, inner class Sway): the mesh has the same blades
## as the old line drawing, nothing is redrawn while it sways, reduced motion / low effects hold it still.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/terrain_sway_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

const WORLD := Vector2(2240, 1260)

var _pass := 0
var _fail := 0
var _save: Node


func _initialize() -> void:
	await process_frame
	_save = root.get_node("Save")
	var saved: Dictionary = (_save.d as Dictionary).duplicate(true)
	var saved_path: String = str(_save.path)
	_save.path = "user://_terrain_sway_tests_save.json"
	_save.d = _save._defaults()
	for t in [test_mesh_matches_blades, test_sways_without_redraw, test_reduced_motion_is_still, test_warm_then_culled, test_no_clumps, test_every_map]:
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


func _ok(errs: Array, ok: bool, what: String) -> void:
	if not ok:
		errs.append(what)


func _terrain(ep_id: String, size: Vector2 = WORLD) -> Node2D:
	var ep: Dictionary = {"id": ep_id}
	var path := "res://src/data/episodes/%s.json" % ep_id
	if FileAccess.file_exists(path):
		ep = JSON.parse_string(FileAccess.get_file_as_string(path))
	(ep.get("art", {}) as Dictionary).erase("bg")  # the ground picture does not matter here
	var T: Node2D = load("res://src/game/terrain.gd").new()
	root.add_child(T)
	T.setup(null, ep, size)
	return T


func _phase(T: Node2D) -> float:
	return float((T.sway.material as ShaderMaterial).get_shader_parameter("phase"))


## A map with both reeds and grass, placed by hand.
func _two_clumps() -> Node2D:
	var T: Node2D = _terrain("no_such_episode")
	T.clumps = [
		{"p": Vector2(300, 200), "n": 5, "len": 30.0, "ph": 1.1, "reed": true},
		{"p": Vector2(700, 260), "n": 6, "len": 22.0, "ph": 4.0, "reed": false},
	]
	T._make_children()
	return T


## The end points the old draw_multiline code used at time t, in drawing order: [from, to, width, colour].
func _old_lines(T: Node2D, t: float) -> Array:
	var out: Array = [[], [], [], []]
	for c in T.clumps:
		var p: Vector2 = c["p"]
		var n: int = c["n"]
		var ln: float = c["len"]
		var sw := sin(t * 1.7 + float(c["ph"]) + p.x * 0.004) * ln * 0.09
		for i in n:
			var a := -PI * 0.5 + (float(i) - float(n - 1) * 0.5) * 0.2
			var tip := p + Vector2.from_angle(a) * ln * (0.75 + 0.25 * sin(float(i) * 2.3 + float(c["ph"]))) + Vector2(sw, 0)
			out[0].append([p, tip, 4.5, Color(T.INK, 0.75)])
			out[1].append([p, tip, 2.2, T.REED if c["reed"] else T.GRASS.lightened(0.1)])
			if c["reed"] and i % 2 == 0:
				out[2].append([tip - Vector2(0, 3), tip + Vector2(0, 3), 7.2, Color(T.INK, 0.6)])
				out[3].append([tip - Vector2(0, 1.8), tip + Vector2(0, 1.8), 5.2, T.PLUME])
	return out[0] + out[1] + out[2] + out[3]


func test_mesh_matches_blades(errs: Array) -> void:
	var T := _two_clumps()
	var arr: Array = T.sway.mesh.surface_get_arrays(0)
	var pos: PackedVector2Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for t: float in [0.0, 0.9, 5.3]:
		var want := _old_lines(T, t)
		_ok(errs, pos.size() == want.size() * 4, "quads: got %d want %d" % [pos.size() / 4, want.size()])
		if pos.size() != want.size() * 4:
			break
		for i in want.size():
			var q: Array = []
			for k in 4:  # what the vertex shader does
				var j := i * 4 + k
				q.append(pos[j] + Vector2(sin(fmod(t * 1.7, TAU) + uv[j].x) * uv[j].y, 0))
			var from: Vector2 = (q[0] + q[3]) * 0.5
			var to: Vector2 = (q[1] + q[2]) * 0.5
			_ok(errs, from.distance_to(want[i][0]) < 0.01 and to.distance_to(want[i][1]) < 0.01, "line %d at t=%.1f is moved" % [i, t])
			_ok(errs, absf((q[0] as Vector2).distance_to(q[3]) - float(want[i][2])) < 0.01, "line %d has another width" % i)
			var c: Color = col[i * 4]
			var w: Color = want[i][3]
			_ok(errs, absf(c.r - w.r) + absf(c.g - w.g) + absf(c.b - w.b) + absf(c.a - w.a) < 0.02, "line %d has another colour" % i)
			_ok(errs, T.sway.bounds.has_point(from) and T.sway.bounds.has_point(to), "line %d is outside the culling box" % i)
	T.free()


func test_sways_without_redraw(errs: Array) -> void:
	var T := _two_clumps()
	for i in 3:
		await process_frame
	var draws := [0]
	T.sway.draw.connect(func() -> void: draws[0] += 1)
	var seen := {}
	for i in 40:
		T.sway._process(0.05)
		seen[_phase(T)] = true
		await process_frame
	_ok(errs, seen.size() > 10, "the phase moves (%d values)" % seen.size())
	_ok(errs, draws[0] == 0, "the blades were redrawn %d times" % draws[0])
	T.free()


func test_reduced_motion_is_still(errs: Array) -> void:
	for key: String in ["reduce_motion", "low_fx"]:
		var T := _two_clumps()
		_save.d[key] = true
		T.sway._process(0.1)
		var before := _phase(T)
		for i in 10:
			T.sway._process(0.1)
		_ok(errs, _phase(T) == before, "%s: still swaying" % key)
		_ok(errs, T.sway.visible and T.sway.mesh != null, "%s: the reeds are gone" % key)
		_save.d[key] = false
		T.sway._process(0.1)
		_ok(errs, _phase(T) != before, "%s: turned off in the pause menu, the sway comes back" % key)
		T.free()


func test_warm_then_culled(errs: Array) -> void:
	var T := _two_clumps()
	_ok(errs, T.sway.warm > 0, "drawn everywhere in the first frames, so the shader compiles before the fight")
	for i in 10:
		T.sway._process(0.016)
	_ok(errs, T.sway.warm == 0, "then culled by its own box")
	_ok(errs, not T.sway.bounds.has_point(Vector2(1800, 1000)), "the box is not the whole world")
	var U := _two_clumps()
	_ok(errs, (U.sway.material as ShaderMaterial).shader == (T.sway.material as ShaderMaterial).shader, "one shader for every battle")
	T.free()
	U.free()


func test_no_clumps(errs: Array) -> void:
	var T := _two_clumps()
	T.clumps = []
	T._make_children()
	_ok(errs, not T.sway.visible and not T.sway.is_processing() and T.sway.mesh == null, "nothing to draw, nothing to do")
	T.free()


func test_every_map(errs: Array) -> void:
	var most := 0
	for f in DirAccess.get_files_at("res://src/data/episodes"):
		if not f.ends_with(".json") or not JSON.parse_string(FileAccess.get_file_as_string("res://src/data/episodes/" + f)) is Dictionary:
			continue  # the folder also holds a list that is not an episode
		var T := _terrain(f.get_basename())
		if not T.clumps.is_empty():
			var n: int = (T.sway.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector2Array).size()
			most = maxi(most, n)
			_ok(errs, n == _old_lines(T, 0.0).size() * 4, "%s: wrong number of blades" % f)
		T.free()
	_ok(errs, most > 1000 and most < 65536, "largest mesh has %d corners (16-bit indices need less than 65536)" % most)
	print("      largest mesh: %d corners" % most)
