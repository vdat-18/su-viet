extends Node3D
## Things that fly and fade: water drops, wood chips, drifting planks, the flash of a blow, rings, foam, arrow trails.
## Cosmetic only, its own random numbers. hit_fx.gd hands over its marks here (cut / chips / star / blot / ring, same
## arguments); the view asks for splash(), crash(), wood(), planks(), dust(), oar(), mark(). Pools of a fixed size: what is
## alive stands at the front of each list, so a quiet moment costs nothing; a full pool overwrites something old.

const Coords := preload("res://src/view3d/coords.gd")
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Batch := preload("res://src/view3d/batch.gd")
const CombatLogic := preload("res://src/core/combat_logic.gd")
const Access := preload("res://src/core/access.gd")
const FLAT := preload("res://src/view3d/shaders/flat.gdshader")
const BITS := 200
const FLATS := 110
const STARS := 10
const SUN := 0.30          # how long a flash, a cut, a stroke of the weapon and the trace of a dash stay, in seconds
const CUT := 0.17
const SLASH := 0.24
const TRACE := 0.30
const AIR := 1.15          # the height a weapon is swung at
const GRAVITY := 22.0
enum { CHIP, DROP, DUST, PLANK, AFLOAT }   # what a bit is; a plank that meets the water drifts there for a while
const WOOD := [Color("b98a4e"), Color("8f5a2b"), Color("6b4426")]
const FOAM := Color("fbf3dd")
const ALARM := Color("e0301e")   # of a warning, as it is seen

var level := 0.0           # height of the water or the ground (view3d.gd)
var water := true
var low := false
var lean := false   # a slow machine (pace.gd): half as many
var calm := false          # reduced motion (view3d.gd): nothing flies
var bits: Batch            # chips of wood and ink, planks
var drops: Batch           # drops of water, puffs of dust
var flats: Batch           # everything that lies on the water; view3d.gd adds shadows, wakes and trails to it too
var bars: Batch            # health bars (view3d.gd), and the flash of a blow: over everything
var _rng := RandomNumberGenerator.new()
var _eye := Vector3.ZERO
var _old := 0              # where a full pool is overwritten next

var _b_n := 0
var _b_age := PackedFloat32Array()
var _b_life := PackedFloat32Array()
var _b_at := PackedVector3Array()
var _b_vel := PackedVector3Array()
var _b_size := PackedFloat32Array()
var _b_tone := PackedColorArray()
var _b_kind := PackedByteArray()

var _f_n := 0
var _f_age := PackedFloat32Array()
var _f_life := PackedFloat32Array()
var _f_at := PackedVector3Array()
var _f_span := PackedVector2Array()   # radius from, to
var _f_tone := PackedColorArray()
var _f_kind := PackedVector3Array()   # shape, inner radius, yaw

var _s_n := 0
var _s_age := PackedFloat32Array()
var _s_at := PackedVector3Array()
var _s_r := PackedFloat32Array()
var _s_tone := PackedColorArray()
var _s_dir := PackedVector2Array()    # of a cut; ZERO = a sun

var _slash_t := 9.0                   # the stroke of the hero's weapon: its age, where it goes, how far, half its angle, which way round
var _slash_way := Vector2.RIGHT
var _slash_r := 10.0
var _slash_half := 1.4
var _slash_side := 1.0
var _swing_was := 0.0
var _trace_t := 9.0                   # his last dash, from here to there
var _trace_from := Vector2.ZERO
var _trace_to := Vector2.ZERO
var _dash_was := false


func _init() -> void:
	for a in [_b_age, _b_life, _b_at, _b_vel, _b_size, _b_tone, _b_kind]:
		a.resize(BITS)
	for a in [_f_age, _f_life, _f_at, _f_span, _f_tone, _f_kind]:
		a.resize(FLATS)
	for a in [_s_age, _s_at, _s_r, _s_tone, _s_dir]:
		a.resize(STARS)


func setup(on_water: bool) -> void:
	water = on_water
	bits = Batch.new(chip_mesh(), 64)
	drops = Batch.new(drop_mesh(), 64)
	flats = Batch.new(quad_mesh(), 256)
	var over := quad_mesh()
	(over.surface_get_material(0) as ShaderMaterial).render_priority = 5
	bars = Batch.new(over, 64)
	for b in [bits, drops, flats, bars]:
		add_child(b)


