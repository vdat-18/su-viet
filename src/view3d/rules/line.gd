extends RefCounted
## ep15 Như Nguyệt, 1077, in 3D: the rampart along the south bank (run.LINE_Y) that the Song rafts must not pass. It stands in the
## shallows, low, with a gap of ten metres in the middle and at both ends, because our boats cross it freely. Ten sections for
## the ten points of run.line_hp: one breaks where a raft got through, and is mended with the points that come back.
## The stretch that is in danger glows red. Remembers only pictures: run.gd keeps the count.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const SECTIONS := 10
const PIECE := 54.0        # battle pixels: two pieces make a section
const NEAR := 130.0        # a raft so close to the line is a danger
const SHOALS := [[170.0, 330.0, 120.0, 30.0], [480.0, 410.0, 150.0, 32.0], [790.0, 300.0, 130.0, 28.0], [1090.0, 400.0, 140.0, 32.0]]   # silt under the water: middle and half sizes, battle pixels
const MEN := "soldier_dai/1"
const FIRES: Array[float] = [205.0, 515.0, 1010.0]      # before the tents of the Song: x, battle pixels
const TORCHES: Array[float] = [64.0, 576.0, 704.0, 1216.0]       # on the rampart, where the boats go through

var _down: Array[int] = []     # broken sections, the oldest first
var _hp := 10
var _last := {}                # id -> x of the rafts close to the line
var _smoke := 0.0
var _t := 0.0


func cast(_run) -> Array:
	return ["river_set/4", "river_set/5", MEN, "soldier_dai/0"]


func _x(i: int) -> float:       # middle of a section
	return (46.0 + PIECE + i * PIECE * 2.0) if i < 5 else (640.0 + 50.0 + PIECE + (i - 5) * PIECE * 2.0)


func still(run) -> Array:
	var out := []
	# what is left of the floating bridge the defenders burnt, on the far side
	out.append(["river_set", 6, Transform3D(Basis(Vector3.UP, 0.12), Coords.to3(Vector2(930, 128), 0.0)), Color.WHITE, 0.0, false, 0.0])
	for i in 7:   # a camp behind the rampart, dry stubble and reeds
		var x := 70.0 + i * 190.0
		out.append(["reeds", 0, Transform3D(Basis(Vector3.UP, i * 1.9).scaled(Vector3.ONE * 1.1), Coords.to3(Vector2(x, 612 + 9 * (i % 3)), -0.1)), Color(1.0, 0.95, 0.8), 0.0, i % 2 == 1, -1.0])
	return out


func step(v, run, delta: float, calm: bool) -> void:
	_t += 0.0 if calm else delta
	_watch(run)
	var beat := fposmod(_t * 0.4, 1.0)
	for i in SECTIONS:
		var broken := _down.has(i)
		for j in 2:
			var p := Vector2(_x(i) + (j - 0.5) * PIECE, run.LINE_Y + 6.0 * sin(i * 1.7 + j))
			v.put("river_set/5" if broken else "river_set/4", p, 0.05 * sin(i * 2.3 + j), 0.97, Color(0.82, 0.8, 0.78) if broken else Color.WHITE)
		if not broken:          # they stand behind it and watch the river; they aim when a raft is near
			var near := false
			for x: float in _last.values():
				near = near or absf(x - _x(i)) < 110.0
			var act := 3.0 + 0.5 + 0.48 * sin(_t * 1.3 + i) if near and not calm else (3.9 if near else 0.0)
			v.put(MEN if i % 2 == 0 else "soldier_dai/0", Vector2(_x(i) + 14.0 * sin(i * 2.9), run.LINE_Y + 30.0), 0.15 * sin(i), 1.7, Color.WHITE, Color(beat, act if i % 2 == 0 else 0.0, 0, i * 0.13), 0.1)
	_evening(v)
	_homeward(v, delta)
	_smoke -= delta
	if _smoke <= 0.0:
		_smoke = 0.55
		v.smoke(Vector2(934, 152), 1.1, 1.2)


## The last light of a winter day: both sides have lit their fires. Nothing burns but wood.
func _evening(v) -> void:
	for x in FIRES:
		var p := Vector2(x, v.land_.north(x) - 42.0)
		v.flame(p, 1.0, v.land_.height(p) - v.level)
		v.lamp(p, 13.0, 0.9)
	for x in TORCHES:
		var p := Vector2(x, v.run.LINE_Y + 2.0)
		v.flame(p, 0.6, 2.0)
		if absf(x - v.run.WW * 0.5) < 100.0:      # six lamps are all a picture may have
			v.lamp(p, 9.0, 0.7)


