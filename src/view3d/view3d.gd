extends Node3D
## The 3D picture of a battle. run.gd simulates exactly as in 2D; this node looks at it once a frame and draws it: units,
## shots, water, stakes, drops, marks. It never changes a rule and never uses the global random numbers.
## Attached by run.gd when args.view == "3d". How it hangs together: docs/ui/18-ban-3d.md.
##   setup(run)            builds everything, a part a frame while the cover is up
##   sweep()               the opening: a low look down the river that rises to the hero; any key or tap hurries it
##   to_screen(p, up)      battle position -> canvas;   pointer()  what the mouse points at -> battle position
##   unit_left(e, killed)  run._remove_enemy: it sinks, falls or is simply gone

const Coords := preload("res://src/view3d/coords.gd")
const Pace := preload("res://src/view3d/pace.gd")
const Models := preload("res://src/view3d/models.gd")
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Batch := preload("res://src/view3d/batch.gd")
const Water := preload("res://src/view3d/world/water.gd")
const Land := preload("res://src/view3d/world/land.gd")
const Ground := preload("res://src/view3d/ground_canvas.gd")
const Labels := preload("res://src/view3d/labels.gd")
const Fx3D := preload("res://src/view3d/fx3d.gd")
const Access := preload("res://src/core/access.gd")
const Scenes := preload("res://src/view3d/scenes.gd")
const Extras := preload("res://src/view3d/extras.gd")
const Field := preload("res://src/view3d/world/field.gd")
const Light := preload("res://src/view3d/world/light.gd")
const Chart := preload("res://src/view3d/chart.gd")
const Life := preload("res://src/view3d/world/life.gd")
const Stake := preload("res://src/view3d/models/stake.gd")

enum { IDLE, WALK, ROW, AIM, STRIKE, HURT, FALL, WRECK, YIELD, LEAVE }   # INSTANCE_CUSTOM.y of toon.gdshader
const BLOW := 0.5           # seconds of a blow or a shot, with the way back (toon.gdshader, action 4)
const FLY := 1.6            # metres above the water or the ground at which shots fly and the mouse aims
const HUMAN := 1.8          # metres from sole to crown of a person model: life size, drawn Scenes.tall(u) high
const LAND_BACK := 1.17     # a land battle is wider: the camera stands so much farther off
const HERO_SIZE := 1.95     # on his boat; the others there:
const CHIEF_SIZE := 2.2
const MATE_SIZE := 1.6
const SWEEP := 2.5          # seconds of the opening look over the river (run.gd starts the first wave at 2.6)
const SWEEP_TILT := deg_to_rad(-3.5)     # low over the water, the sun on the sea in the picture
const SWEEP_TURN := deg_to_rad(-78.0)   # towards the sea, where they will come from
const SHOTS := {"bullet": "projectile/4", "sack": "projectile/5", "light": "projectile/6"}   # army.Shot.style
const SEE_THROUGH := 2.0    # added to the flash of toon.gdshader: this hull opens up where it hides the hero
const SINK := 2.2           # seconds a beaten ship takes to go down
const SIGHT := 3.2e6        # most 3D pixels drawn (edges are drawn twice as fine on top): beyond it the picture is scaled up
const SIGHT_LOW := 0.9e6
const PIECE_TRIS := 9000    # triangles of one kind of scenery drawn in one piece ...
const PIECE_SIDE := 48.0    # ... and metres from which such a piece is cut in two
const SHADOW_WATER := Color(0.04, 0.10, 0.18, 0.62)
const SHADOW_LAND := Color(0.09, 0.11, 0.18, 0.55)
const CAST := Color(0.07, 0.11, 0.20, 0.50)   # ... of a person: laid on the ground away from the sun
const HIS := Color("ffe488")       # shown as #ffc93c (flat.gdshader darkens what it is given): the ring under the hero, on an ink one: reads on sand, grass and water alike
const FOE := Color("d8331f")       # ... and under those against him, as it is seen
const FRIEND := Color("58c4a4")
const HEADS := {"light": 4.4, "archer": 4.4, "heavy": 6.6, "boss": 9.0, "player": 4.8}   # metres to the health bar


## What the picture remembers about one unit.
class Actor:
	var beat := 0.0        # of rowing / walking
	var yaw := 0.0
	var seed := 0.0
	var hit_t := 0.0       # since the last blow it took
	var blow_t := 9.0      # since it last struck or shot
	var drawn := false     # it had wound up for that: the blow starts where the aim ended
	var wound := false     # was winding up in the last frame
	var hp := 0.0
	var foam := 0.0        # how far the strokes of its wake have run ...
	var race := 0.0        # ... and how strong it is
	var held := false      # hung on a stake in the last frame
	var chew_t := 0.0      # until the stake tears at it again
	var hero := false
	var seen := 0          # the frame it was last there
	var shown := false     # in the picture, or nearly
	var tip := 0.0         # 0..1, how far it hangs on a stake
	var body: Batch        # where it is drawn
	var kind := ""         # its entry of `cast` in the scene file ...
	var spec := {}         # ... and what that says (scenes.gd spec)
	var key := ""          # the model it is: the boat, if it is in one
	var who := ""          # who stands on that boat or sits on that horse
	var at := Vector3.ZERO     # where on it, metres of the boat
	var afloat := false    # lies and rocks like a boat
	var top := 5.0         # metres to the health bar
	var size := 1.0
	var wide := 1.0        # half sizes of its shadow, metres
	var long := 1.0
	var worn: Array = []   # models of a thing that gets damaged, from whole to broken
	var faces := false     # a cloud with a face: it keeps it turned to us
	var turns := 0.0       # a whirl turns (radians a second) ...
	var rolls := 0.0       # ... a stone rolls: its radius
	var spun := 0.0
	var as_ := "person"    # of its spec, read every frame: what it is, its colour, which way a fort looks
	var tint := Color.WHITE
	var front := PI


var run
var canvas := Vector2(1280, 720)
var cam: Camera3D
var eye := Transform3D()       # the camera without the shake: all projections use it
var focus := Vector3.ZERO
var dist := Coords.DIST
var level := 0.0
var land_: Land
var water: Water
var ground: Ground
var labels: Labels
var fx: Fx3D
var batches := {}              # "model/variant" -> Batch
var scene := {}                # src/data/view3d/<episode>.json (scenes.gd)
var extras: Extras             # flags, people to rescue, words, the rule's own things
var _chart: Chart              # the painted ground of the small map
var light: Light               # the sun, and the shadows of what stands still
var life := Life.new()          # birds, butterflies, smoke, leaves at the corners
var field: Field               # rocks, walls, woods, roads of the rules
var water_level := NAN         # a rule connector may set it (a flood)
var built_late: Array[String] = []   # models that had to be built in mid-fight: should stay empty (tests)
var _ready_all := false
var actors := {}               # instance id -> Actor
var fallen: Array[Dictionary] = []   # {key, x (transform), t, boat, c (custom), tone}
var low := false
var _frame := 0
var _calm := false
var _low_wait := 0.0
var _msaa := Viewport.MSAA_DISABLED
var _port: Viewport
var _shots := 0
var _dash_was := false
var _inv := Transform3D()      # of eye, and pixels a metre away: every label asks for them
var _lens := 720.0
var _half := Vector2(640, 360)
var _even := true              # no hills: every foot is at `level`
var _now := 0.0                # seconds of this frame, for what sways
var _foe := Color.WHITE        # the colours of the sides in this frame
var _ally := Color.WHITE
var _bar_foe := Color.WHITE
var _bar_ally := Color.WHITE
var _shadow := Color.WHITE
var _lean_yaw := 0.0
var pace := Pace.new()         # eases the picture on a slow machine
var _paced := false
var _frame_at := 0             # microseconds
var _work_at := 0
var _work := 0.0               # seconds the scripts took in the last frame
var _push := {}                # a moment the camera leans towards: {at, t, life, k}
var _push_wait := 0.0
var _boss_was: Object = null
var _zoom := 1.0
var _lead := Vector2.ZERO      # towards where he strikes and where they come from (battle pixels)
var _far := 0.0                # how far off the enemies are that count, metres ...
var _mid := Vector2.ZERO       # ... and on which side (battle pixels from the hero)
var _goal := Vector2.ZERO      # or, with nobody near, what the connector wants seen
var _far_wait := 0.0
var _sweep := -1.0             # seconds into the opening; -1 = over
var _hurry := false
var _stones_t := 0.0
var _shapes := false           # scene.fog.shapes: who the fog hides is still there as a pale shape (ep14, ep18)
var _north := 0.0              # scene.view.north: metres the picture looks farther north (ships off the coast, ep22)


