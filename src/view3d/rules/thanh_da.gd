extends RefCounted
## ep16, 1285 in 3D: reads src/game/rules/thanh_da.gd. Four rice stores on posts: full with sacks, half empty while the rice is
## carried out, empty with a green flag, plundered with a red one. When a store is empty the villagers walk off with the rice.
## Sure: "empty gardens, empty houses", and that the Yuan ran short of food. Inferred: stores on posts. No house is burnt.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const WALK_T := 6.0
const PACE := 62.0

var _gone := {}             # store -> seconds since its rice left
var _was := {}


func cast(_run) -> Array:
	return ["granary/0", "granary/1", "granary/2", "granary/3", "villager/0", "villager/1", "villager/3", "goods/0"]


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	for i in r.granaries.size():
		var g: Dictionary = r.granaries[i]
		var p: Vector2 = g["p"]
		var st: String = g["state"]
		var look := 0
		match st:
			"full": look = 0 if float(g["stock"]) > 0.85 else 1
			"empty": look = 2
			"taken": look = 3
		var turn: float = [0.22, -0.18, 0.15, -0.25][i % 4]
		v.put("granary/%d" % look, p, turn, 1.0, Color.WHITE, Color(0, -1.0, 0, 0.2 * i))
		if st == "empty" and _was.get(i, "full") == "full":
			_gone[i] = 0.0
		_was[i] = st
		if st == "full" and not calm:      # those who wait to carry it away
			var busy: bool = float(g["stock"]) < 1.0 and run.player.position.distance_to(p) < r.USE_R
			for j in 2:
				var at := p + Vector2(-62.0 + 20.0 * j, 52.0 + 8.0 * j)
				v.put("villager/%d" % (j * 3), at, PI + 0.4 * (1 - 2 * j), 2.35, Color.WHITE, Color(fposmod(r._t * (1.1 if busy else 0.3) + 0.4 * j, 1.0), 1.0 if busy else 0.0, 0, 0.3 + 0.4 * j))
		if _gone.has(i):
			_gone[i] += delta
			var k: float = _gone[i] / WALK_T
			if k >= 1.0:
				_gone.erase(i)
				continue
			for j in 4:                    # home with it, to the west
				var at := p + Vector2(-50.0 - PACE * _gone[i] + 26.0 * j, 40.0 + 14.0 * (j % 2))
				v.put("villager/%d" % (3 if j % 2 == 0 else 1), at, Coords.yaw(PI), 2.35, Color.WHITE, Color(fposmod(float(_gone[i]) * 1.1 + 0.27 * j, 1.0), 9.0 + minf(k, 0.98), 0, 0.2 * j))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for g: Dictionary in r.granaries:
		if g["state"] != "full":
			continue
		Kit.ring(c, g["p"], r.USE_R, 1.0 - float(g["stock"]), UI.GOLD)
		if float(g["loot"]) > 0.0:         # the other way round, outside: they are at it
			var a := -PI * 0.5 - TAU * float(g["loot"])
			DrawKit.arc(c, g["p"], r.USE_R + 14.0, a, -PI * 0.5, 40, UI.INK, 15.0)
			DrawKit.arc(c, g["p"], r.USE_R + 14.0, a, -PI * 0.5, 40, UI.RED, 10.0)


func key(run) -> int:
	for g: Dictionary in run.rule.granaries:
		if g["state"] == "full":
			return Kit.beat(12)
	return 0


func words(run) -> Array:
	var r = run.rule
	var out := []
	for g: Dictionary in r.granaries:
		var full: bool = g["state"] == "full"
		var mark: String = "td_label" if full else ("td_label_empty" if g["state"] == "empty" else "td_label_taken")
		var bar := -1.0
		if full and float(g["stock"]) < 1.0:
			bar = 1.0 - float(g["stock"])
		out.append(Kit.word(g["p"], r._s(mark) + (" ✓" if g["state"] == "empty" else ""), "", bar, 9.6,
			UI.GOLD_LIGHT if full else (Color("9fdc8a") if g["state"] == "empty" else Color("ff8a70"))))
	return out


## As in 2D: to every store that still has rice; red while it is being plundered.
func edges(run) -> Array:
	var out := []
	for g: Dictionary in run.rule.granaries:
		if g["state"] == "full":
			out.append({"p": g["p"], "color": UI.RED if float(g["loot"]) > 0.0 else UI.GOLD})
	return out
