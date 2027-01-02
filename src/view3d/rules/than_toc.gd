extends RefCounted
## ep21, Tết Kỷ Dậu 1789, in 3D: reads src/game/rules/than_toc.gd. The long road north: a lookout in each fort with a blue flag
## that turns gold, tents, the plank shields that go before the others at Ngọc Hồi, the gate of Thăng Long, and a night that
## becomes the morning of the 5th. Sure: the forts, the days, red headcloths, elephants, boards against the arrows (Liệt truyện).
## The game's: the clock, one lookout for each fort.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const QING := Color("3f6ea8")
const GOLD := Color("f0b62f")
const SHIELD := "plank_shield/0"
const FIRES := [[-1, 130, 40], [0, -70, 70], [0, 84, 46], [1, -84, 64], [1, 74, 66], [2, -92, 70], [2, 96, 62]]   # fort (-1 = our camp), pixels
const LIGHT := ["#9a92d2", "#c4a0c6", "#f4b795", "#ffe6bc"]   # night of 30 Tết (plum, no moon), before dawn, first light, morning

var _run_up := 0.0          # how far the shields have gone, battle pixels


func cast(_run) -> Array:
	return ["flag/0", "lamp/1", SHIELD]


func still(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.POSTS.size():
		out.append(["tower", 0, Transform3D(Basis(), Coords.to3((r.POSTS[i]["p"] as Vector2) + Vector2(0, -20))), Color.WHITE, 0.0, false, -1.0])
	for q: Array in [[1, -118, -62, 0.5], [1, 112, -74, -0.45], [1, 128, 34, -0.9], [2, -150, -96, 0.5], [2, 148, -88, -0.5], [2, -96, -142, 0.2]]:
		var p: Vector2 = (r.POSTS[q[0]]["p"] as Vector2) + Vector2(q[1], q[2])
		out.append(["tent", 1, Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * 0.8), Coords.to3(p)), Color.WHITE, 0.0, false, -1.0])
	out.append(["gate", 6, Transform3D(Basis.from_scale(Vector3(1.1, 1.0, 1.0)), Coords.to3(r.CITY)), Color.WHITE, 0.0, false, -1.0])
	return out


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	v.put("flag/0", r.START + Vector2(70, 10), 0.0, 1.2, Color("e0402c"), Color(0, 0, 0, 0.1))
	for i in r.POSTS.size():
		var p: Vector2 = r.POSTS[i]["p"] + Vector2(16, -20)
		v.put("flag/0", p, 0.0, 0.9, GOLD if r.taken[i] else QING, Color(0, 0, 0, 0.3 * i), 7.0)
	if v.land_ != null:
		var n: int = 3 if r.taken[2] or run.boss_dead else clampi(r.leg, 0, 2)
		v.land_.want_day = v.land_.light_of(LIGHT[n])
		if n < 2:   # the army marches with torches: a warm island on the cold road
			v.lamp(run.player.position, 15.0, (0.62 if n == 0 else 0.4) + (0.0 if calm else 0.03 * sin(r._t * 7.0)))
		for i in FIRES.size():      # watch fires: the garrisons feast and keep poor watch; they burn low by daylight
			var f: Array = FIRES[i]
			var at: Vector2 = (r.POSTS[f[0]]["p"] if f[0] >= 0 else r.START) + Vector2(f[1], f[2])
			v.put("lamp/1", at, 0.5 * i, 0.62, Color.WHITE, Color(0.0 if calm else fposmod(r._t * 0.7 + 0.37 * i, 1.0), 0.0, 0.0, 0.2 * i))
			if n < 2:
				v.lamp(at, 17.0, (0.95 if n == 0 else 0.7) + (0.0 if calm else 0.05 * sin(r._t * 9.0 + i * 2.0)))
	_shields(v, run, r, delta, calm)


## Three boards covered with straw, ten men behind each: they wait before the spikes and go up to the wall when it begins.
func _shields(v, run, r, delta: float, calm: bool) -> void:
	if r.leg < 2:
		return
	var goes: bool = r.arrived and _run_up < 150.0
	if goes:
		_run_up += 52.0 * delta
	for i in 3:
		var p: Vector2 = (r.POSTS[2]["p"] as Vector2) + Vector2([-330.0, 330.0, -560.0][i], 440.0 - _run_up - 24.0 * (i % 2))
		v.put(SHIELD, p, 0.0, 1.0, Color.WHITE, Color(0.0 if calm else fposmod(r._t * 0.9 + 0.3 * i, 1.0), 1.0 if goes else 0.0, 0.0, 0.3 * i))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	var route: Array = [r.START]
	for p: Dictionary in r.POSTS:
		route.append(p["p"])
	route.append(r.CITY + Vector2(0, 60))
	for k in route.size() - 1:
		DrawKit.dashed(c, route[k], route[k + 1], Color(UI.GOLD, 0.7) if k > r.leg else Color(UI.PAPER, 0.35), 6.0, 26.0)
	if r.leg < 0 or r.taken[r.leg]:
		return
	var at: Vector2 = r.POSTS[r.leg]["p"]
	if r.arrived:
		return
	var t: float = 0.5 if Kit.Access.reduce_motion() else 0.5 + 0.5 * sin(float(r._t) * 4.0)
	DrawKit.circle_line(c, at, r.ARRIVE_R, Color(UI.INK, 0.16), 7.0, 90)   # a place to reach, not an alarm: thin and pale
	DrawKit.circle_line(c, at, r.ARRIVE_R, Color(Color("ffe9b0"), 0.40 + 0.30 * t), 3.0, 90)


func key(run) -> int:
	var r = run.rule
	return 1 + r.leg * 4 if r.leg < 0 or r.arrived or r.taken[r.leg] else Kit.beat(10)


func words(run) -> Array:
	var r = run.rule
	var out := [Kit.word(r.START + Vector2(70, 10), r._s("tt_name_td"), r._s("tt_date_td"), -1.0, 12.5, UI.PAPER)]
	for i in r.POSTS.size():
		var k := str(r.POSTS[i]["key"])
		var goes: bool = i == r.leg and not r.arrived and not r.late and not r.taken[i]
		var sub: String = r._s("tt_date_" + k) if k != "gk" else ""
		if goes:
			sub = str(ceili(maxf(r.clock, 0.0)))
		out.append(Kit.word(r.POSTS[i]["p"] + Vector2(0, -20), r._name(i) + (" ✓" if r.taken[i] else ""), sub, clampf(r.clock / float(r.POSTS[i]["time"]), 0.0, 1.0) if goes else -1.0, 17.0,
			UI.GOLD_LIGHT if r.taken[i] or i == r.leg else UI.PAPER))
	out.append(Kit.word(r.CITY, r._s("tt_name_tl"), r._s("tt_date_tl"), -1.0, 15.5))
	return out


func edges(run) -> Array:
	var r = run.rule
	if r.leg < 0 or r.taken[r.leg]:
		return []
	return [{"p": r.POSTS[r.leg]["p"], "color": UI.GOLD}]
