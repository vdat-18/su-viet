extends Node3D
## The 3D picture of a battle. run.gd simulates exactly as in 2D; this node looks at it once a frame and draws it: units,
## shots, water, stakes, drops, marks. It never changes a rule and never uses the global random numbers.
## Attached by run.gd when args.view == "3d". How it hangs together: docs/ui/18-ban-3d.md.
##   setup(run)            builds everything, a part a frame while the cover is up
##   to_screen(p, up)      battle position -> canvas;   pointer()  what the mouse points at -> battle position
##   unit_left(e, killed)  run._remove_enemy: it sinks, falls or is simply gone

const Coords := preload("res://src/view3d/coords.gd")
const Models := preload("res://src/view3d/models.gd")
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Batch := preload("res://src/view3d/batch.gd")
const Water := preload("res://src/view3d/world/water.gd")
const Land := preload("res://src/view3d/world/land.gd")
const Ground := preload("res://src/view3d/ground_canvas.gd")
const Labels := preload("res://src/view3d/labels.gd")
const Fx3D := preload("res://src/view3d/fx3d.gd")
const Access := preload("res://src/core/access.gd")
const Stake := preload("res://src/view3d/models/stake.gd")
const LightBoat := preload("res://src/view3d/models/light_boat.gd")
const BigShip := preload("res://src/view3d/models/big_ship.gd")

enum { IDLE, WALK, ROW, AIM, STRIKE, HURT, FALL, WRECK }   # INSTANCE_CUSTOM.y of toon.gdshader
const FLY := 1.6            # metres above the water or the ground at which shots fly and the mouse aims
const PEOPLE := 0.035       # land: size of a person for one pixel of tex_h (a 74 px soldier stands about 5 m tall)
const HERO_SIZE := 1.95     # on his boat
const SINK := 2.2           # seconds a beaten ship takes to go down
const SIGHT := 3.2e6        # most 3D pixels drawn (edges are drawn twice as fine on top): beyond it the picture is scaled up
const SIGHT_LOW := 0.9e6
const SHADOW_WATER := Color(0.07, 0.16, 0.2, 0.38)
const SHADOW_LAND := Color(0.23, 0.14, 0.09, 0.28)
const HEADS := {"light": 4.4, "archer": 4.4, "heavy": 6.6, "boss": 9.0, "player": 4.8}   # metres to the health bar


## What the picture remembers about one unit.
class Actor:
	var beat := 0.0        # of rowing / walking
	var yaw := 0.0
	var seed := 0.0
	var hit_t := 0.0       # since the last blow it took
	var blow_t := 9.0      # since it last struck or shot
	var wound := false     # was winding up in the last frame
	var hp := 0.0
	var wake_t := 0.0
	var seen := 0          # the frame it was last there
	var tip := 0.0         # 0..1, how far it hangs on a stake
	var body: Batch        # where it is drawn
	var size := 1.0
	var wide := 1.0        # half sizes of its shadow, metres
	var long := 1.0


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


func _exit_tree() -> void:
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
	for key: String in _cast():
		_batch(key)
		await run._breath()
	await _plant(land_.props())
	ground = Ground.new()
	add_child(ground)
	ground.setup(run)
	labels = Labels.new()
	add_child(labels)
	labels.setup(run, self)
	run.hitfx.sink = fx
	run.hitfx.place = labels.place
	_read_low()
	_look(100.0)
	await _rehearse()


## The models this battle can show, so that none is built in mid-fight.
func _cast() -> Array[String]:
	var out: Array[String] = ["projectile/0", "projectile/1", "projectile/2", "projectile/3", "drop/0", "drop/1", "drop/2",
		"hero/%d" % ["cung", "giao", "cheo"].find(run.weapon)]
	if run.tide_mode:
		out.append_array(["stake/0", "stake/1"])
	if run.land:
		out.append_array(["soldier_han/1", "soldier_han/2", "soldier_han/3", "officer_han/0", "boss/0", "soldier_viet/1", "soldier_viet/2"])
	else:
		out.append_array(["light_boat/0", "small_ship/0", "small_ship/1", "big_ship/0", "big_ship/1", "boss/0"])
	return out


func _batch(key: String) -> Batch:
	if not batches.has(key):
		var b := Batch.new(Models.mesh(key.get_slice("/", 0), int(key.get_slice("/", 1))))
		b.name = key.replace("/", "_")
		add_child(b)
		batches[key] = b
	return batches[key]


