extends SceneTree
## Headless tests of the 3D scenes of all battles: src/data/view3d/<battle>.json (scenes.gd), what stands round the fighters
## (extras.gd) and the connectors of the rules (src/view3d/rules/). Every battle opens, runs and closes in 3D without a script
## error, draws everybody and builds no model in mid-fight; a sample of them goes the same way with 3D on and off.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/view3d_scenes_tests.gd --quit-after 90000
## Only some:  EPS=ep08,ep20 bash tools/godot.sh ...

const SAMPLE: Array[String] = ["ep08_khuc", "ep20_taysonraygam", "ep02_aduongvuong"]

var Scenes: GDScript
var Models: GDScript
var Extras: GDScript
var data: Node
var ears: Ears
var _pass := 0
var _fail := 0


## Hears what goes wrong in a script while a battle runs; warnings about missing models are counted by models.gd.
class Ears extends Logger:
	var heard: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _trace: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			heard.append("%s:%d %s" % [file.get_file(), line, rationale if rationale != "" else code])


func _initialize() -> void:
	await process_frame
	Scenes = load("res://src/view3d/scenes.gd")
	Models = load("res://src/view3d/models.gd")
	Extras = load("res://src/view3d/extras.gd")
	data = root.get_node("Data")
	ears = Ears.new()
	OS.add_logger(ears)
	var save: Node = root.get_node("Save")
	var before := JSON.stringify(save.d)
	save.d["done"] = {}   # a save with battles won brings companions, whose greeting needs the main scene
	for t: Callable in [test_files, test_connectors, test_address, test_no_rule, test_all, test_same]:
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


func _open(id: String, view := "3d", more := {}) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	var a := {"episode": id, "no_brief": true, "helper_asked": true}
	if view != "":
		a["view"] = view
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
	r.set_process(false)
	return r


func _close(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	for i in 2:
		await process_frame


## A file for each battle, with nothing in it that the reader does not know.
func test_files(errs: Array) -> void:
	var lacking := {}
	for ep: Dictionary in data.episodes:
		var id := str(ep["id"])
		if not FileAccess.file_exists(Scenes.path(id)):
			errs.append("no %s" % Scenes.path(id))
			continue
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(Scenes.path(id)))
		if not raw is Dictionary:
			errs.append("%s does not parse" % id)
			continue
		for key: String in raw:
			if not Scenes.KEYS.has(key):
				errs.append("%s: unknown key '%s'" % [id, key])
		if raw.has("end") and not Scenes.ENDS.has(str(raw["end"])):
			errs.append("%s: end '%s'" % [id, raw["end"]])
		for p: Dictionary in raw.get("props", []):
			if not p.has("m") or not p.get("at", null) is Array or (p["at"] as Array).size() != 2:
				errs.append("%s: a prop needs m and at [x, y]: %s" % [id, p])
			elif not Models.has(str(p["m"]).get_slice("/", 0), int(str(p["m"]).get_slice("/", 1))):
				lacking[str(p["m"])] = id
		for kind: String in raw.get("cast", {}):
			var e: Variant = raw["cast"][kind]
			for m: String in ([str(e)] if e is String else [str(e.get("m", "")), str(e.get("boat", "")), str(e.get("ride", ""))]):
				if m != "" and not Models.has(m.get_slice("/", 0), maxi(0, int(m.get_slice("/", 1)))):
					lacking[m] = id
	print("      models still missing (grey blocks): %s" % [lacking])


## A connector is named like the rule, compiles, and its functions take what extras.gd gives them.
func test_connectors(errs: Array) -> void:
	var rules := {}
	for ep: Dictionary in data.episodes:
		rules[str((ep.get("mode", {}) as Dictionary).get("rule", ""))] = true
		rules[str(Scenes.of(str(ep["id"])).get("rule", ""))] = true
	var takes := {"cast": 1, "still": 1, "step": 4, "marks": 2, "words": 1, "edges": 1, "key": 1}
	var n := 0
	for f: String in ResourceLoader.list_directory("res://src/view3d/rules"):
		if not f.ends_with(".gd"):
			continue
		n += 1
		if not rules.has(f.get_basename()):
			errs.append("%s: no battle has this rule" % f)
		var s: GDScript = load("res://src/view3d/rules/" + f)
		if s == null or not s.can_instantiate():
			errs.append("%s does not compile" % f)
			continue
		for m: Dictionary in s.get_script_method_list():
			if takes.has(m["name"]) and (m["args"] as Array).size() != takes[m["name"]]:
				errs.append("%s: %s() takes %d" % [f, m["name"], takes[m["name"]]])
	print("      %d connectors, %d rules" % [n, rules.size()])


## play/?3d=1&ep=...
func test_address(errs: Array) -> void:
	var main: GDScript = load("res://src/main.gd")
	var want := {"ep08": "ep08_khuc", "ep08_khuc": "ep08_khuc", "ep04b": "ep04b_champa", "": "ep11_bachdang938", "ep99": "ep11_bachdang938", "<x>": "ep11_bachdang938"}
	for q: String in want:
		if main.battle_3d(q) != want[q]:
			errs.append("ep=%s gives %s" % [q, main.battle_3d(q)])


