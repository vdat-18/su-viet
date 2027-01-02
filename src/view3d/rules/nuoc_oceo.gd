extends RefCounted
## ep04c, living with the water at Oc Eo: what src/game/rules/nuoc_oceo.gd knows, seen in 3D. The water rises over the plain
## and the three yards stay dry (mounds in the scene file), so that a child sees where to run; the last seconds before it, the
## hollows already fill.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const HIGH := 0.5            # metres at the full
const LOW := 0.035           # first puddles
const WARN := 3.0            # seconds before the flood
const RISE := 1.5


func cast(_run) -> Array:
	return ["hut/2", "sampan/0", "trade_ship/1", "goods/1", "soldier_cham/2", "flag/0"]


func still(run) -> Array:
	var out := []
	for p: Vector2 in run.rule.yards:
		var q := p + Vector2(0, -62)
		out.append(["hut", 2, Transform3D(Basis().scaled(Vector3.ONE * 1.3), Coords.to3(q, 0.9)), Color.WHITE, 0.0, false, -1.0])
		out.append(["goods", 1, Transform3D(Basis(Vector3.UP, 0.8), Coords.to3(p + Vector2(70, -30), 0.8)), Color.WHITE, 0.0, true, 0.0])
	return out


static func height(r) -> float:
	var t := float(r._clock)
	if t < r.DRY:
		var ebb: float = 1.0 - smoothstep(0.0, 2.0, t) if r._floods > 0 else 0.0
		return maxf(HIGH * ebb, LOW * smoothstep(r.DRY - WARN, r.DRY, t))
	return lerpf(LOW, HIGH, smoothstep(0.0, RISE, t - r.DRY))


func step(v, run, _delta: float, calm: bool) -> void:
	var r = run.rule
	var y := height(r)
	v.water_level = y if y > 0.004 else NAN
	var t := 0.0 if calm else float(r._t)
	if is_instance_valid(run.target):   # the store to guard is one house among many: a plain pennant over its roof says which
		v.put("flag/0", run.target.position + Vector2(38, -22), 0.0, 1.7, UI.GOLD, Color(0, 0, 0, 0.6))
	for i in r.yards.size():   # a dugout at every yard: on the mud, or riding at its rope
		var p: Vector2 = r.yards[i]
		var hearth := p + Vector2(-44, -8)   # the evening fire before the house: dry ground is where the light is
		v.flame(hearth, 0.55, 0.1)
		v.lamp(hearth, 9.0, 0.66 + 0.05 * sin(t * 4.0 + i * 2.0))
		v.put("sampan/0", p + Vector2(-150, 60), 0.5 + (0.12 * sin(t * 0.8 + i) if y > 0.2 else 0.0), 1.2, Color.WHITE, Color(0, 0, 0, 0.3), (y - 0.1 if y > 0.15 else 0.0) + (0.05 * sin(t * 1.6 + i) if y > 0.2 else 0.0))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	var soon: bool = r._flood or r._clock > r.DRY - WARN
	for p: Vector2 in r.yards:
		var in_: bool = r._flood and run.player.position.distance_to(p) < r.YARD_R
		Kit.ring(c, p, r.YARD_R, -1.0, UI.JADE_LIGHT if in_ else (UI.GOLD if soon else Color(UI.PAPER, 0.35)), soon)


func key(run) -> int:
	return Kit.beat() if run.rule._flood or run.rule._clock > run.rule.DRY - WARN else -7


## The seconds stand over the nearest yard only, where one looks when the water comes.
func words(run) -> Array:
	var r = run.rule
	if not r._flood and r._clock < r.DRY - 4.0:
		return []
	var p := _nearest(r, run.player.position)
	var left: float = (r.DRY + r.FLOOD - r._clock) / r.FLOOD if r._flood else (r._clock - r.DRY + 4.0) / 4.0
	return [Kit.word(p + Vector2(0, -50), r.hud_text(), "", left, 11.0)]


static func _nearest(r, at: Vector2) -> Vector2:
	var best: Vector2 = r.yards[0]
	for p: Vector2 in r.yards:
		if p.distance_to(at) < best.distance_to(at):
			best = p
	return best


func edges(run) -> Array:
	var r = run.rule
	if r._flood or r._clock > r.DRY - WARN:
		return [{"p": _nearest(r, run.player.position), "color": UI.JADE_LIGHT}]
	return []


## What the picture leans to while nobody attacks (extras.gd look()): the same place as the arrow at the rim.
func look(run) -> Vector2:
	var to := edges(run)
	return to[0]["p"] if not to.is_empty() else Vector2.INF
