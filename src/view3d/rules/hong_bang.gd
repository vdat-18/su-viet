extends RefCounted
## ep01 Sơn Tinh and Thủy Tinh in 3D, a LEGEND: the edge of the flood that creeps towards the village, and the three mounds where one raises
## earth against it (src/game/rules/hong_bang.gd). The edge is a low wall of water over the whole width of the river and always
## carries the word "legend"; a mound that was raised grows and rests under a darker colour. Nobody builds long dykes here: the sources
## do not say so.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const DEEP := Color("1f5573")
const PIECE := 57.0       # battle pixels a piece of the edge covers
const GLOOM := Color(0.60, 0.70, 0.82)   # the light under the clouds when the water is high
const FOLK: Array[Vector3] = [Vector3(34, 30, 1), Vector3(-18, 42, 0), Vector3(52, -12, 2)]   # where, which villager

const HEARTH := Vector2(10, 46)

var _foam := 0.0
var _day := Color.WHITE


func cast(_run) -> Array:
	return ["river_set/0", "river_set/1", "river_set/2", "villager/0", "villager/1", "villager/3"]


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	var t: float = 0.0 if calm else r._t
	if _day == Color.WHITE:
		_day = v.land_.want_day
	v.land_.want_day = _day.lerp(GLOOM, smoothstep(0.15, 0.9, r.level))
	# the islet is not a still thing: those throw a shadow (world/light.gd), and the people on it would stand in it
	v._batch("river_set/1").add(Transform3D(Basis(Vector3.UP, 0.0 if r._side > 0.0 else PI).scaled(Vector3.ONE * 1.1), Coords.to3(r._village, 0.0)), Color.WHITE, Color(0, -0.25, 0, 0))
	var breath := 0.9 + 0.1 * sin(t * 5.0) * sin(t * 3.3)
	var fire: Vector2 = r._village + Vector2(HEARTH.x * r._side, HEARTH.y)   # the only warm light in the storm, and where to run back to
	v.flame(fire, 0.75, 0.9)
	v.lamp(fire, 10.0, 0.9 * breath)
	for f: Vector3 in FOLK:      # they look for the water
		v.put("villager/%d" % int(f.z if f.z < 2.0 else 3.0), r._village + Vector2(f.x * r._side, f.y), Coords.yaw(0.0 if r._side > 0.0 else PI) + 0.5 * sin(f.x), 2.1, Color.WHITE, Color(fposmod(t * 0.3 + f.x * 0.1, 1.0), 0, 0, 0.3), 0.8)
	for s: Dictionary in r.sites:
		var ready := float(s["rest"]) <= 0.0
		var up := 1.2 + 0.16 * minf(float(s["built"]), 5.0) + 0.12 * float(s["t"])
		var x := Transform3D(Basis.from_scale(Vector3(1.0 + 0.02 * minf(float(s["built"]), 5.0), up, 1.0)), Coords.to3(s["p"], 0.0))
		v._batch("river_set/0").add(x, Color.WHITE if ready else Color(0.74, 0.7, 0.68), Color(0, -1.0, 0, 0))
		if float(s["prog"]) > 0.0:    # the people heap it up with him
			for j in 3:
				var q: Vector2 = s["p"] + Vector2(-46 + 44 * j, 44 - 10 * (j % 2))
				v.put("villager/%d" % [3, 0, 1][j], q, 0.4 * (1 - j), 2.1, Color.WHITE, Color(fposmod(t * 1.1 + j * 0.3, 1.0), 4.0 + 0.98 * fposmod(t * 1.1 + j * 0.33, 1.0) if not calm else 0.0, 0, 0.3 * j), 0.5)
	if r.level <= 0.0:
		return
	var turn: float = PI * 0.5 * r._side
	var i := 0
	var y := 66.0
	while y < run.WH - 50.0:
		var fx := _front(r, y, t)
		var swell := 1.0 + 0.16 * sin(t * 1.7 + i * 0.9)
		var at := Coords.to3(Vector2(fx, y), -0.05)
		v._batch("river_set/2").add(Transform3D(Basis(Vector3.UP, turn + 0.1 * sin(i * 1.7 + t * 0.4)).scaled_local(Vector3(1.0, swell * (1.0 if run.boss_cycle == false else 1.25), 1.0)), at), Color.WHITE, Color(0, 0, 0, fposmod(i * 0.37, 1.0)))
		y += PIECE
		i += 1
	_foam -= delta
	if _foam <= 0.0 and delta > 0.0 and not calm:
		_foam = 0.16
		var yy := fposmod(r._t * 733.0, run.WH - 170.0) + 85.0
		v.fx.mark(Vector2(_front(r, yy, t) - 24.0 * r._side, yy), 0.5, 2.2, Color("f4f0e0", 0.85), 0.9, 0.8)


func _front(r, y: float, t: float) -> float:
	return r.front_x() + sin(t * 0.9 + y * 0.021) * 9.0 * (1.0 if r._side > 0.0 else -1.0)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	if r.level > 0.0:      # dark water behind the edge, deeper a little farther in
		var t := Time.get_ticks_msec() * 0.001
		var far: float = r._far + r._side * 700.0
		for k in 2:
			for i in 16:       # in strips: the edge is no convex outline
				var y0: float = 60.0 + (run.WH - 110.0) * i / 16.0
				var y1: float = 60.0 + (run.WH - 110.0) * (i + 1) / 16.0
				var x0: float = _front(r, y0, r._t) + r._side * (6.0 + 150.0 * k + 26.0 * k * sin(y0 * 0.03 + t * 0.3))
				var x1: float = _front(r, y1, r._t) + r._side * (6.0 + 150.0 * k + 26.0 * k * sin(y1 * 0.03 + t * 0.3))
				DrawKit.poly(c, PackedVector2Array([Vector2(x0, y0), Vector2(far, y0), Vector2(far, y1), Vector2(x1, y1)]), Color(DEEP, 0.34))
	for s: Dictionary in r.sites:
		var rest := float(s["rest"])
		if rest <= 0.0:
			Kit.ring(c, s["p"], r.USE_R, s["prog"], UI.GOLD)
		else:
			DrawKit.circle_line(c, s["p"], r.USE_R, Color(UI.INK, 0.4), 5.0, 40)
			DrawKit.arc(c, s["p"], r.USE_R - 8.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - rest / r.REST_TIME), 40, Color("c9c3b4"), 6.0)


func key(_run) -> int:
	return Kit.beat(10)


func words(run) -> Array:
	var r = run.rule
	var out := []
	for s: Dictionary in r.sites:
		var ready := float(s["rest"]) <= 0.0
		out.append(Kit.word(s["p"] + Vector2(0, 74), r._s("hb_rule_site" if ready else "hb_rule_site_rest"), "", -1.0, 0.5, UI.GOLD_LIGHT if ready else Color("c9c3b4")))
	if r.level > 0.0:
		var y := clampf(run.player.position.y - 60.0, 190.0, run.WH - 150.0)
		out.append(Kit.word(Vector2(r.front_x() + r._side * 50.0, y), r._s("hb_rule_tag"), "", -1.0, 3.4, Color("cfe8f5")))
	return out


## While the water is high: the nearest mound that is ready.
func edges(run) -> Array:
	var r = run.rule
	if r.level < 0.3:
		return []
	var best := Vector2.INF
	for s: Dictionary in r.sites:
		if float(s["rest"]) <= 0.0 and (best == Vector2.INF or run.player.position.distance_to(s["p"]) < run.player.position.distance_to(best)):
			best = s["p"]
	return [] if best == Vector2.INF else [{"p": best, "color": UI.GOLD}]