# ---------------------------------------------------------------- the little meshes (about 1 m across)

static func chip_mesh() -> Mesh:
	var k := MeshKit.new()
	k.solid(PackedVector3Array([Vector3(-0.5, 0, -0.2), Vector3(0.5, 0, -0.1), Vector3(0.1, 0, 0.35), Vector3(0, 0.22, 0)]),
		PackedInt32Array([0, 1, 2, 0, 3, 1, 1, 3, 2, 2, 3, 0]))
	return k.commit()


static func drop_mesh() -> Mesh:
	var k := MeshKit.new()
	k.line = 0.6
	k.ball(0.5, Vector3.ZERO, 6, 4)
	return k.commit()


static func quad_mesh() -> Mesh:
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	var m := ShaderMaterial.new()
	m.shader = FLAT
	m.render_priority = 1
	q.material = m
	return q


# ---------------------------------------------------------------- what hit_fx.gd hands over (battle pixels)

func cut(at: Vector2, dir: Vector2, tone: Color, n := 3) -> void:
	_star(Coords.to3(at, level + 1.6), 2.3 if n < 6 else 3.2, tone, dir.normalized().rotated(_rng.randf_range(-0.45, 0.45)) if not dir.is_zero_approx() else Vector2.from_angle(_rng.randf() * TAU))
	chips(at, dir, tone, n)


func chips(at: Vector2, dir: Vector2, tone: Color, n: int) -> void:
	_spray(Coords.to3(at, level + 1.2), dir, tone, _few(n), 5.0, 10.0, 0.42, CHIP)
	if water:
		_spray(Coords.to3(at, level + 0.2), dir, FOAM, _few(ceili(n * 0.6)), 4.0, 8.0, 0.3, DROP)


func star(at: Vector2, r := 54.0, tone := UI.GOLD) -> void:
	_star(Coords.to3(at, level + 2.2), r * Coords.M * 0.56, tone)


func blot(at: Vector2, r := 22.0) -> void:
	if water:
		splash(Coords.to3(at, level), r / 22.0)
	else:
		_flat(Coords.to3(at, level), r * 0.06, r * 0.16, _shown(Color("eadfc0"), 0.85), 0.5, Vector3(16, 0, _rng.randf()))   # dust where he fell


func ring(at: Vector2, r0: float, r1: float, tone := UI.GOLD) -> void:
	_flat(Coords.to3(at, level), r0 * Coords.M, r1 * Coords.M, _shown(Color("ffdc7a") if tone == UI.GOLD else tone, 0.9), 0.3, Vector3(1, 0.93, 0))


# ---------------------------------------------------------------- what the view asks for (metres)

## Something heavy meets the water: a crown of drops leaning outwards, a few high ones in the middle, two rings that
## run out, and a patch of foam that stays a moment. `size` 1 = a small boat.
func splash(at: Vector3, size := 1.0) -> void:
	var p := Vector3(at.x, level, at.z)
	var s := sqrt(size)
	_crown(p, _few(int(9 + 7 * size)), 0.7 * size, 3.4 * s, 8.5 * s, 0.42 * s)
	_spray(p, Vector2.ZERO, FOAM, _few(int(3 + 4 * size)), 9.0 * s, 14.0 * s, 0.34 * s, DROP)
	_flat(p, 0.5 * size, 1.7 * size, Color(FOAM, 0.75), 0.5, Vector3(0, 0, 0))
	_flat(p, 0.7 * size, 3.6 * size, Color(FOAM, 0.9), 0.85, Vector3(1, 0.86, 0))
	_flat(p, 0.3 * size, 2.3 * size, Color(FOAM, 0.7), 1.2, Vector3(1, 0.84, 0))


## A hull is torn open on a stake or breaks: planks jump, water shoots up through it. `size` 1 = a small ship.
func crash(at: Vector3, size := 1.0) -> void:
	splash(at, 1.3 * size)
	wood(at + Vector3(0, 1.0, 0), int(9 * size))
	planks(at, int(4 * size))


func wood(at: Vector3, n := 8) -> void:
	for i in _few(n):
		_spray(at, Vector2.ZERO, WOOD[i % 3], 1, 5.0, 12.0, 0.75, CHIP)


