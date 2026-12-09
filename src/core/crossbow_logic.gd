extends RefCounted
## Pure rules of "No than Co Loa" (the Co Loa crossbow shooter). Preload this file; it has no class_name.
##   const CB := preload("res://src/core/crossbow_logic.gd")
##   var g = CB.new(); g.setup(seed, easy)         # no Save access, no nodes, no scene tree
##   g.start()                                     # wave 1 banner, then the fight
##   g.fire(angle_deg, power)                      # power 0..1; returns arrows fired (0 while the crossbow is being re-strung)
##   g.step(CB.STEP)                               # one fixed 1/30 s tick
##   g.choose_upgrade(id)                          # between waves (g.offers has 3 ids, picked with the seed)
##   g.phase  "ready" | "banner" | "fight" | "upgrade" | "won" | "lost"
## World: 1000 x 500 units, y down. The wall is on the left (x < WALL_X); the archer stands at ORIGIN.
## Everything is pooled in arrays: at most MAX_ARROWS arrows, MAX_ENEMIES enemies, MAX_ROCKS rocks.
## The game is GAME-ONLY numbers: the story is a legend, the numbers are not history (see src/data/crossbow.json).
## Rules in short: arrows follow a parabola. A hit on the head (top part of a body) does double damage and +10.
## A miss costs nothing but the crossbow needs a short time to be strung again (cd_len). Enemies walk to the wall
## and hit it every few seconds; towers throw rocks at the wall (an arrow can break a rock). Wall at 0 = lost.
## 8 waves; the last has the enemy general: when he falls his army runs away.

const PATH := "res://src/data/crossbow.json"
const STEP := 1.0 / 30.0
const W := 1000.0
const H := 500.0
const WALL_X := 150.0
const ORIGIN := Vector2(112.0, 322.0)
const GROUND_Y := 404.0
const RIVER_Y := 468.0
const GRAV := 620.0
const SPEED_MIN := 300.0
const SPEED_MAX := 880.0
const MIN_POWER := 0.15
const ANGLE_MIN := -45.0
const ANGLE_MAX := 80.0
const SPREAD := 3.0          # degrees between neighbouring arrows of one volley
const MAX_ARROWS := 40
const MAX_ENEMIES := 40
const MAX_ROCKS := 6
const MAX_EVENTS := 80
const WAVES := 8
const SPAWN_X := 990.0
const BANNER := 1.8
const HEAD_BONUS := 10
const ROCK_BONUS := 10
const ROCK_R := 15.0
const ROCK_FLIGHT := 1.7
const DOT_GAP := 0.07
const MAX_VOLLEY := 7
const UP_MAX := {"multi": 5, "pierce": 3, "fast": 4, "wall": 3, "heavy": 2, "aim": 2, "repair": 99}
const UP_IDS: Array[String] = ["multi", "pierce", "fast", "wall", "heavy", "aim", "repair"]

## sp speed (units/s), hp, w/h body size, pts score for a kill, dmg wall damage per blow, per seconds between blows
## (towers: between rocks), head = top fraction of the body that counts as "head", lane 1 = river.
const TYPES := {
	"foot": {"sp": 52.0, "hp": 1, "w": 22.0, "h": 36.0, "pts": 10, "dmg": 1, "per": 1.5, "head": 0.30, "lane": 0},
	"cav": {"sp": 105.0, "hp": 2, "w": 42.0, "h": 46.0, "pts": 25, "dmg": 2, "per": 1.8, "head": 0.35, "lane": 0},
	"boat": {"sp": 40.0, "hp": 4, "w": 56.0, "h": 34.0, "pts": 40, "dmg": 2, "per": 2.2, "head": 0.40, "lane": 1},
	"ladder": {"sp": 44.0, "hp": 3, "w": 28.0, "h": 58.0, "pts": 35, "dmg": 1, "per": 1.2, "head": 0.25, "lane": 0},
	"captain": {"sp": 48.0, "hp": 4, "w": 30.0, "h": 46.0, "pts": 120, "dmg": 2, "per": 1.6, "head": 0.30, "lane": 0},
	"tower": {"sp": 40.0, "hp": 5, "w": 40.0, "h": 78.0, "pts": 70, "dmg": 2, "per": 4.5, "head": 0.30, "lane": 0},
	"general": {"sp": 34.0, "hp": 12, "w": 52.0, "h": 64.0, "pts": 400, "dmg": 3, "per": 2.0, "head": 0.30, "lane": 0},
}

