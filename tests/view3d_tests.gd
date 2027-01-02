extends SceneTree
## Headless tests of the 3D view (src/view3d): the map between battle pixels, metres and the screen; the mouse; the
## models; a battle opens, plays and closes in 3D without an error; the rules give the same battle with the view on
## and off; nothing of it is there when the flag is off.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/view3d_tests.gd --quit-after 6000

const EP11 := "ep11_bachdang938"
const SIZE := Vector2(1280, 720)

var Coords: GDScript
var Models: GDScript
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	Coords = load("res://src/view3d/coords.gd")
	Models = load("res://src/view3d/models.gd")
	var save: Node = root.get_node("Save")
	var before := JSON.stringify(save.d)
	for t: Callable in [test_pace, test_round_trip, test_camera_agrees, test_heading, test_models, test_mesh_faces_out, test_ships_break, test_off, test_opens, test_banks, test_water,
			test_aim, test_camera_keeps_map, test_unit_falls, test_land_battle, test_closes, test_same_battle, test_card, test_entries, test_sweep, test_moments, test_default, test_trial]:
		var errs: Array = []
		await t.call(errs)
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	save.d = JSON.parse_string(before)
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _make_run(episode: String, view := "3d", more := {}) -> Node:
	var r: Node = load("res://src/game/run.gd").new()
	var a := {"episode": episode, "no_brief": true, "helper_asked": true}
	if view != "":
		a["view"] = view
	a.merge(more)
	r.set("args", a)
	root.add_child(r)
	for i in 2:
		await process_frame
	r.state = "play"
	r.tut = -1
	r.set_process(false)
	r.learn = false
	return r


func _free(r: Node) -> void:
	Engine.time_scale = 1.0
	r.queue_free()
	for i in 2:
		await process_frame


func _enemy(r: Node, kind: String, at: Vector2) -> Node:
	r._spawn(kind, at)
	var e: Node = r.enemies.back()
	e.position = at
	e.spawn_t = 0.0
	return e


func test_round_trip(errs: Array) -> void:
	for p: Vector2 in [Vector2.ZERO, Vector2(1280, 720), Vector2(333, 77)]:
		if Coords.to2(Coords.to3(p, 3.0)).distance_to(p) > 0.01:
			errs.append("px -> m -> px moved %s" % p)
	for aspect: Vector2 in [SIZE, Vector2(1560, 720), Vector2(960, 720)]:
		for d: float in [Coords.DIST, Coords.DIST_TOUCH]:
			var cam: Transform3D = Coords.camera_at(Vector3(64, 0, 36), d)
			for at: Vector2 in [Vector2(10, 10), aspect * 0.5, aspect - Vector2(5, 5), Vector2(aspect.x * 0.8, 200)]:
				for y: float in [-1.2, 0.0, 2.2]:
					var g: Vector2 = Coords.ground(cam, aspect, at, y)
					var back: Vector2 = Coords.project(cam, aspect, Coords.to3(g, y))
					if back.distance_to(at) > 0.05:
						errs.append("screen %s on height %.1f came back as %s" % [at, y, back])
	# straight keys: east is right, north is up, and the middle stays in the middle
	var c: Transform3D = Coords.camera_at(Coords.to3(Vector2(640, 360)))
	var mid: Vector2 = Coords.project(c, SIZE, Coords.to3(Vector2(640, 360)))
	var east: Vector2 = Coords.project(c, SIZE, Coords.to3(Vector2(740, 360)))
	var north: Vector2 = Coords.project(c, SIZE, Coords.to3(Vector2(640, 260)))
	if mid.distance_to(SIZE * 0.5) > 0.05 or absf(east.y - mid.y) > 0.01 or east.x <= mid.x or absf(north.x - mid.x) > 0.01 or north.y >= mid.y:
		errs.append("the picture is turned: %s %s %s" % [mid, east, north])


