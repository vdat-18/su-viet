extends Node3D
## Weather and fire, for every battle: rain, wind, embers from the scene file ("fx"), and what rules and events ask for:
##   flame(at, size)   a fire, asked for EVERY frame it burns        smoke(at, size)   one puff; call it now and then
##   burst(at, size)   a shell goes into the ground                 glint(at)          a find that twinkles, every frame
## `at` is in metres of the world (Coords.to3). Cosmetic: own random numbers, nothing under reduced motion except a still
## flame, a third of everything with lighter effects. Two draw calls (flat quads, toon puffs) and none when it is calm.

const Coords := preload("res://src/view3d/coords.gd")
const Batch := preload("res://src/view3d/batch.gd")
const Fx3D := preload("res://src/view3d/fx3d.gd")
const PUFFS := 90
const RAIN := 260          # streaks at rain 1
const LEAVES := 40         # at wind 1
const SPARKS := 60         # at embers 1
const PALE := Color(0.95, 0.98, 1.0, 0.85)   # strokes of rain
const DARK := Color(0.62, 0.72, 0.80, 0.55)
const PLAIN := Color(0, 0, 0, 0)
const EARTH := Color("7a5a38")

var rain := 0.0
var wind := 0.0
var embers := 0.0
var low := false
var lean := false   # a slow machine (pace.gd)
var calm := false
var light := Color.WHITE   # the hour (world/land.gd): a fire keeps its own colour in the dark
var sun := Vector3(-0.7, 0.66, 0.16)   # where it stands (world/light.gd), by night the moon
var mist := Color("e8dcc0")
var lamps: Array[Vector4] = []   # x, z, metres, strength: the lights of this frame (world/field.gd)
var land := true
var foggy := false
var quads: Batch           # streaks, sparks, leaves, scorched ground
var puffs: Batch           # smoke, flames, clods
var _t := 0.0
var _eye := Basis()        # how the camera is turned
var _rng := RandomNumberGenerator.new()
var _fires: Array = []     # [at, size] of this frame
var _glints: Array = []
var _live: Array = []      # puffs: {p, v, t, life, s, grow, tone, fall}
var _seeds := PackedVector3Array()   # where each streak of rain has its place
var _spots: Array = []     # {p, r, t}


func _init() -> void:
	quads = Batch.new(Fx3D.quad_mesh(), 64)
	puffs = Batch.new(Fx3D.drop_mesh(), 32)
	add_child(quads)
	add_child(puffs)


## {"rain": 0..1, "wind": 0..1, "embers": 0..1}; a rule may call it again at any time.
func weather(d: Dictionary) -> void:
	rain = clampf(float(d.get("rain", rain)), 0.0, 1.0)
	wind = clampf(float(d.get("wind", wind)), 0.0, 1.0)
	embers = clampf(float(d.get("embers", embers)), 0.0, 1.0)


func flame(at: Vector3, size := 1.0) -> void:
	_fires.append([at, size])


func glint(at: Vector3) -> void:
	_glints.append(at)


func smoke(at: Vector3, size := 1.0, tone := Color("8d867a")) -> void:
	if not calm:
		_puff(at, Vector3(0.5 + 2.5 * wind, 2.4, 0.0) * _rng.randf_range(0.8, 1.2), 2.6, 0.55 * size, 1.5 * size, tone, 0.0)


func burst(at: Vector3, size := 1.0) -> void:
	for i in range(_spots.size() - 1, -1, -1):   # one scorched ring where two fell in the same hole
		if _spots[i]["p"].distance_to(at) < size:
			_spots.remove_at(i)
	_spots.append({"p": at, "r": 1.9 * size, "t": 0.0})
	if _spots.size() > 12:
		_spots.pop_front()
	if calm:
		return
	for i in 4 if low else 11:
		var a := TAU * i / 11.0 + _rng.randf()
		_puff(at, Vector3(cos(a) * 3.2, _rng.randf_range(7.0, 13.0), sin(a) * 3.2) * sqrt(size), 1.0, 0.45 * size, 0.1, EARTH.darkened(_rng.randf() * 0.35), 22.0)
	for i in 2 if low else 4:
		_puff(at + Vector3(_rng.randf_range(-1, 1), 0.6, _rng.randf_range(-1, 1)) * size, Vector3(_rng.randf_range(-1, 1), 2.6, 0.3), 1.9, 0.7 * size, 1.9 * size, Color("a3937a"), 0.0)


