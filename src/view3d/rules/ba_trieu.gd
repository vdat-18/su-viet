extends RefCounted
## ep05 in 3D: the misty wood (src/game/rules/ba_trieu.gd). When the dash becomes a charge an elephant of light runs with the hero
## and thins out again within half a second: the LEGEND, as the words of the battle say, never a beast of the army.

const Kit := preload("res://src/view3d/rules_kit.gd")
const SIGN := Color("ffd24d")   # gold that stays gold over its ink line, flat on the ground
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const BEAST := "elephant/0"
const GLOW := Color(1.5, 1.2, 0.62)
const LEAVING := 9.0      # toon.gdshader: walks and thins out
const FADE := 0.55

var _at := Vector2.ZERO
var _turn := 0.0
var _gone := 9.0          # seconds since the charge ended
var _beat := 0.0
var _flecks := PackedVector3Array()   # sun through the leaves: x, y (battle), size


func cast(_run) -> Array:
	return [BEAST]


## Ferns at the feet of the woods, inside them and round the rocks: nothing that stops anybody.
func still(run) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 248
	if run.terrain == null:
		return out
	for z: Dictionary in run.terrain.zones:
		if str(z["t"]) != "forest" or z["kind"] == "line":
			continue
		var far := Vector2(z["rx"], z["ry"])
		var n := clampi(int((far.x + far.y) / 42.0), 5, 16)
		for i in n:
			var p: Vector2 = z["c"] + Vector2.from_angle(TAU * i / n + rng.randf_range(-0.2, 0.2)) * (far * rng.randf_range(0.92, 1.05))
			if Rect2(20, 20, run.WW - 40, run.WH - 40).has_point(p):
				out.append(["old_set", 9, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.5)), Coords.to3(p, 0.0)), Color.WHITE, 0.0, i % 2 == 1, -1.0])
		for i in int(n * 1.3):
			var q: Vector2 = z["c"] + Vector2.from_angle(rng.randf() * TAU) * far * sqrt(rng.randf()) * 0.95
			_flecks.append(Vector3(q.x, q.y, rng.randf_range(0.8, 2.0)))
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	if r.charging and is_instance_valid(run.player):
		_at = run.player.position
		if run.player.vel.length() > 1.0:
			_turn = Coords.yaw(run.player.vel.angle())
		if _gone > FADE:
			for k in 3:
				v.fx.mark(_at, 1.0 + k, 5.0 + 2.0 * k, Color(1.0, 0.86, 0.4, 0.9), 0.5 + 0.15 * k, 0.86)
		_gone = 0.0
	else:
		_gone += delta
	if _gone < FADE:
		_beat = fposmod(_beat + delta * 2.6, 1.0)
		var act := LEAVING + (0.52 if r.charging else lerpf(0.52, 0.98, _gone / FADE))
		v.put(BEAST, _at, _turn, 2.55, GLOW, Color(_beat, act, 0.25, 0.3))
		if not calm:
			v.glint(_at + Vector2.from_angle(_beat * TAU) * 40.0, 3.0)
	if v.low:
		return
	for i in _flecks.size():
		var f := _flecks[i]
		var p := Vector2(f.x, f.y)
		if p.distance_squared_to(run.player.position) < 490000.0:
			var s := f.z * (1.0 if calm else 1.0 + 0.12 * sin(r._t * 0.7 + i))
			v.fx.flats.lay(p.x * Coords.M, 0.09, p.y * Coords.M, s * 0.7, s * 1.5, 0.6, Color(0.96, 0.93, 0.55, 0.22), 0.0, 0.0)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for t: Dictionary in r.trail:
		var a := 1.0 - float(t["age"]) / 0.5
		DrawKit.disc(c, t["p"], r.CHARGE_R * (0.5 + 0.5 * a), Color(r.GOLD_ROBE, 0.14 * a))
	if not r.charging and is_instance_valid(run.player) and r.charge_cd <= 0.0 and r.morale >= r.MORALE_NEED:
		Kit.ring(c, run.player.position, r.CHARGE_R * 0.62, -1.0, SIGN, true)


func key(run) -> int:
	var r = run.rule
	if not r.trail.is_empty() or r.charging:
		return Engine.get_process_frames() / 2
	return int(run.player.position.x * 0.5) * 7919 + int(run.player.position.y * 0.5) if r.charge_cd <= 0.0 and r.morale >= r.MORALE_NEED else 0


func words(run) -> Array:
	var r = run.rule
	if _gone < FADE:
		return []
	if is_instance_valid(run.player) and r.charge_cd <= 0.0 and r.morale >= r.MORALE_NEED:
		return [Kit.word(run.player.position, r.hud_text(), "", -1.0, 11.5)]
	return []
