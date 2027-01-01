extends RefCounted
## ep02 in 3D: the great crossbow of Cổ Loa on its round platform, which turns to whoever comes nearest, and the store of bronze
## arrows that feeds it (src/game/rules/co_loa.gd). As many sheaves lie by the bow as it has arrows.

const Kit := preload("res://src/view3d/rules_kit.gd")
const SIGN := Color("ffd24d")   # gold that stays gold over its ink line, flat on the ground
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const BOW := "gun/0"
const ARROW := "projectile/0"
const SHEAF := "old_set/5"

var _turn := 0.0
var _kick := 0.0
var _shots := 0


func cast(_run) -> Array:
	return [BOW, ARROW, SHEAF, "old_set/4"]


func still(run) -> Array:
	return [["old_set", 4, Transform3D(Basis(), Coords.to3(run.rule.store - Vector2(0, 30), 0.0)), Color.WHITE, 0.0, false, -1.0]]


func step(v, run, delta: float, _calm: bool) -> void:
	var r = run.rule
	var near = r._nearest_for_aim()
	if near != null:
		_turn = lerp_angle(_turn, Coords.yaw((near.position - r.tower).angle()), 1.0 - exp(-6.0 * delta))
	if r.shots != _shots:
		_shots = r.shots
		_kick = 1.0
	_kick = move_toward(_kick, 0.0, delta * 3.0)
	var back := Vector2(sin(_turn), cos(_turn)) * 7.0 * _kick * _kick
	v.put(BOW, r.tower + back, _turn, 1.25, Color.WHITE, Color(0, -1.0, 0, 0))
	for i in ceili(r.ammo / 4.0):
		v.put(SHEAF, r.tower + Vector2.from_angle(0.5 + i * 0.5) * 66.0, i * 1.1, 1.2)
	for b: Dictionary in r.bolts:   # three arrows of a volley, one picture of them is the rule's one blow
		var k := clampf(float(b["age"]) / 0.18, 0.0, 1.0)
		var way: Vector2 = b["b"] - b["a"]
		for j: int in [-1, 0, 1]:
			var p: Vector2 = (b["a"] as Vector2).lerp(b["b"], k) + way.orthogonal().normalized() * j * 9.0
			v.put(ARROW, p, Coords.yaw(way.angle()), 2.2, Color(1.0, 0.86, 0.6), Color(0, 0, 0, 0), lerpf(4.2, 1.6, k))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	var full: bool = r.ammo >= r.MAX_AMMO
	for i in 48:   # how far it shoots, in strokes
		if i % 2 == 0:
			DrawKit.arc(c, r.tower, r.RANGE, TAU * i / 48.0, TAU * (i + 1) / 48.0, 4, Color(SIGN, 0.28), 4.0)
	Kit.ring(c, r.store, r.STORE_R, r.ammo / r.MAX_AMMO, Color(SIGN, 0.5) if full else (run.Pal.pick("bad", UI.RED) if r.ammo < 4.0 else SIGN), not full)


func key(run) -> int:
	return int(run.rule.ammo * 4.0) + (Kit.beat() * 100 if run.rule.ammo < run.rule.MAX_AMMO else 0)


func words(run) -> Array:
	var r = run.rule
	var empty: bool = r.ammo < 1.0
	return [Kit.word(r.tower, r.hud_text() if r.ammo < 4.0 else "", "", clampf(r.ammo / r.MAX_AMMO, 0.0, 1.0), 7.5, Color("ff9a7a") if empty else UI.GOLD_LIGHT)]


func edges(run) -> Array:
	return [{"p": run.rule.store, "color": UI.GOLD}] if run.rule.ammo < 4.0 else []