func test_camera_agrees(errs: Array) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(SIZE)
	root.add_child(v)
	var cam := Camera3D.new()
	cam.fov = rad_to_deg(Coords.FOV)
	v.add_child(cam)
	cam.transform = Coords.camera_at(Vector3(50, 0, 30))
	cam.make_current()
	await process_frame
	for p: Vector3 in [Vector3(50, 0, 30), Vector3(20, 2, 10), Vector3(85, -1, 55)]:
		var a: Vector2 = cam.unproject_position(p)
		var b: Vector2 = Coords.project(cam.transform, SIZE, p)
		if a.distance_to(b) > 0.1:
			errs.append("Camera3D says %s, coords.gd says %s" % [a, b])
	v.queue_free()


func test_heading(errs: Array) -> void:
	for h: float in [0.0, PI * 0.5, PI, -2.0]:
		var fwd: Vector3 = Basis(Vector3.UP, Coords.yaw(h)) * Vector3.FORWARD
		if Vector2(fwd.x, fwd.z).distance_to(Vector2.from_angle(h)) > 0.001:
			errs.append("heading %.2f points at %s" % [h, fwd])


func test_models(errs: Array) -> void:
	Models.clear()
	var t0 := Time.get_ticks_usec()
	var sum := 0
	for id: String in Models.LIST:
		var file: GDScript = Models.file(id)
		for v in file.VARIANTS:
			var m: ArrayMesh = Models.mesh(id, v)
			var n: int = Models.tris(id, v)
			sum += n
			if m.get_surface_count() != 1:
				errs.append("%s/%d is %d surfaces, one is allowed" % [id, v, m.get_surface_count()])
			if n > file.TRIS:
				errs.append("%s/%d has %d triangles, budget %d" % [id, v, n, file.TRIS])
			if id != "drum_flag" or v == 0:   # its banners have a size of their own
				var full: Vector3 = file.SIZE_FLAG if id == "big_ship" and v % 2 == 1 else file.SIZE
				var got := m.get_aabb().size
				if got.z > full.z * 1.3:   # only the length: SIZE leaves out oars, weapons and the crew
					errs.append("%s/%d is %.1f m long, SIZE says %.1f" % [id, v, got.z, full.z])
			if m != Models.mesh(id, v):
				errs.append("%s/%d is not cached" % [id, v])
	print("      all models: %d triangles in %.0f ms" % [sum, (Time.get_ticks_usec() - t0) / 1000.0])
	# the same every time
	var a: PackedVector3Array = Models.mesh("tree", 0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	Models.clear()
	if a != Models.mesh("tree", 0).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		errs.append("a model came out different the second time")


## Every face of a closed solid looks outwards, mirrored or not.
func test_mesh_faces_out(errs: Array) -> void:
	var Kit: GDScript = load("res://src/view3d/mesh_kit.gd")
	for flip: bool in [false, true]:
		for shape: Callable in [func(k): k.box(Vector3(2, 1, 3)), func(k): k.box(Vector3(2, 1, 3), Vector3.ZERO, 0.2), func(k): k.ball(1.0), func(k): k.cone(1.0, 2.0, Vector3(0, -1, 0)),
				func(k): k.beam(Vector3(-1, -1, 0), Vector3(1, 1, 0), 0.3, 0.2), func(k): k.tube(PackedVector3Array([Vector3(0, -1, 0), Vector3(0, 1, 0)]), 0.4)]:
			var k = Kit.new()
			if flip:
				k.xf = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
			shape.call(k)
			var arr: Array = k.commit().surface_get_arrays(0)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in range(0, k.tris * 3, 3):
				var mid := (v[i] + v[i + 1] + v[i + 2]) / 3.0
				if mid.length() > 0.05 and n[i].dot(mid) < -0.001:
					errs.append("a face looks inwards (mirrored %s)" % flip)
					break


## The shader breaks a beaten ship open at z = 0: no face of its hull may reach across, or it would stretch like a rag.
func test_ships_break(errs: Array) -> void:
	for id: String in ["big_ship", "small_ship", "light_boat"]:
		for variant in 2:
			var a: Array = Models.mesh(id, variant).surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var what: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
			var pivot: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1]
			for i in range(0, idx.size(), 3):
				var n := idx[i]
				var part := int(what[n * 4 + 3] + 0.5) % 100
				if part in [0, 10, 11] and not (part >= 10 and pivot[n * 4 + 1] > 4.0) \
						and minf(v[n].z, minf(v[idx[i + 1]].z, v[idx[i + 2]].z)) < 0.0 and maxf(v[n].z, maxf(v[idx[i + 1]].z, v[idx[i + 2]].z)) >= 0.0:
					errs.append("%s/%d: a face of part %d crosses the middle near %s" % [id, variant, part, v[n]])
					break


