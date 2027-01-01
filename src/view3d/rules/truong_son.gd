extends RefCounted
## ep25b Trường Sơn 1954-1973 in 3D: the road through the forest and those who carry (src/game/rules/truong_son.gd moves them).
## An imagined scene, as the 2D rule says: no aircraft, no bomb in the air, nobody falls; a warning is a ring and a number, what
## comes after it is earth thrown up and a crater to fill. The 17th parallel is a dotted line with its label, no fence.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const PORTER := "people_new/8"
const HIDDEN := "people_new/9"
const HELPER := "people_new/6"
const HIGH := 2.55
const ROAD_HW := 20.0

var _past := 0.0          # since the last raid, to throw the earth up once
var _had := {}            # carrier (its place in the list) -> how far it was in the last frame


func cast(_run) -> Array:
	return [PORTER, HIDDEN, HELPER, "log/1", "slide/1", "crater/0", "crater/1", "flag/0"]


func lay(run) -> Array:
	var pts := PackedVector2Array()
	for p: Vector2 in run.rule.pts:
		pts.append(p)
	var out := PackedVector2Array()      # round the corners a little
	for i in pts.size():
		if i == 0 or i == pts.size() - 1:
			out.append(pts[i])
			continue
		for k: float in [0.0, 0.5, 1.0]:
			var a := pts[i].move_toward(pts[i - 1], 70.0)
			var b := pts[i].move_toward(pts[i + 1], 70.0)
			out.append(a.lerp(pts[i], k).lerp(pts[i].lerp(b, k), k))
	var line := PackedVector2Array()
	for i in out.size() - 1:             # a point every few metres, as the smoothed roads of the map have
		var n := maxi(1, int(out[i].distance_to(out[i + 1]) / 30.0))
		for j in n:
			line.append(out[i].lerp(out[i + 1], float(j) / n))
	line.append(out[-1])
	return [{"t": "road", "pts": line, "hw": ROAD_HW}]


func still(run) -> Array:
	var r = run.rule
	var out: Array = []
	for i: int in [0, r.pts.size() - 1]:    # a post at each end of the road; words() writes on it
		out.append(["log", 2, Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 1.3), Coords.to3(r.pts[i] + Vector2(0, -62))), Color.WHITE, 0.0, false, -1.0])
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	for b: Dictionary in r.blocks:
		_block(v, r, b, calm)
	for i in r.carriers.size():
		var c: Dictionary = r.carriers[i]
		var d := float(c["d"])
		var p: Vector2 = r._at(d)
		var way: Vector2 = (r._at(d + 12.0) - r._at(d - 12.0)).normalized()
		var cover: bool = str(c["st"]) == "cover"
		var was: float = _had.get(i, d)
		var moves: bool = not cover and d - was > 0.01
		var side := way.orthogonal() * (30.0 if cover else 0.0)   # into the trees beside the road
		v.put(HIDDEN if cover else PORTER, p + side, Coords.yaw(way.angle()), HIGH, Color.WHITE,
			Color(fposmod(d * 0.011, 1.0), 1.0 if moves and not calm else 0.0, 0.0, fposmod(d * 0.001, 1.0)))
		v._flat(p + side, 1.3, 1.3, 0.0, v.SHADOW_LAND, 0.0, 0.0)
	for i in r.carriers.size():
		_had[i] = float(r.carriers[i]["d"])
	if r.after > 0.0 and _past <= 0.0:      # it has come down: earth, no fire, nobody in it
		for q: Vector2 in [Vector2.ZERO, Vector2(70, -46), Vector2(-76, 30), Vector2(34, 74), Vector2(-40, -80)]:
			v.burst(r.zone + q, 1.9 if q == Vector2.ZERO else 1.2)
	_past = r.after