func _puff(p: Vector3, v: Vector3, life: float, s: float, grow: float, tone: Color, fall: float) -> void:
	if _live.size() >= PUFFS:
		_live.pop_front()
	_live.append({"p": p, "v": v, "t": 0.0, "life": life, "s": s, "grow": grow, "tone": tone, "fall": fall})


## `eye` the camera, `focus` what it looks at, `dist` from how far.
func step(delta: float, eye: Transform3D, focus: Vector3, dist: float, level := 0.0) -> void:
	_t += delta
	_eye = eye.basis
	quads.begin()
	puffs.begin()
	var i := _spots.size() - 1
	while i >= 0:
		var q: Dictionary = _spots[i]
		q["t"] += delta
		if q["t"] > 9.0:
			_spots.remove_at(i)
		else:
			quads.lay(q["p"].x, level + 0.06, q["p"].z, q["r"], q["r"], 0.0, Color(0.2, 0.13, 0.08, 0.5 * (1.0 - smoothstep(6.0, 9.0, q["t"]))), 0.0, 0.0)
		i -= 1
	i = _live.size() - 1
	while i >= 0:
		var q: Dictionary = _live[i]
		q["t"] += delta
		var k: float = q["t"] / q["life"]
		if k >= 1.0 or (q["fall"] > 0.0 and q["p"].y < level):
			_live.remove_at(i)
		else:
			q["v"].y -= q["fall"] * delta
			q["p"] += q["v"] * delta
			var s: float = lerpf(q["s"], q["grow"], k) * (smoothstep(1.0, 0.6, k) if q["fall"] <= 0.0 else 1.0)
			puffs.add(Transform3D(Basis(Vector3.UP, k + i).scaled(Vector3(s, s * 0.85, s)), q["p"]), q["tone"], Color(0, 0.0 if q["fall"] > 0.0 else 9.0 + minf(0.35 + k * 0.6, 0.98), 0, 0))   # smoke is thin from the start
		i -= 1
	_burn(delta, level)
	_twinkle(eye)
	if not calm:
		_fall(eye, focus, dist, level)
	if not low and not lean:
		_shimmer(eye, focus, level)
	quads.flush()
	puffs.flush()


## Three tongues, one in the other, that lick at their own pace: a flame of the folk prints, not a cloud of sparks.
func _burn(delta: float, level: float) -> void:
	var own := Color(1.15 / maxf(light.r, 0.35), 1.15 / maxf(light.g, 0.35), 1.15 / maxf(light.b, 0.35))
	var dark := light.g < 0.8
	for f: Array in _fires:
		var at: Vector3 = f[0]
		var size: float = f[1]
		var ph := at.x * 1.7 + at.z
		_glow(at + Vector3(0, 1.3 * size, 0), (5.2 if dark else 3.4) * size, Color(1.0, 0.66, 0.28, (0.50 if dark else 0.30) * (1.0 if calm else 0.9 + 0.1 * sin(_t * 7.0 + ph))))
		for j in 0 if calm or low else 6:   # sparks that it lets go
			var k := fposmod(_t * (0.55 + 0.06 * j) + _h(j, ph), 1.0)
			var s := 0.16 * size * (1.0 - k)
			var p := at + Vector3((_h(j, 3.0) - 0.5) * 1.6 + sin(k * 6.0 + j) * 0.5 + k * k * (0.8 + 5.0 * wind), 1.6 + k * 5.5, (_h(j, 4.0) - 0.5) * 1.2) * size
			quads.add(Transform3D(_eye.x * s, _eye.z, -_eye.y * s, p), Color(1.0, 0.80, 0.36, 0.95), PLAIN)
		for j in 2 if low else 4:
			var lick := 1.0 if calm else 1.0 + 0.28 * sin(_t * (9.0 + j * 2.3) + ph + j * 2.1)
			var off := Vector3([0.0, -0.5, 0.52, 0.06][j], 0.0, [0.0, 0.18, 0.1, 0.34][j]) * size
			var tall: float = [2.5, 1.5, 1.7, 1.35][j] * size * lick
			var wide: float = [1.0, 0.72, 0.68, 0.6][j] * size
			var lean := Basis(Vector3.BACK, -0.35 * wind - (0.0 if calm else 0.10 * sin(_t * 5.0 + j + ph)))
			var tone: Color = [Color("e2582a"), Color("ef7d2e"), Color("e2582a"), Color("ffd35a")][j]
			tone = Color(tone.r * own.r, tone.g * own.g, tone.b * own.b)
			puffs.add(Transform3D(lean.scaled_local(Vector3(wide, tall, wide)), at + off + Vector3(0, tall * 0.42, 0)),
				tone, Color(0, 0, 0.0 if j < 3 else 0.25, 0))
		for j in 3:   # its light on the ground, in printed rings
			quads.lay(at.x, level + 0.07 + j * 0.01, at.z, (3.3 - j * 0.9) * size, (2.8 - j * 0.8) * size, 0.0, Color(1.0, 0.62, 0.22, 0.10), 0.0, 0.0)
		if not calm and _rng.randf() < delta * (0.8 if low else 2.2):
			smoke(at + Vector3(0, 2.4 * size, 0), 0.8 * size, Color("6f675c"))
	_fires.clear()


