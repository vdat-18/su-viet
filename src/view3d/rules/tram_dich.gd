extends RefCounted
## ep21b, the mandarin road, 1802-58: what src/game/rules/tram_dich.gd knows, seen in 3D. Three post houses with a flag, a horse
## at the rail and a runner who waits; once two of them are open, runner and rider carry the papers between them along the
## road, which is the lesson: a chain.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const HOUSE := Vector2(0, -84)      # the middle of the ring stays free
const RUNNER := "people_new/10"
const RIDER := "horse/2"
const BRIGHT := Color("ffd24d")      # UI.GOLD on ink reads as brown on straw-coloured ground
const PACE := 150.0                 # battle pixels a second

var _ways := {}                     # "0-1" -> [points, lengths]


## The yard lies on the side where no rock stands: 1 east, -1 west.
static func _yard(run, p: Vector2) -> float:
	if run.terrain != null:
		for s: Dictionary in run.terrain.solids:
			var d: Vector2 = s["a"] - p
			if d.x > 0.0 and d.length() < 150.0:
				return -1.0
	return 1.0


func cast(_run) -> Array:
	return ["hut/4", "flag/0", "horse/0", RIDER, RUNNER, "tower/0", "goods/0"]


func still(run) -> Array:
	var out := []
	for s: Dictionary in run.rule.st:
		var p: Vector2 = s["p"]
		out.append(["hut", 4, Transform3D(Basis().scaled(Vector3.ONE * 1.2), Coords.to3(p + HOUSE + Vector2(24 * _yard(run, p), 0))), Color.WHITE, 0.0, false, -1.0])
		out.append(["goods", 0, Transform3D(Basis(Vector3.UP, 0.4), Coords.to3(p + Vector2(-64 * _yard(run, p), -36))), Color.WHITE, 0.0, true, 0.0])
	return out


## A beaten way from every house down to the road: one sees where the road is and that the three belong to it.
func lay(run) -> Array:
	var out := []
	if run.terrain == null:
		return out
	for s: Dictionary in run.rule.st:
		var p: Vector2 = s["p"]
		var near := Vector2.INF
		for z: Dictionary in run.terrain.zones:
			if str(z["t"]) == "road" and z["kind"] == "line":
				for q: Vector2 in z["pts"]:
					if q.distance_to(p) < near.distance_to(p):
						near = q
		if near != Vector2.INF:
			var on := PackedVector2Array()
			for k in 7:
				on.append((p + Vector2(0, -20)).lerp(near, k / 6.0) + Vector2(14.0 * sin(k * 1.1), 0))
			out.append({"t": "road", "pts": on, "hw": 17.0})
	return out


func step(v, run, _delta: float, calm: bool) -> void:
	var r = run.rule
	var open := []
	for i in r.st.size():
		var s: Dictionary = r.st[i]
		var p: Vector2 = s["p"]
		var side := _yard(run, p)
		Kit.flag(v, p + Vector2(112 * side, -22), 1.0 if s["open"] else float(s["prog"]) / r.OPEN_TIME * 0.9, 1.05)
		v.put("horse/0", p + Vector2(112 * side, -74), 1.1 * side, 2.0, Color.WHITE, Color(0.0 if calm else fposmod(r._t * 0.25 + i * 0.3, 1.0), 0, 0, 0.3 * i))
		if s["open"]:
			open.append(i)
		if not s["open"] or r.opened < 2:
			v.put(RUNNER, p + Vector2(-30 * side, -32), PI + 0.4, 2.4, Color.WHITE, Color(0.0 if calm else fposmod(r._t * 0.4, 1.0), 0, 0, 0.4))
	for n in open.size() - 1:
		var way := _way(run, open[n], open[n + 1])
		for who in 2:
			var fast := PACE * (1.0 if who == 0 else 1.7)
			var d := fposmod(r._t * fast + who * 400.0, way[1] * 2.0)
			var back: bool = d > way[1]
			var a := _along(way, 2.0 * way[1] - d if back else d)
			var turn := Coords.yaw((a[1] as Vector2).angle() + (PI if back else 0.0))
			v.put(RUNNER if who == 0 else RIDER, a[0] + Vector2(0, 12.0 * (1 if back else -1)), turn, 2.3 if who == 0 else 2.0, Color.WHITE, Color(0.0 if calm else fposmod(r._t * (1.5 if who == 0 else 1.9), 1.0), 1.0, 0, 0.5))


## House - road - along the road - house.
func _way(run, i: int, j: int) -> Array:
	var id := "%d-%d" % [i, j]
	if _ways.has(id):
		return _ways[id]
	var a: Vector2 = run.rule.st[i]["p"]
	var b: Vector2 = run.rule.st[j]["p"]
	var pts := PackedVector2Array([a])
	if run.terrain != null:
		for z: Dictionary in run.terrain.zones:
			if str(z["t"]) == "road" and z["kind"] == "line":
				var on := Array(z["pts"]).filter(func(q: Vector2) -> bool: return q.x > minf(a.x, b.x) + 30.0 and q.x < maxf(a.x, b.x) - 30.0)
				on.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x if a.x < b.x else p.x > q.x)
				for n in range(0, on.size(), 4):
					pts.append(on[n])
				break
	pts.append(b)
	var long := 0.0
	for n in pts.size() - 1:
		long += pts[n].distance_to(pts[n + 1])
	_ways[id] = [pts, maxf(long, 1.0)]
	return _ways[id]


static func _along(way: Array, d: float) -> Array:
	var pts: PackedVector2Array = way[0]
	for n in pts.size() - 1:
		var l := pts[n].distance_to(pts[n + 1])
		if d <= l or n == pts.size() - 2:
			return [pts[n].lerp(pts[n + 1], clampf(d / maxf(l, 0.1), 0.0, 1.0)), (pts[n + 1] - pts[n]).normalized()]
		d -= l
	return [pts[0], Vector2.RIGHT]


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for s: Dictionary in r.st:
		if s["open"]:
			Kit.ring(c, s["p"], r.AURA_R, -1.0, Color(UI.JADE_LIGHT, 0.7), false)
		else:
			Kit.ring(c, s["p"], r.OPEN_R, float(s["prog"]) / r.OPEN_TIME, BRIGHT)


func key(run) -> int:
	return Kit.beat() if run.rule.opened < run.rule.st.size() else -7


func words(run) -> Array:
	var r = run.rule
	var out := []
	for s: Dictionary in r.st:
		out.append(Kit.word((s["p"] as Vector2) + HOUSE + Vector2(24 * _yard(run, s["p"]), 0), r._s("tdi_name"), "✓" if s["open"] else "", float(s["prog"]) / r.OPEN_TIME if not s["open"] and float(s["prog"]) > 0.0 else -1.0, 9.5, UI.PAPER if s["open"] else UI.GOLD_LIGHT))
	return out


func edges(run) -> Array:
	var g: Vector2 = run.rule.bot_goal()
	return [] if g == Vector2.INF else [{"p": g, "color": UI.JADE_LIGHT}]
