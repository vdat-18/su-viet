extends RefCounted
## ep10 Đại La 931 in 3D: reads src/game/rules/dai_la.gd. Three gate houses in the gaps of the wall under a grey
## flag until each is ours, then a red one and two of our men at its foot; the relief comes up from the east.
## Sure: the citadel fell before the relief came. The game's: how many gates, where, and how they look.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const GATE := "gate/1"
const TOP := 10.6
const WIDE := 1.45
const TALL := 1.15
const OURS := Color("c23a2c")   # the 2D flag 8b2f3c, lighter: the cloth lies in the shade of the ink
const THEIRS := Color("6d6a66")

var _far := 0.0


func cast(_run) -> Array:
	return ["flag/0", "flag/1", "soldier_dai/0", "soldier_han/1", "soldier_han/0"]


func still(run) -> Array:
	var out := []
	for i in run.rule.gates.size():
		var p: Vector2 = run.rule.gates[i]["p"]
		var turn := PI * 0.5 if i == 0 else 0.0   # the west gate looks west, the others north and south
		out.append([GATE.get_slice("/", 0), 1, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(WIDE, TALL, 1.0)), Coords.to3(p)), Color.WHITE, 0.0, false, -1.0])
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	var t: float = 0.0 if calm else r._t
	for i in r.gates.size():
		var g: Dictionary = r.gates[i]
		var p: Vector2 = g["p"]
		var ours: bool = g["taken"]
		var k: float = g["prog"]
		var tone := OURS if ours else THEIRS
		var drop := 0.0 if ours else 3.0 * k        # theirs comes down while we stand there
		v.put("flag/0", p + Vector2(0, -6), 0.0, 1.0 if ours else 0.8, tone, Color(0, 0, 0, 0.3 * i), TOP - drop - 1.0)
		if ours:
			for s: float in [-1.0, 1.0]:      # two of ours keep it, outside the way through
				var side := Vector2(10.0 * s, 0.0) if i > 0 else Vector2(0.0, 10.0 * s)
				var out: Vector2 = [Vector2(-34, 0), Vector2(0, -34), Vector2(0, 34)][i % 3]
				v.put("soldier_dai/0", p + side * 6.6 + out, Coords.yaw(out.angle()) if i != 1 else PI, 2.3, Color.WHITE, Color(fposmod(t * 0.3 + i * 0.3 + s * 0.2, 1.0), 0.0, 0.0, 0.2 * i))
	_relief(v, run, r, delta, calm)


## The relief army on the far side of the fields: a few men and flags that come closer as its time runs out.
func _relief(v, run, r, delta: float, calm: bool) -> void:
	if r.relief_here or r.taken >= r.gates.size():
		_far = move_toward(_far, 1.3, delta * 0.15)
	else:
		_far = maxf(_far, clampf(r.relief_t / r.RELIEF_TIME, 0.0, 1.0))
	if _far >= 1.3:
		return
	var x: float = run.WW + 60.0 + 620.0 * (1.0 - minf(_far, 1.0))
	for i in 9:
		var p := Vector2(x + 46.0 * (i / 3) + 9.0 * (i % 2), run.WH * 0.5 + (i % 3 - 1) * 46.0)
		v.put("soldier_han/%d" % (1 if i != 4 else 0), p, Coords.yaw(PI), 2.7, Color.WHITE, Color(0.0 if calm else fposmod(r._t * 0.7 + i * 0.17, 1.0), 1.0, 0.0, i * 0.1))
	v.put("flag/0", Vector2(x - 20.0, run.WH * 0.5 - 70.0), 0.0, 0.9, Color("7d2a36"), Color(0, 0, 0, 0.5))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for g: Dictionary in r.gates:
		if g["taken"]:
			Kit.ring(c, g["p"], r.GATE_R * 0.6, -1.0, Color(UI.GOLD, 0.5), false)
		else:
			Kit.ring(c, g["p"], r.GATE_R, g["prog"], UI.RED)


func key(run) -> int:
	var n: int = run.rule.taken
	return n if n >= run.rule.gates.size() else Kit.beat(10)


func words(run) -> Array:
	var out := []
	for g: Dictionary in run.rule.gates:
		if g["taken"]:
			out.append(Kit.word(g["p"], "✓", "", -1.0, TOP + 8.0))
		elif float(g["prog"]) > 0.0:
			out.append(Kit.word(g["p"], "", "", g["prog"], TOP + 6.0))
	return out


func edges(run) -> Array:
	var r = run.rule
	var p: Vector2 = r.bot_goal()       # the nearest gate that is not ours yet
	return [{"p": p, "color": UI.RED}] if p != Vector2.INF else []


## What the picture leans to while nobody attacks (extras.gd look()): the same place as the arrow at the rim.
func look(run) -> Vector2:
	var to := edges(run)
	return to[0]["p"] if not to.is_empty() else Vector2.INF
