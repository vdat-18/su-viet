extends RefCounted
## ep26b in 3D: three family plots, cracked and yellow until somebody tends them, then green in water, with the family at
## work in them. Reads src/game/rules/khoan_ruong.gd only. The field is a metaphor (the battle says so); contract farming,
## 1981 and 1988, is history. No person is ever the enemy: pests and weather are.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const PERSON := 2.4
const WIDE := 1.27         # field.gd is 10 x 7 m, a plot of the rule 12.8 x 8.8

const EGRETS := [Vector2(-78, -34), Vector2(84, 30), Vector2(70, 52), Vector2(-88, 26)]   # round a plot that is green
const SHY := 120.0

const CROWD := 190.0       # battle pixels: the great swarm this near hangs over the plot

var _clear: Array[float] = [0.0, 0.0, 0.0]   # plot -> how far its people have moved out from under the swarm
var _low: Array[float] = [0.0, 0.0, 0.0]     # plot -> how far its name has gone down to the near bank
var _air := {}             # bird -> how far into its flight, 0 = it stands


func cast(_run) -> Array:
	return ["field/1", "field/2", "field/3", "people_new/0", "people_new/1", "harvest/4", "harvest/5"]


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	for i in r.plots.size():
		var q: Dictionary = r.plots[i]
		var p: Vector2 = q["p"]
		var left := float(q["left"])
		var over: bool = is_instance_valid(run.boss) and (run.boss.position as Vector2).distance_to(p) < CROWD
		_clear[i] = move_toward(_clear[i], 1.0 if over else 0.0, delta * 1.5)
		_low[i] = move_toward(_low[i], 1.0 if over and run.boss.position.y < p.y + 20.0 else 0.0, delta * 1.5)   # the swarm in front of it: the name stays above
		var out := smoothstep(0.0, 1.0, _clear[i])
		var ripe: bool = left > 0.0 and left < r.TENDED_TIME * 0.3    # before it must be tended again it turns gold
		var fresh: float = clampf((r.TENDED_TIME - left) * 2.0, 0.0, 1.0) if left > 0.0 else 1.0
		v.put("field/%d" % (1 if left <= 0.0 else (3 if ripe else 2)), p, 0.0, WIDE, Color.WHITE, Color(0, 0, 0.35 * (1.0 - fresh), 0.3 * i), 0.02)
		if left > 0.0:
			_egrets(v, run, i, p, delta, calm)
		for j in 2:   # man and wife: they wait at the bank, or bend over the rows and go along them
			var t := fposmod(r._t * 0.045 + j * 0.5 + i * 0.2, 1.0)
			var work := out < 0.5 and (left > 0.0 or float(q["prog"]) > 0.0)
			var at := p + (Vector2(lerpf(-46.0, 46.0, absf(t * 2.0 - 1.0)), -18.0 + 34.0 * j) if work else Vector2(-22.0 + 44.0 * j, 52.0))
			at = at.lerp(p + Vector2(-88.0 if j == 0 else -112.0, 8.0 + 30.0 * j), out)   # they wait beside it until the swarm has gone
			var turn := (PI * 0.5 if t < 0.5 else -PI * 0.5) if work else PI + 0.3 * (1 - 2 * j)
			v.put("people_new/%d" % j, at, turn, PERSON, Color.WHITE, Color(0.2 if calm else fposmod(r._t * (0.8 if work else 0.14) + j * 0.4, 1.0), 1.0 if work and not calm else 0.0, 0.0, 0.2 + 0.4 * j))


## Egrets stand by a plot that is tended; somebody comes near and they fly up, go round and settle again.
func _egrets(v, run, i: int, p: Vector2, delta: float, calm: bool) -> void:
	for j in EGRETS.size():
		if (i + j) % 2 == 0:
			continue
		var at: Vector2 = p + EGRETS[j]
		var t := float(_air.get(i * 10 + j, 0.0))
		if t <= 0.0:
			var near: bool = not calm and (run.player.position as Vector2).distance_to(at) < SHY
			for e in run.enemies:
				near = near or not calm and is_instance_valid(e) and (e.position as Vector2).distance_to(at) < SHY
			if near:
				t = 0.001
		if t > 0.0:
			t += delta / 7.0
			t = t if t < 1.0 else 0.0
		_air[i * 10 + j] = t
		if t <= 0.0:
			v.put("harvest/4", at, 0.9 * j + i, 1.0, Color.WHITE, Color(0, 0, 0, 0.2 * j))
		else:
			var a := TAU * t
			var off := Vector2(sin(a), (1.0 - cos(a)) * -0.45) * (110.0 + 30.0 * j)
			var way := Vector2(cos(a), -sin(a) * 0.45)
			v.put("harvest/5", at + off, Coords.yaw(way.angle()), 1.0, Color.WHITE, Color(fposmod(run.rule._t * 1.6 + j * 0.3, 1.0), 0, 0, 0.2 * j), 9.0 * sin(PI * t))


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
	for i in run.rule.plots.size():
		var q: Dictionary = run.rule.plots[i]
		var left := float(q["left"])
		var low := smoothstep(0.0, 1.0, _low[i])   # its name goes down to the near bank, clear of the swarm
		out.append(Kit.word(q["p"] + Vector2(0, lerpf(-30.0, 66.0, low)), run.rule._s("kr_name") + (" ✓" if left > 0.0 else ""), "", left / run.rule.TENDED_TIME if left > 0.0 else (float(q["prog"]) / run.rule.TEND_TIME if float(q["prog"]) > 0.0 else -1.0), lerpf(5.2, 0.4, low), UI.GOLD_LIGHT if left > 0.0 else UI.PAPER))
	return out


func edges(run) -> Array:
	var g: Vector2 = run.rule.bot_goal()
	return [{"p": g, "color": UI.GREEN}] if g != Vector2.INF else []