## What never moves: one batch for each kind, written once.
func _plant(list: Array) -> void:
	var still := {}
	for it: Array in list:
		var key := "%s/%d" % [it[0], it[1]]
		if not still.has(key):
			still[key] = Batch.new(Models.mesh(it[0], it[1]))
			add_child(still[key])
			await run._breath()
		if it[5]:
			continue
		_root(still[key], it)
	for it: Array in list:   # the ones that lighter effects leave out come last
		if it[5]:
			_root(still["%s/%d" % [it[0], it[1]]], it)
	for b: Batch in still.values():
		b.flush()
	land_.settle(still, list, water.mat)


func _root(b: Batch, it: Array) -> void:
	var at: Vector3 = it[2].origin
	b.add(it[2], it[3], Color(0, 0, it[4], fposmod(at.x * 0.13 + at.z * 0.07, 1.0)))


## Every mesh and shader is drawn once while the cover is still up: the browser compiles them now, not in the fight.
func _rehearse() -> void:
	if not run.staged:
		return
	var all: Array = batches.values() + [fx.bits, fx.drops, fx.stars, fx.flats]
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
	return Coords.project(eye, canvas, Coords.to3(p, level + up))


## The canvas point where a unit's health bar stands.
func head(u: Unit) -> Vector2:
	return to_screen(u.position, u.tex_h * PEOPLE * 2.1 + 0.6 if run.land else float(HEADS.get(u.kind, 5.0)))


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
		var tall := e.tex_h * PEOPLE * 1.0 if run.land else float(HEADS.get(e.kind, 5.0)) * 0.3
		var mid := Coords.to3(e.position, level + tall)
		var d := Coords.project(eye, canvas, mid).distance_to(at)
		if d < best and d < maxf(e.radius * Coords.M * 1.15, 1.6) * Coords.pixels_per_metre(eye, canvas, mid):
			best = d
			out = e.position
	return out if out != Vector2.INF else Coords.ground(eye, canvas, at, level + FLY)


## Follows the 2D camera (which knows look-ahead, two players, thumbs on the glass) and keeps the map in the picture.
func _look(delta: float) -> void:
	canvas = get_viewport().get_visible_rect().size
	dist = (Coords.DIST_TOUCH if run.hud_touchy else Coords.DIST) / clampf(run.cam.zoom.x, 0.5, 1.5)
	var want := Coords.to3(run.cam.position)
	var half := dist * tan(Coords.FOV * 0.5) * canvas.x / canvas.y
	want.x = _keep(want.x, half - 9.0, run.WW * Coords.M - half + 9.0)
	var probe := Coords.camera_at(Vector3.ZERO, dist)
	var north := -Coords.ground(probe, canvas, Vector2(canvas.x * 0.5, 0.0)).y * Coords.M
	var south := Coords.ground(probe, canvas, Vector2(canvas.x * 0.5, canvas.y)).y * Coords.M
	want.z = _keep(want.z, north - 15.0, run.WH * Coords.M - south + 9.0)
	focus = focus.lerp(want, 1.0 - exp(-7.0 * delta))
	eye = Coords.camera_at(focus, dist)
	var shake: Vector2 = run.cam.offset * 0.05
	cam.transform = eye.translated_local(Vector3(shake.x, -shake.y, 0.0))


func _keep(v: float, least: float, most: float) -> float:
	return (least + most) * 0.5 if least > most else clampf(v, least, most)


func _read_low() -> void:
	run._read_low_fx()
	low = bool(Save.get_v("low_fx", false))
	fx.low = low
	water.set_low(low)
	land_.set_low(low)
	if ground._scale != (0.5 if low else 1.0):
		ground.set_low(low)
	_port.msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	var px := Vector2(get_window().size) if get_window() != null else canvas
	_port.scaling_3d_scale = clampf(sqrt((SIGHT_LOW if low else SIGHT) / maxf(px.x * px.y, 1.0)), 0.4, 1.0)


# ---------------------------------------------------------------- frame