## Pieces that fall back on the water and drift with it for a few seconds.
func planks(at: Vector3, n: int) -> void:
	for i in _few(n):
		_spray(at + Vector3(0, 0.8, 0), Vector2.ZERO, WOOD[i % 3], 1, 4.0, 8.0, 1.25, PLANK)


func dust(at: Vector2, dir := Vector2.ZERO) -> void:
	_spray(Coords.to3(at, level + 0.3), dir, FOAM if water else Color("d8b98a"), _few(4), 1.5, 4.0, 0.6, DROP if water else DUST)


## An oar goes in beside the boat: a small ring, and a drop or two from the blade.
func oar(at: Vector3) -> void:
	_flat(at, 0.15, 0.95, Color(FOAM, 0.8), 0.55, Vector3(1, 0.72, 0))
	if not low:
		_spray(Vector3(at.x, level + 0.1, at.z), Vector2.ZERO, FOAM, 1, 2.5, 4.5, 0.26, DROP)


## A disc (inner 0) or ring that grows from r0 to r1 metres and fades.
func mark(at: Vector2, r0: float, r1: float, tone: Color, life: float, inner: float) -> void:
	_flat(Coords.to3(at, level), r0, r1, tone, life, Vector3(1.0 if inner > 0.0 else 0.0, inner, 0))


# ---------------------------------------------------------------- weather and fire (world/air.gd, any battle)

var air = null             # set by world/field.gd

func weather(d: Dictionary) -> void:   # {"rain", "wind", "embers"}: 0..1
	if air != null:
		air.weather(d)


## Every frame while it burns; `at` in metres (Coords.to3).
func flame(at: Vector3, size := 1.0) -> void:
	if air != null:
		air.flame(at, size)


func smoke(at: Vector3, size := 1.0) -> void:
	if air != null:
		air.smoke(at, size)


## A shell goes into the ground at battle position `p`.
func burst(p: Vector2, size := 1.0) -> void:
	if air != null:
		air.burst(Coords.to3(p, level), size)


## Every frame while it lies there.
func glint(p: Vector2) -> void:
	if air != null:
		air.glint(Coords.to3(p, level))


# ---------------------------------------------------------------- frame

## The marks of the fight that need nothing but a quad each: warnings of the enemies, the stroke of the hero's weapon, his
## dash and how much of it is back. Before step(). On ground with hills (`even` = false) the warnings are on the sheet of
## ground_canvas.gd instead: one quad has no bend in it.
func fight(run, delta: float, even: bool) -> void:
	var lift := 0.13 if run.land else 0.06
	if even:
		var red := Color.BLACK
		for e: Unit in run.enemies:
			if not is_instance_valid(e) or (e.wind_t <= 0.0 and e.charge_t <= 0.7):
				continue
			if red == Color.BLACK:
				red = _shown(run.Pal.pick("bad", ALARM), 1.0)
			if e.wind_t > 0.0:
				_warn(e, Color(red, e.fog_alpha), level + lift)
			if e.charge_t > 0.7:   # a commander (ground_canvas._paint)
				_lane(e.position, e.charge_dir, 392.0 + e.radius, e.radius * 1.6, 1.0 - (e.charge_t - 0.7) / 0.8, 1.0 if e.charge_t <= 0.7 + CombatLogic.AIM_LOCK else 0.0, red, level + lift)
	var p: Unit = run.player
	if not is_instance_valid(p):
		return
	var foot: float = level if even else level + run.view3d.field.lift(p.position)
	if run.swing_t > _swing_was:   # a new one
		_slash_t = 0.0
		_slash_way = run.swing_dir
		_slash_r = run.swing_r * Coords.M
		_slash_half = PI if run.swing_full else deg_to_rad(80.0)
		_slash_side = -_slash_side
	_swing_was = run.swing_t
	if _slash_t < SLASH:
		_slash_t += delta
		var turn := Basis(Vector3.UP, Coords.yaw(_slash_way.angle())).scaled(Vector3(_slash_r, 1.0, _slash_r) * 1.03)
		flats.add(Transform3D(turn, Coords.to3(p.position, foot + AIR)), _shown(Color("ffc94a") if _slash_half > 3.0 else Color("f6dc9c"), 1.0),
			Color(8.0, 0.36 if calm else clampf(_slash_t / SLASH, 0.0, 1.0), _slash_half, _slash_side))
	var dash: bool = run.dash_t > 0.0
	if dash and not _dash_was:
		_trace_from = p.position
		_trace_t = 0.0
	if dash:
		_trace_to = p.position
	_dash_was = dash
	if _trace_t < TRACE and not calm:
		_trace_t += delta
		var along := _trace_to - _trace_from
		if along.length() > 12.0:
			var mid := (_trace_from + _trace_to) * 0.5
			flats.add(Transform3D(Basis(Vector3.UP, Coords.yaw(along.angle())) * Basis.from_scale(Vector3(p.radius * Coords.M * 0.9, 1.0, along.length() * Coords.M * 0.5)), Coords.to3(mid, foot + lift + 0.02)),
				_shown(FOAM if water else Color("fff2cf"), 0.85), Color(15.0, clampf(_trace_t / TRACE, 0.0, 1.0), 0.0, 0.0))
	if run.dash_cd_t > 0.0:
		var r := p.radius * Coords.M + (2.35 if water else 2.0)
		flats.add(Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), Coords.to3(p.position, foot + lift - 0.01)), _shown(Color("a9dcec"), 0.95),
			Color(14.0, 1.0 - clampf(run.dash_cd_t / (1.1 * float(run.mods["dash_cd"])), 0.0, 1.0), 0.17 / r, 0.0))