func _exit_tree() -> void:
	if is_instance_valid(_chart):
		_chart.queue_free()
	if run != null and run.hitfx != null:
		run.hitfx.sink = null
		run.hitfx.place = Callable()
	if is_instance_valid(_port):
		_port.msaa_3d = _msaa
		_port.scaling_3d_scale = 1.0


# ---------------------------------------------------------------- building

func setup(r) -> void:
	run = r
	name = "View3D"
	run.visible = false      # nothing of the 2D world is painted; the HUD has its own layers and stays
	_port = get_viewport()
	_msaa = _port.msaa_3d
	cam = Camera3D.new()
	cam.fov = rad_to_deg(Coords.FOV)
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = Coords.NEAR
	cam.far = Coords.FAR
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ecd9ab")   # the paper of the sky (models/sky.gd prints on it)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	cam.environment = env
	add_child(cam)
	cam.make_current()
	scene = Scenes.of(str(run.ep.get("id", "")))
	_north = float((scene.get("view", {}) as Dictionary).get("north", 0.0))
	_shapes = bool((scene.get("fog", {}) as Dictionary).get("shapes", false))
	land_ = Land.new()
	add_child(land_)
	land_.setup(run)
	await run._breath()
	water = Water.new()
	add_child(water)
	water.setup(run, land_)
	fx = Fx3D.new()
	fx.setup(not run.land)
	add_child(fx)
	await run._breath()
	extras = Extras.new()
	extras.setup(self)
	await _unroll(scene)
	field = Field.new()
	add_child(field)
	field.setup(run, scene)
	_even = field.mounds.is_empty()
	await run._breath()
	var cast := _cast()
	var still: Array = land_.props() + field.props() + extras.still()
	still.append_array(field.meadow(still))
	Models.keep(cast + still.map(func(it: Array) -> String: return "%s/%d" % [it[0], it[1]]))
	for key: String in cast:
		_batch(key)
		await run._breath()
	await _plant(still)
	light = Light.new()
	add_child(light)
	light.setup(self)
	_lean_yaw = atan2(light.lean.x, light.lean.y)
	life.setup(still)
	ground = Ground.new()
	add_child(ground)
	ground.setup(run)
	labels = Labels.new()
	add_child(labels)
	labels.setup(run, self)
	run.hitfx.sink = fx
	run.hitfx.place = labels.place
	var stage := str(run.args.get("stage", ""))
	_paced = DisplayServer.get_name() != "headless" and ((stage == "" and not run.args.get("bot", false)) or stage.ends_with(":pace"))
	if _paced:
		pace.begin()
		get_tree().process_frame.connect(func() -> void: _work_at = Time.get_ticks_usec())
		RenderingServer.frame_pre_draw.connect(_worked)
	_read_low()
	pace.scaled = _port.scaling_3d_scale < 1.0
	_look(100.0)
	await _rehearse()
	_ready_all = true
	if is_instance_valid(run.hud_map):
		_chart = Chart.new()
		_chart.setup(run, land_)


## Every model file the scene names is compiled behind the cover, a few a frame: all at once would hold the picture still.
func _unroll(what: Variant) -> void:
	var todo: Array = [what]
	var t := Time.get_ticks_msec()
	while not todo.is_empty():
		var it: Variant = todo.pop_back()
		if it is Dictionary:
			todo.append_array((it as Dictionary).values())
		elif it is Array:
			todo.append_array(it)
		elif it is String and (it as String).length() < 32 and not (it as String).begins_with("#"):
			Models.file((it as String).get_slice("/", 0))
			if Time.get_ticks_msec() - t > 24:
				await run._breath()
				t = Time.get_ticks_msec()


## The models this battle can show, so that none is built in mid-fight.
func _cast() -> Array[String]:
	var out: Array[String] = ["projectile/0", "projectile/1", "projectile/2", "projectile/3", "drop/0", "drop/1", "drop/2"]
	if run.tide_mode:
		out.append_array([_stake_key(), "stake/1"])
	for key: String in (scene["shot"] as Dictionary).values() + Scenes.cast_keys(scene, run) + extras.cast() + Life.cast():
		if not out.has(key):
			out.append(key)
	if run.army != null:
		for t: Variant in run.army._pattern:
			var key: String = SHOTS.get(str((run.army._types.get(t, {}) as Dictionary).get("shot", "")), "")
			if key != "" and not out.has(key):
				out.append(key)
	return out


func _stake_key() -> String:
	return str((scene["cast"] as Dictionary).get("stake", "stake/0"))


func _batch(key: String) -> Batch:
	if not batches.has(key):
		var b := Batch.new(Models.mesh(key.get_slice("/", 0), int(key.get_slice("/", 1))))
		b.name = key.replace("/", "_")
		add_child(b)
		if _ready_all:
			built_late.append(key)
		batches[key] = b
	return batches[key]


## What never moves, written once: one batch for each kind, and a kind with many triangles in several pieces of the map, so
## that what lies far from the camera costs nothing. Those that lighter effects leave out come last in each.
func _plant(list: Array) -> void:
	var kinds := {}
	for it: Array in list:
		var key := "%s/%d" % [it[0], it[1]]
		if not kinds.has(key):
			kinds[key] = []
		(kinds[key] as Array).append(it)
	var still: Array[Batch] = []
	for key: String in kinds:
		var all: Array = kinds[key]
		var m := Models.mesh(all[0][0], all[0][1])
		var tris := int(m.surface_get_array_index_len(0) / 3.0)
		for part: Array in _pieces(all, tris if key.get_slice("/", 0) != "meadow" else 1):   # grass is cheap: one piece
			var b := Batch.new(m, part.size())
			for late: bool in [false, true]:
				for it: Array in part:
					if bool(it[5]) == late:
						_root(b, it)
				if not late:
					b.least = b.count
			b.settle()
			if Light.casts(key) and all[0][4] < 0.3:
				b.layers = 1 | Light.STILL
			add_child(b)
			still.append(b)
		await run._breath()
	land_.settle(still, water.mat)


## Halves the list across its longer side until a piece draws few triangles or is small enough to be in the picture as a whole.
static func _pieces(all: Array, tris: int) -> Array:
	if all.size() < 2 or all.size() * tris < PIECE_TRIS:
		return [all]
	var box := Rect2(all[0][2].origin.x, all[0][2].origin.z, 0.0, 0.0)
	for it: Array in all:
		box = box.expand(Vector2(it[2].origin.x, it[2].origin.z))
	if maxf(box.size.x, box.size.y) < PIECE_SIDE:
		return [all]
	var axis := 0 if box.size.x >= box.size.y else 2
	var mid: float = box.get_center().x if axis == 0 else box.get_center().y
	return _pieces(all.filter(func(it: Array) -> bool: return it[2].origin[axis] < mid), tris) \
		+ _pieces(all.filter(func(it: Array) -> bool: return it[2].origin[axis] >= mid), tris)