func _block(v, r, b: Dictionary, calm: bool) -> void:
	var p: Vector2 = r._at(float(b["d"]))
	var way: Vector2 = (r._at(float(b["d"]) + 12.0) - r._at(float(b["d"]) - 12.0)).normalized()
	var left: float = 1.0 - clampf(float(b["prog"]) / r.CLEAR_TIME, 0.0, 1.0)
	var turn := Coords.yaw(way.angle())
	match int(b["kind"]):
		0:    # stones off the slope
			v.put("log/1", p, turn, 1.5 * (0.45 + 0.55 * left))
			for i in 4:
				if left > i * 0.22:
					var q: Vector2 = [Vector2(-34, 20), Vector2(30, -26), Vector2(38, 24), Vector2(-26, -34)][i]
					v.put("slide/1", p + q, i * 1.3, 0.42)
		1:
			v.put("crater/1", p, turn, 0.35 + 0.65 * left, Color.WHITE, Color(0, 0, 0, 0), -0.1)
		_:
			v.put("crater/0", p, turn, 0.4 + 0.6 * left)
	if left < 1.0:    # those who keep the road come to help
		for s: float in [-1.0, 1.0]:
			var q := p + way.orthogonal() * s * 46.0 - way * 18.0
			var k: float = fposmod(r._t * 1.3 + s * 0.25, 1.0)
			v.put(HELPER, q, Coords.yaw((p - q).angle()), HIGH, Color.WHITE, Color(0.2, 4.0 + (0.0 if calm else 0.98 * k), 0.0, 0.5 + 0.2 * s))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	var y: float = run.WH * r.PARALLEL_Y
	var x := 0.0
	while x < run.WW:
		DrawKit.line(c, Vector2(x, y), Vector2(minf(x + 30.0, run.WW), y), Color(UI.PAPER_LIGHT, 0.75), 5.0)
		x += 64.0
	for b: Dictionary in r.blocks:
		Kit.ring(c, r._at(float(b["d"])), r.CLEAR_R, float(b["prog"]) / r.CLEAR_TIME)
	if r.warn > 0.0:
		var red: Color = Pal.pick("bad", UI.RED)
		DrawKit.disc(c, r.zone, r.RAID_R, Color(red, 0.16))
		DrawKit.disc(c, r.zone, r.RAID_R * (1.0 - clampf(r.warn / r.WARN_TIME, 0.0, 1.0)), Color(red, 0.2))
		DrawKit.circle_line(c, r.zone, r.RAID_R, Color(UI.INK, 0.6), 10.0, 56)
		DrawKit.circle_line(c, r.zone, r.RAID_R, red, 6.0, 56)
		if is_instance_valid(run.player):   # within this ring they follow him into cover
			DrawKit.circle_line(c, run.player.position, r.ESCORT_R, Color(UI.GREEN, 0.5), 4.0, 56)


func key(run) -> int:
	return Kit.beat() if run.rule.warn > 0.0 or not run.rule.blocks.is_empty() else 0


func words(run) -> Array:
	var r = run.rule
	var line: PackedStringArray = str(r._s("ts_rule_parallel")).split(" (", true, 1)   # too long for one line: what it was goes under it
	var out: Array = [Kit.word(r.pts[0] + Vector2(0, -62), r._s("ts_rule_north"), "", -1.0, 6.4, UI.PAPER),
		Kit.word(r.pts[-1] + Vector2(0, -62), r._s("ts_rule_south"), "", -1.0, 6.4, UI.PAPER)]
	for x: float in [0.2, 0.68]:
		out.append(Kit.word(Vector2(run.WW * x, run.WH * r.PARALLEL_Y - 6.0), line[0], "(" + line[1] if line.size() > 1 else "", -1.0, 0.4, UI.PAPER_LIGHT))
	if r.warn > 0.0:
		out.append(Kit.word(r.zone, str(int(ceil(r.warn))), "", -1.0, 2.0, UI.PAPER_LIGHT))
	return out


func edges(run) -> Array:
	var r = run.rule
	if r.warn > 0.0:
		return [{"p": r.zone, "color": UI.RED}]
	if not r.blocks.is_empty():
		return [{"p": r._at(float(r.blocks[0]["d"])), "color": UI.GOLD}]
	var d: float = r._lead_d()
	return [{"p": r._at(d), "color": UI.GREEN}] if d >= 0.0 else []
