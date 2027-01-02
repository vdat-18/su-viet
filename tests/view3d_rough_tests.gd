extends SceneTree
## Headless tests of a 3D battle that is handled roughly: pause, another language, another window size, lighter effects,
## reduced motion, other colours and a second player in mid-fight, a commander beaten, and out of it at any moment. Nothing may
## complain, and nothing of it may be left behind. And the trial of a locked battle that opens in 2D without a network.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/view3d_rough_tests.gd --quit-after 90000
## Only some battles:  EPS=ep08,ep20;  EPS=all for the 38.

const SAMPLE := "ep05,ep11,ep15,ep20,ep21,ep24"

var data: Node
var save: Node
var loc: Node
var ears: Ears
var _pass := 0
var _fail := 0


class Ears extends Logger:
	var heard: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, trace: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			heard.append("%s:%d %s %s" % [file.get_file(), line, rationale if rationale != "" else code, "" if trace.is_empty() else trace[0].format().left(300)])


func _initialize() -> void:
	await process_frame
	data = root.get_node("Data")
	save = root.get_node("Save")
	loc = root.get_node("Loc")
	ears = Ears.new()
	OS.add_logger(ears)
	var before := JSON.stringify(save.d)
	save.d["done"] = {}
	for t: Callable in [test_flat_trial, test_light_mode, test_rough, test_leave]:
		var errs: Array = []
		await t.call(errs)
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	save.d = JSON.parse_string(before)
	OS.remove_logger(ears)
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _open(id: String, more := {}) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	var a := {"episode": id, "no_brief": true, "helper_asked": true}
	a.merge(more)
	r.set("args", a)
	root.add_child(r)
	for i in 600:
		if r.is_built:
			break
		await process_frame
	r.state = "play"
	r.tut = -1
	r.learn = false
	return r