## A soft round of light in the air, towards us.
func _glow(at: Vector3, r: float, tone: Color) -> void:
	quads.add(Transform3D(_eye.x * r, _eye.z, -_eye.y * r, at + _eye.z * 0.5), tone, Color(20.0, 0, 0, 0))


## What the light does in the air: a halo round every lamp of the night, broad beams between the trees, banks of mist along
## the far edge. A dozen quads in the batch that is there anyway; nothing over the hero.
func _shimmer(eye: Transform3D, focus: Vector3, level: float) -> void:
	var dark := light.g < 0.8
	if dark:
		for l in lamps:
			_glow(Vector3(l.x, level + 2.4, l.y), l.z * 0.5, Color(1.0, 0.76, 0.42, 0.62 * l.w * smoothstep(0.3, 0.65, l.w)))
	if land and not foggy and rain < 0.05:
		var way := Vector3(sun.x, sun.y, sun.z)
		var side := way.cross(eye.basis.z).normalized()
		var tone := Color(0.74, 0.84, 1.0, 0.26) if dark else Color(1.0, 0.94, 0.72, 0.20)
		for i in 4:
			var cell := Vector2(34.0, 30.0)
			var q := Vector2(floorf(focus.x / cell.x + i * 0.5) - i * 0.5 + 0.5, floorf((focus.z - 9.0) / cell.y + i * 0.27) - i * 0.27 + 0.5) * cell
			var h := _h(int(q.x * 3.0 + q.y * 7.0), 31.0)
			var p := Vector3(q.x + (h - 0.5) * 16.0, 0.0, q.y + (_h(i, h) - 0.5) * 8.0)
			var near := smoothstep(7.0, 17.0, Vector2(p.x - focus.x, p.z - focus.z).length())   # never over the fight
			var k := near * (0.55 if calm else 0.55 + 0.45 * sin(_t * 0.21 + h * 40.0))
			if k > 0.05:
				quads.add(Transform3D(side * (2.2 + 2.6 * h), eye.basis.z, -way * 11.0, p + way * 10.0), Color(tone, tone.a * k), Color(21.0, h, 0, 0))
	var thick := 0.20 + 0.22 * rain + (0.10 if dark else 0.0)
	for i in 3:
		var wide := 15.0 + 4.0 * i
		var x := _cell(Vector3(i * 37.0 + _t * (0.5 + 0.2 * i + 2.0 * wind), 0, 0), Vector3(110, 1, 1), focus).x
		var edge := 1.0 - smoothstep(36.0, 52.0, absf(x - focus.x))
		quads.add(Transform3D(eye.basis.x * wide, eye.basis.z, -eye.basis.y * 2.1, Vector3(x, level + 2.6 + 0.8 * i, -5.0 - 4.5 * i)),
			Color(mist.r * light.r, mist.g * light.g, mist.b * light.b, thick * edge), Color(22.0, i * 0.31, 0, 0))


func _twinkle(eye: Transform3D) -> void:
	for at: Vector3 in _glints:
		for j in 2:
			var k := 0.75 if calm else maxf(0.0, sin(_t * 3.1 + at.x + j * 1.9))
			var s := 0.9 * k * k
			for turn: float in [0.0, PI * 0.5]:   # a thin four-pointed star, towards us
				var x := eye.basis * Vector3(cos(turn), sin(turn), 0.0)
				var y := eye.basis * Vector3(-sin(turn), cos(turn), 0.0)
				quads.add(Transform3D(x * s * 0.16, eye.basis.z, y * s, at + Vector3(j * 1.1 - 0.5, 0.9 + j * 0.8, 0.0)), Color("fff0b0"), Color(0, 0, 0, 0))
	_glints.clear()


