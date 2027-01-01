extends SceneTree
## Headless tests of src/view3d/world/field.gd: on every battle whatever blocks in the 2D rules stands in 3D, in the same
## place and as wide; nothing of the terrain and of the global random numbers is touched; how much there is to draw.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/view3d_field_tests.gd --quit-after 20000

const M := 0.1
const TRIS := 90000   # everything that stands still on one map, without ink lines

var _pass := 0
var _fail := 0


class Stub extends Node3D:
	var land_
	var fx = null
	var ground = null
	var scene := {}


func _initialize() -> void:
	await process_frame
	for id: String in _ids():
		_report(id, await _one(id))
	_report("lift", await _lift())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _report(what: String, errs: Array) -> void:
	for m in errs:
		_fail += 1
		print("FAIL  %s: %s" % [what, m])
	if errs.is_empty():
		_pass += 1


func _ids() -> Array:
	var out := []
	for e: Dictionary in root.get_node("Data").episodes:
		out.append(str(e["id"]))
	return out


func _run(id: String) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": id, "no_brief": true, "helper_asked": true})
	root.add_child(r)
	for i in 2:
		await process_frame
	r.set_process(false)
	return r


func _field(r: Node, scene: Dictionary) -> Array:
	var v := Stub.new()
	v.scene = scene
	root.add_child(v)
	v.land_ = load("res://src/view3d/world/land.gd").new()
	v.add_child(v.land_)
	v.land_.setup(r)
	var f: Node = load("res://src/view3d/world/field.gd").new()
	v.add_child(f)
	f.setup(r, scene)
	return [v, f]


func _one(id: String) -> Array:
	var errs := []
	var r := await _run(id)
	if r.terrain == null:
		r.queue_free()
		await process_frame
		return errs
	var scene: Dictionary = load("res://src/view3d/scenes.gd").of(id)
	var was := [str(r.terrain.zones), str(r.terrain.solids), str(r.terrain.trees), str(r.terrain.clumps)]
	seed(77)
	var t0 := Time.get_ticks_usec()
	var made := _field(r, scene)
	var v: Node = made[0]
	var f: Node = made[1]
	var rows: Array = f.props()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	var n := randi()
	seed(77)
	if n != randi():
		errs.append("used the global random numbers")
	if was != [str(r.terrain.zones), str(r.terrain.solids), str(r.terrain.trees), str(r.terrain.clumps)]:
		errs.append("changed the terrain")
	if str(rows) != str(f.props()):
		errs.append("not the same the second time")
	var Models: GDScript = load("res://src/view3d/models.gd")
	if not v.land_.home:
		var features: Dictionary = scene.get("features", {})
		for s: Dictionary in r.terrain.solids:
			if str(features.get(s["t"], "")) == "none":
				errs.append("%s blocks and is not drawn" % s["t"])
				continue
			var a: Vector2 = s["a"]
			var b: Vector2 = s["b"]
			for k: float in ([0.5] if a == b else [0.0, 0.25, 0.5, 0.75, 1.0]):
				var p := a.lerp(b, k)
				var found := false
				for q: Array in rows:
					var at: Vector3 = q[2].origin
					var size: Vector3 = Models.trait_of(q[0], "SIZE", Vector3(4, 2, 4))
					var x: Basis = q[2].basis
					var reach := maxf(size.x * x.x.length(), size.z * x.z.length()) * 0.5
					if Vector2(at.x, at.z).distance_to(p * M) < reach + 0.3 and reach < 40.0:
						found = true
						break
				if not found:
					errs.append("%s at %s is not there" % [s["t"], p])
	var tris := 0
	for q: Array in rows:
		tris += Models.tris(q[0], q[1])
	var most := int(TRIS * maxf(1.0, r.WW * r.WH / 2.9e6))   # a map twice as large may hold twice as much
	if tris > most:
		errs.append("%d triangles stand still, at most %d" % [tris, most])
	print("  %-26s %5.1f ms  %4d things  %6d triangles  %s" % [id, ms, rows.size(), tris, f.counts])
	v.queue_free()
	r.queue_free()
	for i in 2:
		await process_frame
	return errs


func _lift() -> Array:
	var errs := []
	var r := await _run("ep25_dienbienphu1954")
	var made := _field(r, {"mounds": [{"at": [0.5, 0.5], "r": 12, "h": 2.0}, {"at": [0.2, 0.2], "to": [0.2, 0.8], "r": 5, "h": 1.0}]})
	var f: Node = made[1]
	var mid := Vector2(r.WW, r.WH) * 0.5
	if absf(f.lift(mid) - 2.0) > 0.01 or f.lift(mid + Vector2(125, 0)) > 0.01 or absf(f.lift(Vector2(0.2 * r.WW, mid.y)) - 1.0) > 0.01:
		errs.append("a mound is not where it was put: %s" % [[f.lift(mid), f.lift(mid + Vector2(125, 0)), f.lift(Vector2(0.2 * r.WW, mid.y))]])
	made[0].queue_free()
	r.queue_free()
	for i in 2:
		await process_frame
	return errs
