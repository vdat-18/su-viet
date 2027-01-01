extends RefCounted
## ep03 in 3D: the post of the envoys on the pass (src/game/rules/trieu_da.gd). While it is calm the smoke of their hearth rises
## straight and the light is cool; the tenser it gets, the harder the wind pulls at the flag and the redder the sky.

const Kit := preload("res://src/view3d/rules_kit.gd")
const SIGN := Color("ffd24d")   # gold that stays gold over its ink line, flat on the ground
const Coords := preload("res://src/view3d/coords.gd")
const Land := preload("res://src/view3d/world/land.gd")
const CALM := Color("#e6efe4")
const TENSE := Color("#ffc6a4")

var _puff := 0.0
var _heat := 0.3
var _wind := -1.0


func cast(_run) -> Array:
	return ["flag/0", "lamp/1", "villager/4", "villager/0"]


func still(run) -> Array:
	var p: Vector2 = run.rule.post
	return [["tent", 0, Transform3D(Basis(Vector3.UP, 0.15).scaled(Vector3.ONE * 1.15), Coords.to3(p + Vector2(-22, -34), 0.0)), Color.WHITE, 0.0, false, -1.0],
		["horse", 2, Transform3D(Basis(Vector3.UP, -0.9).scaled(Vector3.ONE * 2.1), Coords.to3(p + Vector2(-128, 22), 0.0)), Color.WHITE, 0.0, false, -1.0],
		["goods", 1, Transform3D(Basis(Vector3.UP, 0.6), Coords.to3(p + Vector2(-82, -8), 0.0)), Color.WHITE, 0.0, false, -1.0]]


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	var p: Vector2 = r.post
	_heat = lerpf(_heat, r.tension / 100.0, 1.0 - exp(-1.5 * delta))
	var k := smoothstep(0.35, 0.8, _heat)
	v.land_.want_day = CALM.lerp(TENSE, k)
	if absf(_wind - _heat) > 0.05:
		_wind = _heat
		v.field.air.weather({"wind": lerpf(0.05, 0.75, k)})
	v.put("flag/0", p + Vector2(58, -58), 0.0, 1.35, Color("4c8446") if not r.state == "tense" else Color("b9782f"))
	v.put("lamp/1", p + Vector2(46, 22), 0.4, 0.55)
	_puff -= delta
	if _puff <= 0.0 and not calm:
		_puff = 0.55
		v.smoke(p + Vector2(46, 22), 0.55, 2.2)
	var beat := 0.0 if calm else fposmod(r._t * 0.25, 1.0)
	v.put("villager/4", p + Vector2(10, 14), PI + 0.5, 2.55, Color.WHITE, Color(beat, 0.0, 0.0, 0.2))     # he carries the staff of an envoy
	v.put("villager/0", p + Vector2(-34, 24), PI - 0.6, 2.5, Color.WHITE, Color(fposmod(beat + 0.4, 1.0), 0.0, 0.0, 0.7))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	var tone: Color = UI.GREEN if r.at_post or r.state == "calm" else (run.Pal.pick("bad", UI.RED) if r.state == "tense" else SIGN)
	Kit.ring(c, r.post, r.POST_R, -1.0, tone, r.at_post or r.tension >= 50.0)


func key(run) -> int:
	var r = run.rule
	return (1 if r.at_post else 0) + ["calm", "mid", "tense"].find(r.state) * 2 + (Kit.beat() * 10 if r.at_post or r.tension >= 50.0 else 0)


func words(run) -> Array:
	var r = run.rule
	return [Kit.word(r.post + Vector2(0, -34), r._s("tdd_rule_post"), "", clampf(r.tension / 100.0, 0.0, 1.0), 9.5, Color("ff9a7a") if r.state == "tense" else UI.PAPER)]


func edges(run) -> Array:
	return [{"p": run.rule.post, "color": UI.GREEN}] if run.rule.tension >= 50.0 else []
