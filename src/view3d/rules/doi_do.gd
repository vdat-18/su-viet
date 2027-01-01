extends RefCounted
## ep14, the move to Thang Long, 1010: what src/game/rules/doi_do.gd knows, seen in 3D. Three survey posts on the land of Dai
## La; a clerk reads the pole while the hero keeps the raiders off; a finished post is joined to the others by a cord on
## pegs, so that the plan of the new capital is drawn on the ground.

const Kit := preload("res://src/view3d/rules_kit.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const CORD := Color("f3e3b4")
const STEP := 90.0          # battle pixels between two pegs
## The legend of the golden dragon, at the wave in which the rule tells it: up from the king's boat, over the land, away.
## The first points are on the map; the others count from the hero as he stood when it rose, so that he sees it pass.
const FLIGHT := [Vector3(138, 1.0, 11), Vector3(122, 5, 20)]
const PAST := [Vector3(24, 6, -17), Vector3(6, 5, -10), Vector3(-14, 6, -15), Vector3(-32, 9, -11), Vector3(-62, 16, -30), Vector3(-100, 30, -60)]
const FLY := 15.0           # seconds
const JOINTS := 24

var _rise := -1.0
var _path := Curve3D.new()


func cast(_run) -> Array:
	return ["flag/0", "survey/0", "survey/1", "villager/6", "villager/4", "dragon_cloud/0", "dragon_cloud/1", "dragon_cloud/2"]


static func _fin(r, i: int) -> bool:
	return float(r.prog[i]) >= r.SURVEY_T


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	for i in r.pts.size():
		var p: Vector2 = r.pts[i]
		var done := _fin(r, i)
		var open: bool = i <= run.cycle
		v.put("survey/0", p, 0.0, 1.25, Color.WHITE if open else Color(0.72, 0.70, 0.66), Color(0, -1, 0, 0.3 * i))
		Kit.flag(v, p + Vector2(-22, -14), 1.0 if done else (0.5 if open else 0.0), 0.95)
		if open:
			var at_work: bool = not done and float(r.prog[i]) > 0.0
			var beat := 0.0 if calm else fposmod(r._t * 0.8 + i * 0.3, 1.0)
			v.put("villager/6", p + Vector2(34, 16), 0.9, 2.3, Color.WHITE, Color(beat, 0.0, 0.0, 0.2 + 0.2 * i))
			v.put("villager/4", p + Vector2(-40, 20), -0.7, 2.3, Color.WHITE, Color(beat, 1.0 if at_work and not calm else 0.0, 0.0, 0.6))
	for l: Array in _cords(r):
		var n := int((l[0] as Vector2).distance_to(l[1]) / STEP)
		for j in range(1, n):
			v.put("survey/1", (l[0] as Vector2).lerp(l[1], float(j) / n), j * 0.7, 1.3)


	if run.boss_cycle and _rise < FLY + 4.0:
		_dragon(v, run, maxf(_rise, 0.0), calm)
		_rise = maxf(_rise, 0.0) + delta


## Battle metres of a joint `back` metres behind the head, `t` seconds into the flight.
func _joint(t: float, back: float, calm: bool) -> Vector3:
	var at: float = _path.get_baked_length() * (0.42 if calm else t / FLY) - back
	var p := _path.sample_baked(clampf(at, 0.0, _path.get_baked_length()), true)
	return p + Vector3(0, 1.0 * sin(back * 0.45 - (0.0 if calm else t * 3.0)), 2.1 * sin(back * 0.38 - (0.0 if calm else t * 2.2)))


func _dragon(v, run, t: float, calm: bool) -> void:
	if _path.point_count == 0:
		var hero: Vector2 = run.player.position * 0.1
		var way := FLIGHT.duplicate()
		for p: Vector3 in PAST:
			way.append(Vector3(hero.x + p.x, p.y, maxf(hero.y + p.z, 8.0 + p.z * 0.2)))
		for i in way.size():
			var d: Vector3 = (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]) * 0.17
			_path.add_point(way[i], -d, d)
	var fade := 9.0 + 0.3 + 0.28 * clampf(1.0 - t / 1.2, 0.0, 1.0) + 0.68 * clampf((t - FLY * 0.72) / (FLY * 0.28 + 2.0), 0.0, 1.0)   # thin as a cloud, thinner as it comes and goes
	if fade >= 9.97:
		return
	for i in JOINTS:
		var back := i * 1.7 + (1.5 if i > 0 else 0.0)
		if not calm and _path.point_count > 0 and _path.get_baked_length() * t / FLY < back:
			break          # not yet out of the water
		var p := _joint(t, back, calm)
		var way := _joint(t, maxf(back - 0.8, 0.0), calm) - _joint(t, back + 0.8, calm)
		var size := 1.75 * (1.0 - 0.72 * float(i) / JOINTS)
		v.put("dragon_cloud/%d" % (0 if i == 0 else (2 if i == JOINTS - 1 else 1)), Vector2(p.x, p.z) * 10.0, atan2(-way.x, -way.z), size, Color(1.0, 0.98, 0.92), Color(0, fade, 0.12, 0.0), maxf(p.y, 0.4))


static func _cords(r) -> Array:
	var out := []
	for i in r.pts.size():
		var j: int = (i + 1) % r.pts.size()
		if _fin(r, i) and _fin(r, j):
			out.append([r.pts[i], r.pts[j]])
	return out


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for l: Array in _cords(r):
		DrawKit.line(c, l[0], l[1], Color(UI.INK, 0.5), 7.0)
		DrawKit.line(c, l[0], l[1], CORD, 4.0)
	for i in r.pts.size():
		var open: bool = r._open(i)
		var held: bool = open and r._enemy_near(r.pts[i])
		var tone := UI.JADE_LIGHT if _fin(r, i) else ((UI.RED if held else UI.GOLD) if open else Color(0.5, 0.48, 0.44, 0.7))
		Kit.ring(c, r.pts[i], r.POST_R, float(r.prog[i]) / r.SURVEY_T if open and float(r.prog[i]) > 0.0 else -1.0, tone, open)


func key(run) -> int:
	return Kit.beat() if run.rule.done_n < run.rule.pts.size() else -7


func words(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.pts.size():
		if i > run.cycle:
			continue
		var done := _fin(r, i)
		out.append(Kit.word(r.pts[i], r._s(r.NAMES[i]), "✓" if done else "", -1.0 if done or float(r.prog[i]) <= 0.0 else float(r.prog[i]) / r.SURVEY_T, 12.0, UI.PAPER if done else UI.GOLD_LIGHT))
	if run.boss_cycle and _rise > 0.6 and _rise < FLY * 0.85:
		var p := _joint(_rise, 6.0, Kit.Access.reduce_motion())
		out.append(Kit.word(Vector2(p.x, p.z) * 10.0, r._s("dd_rule_legend_name"), "", -1.0, p.y + 4.0))
	return out


func edges(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.pts.size():
		if r._open(i) and not r._enemy_near(r.pts[i]):
			out.append({"p": r.pts[i], "color": UI.JADE_LIGHT})
	return out