func test_off(errs: Array) -> void:
	var r := await _make_run(EP11, "")
	if r.view3d != null or not r.visible or r.hitfx.sink != null or r.player.in_3d:
		errs.append("something of the 3D view is there without the flag")
	if root.msaa_3d != Viewport.MSAA_DISABLED:
		errs.append("msaa was switched on")
	r.hitfx.cut(Vector2(300, 300), Vector2.RIGHT, Color.WHITE)
	if not r.hitfx.active():
		errs.append("the 2D marks are gone")
	await _free(r)


func test_opens(errs: Array) -> void:
	var r := await _make_run(EP11)
	if r.view3d == null or r.visible:
		errs.append("no 3D view, or the 2D world is still painted")
		return
	if not r.player.in_3d or r.hitfx.sink == null:
		errs.append("units or hit marks still draw in 2D")
	for k: String in ["light", "archer", "heavy"]:
		for i in 4:
			_enemy(r, k, Vector2(700 + 60 * i, 250 + 60 * i))
	r.zero_in.at = Vector2(600, 300)
	r.zero_in._from = Vector2(900, 300)
	r.zero_in.wind_max = 1.0
	r.zero_in.wind_t = 0.5
	r._drop_scroll(Vector2(500, 300))
	r.drops.items.append({"p": Vector2(520, 320), "kind": "drum", "t": 0.5, "v": 0.0})
	r.enemies[0].wind_t = 0.4
	r.enemies[0].wind_max = 0.5
	r.enemies[0].wind_kind = "archer"
	r.enemies[0].aim_at = Vector2(500, 300)
	r.enemies[1].hp = 5.0
	r.phase = "prep"
	r._place_stake()
	r.hitfx.cut(Vector2(300, 300), Vector2.RIGHT, Color.WHITE, 5)
	r.hitfx.star(Vector2(300, 300))
	r.hitfx.blot(Vector2(300, 300))
	r.hitfx.ring(Vector2(300, 300), 10, 40)
	for i in 30:
		r._process(1.0 / 60.0)
		await process_frame
	var v = r.view3d
	if v.batches["small_ship/0"].count < 4 or v.batches["light_boat/0"].count != 1 or v.batches["hero/0"].count != 1:
		errs.append("units are missing: %d boats" % v.batches["small_ship/0"].count)
	if v.batches["stake/0"].count != 1 + v.land_.pile.size() or v.batches["projectile/3"].count != 3 or v.batches["drop/0"].count != 1:
		errs.append("a stake, the stones or the drum is missing")
	if v.ground.renders == 0:
		errs.append("the warning circle was never painted")
	await _free(r)


## The edge of the water on the picture is the edge of the rules, at every tide.
func test_banks(errs: Array) -> void:
	var r := await _make_run(EP11)
	for tide: float in [0.1, 0.4, 0.7, 0.95]:
		r.tide = tide
		r.view3d.water.step(r, 0.0)
		for x: float in [0.0, 400.0, 1111.0]:
			var top: float = r._bank_top() + sin(x * 0.02 + 1.0) * 8.0 + sin(x * 0.05) * 4.0
			var low: float = r._bank_bot() - sin(x * 0.021) * 8.0 - sin(x * 0.047 + 2.0) * 4.0
			for y: float in [top, low]:
				if absf(r.view3d.land_.height(Vector2(x, y)) - r.view3d.water.level) > 0.01:
					errs.append("tide %.2f: ground %.2f, water %.2f at %s" % [tide, r.view3d.land_.height(Vector2(x, y)), r.view3d.water.level, Vector2(x, y)])
	if absf(r.view3d.water.height_of(r.STAKE_LINE, r.STAKE_LINE)) > 0.001:
		errs.append("the stakes do not vanish at the stake line")
	await _free(r)