func _root(b: Batch, it: Array) -> void:
	var at: Vector3 = it[2].origin
	b.add(it[2], it[3], Color(0, minf(it[6] if it.size() > 6 else 0.0, -0.25), it[4], fposmod(at.x * 0.13 + at.z * 0.07, 1.0)))


## One more copy of "model/variant" in this frame, at a battle position: for extras.gd and src/view3d/rules/*.gd. `turn` 0 =
## its front to the north, PI = towards us; `custom` as toon.gdshader reads it; `up` = metres above the ground or the water.
func put(key: String, p: Vector2, turn := 0.0, size := 1.0, tint := Color.WHITE, custom := Color(0, 0, 0, 0), up := 0.0) -> void:
	var b: Batch = batches.get(key)
	if b == null:
		b = _batch(key)
	b.stand(p.x * Coords.M, (level if _even else foot(p)) + up, p.y * Coords.M, turn, size, tint, custom)


## Fire (ask for it every frame it burns), one puff of smoke, a shell in the ground, a twinkle: world/air.gd, at a battle position.
func flame(p: Vector2, size := 1.0, up := 0.0) -> void:
	field.air.flame(Vector3(p.x * Coords.M, foot(p) + up, p.y * Coords.M), size)


func smoke(p: Vector2, size := 1.0, up := 0.0) -> void:
	field.air.smoke(Vector3(p.x * Coords.M, foot(p) + up, p.y * Coords.M), size)


func burst(p: Vector2, size := 1.0) -> void:
	field.air.burst(Vector3(p.x * Coords.M, foot(p), p.y * Coords.M), size)


func glint(p: Vector2, up := 0.6) -> void:
	field.air.glint(Vector3(p.x * Coords.M, foot(p) + up, p.y * Coords.M))


## Light in the dark round a lamp or a fire, every frame it burns: `r` metres wide, `k` 0..1 how strong (world/field.gd).
func lamp(p: Vector2, r: float, k := 1.0) -> void:
	field.lamp(p, r, k)


## The height on which somebody stands at a battle position: the water, or the ground with its few walls and mounds.
func foot(p: Vector2) -> float:
	return level if _even else level + field.lift(p)


## Metres from there to the health bar of a unit.
func height_of(u: Unit) -> float:
	var a: Actor = actors.get(u.get_instance_id())
	return a.top if a != null else float(HEADS.get(u.kind, 5.0))


## Every mesh and shader is drawn once while the cover is still up: the browser compiles them now, not in the fight.
func _rehearse() -> void:
	if not run.staged:
		return
	var all: Array = batches.values() + [fx.bits, fx.drops, fx.flats, fx.bars]
	for b: Batch in all:
		b.begin()
		b.add(Transform3D(Basis(), focus))
		b.flush()
	ground.visible = true
	ground.position = focus
	ground.port.render_target_update_mode = SubViewport.UPDATE_ONCE
	await run._breath()
	await run._breath()
	for b: Batch in all:
		b.begin()
		b.flush()
	ground.visible = false


# ---------------------------------------------------------------- looking

func to_screen(p: Vector2, up := 0.0) -> Vector2:
	var v := _inv * Vector3(p.x * Coords.M, (level if _even else foot(p)) + up, p.y * Coords.M)
	if v.z > -0.01:
		return Vector2.INF
	var k := _lens / -v.z
	return Vector2(_half.x + v.x * k, _half.y - v.y * k)


## The canvas point where a unit's health bar stands.
func head(u: Unit) -> Vector2:
	return to_screen(u.position, height_of(u))


func pointer() -> Vector2:
	return aim_at(get_viewport().get_mouse_position())


## What lies under a canvas point: an enemy's body if there is one, else the spot on the level at which shots fly, so an
## arrow passes exactly under the pointer.
func aim_at(at: Vector2) -> Vector2:
	var best := INF
	var out := Vector2.INF
	for e: Unit in run.enemies:
		if not is_instance_valid(e) or (run.fog and e.fog_alpha < 0.5):
			continue
		var mid := Coords.to3(e.position, foot(e.position) + height_of(e) * (0.5 if run.land else 0.3))
		var d := Coords.project(eye, canvas, mid).distance_to(at)
		if d < best and d < maxf(e.radius * Coords.M * 1.15, 1.6) * Coords.pixels_per_metre(eye, canvas, mid):
			best = d
			out = e.position
	return out if out != Vector2.INF else Coords.ground(eye, canvas, at, level + FLY)


## Follows the 2D camera (which knows look-ahead, two players, thumbs on the glass) and keeps the map in the picture.
func _look(delta: float) -> void:
	canvas = get_viewport().get_visible_rect().size
	dist = (Coords.DIST_TOUCH if run.hud_touchy else Coords.DIST) / clampf(run.cam.zoom.x, 0.5, 1.5)
	_weigh(delta)
	dist *= _zoom * (LAND_BACK if run.land else 1.0)
	var at: Vector2 = run.cam.position + _lead
	if not _calm and run.coop == null and run._ahead.dot(_mid) < 0.0:   # he draws back before them: still look at them
		at -= run._ahead * 0.85
	var want := Coords.to3(at)
	if run.hud_touchy and run.coop == null:   # the thumb buttons cover the right: the fight stands a little to the left
		want.x += dist * 0.085
	var up := _north * clampf((run.WH * Coords.M * 0.88 - want.z) / (run.WH * Coords.M * 0.35), 0.0, 1.0)   # less and less towards the south shore
	want.z -= (2.0 if run.hud_touchy else 3.5) + up   # the plates cover the top: the fight stands a little below the middle
	var over := 0.0
	if is_instance_valid(run.boss) and run.coop == null and run.tide_mode:   # his masts clear of the plates at the top, his hull of the one below
		over = 10.0
		want.z = clampf(want.z, run.boss.position.y * Coords.M - (5.0 if run.hud_touchy else 9.0), run.boss.position.y * Coords.M + 10.0)
	var half := dist * tan(Coords.FOV * 0.5) * canvas.x / canvas.y
	want.x = _keep(want.x, half - 9.0, run.WW * Coords.M - half + (9.0 if not run.hud_touchy else 15.0))
	var probe := Coords.camera_at(Vector3.ZERO, dist)
	var north := -Coords.ground(probe, canvas, Vector2(canvas.x * 0.5, 0.0)).y * Coords.M
	var south := Coords.ground(probe, canvas, Vector2(canvas.x * 0.5, canvas.y)).y * Coords.M
	want.z = _keep(want.z, north - 15.0 - up - over, run.WH * Coords.M - south - 5.0 + over * 0.6)   # the south bank is empty: little of it
	focus = focus.lerp(want, 1.0 - exp(-7.0 * delta))
	eye = _opening(delta) if _sweep >= 0.0 else _with_hero(_leaning(delta))
	_inv = eye.affine_inverse()
	_half = canvas * 0.5
	_lens = canvas.y * 0.5 / tan(Coords.FOV * 0.5)
	var jolt := 0.0 if _calm else minf(Fx.shake_amount, 12.0) * 0.028   # 0 when the player switched shaking off
	if jolt > 0.0:   # two slow waves, not noise: a heave of the boat
		var t := Time.get_ticks_msec() * 0.001
		cam.transform = eye.translated_local(Vector3(sin(t * 47.0), sin(t * 61.0 + 1.0), 0.0) * jolt)
	else:
		cam.transform = eye