## What unit._draw_telegraph says, the same sizes.
func _warn(e: Unit, red: Color, y: float) -> void:
	var k := 1.0 - clampf(e.wind_t / maxf(e.wind_max, 0.01), 0.0, 1.0)
	var still := 1.0 if e.wind_t <= CombatLogic.AIM_LOCK else 0.0
	if e.wind_kind == "heavy" or e.wind_kind == "hazard":
		var r := (Unit.HAZARD_R if e.wind_kind == "hazard" else CombatLogic.SLAM_R) * Coords.M
		flats.add(Transform3D(Basis.from_scale(Vector3(r + 0.4, 1.0, r + 0.4)), Coords.to3(e.position, y)), red, Color(17.0, k, still, r))
		return
	var way := e.aim_at - e.position
	if e.wind_kind == "charge":
		way = way.normalized()
		_lane(e.position + way * e.radius, way, e.lunge_len - e.radius, e.radius * 1.5, k, still, red, y)
		return
	var long := way.length() - e.radius
	if long > 1.0:
		way = way.normalized()
		flats.add(Transform3D(Basis(Vector3.UP, Coords.yaw(way.angle())) * Basis.from_scale(Vector3(1.1, 1.0, long * Coords.M * 0.5)), Coords.to3(e.aim_at - way * long * 0.5, y)), red, Color(19.0, k, still, long * Coords.M * 0.5))


func _lane(from: Vector2, way: Vector2, long: float, wide: float, k: float, still: float, red: Color, y: float) -> void:
	if long < 1.0 or way == Vector2.ZERO:
		return
	var l := long * Coords.M * 0.5
	var w := wide * Coords.M * 0.5
	flats.add(Transform3D(Basis(Vector3.UP, Coords.yaw(way.angle())) * Basis.from_scale(Vector3(w + 0.4, 1.0, l + 0.4)), Coords.to3(from + way * long * 0.5, y)), red, Color(18.0, k, w, l + 1000.0 * still))


## The colour to give a quad so that `c` is what one sees.
static func _shown(c: Color, a: float) -> Color:
	return Color(pow(c.r, 0.4545), pow(c.g, 0.4545), pow(c.b, 0.4545), a)


