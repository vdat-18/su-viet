extends RefCounted
## ep17b, the Hồ dynasty, 1407, in 3D: reads src/game/rules/tay_do.gd. A square of low dressed stone one steps over (the idea of
## Tây Đô), a bronze gun at each corner: bright when ready, its touch-hole glows while it is loaded, grey and smoking while it
## cools. The support of the people are people: they stand round the flag, and go home one by one when it falls.
## Sure: stone of Tây Đô, guns of Hồ Nguyên Trừng, "the people will not follow". The game's: this square, four guns, the meter.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const PEOPLE := 12
const COLD := Color(0.55, 0.57, 0.62)

var _here: Array[float] = []     # 1 = stands there, 0 = went home
var _smoke := 0.0
var _flash := [0.0, 0.0, 0.0, 0.0]


func cast(_run) -> Array:
	return ["gun/1", "villager/0", "villager/1", "villager/2", "villager/4", "projectile/3"]


func still(run) -> Array:
	var r = run.rule
	var out := []
	var side: float = r.HALF * 2.0
	var n := 8
	for e in 4:
		for i in n:
			if i == n / 2 - 1 or i == n / 2:       # a way through in the middle of each side
				continue
			var o: float = -r.HALF + side * (i + 0.5) / n
			var q := Vector2(o, -r.HALF if e == 0 else r.HALF) if e < 2 else Vector2(-r.HALF if e == 2 else r.HALF, o)
			if absf(o) > r.HALF - 30.0:            # room for the guns
				continue
			out.append(["wall", 5, Transform3D(Basis(Vector3.UP, 0.0 if e < 2 else PI * 0.5), Coords.to3(r.center + q)), Color.WHITE, 0.0, false, 0.0])
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	_smoke -= delta
	var puff := _smoke <= 0.0
	if puff:
		_smoke = 0.5
	for i in r.guns.size():
		var g: Dictionary = r.guns[i]
		var p: Vector2 = g["p"]
		var out: Vector2 = (p - r.center).normalized()
		var cool: float = float(g["cool"]) / r.COOL_T
		var back := 0.0
		if float(g["flash"]) > 0.0:
			back = 9.0 * float(g["flash"]) / 0.25
		var tone := Color.WHITE.lerp(COLD, minf(cool * 3.0, 1.0))
		v.put("gun/1", p - out * back, Coords.yaw(out.angle()), 0.9, tone, Color(0, 0, 0.35 * float(g["load"]), 0.1 * i))
		var mouth := p + out * 34.0
		if float(g["flash"]) > 0.0:
			v.flame(mouth, 2.0, 1.8)
			if _flash[i] <= 0.0:
				for k in 5:
					v.smoke(mouth + out * 9.0 * k, 1.5, 2.2)
		elif float(g["load"]) > 0.0 and cool <= 0.0:
			v.flame(p - out * 14.0, 0.35 + 0.35 * float(g["load"]), 2.4)
		elif cool > 0.15 and puff and not calm:
			v.smoke(mouth, 0.6, 2.4)
		_flash[i] = float(g["flash"])
	for s: Dictionary in r.shots:
		var a: Vector2 = s["a"]
		var b: Vector2 = s["b"]
		v.put("projectile/3", a.lerp(b, clampf(float(s["t"]) / 0.25, 0.0, 1.0)), 0.0, 0.8, Color(1.0, 0.8, 0.5), Color(0, 0, 0, 0), 2.0)
	_folk(v, r, delta, calm)


func _folk(v, r, delta: float, calm: bool) -> void:
	if _here.is_empty():
		for i in PEOPLE:
			_here.append(1.0 if r.support / 100.0 * PEOPLE > i else 0.0)
	for i in PEOPLE:
		var stay: bool = r.support / 100.0 * PEOPLE > i
		_here[i] = move_toward(_here[i], 1.0 if stay else 0.0, delta / 3.0)
		if _here[i] <= 0.0:
			continue
		var a := PI + PI * (i + 0.5) / PEOPLE           # a half circle behind the flag
		var home: Vector2 = r.center + Vector2(cos(a) * 118.0, sin(a) * 78.0 - 18.0)
		var away: Vector2 = (home - r.center).normalized()
		var at := home + away * (1.0 - _here[i]) * 130.0
		var walks := _here[i] < 1.0
		var turn := Coords.yaw(((r.center as Vector2) - home).angle() if stay else away.angle())
		var act := 0.0
		if walks:
			act = 1.0 if stay else 9.0 + minf(1.0 - _here[i], 0.98)
		v.put("villager/%d" % [0, 1, 4, 2][i % 4], at, turn if walks else PI + 0.35 * sin(i * 2.1), 2.3, Color.WHITE,
			Color(0.0 if calm else fposmod(r._t * (1.0 if walks else 0.28) + i * 0.37, 1.0), act, 0.0, i * 0.083))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for g: Dictionary in r.guns:
		var cool := float(g["cool"])
		if cool > 0.0:
			DrawKit.circle_line(c, g["p"], r.GUN_R, Color(UI.INK, 0.35), 3.0, 32)
			DrawKit.arc(c, g["p"], r.GUN_R - 6.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - cool / r.COOL_T), 32, Color(0.75, 0.75, 0.75, 0.8), 6.0)
		else:
			Kit.ring(c, g["p"], r.GUN_R, g["load"], UI.GOLD)


func key(_run) -> int:
	return Kit.beat(10)


func words(run) -> Array:
	var r = run.rule
	var out := []
	for g: Dictionary in r.guns:
		if float(g["flash"]) <= 0.0 and float(g["load"]) > 0.0:
			out.append(Kit.word(g["p"], "", "", g["load"], 5.5))
	return out


## A gun that is ready, when none of them is in the picture would be too much: only the flag and the nearest one matter.
func edges(run) -> Array:
	var p: Vector2 = run.rule.bot_goal()
	return [{"p": p, "color": UI.GOLD}] if p != Vector2.INF and not run.enemies.is_empty() else []
