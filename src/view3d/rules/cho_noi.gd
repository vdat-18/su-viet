extends RefCounted
## ep27, the river market (no rule of its own, the scene file names this one). The water rises a hand's breadth with each wave
## and falls again when the typhoon is over, the sky darkens and clears; boats with goods lie at the steps of the market and
## people on its deck carry the sacks under the roof. Everybody is invented; the storm stands for hard times, not for a foe.

const Coords := preload("res://src/view3d/coords.gd")
const PERSON := 2.3
const SKY := [Color("c3d4da"), Color("b2c5d0"), Color("a0b4c6"), Color("7f93b4")]   # the lamps of the market count for more with every wave
const CLEAR := Color("fff6df")

var _t := 0.0
var _y := 0.0
var _seen_boss := false


func cast(_run) -> Array:
	return ["sampan/2", "sampan/1", "goods/0", "goods/1", "lamp/0", "people_new/7", "people_new/1", "people_new/0"]


func step(v, run, delta: float, calm: bool) -> void:
	_t += delta
	if is_instance_valid(run.boss):
		_seen_boss = true
	var over: bool = _seen_boss and not is_instance_valid(run.boss)
	v.land_.want_day = CLEAR if over else SKY[3 if run.boss_cycle else clampi(run.cycle, 0, 2)]
	if over and v.field.air.rain > 0.0:
		v.field.air.weather({"rain": maxf(0.0, v.field.air.rain - delta * 0.35), "wind": maxf(0.1, v.field.air.wind - delta * 0.3)})
	_y = move_toward(_y, 0.0 if over else (0.55 if run.boss_cycle else 0.16 * clampi(run.cycle, 0, 2)), delta * 0.06)
	v.water_level = _y
	var t = run.target
	if t == null or not is_instance_valid(t):
		return
	var m: Vector2 = t.position
	for q: Array in [["sampan/2", Vector2(-20, 104), 1.45, 0], ["sampan/1", Vector2(-92, 30), 0.1, 1], ["sampan/1", Vector2(62, 96), 1.8, 0]]:   # moored at the steps
		var rock := 0.0 if calm else 0.07 * sin(_t * 1.4 + q[2] * 3.0)
		v.put(q[0], m + q[1], q[2] + rock, 1.25, Color.WHITE, Color(0, 0, 0, 0.3), rock)
		if q[0] == "sampan/1":
			v.put("goods/%d" % q[3], m + q[1], q[2] + 0.4, 0.75, Color.WHITE, Color(0, 0, 0, 0), 0.45 + rock)
	# two lanterns at the corners of the deck, the warm heart of a cold picture; two houses on the bank answer
	for s: float in [-1.0, 1.0]:
		var at := m + Vector2(68.0 * s, 50.0)
		v.put("lamp/0", at, PI, 1.0, Color.WHITE, Color(0, 0, 0, 0.3 + 0.2 * s), 1.6 - _y)
		v.lamp(at, 15.0, 0.75 + (0.0 if calm else 0.04 * sin(_t * 9.0 + s)))
	for x: float in [0.24, 0.58]:
		v.lamp(Vector2(run.WW * x, 4.0), 13.0, 0.6)
	# on the deck, 1.6 m over the water the model was built for
	for k in 3:
		var w := fposmod(_t * 0.085 + k * 0.34, 1.0)
		var out_ := w < 0.5
		var a := Vector2(-44 + 40 * k, 44)
		var b := Vector2(-30 + 28 * k, 2)
		var p := m + (a.lerp(b, w * 2.0) if out_ else b.lerp(a, w * 2.0 - 1.0))
		v.put("people_new/%d" % [7, 1, 0][k], p, Coords.yaw((b - a).angle() if out_ else (a - b).angle()), PERSON, Color.WHITE, Color(0.3 if calm else fposmod(_t * 0.9 + k * 0.3, 1.0), 0.0 if calm else 1.0, 0.0, 0.3 * k), 1.6 - _y)
