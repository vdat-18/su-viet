extends RefCounted
## ep22 Đà Nẵng 1858 in 3D: the fleet at anchor off the coast, its guns, and the shore that holds. src/game/rules/ven_bien.gd
## counts the shells; here they leave a ship in smoke and fall into the shallows as columns of water. The ships carry no flag
## (docs/research/3d-can-hien-dai.md, ep22). The battle is fought from boats close to the beach: no earthwork stands where the
## rules give no cover.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const Shells := preload("res://src/view3d/shells.gd")
const FLEET := [["steam_ship/0", 18.0, 1.0, 1.72], ["steam_ship/0", -26.0, 1.0, -1.45], ["steam_ship/0", 6.0, 1.0, 1.5], ["steam_ship/0", -44.0, 1.0, 1.66]]   # model, row in battle pixels, size, turn
const WEED := [[0.07, 0.50, 105.0, 30.0], [0.25, 0.66, 130.0, 27.0], [0.40, 0.40, 110.0, 25.0], [0.57, 0.62, 140.0, 30.0], [0.71, 0.44, 105.0, 26.0], [0.88, 0.60, 130.0, 30.0], [0.96, 0.36, 90.0, 24.0]]   # x, y of the map, half sizes
const NETS: Array[Vector3] = [Vector3(0.07, 0.56, 40.0), Vector3(0.21, 0.72, 34.0), Vector3(0.34, 0.40, -36.0), Vector3(0.475, 0.58, 44.0), Vector3(0.62, 0.36, 38.0), Vector3(0.67, 0.73, 30.0), Vector3(0.80, 0.52, -40.0), Vector3(0.89, 0.72, 32.0)]   # where the floats begin, how deep they hang in a bow
const BIRDS := 4

var shells := Shells.new()
var _puff := {}              # ship -> seconds since its broadside
var _was := {}
var _gleam := 1.0            # of the sun on the water: it goes down while a red ring lies there, so that the warning wins


func cast(_run) -> Array:
	return ["steam_ship/0", Shells.SHELL, "soldier_dai/11", "soldier_dai/12", "egret/0"]


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	for i in r.ships.size():
		var q: Array = FLEET[i % FLEET.size()]
		var p := Vector2(float(r.ships[i]) * run.WW, q[1])
		var t: float = 0.0 if calm else run.time_total + i * 2.3
		var b := Basis(Vector3.UP, q[3]) * Basis(Vector3.BACK, 0.02 * sin(t * 0.9))
		v._batch(q[0]).add(Transform3D(b.scaled(Vector3.ONE * float(q[2])), Coords.to3(p, v.level + 0.1 * sin(t * 1.1))), Color(1, 1, 1, 1), Color(0, 0, 0, i * 0.21))
		v.fx.flats.lay(p.x * 0.1, v.level + 0.03, p.y * 0.1 + 1.5, 10.5, 3.4, 0.0, v.SHADOW_WATER, 0.0, 0.0)
		if r.flash.has(i) and not _was.has(i):
			_puff[i] = 0.0
		if _puff.has(i):       # the broadside: fire, then a wall of smoke that drifts
			var s: float = _puff[i]
			var side := p + Vector2(sin(i * 3.0) * 40.0, 26.0)
			if s < 0.22:
				v.flame(side, 1.1, 2.0)
				v.flame(side + Vector2(36, 0), 0.8, 2.0)
			if s < 0.5 and fmod(s, 0.08) < delta:
				v.smoke(side + Vector2(50.0 * sin(s * 40.0), 10.0), 2.6, 2.2)
			_puff[i] = s + delta
			if s > 0.6:
				_puff.erase(i)
		if fmod(run.time_total + i * 0.55, 1.1) < delta:   # steam is up: a thread of smoke from the funnel
			v.smoke(p + Vector2(4, 0), 0.9, 9.5)
	_was = r.flash.duplicate()
	for i in 24:       # those who hold the shore, on the sand before their earthworks: out of the fight, so that one sees what it is for
		var x: float = [0.10, 0.34, 0.58, 0.82][i % 4] * run.WW + ((i / 4) - 2.5) * 27.0
		var t: float = 0.0 if calm else run.time_total * 0.5 + i * 0.37
		v.put("soldier_dai/11" if i % 3 else "soldier_dai/12", Vector2(x, 656.0 + 5.0 * (i % 3)), 0.12 * sin(i * 2.0), 2.3, Color.WHITE, Color(fposmod(t, 1.0), 0.0, 0.0, fposmod(i * 0.37, 1.0)))
	if not calm:       # egrets over the bay, high above the fight, now this way, now that
		for i in BIRDS:
			var t: float = run.time_total * 0.022 + i * 0.27
			var k := fposmod(t, 1.0)
			var east := int(floorf(t)) % 2 == 0
			var p := Vector2(lerpf(-200.0, run.WW + 200.0, k if east else 1.0 - k), (0.34 + 0.11 * i) * run.WH + 42.0 * sin(k * 9.0 + i * 2.0))
			v.put("egret/0", p, Coords.yaw(0.0 if east else PI) + 0.2 * sin(k * 9.0 + i), 0.95, Color.WHITE, Color(0, 0, 0, i * 0.21), 6.5 + sin(t * 40.0))
	shells.step(v, r, 1.6, true)
	_gleam = move_toward(_gleam, 0.12 if shells.busy(r) else 0.8, delta * 1.6)
	if v.water.mat != null:
		v.water.mat.set_shader_parameter("gleam", _gleam)


## Under the warnings: the bay gets light towards the beach, weed on the bottom, and the floats of fishing nets.
func marks(c: Node2D, run) -> void:
	_shallows(c, run)
	shells.marks(c, run.rule, run.rule.SHELL_R, run.rule.SHELL_WARN)


func _shallows(c: Node2D, run) -> void:
	for p: Array in WEED:
		Kit.shoal(c, Vector2(p[0] * run.WW, p[1] * run.WH), p[2], p[3], Color(0.05, 0.27, 0.30, 0.17), p[0] * 31.0)
	for k in 5:   # many faint steps: no edge one could take for a coast
		var edge := PackedVector2Array()
		for i in 46:
			var x := -200.0 + i * 59.0
			edge.append(Vector2(x, 462.0 + 34.0 * k + 24.0 * sin(x * 0.0085 + k * 1.3) + 11.0 * sin(x * 0.021 + k * 2.0)))
		var pts := edge.duplicate()
		for i in range(edge.size() - 1, -1, -1):
			pts.append(Vector2(edge[i].x, 690.0))
		DrawKit.strip(c, pts, Color(0.50, 0.92, 0.80, 0.14))
	for n: Vector3 in NETS:
		if absf(n.x * run.WW + 110.0 - run.cam.position.x) > 900.0:
			continue
		var line := PackedVector2Array()
		for i in 15:
			line.append(Vector2(n.x * run.WW + i * 15.0, n.y * run.WH + n.z * sin(PI * i / 14.0) + 2.0 * sin(i * 2.1)))
		DrawKit.pline(c, line, Color(UI.INK, 0.35), 2.0)
		for p in line:
			DrawKit.oval(c, p, 6.0, 5.0, Color(UI.INK, 0.6))
			DrawKit.oval(c, p + Vector2(-0.4, -0.6), 4.4, 3.5, Color("e8c889"))


func key(run) -> int:
	return Kit.beat() if shells.busy(run.rule) else 0