## Falling water runs out to sea, leaves the banks wet above it, and bares the tips only near the line of the rules.
func test_water(errs: Array) -> void:
	var r := await _make_run(EP11)
	var w = r.view3d.water
	r.tide = 0.95
	w.step(r, 0.1)
	for i in 50:
		r.tide -= 0.01
		w.step(r, 0.1)
	if w.race > -0.5 or w.wet < w.level + 1.0:
		errs.append("the ebb does not show: race %.2f, level %.2f, wet to %.2f" % [w.race, w.level, w.wet])
	var bare: float = r.STAKE_LINE + load("res://src/view3d/models/stake.gd").TIP / w.RANGE
	if bare < r.STAKE_LINE or bare > 0.7:
		errs.append("the stakes come out of the water at tide %.2f" % bare)
	if w.mesh.get_surface_count() != 1:
		errs.append("the water is more than one draw call")
	await _free(r)


func test_aim(errs: Array) -> void:
	var r := await _make_run(EP11)
	var v = r.view3d
	v.canvas = SIZE
	r.tide = 0.9
	v.level = v.water.height_of(0.9, 0.4)
	var e := _enemy(r, "heavy", Vector2(800, 300))
	var at: Vector2 = v.to_screen(e.position, 2.0)
	if v.aim_at(at) != e.position:
		errs.append("the pointer on a ship does not aim at it")
	if v.aim_at(at + Vector2(12, -10)) != e.position:
		errs.append("... nor a little beside its middle")
	# elsewhere: a shot along the aimed line passes under the pointer
	for spot: Vector2 in [Vector2(300, 200), Vector2(900, 600), Vector2(1200, 150)]:
		var goal: Vector2 = v.aim_at(spot)
		var seen: Vector2 = Coords.project(v.eye, SIZE, Coords.to3(goal, v.level + v.FLY))
		if seen.distance_to(spot) > 0.1:
			errs.append("aimed at %s, the shot flies through %s" % [spot, seen])
	await _free(r)


func test_camera_keeps_map(errs: Array) -> void:
	var r := await _make_run(EP11)
	var v = r.view3d
	for p: Vector2 in [Vector2(20, 100), Vector2(1260, 620), Vector2(640, 360)]:
		r.player.position = p
		r.cam.position = p
		v._look(100.0)
		var at: Vector2 = v.to_screen(p)
		if not Rect2(Vector2(20, 60), v.canvas - Vector2(40, 90)).has_point(at):
			errs.append("the hero at %s is at %s of %s" % [p, at, v.canvas])
	await _free(r)


func test_unit_falls(errs: Array) -> void:
	var r := await _make_run(EP11)
	var e := _enemy(r, "light", Vector2(700, 300))
	var gone := _enemy(r, "light", Vector2(760, 300))
	r._process(1.0 / 60.0)
	await process_frame
	await process_frame
	r._kill(e)
	r._remove_enemy(gone, false)
	if r.view3d.fallen.size() != 1:
		errs.append("%d wrecks, the killed boat alone should sink" % r.view3d.fallen.size())
	for i in 200:
		r.view3d._process(0.05)
	if not r.view3d.fallen.is_empty():
		errs.append("the wreck never goes away")
	await _free(r)


## Later every battle can use the view: a land battle and a big river must at least open and run.
func test_land_battle(errs: Array) -> void:
	for id: String in ["ep02_aduongvuong", "ep17_bachdang1288"]:
		if root.get_node("Data").episode(id).is_empty():
			errs.append("no episode " + id)
			continue
		var r := await _make_run(id)
		for k: String in ["light", "archer", "heavy"]:
			_enemy(r, k, r.player.position + Vector2(200, 0))
		for i in 10:
			r._process(1.0 / 60.0)
			await process_frame
		if r.view3d.actors.is_empty():
			errs.append(id + ": nobody was drawn")
		await _free(r)


func test_closes(errs: Array) -> void:
	var r := await _make_run(EP11)
	await _free(r)
	if root.msaa_3d != Viewport.MSAA_DISABLED or root.scaling_3d_scale != 1.0:
		errs.append("the window keeps the settings of the 3D view")
	if root.get_camera_3d() != null:
		errs.append("a 3D camera is left behind")


