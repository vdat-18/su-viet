extends RefCounted
## ep22 Đà Nẵng 1858 in 3D: the fleet at anchor off the coast, its guns, and the shore that holds. src/game/rules/ven_bien.gd
## counts the shells; here they leave a ship in smoke and fall into the shallows as columns of water. The ships carry no flag
## (docs/research/3d-can-hien-dai.md, ep22). The battle is fought from boats close to the beach: no earthwork stands where the
## rules give no cover.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const Shells := preload("res://src/view3d/shells.gd")
const FLEET := [["steam_ship/0", 18.0, 1.0, 1.72], ["steam_ship/0", -26.0, 1.0, -1.45], ["steam_ship/0", 6.0, 1.0, 1.5], ["steam_ship/0", -44.0, 1.0, 1.66]]   # model, row in battle pixels, size, turn

var shells := Shells.new()
var _puff := {}              # ship -> seconds since its broadside
var _was := {}


func cast(_run) -> Array:
	return ["steam_ship/0", Shells.SHELL, "soldier_dai/11", "soldier_dai/12"]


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
	shells.step(v, r, 1.6, true)


func marks(c: Node2D, run) -> void:
	shells.marks(c, run.rule, run.rule.SHELL_R, run.rule.SHELL_WARN)


func key(run) -> int:
	return Kit.beat() if shells.busy(run.rule) else 0