func _process(delta: float) -> void:
	if run == null or labels == null or not run.is_built:
		return
	_frame += 1
	_low_wait -= delta
	if _low_wait <= 0.0:
		_low_wait = 0.5
		_read_low()
	_calm = Access.reduce_motion()
	var live: float = 0.0 if run.modal != null else delta   # behind a panel the battle stands still
	water.step(run, live)
	level = water.level
	land_.set_level(level)
	land_.step(run, live, low, _calm)
	fx.level = level
	for b: Batch in batches.values():
		b.begin()
	fx.flats.begin()
	_look(delta)
	_draw_stakes()
	_draw_units(live)
	_draw_fallen(live)
	_draw_shots()
	_draw_drops()
	fx.step(live, eye.basis)
	fx.flats.flush()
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
		_batch("stake/1" if s.fire else "stake/0").add(Transform3D(Basis(Vector3.UP, turn), Coords.to3(p)), tone)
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
		if u is Unit and not u.is_queued_for_deletion() and (u as Unit).fog_alpha > 0.3:
			_draw_unit(u, delta)
	if _frame % 120 == 0:
		for id: int in actors.keys():
			if (actors[id] as Actor).seen < _frame - 2:
				actors.erase(id)


func _actor(u: Unit) -> Actor:
	var a: Actor = actors.get(u.get_instance_id())
	if a == null:
		a = Actor.new()
		a.seed = fposmod(u.get_instance_id() * 0.618034, 1.0)
		a.beat = a.seed
		a.yaw = Coords.yaw(u.heading)
		a.hp = u.hp
		actors[u.get_instance_id()] = a
		var hero := u.kind in ["player", "player2"]
		if run.land:
			a.body = _batch(_figure_key(u, hero))
			a.size = u.tex_h * PEOPLE
			a.wide = a.size * 0.55
			a.long = a.wide
		else:
			a.body = _batch(_ship_key(u, hero))
			a.size = u.tex_h * Coords.M / BigShip.SIZE_FLAG.z if u.is_boss else 1.0
			a.wide = u.radius * Coords.M * 0.8
			a.long = u.tex_h * Coords.M * 0.55
	return a


func _draw_unit(u: Unit, delta: float) -> void:
	var a := _actor(u)
	a.seen = _frame
	var hero := u.kind == "player" or u.kind == "player2"
	var pace := u.vel.length()
	var heading := u.heading
	if hero and not run.land:   # his boat goes where he steers, he looks where he strikes
		heading = u.vel.angle() if pace > 30.0 else -a.yaw - PI * 0.5   # = as it lies
	a.yaw = lerp_angle(a.yaw, Coords.yaw(heading), 1.0 - exp(-9.0 * delta))
	a.hit_t = maxf(0.0, a.hit_t - delta)
	if u.hp < a.hp - 0.01:
		a.hit_t = 0.3
	a.hp = u.hp
	a.blow_t += delta
	if a.wound and u.wind_t <= 0.0 or u.lunge_t > 0.0 and a.blow_t > 0.5:
		a.blow_t = 0.0
	a.wound = u.wind_t > 0.0
	if hero and u == run.player:
		a.blow_t = minf(run.chain_idle, 9.0)
	var moving := pace > 20.0 and not u.is_stuck()
	a.beat = fposmod(a.beat + delta * (clampf(pace / 130.0, 0.35, 2.2) if moving else (0.22 if not _calm else 0.0)), 1.0)
	var act := ROW if moving and not run.land else (WALK if moving else IDLE)
	var k := 0.0
	if u.wind_t > 0.0:
		act = AIM
		k = 1.0 - clampf(u.wind_t / maxf(u.wind_max, 0.01), 0.0, 1.0)
	elif a.blow_t < 0.36:
		act = STRIKE
		k = a.blow_t / 0.36
	elif a.hit_t > 0.0 and not hero:
		act = HURT
		k = 1.0 - a.hit_t / 0.3
	var glow := minf(u.flash, 1.0) * (0.2 if _calm else 0.45)
	var tone := Color.WHITE if u.tint == Color.WHITE else Color.WHITE.lerp(Color(u.tint, 1.0), 0.45)
	if hero and u.immune_t > 0.0 and not _calm:
		glow = maxf(glow, 0.25 + 0.25 * sin(_frame * 0.5))
	var custom := Color(a.beat, act + minf(k, 0.98), glow, a.seed)
	if run.land:
		_land_unit(u, a, custom, tone, hero)
	else:
		_boat(u, a, custom, tone, hero, pace, delta)


func _land_unit(u: Unit, a: Actor, custom: Color, tone: Color, hero: bool) -> void:
	var body := _batch(_figure_key(u, true)) if hero else a.body   # the hero may change his weapon
	body.add(Transform3D(Basis(Vector3.UP, a.yaw).scaled(Vector3.ONE * a.size), Coords.to3(u.position, 0.0)), tone, custom)
	_flat(u.position, a.wide, a.long, 0.0, SHADOW_LAND, 0.0, 0.0)


