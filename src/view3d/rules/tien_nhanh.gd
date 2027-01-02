extends RefCounted
## ep26 in 3D: three roads that fallen earth has cut, one wooden bridge. At each post the heap of stones goes when the road is
## joined, its flag turns green, and people with baskets and sacks walk down the road to the bridge from then on; the sky
## clears a little with every road. Reads src/game/rules/tien_nhanh.gd only. All of it is a metaphor ("joining the two
## banks"): plain flags in a colour of neither side of 1975 (not red, not yellow), no army, no tank, no winner and no loser.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const WALKERS := ["people_new/0", "people_new/1", "people_new/8", "people_new/7"]
const PERSON := 2.4
const SKY := [Color("fbeee0"), Color("fcf1dc"), Color("fbeed2"), Color("fffaea")]   # the rose of first light ... a clear morning
const SHY := 130.0         # battle pixels: nearer to an enemy they are gone

var _roads: Array = []     # the course of each road, from its post to the bridge
var _open := [0.0, 0.0, 0.0]


func cast(_run) -> Array:
	return ["flag/0", "log/1", "people_new/6"] + WALKERS


func still(run) -> Array:
	var out := []
	for i in run.rule.POSTS.size():
		out.append(["log", 2, Transform3D(Basis(Vector3.UP, 0.2).scaled(Vector3.ONE * 1.3), Coords.to3(run.rule.pts[i] + Vector2(-34, -30))), Color.WHITE, 0.0, false, -1.0])
		out.append(["goods", 0, Transform3D(Basis(Vector3.UP, 1.0), Coords.to3(run.rule.pts[i] + Vector2(-66, -40))), Color.WHITE, 0.0, true, -1.0])
	return out


func _find(run) -> void:
	for p: Vector2 in run.rule.pts:
		var best := PackedVector2Array([p, run.rule.bridge])
		for z: Dictionary in (run.terrain.zones if run.terrain != null else []):
			if str(z["t"]) == "road" and z["kind"] == "line" and (z["pts"] as PackedVector2Array)[0].distance_to(p) < 60.0:
				best = z["pts"]
		_roads.append(best)


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	if _roads.is_empty():
		_find(run)
	var joined: int = r.joined.count(true)
	v.land_.want_day = SKY[3] if joined > 0 and run.boss_cycle and run.boss == null and run.enemies.is_empty() else SKY[mini(joined, 3)]
	for i in r.POSTS.size():
		var p: Vector2 = r.pts[i]
		v.put("flag/0", p, 0.0, 1.15 if r.joined[i] else 1.0, UI.JADE if r.joined[i] else Color("5c5348"))   # no red, no yellow: no side wins here
		_open[i] = move_toward(float(_open[i]), 1.0 if r.joined[i] else 0.0, delta * 0.9)
		var heap := 1.0 - smoothstep(0.0, 1.0, float(_open[i]))
		if heap > 0.02:   # what lies across the road, and two who dig at it as soon as the post is open
			var at: Vector2 = _along(_roads[i], 46.0)
			v.put("log/1", at, 0.4 + i, 1.15 * heap + 0.1, Color(1.0, 0.86, 0.72), Color(0, -1, 0, 0))
			if r.opened[i]:
				for k in 2:
					var w := at + Vector2(30 - 60 * k, 26)
					v.put("people_new/6", w, Coords.yaw((at - w).angle()), PERSON, Color.WHITE,
						Color(fposmod(r._t * 0.3, 1.0), 0.0 if calm else 4.0 + 0.97 * fposmod(r._t * 0.7 + k * 0.45, 1.0), 0.0, 0.3 * k))
		if float(_open[i]) >= 1.0:
			_march(v, run, i, calm)


func _march(v, run, i: int, calm: bool) -> void:
	var road: PackedVector2Array = _roads[i]
	var long := 0.0
	for j in road.size() - 1:
		long += road[j].distance_to(road[j + 1])
	for k in 4:
		var d: float = fposmod(run.rule._t * 62.0 + k * long * 0.25, long)
		var p := _along(road, d)
		if p.distance_to(run.player.position) > 620.0:
			continue
		var gone := smoothstep(long - 120.0, long - 20.0, d) if d > long * 0.5 else smoothstep(60.0, 0.0, d)
		for e in run.enemies:
			if is_instance_valid(e):
				gone = maxf(gone, smoothstep(SHY * 1.5, SHY, (e.position as Vector2).distance_to(p)))
		if gone < 0.98:
			v.put(WALKERS[(i + k) % 4], p + Vector2(0, 7.0 * (k % 2)), Coords.yaw((_along(road, d + 12.0) - p).angle()), PERSON, Color.WHITE,
				Color(0.3 if calm else fposmod(run.rule._t * 0.95 + k * 0.3, 1.0), (9.0 + gone * 0.98) if gone > 0.0 else (0.0 if calm else 1.0), 0.0, 0.25 * k))


static func _along(road: PackedVector2Array, d: float) -> Vector2:
	for j in road.size() - 1:
		var s := road[j].distance_to(road[j + 1])
		if d <= s:
			return road[j].lerp(road[j + 1], d / maxf(s, 0.001))
		d -= s
	return road[road.size() - 1]


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for i in r.POSTS.size():
		if r.opened[i] and not r.joined[i]:
			Kit.ring(c, r.pts[i], r.CAP_R, float(r.cap[i]) / r.CAP_TIME, UI.GOLD if r.clock[i] > 0.0 else Color("c8763a"))


func key(run) -> int:
	var n := 0
	for i in run.rule.POSTS.size():
		if run.rule.opened[i] and not run.rule.joined[i]:
			n += 1
	return Kit.beat() * 4 + n if n > 0 else 0


func words(run) -> Array:
	var r = run.rule
	var out := [Kit.word(r.bridge + Vector2(0, 62), r._s("tn_bridge"), "", -1.0, 0.5, UI.PAPER)]
	for i in r.POSTS.size():
		var wait: bool = r.opened[i] and not r.joined[i]
		out.append(Kit.word(r.pts[i], r._s("tn_name") % (i + 1) + (" ✓" if r.joined[i] else ""), "%d" % int(ceil(r.clock[i])) if wait and r.clock[i] > 0.0 else "",
			clampf(r.clock[i] / float(r.TIMES[i]), 0.0, 1.0) if wait and r.clock[i] > 0.0 else -1.0, 9.5, UI.GOLD_LIGHT if wait or r.joined[i] else Color(UI.PAPER, 0.7)))
	return out


func edges(run) -> Array:
	var i: int = run.rule._next_open()
	return [{"p": run.rule.pts[i], "color": UI.GREEN}] if i >= 0 else []
