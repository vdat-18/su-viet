extends RefCounted
## ep26b in 3D: three family plots, cracked and yellow until somebody tends them, then green in water, with the family at
## work in them. Reads src/game/rules/khoan_ruong.gd only. The field is a metaphor (the battle says so); contract farming,
## 1981 and 1988, is history. No person is ever the enemy: pests and weather are.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const PERSON := 2.4
const WIDE := 1.27         # field.gd is 10 x 7 m, a plot of the rule 12.8 x 8.8


func cast(_run) -> Array:
	return ["field/1", "field/2", "field/3", "people_new/0", "people_new/1"]


func step(v, run, _delta: float, calm: bool) -> void:
	var r = run.rule
	for i in r.plots.size():
		var q: Dictionary = r.plots[i]
		var p: Vector2 = q["p"]
		var left := float(q["left"])
		var ripe: bool = left > 0.0 and left < r.TENDED_TIME * 0.3    # before it must be tended again it turns gold
		var fresh: float = clampf((r.TENDED_TIME - left) * 2.0, 0.0, 1.0) if left > 0.0 else 1.0
		v.put("field/%d" % (1 if left <= 0.0 else (3 if ripe else 2)), p, 0.0, WIDE, Color.WHITE, Color(0, 0, 0.35 * (1.0 - fresh), 0.3 * i), 0.02)
		for j in 2:   # man and wife: they wait at the bank, or bend over the rows and go along them
			var t := fposmod(r._t * 0.045 + j * 0.5 + i * 0.2, 1.0)
			var work := left > 0.0 or float(q["prog"]) > 0.0
			var at := p + (Vector2(lerpf(-46.0, 46.0, absf(t * 2.0 - 1.0)), -18.0 + 34.0 * j) if work else Vector2(-22.0 + 44.0 * j, 52.0))
			var turn := (PI * 0.5 if t < 0.5 else -PI * 0.5) if work else PI + 0.3 * (1 - 2 * j)
			v.put("people_new/%d" % j, at, turn, PERSON, Color.WHITE, Color(0.2 if calm else fposmod(r._t * (0.8 if work else 0.14) + j * 0.4, 1.0), 1.0 if work and not calm else 0.0, 0.0, 0.2 + 0.4 * j))


func marks(c: Node2D, run) -> void:
	for q: Dictionary in run.rule.plots:
		if float(q["left"]) <= 0.0:
			Kit.ring(c, q["p"], run.rule.TEND_R, float(q["prog"]) / run.rule.TEND_TIME, UI.GOLD_LIGHT)


func key(run) -> int:
	var n := 0
	for q: Dictionary in run.rule.plots:
		if float(q["left"]) <= 0.0:
			n += 1
	return Kit.beat() * 4 + n if n > 0 else 0


func words(run) -> Array:
	var out := []
	for q: Dictionary in run.rule.plots:
		var left := float(q["left"])
		out.append(Kit.word(q["p"] - Vector2(0, 30), run.rule._s("kr_name") + (" ✓" if left > 0.0 else ""), "", left / run.rule.TENDED_TIME if left > 0.0 else (float(q["prog"]) / run.rule.TEND_TIME if float(q["prog"]) > 0.0 else -1.0), 5.2, UI.GOLD_LIGHT if left > 0.0 else UI.PAPER))
	return out


func edges(run) -> Array:
	var g: Vector2 = run.rule.bot_goal()
	return [{"p": g, "color": UI.GREEN}] if g != Vector2.INF else []