## Thirty seconds of the bot with the same luck: every unit at the same place, with the view and without.
func test_same_battle(errs: Array) -> void:
	await _record("")   # the first battle of a session differs a little from all later ones (what is loaded when): not counted
	var a := await _record("")
	var b := await _record("3d")
	if a.size() != b.size():
		errs.append("%d records against %d" % [a.size(), b.size()])
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			errs.append("second %d differs:\n      2D %s\n      3D %s" % [i, a[i], b[i]])
			break
	print("      last record: %s" % a[-1])


func _record(view: String) -> Array:
	# a sound that starts draws from the same luck, and whether it starts hangs on the clock on the wall: no sounds here
	var sfx: Node = root.get_node("Sfx")
	var pool: Array = sfx._pool.duplicate()
	sfx._pool.clear()
	seed(938)
	var r := await _make_run(EP11, view, {"bot": true, "difficulty": "normal"})
	r.layer_units.process_mode = Node.PROCESS_MODE_DISABLED
	r.layer_proj.process_mode = Node.PROCESS_MODE_DISABLED
	seed(939)   # the frames that opened it may have drawn from the same luck, more or less of it by the clock on the wall
	for i in 9:   # a full field from the start
		_enemy(r, ["light", "archer", "light", "heavy"][i % 4], Vector2(820 + 45 * i, 200 + 37 * i))
	var out := []
	var dt := 1.0 / 30.0
	for i in 900:
		seed(938 + i)
		r.terrain.flows.clear()   # a path is kept 1.5 s by the clock on the wall, so two runs of one battle, 2D too, may part
		r._process(dt)
		if r.state != "play":
			break
		for u in r.layer_units.get_children():
			if "tex_h" in u:   # a unit (naming the class here would compile it before the autoloads)
				u._process(dt)
		for p in r.layer_proj.get_children():
			if not p.is_queued_for_deletion():
				p._process(dt)
		if r.view3d != null:
			r.view3d._process(dt)
		if i % 3 == 0:
			await process_frame   # freed nodes really go
		if i % 30 == 0:
			var line := "%s %s hp %.1f tide %.3f kills %d me %s" % [r.state, r.phase, r.player.hp, r.tide, r.kills, r.player.position.snapped(Vector2(0.1, 0.1))]
			for e in r.enemies:
				line += " %s%s/%.1f" % [e.kind[0], e.position.snapped(Vector2(0.1, 0.1)), e.hp]
			out.append(line)
	await _free(r)
	sfx._pool.assign(pool)
	return out


## The card of an open battle has a button for the other picture, a locked one a trial, in both languages.
func test_card(errs: Array) -> void:
	var save: Node = root.get_node("Save")
	var data: Node = root.get_node("Data")
	var loc: Node = root.get_node("Loc")
	var lang: String = loc.lang
	for l: String in ["vi", "en"]:
		loc.lang = l
		for open_ in [false, true]:
			save.set_v("unlock_all", open_)
			var t: Control = load("res://src/ui/timeline.gd").new()
			t.size = SIZE
			root.add_child(t)
			for i in 3:
				await process_frame
			for ep: Dictionary in data.episodes:
				if str(ep["id"]) in [EP11, str(data.episodes[0]["id"])]:
					t._select(ep)
					for i in 3:
						await process_frame
					var b := t.find_child("OtherView" if data.is_unlocked(ep) else "TryIt", true, false) as Button
					if (b != null) != load("res://src/view3d/scenes.gd").ready(str(ep["id"])):
						errs.append("%s, unlocked %s: button %s" % [ep["id"], open_, b])
					elif b != null and not Rect2(Vector2.ZERO, SIZE).encloses(b.get_global_rect()):
						errs.append("%s, unlocked %s: button at %s" % [l, open_, b.get_global_rect()])
			t.queue_free()
			await process_frame
	loc.lang = lang
	save.set_v("unlock_all", false)   # or a companion joins in the next tests, whose greeting needs the main scene