## `view_`: where the camera stands and how it is turned, for the flashes.
func step(delta: float, view_: Transform3D) -> void:
	var facing := view_.basis
	_eye = view_.origin
	_step_bits(delta)
	var i := 0
	while i < _s_n:
		_s_age[i] += delta
		var sun := _s_dir[i] == Vector2.ZERO
		var t := _s_age[i] / (SUN if sun else CUT)
		if t >= 1.0:
			_s_n -= 1
			for a in [_s_age, _s_at, _s_r, _s_tone, _s_dir]:
				a[i] = a[_s_n]
			continue
		var s := _s_r[i] * 0.5   # halfway to the camera and half as large, like the bars: nothing stands in front of it
		var x := facing.x
		var y := facing.y
		var wide := s
		if not sun:   # a cut lies along the blow as the picture shows it
			var way := Vector2(_s_dir[i].x, -_s_dir[i].y * 0.72).normalized()
			y = facing.x * way.x + facing.y * way.y
			x = facing.x * way.y - facing.y * way.x
			wide = s * 0.19
		bars.add(Transform3D(x * wide, facing.z, -y * s, _s_at[i].lerp(_eye, 0.5)), _s_tone[i], Color(9.0 if sun else 10.0, 0.3 if calm else t, 0.0, 0.0))
		i += 1
	i = 0
	while i < _f_n:
		_f_age[i] += delta
		var t := _f_age[i] / _f_life[i]
		if t >= 1.0:
			_f_n -= 1
			_f_age[i] = _f_age[_f_n]
			_f_life[i] = _f_life[_f_n]
			_f_at[i] = _f_at[_f_n]
			_f_span[i] = _f_span[_f_n]
			_f_tone[i] = _f_tone[_f_n]
			_f_kind[i] = _f_kind[_f_n]
			continue
		var span := _f_span[i]
		var r := lerpf(span.x, span.y, 1.0 - (1.0 - t) * (1.0 - t))
		var c := _f_tone[i]
		c.a *= 1.0 - t * t
		var k := _f_kind[i]
		var at := _f_at[i]
		if k.x > 15.5:   # dust tears, it does not fade
			flats.add(Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), Vector3(at.x, level + 0.12, at.z)), _f_tone[i], Color(k.x, t, k.z, 0.0))
		else:
			flats.lay(at.x, level + 0.05, at.z, r, r, k.z, c, k.x, k.y)
		i += 1


func _step_bits(delta: float) -> void:
	bits.begin()
	drops.begin()
	var list := drops.lend(_b_n)   # the most numerous: their rows are written here, not through add()
	var at := 0
	var i := 0
	while i < _b_n:
		var age := _b_age[i] + delta
		var kind := _b_kind[i]
		var p := _b_at[i] + _b_vel[i] * delta
		if kind == PLANK and p.y < level and _b_vel[i].y < 0.0:   # it floats now
			kind = AFLOAT
			_b_kind[i] = AFLOAT
			age = 0.0
			_b_life[i] = _rng.randf_range(2.5, 4.5)
			_b_vel[i] = Vector3(_b_vel[i].x * 0.12, 0.0, _b_vel[i].z * 0.12)
			_flat(p, 0.2, 1.2, Color(FOAM, 0.8), 0.6, Vector3(1, 0.75, 0))
		var t := age / _b_life[i]
		if t >= 1.0 or (kind < DUST and p.y < level - 0.2):
			_b_n -= 1
			_b_age[i] = _b_age[_b_n]
			_b_life[i] = _b_life[_b_n]
			_b_at[i] = _b_at[_b_n]
			_b_vel[i] = _b_vel[_b_n]
			_b_size[i] = _b_size[_b_n]
			_b_tone[i] = _b_tone[_b_n]
			_b_kind[i] = _b_kind[_b_n]
			continue
		_b_age[i] = age
		var size := _b_size[i]
		match kind:
			AFLOAT:
				p.y = level + 0.04 + 0.06 * sin(age * 3.0 + size * 40.0) - maxf(0.0, t - 0.8) * 2.0
				_b_at[i] = p
				bits.add(Transform3D(Basis(Vector3.UP, size * 50.0 + age * 0.2).scaled(Vector3(size * 1.5, size * 0.7, size * 0.55)), p), _b_tone[i])
			PLANK, CHIP:
				_b_at[i] = p
				_b_vel[i].y -= GRAVITY * delta
				var s := size * (1.0 - t * t) if kind == CHIP else size
				bits.add(Transform3D(Basis(Vector3(0.6, 0.0, 0.8), age * 12.0 + size * 30.0).scaled(Vector3(s * (1.0 if kind == CHIP else 1.5), s, s * (1.0 if kind == CHIP else 0.6))), p), _b_tone[i])
			_:
				_b_at[i] = p
				_b_vel[i].y -= (GRAVITY if kind == DROP else 1.0) * delta
				var s := size * (1.0 - t * t)
				if kind == DROP:   # drawn out along its way
					var v := _b_vel[i]
					var long := v.length()
					var y := v / maxf(long, 0.01)
					var x := Vector3(y.y, -y.x, 0.0).normalized() if absf(y.z) < 0.95 else Vector3.RIGHT
					var z := x.cross(y) * s * 0.62
					x = x * s * 0.62
					y = y * s * (0.8 + long * 0.11)
					list[at] = Color(x.x, y.x, z.x, p.x)
					list[at + 1] = Color(x.y, y.y, z.y, p.y)
					list[at + 2] = Color(x.z, y.z, z.z, p.z)
				else:
					list[at] = Color(s, 0.0, 0.0, p.x)
					list[at + 1] = Color(0.0, s * 0.8, 0.0, p.y)
					list[at + 2] = Color(0.0, 0.0, s, p.z)
				list[at + 3] = _b_tone[i]
				list[at + 4] = Color(0, 0, 0, 0)
				at += Batch.ROWS
		i += 1
	drops.give(list, int(at / float(Batch.ROWS)))
	bits.flush()
	drops.flush()