func _figure_key(u: Unit, hero: bool) -> String:
	if hero:
		return "hero/%d" % ["cung", "giao", "cheo"].find(run.weapon)
	if u.is_boss:
		return "boss/0"
	if u.team == 0:
		return "drum_flag/2" if u == run.target else ("soldier_viet/2" if u.shoot_rate > 0.0 else "soldier_viet/1")
	return {"archer": "soldier_han/2", "heavy": "officer_han/0"}.get(u.kind, "soldier_han/3" if u.foe == "shield" else "soldier_han/1")


func _ship_key(u: Unit, hero: bool) -> String:
	if u == run.target:
		return "drum_flag/2"
	if hero:
		return "light_boat/0"
	if u.team == 0:
		return "light_boat/1"
	if u.is_boss:
		return "big_ship/1"
	return {"heavy": "big_ship/0", "archer": "small_ship/1"}.get(u.kind, "small_ship/0")


func _boat(u: Unit, a: Actor, custom: Color, tone: Color, hero: bool, pace: float, delta: float) -> void:
	a.tip = move_toward(a.tip, 1.0 if u.is_stuck() else 0.0, delta * 4.0)
	if not hero:   # its sail slips on the stake, and by half once it is nearly beaten
		custom.a += floorf(maxf(a.tip, 0.5 if u.hp < u.max_hp * 0.35 else 0.0) * 10.0)
	var big := u.radius > 30.0
	var t := Time.get_ticks_msec() * 0.001 + a.seed * 40.0
	var swell := 0.0 if _calm else (0.5 if big else 1.0)
	var y := level + sin(t * 1.5) * 0.10 * swell
	var pitch := sin(t * 1.2 + 1.0) * 0.025 * swell
	var roll := sin(t * 1.7) * 0.04 * swell
	if a.tip > 0.0:   # the stake holds the bow up while the water falls away
		y = lerpf(y, maxf(level, 0.35), a.tip)
		pitch += 0.15 * a.tip
		roll += (0.16 + (0.0 if _calm else 0.05 * sin(t * 9.0))) * a.tip * (1.0 if a.seed > 0.5 else -1.0)
	elif u.lunge_t > 0.0 or (hero and run.dash_t > 0.0):
		pitch += 0.12
	var turned := Basis.from_euler(Vector3(pitch, a.yaw, roll))   # turn, then pitch, then roll
	if a.size != 1.0:
		turned = turned.scaled(Vector3.ONE * a.size)
	var x := Transform3D(turned, Vector3(u.position.x * Coords.M, y, u.position.y * Coords.M))
	a.body.add(x, tone, custom)
	_flat(u.position, a.wide, a.long, a.yaw, SHADOW_WATER, 0.0, 0.0)
	if hero:
		var who := "hero/%d" % ["cung", "giao", "cheo"].find(run.weapon)
		var b := x * LightBoat.HERO_AT
		var face := Coords.yaw(u.heading)
		_batch(who).add(Transform3D(Basis(Vector3.UP, face).scaled(Vector3.ONE * HERO_SIZE), b), tone, Color(custom.r, custom.g if int(custom.g) != ROW else 0.0, custom.b, custom.a))
		_flat(u.position, u.radius * Coords.M + 1.2, u.radius * Coords.M + 1.2, 0.0, Color(UI.GOLD_LIGHT, 0.85), 1.0, 0.9)   # his own ring: found at a glance
		var dash: bool = run.dash_t > 0.0
		if u != run.player:
			dash = false
		elif dash and not _dash_was:
			fx.splash(Coords.to3(u.position, level), 1.1)
		elif dash and _frame % 3 == 0:
			fx.dust(u.position, -run.dash_dir)
		if u == run.player:
			_dash_was = dash
	elif u.is_boss:
		_batch("boss/0").add(x * Transform3D(Basis.from_scale(Vector3.ONE * 2.2), BigShip.BOSS_AT), Color.WHITE, custom)
	a.wake_t -= delta
	if pace > 45.0 and a.wake_t <= 0.0 and a.tip <= 0.0:
		a.wake_t = 0.24 if not low else 0.48
		fx.wake(u.position - u.vel.normalized() * u.tex_h * 0.12, u.vel.angle(), a.wide * 1.5, clampf(pace / 200.0, 0.35, 1.0))