func _close(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	for i in 2:
		await process_frame


func _frames(r: Node, n: int) -> void:
	for i in n:
		r._process(1.0 / 30.0)
		await process_frame


## A locked battle asked for in 3D whose pack does not come opens in 2D (main._swap): it is still a trial, a win opens nothing,
## and "again" asks for the 3D picture again.
func test_flat_trial(errs: Array) -> void:
	var was: Dictionary = save.d.duplicate(true)
	save.set_v("unlock_all", false)
	save.d["done"] = {}
	save.d["stars"] = {}
	var main: Node = load("res://src/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	var art: Node = root.get_node("ArtPack")
	art.packs["view3d"] = {"name": "view3d", "file": "art_view3d.0000abcd.pck", "bytes": 1}
	art.start(func(_file: String, done: Callable) -> void: done.call_deferred(false, ""), func(_p: String) -> bool: return false)
	await main._swap("run", {"episode": "ep11_bachdang938", "trial": true, "no_brief": true, "helper_asked": true})
	var r: Node = main.current
	if r.view3d != null:
		errs.append("the pack was not away: this test tests nothing")
	if r.args.has("view"):
		errs.append("the missing pack is taken for a wish: %s" % [r.args["view"]])
	if not r.trial:
		errs.append("a locked battle opened in 2D for want of the 3D pack counts as a real one")
	r._end_run(true)
	r.set_process(false)
	if not (save.d["done"] as Dictionary).is_empty():
		errs.append("its win opened lessons: %s" % [save.d["done"]])
	art.packs.erase("view3d")
	main.queue_free()
	for i in 3:
		await process_frame
	save.d = was


## Lighter effects switched on in mid-fight must not scale the picture: that builds new shader programs, 1.7 s of standstill
## in Chrome. The next battle starts scaled, and one that started so stays so.
func test_light_mode(errs: Array) -> void:
	var size := root.size
	root.size = Vector2i(1920, 1080)
	for start: bool in [false, true]:
		save.d["low_fx"] = start
		var r := await _open("ep20_taysonraygam", {"view": "3d"})
		for now: bool in [not start, start]:
			save.d["low_fx"] = now
			r.view3d._low_wait = 0.0
			await _frames(r, 3)
			if (root.scaling_3d_scale < 1.0) != start:
				errs.append("began with light mode %s, now %s: scale %.2f" % [start, now, root.scaling_3d_scale])
		await _close(r)
	save.d["low_fx"] = false
	root.size = size


func _ids() -> Array[String]:
	var want := OS.get_environment("EPS")
	var out: Array[String] = []
	for ep: Dictionary in data.episodes:
		if want == "all" or str(ep["id"]).get_slice("_", 0) in (want if want != "" else SAMPLE).split(","):
			out.append(str(ep["id"]))
	return out


func test_rough(errs: Array) -> void:
	var lang: String = loc.lang
	var size := root.size
	for id in _ids():
		ears.heard.clear()
		var r := await _open(id, {"view": "3d"})
		r.set_process(false)
		var v = r.view3d
		for kind: String in ["light", "archer", "heavy", "light", "boss"]:
			r._spawn(kind, r.player.position + Vector2(200, 60))
			r.enemies.back().spawn_t = 0.0
		await _frames(r, 12)
		loc.lang = "en" if lang == "vi" else "vi"
		await _frames(r, 6)
		root.size = Vector2i(820, 1180)
		await _frames(r, 4)
		root.size = Vector2i(844, 390)
		await _frames(r, 4)
		r._open_pause()
		await _frames(r, 4)
		if r._pause_back.is_valid():
			r._pause_back.call()
		save.d["low_fx"] = true
		save.d["reduce_motion"] = true
		save.d["pal_mode"] = "deuteranopia"
		v._low_wait = 0.0
		await _frames(r, 6)
		r.set_coop(true)
		await _frames(r, 12)
		r.set_coop(false)
		await _frames(r, 4)
		save.d["low_fx"] = false
		save.d["reduce_motion"] = false
		save.d["pal_mode"] = "default"
		for e in r.enemies.duplicate():
			if is_instance_valid(e) and r.state == "play":
				r._kill(e)
		await _frames(r, 20)
		if v.canvas != root.get_visible_rect().size:
			errs.append("%s: the picture is %s in a window of %s" % [id, v.canvas, root.get_visible_rect().size])
		r._end_run(false)
		await _frames(r, 10)
		await _close(r)
		loc.lang = lang
		root.size = size
		if root.msaa_3d != Viewport.MSAA_DISABLED or root.scaling_3d_scale != 1.0:
			errs.append("%s: the window keeps smoothing or scale" % id)
		for h in ears.heard.slice(0, 5):
			errs.append("%s: %s" % [id, h])


## Out of it while it is still being built and right after: the next battle, in 2D, has nothing of it.
func test_leave(errs: Array) -> void:
	ears.heard.clear()
	var nodes := 0
	for n: int in [1, 4, 12, 30]:
		var r: Node = load("res://src/game/run.gd").new()
		r.set("args", {"episode": "ep20_taysonraygam", "no_brief": true, "helper_asked": true, "view": "3d"})
		r.staged = true
		root.add_child(r)
		for i in n:
			await process_frame
		await _close(r)
		nodes = root.get_child_count()
	var flat := await _open("ep20_taysonraygam")
	if flat.view3d != null or not flat.visible or flat.hitfx.sink != null or flat.player.in_3d or root.get_camera_3d() != null:
		errs.append("something of the 3D battle is left in the next one")
	await _close(flat)
	var night := await _open("ep23b_1930", {"view": "3d"})   # dark blue mist on the models they all share
	await _frames(night, 2)
	await _close(night)
	var mat: ShaderMaterial = load("res://src/view3d/mesh_kit.gd").material()
	if mat.get_shader_parameter("mist") != null or mat.get_shader_parameter("lamps") != 0 or (mat.get_shader_parameter("fog_ring") as Vector4).w != 0.0:
		errs.append("the night of 1930 is left on the models: mist %s" % mat.get_shader_parameter("mist"))
	for h in ears.heard.slice(0, 5):
		errs.append(h)