## Streaks, leaves and sparks belong to the world, not to the glass: each has its own cell of a box that goes with the
## camera in whole boxes, so they do not slide with him when he runs.
func _fall(eye: Transform3D, focus: Vector3, dist: float, level: float) -> void:
	var box := Vector3(dist * 1.5, 26.0, dist * 1.15)
	var part := 0.35 if low or lean else 1.0
	var n := int(RAIN * rain * part)
	var slant := 0.10 + 0.75 * wind
	if n > 0 and _seeds.size() < RAIN:
		for j in RAIN:
			_seeds.append(Vector3(_h(j, 1.0), _h(j, 2.0), _h(j, 3.0)))
	var way := Vector3(-slant, 1.0, 0.0).normalized()   # three lengths of stroke, worked out once: this is the longest loop here
	var west := focus.x - box.x * 0.5
	var north := focus.z - box.z * 0.62
	var drift := _t * 34.0 * slant - west
	var r0 := PackedColorArray()   # the rows of the three strokes; only the last number of each differs from drop to drop
	var r1 := PackedColorArray()
	var r2 := PackedColorArray()
	for k in 3:
		var x := eye.basis.x * (0.062 + 0.018 * k)
		var y := eye.basis.z
		var z := way * (1.3 + k * 1.0)
		r0.append(Color(x.x, y.x, z.x))
		r1.append(Color(x.y, y.y, z.y))
		r2.append(Color(x.z, y.z, z.z))
	if n > 0:
		var buf := quads.lend(n)
		var at := quads.count * Batch.ROWS
		var box_y := box.y
		for j in n:
			var h := _seeds[j]
			var c := r0[j % 3]
			c.a = west + fposmod(h.x * box.x + drift, box.x)
			buf[at] = c
			c = r1[j % 3]
			c.a = level + fposmod(h.y * box_y - _t * (32.0 + 6.0 * h.x), box_y)
			buf[at + 1] = c
			c = r2[j % 3]
			c.a = north + fposmod(h.z * box.z - north, box.z)
			buf[at + 2] = c
			buf[at + 3] = PALE if j % 3 == 0 else DARK
			buf[at + 4] = PLAIN
			at += Batch.ROWS
		quads.give(buf, n)
	for j in range(0, n, 4):   # where one has come down
		var beat := _t * 2.2 + _seeds[j].z
		var k := fposmod(beat, 1.0)
		quads.lay(west + fposmod(_h(j, 5.0 + floorf(beat)) * box.x - west, box.x), level + 0.08, north + fposmod(_h(j, 7.0 + floorf(beat)) * box.z - north, box.z), 0.15 + 0.55 * k, 0.15 + 0.55 * k, 0.0, Color(0.9, 0.92, 0.86, 0.5 * (1.0 - k)), 1.0, 0.72)
	for j in int(LEAVES * wind * part):
		var h := Vector3(_h(j, 11.0), _h(j, 12.0), _h(j, 13.0))
		var fast := 7.0 + 13.0 * wind * (0.6 + h.y)
		var p := _cell(Vector3(h.x * box.x + _t * fast, 0, h.z * box.z + sin(_t * 1.3 + h.x * 9.0) * 2.0), box, focus)
		p.y = level + 1.0 + h.y * 7.0 + sin(_t * 2.1 + h.z * 20.0) * 0.9
		var spin := Basis(Vector3(0.5, 0.7, 0.5).normalized(), _t * (4.0 + 5.0 * h.z) + h.x * 9.0)
		quads.add(Transform3D(spin.x * 0.36, spin.y, spin.z * 0.17, p), [Color("b7a04a"), Color("7f8f3e"), Color("a86f35")][j % 3], Color(0, 0, 0, 0))
	for j in int(SPARKS * embers * part):
		var h := Vector3(_h(j, 21.0), _h(j, 22.0), _h(j, 23.0))
		var k := fposmod(h.y + _t * (0.16 + 0.1 * h.x), 1.0)
		var p := _cell(Vector3(h.x * box.x + _t * (1.0 + 6.0 * wind) + sin(_t * 2.0 + h.z * 30.0), 0, h.z * box.z), box, focus)
		p.y = level + k * 13.0
		var s := 0.17 * (1.0 - k) * (0.6 + 0.4 * sin(_t * 9.0 + h.x * 40.0))
		quads.add(Transform3D(eye.basis.x * s, eye.basis.z, -eye.basis.y * s, p), Color(1.0, 0.62, 0.2, 0.95), Color(0, 0, 0, 0))


static func _h(j: int, salt: float) -> float:
	return fposmod(sin(j * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


static func _cell(p: Vector3, box: Vector3, focus: Vector3) -> Vector3:
	var from := focus - Vector3(box.x * 0.5, 0.0, box.z * 0.62)
	return Vector3(from.x + fposmod(p.x - from.x, box.x), p.y, from.z + fposmod(p.z - from.z, box.z))
