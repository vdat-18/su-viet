extends RefCounted
## ep20 Rạch Gầm – Xoài Mút in 3D; the worked example of docs/ui/18-ban-3d.md, "Viết một cảnh". Draws what src/game/rules/rach_gam.gd
## knows and changes nothing of it: two creek mouths with our boats waiting in them, a lookout that gives the signal, the
## ends of the stretch, the wings that row out, fire on the boats they hit.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const WING := "light_boat/9"
const CREW := "soldier_dai/0"
const GUNS: Array[Vector2] = [Vector2(0.38, 0.0), Vector2(0.62, 0.0), Vector2(0.5, 1.0), Vector2(0.72, 1.0)]   # batteries: x of the map, 0 north bank, 1 south
const SHOALS := [[0.40, 0.60, 130.0, 34.0], [0.54, 0.40, 150.0, 34.0], [0.70, 0.64, 165.0, 38.0], [0.80, 0.36, 120.0, 28.0], [0.94, 0.56, 130.0, 36.0], [0.12, 0.62, 110.0, 30.0]]   # x, y of the map, half sizes
const WEED: Array[Vector2] = [Vector2(0.07, 0.43), Vector2(0.18, 0.66), Vector2(0.33, 0.44), Vector2(0.47, 0.53), Vector2(0.49, 0.29), Vector2(0.60, 0.55), Vector2(0.63, 0.31), Vector2(0.74, 0.47), Vector2(0.77, 0.73), Vector2(0.87, 0.44), Vector2(0.90, 0.70), Vector2(0.97, 0.33)]
const DARK := Color(0.56, 0.60, 0.86)          # an hour before the sun, the first red, and the sun on the river
const DAWN := Color(0.98, 0.79, 0.80)
const SUN := Color(1.20, 1.07, 0.92)
const LAMPS: Array[Vector2] = [Vector2(0.075, 0.18), Vector2(0.165, 0.185), Vector2(0.435, 0.185), Vector2(0.755, 0.185), Vector2(0.94, 0.185), Vector2(0.125, 0.87)]   # the houses at the water, before day
const ROWING := 2.0   # toon.gdshader: action 2 + progress


var _shot := -1


func cast(_run) -> Array:
	return [WING, CREW, "flag/0"]


## The two mouths, tongues of mud and reeds out into the river, and the lookout's post on the bank above its ring.
func still(run) -> Array:
	var r = run.rule
	var out := []
	for g: Vector2 in [r._gate_a(), r._gate_b()]:
		var north: bool = g == r._gate_a()
		out.append(["jetty", 1, Transform3D(Basis(Vector3.UP, PI if north else 0.0), Coords.to3(g + Vector2(0, 26 if north else -26), -0.1)), Color.WHITE, 0.0, false, -1.0])
	out.append(["tower", 0, Transform3D(Basis(Vector3.UP, 0.15), Coords.to3(Vector2(r._ring().x - 20.0, run._bank_top() - 34.0), 2.2)), Color.WHITE, 0.0, false, 0.0])
	return out


## Battle positions are the rule's own: never a second copy of the numbers here.
func step(v, run, _delta: float, calm: bool) -> void:
	var r = run.rule
	# the night thins with every wave; the last one fights in the sun
	var hour := clampf((run.cycle + (0.5 if r.sprung else 0.0)) / maxf(run.cycles - 0.5, 1.0), 0.0, 1.0)
	v.land_.want_day = DARK.lerp(DAWN, hour * 2.0) if hour < 0.5 else DAWN.lerp(SUN, hour * 2.0 - 1.0)
	if hour < 0.45:
		for i in LAMPS.size():   # a lamp in every house by the water, out when the day comes
			v.lamp(LAMPS[i] * Vector2(run.WW, run.WH), 11.0, (0.68 - hour * 1.2) * (1.0 if calm else 0.96 + 0.04 * sin(r._t * 7.0 + i * 2.0)))
	_cannon(v, run, r, calm)
	var ready: bool = r.in_count >= r.MIN_IN and r.meter >= r.READY
	Kit.flag(v, r._ring() - Vector2(0, r.RING_R * 0.8), 1.0 if r.sprung else (0.5 if ready else 0.0))
	var beat := 0.0 if calm else fposmod(r._t * 0.9, 1.0)
	if not r.sprung:       # they wait in the two mouths, bows to the river
		for g: Vector2 in [r._gate_a(), r._gate_b()]:
			var out := PI if g == r._gate_a() else 0.0
			for j in 2:
				_boat(v, g + Vector2((j * 2 - 1) * 15.0, 30.0 if out == PI else -30.0), out, 0.0, beat)
	elif r.spring_t < r.TRAVEL + 3.0:
		var k: float = clampf(r.spring_t / r.TRAVEL, 0.0, 1.0)
		for w: Dictionary in r.wings:
			var way: Vector2 = ((w["to"] as Vector2) - (w["from"] as Vector2)).normalized()
			var p: Vector2 = (w["from"] as Vector2).lerp(w["to"], k)
			for j: int in [-1, 0, 1]:
				_boat(v, p + way.orthogonal() * j * 46.0 - way * absf(j) * 30.0, Coords.yaw(way.angle()), ROWING + (0.5 if k < 1.0 else 0.0), beat)
	for b: Dictionary in r.burning.values():
		if is_instance_valid(b["u"]):
			v.flame((b["u"] as Unit).position, 1.4, 1.6)


