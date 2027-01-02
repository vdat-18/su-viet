extends RefCounted
## ep06 Dạ Trạch, 544-550, in 3D: the reed island where one rests by day without smoke or fire, three Liang supply camps on mud banks that burn
## by night, the light that goes and comes with the clock of the rule (src/game/rules/da_trach.gd). Torches show a camp at night;
## nobody is drawn in a burning one.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const NIGHT := Color(0.35, 0.46, 0.84)
const LIANG := Color("2d5aa0")
const MUD := Color("7d6a45")
## Duckweed in rafts on the still water [fractions of the map]: only a colour that floats, nothing one could run into.
const WEED: Array[Vector2] = [Vector2(0.245, 0.30), Vector2(0.27, 0.70), Vector2(0.345, 0.60), Vector2(0.36, 0.22), Vector2(0.53, 0.28), Vector2(0.50, 0.80), Vector2(0.71, 0.27), Vector2(0.73, 0.62), Vector2(0.88, 0.70), Vector2(0.91, 0.34)]

var _day := Color.WHITE
var _smoke := 0.0
var _dark := 0.0        # 0 day .. 1 night as the light of the picture has it now: the flat weed follows it


func cast(_run) -> Array:
	return ["tent/1", "tent/2", "goods/0", "flag/0", "flag/1", "river_set/3", "soldier_north/9"]


func still(run) -> Array:
	var r = run.rule
	var at: Vector2 = r.island
	var out := [_row("river_set", 3, at + Vector2(-12, -84), 0.12, 0.95, 0.0, Color(0.72, 0.7, 0.5))]
	out.append(_row("hut", 5, at + Vector2(-66, -74), 0.35, 0.95, 0.15))
	out.append(_row("hut", 5, at + Vector2(38, -92), -0.3, 0.85, 0.15))
	for i in 34:      # the rim of reeds: thick to the north, two ways in
		var a := TAU * i / 34.0
		if absf(angle_difference(a, 0.25)) < 0.3 or absf(angle_difference(a, 2.5)) < 0.22:
			continue
		var far: float = r.ISLAND_R * (0.9 + 0.1 * sin(i * 2.7))
		out.append(_row("reeds", 2 if i % 5 == 4 else 0, at + Vector2(cos(a), sin(a)) * far, i * 1.7, 1.25 + 0.35 * fposmod(i * 0.618, 1.0), -0.1, Color.WHITE, i % 3 == 1))
	for i in 12:      # clumps out in the marsh, clear of the middle
		var p := Vector2(run.WW * (0.28 + 0.06 * i), run._bank_top() + 26.0 if i % 2 == 0 else run._bank_bot() - 22.0)
		out.append(_row("reeds", i % 3, p + Vector2(0, 8.0 * sin(i * 2.0)), i * 2.1, 1.3, -0.1, Color.WHITE, i % 2 == 1))
	var n := 0
	for z: Dictionary in run.terrain.zones if run.terrain != null else []:   # the shoals under the banks: sedge and reeds grow on them
		if str(z["t"]) != "sandbar" or z["kind"] == "line":
			continue
		for i in 9:
			n += 1
			var a := TAU * i / 9.0 + n
			var p: Vector2 = z["c"] + Vector2(cos(a) * float(z["rx"]), sin(a) * float(z["ry"])) * (0.45 + 0.42 * fposmod(i * 0.618, 1.0))
			out.append(_row("reeds", 2 if i % 3 else 0, p, i * 1.9, 0.85 + 0.35 * fposmod(i * 0.37, 1.0), 0.1, Color(1.1, 1.0, 0.8), i % 3 == 2))
	for c: Dictionary in r.camps:
		out.append(_row("river_set", 3, c["p"] + Vector2(0, -8), 0.1, 1.0, 0.05, Color(0.78, 0.72, 0.55)))
	return out


