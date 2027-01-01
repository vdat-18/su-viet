extends RefCounted
## ep24 in 3D: four places on the road of August 1945. People come to the lit one from every side and stand round its pole;
## the flag climbs as the place rises; at Ba Dinh an EMPTY platform waits. Reads src/game/rules/tong_khoi_nghia.gd only.
## Places and dates are history, the crowd and the rings are the game. No leader and no soldier of any country is shown.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const LOOKS := ["people_new/0", "people_new/1", "people_new/5", "people_new/0", "people_new/1", "people_new/2"]
const PERSON := 2.4
const EACH := 9            # who gathers at a place ...
const LAST := 20           # ... and at Ba Dinh
const POLE := 9.0          # models/ba_dinh.gd
const FAR := 620.0         # battle pixels from the hero: beyond it nobody sees them

const ROOM := 54.0         # battle pixels kept free round the hero
const STREET := 150.0      # battle pixels from one small flag on the road to the next

var _up := [0.0, 0.0, 0.0, 0.0]
var _street: Array = []    # [where, after which place it goes up, how far it is up]


func cast(_run) -> Array:
	return ["ba_dinh/3", "ba_dinh/4", "ba_dinh/5", "people_new/0", "people_new/1", "people_new/2", "people_new/5"]


func still(run) -> Array:
	var out := []
	var r = run.rule
	for i in r.PLACES.size():
		out.append(["ba_dinh", 2, Transform3D(Basis(), Coords.to3(r._place(i) + _pole(i))), Color.WHITE, 0.0, false, 0.0])
	out.append(["ba_dinh", 0, Transform3D(Basis(Vector3.UP, -0.12), Coords.to3(r._place(3) + Vector2(16, -122))), Color.WHITE, 0.0, false, -1.0])
	return out


## The road from place to place is hung with small flags, one side and the other, once the place before it has risen: looking
## back one sees how far it has spread. Never nearer to a ring than the people who stand there.
func _hang(r, run) -> void:
	_street = []
	for z: Dictionary in (run.terrain.zones if run.terrain != null else []):
		if str(z["t"]) != "road" or z["kind"] != "line":
			continue
		var pts: PackedVector2Array = z["pts"]
		var gone := STREET * 0.5
		var left := 1.0
		for n in pts.size() - 1:
			gone += pts[n].distance_to(pts[n + 1])
			if gone < STREET:
				continue
			gone = 0.0
			left = -left
			var at: Vector2 = pts[n] + (pts[n + 1] - pts[n]).normalized().orthogonal() * (float(z["hw"]) + 16.0) * left
			var after := 0
			var free := true
			for i in r.PLACES.size():
				if at.x > r._place(i).x:
					after = i + 1
				free = free and at.distance_to(r._place(i)) > r.RING_R + 12.0
			if free and after < 4:
				_street.append([at, after, 0.0])
		break


static func _pole(i: int) -> Vector2:
	return Vector2.ZERO if i < 3 else Vector2(-66, -88)


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	var wind := 0.0 if calm else fposmod(r._time * 0.5, 1.0)
	if _street.is_empty():
		_hang(r, run)
	for n in _street.size():
		var f: Array = _street[n]
		if r.idx >= int(f[1]):      # they go up one after the other, from the place that has just risen to the next
			f[2] = move_toward(float(f[2]), 1.0, delta * 1.6) if n == 0 or _street[n - 1][1] != f[1] or float(_street[n - 1][2]) >= 1.0 else float(f[2])
		if float(f[2]) > 0.02 and run.player.position.distance_to(f[0]) < FAR:
			v.put("ba_dinh/5", f[0], 0.0, 1.1 * smoothstep(0.0, 1.0, float(f[2])), Color.WHITE, Color(0.0 if calm else fposmod(r._time * 0.55 + n * 0.23, 1.0), 0.0, 0.0, fposmod(n * 0.37, 1.0)))
	for i in r.PLACES.size():
		var done: bool = i < r.idx or r.finished
		var want: float = 1.0 if done else (float(r.prog[i]) * 0.9 if i == r.idx else 0.0)
		_up[i] = move_toward(float(_up[i]), want, delta * 0.5)
		var c: Vector2 = r._place(i)
		if run.player.position.distance_to(c) > FAR:
			continue
		if float(_up[i]) > 0.01:
			v.put("ba_dinh/3", c + _pole(i), 0.0, 1.0, Color.WHITE, Color(wind, 0.0, 0.0, 0.13 * i), 3.6 + (POLE - 3.6) * smoothstep(0.0, 1.0, float(_up[i])))
		if i <= r.idx:
			_people(v, r, i, c, done, calm, run.player.position)