## Who counts for the picture: the four nearest. It goes back a little while they are spread out, closer when they are on
## him, and leans to their side. Slow on purpose: the ground must not slide away under the pointer.
func _weigh(delta: float) -> void:
	_far_wait -= delta
	if _far_wait <= 0.0:
		_far_wait = 0.2
		_far = 16.0
		_mid = Vector2.ZERO
		_goal = Vector2.ZERO
		if run.coop == null and is_instance_valid(run.player):
			var near := [INF, INF, INF, INF]
			var n := 0
			for e: Unit in run.enemies:
				if not is_instance_valid(e):
					continue
				var off: Vector2 = e.position - run.player.position
				var d := off.length() * Coords.M
				if d < near[3] and d < 60.0:
					near[3] = d
					near.sort()
					n += 1
					_mid += off.limit_length(400.0)
			if n > 0:
				_mid /= n
				for d: float in near:
					if d < INF:
						_far = maxf(_far, d)
			_goal = extras.look() if n == 0 else Vector2.ZERO   # nobody near: lean to what there is to do instead (a flag, a camp)
	if _calm:
		_zoom = 1.0
		_lead = Vector2.ZERO
		return
	_zoom = lerpf(_zoom, remap(clampf(_far, 16.0, 46.0), 16.0, 46.0, 0.92, 1.18), 1.0 - exp(-0.7 * delta))
	var lean := (_mid * 0.42).limit_length(170.0 if not run.hud_touchy else 130.0)   # _with_hero keeps him in the picture
	if _goal != Vector2.ZERO:
		lean = (_goal * 0.6).limit_length(185.0 if not run.hud_touchy else 150.0)
	if is_instance_valid(run.player) and not run.enemies.is_empty() and run.coop == null:
		lean += Vector2.from_angle(run.player.heading) * 18.0
	_lead = _lead.lerp(lean, 1.0 - exp(-1.2 * delta))


## Towards a moment worth seeing and back again; the hero stays in the picture.
func _leaning(delta: float) -> Transform3D:
	_push_wait -= delta
	if _push.is_empty():
		return Coords.camera_at(focus, dist)
	_push["t"] += delta
	var t: float = _push["t"]
	var left: float = float(_push["life"]) - t
	if left <= 0.0:
		_push = {}
		return Coords.camera_at(focus, dist)
	var k: float = smoothstep(0.0, 0.22, t) * smoothstep(0.0, 0.7, left) * float(_push["k"])
	var to: Vector3 = _push["at"] - focus
	return Coords.camera_at(focus + (to * float(_push["pull"])).limit_length(32.0 * float(_push["pull"])) * k, dist * (1.0 - 0.17 * k))


## Whatever the camera looks at, the hero stays well inside the picture: clear of its edges, of the plates and the thumbs.
func _with_hero(c: Transform3D) -> Transform3D:
	if run.coop != null or not is_instance_valid(run.player):
		return c
	var hero := Coords.to3(run.player.position, level)
	var p := Coords.project(c, canvas, hero)
	var low := 0.72 if run.hud_touchy or is_instance_valid(run.boss) else 0.8   # the boss's bar lies there
	var q := p.clamp(canvas * Vector2(0.16, 0.2), canvas * Vector2(0.84, low))
	if p == Vector2.INF or p.is_equal_approx(q):
		return c
	c.origin += hero - Coords.to3(Coords.ground(c, canvas, q, level), level)
	return c


## At most one every few seconds.
func _push_in(p: Vector2, life: float, k := 1.0, rest := 7.0, pull := 0.4) -> void:
	if _calm or _push_wait > 0.0 or _sweep >= 0.0 or run.coop != null:
		return
	_push_wait = rest
	_push = {"at": Coords.to3(p), "t": 0.0, "life": life, "k": k, "pull": pull}


func sweep() -> void:
	if Access.reduce_motion() or not run.tide_mode or DisplayServer.get_name() == "headless" and not run.args.has("sweep"):
		return
	_sweep = 0.0
	_hurry = false


func _opening(delta: float) -> Transform3D:
	_sweep += delta * (6.0 if _hurry or run.state != "intro" else 1.0)
	var t := clampf(_sweep / SWEEP, 0.0, 1.0)
	if t >= 1.0:
		_sweep = -1.0
	var k := t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
	var from := Vector3(run.WW * Coords.M * 0.66, level + 13.0, run.WH * Coords.M * 0.5)
	return Coords.camera_at(from.lerp(focus, k), lerpf(58.0, dist, k), lerpf(SWEEP_TILT, Coords.TILT, k), lerpf(SWEEP_TURN, 0.0, k))


func _input(event: InputEvent) -> void:
	if _sweep > 0.2 and event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion:
		_hurry = true


func _keep(v: float, least: float, most: float) -> float:
	return (least + most) * 0.5 if least > most else clampf(v, least, most)


func _read_low() -> void:
	run._read_low_fx()
	low = bool(Save.get_v("low_fx", false))
	fx.low = low
	MeshKit.material().set_shader_parameter("calm", 1.0 if Access.reduce_motion() else 0.0)
	land_.set_low(low)
	water.set_low(low)
	if ground._scale != (0.5 if low else 1.0):
		ground.set_low(low)
	var step := pace.step if _paced and not low else 0
	var lean := _paced and pace.lean
	fx.lean = lean
	field.air.lean = lean
	_port.msaa_3d = Viewport.MSAA_DISABLED if low or step > 0 else Viewport.MSAA_2X
	var px := Vector2(get_window().size) if get_window() != null else canvas
	var fine := clampf(sqrt((SIGHT_LOW if low else SIGHT) / maxf(px.x * px.y, 1.0)), 0.4, 1.0) * Pace.SCALE[step]
	if _ready_all:   # a scaled picture needs other shader programs, and making them holds the game for seconds: a fight stays as it began
		fine = minf(fine, 0.99) if pace.scaled else 1.0
	_port.scaling_3d_scale = fine


func _worked() -> void:
	_work = (Time.get_ticks_usec() - _work_at) * 0.000001


## pace.gd has not tried all it can (webguard.gd waits with its card).
func easing() -> bool:
	return _paced and not low and not pace.done


# ---------------------------------------------------------------- frame

func _process(delta: float) -> void:
	if run == null or labels == null or not run.is_built:
		return
	_frame += 1
	_now = Time.get_ticks_msec() * 0.001
	_foe = Fx3D._shown(run.Pal.pick("bad", FOE), 0.95)
	_ally = Fx3D._shown(run.Pal.pick("ally", FRIEND), 0.9)
	_bar_foe = run.Pal.pick("bad", Color(0.85, 0.2, 0.15))
	_bar_ally = run.Pal.pick("ok", UI.JADE)
	_shadow = SHADOW_LAND if run.land else SHADOW_WATER
	if _paced and run.state == "play":
		var now := Time.get_ticks_usec()
		if _frame_at > 0 and run.modal == null and not get_tree().paused and pace.feed((now - _frame_at) * 0.000001, _work):
			_low_wait = 0.0
		_frame_at = now
	_low_wait -= delta
	if _low_wait <= 0.0:
		_low_wait = 0.5
		_read_low()
	_calm = Access.reduce_motion()
	var live: float = 0.0 if run.modal != null else delta   # behind a panel the battle stands still
	water.step(run, live)
	level = water.level
	land_.set_level(level)
	land_.step(run, live, low, _calm, _sweep >= 0.0)
	field.step(self, live, _calm)
	fx.level = level
	fx.calm = _calm
	for b: Batch in batches.values():
		b.begin()
	fx.flats.begin()
	fx.bars.begin()
	_look(delta)
	_draw_stakes()
	if run.boss != _boss_was and not is_instance_valid(run.boss):
		_boss_was = run.boss
	elif run.boss != _boss_was and run.boss.position.distance_to(run.player.position) < 560.0:   # he comes from beyond the picture: when he is in it
		_boss_was = run.boss
		_push_wait = 0.0
		_push_in(run.boss.position, 2.2, 1.0)
	_draw_units(live)
	_draw_fallen(live)
	_draw_shots()
	_draw_drops()
	extras.step(live)
	life.step(self, run, live, _calm, low)
	light.step(self, live, _calm)
	fx.fight(run, live, _even)
	fx.step(live, eye)
	fx.flats.flush()
	fx.bars.flush()
	for b: Batch in batches.values():
		b.flush()
	ground.step(Coords.to2(focus), level + 0.07)
	labels.step()