func _row(m: String, variant: int, p: Vector2, turn: float, s := 1.0, up := 0.0, tint := Color.WHITE, extra := false) -> Array:
	return [m, variant, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * s), Coords.to3(p, up)), tint, 0.0, extra, -1.0 if m in ["reeds", "hut"] else 0.0]


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	if _day == Color.WHITE:
		_day = v.land_.want_day
	v.land_.want_day = NIGHT if r._night else _day
	_dark = clampf((_day.g - v.land_._day.g) / maxf(_day.g - NIGHT.g, 0.1), 0.0, 1.0)
	if r._night and is_instance_valid(run.player):     # the moon on his boat
		v.lamp(run.player.position, 17.0, 0.55)
	_smoke -= delta
	var puff := _smoke <= 0.0
	if puff:
		_smoke = 0.4
	for c: Dictionary in r.camps:
		var p: Vector2 = c["p"]
		if c["burned"]:
			v.put("tent/2", p + Vector2(-6, -14), 0.15, 0.8, Color.WHITE, Color(0, 0, 0, 0), 0.25)
			for q: Array in [[Vector2(-26, 0), 1.5], [Vector2(6, -22), 2.1], [Vector2(30, 6), 1.2]]:
				v.flame(p + (q[0] as Vector2), q[1], 0.5)
			v.lamp(p, 21.0, 1.0)
			if puff:
				v.smoke(p + Vector2(8, -20), 1.9, 3.5)
			continue
		v.put("tent/1", p + Vector2(-8, -18), 0.15, 0.85, Color.WHITE, Color(0, 0, 0, 0), 0.25)
		v.put("goods/0", p + Vector2(46, 8), -0.3, 1.0, Color.WHITE, Color(0, 0, 0, 0), 0.25)
		v.put("goods/0", p + Vector2(-56, 20), 0.5, 0.8, Color.WHITE, Color(0, 0, 0, 0), 0.25)
		v.put("flag/0", p + Vector2(40, -24), 0.0, 1.0, LIANG, Color(0, 0, 0, 0.4), 0.2)
		for j in 2:    # the guards look out over the water
			v.put("soldier_north/9", p + Vector2(-34 + 62 * j, 26), PI * 0.5 * (1.0 if j == 0 else -1.0) + PI * 0.3, 2.0, Color.WHITE, Color(0.0 if calm else fposmod(r._t * 0.3 + j * 0.5, 1.0), 0, 0, 0.3 * j), 0.2)
		if r._night:
			v.lamp(p, 18.0, 0.95)
			v.flame(p + Vector2(-50, -6), 0.55, 1.9)
			v.flame(p + Vector2(62, -10), 0.55, 1.9)
		if float(c["prog"]) > 0.25:    # it catches
			v.flame(p + Vector2(10, -12), 0.4 + 1.2 * float(c["prog"]), 1.0)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	_shoal(c, r.island, r.ISLAND_R * 1.06, Color(0.36, 0.42, 0.24, 0.3))   # flooded ground between the reeds: boats go in
	for i in WEED.size():
		var q := Vector2(WEED[i].x * run.WW, WEED[i].y * run.WH)
		if absf(q.x - run.cam.position.x) < 850.0:
			_weed(c, q, i, _dark)
	var hunted: bool = r.alert > 0.0
	Kit.ring(c, r.island, r.ISLAND_R, -1.0, Color(UI.JADE, 1.0 if hunted else 0.45), hunted)
	for cp: Dictionary in r.camps:
		if cp["burned"]:
			_shoal(c, cp["p"], 96.0, Color(0.16, 0.12, 0.1, 0.25))
		else:
			Kit.ring(c, cp["p"], r.RAID_R, cp["prog"], UI.GOLD if r._night else Color(UI.PAPER, 0.35), r._night)


## Ground that the water just covers, its edge torn.
static func _shoal(c: Node2D, p: Vector2, r: float, tone: Color) -> void:
	for k: float in [1.0, 0.84]:
		var pts := PackedVector2Array()
		for i in 44:
			var a := TAU * i / 44.0
			pts.append(p + Vector2(cos(a), sin(a)) * r * k * (1.0 + 0.045 * sin(a * 5.0 + p.x) + 0.03 * sin(a * 9.0)))
		DrawKit.poly(c, pts, tone)


## One raft: many small round leaves close together, their shade under them, the rim loose.
static func _weed(c: Node2D, p: Vector2, n: int, dark: float) -> void:
	_drift(c, p, n, Vector2(0, 3), 2.0, Color(0.08, 0.19, 0.17, 0.5), Color(0.08, 0.19, 0.17, 0.5))
	_drift(c, p, n, Vector2.ZERO, 0.0, Color("93ab4e").lerp(Color("3f6460"), dark), Color("b9c56a").lerp(Color("5d8276"), dark))


static func _drift(c: Node2D, p: Vector2, n: int, off: Vector2, more: float, one: Color, two: Color) -> void:
	for i in 24:
		var a := i * 2.4 + n
		var k := sqrt(i + 0.3)
		var q := p + off + Vector2(cos(a) * 12.0 * k * (1.0 + 0.3 * sin(n * 1.9)), sin(a) * 5.2 * k)
		var s := 8.0 - 0.9 * k + 1.6 * sin(i * 2.7 + n) + more
		DrawKit.oval(c, q, s * 1.25, s * 0.72, two if i % 4 == 1 else one)


func key(run) -> int:
	return Kit.beat(10) if run.rule._night or run.rule.alert > 0.0 else 1 + run.rule.burned + 8 * int(run.cam.position.x / 300.0) + 128 * int(_dark * 8.0)   # other rafts come into the picture


func words(run) -> Array:
	var r = run.rule
	var out: Array = [Kit.word(r.island + Vector2(0, 60), r._s("dt_island"), "", -1.0, 1.0, UI.PAPER)]
	for c: Dictionary in r.camps:
		if c["burned"]:
			out.append(Kit.word(c["p"] + Vector2(0, 40), r._s("dt_raided"), "✓", -1.0, 1.0))
		else:
			out.append(Kit.word(c["p"] + Vector2(0, 40), r._s("dt_camp"), "", float(c["prog"]) if float(c["prog"]) > 0.0 else -1.0, 1.0, UI.GOLD_LIGHT if r._night else UI.PAPER))
	return out


## Hunted: back to the island. At night: the nearest camp that still stands.
func edges(run) -> Array:
	var r = run.rule
	if r.alert > 0.0 and not r._in_island(run.player.position):
		return [{"p": r.island, "color": UI.GREEN}]
	if not r._night:
		return []
	var best := Vector2.INF
	for c: Dictionary in r.camps:
		if not c["burned"] and (best == Vector2.INF or run.player.position.distance_to(c["p"]) < run.player.position.distance_to(best)):
			best = c["p"]
	return [] if best == Vector2.INF else [{"p": best, "color": UI.GOLD}]