## Per wave: groups [type, count, first spawn (s), gap (s)].
const WAVE_TABLE := [
	[["foot", 5, 1.0, 2.2]],
	[["foot", 6, 1.0, 1.8], ["cav", 2, 6.0, 3.0]],
	[["foot", 5, 1.0, 1.8], ["boat", 3, 3.0, 4.0]],
	[["foot", 6, 1.0, 1.6], ["cav", 3, 5.0, 2.5], ["captain", 1, 9.0, 1.0]],
	[["ladder", 4, 1.0, 2.5], ["foot", 6, 2.0, 1.8], ["tower", 1, 4.0, 1.0]],
	[["boat", 3, 1.0, 4.0], ["cav", 4, 3.0, 2.2], ["foot", 6, 2.0, 1.5], ["tower", 1, 6.0, 1.0]],
	[["ladder", 5, 1.0, 2.0], ["cav", 5, 3.0, 2.0], ["foot", 8, 2.0, 1.3], ["tower", 2, 5.0, 3.0]],
	[["general", 1, 2.0, 1.0], ["captain", 2, 6.0, 6.0], ["cav", 4, 4.0, 2.5], ["boat", 2, 3.0, 5.0],
		["ladder", 4, 5.0, 2.5], ["foot", 8, 2.0, 1.5], ["tower", 1, 8.0, 1.0]],
]

static var _cache: Dictionary = {}

var rng := RandomNumberGenerator.new()
var seed_value := 0
var easy := false
var phase := "ready"
var wave := 0
var time := 0.0
var score := 0
var kills := 0
var heads := 0
var shots := 0           # volleys fired
var arrows_fired := 0
var hits := 0
var rocks_broken := 0
var wall_hp := 24
var wall_max := 24
var cd := 0.0
var cd_len := 0.9
var volley := 2
var pierce := 0
var dmg := 1
var aim_lvl := 0
var taken: Dictionary = {}
var offers: Array = []
var events: Array = []     # [name, x, y, value]; the screen drains it (clear) after each step
var banner_t := 0.0
var spawn_t := 0.0
var queue: Array = []
var qi := 0
var next_id := 1

# arrows (parallel arrays + count)
var ax := PackedFloat32Array()
var ay := PackedFloat32Array()
var avx := PackedFloat32Array()
var avy := PackedFloat32Array()
var a_pl := PackedInt32Array()       # hits left (pierce + 1)
var a_hit := PackedInt32Array()      # ids already hit, 4 slots per arrow
var a_nh := PackedInt32Array()
var na := 0
# rocks
var rx := PackedFloat32Array()
var ry := PackedFloat32Array()
var rvx := PackedFloat32Array()
var rvy := PackedFloat32Array()
var nr := 0
# enemies: a pool of dictionaries, "on" marks the used ones
var en: Array = []
var n_active := 0


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func facts() -> Array:
	return data().get("facts", [])


func _init() -> void:
	ax.resize(MAX_ARROWS)
	ay.resize(MAX_ARROWS)
	avx.resize(MAX_ARROWS)
	avy.resize(MAX_ARROWS)
	a_pl.resize(MAX_ARROWS)
	a_hit.resize(MAX_ARROWS * 4)
	a_nh.resize(MAX_ARROWS)
	rx.resize(MAX_ROCKS)
	ry.resize(MAX_ROCKS)
	rvx.resize(MAX_ROCKS)
	rvy.resize(MAX_ROCKS)
	for i in MAX_ENEMIES:
		en.append({"on": false, "id": 0, "t": "foot", "x": 0.0, "fy": 0.0, "w": 0.0, "h": 0.0, "hp": 0, "hpmax": 0,
			"sp": 0.0, "stop": 0.0, "cool": 0.0, "per": 1.0, "dmg": 1, "head": 0.3, "pts": 0, "fl": 0.0, "at": false})


