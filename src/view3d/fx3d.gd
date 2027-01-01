extends Node3D
## Things that fly and fade: water drops, wood chips, the flash of a blow, rings, dust, wakes. Cosmetic only, its own
## random numbers. hit_fx.gd hands over its marks here (cut / chips / star / blot / ring, same arguments); the view asks
## for splash(), wood(), dust(), wake(), mark(). Fixed pools: the oldest entry is overwritten, nothing is allocated.

const Coords := preload("res://src/view3d/coords.gd")
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Batch := preload("res://src/view3d/batch.gd")
const Access := preload("res://src/core/access.gd")
const FLAT := preload("res://src/view3d/shaders/flat.gdshader")
const BITS := 120
const FLATS := 48
const STARS := 8
const GRAVITY := 20.0

var level := 0.0           # height of the water or the ground (view3d.gd)
var water := true
var low := false
var bits: Batch            # chips of wood and ink
var drops: Batch           # drops of water, puffs of dust
var stars: Batch           # the flash of a blow, turned to the camera
var flats: Batch           # everything that lies on the water; view3d.gd adds shadows to it too
var _rng := RandomNumberGenerator.new()

var _b_age := PackedFloat32Array()
var _b_life := PackedFloat32Array()
var _b_at := PackedVector3Array()
var _b_vel := PackedVector3Array()
var _b_size := PackedFloat32Array()
var _b_tone := PackedColorArray()
var _b_wet := PackedByteArray()       # 1 = a drop, 2 = dust
var _b_next := 0
var _b_left := 0.0

var _f_age := PackedFloat32Array()
var _f_life := PackedFloat32Array()
var _f_at := PackedVector3Array()
var _f_span := PackedVector2Array()   # radius from, to
var _f_tone := PackedColorArray()
var _f_kind := PackedVector3Array()   # shape, inner radius, yaw
var _f_next := 0

var _s_age := PackedFloat32Array()
var _s_at := PackedVector3Array()
var _s_r := PackedFloat32Array()
var _s_tone := PackedColorArray()
var _s_next := 0


func _init() -> void:
	for a in [_b_age, _b_life, _b_at, _b_vel, _b_size, _b_tone, _b_wet]:
		a.resize(BITS)
	for a in [_f_age, _f_life, _f_at, _f_span, _f_tone, _f_kind]:
		a.resize(FLATS)
	for a in [_s_age, _s_at, _s_r, _s_tone]:
		a.resize(STARS)
	_b_age.fill(-1.0)
	_f_age.fill(-1.0)
	_s_age.fill(-1.0)


func setup(on_water: bool) -> void:
	water = on_water
	bits = Batch.new(chip_mesh(), BITS)
	drops = Batch.new(drop_mesh(), BITS)
	stars = Batch.new(star_mesh(), STARS)
	flats = Batch.new(quad_mesh(), 128)
	for b in [bits, drops, stars, flats]:
		add_child(b)


# ---------------------------------------------------------------- the little meshes (about 1 m across)

static func chip_mesh() -> Mesh:
	var k := MeshKit.new()
	k.solid(PackedVector3Array([Vector3(-0.5, 0, -0.2), Vector3(0.5, 0, -0.1), Vector3(0.1, 0, 0.35), Vector3(0, 0.22, 0)]),
		PackedInt32Array([0, 1, 2, 0, 3, 1, 1, 3, 2, 2, 3, 0]))
	return k.commit()


static func drop_mesh() -> Mesh:
	var k := MeshKit.new()
	k.ball(0.5, Vector3.ZERO, 5, 3)
	return k.commit()


## The twelve-ray sun of the bronze drum, flat, looking along +Z.
static func star_mesh() -> Mesh:
	var k := MeshKit.new()
	var ring := PackedVector3Array()
	for i in 24:
		var a := TAU * i / 24.0
		ring.append(Vector3(cos(a), sin(a), 0.0) * (1.0 if i % 2 == 0 else 0.5))
	var far := PackedVector3Array()
	for p in ring:
		far.append(p + Vector3(0, 0, -0.08))
	k._rings([ring, far], true)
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
	_star(Coords.to3(at, level + 1.6), 1.1, tone)
	chips(at, dir, tone, n)