func _draw_stakes() -> void:
	var out := water.race < -0.15
	var drench := clampf((water.wet - 0.2) * 0.8, 0.0, 1.0)   # dark after a flood, paler as they dry
	var tone := Color.WHITE.lerp(Color(0.84, 0.85, 0.90), drench)
	var t := 0.0 if _calm else Time.get_ticks_msec() * 0.001
	for x: Transform3D in land_.pile:
		_batch("stake/0").add(x)
	for s in run.stakes:
		if not is_instance_valid(s):
			continue
		var p: Vector2 = s.position
		var odd := fposmod(p.x * 0.37 + p.y * 0.21, 1.0)
		var turn := (odd - 0.5) * 1.6
		_batch("stake/1" if s.fire else _stake_key()).add(Transform3D(Basis(Vector3.UP, turn), Coords.to3(p)), tone)
		var up := Stake.TIP - level                       # how much stands out of the water
		var lean := Vector2.from_angle(-turn) * 3.5       # the trunk at the surface lies east of its point
		if up > 0.0:   # a collar of foam, drawn out by the current
			var r := 1.05 + 0.1 * sin(t * 2.0 + odd * 6.0)
			var long := r * (1.0 + 1.1 * absf(water.race))
			_flat(p + lean * (up - 0.5) + Vector2((1.0 if out else -1.0) * long * 3.5, 0.0), r, long, PI * (0.5 if out else -0.5), Color(UI.PAPER_LIGHT, 0.9), 3.0, fposmod(t * 0.5 + odd, 1.0))
		else:          # a dark shape that waits below
			var a := _through(Vector3(p.x * Coords.M, Stake.TIP, p.y * Coords.M))
			var b := _through(Vector3(p.x * Coords.M + lean.x * 0.17, Stake.TIP - 1.7, p.y * Coords.M + lean.y * 0.17))
			_flat((a + b) * 0.5, 0.5, a.distance_to(b) * 0.05 + 0.3, atan2(b.x - a.x, b.y - a.y), Color(0.03, 0.10, 0.15, lerpf(0.5, 0.26, clampf(-up / 1.4, 0.0, 1.0))), 0.0, 0.0)


## Where on the water a thing below it is seen from here (battle pixels).
func _through(v: Vector3) -> Vector2:
	return Coords.to2(v.lerp(eye.origin, (level - v.y) / (eye.origin.y - v.y)))


func _draw_units(delta: float) -> void:
	for u: Node in run.layer_units.get_children():
		if u is Unit and not u.is_queued_for_deletion() and ((u as Unit).fog_alpha > 0.3 or _shapes or (u as Unit).is_boss):
			_draw_unit(u, delta)
	if _frame % 120 == 0:
		for id: int in actors.keys():
			if (actors[id] as Actor).seen < _frame - 2:
				actors.erase(id)


func _actor(u: Unit) -> Actor:
	var a: Actor = actors.get(u.get_instance_id())
	if a != null:
		return a
	a = Actor.new()
	a.seed = fposmod(u.get_instance_id() * 0.618034, 1.0)
	a.hero = u.kind in ["player", "player2"]
	a.beat = a.seed
	a.yaw = Coords.yaw(u.heading)
	a.hp = u.hp
	actors[u.get_instance_id()] = a
	_dress(a, u)
	return a


## Who he is in this battle (the scene file), how large, and what he stands on.
func _dress(a: Actor, u: Unit) -> void:
	a.kind = Scenes.kind_of(u, run)
	a.spec = Scenes.spec(scene, a.kind, run.land)
	a.tint = a.spec["tint"]
	a.as_ = a.spec["as"]
	a.front = deg_to_rad(float(a.spec.get("turn", 180.0)))
	a.key = Scenes.key(a.spec, run.weapon)
	var k: float = a.spec["size"]
	var as_: String = a.spec["as"]
	var under: String = a.spec["boat"] if a.spec["boat"] != "" else a.spec["ride"]
	if under != "":
		a.who = a.key
		a.key = under
		var id := under.get_slice("/", 0)
		a.at = Models.trait_of(id, "BOSS_AT" if u.is_boss else "RIDER_AT", Models.trait_of(id, "RIDER_AT", Models.trait_of(id, "HERO_AT", Vector3(0, 0.5, 0))))
	a.afloat = a.spec["boat"] != "" or as_ == "boat"
	a.body = _batch(a.key)
	var box: AABB = a.body.multimesh.mesh.get_aabb()
	if a.afloat:
		a.size = k
		if u.is_boss:   # as long as the rules draw it
			a.size = k * u.tex_h * Coords.M / float((Models.trait_of(a.key.get_slice("/", 0), "SIZE_FLAG", box.size) as Vector3).z)
		a.wide = u.radius * Coords.M * 0.8
		a.long = minf(u.tex_h * Coords.M * 0.55, box.size.z * a.size * 0.55)   # a raft is shorter than the 2D ship it stands for: no shadow beyond it, or it seems to fly
		a.top = float(HEADS.get(u.kind, 5.0)) if u.kind != "ally" else 4.4
		return
	match as_:
		"person":
			a.size = Scenes.tall(u) / HUMAN * k
			a.top = a.size * (HUMAN + a.at.y * (1.0 if a.who != "" else 0.0)) + 0.6
		"beast":        # however large its maker built it: as long as the rules draw it, a little less
			a.size = u.tex_h * Coords.M * 0.8 / maxf(maxf(box.size.x, box.size.y), box.size.z) * k
			a.top = box.end.y * a.size + 0.8
		_:              # clouds, forts, houses: built in metres of the battle
			var id := a.key.get_slice("/", 0)
			var n := int(a.key.get_slice("/", 1))
			a.faces = n in (Models.trait_of(id, "FACES", []) as Array)
			a.turns = float((Models.trait_of(id, "TURNS", {}) as Dictionary).get(n, 0.0))
			a.rolls = float((Models.trait_of(id, "ROLLS", {}) as Dictionary).get(n, 0.0))
			a.worn = a.spec.get("worn", [])
			a.size = k
			a.top = minf(box.end.y * k, 13.0) + 0.8
	a.wide = clampf(a.size * 0.55, 0.8, 4.0) if as_ == "person" else minf(box.size.x * a.size * 0.5, u.radius * Coords.M * 1.3)
	a.long = a.wide if as_ == "person" else minf(box.size.z * a.size * 0.5, u.radius * Coords.M * 1.6)