func setup(seed_: int, easy_: bool = false) -> void:
	seed_value = seed_
	easy = easy_
	rng.seed = seed_
	phase = "ready"
	wave = 0
	time = 0.0
	score = 0
	kills = 0
	heads = 0
	shots = 0
	arrows_fired = 0
	hits = 0
	rocks_broken = 0
	wall_max = 36 if easy else 24
	wall_hp = wall_max
	cd = 0.0
	cd_len = 0.75 if easy else 1.1
	volley = 3 if easy else 2
	pierce = 0
	dmg = 1
	aim_lvl = 1 if easy else 0
	taken = {}
	offers = []
	events = []
	banner_t = 0.0
	spawn_t = 0.0
	queue = []
	qi = 0
	next_id = 1
	_clear_field()


func _clear_field() -> void:
	na = 0
	nr = 0
	n_active = 0
	for e: Dictionary in en:
		e["on"] = false


func ev(name: String, x: float, y: float, v: int = 0) -> void:
	if events.size() < MAX_EVENTS:
		events.append([name, x, y, v])


## Begin wave 1 (from "ready").
func start() -> void:
	if phase == "ready":
		_begin_wave()


func _begin_wave() -> void:
	wave += 1
	phase = "banner"
	banner_t = BANNER
	spawn_t = 0.0
	qi = 0
	queue = []
	_clear_field()
	for g: Array in WAVE_TABLE[wave - 1]:
		var cnt := int(g[1])
		if easy and g[0] != "general":
			cnt = maxi(1, roundi(cnt * 0.8))
		elif not easy and g[0] != "general" and g[0] != "tower":
			cnt = roundi(cnt * 1.4)
		for k in cnt:
			queue.append([float(g[2]) + float(g[3]) * k + rng.randf() * 0.4, str(g[0]), rng.randf()])
	queue.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	ev("wave", 0.0, 0.0, wave)


func _spawn(type: String, jit: float) -> bool:
	var d: Dictionary = {}
	for e: Dictionary in en:
		if not e["on"]:
			d = e
			break
	if d.is_empty():
		return false
	var T: Dictionary = TYPES[type]
	var k := 1.25 if easy else 1.0
	d["on"] = true
	d["id"] = next_id
	next_id += 1
	d["t"] = type
	d["w"] = float(T["w"]) * k
	d["h"] = float(T["h"]) * k
	var hp := int(T["hp"])
	if easy and (type == "captain" or type == "general"):
		hp = ceili(hp * 0.7)
	d["hp"] = hp
	d["hpmax"] = hp
	d["sp"] = float(T["sp"]) * (0.85 if easy else 1.15)
	d["x"] = SPAWN_X
	d["fy"] = (RIVER_Y + jit * 6.0 - 3.0) if int(T["lane"]) == 1 else (GROUND_Y + jit * 14.0 - 4.0)
	if type == "tower":
		d["stop"] = 640.0 + jit * 100.0
	else:
		d["stop"] = WALL_X + float(d["w"]) * 0.5 + 4.0 + jit * 18.0
	d["per"] = float(T["per"]) * (1.3 if easy else 1.0)
	d["cool"] = 0.0
	d["dmg"] = int(T["dmg"])
	d["head"] = float(T["head"])
	d["pts"] = int(T["pts"])
	d["fl"] = 0.0
	d["at"] = false
	n_active += 1
	return true


