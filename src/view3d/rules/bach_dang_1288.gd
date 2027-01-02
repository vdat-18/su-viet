extends RefCounted
## ep17 Bạch Đằng 1288 has no rule module of its own (the tide and the stakes are run.gd's); the scene file names this connector. It adds
## what tells it from 938: the men of the Trần on the north bank with their drum, who rise when the water falls, and two of our
## boats that close on the commander when he is taken alive.

const Coords := preload("res://src/view3d/coords.gd")
const POST := 400.0       # battle pixels along the bank: the drum
const COVERED := 1.0      # metres of water over the mean tide: the points are under
const DRIFT := 9.0        # seconds a sheaf of the cut grass stays on the water
const MEN: Array[float] = [-150.0, -122.0, -94.0, -46.0, 52.0, 84.0, 116.0, 148.0]

const SKY := Color("e3edd6")   # the opening looks up the river: the air of a warm spring morning, not the open sea of 938

var _loose := {}          # id of a stake -> seconds since the flood lifted the grass off it


func cast(_run) -> Array:
	return ["reeds/2", "soldier_dai/2", "soldier_dai/3", "drum_flag/0", "flag/0", "soldier_viet/3", "light_boat/7"]


func step(v, run, delta: float, calm: bool) -> void:
	if v.cam.environment.background_color != SKY:
		v.cam.environment.background_color = SKY
	_grass(v, run, 0.0 if calm else delta)
	var t := Time.get_ticks_msec() * 0.001
	var hot: bool = run.phase == "ebb"
	_on_bank(v, "drum_flag/0", POST, 46.0, 0.0, 1.7, Color(0, 0, 0, 0))
	_on_bank(v, "soldier_viet/3", POST + 3.0, 30.0, 0.0, 1.6, Color(0.1, 4.0 + 0.98 * fposmod(t * 1.7, 1.0) if hot and not calm else 0.0, 0, 0.1))
	for q: Array in [[-64.0, 52.0, "b8321f"], [66.0, 54.0, "b8321f"], [-170.0, 50.0, "3b302c"], [172.0, 52.0, "3b302c"]]:
		_on_bank(v, "flag/0", POST + float(q[0]), q[1], 0.0, 0.8, Color(0, 0, 0, fposmod(float(q[0]) * 0.13, 1.0)), Color(str(q[2])))
	for i in MEN.size():
		if v.low and i % 2 == 1:
			continue
		var act := 0.0
		if hot and not calm:      # javelins and crossbows up
			act = 3.0 + 0.5 + 0.48 * sin(t * 3.0 + i * 1.3)
		_on_bank(v, "soldier_dai/%d" % (2 + i % 2), POST + MEN[i], 40.0 + 7.0 * sin(i * 2.1), PI + 0.35 * sin(i * 1.9), 1.7, Color(0.0 if calm else fposmod(t * 0.25 + i * 0.21, 1.0), act, 0, i * 0.12))
	for d: Dictionary in v.fallen:
		if d["how"] == "caught":     # taken alive: a boat on each side of his ship
			var k := smoothstep(0.0, 0.45, float(d["t"]) / float(d["life"]))
			var at := Coords.to2((d["x"] as Transform3D).origin)
			for s: float in [-1.0, 1.0]:
				var p: Vector2 = at + Vector2(-60.0 * s * (1.0 - k), s * lerpf(210.0, 62.0, k))
				v.put("light_boat/7", p, Coords.yaw(0.0) if s > 0.0 else Coords.yaw(PI), 1.0, Color.WHITE, Color(fposmod(t * 0.9 + s * 0.2, 1.0), 2.0 if k < 1.0 else 3.9, 0, 0.3 + 0.3 * s))


## The grass laid over the points floats off when the flood covers them, upstream with the tide (the sea is in the west).
func _grass(v, run, delta: float) -> void:
	for s in run.stakes:
		if not is_instance_valid(s):
			continue
		var id: int = s.get_instance_id()
		if not _loose.has(id):
			if v.level > COVERED and run.phase != "ebb":
				_loose[id] = 0.0
			continue
		_loose[id] += delta
		var t: float = _loose[id]
		if t > DRIFT:
			continue
		var p: Vector2 = s.position
		for i in 2:
			var at := p + Vector2(9.0 * t + 12.0 * i, 9.0 * sin(t * 0.6 + p.x + i * 2.0) + 10.0 * i)
			v.put("reeds/2", at, p.x + t * 0.25 + i, 0.85 * minf(1.0, (DRIFT - t) * 0.5), Color("d8cf7c"), Color(0, 0, 0, 0), -0.12)


## On the north bank, `back` pixels from the water line of the mean tide.
func _on_bank(v, key: String, x: float, back: float, turn: float, size: float, custom: Color, tint := Color.WHITE) -> void:
	var p := Vector2(x, v.land_.north(x) - back)
	v.put(key, p, turn, size, tint, custom, v.land_.height(p) - v.level)