func _draw_unit(u: Unit, delta: float) -> void:
	var a := _actor(u)
	a.seen = _frame
	var hero := a.hero
	var pace := u.vel.length()
	var heading := u.heading
	if hero and a.afloat:   # his boat goes where he steers, he looks where he strikes
		heading = u.vel.angle() if pace > 30.0 else -a.yaw - PI * 0.5   # = as it lies
	a.yaw = lerp_angle(a.yaw, Coords.yaw(heading), 1.0 - exp(-9.0 * delta))
	a.hit_t = maxf(0.0, a.hit_t - delta)
	if u.hp < a.hp - 0.01:
		a.hit_t = 0.3
	a.hp = u.hp
	a.blow_t += delta
	if a.wound and u.wind_t <= 0.0 or u.lunge_t > 0.0 and a.blow_t > 0.5:
		a.blow_t = 0.0
		a.drawn = a.wound
	a.wound = u.wind_t > 0.0
	if hero and u == run.player:
		a.blow_t = minf(run.chain_idle, 9.0)
	var moving := pace > 20.0 and u.stuck_t <= 0.0
	a.beat = fposmod(a.beat + delta * (clampf(pace / 130.0, 0.35, 2.2) if moving else (0.22 if not _calm else 0.0)), 1.0)
	a.shown = false
	var eyed := _inv * Vector3(u.position.x * Coords.M, level, u.position.y * Coords.M)
	if eyed.z > -0.01:
		a.held = u.stuck_t > 0.0
		return
	var at := Vector2(_half.x - eyed.x * _lens / eyed.z, _half.y + eyed.y * _lens / eyed.z)
	if at.x < -210.0 or at.x > canvas.x + 210.0 or at.y < -130.0 or at.y > canvas.y + 260.0:   # a great ship reaches so far
		a.held = u.stuck_t > 0.0
		return
	a.shown = true
	var act := ROW if moving and a.afloat else (WALK if moving else IDLE)
	var k := 0.0
	if u.wind_t > 0.0:
		act = AIM
		k = 1.0 - clampf(u.wind_t / maxf(u.wind_max, 0.01), 0.0, 1.0)
	elif a.blow_t < BLOW:
		act = STRIKE
		k = lerpf(0.25 if a.drawn else 0.1, 1.0, a.blow_t / BLOW)
	elif a.hit_t > 0.0 and not hero:
		act = HURT
		k = 1.0 - a.hit_t / 0.3
	var glow := minf(u.flash, 1.0) * (0.15 if _calm or u.radius > 30.0 else 0.4)   # a great hull hit again and again must not turn white
	var tone := a.tint   # the 2D tint is for its one picture of a soldier; here each army has its own clothes
	if u.kind == "player2":
		tone = Color(0.8, 0.92, 1.25)
	elif a.afloat and u.tint != Color.WHITE:
		tone *= Color.WHITE.lerp(Color(u.tint, 1.0), 0.45)
	if hero and u.immune_t > 0.0 and not _calm:
		glow = maxf(glow, 0.25 + 0.25 * sin(_frame * 0.5))
	var custom := Color(a.beat, act + minf(k, 0.98), glow, a.seed)
	if u.hp < u.max_hp and u.fog_alpha > 0.5 and u != run.target and not (u == run.boss and run.hud_boss.visible):   # his plate tells it already; the thing we guard has a bar with words (extras.gd)
		_bar(u, a)
	if a.afloat:
		_boat(u, a, custom, tone, hero, pace, delta)
	else:
		_on_foot(u, a, custom, tone, hero, pace, delta)


## Halfway to the camera and half as large: looks the same and no sail stands in front of it.
func _bar(u: Unit, a: Actor) -> void:
	var p := u.position
	var at := eye.origin.lerp(Vector3(p.x * Coords.M, (level if _even else foot(p)) + a.top, p.y * Coords.M), 0.5)
	var px := (eye.origin - at).dot(eye.basis.z) / _lens   # metres for one pixel there
	var x := eye.basis.x * px * (maxf(u.radius * 2.0, 44.0) * 0.5 + 2.0)
	fx.bars.add(Transform3D(x, eye.basis.z, -eye.basis.y * px * 5.25, at), _bar_foe if u.team == 1 else _bar_ally,
		Color(6.0, clampf(u.hp / u.max_hp, 0.0, 1.0), clampf(u.bar_from / u.max_hp, 0.0, 1.0) if u.flash > 0.0 else 0.0, 1.0 if u.has_meta("champion") or u == run.player else 0.0))


func _on_foot(u: Unit, a: Actor, custom: Color, tone: Color, hero: bool, pace: float, delta: float) -> void:
	var as_ := a.as_
	var p := u.position
	var px := p.x * Coords.M
	var pz := p.y * Coords.M
	var py := level if _even else foot(p)
	var yaw := a.yaw
	var body := a.body
	if as_ == "fort":   # it does not turn about: its front to us
		yaw = a.front
		custom.g = 0.0
		if not a.worn.is_empty():
			body = _batch(a.worn[clampi(int((1.0 - u.hp / maxf(u.max_hp, 1.0)) * a.worn.size()), 0, a.worn.size() - 1)])
	elif a.faces:
		yaw = PI + clampf(angle_difference(PI, a.yaw), -0.55, 0.55)
	elif a.turns != 0.0:
		a.spun = fposmod(a.spun + delta * a.turns * (0.25 if _calm else 1.0), TAU)
		yaw = a.spun
	elif hero and a.who == "":   # he may change his weapon
		body = _batch(Scenes.key(a.spec, run.weapon))
	if not hero and (u.radius > 40.0 if as_ == "cloud" else u.is_boss):   # so large that it may stand before the hero
		custom.b += SEE_THROUGH
	if a.rolls <= 0.0 and a.who == "":
		body.stand(px, py, pz, yaw, a.size, tone, custom)
	else:
		var x := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * a.size), Vector3(px, py, pz))
		if a.rolls > 0.0:
			a.spun = fposmod(a.spun + delta * pace * Coords.M / (a.rolls * a.size), TAU)
			var up := Vector3(0, a.rolls, 0)
			x = x * Transform3D(Basis(Vector3.RIGHT, -a.spun), up) * Transform3D(Basis(), -up)
		body.add(x, tone, custom)
		if a.who != "":
			_batch(a.who).add(x * Transform3D(Basis(), a.at), a.tint, Color(custom.r, custom.g if int(custom.g) != WALK else 0.0, custom.b, custom.a))
	var flats := fx.flats
	py += 0.10 if run.land else 0.03   # over the roads and brooks of world/field.gd
	if run.land and as_ == "person":   # a long one, away from the low sun, with the dark spot under his feet
		var tall := a.top * 0.64
		flats.lay(px + light.lean.x * tall * 0.78, py, pz + light.lean.y * tall * 0.78, a.size * 0.62, tall * light.lean.length(), _lean_yaw, CAST, 7.0, 0.0)
	else:
		flats.lay(px, py, pz, a.wide, a.long, yaw, _shadow, 0.0, 0.0)
	var r := u.radius * Coords.M + 0.5
	if hero:            # the rings of the rules, in the colours of the sides
		flats.lay(px, py, pz, r + 1.3, r + 1.3, Coords.yaw(u.heading), HIS, 12.0, 0.15 / (r + 1.3))
		if u == run.player:
			_dust(u)
	elif u.team == 0 and u != run.target:
		flats.lay(px, py, pz, r + 0.1, r + 0.1, 0.0, _ally, 13.0, 0.13 / r)
	elif u.team == 1 and as_ != "cloud" and u.fog_alpha > 0.3:
		flats.lay(px, py, pz, r + 0.42, r + 0.42, 0.0, _foe, 11.0, 0.115 / r)
	if not run.land:
		_foam(u, a, pace, delta)


func _dust(u: Unit) -> void:
	var dash: bool = run.dash_t > 0.0
	if dash and _frame % 3 == 0:
		fx.dust(u.position, -run.dash_dir)
	_dash_was = dash