func chips(at: Vector2, dir: Vector2, tone: Color, n: int) -> void:
	_spray(Coords.to3(at, level + 1.2), dir, tone, _few(n), 5.0, 10.0, 0.42, 0)
	if water:
		_spray(Coords.to3(at, level + 0.2), dir, UI.PAPER_LIGHT, _few(ceili(n * 0.6)), 4.0, 8.0, 0.3, 1)


func star(at: Vector2, r := 54.0, tone := UI.GOLD) -> void:
	_star(Coords.to3(at, level + 2.2), r * Coords.M * 0.5, tone)


func blot(at: Vector2, r := 22.0) -> void:
	if water:
		splash(Coords.to3(at, level), r / 22.0)
	else:
		mark(at, r * 0.1, r * 0.13, Color(UI.INK, 0.5), 0.5, 0.0)


func ring(at: Vector2, r0: float, r1: float, tone := UI.GOLD) -> void:
	mark(at, r0 * Coords.M, r1 * Coords.M, tone, 0.3, 0.86)


# ---------------------------------------------------------------- what the view asks for (metres)

## Something heavy meets the water: a crown of drops and two rings. `size` 1 = a small boat.
func splash(at: Vector3, size := 1.0) -> void:
	_spray(Vector3(at.x, level, at.z), Vector2.ZERO, UI.PAPER_LIGHT, _few(int(7 + 5 * size)), 3.0 * size, 8.0 * size, 0.5 * sqrt(size), 1)
	_flat(at, 0.6 * size, 3.4 * size, Color(UI.PAPER_LIGHT, 0.9), 0.75, Vector3(1, 0.84, 0))
	_flat(at, 0.3 * size, 2.0 * size, Color(UI.PAPER_LIGHT, 0.7), 0.95, Vector3(1, 0.8, 0))


func wood(at: Vector3, n := 8) -> void:
	_spray(at, Vector2.ZERO, Color("a8763e"), _few(n), 4.0, 11.0, 0.8, 0)


func dust(at: Vector2, dir := Vector2.ZERO) -> void:
	_spray(Coords.to3(at, level + 0.3), dir, UI.PAPER_LIGHT if water else Color("d8b98a"), _few(4), 1.5, 4.0, 0.6, 1 if water else 2)


## The two arms of foam behind a boat; called a few times a second while it moves. `width` in metres.
func wake(at: Vector2, heading: float, width: float, strength: float) -> void:
	_flat(Coords.to3(at, level), width, width * 1.25, Color(UI.PAPER_LIGHT, 0.55 * strength), 0.5, Vector3(2, 0.3, Coords.yaw(heading)))


## A disc (inner 0) or ring that grows from r0 to r1 metres and fades.
func mark(at: Vector2, r0: float, r1: float, tone: Color, life: float, inner: float) -> void:
	_flat(Coords.to3(at, level), r0, r1, tone, life, Vector3(1.0 if inner > 0.0 else 0.0, inner, 0))


# ---------------------------------------------------------------- frame