func test_entries(errs: Array) -> void:
	var Main: GDScript = load("res://src/main.gd")
	if not Main.wants_3d("1") or Main.wants_3d("") or Main.wants_3d("0"):
		errs.append("?3d=1")
	if not Main.SCENES.has("model_room"):
		errs.append("no model room")
	var room: Node = load("res://src/view3d/model_room.gd").new()
	room.args = {"model": "big_ship/1", "act": "row"}
	root.add_child(room)
	await process_frame
	room.at = -1
	room._fill()
	await process_frame
	room.queue_free()
	await process_frame


## Which picture a battle opens in when nobody says so.
func test_default(errs: Array) -> void:
	var P: GDScript = load("res://src/core/view_pref.gd")
	for c: Array in [[{}, "3d"], [{"low_fx": true}, ""], [{"low_fx": true, "battle_3d": true}, "3d"], [{"battle_3d": false}, ""], [{"battle_3d": 7}, "3d"]]:
		var got := str(P.named({"episode": EP11}, c[0]).get("view", ""))
		if got != c[1]:
			errs.append("%s opens '%s', not '%s'" % [c[0], got, c[1]])
	if P.named({"episode": EP11, "view": "2d"}, {})["view"] != "2d" or P.named({"episode": "nope"}, {}).has("view"):
		errs.append("a named picture or a battle without a scene")
	var r := await _make_run(EP11, "3d")   # 3D is no trial by itself: a win counts
	if r.trial:
		errs.append("a battle in 3D by default is taken for a trial")
	await _free(r)


## A look at a battle whose card is locked: a win there opens nothing, its results lead into the story.
func test_trial(errs: Array) -> void:
	var save: Node = root.get_node("Save")
	var data: Node = root.get_node("Data")
	var was: Dictionary = save.d.duplicate(true)
	save.set_v("unlock_all", false)
	save.d["done"] = {}
	save.d["stars"] = {}
	for open_: bool in [false, true]:
		if open_:
			for ep: Dictionary in data.episodes:
				if str(ep["id"]) == EP11:
					break
				save.d["done"][str(ep["id"])] = true
		var r := await _make_run(EP11, "3d", {"trial": true})
		if r.trial == open_:
			errs.append("unlocked %s, trial %s" % [open_, r.trial])
		var count := (save.d["done"] as Dictionary).size()
		r._end_run(true)
		if (save.d["done"] as Dictionary).size() - count != (1 if open_ else 0):
			errs.append("unlocked %s: %d lessons done after the win, %d before" % [open_, (save.d["done"] as Dictionary).size(), count])
		await _free(r)
	save.d["done"] = {}
	for win: bool in [true, false]:
		var p: Control = load("res://src/ui/results.gd").new()
		p.args = {"episode": EP11, "win": win, "stars": 2, "quiz_total": 3, "quiz_right": 2, "view": "3d", "trial": true, "difficulty": "normal"}
		p.size = SIZE
		root.add_child(p)
		for i in 3:
			await process_frame
		var loc: Node = root.get_node("Loc")
		if p._steps[0].text != loc.t("v3_go_story" if win else "btn_retry"):
			errs.append("trial, win %s: the main step is '%s'" % [win, p._steps[0].text])
		if p.find_child("Teaser", true, false) != null:
			errs.append("the results of a trial tell of the next lesson")
		p.queue_free()
		await process_frame
	save.d = was


func test_sweep(errs: Array) -> void:
	var r := await _make_run(EP11, "3d", {"sweep": true})
	var v = r.view3d
	r.state = "intro"
	v.sweep()
	v._process(0.1)
	if v._sweep < 0.0 or v.eye.basis.z.y > 0.3:
		errs.append("the opening does not begin low over the river")
	var ev := InputEventKey.new()
	ev.pressed = true
	v._process(0.3)
	v._input(ev)
	for i in 10:
		v._process(0.05)
	if v._sweep >= 0.0:
		errs.append("a key does not hurry the opening")
	v.sweep()
	for i in 60:
		v._process(0.05)
	if v._sweep >= 0.0 or absf(asin(v.eye.basis.z.y) - Coords.TILT) > 0.001:
		errs.append("the opening does not end in the camera of the fight")
	root.get_node("Save").set_v("reduce_motion", true)
	v.sweep()
	if v._sweep >= 0.0:
		errs.append("the opening runs under reduced motion")
	root.get_node("Save").set_v("reduce_motion", false)
	await _free(r)


