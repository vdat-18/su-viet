extends RefCounted
## ep07 in 3D: the siege of Tống Bình (src/game/rules/mai_thuc_loan.gd; it is Phùng Hưng's siege, late 8th century). The seat of the
## protectorate with its gate, ox carts with rice on their way to it, and the ring of five posts: each cart that is stopped
## puts up one more post and draws the ring tighter.

const Kit := preload("res://src/view3d/rules_kit.gd")
const SIGN := Color("ffd24d")   # gold that stays gold over its ink line, flat on the ground
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const CART := "cart/0"
const PORTER := "villager/3"
const WAITS := 7.0      # seconds a stopped cart is still seen

var _seen := {}         # id of a convoy -> where it was last
var _left: Array = []   # stopped carts: {p, turn, t}
var _rad := 330.0
var _up: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _cut := 0
var _puff := 0.0


func cast(_run) -> Array:
	return [CART, PORTER, "old_set/11", "flag/0", "lamp/1", "log/0"]


static func _ctr(run) -> Vector2:
	return Vector2(run.WW, run.WH) * run.rule.CITADEL


## Earth walls round the seat; only the gate and the foot of the wall beside it are faced with brick. Nothing of it stops anybody
## in the rules, so all of it opens up before the hero.
func still(run) -> Array:
	var out := []
	var c := _ctr(run)
	var put := func(m: String, n: int, p: Vector2, turn: float, s: Vector3) -> void:
		out.append([m, n, Transform3D(Basis(Vector3.UP, turn).scaled_local(s), Coords.to3(p, 0.0)), Color.WHITE, 0.0, false, -1.0])
	var wall := Vector3(1.06, 0.95, 0.72)
	for i in 6:   # north
		put.call("wall", 1, c + Vector2(-106 + i * 42.5, -84), 0.0, wall)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			put.call("wall", 1, c + Vector2(121 * s, -64 + i * 42.5), PI * 0.5, wall)
		put.call("wall", 1, c + Vector2(90 * s, 84), 0.0, Vector3(1.2, 0.95, 0.72))
		put.call("tower", 1, c + Vector2(112 * s, -76), 0.0, Vector3.ONE * 0.9)
	put.call("gate", 2, run.rule._gate() + Vector2(0, -12), 0.0, Vector3(1.08, 1.0, 0.9))
	put.call("hut", 3, c + Vector2(-58, -22), 0.06, Vector3.ONE * 1.1)
	put.call("hut", 3, c + Vector2(52, -30), -0.05, Vector3.ONE * 1.2)
	put.call("standard", 5, c + Vector2(0, 14), 0.0, Vector3.ONE * 0.9)
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	var gate: Vector2 = r._gate()
	var now := {}
	for cv: Dictionary in r.convoys:
		now[cv["id"]] = cv["p"]
	for id in _seen:
		if not now.has(id) and (_seen[id] as Vector2).distance_to(gate) > 14.0:
			_left.append({"p": _seen[id], "turn": Coords.yaw((gate - (_seen[id] as Vector2)).angle()), "t": 0.0})
	_seen = now
	var beat := fposmod(r._t * 0.9, 1.0)
	for p: Vector2 in now.values():
		var way := (gate - p).normalized()
		var turn := Coords.yaw(way.angle())
		v.put(CART, p, turn, 1.15, Color.WHITE, Color(beat, 1.0, 0, 0))
		v.put(PORTER, p - way * 52.0 + way.orthogonal() * 22.0, turn, 2.4, Color.WHITE, Color(beat, 1.0, 0, 0.3))
		v.put(PORTER, p - way * 66.0 - way.orthogonal() * 18.0, turn, 2.4, Color.WHITE, Color(fposmod(beat + 0.45, 1.0), 1.0, 0, 0.8))
	for i in range(_left.size() - 1, -1, -1):
		var d := _left[i] as Dictionary
		d["t"] += delta
		var k: float = d["t"] / WAITS
		if k >= 1.0:
			_left.remove_at(i)
			continue
		var p: Vector2 = d["p"]
		v.put(CART, p, d["turn"], 1.15, Color.WHITE, Color(0, 0.0 if k < 0.8 else 9.0 + minf((k - 0.8) * 5.0, 0.98), 0, 0))
		v.put("flag/0", p + Vector2(24, -14), 0.0, 1.0, UI.RED, Color(0, 0.0 if k < 0.8 else 9.9, 0, 0))
		var run_ := minf(float(d["t"]) / 2.6, 1.0)
		if run_ < 1.0:   # the porters throw down their baskets and run home
			for s: float in [-1.0, 1.0]:
				var out := Vector2(0.8, 0.6 * s).normalized()
				v.put("villager/0", p + out * (30.0 + 190.0 * run_), Coords.yaw(out.angle()), 2.4, Color.WHITE, Color(fposmod(r._t * 1.9 + s * 0.2, 1.0), 9.0 + minf(run_, 0.98), 0, 0.4))
	# the ring
	_rad = lerpf(_rad, _ring(r), 1.0 - exp(-1.3 * delta))
	var c := _ctr(run)
	_puff -= delta
	var puff := _puff <= 0.0
	if puff:
		_puff = 0.8
	for k in r.MAX_CUT:
		_up[k] = move_toward(_up[k], 1.0 if k < r.cut else 0.0, delta * 1.6)
		if _up[k] <= 0.0:
			continue
		var a: float = -PI * 0.5 + TAU * k / float(r.MAX_CUT)
		var q := c + Vector2.from_angle(a) * _rad
		var s := _up[k] * (1.0 + 0.15 * sin(_up[k] * PI))
		v.put("old_set/11", q, Coords.yaw(a + PI), s, Color.WHITE, Color(0, -1.0, 0, 0))
		var behind := Vector2.from_angle(a)
		v.put("flag/0", q + behind * 20.0 + behind.orthogonal() * 34.0, 0.0, 1.25 * s, Color("a9482c"), Color(0, -1.0, 0, k * 0.2))
		v.put("lamp/1", q + behind * 44.0, 0.0, 0.5 * s, Color.WHITE, Color(0, -1.0, 0, 0))
		if puff and not calm and k % 2 == int(r._t) % 2:
			v.smoke(q + behind * 44.0, 0.6, 2.0)


