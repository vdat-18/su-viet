extends RefCounted
## ep04b, a harbour of Champa: what src/game/rules/cang_buon.gd knows, seen in 3D. A trader sails into one of the two coves and
## ties up; its cargo lies on the landing stage while it waits; what was received piles up in the harbour; then it sails.

const Kit := preload("res://src/view3d/rules_kit.gd")
const SHIP := "trade_ship/0"
const COME := 2.6            # seconds from the open water to the quay
const BERTH := 132.0          # battle pixels from the quay to where she lies
const AWAY := 340.0          # ... and to where she comes from
const WARES := ["goods/2", "survey/2", "log/0"]

var _was: Array = [0.0, 0.0]
var _gone: Array = [99.0, 99.0]
var _far: Array = [1.0, 1.0]  # of each ship, 0 at the quay .. 1 away
var _got: Array = []          # kinds of cargo received


func cast(_run) -> Array:
	return [SHIP, "jetty/0", "flag/0", "villager/3", "goods/1"] + WARES


static func _out(run, q: Dictionary) -> float:   # the cove of the northern quay opens to the north
	return -1.0 if (q["p"] as Vector2).y < run.WH * 0.5 else 1.0


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	while _got.size() < r.delivered:
		_got.append(_last(r))
	for i in r.quays.size():
		var q: Dictionary = r.quays[i]
		var p: Vector2 = q["p"]
		var side := _out(run, q)
		var left := float(q["ship"])
		_gone[i] = 0.0 if left > 0.0 else float(_gone[i]) + delta
		_was[i] = left
		v.put("jetty/0", p + Vector2(0, 34.0 * side), 0.0 if side < 0.0 else PI, 1.25, Color.WHITE, Color(0, 0, 0, 0), -1.05)
		Kit.flag(v, p + Vector2(-62, -10 * side), 0.5 if left > 0.0 else 0.0, 0.9)
		if left > 0.0 and float(_far[i]) >= 1.0:
			_far[i] = 0.999
		var to := 1.0 if left <= 0.0 and float(_gone[i]) > 1.2 else 0.0   # she casts off a moment after the last load
		_far[i] = move_toward(float(_far[i]), to, delta / COME) if left > 0.0 or float(_far[i]) < 1.0 else 1.0
		var k: float = smoothstep(0.0, 1.0, _far[i])   # 0 at the quay .. 1 out of sight
		if k < 0.999:
			var t := 0.0 if calm else float(r._t)
			var at := p + Vector2(64.0 * k, (BERTH + (AWAY - BERTH) * k) * side)
			var sailing := clampf(k * 4.0, 0.0, 1.0)
			var bow := lerpf(PI * 0.5, (PI if side < 0.0 else 0.0) if left > 0.0 else (0.0 if side < 0.0 else PI), sailing)
			v.put(SHIP, at, bow, 1.5, Color.WHITE, Color(fposmod(t * 0.3, 1.0), 0.0, 0.0, 0.35), -0.1 + 0.08 * sin(t * 1.4 + i))
		if left > 0.0 and k < 0.1:
			v.put(WARES[int(q["good"])], p + Vector2(30, 2 * side), 0.3, 1.15)
			v.put("villager/3", p + Vector2(-26, 8 * side), -PI * 0.5, 2.4, Color.WHITE, Color(0.0 if calm else fposmod(r._t * 0.5, 1.0), 0, 0, 0.4))
	for n in mini(_got.size(), 8):
		v.put(WARES[_got[n]], Vector2(run.WW * 0.055 + 52.0 * (n % 2), run.WH * 0.36 + 58.0 * (n / 2)), 0.3 * n, 1.1)


## The rule empties the quay when it hands the cargo over, but leaves what it was.
func _last(r) -> int:
	for i in r.quays.size():
		if float(r.quays[i]["ship"]) <= 0.0 and float(_was[i]) > 0.0:
			return int(r.quays[i]["good"])
	return 0


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for q: Dictionary in r.quays:
		if float(q["ship"]) > 0.0:
			Kit.ring(c, q["p"], r.CAP_R, float(q["cap"]) / r.CAP_TIME, UI.RED if r._pirates_at(q["p"]) else UI.GOLD)
		else:
			Kit.ring(c, q["p"], r.CAP_R, -1.0, Color(UI.PAPER, 0.3), false)


func key(run) -> int:
	for q: Dictionary in run.rule.quays:
		if float(q["ship"]) > 0.0:
			return Kit.beat()
	return -7


func words(run) -> Array:
	var r = run.rule
	var out := []
	for q: Dictionary in r.quays:
		if float(q["ship"]) > 0.0:
			out.append(Kit.word((q["p"] as Vector2) + Vector2(0, 30.0 * _out(run, q)), str(r._s(r.GOODS[int(q["good"])])).trim_suffix("!"), "", float(q["ship"]) / r.SHIP_WAIT, 7.5))
	return out


func edges(run) -> Array:
	var out := []
	for q: Dictionary in run.rule.quays:
		if float(q["ship"]) > 0.0:
			out.append({"p": q["p"], "color": UI.RED if run.rule._pirates_at(q["p"]) else UI.GOLD})
	return out


## What the picture leans to while nobody attacks (extras.gd look()): the same place as the arrow at the rim.
func look(run) -> Vector2:
	var to := edges(run)
	return to[0]["p"] if not to.is_empty() else Vector2.INF