## A mark flat on the water: half sizes in metres, `shape` and `inner` as in flat.gdshader.
func _flat(p: Vector2, wide: float, long: float, yaw: float, tone: Color, shape: float, inner: float) -> void:
	var c := cos(yaw)
	var s := sin(yaw)
	fx.flats.add(Transform3D(Vector3(c * wide, 0.0, -s * wide), Vector3.UP, Vector3(s * long, 0.0, c * long), Vector3(p.x * Coords.M, level + 0.03, p.y * Coords.M)), tone, Color(shape, inner, 0.0, 0.0))


# ---------------------------------------------------------------- the fallen

func unit_left(e: Unit, killed: bool) -> void:
	if not killed or not actors.has(e.get_instance_id()):
		return
	var a: Actor = actors[e.get_instance_id()]
	var size := 1.0
	var key := _figure_key(e, false) if run.land else _ship_key(e, false)
	if run.land:
		size = e.tex_h * PEOPLE
	elif e.is_boss:
		size = e.tex_h * Coords.M / BigShip.SIZE_FLAG.z
	if fallen.size() >= 14:
		fallen.pop_front()
	fallen.append({"key": key, "x": Transform3D(Basis(Vector3.UP, a.yaw).scaled(Vector3.ONE * size), Coords.to3(e.position, 0.0 if run.land else level)),
		"t": 0.0, "side": 1.0 if a.seed > 0.5 else -1.0, "beat": a.beat, "seed": a.seed})
	if not run.land:
		var big := e.radius / 20.0
		fx.splash(Coords.to3(e.position, level), clampf(big, 0.9, 2.6))
		fx.wood(Coords.to3(e.position, level + 1.5), int(6 * big))


func _draw_fallen(delta: float) -> void:
	for i in range(fallen.size() - 1, -1, -1):
		var d := fallen[i]
		d["t"] += delta
		var k: float = d["t"] / (SINK if not run.land else 1.1)
		if k >= 1.0:
			fallen.remove_at(i)
			continue
		var x: Transform3D = d["x"]
		var act := FALL + minf(k * 2.2, 0.98) if run.land else WRECK + minf(k, 0.98)
		if run.land:
			x.origin.y -= maxf(0.0, k - 0.6) * 4.0
		else:   # the shader breaks it in two (ship_kit.gd); it heels over and goes down
			x = Transform3D(x.basis * Basis(Vector3.BACK, d["side"] * minf(k * 1.6, 1.0) * 0.3) * Basis(Vector3.RIGHT, -0.12 * k), x.origin)
			x.origin.y = level - 0.3 * k - 7.5 * k * k * k
			if _frame % 24 == i % 24 and k < 0.8:
				fx.mark(Coords.to2(x.origin), 0.8, 3.0, Color(UI.PAPER_LIGHT, 0.8), 0.8, 0.84)
		_batch(d["key"]).add(x, Color.WHITE.lerp(Color(0.6, 0.55, 0.55), k), Color(d["beat"], act, 0.0, d["seed"] + (0.0 if run.land else 10.0)))


# ---------------------------------------------------------------- shots and drops

func _draw_shots() -> void:
	for p in run.projs:
		if not is_instance_valid(p):
			continue
		var at := Coords.to3(p.position, level + FLY)
		var yaw := Coords.yaw(p.vel.angle())
		var ours: bool = p.team == 0
		var key := ("projectile/1" if ours and p.length > 44.0 and p.length < 60.0 and run.weapon == "giao" else "projectile/0") if ours else "projectile/2"
		var s := clampf(p.length / (52.0 if key == "projectile/1" else 34.0), 0.8, 2.0)
		var tone := Color(1.0, 0.72, 0.4) if p.fire else (Color.WHITE if not ours or s < 1.2 else Color(1.0, 0.85, 0.35))
		_batch(key).add(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), at), tone, Color(0, 0, 0.35 if not ours else 0.0, 0))
		_flat(p.position, 0.3 * s, 1.5 * s, yaw, Color(0.07, 0.16, 0.2, 0.35), 0.0, 0.0)
	var z = run.zero_in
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
	_batch(key).add(Transform3D(Basis(Vector3.UP, t * 1.2 + ph).scaled(Vector3.ONE * s * 1.15), Coords.to3(p, level + 0.5 + 0.25 * sin(t * 3.0 + ph))))
	_flat(p, 2.0, 2.0, 0.0, Color(UI.GOLD_LIGHT, 0.75), 1.0, 0.88)
