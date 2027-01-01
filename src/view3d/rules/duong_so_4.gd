extends RefCounted
## ep24b Đông Khê 1950 in 3D: two places on Route 4 where the road is cut (src/game/rules/duong_so_4.gd counts the seconds).
## Felled logs lie beside the road until somebody stands there; then they bar it and three men lie in wait behind them. The fort
## on its hill is scenery: what the rules send out as "the strongpoint" is its garrison (models/garrison.gd).

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const HIGH := 2.55
const MEN := [["soldier_vm/1", -34.0, -56.0], ["soldier_vm/0", -40.0, 46.0], ["soldier_vm/1", -58.0, 4.0]]
const AIM := 3.0

var _bar: Array = [0.0, 0.0]      # how far the logs are across the road, 0..1
var _seen := false
var _over := 0.0


func cast(_run) -> Array:
	return ["log/0", "log/2", "soldier_vm/0", "soldier_vm/1", "flag/0"]


func still(run) -> Array:
	var out: Array = []
	for p: Vector2 in run.rule.pts:   # a post beside the road, its name is written by words()
		out.append(["log", 2, Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.3), Coords.to3(p + Vector2(64, -92))), Color.WHITE, 0.0, false, -1.0])
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	for i in 2:
		var p: Vector2 = r.pts[i]
		var on: bool = float(r.left[i]) > 0.0
		var want := 1.0 if on else clampf(float(r.cap[i]) / r.CAP_TIME, 0.0, 1.0) * 0.8
		_bar[i] = move_toward(_bar[i], want, delta * 1.6)
		var k: float = smoothstep(0.0, 1.0, _bar[i])
		for j in 2:     # rolled from the verge on to the road
			var side := -1.0 if j == 0 else 1.0
			v.put("log/0", p + Vector2(8.0 * side, lerpf(66.0 * side, 20.0 * side, k)), lerpf(0.12, PI * 0.5 + 0.12 * side, k), 1.15)
		if k > 0.5:
			for j in MEN.size():
				var q: Array = MEN[j]
				var at := p + Vector2(q[1], q[2])
				var face := 0.0
				var near := 99999.0
				for e: Unit in run.enemies:     # they look at whoever comes up the road
					if is_instance_valid(e) and e.position.distance_to(at) < near:
						near = e.position.distance_to(at)
						face = (e.position - at).angle()
				var busy: bool = on and near < r.BLOCK_R + 60.0
				var t: float = fposmod(r._t * 0.7 + j * 0.34, 1.0)
				var act := 0.0
				if busy and not calm:
					act = AIM + t * 1.4 if t < 0.7 else 4.25 + (t - 0.7) * 2.3
				v.put(q[0], at, Coords.yaw(face), HIGH, Color.WHITE, Color(t, act, 0.0, j * 0.3), (1.0 - smoothstep(0.5, 0.9, k)) * -2.0)
	_fort(v, run, delta)


## Smoke over the fort and its plain flag gone, once the garrison is beaten.
func _fort(v, run, delta: float) -> void:
	var at := Vector2.INF
	for q: Dictionary in v.scene.get("props", []):
		if str(q["m"]) == "fort/0":
			at = Vector2(float(q["at"][0]) * run.WW, float(q["at"][1]) * run.WH)
	if at == Vector2.INF:
		return
	var b = run.boss
	if b != null and is_instance_valid(b) and b.hp > 0.0:
		_seen = true
	elif _seen:
		_over += delta
	if _over < 1.5:
		v.put("flag/0", at + Vector2(42, 24), 0.0, 0.7, Color("77808a"), Color(0, 0, 0, 0.2), 6.6 - _over * 2.5)
	if _over > 0.0 and fmod(_over, 0.35) < delta:
		v.smoke(at + Vector2(20.0 * sin(_over * 9.0), 0), 2.2, 6.0)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	var ours: Color = Pal.pick("ally", UI.JADE)
	for i in 2:
		var p: Vector2 = r.pts[i]
		if float(r.left[i]) > 0.0:
			DrawKit.disc(c, p, r.BLOCK_R, Color(UI.GOLD, 0.13))
			DrawKit.circle_line(c, p, r.BLOCK_R, Color(UI.INK, 0.35), 8.0, 56)
			DrawKit.circle_line(c, p, r.BLOCK_R, Color(UI.GOLD, 0.85), 4.0, 56)
			DrawKit.arc(c, p, r.BLOCK_R - 10.0, -PI * 0.5, -PI * 0.5 + TAU * float(r.left[i]) / r.BLOCK_TIME, 56, ours, 8.0)
		else:
			Kit.ring(c, p, r.CAP_R, float(r.cap[i]) / r.CAP_TIME)


func key(run) -> int:
	return Kit.beat(10)


func words(run) -> Array:
	var r = run.rule
	var out: Array = []
	for i in 2:
		var on: bool = float(r.left[i]) > 0.0
		out.append(Kit.word(r.pts[i] + Vector2(64, -92), r._s("d4_name_w" if i == 0 else "d4_name_e"),
			("✓ " + r._s("d4_state_on") % int(ceil(float(r.left[i])))) if on else "", float(r.left[i]) / r.BLOCK_TIME if on else -1.0, 6.4, UI.GOLD_LIGHT if on else UI.PAPER))
	return out


func edges(run) -> Array:
	var r = run.rule
	var g: Vector2 = r.bot_goal()
	return [{"p": g, "color": UI.GOLD}] if g != Vector2.INF and (float(r.left[0]) <= 0.0 or float(r.left[1]) <= 0.0) else []