## The batteries of both banks fire while the wings row out: smoke at the muzzles, water thrown up in the stretch.
func _cannon(v, run, r, calm: bool) -> void:
	if not r.sprung or r.spring_t > r.TRAVEL + 1.4:
		_shot = -1
		return
	var n := int(r.spring_t / 0.28)
	if n == _shot:
		return
	_shot = n
	var g: Vector2 = GUNS[n % GUNS.size()]
	var north := g.y < 0.5
	var at := Vector2(g.x * run.WW, (run._bank_top() - 14.0) if north else (run._bank_bot() + 14.0))
	for i in 3:
		v.smoke(at + Vector2(10.0 * (i - 1), 12.0 if north else -12.0), 1.5, 3.2)
	if not calm:
		var x: float = lerpf(r._x0(), r._x1(), fposmod(n * 0.618 + 0.2, 1.0))
		v.fx.splash(Coords.to3(Vector2(x, lerpf(run._bank_top() + 110.0, run._bank_bot() - 110.0, fposmod(n * 0.381 + 0.3, 1.0))), v.level), 1.7)


func _boat(v, p: Vector2, turn: float, act: float, beat: float) -> void:
	v.put(WING, p, turn, 0.9, Color.WHITE, Color(beat, act, 0.0, 0.3))
	v.put(CREW, p, turn, 1.5, Color.WHITE, Color(beat, act, 0.0, 0.6), 0.7)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for p: Array in SHOALS:     # the broad river is not one colour: silt under it, duckweed in rafts on it
		Kit.shoal(c, Vector2(p[0] * run.WW, p[1] * run.WH), p[2], p[3], Color(0.93, 0.84, 0.58, 0.13), p[0] * 37.0)
	for i in WEED.size():
		if absf(WEED[i].x * run.WW - run.cam.position.x) < 850.0:
			_weed(c, Vector2(WEED[i].x * run.WW, WEED[i].y * run.WH), i)
	var top: float = run._bank_top()
	for x: float in [r._x0(), r._x1()]:
		DrawKit.dashed(c, Vector2(x, top), Vector2(x, run._bank_bot()), Color(Kit.BRIGHT, 0.42), 4.5, 15.0)
	var ready: bool = not r.sprung and r.in_count >= r.MIN_IN and r.meter >= r.READY
	Kit.ring(c, r._ring(), r.RING_R, -1.0 if r.sprung else r.ring_prog, UI.JADE if ready else (Color(UI.GOLD, 0.4) if r.sprung else UI.GOLD), ready)
	for s: Dictionary in r.splashes:
		var a := float(s["age"]) / 0.6
		DrawKit.circle_line(c, s["p"], 30.0 + 60.0 * a, Color(UI.RED if s["ram"] else Color("f08a24"), 1.0 - a), 5.0, 28)


func _weed(c: Node2D, p: Vector2, n: int) -> void:
	for i in 11:
		var a := i * 2.4 + n
		var q := p + Vector2(cos(a) * 8.5 * sqrt(i), sin(a) * 4.2 * sqrt(i))
		var s := 4.2 + 1.8 * sin(i * 2.7 + n)
		DrawKit.oval(c, q + Vector2(0, 1.2), s + 1.4, s * 0.8 + 1.2, Color(0.10, 0.20, 0.13, 0.55))
		DrawKit.oval(c, q, s, s * 0.8, Color("8fae4c") if i % 3 else Color("b2c465"))


func key(run) -> int:
	return Kit.beat() if run.rule.ring_prog > 0.0 or run.rule.in_count > 0 or not run.rule.splashes.is_empty() else 0


func words(run) -> Array:
	var r = run.rule
	var out: Array = [Kit.word(r._ring(), r._s("rg_lookout"), "✓" if r.sprung else "", -1.0 if r.sprung else clampf(r.meter / r.READY, 0.0, 1.0), 1.0)]
	if not r.sprung:
		out.append(Kit.word(r._gate_a() + Vector2(0, 30), r._s("rg_gate_a"), "", -1.0, 3.0, UI.PAPER))
		out.append(Kit.word(r._gate_b() - Vector2(0, 30), r._s("rg_gate_b"), "", -1.0, 5.0, UI.PAPER))
	return out


## Only while it is worth going there.
func edges(run) -> Array:
	var r = run.rule
	return [{"p": r._ring(), "color": UI.GREEN}] if not r.sprung and r.in_count >= r.MIN_IN and r.meter >= r.READY else []


## The lookout and the creek behind it: the river before the hero is empty until they come.
func look(run) -> Vector2:
	return run.rule._ring() if not run.rule.sprung else Vector2.INF