## An impaled ship, the boss: the camera leans there, the hero stays in the picture; what is far off is not drawn; the
## sheet with the warnings lies flat under the fight.
func test_moments(errs: Array) -> void:
	var r := await _make_run(EP11)
	var v = r.view3d
	r.player.position = Vector2(500, 360)
	r.cam.position = r.player.position
	var e := _enemy(r, "heavy", Vector2(760, 360))
	for i in 5:
		v._process(0.1)
	e.stuck_t = 5.0
	v._process(0.016)
	if v._push.is_empty() or v.fx._b_n == 0:
		errs.append("nothing happens when a ship is impaled")
	v._process(0.4)
	if not Rect2(Vector2(40, 90), v.canvas - Vector2(80, 130)).has_point(v.to_screen(r.player.position)):
		errs.append("the hero left the picture: %s" % v.to_screen(r.player.position))
	for at: Vector2 in [Vector2(40, 60), Vector2(r.WW - 40, r.WH - 40), Vector2(40, r.WH - 40)]:   # however far the 2D camera lags
		r.player.position = at
		v._process(0.016)
		if not Rect2(v.canvas * Vector2(0.15, 0.19), v.canvas * Vector2(0.7, 0.62)).has_point(v.to_screen(at)):
			errs.append("the hero at %s left the picture: %s" % [at, v.to_screen(at)])
	r.player.position = Vector2(500, 360)
	for i in 5:
		v._process(0.1)
	var n: int = v.batches["big_ship/0"].count
	e.position = Vector2(3000, 360)
	v._process(0.016)
	if n != 1 or v.batches["big_ship/0"].count != 0:
		errs.append("drawn %d times in the picture and %d times far outside" % [n, v.batches["big_ship/0"].count])
	if v.ground.multimesh.get_instance_transform(0) != Transform3D():
		errs.append("the warnings have no size")
	await _free(r)


## pace.gd: a machine held up by its pixels gets there in the second battle, never by scaling in mid-fight; one held up
## by the rules keeps its pixels.
func test_pace(errs: Array) -> void:
	var Pace: GDScript = load("res://src/view3d/pace.gd")
	var cost := {   # milliseconds of a frame at each step, and of its scripts
		"fast": [func(_k: float, _s: int) -> float: return 16.7, 8.0],
		"edges": [func(_k: float, s: int) -> float: return 16.0 if s > 0 else 24.0, 8.0],
		"pixels": [func(k: float, s: int) -> float: return 6.0 + 30.0 * k * k + (6.0 if s == 0 else 0.0), 5.0],
		"rules": [func(k: float, _s: int) -> float: return 30.0 + k, 26.0],
		"hopeless": [func(k: float, _s: int) -> float: return 60.0 + 300.0 * k * k, 20.0]}
	var want := {"fast": [[0, false, false], [0, false, false]], "edges": [[1, false, false], [1, false, false]],
		"pixels": [[1, true, true], [4, true, false]], "rules": [[0, true, true], [0, true, true]], "hopeless": [[1, true, true], [4, true, true]]}
	for name_: String in cost:
		Pace._next = 0
		Pace._next_lean = false
		for battle in 2:
			var p = Pace.new()
			p.begin()
			p.scaled = Pace.SCALE[p.step] < 1.0
			var began: bool = p.scaled
			for i in 3000:
				var ms: float = cost[name_][0].call(Pace.SCALE[p.step], p.step)
				p.feed(0.5 if i % 400 == 399 else ms * 0.001, cost[name_][1] * 0.001)   # now and then a hitch
				if Pace.SCALE[p.step] < 1.0 and not began:
					errs.append("%s: scaled in mid-fight" % name_)
					break
			if [p.step, p.lean, p.done] != want[name_][battle]:
				errs.append("%s, battle %d ends at step %d, lean %s, done %s" % [name_, battle + 1, p.step, p.lean, p.done])
	Pace._next = 0
	Pace._next_lean = false