func _boat(u: Unit, a: Actor, custom: Color, tone: Color, hero: bool, pace: float, delta: float) -> void:
	a.tip = move_toward(a.tip, 1.0 if u.stuck_t > 0.0 else 0.0, delta * 4.0)
	if not hero:   # its sail slips on the stake, and by half once it is nearly beaten
		if u.team == 1:
			custom.b += SEE_THROUGH
		custom.a += floorf(maxf(a.tip, 0.5 if u.hp < u.max_hp * 0.35 else 0.0) * 10.0)
	var big := u.radius > 30.0
	var t := _now + a.seed * 40.0
	var swell := 0.0 if _calm else (0.5 if big else 1.0)
	var y := level + sin(t * 1.5) * 0.10 * swell
	var pitch := sin(t * 1.2 + 1.0) * 0.025 * swell
	var roll := sin(t * 1.7) * 0.04 * swell
	if a.tip > 0.0:   # the stake holds the bow up while the water falls away
		y = lerpf(y, maxf(level, 0.35), a.tip)
		pitch += 0.15 * a.tip
		roll += (0.13 + 0.22 * (1.0 - clampf(u.hp / maxf(u.max_hp, 1.0), 0.0, 1.0)) + (0.0 if _calm else 0.05 * sin(t * 9.0))) * a.tip * (1.0 if a.seed > 0.5 else -1.0)
	elif u.lunge_t > 0.0 or (hero and run.dash_t > 0.0):
		pitch += 0.12
	var turned := Basis.from_euler(Vector3(pitch, a.yaw, roll))   # turn, then pitch, then roll
	if a.size != 1.0:
		turned = turned.scaled(Vector3.ONE * a.size)
	var x := Transform3D(turned, Vector3(u.position.x * Coords.M, y, u.position.y * Coords.M))
	a.body.add(x, tone, custom)
	_flat(u.position + light.lean * (4.0 + a.wide * 3.0), a.wide * 1.25, a.long * 1.05, a.yaw, SHADOW_WATER, 0.0, 0.0)
	if hero:
		var who := Scenes.key(a.spec, run.weapon)
		var b := x * a.at
		var face := Coords.yaw(u.heading)
		_batch(who).add(Transform3D(Basis(Vector3.UP, face).scaled(Vector3.ONE * HERO_SIZE), b), tone, Color(custom.r, custom.g if int(custom.g) != ROW else 0.0, custom.b, custom.a))
		_flat(u.position, u.radius * Coords.M + 2.0, u.radius * Coords.M + 2.0, Coords.yaw(u.heading), HIS, 12.0, 0.15 / (u.radius * Coords.M + 2.0))   # his own ring: found at a glance
		var dash: bool = run.dash_t > 0.0
		if u != run.player:
			dash = false
		elif dash and not _dash_was:
			fx.splash(Coords.to3(u.position, level), 1.1)
		elif dash and _frame % 3 == 0:
			fx.dust(u.position, -run.dash_dir)
		if u == run.player:
			_dash_was = dash
	elif a.who != "":
		var big_ := (CHIEF_SIZE if u.is_boss else MATE_SIZE) * float(a.spec["size"])
		_batch(a.who).add(x * Transform3D(Basis.from_scale(Vector3.ONE * big_), a.at), a.tint, custom)
	if not hero and u.team == 0:
		_flat(u.position, u.radius * Coords.M + 1.0, u.radius * Coords.M + 1.0, 0.0, _ally, 13.0, 0.13 / (u.radius * Coords.M + 1.0))
	_foam(u, a, pace, delta)
	var was := a.beat - delta * clampf(pace / 130.0, 0.35, 2.2)
	if pace > 20.0 and was < 0.5 and a.beat >= 0.5 and (hero or run.enemies.size() < 26) and not low:   # the blades go in
		var side := Vector3(cos(a.yaw), 0.0, -sin(a.yaw)) * (a.wide + 1.7)
		for s: float in [-1.0, 1.0]:
			fx.oar(Vector3(x.origin.x, level, x.origin.z) + side * s)
	if (u.stuck_t > 0.0) != a.held:
		a.held = u.stuck_t > 0.0
		if a.held:
			a.chew_t = 0.5
			fx.crash(_bow(u, a), 1.0 if not big else 1.7)
			if u.position.distance_to(Coords.to2(focus)) < 420.0:
				_push_in(u.position, 1.15 if not u.is_boss else 1.6)
	if a.held and delta > 0.0:   # every wave lifts her and the stake bites again
		a.chew_t -= delta
		if a.chew_t <= 0.0:
			a.chew_t = 0.7 + 0.3 * a.seed
			fx.wood(_bow(u, a) + Vector3(0, 0.8, 0), 3)
			fx.mark(u.position, a.wide * 0.9, a.wide * 1.9, Color(Fx3D.FOAM, 0.8), 0.7, 0.86)


## Where the stake went in.
func _bow(u: Unit, a: Actor) -> Vector3:
	return Vector3(u.position.x * Coords.M - sin(a.yaw) * a.long * 0.6, level + 0.3, u.position.y * Coords.M - cos(a.yaw) * a.long * 0.6)


## The wake: one quad from the bow back, whose strokes stand still on the water while the boat runs ahead of them.
func _foam(u: Unit, a: Actor, pace: float, delta: float) -> void:
	a.race = lerpf(a.race, clampf(pace / 170.0, 0.0, 1.3) if pace > 20.0 and a.tip <= 0.0 else 0.0, 1.0 - exp(-4.0 * delta))
	if a.race < 0.06:
		return
	var long := a.long * (0.75 + 0.85 * a.race)
	a.foam = fposmod(a.foam + delta * pace * Coords.M * 2.0 / long, 1.0)
	var back := long - a.long * 0.8
	fx.flats.lay(u.position.x * Coords.M + sin(a.yaw) * back, level + 0.04, u.position.y * Coords.M + cos(a.yaw) * back,
		a.wide * 1.1 + long * 0.34, long, a.yaw, Color(Fx3D.FOAM, minf(0.35 + a.race * 0.6, 0.95)), 2.0, a.foam)


## A mark flat on the water: half sizes in metres, `shape` and `inner` as in flat.gdshader.
func _flat(p: Vector2, wide: float, long: float, yaw: float, tone: Color, shape: float, inner: float) -> void:
	fx.flats.lay(p.x * Coords.M, (level if _even else foot(p)) + 0.03, p.y * Coords.M, wide, long, yaw, tone, shape, inner)


# ---------------------------------------------------------------- the fallen

func unit_left(e: Unit, killed: bool) -> void:
	if not killed or not actors.has(e.get_instance_id()):
		return
	var a: Actor = actors[e.get_instance_id()]
	if fallen.size() >= 14:
		fallen.pop_front()
	var how := _way_out(e, a)
	var yaw := a.yaw if not a.faces else PI + clampf(angle_difference(PI, a.yaw), -0.55, 0.55)   # as he was drawn: a cloud does not show us its back now
	var d := {"key": a.key, "x": Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * a.size), Coords.to3(e.position, foot(e.position))), "how": how, "t": 0.0,
		"chief": e.is_boss, "cracks": 0,
		"life": {"fall": 1.1, "wreck": SINK if not e.is_boss else 3.4, "leave": 1.6, "yield": 3.4, "caught": 4.5, "flee": 4.0, "calm": 2.6, "silent": 6.0}[how],
		"who": a.who, "at": a.at, "big": CHIEF_SIZE if a.afloat else 1.0, "afloat": a.afloat, "side": 1.0 if a.seed > 0.5 else -1.0, "beat": a.beat, "seed": a.seed,
		"through": SEE_THROUGH if e.is_boss else 0.0, "shrink": 0.3 if a.spec["as"] == "cloud" else 0.0}
	if a.spec["as"] == "fort":
		d["x"] = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * a.size), d["x"].origin)
	fallen.append(d)
	if how == "wreck":
		fx.crash(Coords.to3(e.position, level), clampf(e.radius / 20.0, 0.8, 2.2))
	if e.is_boss:   # the moment everybody waited for: he and his ship in the middle of the picture until the results
		_push_wait = 0.0
		_push_in(e.position, 9.0, 1.2, 9.0, 0.8)