## Quach Quy gives up and goes back to his own bank, north, not along the river as view3d.gd lets others flee.
func _homeward(v, delta: float) -> void:
	for d: Dictionary in v.fallen:
		if str(d["how"]) == "flee":
			d["how"] = "north"       # any name view3d.gd does not know: he stays as he is and fades at the end
			d["life"] = 5.0
		if str(d["how"]) == "north":
			var k := float(d["t"]) / float(d["life"])
			var x: Transform3D = d["x"]
			var b := Basis(Vector3.UP, lerp_angle(x.basis.get_euler().y, 0.0, minf(delta * 1.6, 1.0))).scaled(x.basis.get_scale())
			d["x"] = Transform3D(b, x.origin + Vector3(0, 0, -4.6 * delta * smoothstep(0.06, 0.3, k)))


## Where a section goes: a raft that was at the line in the last frame is gone and points are missing.
func _watch(run) -> void:
	var now := {}
	for e: Unit in run.enemies:
		if is_instance_valid(e) and not e.is_boss and e.position.y > run.LINE_Y - NEAR:
			now[e.get_instance_id()] = e.position.x
	if run.line_hp < _hp:
		var at := 640.0
		for id: int in _last:
			if not now.has(id):
				at = _last[id]
		for n in _hp - maxi(0, run.line_hp):
			var best := -1
			for i in SECTIONS:
				if not _down.has(i) and (best < 0 or absf(_x(i) - at) < absf(_x(best) - at)):
					best = i
			if best >= 0:
				_down.append(best)
	elif run.line_hp > _hp:
		for n in run.line_hp - _hp:
			if not _down.is_empty():
				_down.pop_front()
	_hp = run.line_hp
	_last = now


func marks(c: Node2D, run) -> void:
	for p: Array in SHOALS:
		Kit.shoal(c, Vector2(p[0], p[1]), p[2], p[3], Color(0.86, 0.80, 0.62, 0.13), p[0] * 0.03)
	# the shallows the rampart stands in, to the south bank
	var pts := PackedVector2Array()
	for i in 41:
		var x := -240.0 + i * 44.0
		pts.append(Vector2(x, run.LINE_Y - 30.0 + 7.0 * sin(x * 0.019) + 5.0 * sin(x * 0.047)))
	pts.append_array([Vector2(run.WW + 240.0, 660), Vector2(-240, 660)])
	DrawKit.poly(c, pts, Color(0.74, 0.68, 0.50, 0.26))
	# and the mud its men stand on, a strip behind each half: without it they seem to stand on the water
	for half: Vector2 in [Vector2(_x(0) - 62.0, _x(4) + 62.0), Vector2(_x(5) - 62.0, _x(9) + 62.0)]:
		for k in 2:       # the wet edge, then the dry top
			var mud := PackedVector2Array()
			var wide := 31.0 - 7.0 * k
			for i in 48:
				var a := TAU * i / 48.0
				var u := signf(cos(a)) * pow(absf(cos(a)), 0.25)
				mud.append(Vector2(lerpf(half.x, half.y, 0.5 + 0.5 * u) - 6.0 * k * u, run.LINE_Y + 27.0 + sin(a) * wide + 3.0 * sin(i * 2.1)))
			DrawKit.poly(c, mud, Color(0.66, 0.53, 0.37, 0.9) if k == 0 else Color(0.82, 0.70, 0.50, 1.0))
	var y: float = run.LINE_Y - 26.0
	var weak: bool = run.line_hp <= 3
	DrawKit.dashed(c, Vector2(-200, y), Vector2(run.WW + 200.0, y), Color(UI.RED, 0.85) if weak else Color(UI.PAPER, 0.5), 5.0, 22.0)
	var t := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	for x: float in _last.values():     # here it is about to be broken through
		DrawKit.line(c, Vector2(x - 62.0, y), Vector2(x + 62.0, y), Color(UI.INK, 0.6), 13.0)
		DrawKit.line(c, Vector2(x - 60.0, y), Vector2(x + 60.0, y), Color(UI.RED, 0.65 + 0.35 * t), 9.0)


func key(run) -> int:
	return Kit.beat(12) if not _last.is_empty() or run.line_hp <= 3 else run.line_hp - 100


func edges(run) -> Array:
	var out := []
	for e: Unit in run.enemies:
		if is_instance_valid(e) and _last.has(e.get_instance_id()):
			out.append({"p": e.position, "color": UI.RED})
	return out