# ---------------------------------------------------------------- inside

func _few(n: int) -> int:
	return ceili(n / 3.0) if low else (ceili(n * 0.5) if lean else n)


func _star(at: Vector3, r: float, tone: Color, dir := Vector2.ZERO) -> void:
	var i := _s_n
	if _s_n < STARS:
		_s_n += 1
	else:
		_old += 1
		i = _old % STARS
	_s_age[i] = 0.0
	_s_at[i] = at + Vector3(0, 1.0, 0.0)
	_s_r[i] = r
	_s_tone[i] = _shown(Color("ffbf2e") if tone == UI.GOLD else tone, 1.0)
	_s_dir[i] = dir


func _flat(at: Vector3, r0: float, r1: float, tone: Color, life: float, kind: Vector3) -> void:
	var i := _f_n
	if _f_n < FLATS:
		_f_n += 1
	else:
		_old += 1
		i = _old % FLATS
	_f_age[i] = 0.0
	_f_life[i] = life
	_f_at[i] = at
	_f_span[i] = Vector2(r0, r1)
	_f_tone[i] = tone
	_f_kind[i] = kind


func _bit(at: Vector3, vel: Vector3, size: float, tone: Color, life: float, kind: int) -> void:
	var i := _b_n
	if _b_n < BITS:
		_b_n += 1
	else:
		_old += 1
		i = _old % BITS
	_b_age[i] = 0.0
	_b_life[i] = life
	_b_at[i] = at
	_b_vel[i] = vel
	_b_size[i] = size
	_b_tone[i] = Color(tone, 1.0)
	_b_kind[i] = kind


func _spray(at: Vector3, dir: Vector2, tone: Color, n: int, slow: float, fast: float, size: float, kind: int) -> void:
	if calm and not low:
		return
	var round_ := dir.is_zero_approx()
	var out := 0.45 if kind == DROP and slow > 8.0 else 0.7   # a fountain goes up, the rest also out
	for k in n:
		var way := Vector2.from_angle(_rng.randf() * TAU) if round_ else dir.normalized().rotated(_rng.randf_range(-0.6, 0.6))
		var v := _rng.randf_range(slow, fast)
		_bit(at, Vector3(way.x * v * out, v * (0.35 if kind == DUST else 0.9), way.y * v * out), size * _rng.randf_range(0.7, 1.3), tone,
			_rng.randf_range(0.45, 0.8) if kind != PLANK else 4.0, kind)


## Drops in a ring, all thrown outwards: reads as one shape, not as noise.
func _crown(at: Vector3, n: int, r: float, out: float, up: float, size: float) -> void:
	if calm and not low:
		return
	var a0 := _rng.randf() * TAU
	for k in n:
		var way := Vector2.from_angle(a0 + TAU * k / n)
		var v := _rng.randf_range(0.85, 1.1)
		_bit(at + Vector3(way.x * r, 0.1, way.y * r), Vector3(way.x * out * v, up * v, way.y * out * v), size * (1.15 if k % 2 == 0 else 0.7), FOAM, 0.85, DROP)
