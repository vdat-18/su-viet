extends RefCounted
## ep13 Lê Hoàn against the Song, 981, in 3D: two places to lie in wait (src/game/rules/le_hoan.gd). On the river: a few stakes and our
## boats among reeds; on the land road: felled logs on a sandbank that the water just covers, men behind them. A red flag turns gold
## while the place is manned; then its men shoot, one arrow for every blow the rule deals. No place name: where the
## commander fell is disputed, and whether he used stakes at all, so there are only five, without iron.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const SAND := Color(1.20, 1.14, 1.02)   # wet sand stays warm under a grey sky
const FLAG := Color(1.55, 1.18, 0.34)     # gold also where the cloth turns from the sky
const CAMPS: Array[float] = [880.0, 1240.0]   # fires on the north and the south bank: x, battle pixels
const AIM := 3.0
const SHOOT := 4.0
const ROW := 2.0
## Battle pixels from the flag.
const LOGS: Array[Vector2] = [Vector2(40, -36), Vector2(58, 6), Vector2(44, 46)]
const MEN: Array[Vector2] = [Vector2(16, -44), Vector2(28, 2), Vector2(14, 42)]   # behind the logs; no more, our boats crowd here too
const BOATS: Array[Vector2] = [Vector2(-64, -52), Vector2(-104, -10)]   # back in the reeds: the fight needs the middle
const ASIDE: Array[Vector2] = [Vector2(-128, -84), Vector2(-182, -70)]   # where they row when our own boats fill the ring
const FULL := 3       # so many of ours in it
const STAKES: Array[Vector2] = [Vector2(108, -56), Vector2(126, -28), Vector2(118, 4), Vector2(130, 34), Vector2(110, 62)]


var _aside := 0.0


func cast(_run) -> Array:
	return ["flag/0", "soldier_dai/1", "light_boat/5", "projectile/0"]


func still(run) -> Array:
	var r = run.rule
	var out := []
	var a: Vector2 = r.pts[0]
	var b: Vector2 = r.pts[1]
	for i in STAKES.size():
		out.append(_row("river_set", 7, a + STAKES[i], 0.5 * i, 1.0, 0.0))
	for i in 5:
		out.append(_row("reeds", 0, a + Vector2(-90 + i * 17, -74 + 6 * (i % 2)), i * 1.3, 1.25 + 0.15 * (i % 2)))
	out.append(_row("river_set", 3, b, 0.06, 1.15, 0.0, SAND))
	for i in LOGS.size():
		out.append(_row("log", 0, b + LOGS[i], PI * 0.5 + 0.25 * sin(i * 2.0), 0.8, 0.1))
	for i in 4:
		out.append(_row("reeds", 0, b + Vector2(-92 + 12 * i, 40 + 9 * (i % 2)), i * 1.7, 1.1))
	return out


