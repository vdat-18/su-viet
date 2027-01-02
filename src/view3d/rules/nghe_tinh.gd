extends RefCounted
## ep23b in 3D: the three hamlets with their lantern, the people who walk to the yard of the communal house and sit down
## round the fire, and the fire that burns lower as the rain beats on it. Reads src/game/rules/nghe_tinh.gd only.
## The people and the fire are invented; no fighting, no emblem. Reading lessons are history: somebody stands with a book.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const PERSON := 2.45
const NIGHT := Color("8298bc")
const AFTER := Color(1.26, 1.1, 0.88)   # past white: the change is slow and the battle ends a few seconds later
const LOOKS := ["people_new/0", "people_new/1", "people_new/3"]

var _seen_boss := false
var _was := {}            # group -> where it was: to see it run home when the rain scatters it
var _running: Array = []  # {p, to, t}


func cast(_run) -> Array:
	return LOOKS + ["people_new/4", "people_new/5", "lamp/0", "hut/0"]


## The house of each hamlet stands behind its circle, turned to it.
func still(run) -> Array:
	var out := []
	for i in run.rule.hamlets.size():
		var p: Vector2 = run.rule.hamlets[i]["p"]
		for q: Array in [[Vector2(-28, -62), 0.86, 0.12], [Vector2(46, -74), 0.7, -0.2]]:
			out.append(["hut", 0, Transform3D(Basis(Vector3.UP, q[2]).scaled(Vector3.ONE * float(q[1])), Coords.to3(p + q[0])), Color.WHITE, 0.0, false, -1.0])
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	if is_instance_valid(run.boss):
		_seen_boss = true
	v.land_.want_day = AFTER if _seen_boss and not is_instance_valid(run.boss) else NIGHT
	if _seen_boss and not is_instance_valid(run.boss) and v.field.air.rain > 0.0:   # the rain stops, the embers glow
		v.field.air.weather({"rain": maxf(0.0, v.field.air.rain - delta * 0.4), "embers": 0.5})
	v.lamp(run.player.position, 8.0, 0.4)   # he is found at once in the dark, and the wind near him is seen
	_hamlets(v, r, calm)
	_groups(v, r, delta, calm)
	_yard(v, run, r, calm)


func _hamlets(v, r, calm: bool) -> void:
	for i in r.hamlets.size():
		var h: Dictionary = r.hamlets[i]
		var p: Vector2 = h["p"]
		var on := str(h["state"]) == "ready"
		v.put("lamp/0", p + Vector2(52, -14), PI, 1.0, Color.WHITE if on else Color(0.5, 0.5, 0.55))
		v.lamp(p + Vector2(0, -44), 7.0, 0.42)   # somebody is at home: light from the doors
		if on:
			v.lamp(p + Vector2(30, -8), 8.5, 0.75 + (0.0 if calm else 0.03 * sin(r._t * 8.0 + i)))
			for k in r.GROUP_N:   # they wait at the door with their stools and books
				v.put(LOOKS[k], p + Vector2(-34 + k * 24, -26 - (k % 2) * 8), PI + 0.25 * (1 - k), PERSON, Color.WHITE, Color(fposmod(r._t * 0.15 + k * 0.3, 1.0), 0.0, 0.0, 0.2 + 0.3 * k))


func _groups(v, r, delta: float, calm: bool) -> void:
	var now := {}
	for g: Dictionary in r.groups:
		var home: Vector2 = g["home"]["p"]
		now[home] = g["pos"]
		_walkers(v, g["pos"], r._yard(), r._t, 1.0, calm)
		v.lamp(g["pos"], 6.0, 0.6)
	for home: Vector2 in _was:
		if not now.has(home):
			for h: Dictionary in r.hamlets:
				if h["p"] == home and float(h["timer"]) <= r.REST_TIME and str(h["state"]) == "rest":   # not those who arrived: they rest longer
					_running.append({"p": _was[home], "to": home, "t": 0.0})
	_was = now
	for i in range(_running.size() - 1, -1, -1):
		var q: Dictionary = _running[i]
		q["t"] += delta
		q["p"] += ((q["to"] as Vector2) - (q["p"] as Vector2)).limit_length(delta * 190.0)
		if q["t"] > 1.6:
			_running.remove_at(i)
		else:
			_walkers(v, q["p"], q["to"], r._t * 1.8, 9.0 + minf(q["t"] / 1.6, 0.98), calm)


func _walkers(v, p: Vector2, to: Vector2, t: float, act: float, calm: bool) -> void:
	var way := (to - p).normalized()
	for k in 3:
		var at := p - way * (k * 19.0 - 19.0) + way.orthogonal() * (k % 2 * 16.0 - 6.0)
		v.put(LOOKS[k], at, Coords.yaw(way.angle()), PERSON, Color.WHITE, Color(0.2 * k if calm else fposmod(t * 1.1 + k * 0.33, 1.0), act, 0.0, 0.3 * k))


func _yard(v, run, r, calm: bool) -> void:
	var t = run.target
	if t == null or not is_instance_valid(t):
		return
	var y: Vector2 = t.position
	var left := clampf(t.hp / maxf(t.max_hp, 1.0), 0.0, 1.0)
	v.flame(y, 0.55 + 0.95 * left, 0.5)
	v.lamp(y, 8.0 + 10.0 * left, 0.6 + 0.4 * left + (0.0 if calm else 0.04 * sin(r._t * 11.0)))
	for k in int(r.crowd):   # as the rule seats them: a ring round the fire; every fourth one stands
		var a := TAU * float(k) / float(r.MAX_CROWD) + 0.3
		var p: Vector2 = y + Vector2(cos(a), sin(a)) * (t.radius + 14.0)
		var turn := Coords.yaw((y - p).angle())
		v.put("people_new/4" if k % 4 != 3 else LOOKS[k / 4 % 3], p, turn, PERSON, [Color.WHITE, Color(1.05, 0.96, 0.85), Color(0.86, 0.95, 1.0)][k % 3], Color(fposmod(r._t * 0.12 + k * 0.29, 1.0), 0.0, 0.0, fposmod(k * 0.37, 1.0)))
	if r.crowd >= 6:   # the reading lesson by the fire
		v.put("people_new/5", y + Vector2(-34, -42), PI - 0.5, PERSON * 1.08, Color.WHITE, Color(fposmod(r._t * 0.1, 1.0), 0.0, 0.0, 0.5))


func marks(c: Node2D, run) -> void:
	for h: Dictionary in run.rule.hamlets:
		if str(h["state"]) == "ready":
			Kit.ring(c, h["p"], run.rule.CALL_R, float(h["prog"]) / run.rule.CALL_TIME, UI.GOLD_LIGHT)


func key(run) -> int:
	var n := 0
	for h: Dictionary in run.rule.hamlets:
		if str(h["state"]) == "ready":
			n += 1
	return Kit.beat() * 4 + n if n > 0 else 0


func words(run) -> Array:
	var out := []
	for h: Dictionary in run.rule.hamlets:
		if str(h["state"]) == "ready":
			out.append(Kit.word(h["p"] + Vector2(0, -60), run.rule._s("nt_rule_hamlet"), "", float(h["prog"]) / run.rule.CALL_TIME if float(h["prog"]) > 0.0 else -1.0, 7.5))
	return out


func edges(run) -> Array:
	var g: Vector2 = run.rule.bot_goal()
	return [{"p": g, "color": UI.GREEN}] if g != Vector2.INF else []