## Fire a volley. Returns the number of arrows launched (0: still stringing, too weak a pull, or no free arrow).
func fire(angle_deg: float, power: float) -> int:
	if phase != "fight" and phase != "banner":
		return 0
	if cd > 0.0 or power < MIN_POWER:
		return 0
	var n := mini(volley, MAX_ARROWS - na)
	if n <= 0:
		return 0
	var v := speed_for(power)
	for i in n:
		var a := deg_to_rad(clampf(angle_deg, ANGLE_MIN, ANGLE_MAX) + (i - (n - 1) * 0.5) * SPREAD)
		var j := na
		ax[j] = ORIGIN.x
		ay[j] = ORIGIN.y
		avx[j] = cos(a) * v
		avy[j] = -sin(a) * v
		a_pl[j] = pierce + 1
		a_nh[j] = 0
		na += 1
	cd = cd_len
	shots += 1
	arrows_fired += n
	ev("shoot", ORIGIN.x, ORIGIN.y, n)
	return n


static func speed_for(power: float) -> float:
	return lerpf(SPEED_MIN, SPEED_MAX, clampf(power, 0.0, 1.0))


func dots() -> int:
	return 6 + 3 * aim_lvl


## The few dots shown while aiming: the middle arrow, every DOT_GAP seconds.
func preview(angle_deg: float, power: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var v := speed_for(power)
	var a := deg_to_rad(clampf(angle_deg, ANGLE_MIN, ANGLE_MAX))
	for k in range(1, dots() + 1):
		var t := k * DOT_GAP
		out.append(ORIGIN + Vector2(cos(a) * v * t, -sin(a) * v * t + 0.5 * GRAV * t * t))
	return out


## Angle (degrees) and power that make the middle arrow pass through (tx, ty): the flat solution with the most
## power. Vector2(-999, -999) when nothing in range works. Used by the test bot.
static func solve_shot(tx: float, ty: float) -> Vector2:
	var dx := tx - ORIGIN.x
	if dx < 20.0:
		return Vector2(-999.0, -999.0)
	for pi in 17:
		var p := 1.0 - pi * 0.05
		var v := speed_for(p)
		var k := GRAV * dx * dx / (2.0 * v * v)
		var c := k + ORIGIN.y - ty
		var disc := dx * dx - 4.0 * k * c
		if disc < 0.0:
			continue
		var u := (dx - sqrt(disc)) / (2.0 * k)
		var a := rad_to_deg(atan(u))
		if a >= ANGLE_MIN + 1.0 and a <= ANGLE_MAX:
			return Vector2(a, p)
	return Vector2(-999.0, -999.0)


func step(dt: float) -> void:
	if phase == "ready" or phase == "upgrade" or phase == "won" or phase == "lost":
		return
	time += dt
	if cd > 0.0:
		cd = maxf(0.0, cd - dt)
		if cd == 0.0:
			ev("strung", ORIGIN.x, ORIGIN.y, 0)
	if phase == "banner":
		banner_t -= dt
		if banner_t <= 0.0:
			phase = "fight"
		_step_arrows(dt)   # practice shots still fly during the banner
		return
	spawn_t += dt
	while qi < queue.size() and spawn_t >= float((queue[qi] as Array)[0]):
		var q: Array = queue[qi]
		if not _spawn(str(q[1]), float(q[2])):
			break
		qi += 1
	_step_enemies(dt)
	if phase != "fight":
		return
	_step_arrows(dt)
	_step_rocks(dt)
	if phase == "fight" and qi >= queue.size() and n_active == 0:
		_wave_done()


func _step_enemies(dt: float) -> void:
	for e: Dictionary in en:
		if not e["on"]:
			continue
		if float(e["fl"]) > 0.0:
			e["fl"] = maxf(0.0, float(e["fl"]) - dt)
		if not e["at"]:
			e["x"] = float(e["x"]) - float(e["sp"]) * dt
			if float(e["x"]) <= float(e["stop"]):
				e["x"] = e["stop"]
				e["at"] = true
				e["cool"] = float(e["per"]) * (1.2 if e["t"] == "ladder" else (0.5 if e["t"] == "tower" else 0.6))
				if e["t"] == "boat":
					ev("splash", float(e["x"]), float(e["fy"]), 0)
			continue
		e["cool"] = float(e["cool"]) - dt
		if float(e["cool"]) > 0.0:
			continue
		e["cool"] = float(e["cool"]) + float(e["per"])
		if e["t"] == "tower":
			_throw_rock(e)
		else:
			_hurt_wall(int(e["dmg"]), float(e["x"]))
			if phase == "lost":
				return


func _hurt_wall(d: int, x: float) -> void:
	if easy and d > 1:
		d -= 1
	wall_hp = maxi(0, wall_hp - d)
	ev("wall", x, 330.0, d)
	if wall_hp <= 0:
		phase = "lost"
		_clear_field()
		ev("lose", 0.0, 0.0, 0)


func _throw_rock(e: Dictionary) -> void:
	if nr >= MAX_ROCKS:
		return
	var sx := float(e["x"]) - 8.0
	var sy := float(e["fy"]) - float(e["h"])
	var tx := WALL_X - 4.0
	var ty := 330.0
	rx[nr] = sx
	ry[nr] = sy
	rvx[nr] = (tx - sx) / ROCK_FLIGHT
	rvy[nr] = (ty - sy - 0.5 * GRAV * ROCK_FLIGHT * ROCK_FLIGHT) / ROCK_FLIGHT
	nr += 1
	ev("throw", sx, sy, 0)


func _step_arrows(dt: float) -> void:
	var h := dt * 0.5
	var i := 0
	while i < na:
		var gone := false
		for _s in 2:
			ax[i] += avx[i] * h
			ay[i] += avy[i] * h + 0.5 * GRAV * h * h
			avy[i] += GRAV * h
			if _arrow_hits(i):
				gone = true
				break
		if not gone and (ay[i] > GROUND_Y + 80.0 or ax[i] > W + 40.0 or ax[i] < -40.0 or ay[i] < -900.0):
			gone = true
		if gone:
			na -= 1
			ax[i] = ax[na]
			ay[i] = ay[na]
			avx[i] = avx[na]
			avy[i] = avy[na]
			a_pl[i] = a_pl[na]
			a_nh[i] = a_nh[na]
			for k in 4:
				a_hit[i * 4 + k] = a_hit[na * 4 + k]
		else:
			i += 1


## Test arrow i against rocks and enemies. True when the arrow is used up.
func _arrow_hits(i: int) -> bool:
	var px := ax[i]
	var py := ay[i]
	for r in nr:
		var dx := rx[r] - px
		var dy := ry[r] - py
		if dx * dx + dy * dy < (ROCK_R + 4.0) * (ROCK_R + 4.0):
			_remove_rock(r)
			rocks_broken += 1
			score += ROCK_BONUS
			ev("crack", px, py, ROCK_BONUS)
			a_pl[i] -= 1
			return a_pl[i] <= 0
	for e: Dictionary in en:
		if not e["on"]:
			continue
		var fy := float(e["fy"])
		var eh := float(e["h"])
		if absf(px - float(e["x"])) > float(e["w"]) * 0.5 + 3.0 or py < fy - eh - 3.0 or py > fy + 2.0:
			continue
		var id := int(e["id"])
		var seen := false
		for k in mini(int(a_nh[i]), 4):
			if a_hit[i * 4 + k] == id:
				seen = true
		if seen:
			continue
		var head := py < fy - eh * (1.0 - float(e["head"]))
		e["hp"] = int(e["hp"]) - dmg * (2 if head else 1)
		e["fl"] = 0.12
		hits += 1
		if head:
			heads += 1
			score += HEAD_BONUS
			ev("head", px, py, HEAD_BONUS)
		else:
			ev("hit", px, py, 0)
		if int(e["hp"]) <= 0:
			_kill(e)
		if int(a_nh[i]) < 4:
			a_hit[i * 4 + int(a_nh[i])] = id
			a_nh[i] += 1
		a_pl[i] -= 1
		if a_pl[i] <= 0:
			return true
	return false


func _kill(e: Dictionary) -> void:
	e["on"] = false
	n_active -= 1
	kills += 1
	var pts := int(e["pts"])
	score += pts
	ev("kill", float(e["x"]), float(e["fy"]) - float(e["h"]) * 0.5, pts)
	if e["t"] == "captain":
		ev("boss", float(e["x"]), float(e["fy"]) - float(e["h"]), pts)
	elif e["t"] == "general":
		ev("rout", float(e["x"]), float(e["fy"]) - float(e["h"]), pts)
		for o: Dictionary in en:
			if o["on"]:
				o["on"] = false
		n_active = 0
		qi = queue.size()


func _remove_rock(r: int) -> void:
	nr -= 1
	rx[r] = rx[nr]
	ry[r] = ry[nr]
	rvx[r] = rvx[nr]
	rvy[r] = rvy[nr]


func _step_rocks(dt: float) -> void:
	var r := 0
	while r < nr:
		rx[r] += rvx[r] * dt
		ry[r] += rvy[r] * dt + 0.5 * GRAV * dt * dt
		rvy[r] += GRAV * dt
		if rx[r] <= WALL_X:
			var x := rx[r]
			_remove_rock(r)
			ev("boom", x, 330.0, 0)
			_hurt_wall(2, x)
			if phase == "lost":
				return
		elif ry[r] > GROUND_Y + 8.0:
			var x2 := rx[r]
			_remove_rock(r)
			ev("thud", x2, GROUND_Y, 0)
		else:
			r += 1


func _wave_done() -> void:
	na = 0
	nr = 0
	if wave >= WAVES:
		phase = "won"
		score += wall_hp * 5
		ev("win", 0.0, 0.0, 0)
		return
	phase = "upgrade"
	offers = make_offers()
	ev("clear", 0.0, 0.0, wave)


func can_take(id: String) -> bool:
	if not UP_MAX.has(id):
		return false
	if id == "multi" and volley >= MAX_VOLLEY:
		return false
	if id == "repair" and wall_hp >= wall_max:
		return false
	return int(taken.get(id, 0)) < int(UP_MAX[id])


## Three different upgrades, chosen with the game seed and the wave number (the same game offers the same three).
func make_offers() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value * 7919 + wave * 104729 + 17
	var pool: Array = []
	for id in UP_IDS:
		if can_take(id):
			pool.append(id)
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		out.append(pool.pop_at(r.randi() % pool.size()))
	return out


func choose_upgrade(id: String) -> bool:
	if phase != "upgrade" or not offers.has(id) or not can_take(id):
		return false
	taken[id] = int(taken.get(id, 0)) + 1
	match id:
		"multi": volley += 1
		"pierce": pierce += 1
		"fast": cd_len *= 0.85
		"wall":
			wall_max += 6
			wall_hp += 6
		"heavy": dmg += 1
		"aim": aim_lvl += 1
		"repair": wall_hp = mini(wall_max, wall_hp + 10)
	wall_hp = mini(wall_max, wall_hp + 3)   # a short rest between waves
	ev("upgrade", 0.0, 0.0, 0)
	_begin_wave()
	return true


func stars() -> int:
	if phase != "won":
		return 0
	var ratio := float(wall_hp) / float(maxi(wall_max, 1))
	if ratio >= 0.6:
		return 3
	if ratio >= 0.3:
		return 2
	return 1


func result() -> Dictionary:
	return {"won": phase == "won", "score": score, "stars": stars(), "wave": wave, "kills": kills, "heads": heads,
		"shots": shots, "arrows": arrows_fired, "hits": hits, "wall": wall_hp, "wall_max": wall_max}


## Share of the cooldown still to wait, 0 = ready.
func cd_left() -> float:
	return cd / maxf(cd_len, 0.01)


func finished() -> bool:
	return phase == "won" or phase == "lost"