## The short battle has no rule: its connector must stay out.
func test_no_rule(errs: Array) -> void:
	ears.heard.clear()
	var r := await _open("ep20_taysonraygam", "3d", {"short": true, "bot": true})
	if r.rule == null and r.view3d.extras.link != null:
		errs.append("a connector without its rule")
	r.rule = null
	r.view3d.extras.link = Extras.connector(r)
	for i in 10:
		r._process(1.0 / 30.0)
		await process_frame
	if r.view3d.extras.link != null:
		errs.append("connector() gives one without a rule")
	await _close(r)
	for h in ears.heard:
		errs.append(h)


func test_all(errs: Array) -> void:
	var only := OS.get_environment("EPS").split(",", false)
	var grey := {}
	for ep: Dictionary in data.episodes:
		var id := str(ep["id"])
		if not only.is_empty() and not only.has(id.get_slice("_", 0)):
			continue
		ears.heard.clear()
		Models.missing.clear()
		var r := await _open(id, "3d", {"bot": true})
		if r.view3d == null:
			errs.append("%s: no 3D view" % id)
			await _close(r)
			continue
		for kind: String in ["light", "archer", "heavy", "boss"]:
			r._spawn(kind, r.player.position + Vector2(220, 60))
			r.enemies.back().spawn_t = 0.0
		for i in 45:
			r._process(1.0 / 30.0)
			r.view3d._process(1.0 / 30.0)
			if i % 3 == 0:
				await process_frame
		var v = r.view3d
		for u in r.layer_units.get_children():
			if not "tex_h" in u or u.is_queued_for_deletion() or u.hp <= 0.0 or u.team == 1 and not r.enemies.has(u) or u.fog_alpha <= 0.31:   # unseen in the fog, 2D too
				continue
			var a = v.actors.get(u.get_instance_id())
			if a == null:
				errs.append("%s: a %s is not drawn (%s, hp %.0f)" % [id, u.kind, u.position, u.hp])
			elif a.top < 1.0 or a.top > 16.0 or a.size <= 0.0 or is_nan(a.size):
				errs.append("%s: %s (%s) has its bar %.1f m up, size %.2f" % [id, a.kind, a.key, a.top, a.size])
		for e in r.enemies.duplicate():
			if is_instance_valid(e):
				r._remove_enemy(e, true)
		for i in 12:
			v._process(0.35)
		if not v.built_late.is_empty():
			errs.append("%s: built in mid-fight: %s" % [id, v.built_late])
		for m: String in Models.missing:
			grey[m] = true
		await _close(r)
		for h in ears.heard.slice(0, 4):
			errs.append("%s: %s" % [id, h])
	print("      grey blocks: %s" % [grey.keys()])


## The same seed gives the same battle with the view on and off (as tests/view3d_tests.gd does for 938). The paths of the 2D
## rules look at the clock on the wall (terrain.gd, 1.5 s), so on a busy machine now and then a 2D battle differs from another
## 2D one: a difference counts when it is there three times running.
## SAME=ep13_lehoan981,... compares these battles instead of the sample.
func test_same(errs: Array) -> void:
	var asked := OS.get_environment("SAME").split(",", false)
	for id: String in (asked if not asked.is_empty() else PackedStringArray(SAMPLE)):
		await _record(id, "", 60)   # the first battle of a session differs a little from all later ones: not counted
		var found := ""
		for again in 3:
			found = _difference(await _record(id, "", 450), await _record(id, "3d", 450))
			if found == "":
				break
			print("      %s, try %d: %s" % [id, again + 1, found])
		if found != "":
			errs.append("%s %s" % [id, found])


func _difference(a: Array, b: Array) -> String:
	if a.size() < 5 or a.size() != b.size():
		return "%d records against %d" % [a.size(), b.size()]
	for i in a.size():
		if a[i] != b[i]:
			return "second %d differs:\n      2D %s\n      3D %s" % [i, a[i], b[i]]
	return ""


func _record(id: String, view: String, steps: int) -> Array:
	var sfx: Node = root.get_node("Sfx")   # a starting sound draws from the same luck, by the clock on the wall
	var pool: Array = sfx._pool.duplicate()
	sfx._pool.clear()
	seed(938)
	var r := await _open(id, view, {"bot": true, "difficulty": "normal"})
	r.layer_units.process_mode = Node.PROCESS_MODE_DISABLED
	r.layer_proj.process_mode = Node.PROCESS_MODE_DISABLED
	seed(939)
	r.line_hp = 99   # ep15: eight rafts at once would end it in four seconds; they start on their own bank
	for i in 8:
		r._spawn(["light", "archer", "light", "heavy"][i % 4], r.player.position + Vector2(220 + 30 * i, -120 + 35 * i) if not r.line_rule else Vector2(260 + 100 * i, 110))
		r.enemies.back().spawn_t = 0.0
	var out := []
	var dt := 1.0 / 30.0
	for i in steps:
		seed(938 + i)
		r.terrain.flows.clear()
		r._process(dt)
		if r.state != "play":
			break
		for u in r.layer_units.get_children():
			if "tex_h" in u:
				u._process(dt)
		for p in r.layer_proj.get_children():
			if not p.is_queued_for_deletion():
				p._process(dt)
		if r.view3d != null:
			r.view3d._process(dt)
		if i % 3 == 0:
			await process_frame
		if i % 30 == 0:
			var line := "%s %s hp %.1f kills %d me %s" % [r.state, r.phase, r.player.hp, r.kills, r.player.position.snapped(Vector2(0.1, 0.1))]
			for e in r.enemies:
				line += " %s%s/%.1f" % [e.kind[0], e.position.snapped(Vector2(0.1, 0.1)), e.hp]
			out.append(line)
	await _close(r)
	sfx._pool.assign(pool)
	return out