static func _ring(r) -> float:
	return 330.0 - 26.0 * minf(r.cut, r.MAX_CUT)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	var m := _ctr(run)
	for i in 40:
		if i % 2 == 0:
			DrawKit.arc(c, m, _rad, TAU * i / 40.0, TAU * (i + 1) / 40.0, 5, Color(SIGN, 0.4), 5.0)
	for k in r.MAX_CUT:
		if k >= r.cut:
			DrawKit.circle_line(c, m + Vector2.from_angle(-PI * 0.5 + TAU * k / float(r.MAX_CUT)) * _rad, 26.0, Color(SIGN, 0.5), 4.0, 20)
	for cv: Dictionary in r.convoys:
		Kit.ring(c, cv["p"], r.CATCH_R, -1.0, SIGN, true)


func key(run) -> int:
	return int(_rad) + run.rule.cut * 1000 + (Engine.get_process_frames() / 3 * 7919 if not run.rule.convoys.is_empty() else 0)


func words(run) -> Array:
	var out := []
	for d: Dictionary in _left:
		if float(d["t"]) < 2.5:
			out.append(Kit.word(d["p"], "✓", "", -1.0, 9.0, Color("b9e08a")))
	return out


func edges(run) -> Array:
	return run.rule.convoys.map(func(cv: Dictionary) -> Dictionary: return {"p": cv["p"], "color": UI.GOLD})


## What the picture leans to while nobody attacks (extras.gd look()): the same place as the arrow at the rim.
func look(run) -> Vector2:
	var to := edges(run)
	return to[0]["p"] if not to.is_empty() else Vector2.INF