## How he goes: an ordinary soldier falls, a boat breaks, wind and beasts thin out, soldiers of the 20th century draw back
## ("fall": "leave" in the scene file); a commander as `end` says.
func _way_out(e: Unit, a: Actor) -> String:
	if e.is_boss:
		var end := str(scene.get("end", "wreck" if a.afloat else "yield"))
		return end if end != "wreck" or a.afloat else "yield"
	if a.afloat:
		return "wreck"
	return "leave" if a.spec["as"] != "person" or str(scene.get("fall", "")) == "leave" else "fall"


func _draw_fallen(delta: float) -> void:
	for i in range(fallen.size() - 1, -1, -1):
		var d := fallen[i]
		d["t"] += delta
		var k: float = d["t"] / float(d["life"])
		if k >= 1.0:
			fallen.remove_at(i)
			continue
		var x: Transform3D = d["x"]
		var how: String = d["how"]
		var act := 0.0
		var tone := Color.WHITE
		match how:
			"fall":
				act = FALL + minf(k * 2.2, 0.98)
				x.origin.y -= maxf(0.0, k - 0.6) * 4.0
				tone = Color.WHITE.lerp(Color(0.6, 0.55, 0.55), k)
			"wreck":   # the shader breaks it in two (ship_kit.gd); it heels over and goes down
				act = WRECK + minf(k, 0.98)
				x = Transform3D(x.basis * Basis(Vector3.BACK, d["side"] * minf(k * 1.6, 1.0) * 0.3) * Basis(Vector3.RIGHT, -0.12 * k), x.origin)
				x.origin.y = level - 0.3 * k - 7.5 * k * k * k
				tone = Color.WHITE.lerp(Color(0.6, 0.55, 0.55), k)
				if d["chief"] and not _calm and d["cracks"] < 3 and k > 0.12 + 0.17 * d["cracks"]:   # a great ship dies in several blows
					d["cracks"] += 1
					fx.crash(x.origin + d["x"].basis * Vector3(0, 0, [-5.0, 5.0, 0.0][d["cracks"] - 1]) + Vector3(0, 0.5, 0), 1.6)
				if _frame % 24 == i % 24 and k < 0.8:
					fx.mark(Coords.to2(x.origin), 0.8, 3.0, Color(UI.PAPER_LIGHT, 0.8), 0.8, 0.84)
			"yield", "caught":   # lays the weapon down and kneels; a ship strikes and lies still
				act = YIELD + minf(k, 0.98) if not d["afloat"] else (0.0 if k < 0.6 else LEAVE + minf((k - 0.6) * 2.5, 0.98))
			"flee":    # turns and makes off, to the side they came from
				var away := Basis(Vector3.UP, lerp_angle(d["x"].basis.get_euler().y, -PI * 0.5, minf(k * 4.0, 1.0)))
				x = Transform3D(away.scaled(Vector3.ONE * x.basis.get_scale().x), x.origin + Vector3(maxf(0.0, k - 0.12) * 34.0, 0, 0))
				act = LEAVE + minf(k * k, 0.98)
			"silent":  # the guns stop, smoke, the place stays
				tone = Color.WHITE.lerp(Color(0.72, 0.7, 0.68), minf(k * 3.0, 1.0))
				if _frame % 12 == 0 and delta > 0.0:
					field.air.smoke(x.origin + Vector3(0, 3, 0), 2.0)
				act = 0.0 if k < 0.85 else LEAVE + minf((k - 0.85) * 6.5, 0.98)
			_:         # "leave", "calm"
				act = LEAVE + minf(k, 0.98)
				x.basis = x.basis.scaled(Vector3.ONE * (1.0 - float(d["shrink"]) * k))
		var beat := fposmod(float(d["beat"]) + (float(d["t"]) if how == "flee" else 0.0), 1.0)
		_batch(d["key"]).add(x, tone, Color(beat, act, d["through"], d["seed"] + (10.0 if how == "wreck" else 0.0)))
		if d["who"] != "" and how != "wreck":   # a wreck has nobody on deck: they jumped
			_batch(d["who"]).add(x * Transform3D(Basis.from_scale(Vector3.ONE * float(d["big"])), d["at"]), tone, Color(0.0, act, 0.0, d["seed"]))


# ---------------------------------------------------------------- shots and drops

func _draw_shots() -> void:
	for p in run.projs:
		if not is_instance_valid(p):
			continue
		var at := Coords.to3(p.position, foot(p.position) + FLY)
		var yaw := Coords.yaw(p.vel.angle())
		var ours: bool = p.team == 0
		var key := ("projectile/1" if ours and p.length > 44.0 and p.length < 60.0 and run.weapon == "giao" else "projectile/0") if ours else str((scene["shot"] as Dictionary).get("enemy", "projectile/2"))
		if "style" in p and SHOTS.has(p.style):
			key = SHOTS[p.style]
		var s := clampf(p.length / (52.0 if key == "projectile/1" else 34.0), 0.8, 2.0)
		var tone := Color(1.0, 0.72, 0.4) if p.fire else (Color.WHITE if not ours or s < 1.2 else Color(1.0, 0.85, 0.35))
		_batch(key).add(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), at), tone, Color(0, 0, 0, 0))
		_flat(p.position, 0.3 * s, 1.5 * s, yaw, Color(0.07, 0.16, 0.2, 0.35), 0.0, 0.0)
		var long := clampf(p.vel.length() * 0.006, 1.8, 4.0) * s   # the stroke it leaves in the air
		fx.flats.lay(at.x + sin(yaw) * (long + 1.2 * s), at.y, at.z + cos(yaw) * (long + 1.2 * s), (0.22 if ours else 0.28) * s, long, yaw,
			Color("ffc56e") if p.fire else (Color(Fx3D.FOAM, 0.9) if ours else Color("f58a5e", 0.95)), 5.0, 0.0 if ours else 1.0)
	var z = run.zero_in
	if z != null and _stones_t > 0.0 and z.wind_t <= 0.0 and _stones_t < 0.1 and z._stones:   # they are down
		for s: Vector2 in z.STONES:
			fx.splash(Coords.to3(z.at + s, level), 0.8)
	_stones_t = z.wind_t if z != null else 0.0
	if z != null and z.wind_t > 0.0 and z._stones:
		var k: float = 1.0 - z.wind_t / z.wind_max
		for s: Vector2 in z.STONES:
			var p: Vector2 = z._from.lerp(z.at + s, k)
			var y: float = level + 1.5 + 4.0 * k * (1.0 - k) * run.CL.ZERO_ARC * Coords.M - 1.5 * k
			_batch("projectile/3").add(Transform3D(Basis(Vector3(0.6, 0, 0.8), k * 9.0), Coords.to3(p, y)))
			_flat(p, 0.5, 0.5, 0.0, Color(UI.INK, 0.35), 0.0, 0.0)


func _draw_drops() -> void:
	var t := 0.0 if _calm else Time.get_ticks_msec() * 0.001
	if run.drops != null:
		for it: Dictionary in run.drops.items:
			var left: float = run.CL.DROP_LIFE - float(it["t"])
			var s := 1.0 if left > 1.5 or _calm else 0.8 + 0.25 * cos(left * 12.0)
			_drop("drop/1" if it["kind"] == run.drops.RICE else "drop/0", it["p"], t, s * minf(1.0, 0.4 + float(it["t"]) * 3.0))
	for sc in run.scrolls:
		_drop("drop/2", sc["p"], t, 1.5)


func _drop(key: String, p: Vector2, t: float, s: float) -> void:
	var ph := p.x * 0.05
	_batch(key).add(Transform3D(Basis(Vector3.UP, t * 1.2 + ph).scaled(Vector3.ONE * s * 1.15), Coords.to3(p, foot(p) + 0.5 + 0.25 * sin(t * 3.0 + ph))))
	_flat(p, 2.0, 2.0, 0.0, Color(UI.GOLD_LIGHT, 0.75), 1.0, 0.88)
