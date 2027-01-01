extends RefCounted
## ep12 Đinh Bộ Lĩnh in 3D: reads src/game/rules/dep_loan.gd. Three small camps of other lords: brown flag, two men on guard.
## Won over, they sit down by the fire under the gold flag: nobody there is beaten. Đỗ Cảnh Thạc's fort is a low bank of earth
## with four watch posts (his fort at Đỗ Động Giang was of earth, 1.5-2 m high). The game's: three camps, their places.
## Both sides are Vietnamese: no enemy colours, no foreign dress.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const BROWN := Color("7a4426")
const GOLD := Color("f0b62f")
const TALL := 2.5
const POSE := 8.55          # toon.gdshader: laid down his weapon, on his knees

var _rest := [0.0, 0.0, 0.0]


func cast(_run) -> Array:
	return ["flag/0", "soldier_lord/0", "soldier_lord/1", "villager/1"]


func still(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.pts.size():
		out.append(["camp", 0, Transform3D(Basis(Vector3.UP, [0.12, -0.1, 0.06][i % 3]), Coords.to3(r.pts[i])), Color.WHITE, 0.0, false, -1.0])
	var wide := 19.0                     # the ring of the rules, 190 px
	var mid: Vector3 = Coords.to3(r.fort)
	var n := 30
	for i in n:                          # knee-high: one walks over it, as in the rules
		var a := TAU * (i + 0.5) / n
		if absf(wrapf(a - PI, -PI, PI)) < 0.2:
			continue                     # open to the west, where the road comes in
		out.append(["wall", 1, Transform3D(Basis(Vector3.UP, -a - PI * 0.5) * Basis.from_scale(Vector3(1.02, 0.13, 0.55)), mid + Vector3(cos(a), 0, sin(a)) * wide), Color.WHITE, 0.0, false, 0.0])
	for i in 4:
		var a := PI * 0.25 + PI * 0.5 * i
		out.append(["tower", 1, Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * 0.85), mid + Vector3(cos(a), 0, sin(a)) * (wide + 1.5)), Color.WHITE, 0.0, false, -1.0])
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	var t: float = 0.0 if calm else r._t
	for i in r.pts.size():
		var p: Vector2 = r.pts[i]
		var won: bool = r.won[i]
		_rest[i] = move_toward(_rest[i], 1.0 if won else 0.0, delta * 1.2)
		v.put("flag/0", p + Vector2(-34, -18), 0.0, 1.0 if won else 0.85, GOLD if won else BROWN, Color(0, 0, 0, 0.3 * i))
		var s := _rest[i] as float
		for j in 3:
			var at: Vector2 = p + [Vector2(20, 26), Vector2(-16, 30), Vector2(46, 8)][j]
			if s > 0.0:      # by the fire
				at = at.lerp(p + Vector2.from_angle([0.2, 2.4, 4.3][j]) * Vector2(38.0, 30.0), s)
			var turn := PI + [0.3, -0.4, 0.1][j] as float
			if s > 0.5:
				turn = Coords.yaw((p - at).angle())
			var act := 0.0 if s <= 0.0 else (1.0 if s < 0.6 else 8.0 + 0.55 * (s - 0.6) / 0.4)
			v.put("soldier_lord/%d" % (1 if j == 2 else 0), at, turn, TALL, Color.WHITE, Color(fposmod(t * 0.3 + j * 0.31 + i * 0.2, 1.0), act, 0.0, 0.3 * j))
		if won:
			v.flame(p + Vector2(0, 2), 1.0, 0.3)
		elif not calm and int(t * 1.6 + i * 0.4) != int((t - delta) * 1.6 + i * 0.4):
			v.smoke(p, 0.7, 1.2)
	v.put("flag/0", r.fort + Vector2(0, -190), 0.0, 1.25, GOLD if r.open else BROWN, Color(0, 0, 0, 0.7))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for i in r.pts.size():
		if r.won[i]:
			Kit.ring(c, r.pts[i], r.RING * 0.55, -1.0, Color(UI.GOLD, 0.5), false)
		else:
			Kit.ring(c, r.pts[i], r.RING, r.prog[i], UI.GOLD)
	if r.open:
		Kit.ring(c, r.fort, 190.0, -1.0, UI.GOLD)
	else:
		for i in range(0, 40, 2):
			DrawKit.arc(c, r.fort, 190.0, TAU * i / 40.0, TAU * (i + 1) / 40.0, 4, Color("a85a34", 0.9), 6.0)


func key(run) -> int:
	return Kit.beat(10)


func words(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.pts.size():
		out.append(Kit.word(r.pts[i], r._s("rule_dep_loan_label"), "✓" if r.won[i] else "", -1.0 if r.won[i] else float(r.prog[i]), 9.5, UI.GOLD_LIGHT if r.won[i] else UI.PAPER))
	return out


## The nearest camp that is not won yet; then the fort.
func edges(run) -> Array:
	var r = run.rule
	if r.open:
		return [{"p": r.fort, "color": UI.RED}] if run.boss_spawned else []
	var best := Vector2.INF
	for i in r.pts.size():
		if not r.won[i] and (best == Vector2.INF or run.player.position.distance_to(r.pts[i]) < run.player.position.distance_to(best)):
			best = r.pts[i]
	return [{"p": best, "color": UI.GOLD}]


func look(run) -> Vector2:
	var e := edges(run)
	return e[0]["p"] if not e.is_empty() else Vector2.INF