## They come in from outside the ring one after the other, and stay. They look at the flag; once it is up, arms go up too.
func _people(v, r, i: int, c: Vector2, done: bool, calm: bool, hero: Vector2) -> void:
	var n := EACH if i < 3 else LAST
	var come: float = (1.0 if done else float(r.prog[i])) * (n + 1.0)
	for j in n:
		var k := clampf(come - j, 0.0, 1.0)
		if k <= 0.0:
			break
		var a := 0.5 + j * 2.399963 if i < 3 else lerpf(0.12, PI - 0.12, fposmod(j * 0.618, 1.0))   # at Ba Dinh they stand before the platform
		var far := (62.0 + 9.0 * (j % 4)) if i < 3 else (40.0 + 9.0 * (j % 8))
		var at := c + Vector2(cos(a), sin(a) * 0.85) * far
		var from := c + Vector2(cos(a), sin(a) * 0.85) * (far + 150.0)
		var p := from.lerp(at, smoothstep(0.0, 1.0, k))
		var off := p - hero      # they make room for the one who is played: nobody stands before him
		if off.length() < ROOM:
			p = hero + (off.normalized() if off.length() > 1.0 else Vector2.RIGHT) * ROOM
		var act := 1.0 if k < 1.0 and not calm else 0.0
		if done and not calm and fposmod(r._time * 0.35 + j * 0.31, 1.0) < 0.55:
			act = 3.16 + 0.16 * sin(r._time * 6.0 + j)
		if j % 3 != 1:   # a small flag in the hand, higher and waving once the big one is up
			var high := 3.0 + (0.5 * absf(sin(r._time * 4.0 + j)) if act > 3.0 else 0.0)
			v.put("ba_dinh/4", p + Vector2(8.5, 3.0), 0.0, 0.95, Color.WHITE, Color(0.0 if calm else fposmod(r._time * 0.8 + j * 0.3, 1.0), 0.0, 0.0, fposmod(j * 0.37, 1.0)), high)
		v.put(LOOKS[j % LOOKS.size()], p, Coords.yaw((c + _pole(i) * 0.6 - at).angle()), PERSON * (0.94 + 0.1 * fposmod(j * 0.37, 1.0)), [Color.WHITE, Color(1.04, 1.0, 0.92), Color(0.9, 0.96, 1.02)][j % 3],
			Color(fposmod(r._time * (1.0 if k < 1.0 else 0.15) + j * 0.3, 1.0), act, 0.0, fposmod(j * 0.37, 1.0)))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	if r.finished:
		Kit.ring(c, r._place(3), r.RING_R, 1.0, Color(UI.GOLD, 0.6), false)
		return
	Kit.ring(c, r._place(r.idx), r.RING_R, float(r.prog[r.idx]), UI.RED if r.blocked and r.in_ring else UI.GOLD)


func key(run) -> int:
	return Kit.beat() if not run.rule.finished else -1


func words(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.PLACES.size():
		var done: bool = i < r.idx or r.finished
		var lit: bool = i == r.idx and not r.finished
		out.append(Kit.word(r._place(i) + _pole(i), r._s(r.PLACES[i][2]) + (" ✓" if done else ""), "", float(r.prog[i]) if lit else -1.0, 10.8, UI.GOLD_LIGHT if lit or done else UI.PAPER))
	return out


func edges(run) -> Array:
	return [] if run.rule.finished else [{"p": run.rule._place(run.rule.idx), "color": UI.GREEN}]
