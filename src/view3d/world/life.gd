extends RefCounted
## Small life that nobody has to look at: egrets that cross high over the field with their shadows, butterflies over the
## flowers (fireflies at night), smoke over the roofs, leaves at the two lower corners that frame the picture and draw back
## when somebody is under them. Only looks: reads the battle, writes nothing, own numbers. Nothing of it with lighter effects
## or reduced motion except the leaves. `cast()` names its models, `step()` every frame.

const Coords := preload("res://src/view3d/coords.gd")
const EVERY := 26.0      # seconds between two flights
const FLIGHT := 11.0     # seconds one takes
const DEEP := 12.0       # metres from the camera to the leaves at the corners
const WINGS := [Color("ffe08a"), Color("ffffff"), Color("ffb45e"), Color("bfe3ff")]

var _t := 17.0
var _from := Vector3.ZERO
var _roofs: Array[Vector3] = []
var _gone := [0.0, 0.0]   # how far the leaves of the left and the right corner have drawn back
var _in := [false, false]
var _frame := 0


static func cast() -> Array[String]:
	return ["egret/0", "meadow/6", "meadow/7"]


func setup(rows: Array) -> void:
	for q: Array in rows:
		var hidden: bool = str(q[0]) == "hut" and int(q[1]) == 5   # forest shelters: who hides there makes no smoke (ep06)
		if str(q[0]) in ["hut", "house"] and not hidden and float(q[4]) < 0.3 and _roofs.size() < 12:
			_roofs.append(q[2] * Vector3(0.9, 5.6, 0.0))


func step(v, run, delta: float, calm: bool, low: bool) -> void:
	_frame += 1
	_leaves(v, run, delta, low)
	if low or calm:
		return
	_t += delta
	var t := fposmod(_t, EVERY)
	var night: bool = v.land_._day.g < 0.8
	if t < FLIGHT and not night:
		if t - delta <= 0.0 or _from == Vector3.ZERO:
			_from = v.focus + Vector3(-66.0, 0.0, -2.0)
		for i in 5:
			var side := (i + 1) / 2 * (1 if i % 2 == 0 else -1)
			var p := _from + Vector3(t * 12.0 - absf(side) * 3.0, 15.0 + 0.7 * sin(_t * 0.9 + i), side * 2.6 - t * 3.6)
			v.put("egret/0", Coords.to2(p), -PI * 0.5 + 0.28, 1.15, Color.WHITE, Color(0, 0, 0, i * 0.21), p.y)
			v.fx.flats.lay(p.x + 15.0, v.level + 0.1, p.z - 3.5, 1.5, 0.5, 0.0, Color(0.09, 0.13, 0.24, 0.26), 0.0, 0.0)
	if run.land:
		for i in 5:   # each in its own square of the field, wherever we look
			var cell := Vector2(floorf(v.focus.x / 46.0 + i * 0.37) - i * 0.37 + 0.5, floorf(v.focus.z / 34.0 + i * 0.61) - i * 0.61 + 0.5) * Vector2(46.0, 34.0)
			var a := _t * 0.5 + i * 2.1
			var p := cell + Vector2(sin(a) * 9.0 + sin(a * 2.7) * 2.0 + 13.0 * sin(i * 3.1), cos(a * 0.8) * 7.0 + 8.0 * cos(i * 1.9))
			var up := 1.9 + 0.6 * sin(a * 4.0 + i)
			if night:
				if sin(a * 3.0 + i) > -0.2:
					v.glint(p / Coords.M, up)
			else:
				v.put("meadow/7", p / Coords.M, -a * 0.8, 1.0, WINGS[i % 4], Color(0, 0, 0, i * 0.13), up)
	var n := 0
	for at in _roofs:   # a thin plume, always the same seven puffs on their way up
		if absf(at.x - v.focus.x) > 52.0 or absf(at.z - v.focus.z) > 42.0 or n > 2:
			continue
		n += 1
		for i in 7:
			var k := fposmod(_t * 0.16 + i / 7.0, 1.0)
			var s := 0.45 + 1.7 * k
			var p := at + Vector3(k * k * 5.5 + 0.35 * sin(k * 7.0 + at.x), k * 7.5, 0.0)
			v.fx.flats.add(Transform3D(v.eye.basis.x * s, v.eye.basis.z, -v.eye.basis.y * s, p), Color(0.86, 0.85, 0.82, 0.40 * smoothstep(0.0, 0.15, k) * (1.0 - k)))


func _leaves(v, run, delta: float, low: bool) -> void:
	if low or run.hud_touchy or not run.land or run.fog or not run.hud.visible:   # in a fog they would be white
		return
	if _frame % 12 == 0:
		_in = [false, false]
		for side: Array in [run.enemies, run.army.allies if run.army != null else [], [run.player]]:
			for u in side:
				if is_instance_valid(u):
					var p: Vector2 = v.to_screen(u.position, 2.0)
					if p.y > v.canvas.y - 230.0:
						if p.x < 300.0:
							_in[0] = true
						elif p.x > v.canvas.x - 300.0:
							_in[1] = true
	var half := DEEP * tan(Coords.FOV * 0.5)
	for i in 2:
		_gone[i] = move_toward(_gone[i], 1.0 if _in[i] else 0.0, delta * 2.5)
		if _gone[i] >= 1.0:
			continue
		var s := -1.0 if i == 0 else 1.0
		var x: Transform3D = v.eye * Transform3D(Basis(Vector3.UP, 0.0 if i == 0 else PI).scaled(Vector3.ONE * 1.15), Vector3(s * (half * v.canvas.x / v.canvas.y + 0.25), -half - 0.25 - 1.6 * _gone[i], -DEEP))
		v._batch("meadow/6").add(x, Color(1.45, 1.45, 1.25), Color(0, 0, 0, 0.3 + 0.4 * i))
