extends RefCounted
## ep23a Yên Thế in 3D: three wooded hills that hide, the base and the ditch dug round it (src/game/rules/yen_the.gd has the
## places and the seconds). The ditch grows piece by piece while somebody digs, sinks in as its time runs out. Woods, base and
## numbers are game design; beaten earth walls with loopholes as at Phồn Xương stand outside the field (scene file).

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const FLAG := Color("a5552f")     # plain, a sign of the game
const DITCH := "trench/0"
const DIGGER := "villager/0"

var _dug := 0.0                   # how much of the ring is there, 0..1


func cast(_run) -> Array:
	return [DITCH, "flag/0", "lamp/1", "soldier_dai/13", "tree/5"]


## Trees as the rule draws them, more of them: one may walk among them, those before the hero open up.
func still(run) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1909
	var v = run.view3d
	for w: Vector2 in run.rule.woods:
		for i in 19:
			var a: float = i * 2.39996 + rng.randf_range(-0.2, 0.2)
			var d: float = sqrt((i + 0.6) / 19.0) * (run.rule.WOOD_R - 12.0)
			var p: Vector2 = w + Vector2.from_angle(a) * d
			var s := rng.randf_range(0.85, 1.25)
			var t := rng.randf_range(0.86, 1.04)
			var tall := rng.randf_range(0.9, 1.15)
			# deep and cool in the middle of the wood, warm where the sun comes in; here and there a fan palm of the midlands
			var tone := Color(0.62, 0.84, 0.86).lerp(Color(1.16, 1.06, 0.72), clampf(d / 190.0 + 0.45 * sin(a * 3.0) * 0.6, 0.0, 1.0)) * t
			if i % 7 == 5:
				out.append(["tree", 5, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * s * 1.05), Coords.to3(p, v.field.lift(p))), Color(tone, 1.0), 0.0, false, -1.0])
			else:
				out.append(["tree_light", 0, Transform3D(Basis(Vector3.UP, a * 2.0).scaled_local(Vector3(s, s * tall, s) * 1.12), Coords.to3(p, v.field.lift(p))), Color(tone, 1.0), 0.0, i % 4 == 3, -1.0])
		for i in 9:
			var p: Vector2 = w + Vector2.from_angle(i * 0.7 + 0.3) * rng.randf_range(60.0, run.rule.WOOD_R)
			out.append(["reeds", 1, Transform3D(Basis(Vector3.UP, i * 1.3).scaled(Vector3.ONE * rng.randf_range(0.7, 1.1)), Coords.to3(p, v.field.lift(p))), Color(0.8, 0.95, 0.75), 0.0, i % 2 == 1, -1.0])
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	v.put("flag/0", r.base + Vector2(0, -84), 0.0, 1.15, FLAG, Color(0, 0, 0, 0.4))
	v.put("lamp/1", r.base + Vector2(-64, -40), 0.0, 0.8)
	if not calm:
		v.flame(r.base + Vector2(-64, -40), 0.45, 0.4)
	var want: float = 1.0 if r.ditch > 0.0 else r.dig / r.DIG_TIME * 0.97
	_dug = move_toward(_dug, want, delta * (1.5 if want > _dug else 0.9))
	if _dug <= 0.01:
		return
	var left: float = clampf(r.ditch / 4.0, 0.35, 1.0) if r.ditch > 0.0 else (1.0 if r.dig > 0.0 else 0.3)   # it falls in at the end
	var n := 30
	var step_: float = TAU / n
	var wide: float = r.BASE_R * 0.1 * 2.0 * sin(step_ * 0.5) / 4.0
	for i in n:
		if float(i) / n >= _dug:
			break
		if i % 15 == 7:       # two ways out, or nobody would believe that he may walk there
			continue
		var a := -PI * 0.5 + step_ * (i + 0.5)
		var p: Vector2 = r.base + Vector2.from_angle(a) * r.BASE_R
		v._batch(DITCH).add(Transform3D(Basis(Vector3.UP, -a - PI * 0.5).scaled_local(Vector3(wide * 1.04, 0.95 * left, 0.72)), Coords.to3(p, v.foot(p))), Color.WHITE, Color(0, 0, 0, 0))
	if r.dig > 0.0 and r.ditch <= 0.0:      # two of his people dig with him
		var a: float = -PI * 0.5 + TAU * _dug
		for s: float in [-0.10, 0.02]:
			var k: float = fposmod(r._t * 1.4 + s * 4.0, 1.0)
			v.put("soldier_dai/13", r.base + Vector2.from_angle(a + s) * (r.BASE_R - 24.0), Coords.yaw(a), 2.55, Color.WHITE, Color(0.2, 4.0 + (0.0 if calm else 0.98 * k), 0, 0.3))
		if not calm and v._frame % 9 == 0:
			v.fx.dust(r.base + Vector2.from_angle(a) * r.BASE_R, Vector2.from_angle(a))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for w: Vector2 in r.woods:
		DrawKit.circle_line(c, w, r.WOOD_R, Color(UI.INK, 0.3), 7.0, 48)
		DrawKit.circle_line(c, w, r.WOOD_R, Color("b9d67a"), 3.0, 48)
	if r.ditch <= 0.0:
		Kit.ring(c, r.base, r.DIG_R, r.dig / r.DIG_TIME)
	else:
		DrawKit.arc(c, r.base, r.DIG_R, -PI * 0.5, -PI * 0.5 + TAU * r.ditch / r.DITCH_TIME, 48, Color(UI.INK, 0.5), 9.0)
		DrawKit.arc(c, r.base, r.DIG_R, -PI * 0.5, -PI * 0.5 + TAU * r.ditch / r.DITCH_TIME, 48, UI.JADE, 6.0)


func key(run) -> int:
	return Kit.beat() if run.rule.ditch <= 0.0 else int(run.rule.ditch * 4.0) + 1


func words(run) -> Array:
	var r = run.rule
	var on: bool = r.ditch > 0.0
	return [Kit.word(r.base + Vector2(0, -84), r._s("yt_base"), r.hud_text() if on or r.dig > 0.0 else "", r.ditch / r.DITCH_TIME if on else (r.dig / r.DIG_TIME if r.dig > 0.0 else -1.0), 9.6)]


func edges(run) -> Array:
	return [{"p": run.rule.base, "color": UI.GOLD}] if run.rule.ditch <= 0.0 else []