func _row(m: String, variant: int, p: Vector2, turn: float, s := 1.0, up := 0.0, tone := Color.WHITE) -> Array:
	return [m, variant, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), Coords.to3(p, up)), tone, 0.0, false, -1.0 if m == "reeds" else 0.0]


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	var ours := 0
	for a: Unit in run.army.allies if run.army != null else []:
		if is_instance_valid(a) and a.position.distance_to(r.pts[0]) < r.CAP_R + 30.0:
			ours += 1
	_aside = move_toward(_aside, 1.0 if ours >= FULL else 0.0, delta * 0.5)
	for x: float in CAMPS:      # the watch warms its hands: the one warm spot of a cold grey day
		var up: bool = x < 1000.0
		var p := Vector2(x, v.land_.north(x) - 36.0 if up else v.land_.south(x) + 30.0)
		v.flame(p, 0.8, v.land_.height(p) - v.level)
	var since: float = r.TICK - r._tick      # seconds since the last blow
	for i in 2:
		var p: Vector2 = r.pts[i]
		var on: bool = float(r.left[i]) > 0.0
		var going: float = float(r.cap[i]) / r.CAP_TIME
		v.put("flag/0", p, 0.0, 1.15 if on else 1.0, FLAG if on else UI.RED, Color(0, 0, 0, 0.2 + 0.5 * i), 0.15)
		var act := 0.0
		if on:
			act = (SHOOT + 0.98 * clampf(0.2 + since / r.TICK * 0.8, 0.0, 1.0)) if not calm else AIM + 0.9
		elif going > 0.0:
			act = AIM + 0.98 * going
		var beat := 0.0 if calm else fposmod(r._t * 0.5, 1.0)
		var face := Coords.yaw(0.0)          # the enemy comes from the east
		if i == 1:
			for j in MEN.size():
				if on or going > 0.15 * j:
					v.put("soldier_dai/1", p + MEN[j], face + 0.2 * sin(j * 2.0), 2.1, Color.WHITE, Color(beat, act, 0, j * 0.19), 0.2)
		else:
			for j in BOATS.size():
				var q := p + BOATS[j].lerp(ASIDE[j], smoothstep(0.0, 1.0, _aside))
				v.put("light_boat/5", q, face + 0.25 * (j - 0.5), 0.95, Color.WHITE, Color(beat, act if on else (ROW if going > 0.0 else 0.0), 0, 0.4 * j))
		if on and since < 0.34 and not calm:   # an arrow on its way to each one the next moment hurts
			for e: Unit in run.enemies:
				if is_instance_valid(e) and e.position.distance_to(p) < r.GROUND_R and e.fog_alpha > 0.4:
					var k: float = since / 0.34
					var at: Vector2 = p.lerp(e.position, k)
					v.put("projectile/0", at, Coords.yaw((e.position - p).angle()), 1.0, UI.GOLD_LIGHT, Color(0, 0, 0, 0), 2.6 + 5.0 * k * (1.0 - k) - 1.2 * k)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for i in 2:
		var on: bool = float(r.left[i]) > 0.0
		if on:
			Kit.ring(c, r.pts[i], r.GROUND_R, -1.0, UI.GOLD)
			var frac: float = float(r.left[i]) / r.GROUND_TIME
			DrawKit.arc(c, r.pts[i], r.GROUND_R - 11.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 64, Color(Kit.WON.lerp(Color("ff5a3c"), 1.0 - frac), 0.95), 8.0)
		else:
			Kit.ring(c, r.pts[i], r.CAP_R, float(r.cap[i]) / r.CAP_TIME, UI.PAPER)


func key(run) -> int:
	return Kit.beat(8) + 100000 * (1 if run.rule._prepared() >= 0 else 0)


func words(run) -> Array:
	var r = run.rule
	var out := []
	for i in 2:
		var on: bool = float(r.left[i]) > 0.0
		out.append(Kit.word(r.pts[i] + Vector2(0, (176 if on else 106) if i == 0 else 84), r._s("lh_name_river" if i == 0 else "lh_name_land"), ("✓ " + r._s("lh_state_on") % int(ceil(float(r.left[i])))) if on else "", -1.0, 1.0, UI.GOLD_LIGHT if on else UI.PAPER))
	return out


## Nothing prepared: the way to the nearer flag.
func edges(run) -> Array:
	var r = run.rule
	if r._prepared() >= 0:
		return []
	var pp: Vector2 = run.player.position
	return [{"p": r.pts[0 if pp.distance_to(r.pts[0]) <= pp.distance_to(r.pts[1]) else 1], "color": UI.GOLD}]


## While neither ground is held: the nearer one.
func look(run) -> Vector2:
	var r = run.rule
	if float(r.left[0]) > 0.0 or float(r.left[1]) > 0.0:
		return Vector2.INF
	var me: Vector2 = run.player.position
	return r.pts[0] if me.distance_to(r.pts[0]) <= me.distance_to(r.pts[1]) else r.pts[1]
