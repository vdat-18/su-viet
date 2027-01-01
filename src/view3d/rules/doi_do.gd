extends RefCounted
## ep14, the move to Thang Long, 1010: what src/game/rules/doi_do.gd knows, seen in 3D. Three survey posts on the land of Dai
## La; a clerk reads the pole while the hero keeps the raiders off; a finished post is joined to the others by a cord on
## pegs, so that the plan of the new capital is drawn on the ground.

const Kit := preload("res://src/view3d/rules_kit.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const CORD := Color("f3e3b4")
const STEP := 90.0          # battle pixels between two pegs


func cast(_run) -> Array:
	return ["flag/0", "survey/0", "survey/1", "villager/6", "villager/4"]


static func _fin(r, i: int) -> bool:
	return float(r.prog[i]) >= r.SURVEY_T


func step(v, run, _delta: float, calm: bool) -> void:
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
	return out


func edges(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.pts.size():
		if r._open(i) and not r._enemy_near(r.pts[i]):
			out.append({"p": r.pts[i], "color": UI.JADE_LIGHT})
	return out