## `facing`: the camera's basis, for the flashes.
func step(delta: float, facing: Basis) -> void:
	bits.begin()
	drops.begin()
	if _b_left > 0.0:
		_b_left -= delta
		for i in BITS:
			if _b_age[i] < 0.0:
				continue
			_b_age[i] += delta
			var t := _b_age[i] / _b_life[i]
			var p := _b_at[i] + _b_vel[i] * delta
			if t >= 1.0 or (p.y < level - 0.2 and _b_wet[i] != 2):
				_b_age[i] = -1.0
				continue
			_b_at[i] = p
			_b_vel[i].y -= (GRAVITY if _b_wet[i] != 2 else 1.0) * delta
			var s := _b_size[i] * (1.0 - t * t)
			if _b_wet[i] > 0:
				drops.add(Transform3D(Basis.from_scale(Vector3(s, s * 1.3, s)), p), _b_tone[i])
			else:
				var spin := Basis(Vector3(0.6, 0.0, 0.8), _b_age[i] * 14.0 + i).scaled(Vector3(s, s, s))
				bits.add(Transform3D(spin, p), _b_tone[i])
	bits.flush()
	drops.flush()
	stars.begin()
	for i in STARS:
		if _s_age[i] < 0.0:
			continue
		_s_age[i] += delta
		var t := _s_age[i] / 0.16
		if t >= 1.0:
			_s_age[i] = -1.0
			continue
		var s := _s_r[i] * (0.55 + 0.45 * minf(t * 3.0, 1.0)) * (1.0 - maxf(0.0, t - 0.6) * 2.0)
		stars.add(Transform3D(facing * Basis(Vector3.BACK, i * 0.3).scaled(Vector3(s, s, s)), _s_at[i]), _s_tone[i])
	stars.flush()
	for i in FLATS:
		if _f_age[i] < 0.0:
			continue
		_f_age[i] += delta
		var t := _f_age[i] / _f_life[i]
		if t >= 1.0:
			_f_age[i] = -1.0
			continue
		var r := lerpf(_f_span[i].x, _f_span[i].y, 1.0 - (1.0 - t) * (1.0 - t))
		var c := _f_tone[i]
		c.a *= 1.0 - t * t
		var long := r * 2.0 if _f_kind[i].x > 1.5 else r
		flats.add(Transform3D(Basis(Vector3.UP, _f_kind[i].z).scaled_local(Vector3(r, 1, long)), Vector3(_f_at[i].x, level + 0.05, _f_at[i].z)), c, Color(_f_kind[i].x, _f_kind[i].y, 0, 0))


# ---------------------------------------------------------------- inside

func _few(n: int) -> int:
	return ceili(n / 3.0) if low else n


func _star(at: Vector3, r: float, tone: Color) -> void:
	var i := _s_next
	_s_next = (_s_next + 1) % STARS
	_s_age[i] = 0.0
	_s_at[i] = at + Vector3(0, 1.0, 0.8)   # a little towards the camera: not inside the hull
	_s_r[i] = r
	_s_tone[i] = Color(tone, 1.0)


func _flat(at: Vector3, r0: float, r1: float, tone: Color, life: float, kind: Vector3) -> void:
	var i := _f_next
	_f_next = (_f_next + 1) % FLATS
	_f_age[i] = 0.0
	_f_life[i] = life
	_f_at[i] = at
	_f_span[i] = Vector2(r0, r1)
	_f_tone[i] = tone
	_f_kind[i] = kind


func _spray(at: Vector3, dir: Vector2, tone: Color, n: int, slow: float, fast: float, size: float, wet: int) -> void:
	if Access.reduce_motion() and not low:
		return
	var round_ := dir.is_zero_approx()
	for k in n:
		var i := _b_next
		_b_next = (_b_next + 1) % BITS
		var way := Vector2.from_angle(_rng.randf() * TAU) if round_ else dir.normalized().rotated(_rng.randf_range(-0.6, 0.6))
		var v := _rng.randf_range(slow, fast)
		_b_age[i] = 0.0
		_b_life[i] = _rng.randf_range(0.45, 0.8)
		_b_at[i] = at
		_b_vel[i] = Vector3(way.x * v * 0.7, v * (0.35 if wet == 2 else 0.9), way.y * v * 0.7)
		_b_size[i] = size * _rng.randf_range(0.7, 1.3)
		_b_tone[i] = Color(tone, 1.0)
		_b_wet[i] = wet
		_b_left = maxf(_b_left, _b_life[i])
