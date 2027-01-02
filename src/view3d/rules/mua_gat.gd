extends RefCounted
## ep00 in 3D: three round wet fields before the village (src/game/rules/mua_gat.gd). As many tufts stand as there is grain left;
## what the beasts trod down lies flat. The edge of a field says how much, in a ring; red while beasts are in it.

const Kit := preload("res://src/view3d/rules_kit.gd")
const SIGN := Color("ffd24d")   # gold that stays gold over its ink line, flat on the ground
const Coords := preload("res://src/view3d/coords.gd")
const TUFTS := 34
const RIPE := "old_set/0"
const FLAT := "old_set/1"
const BIRD := "egret/0"    # long beaks and legs in flight, like the birds on the drums
const ROUND := 26.0        # seconds from one flight over the fields to the next

var _at: Array[PackedVector2Array] = []   # where the tufts of each field stand, in the order in which they are lost
var _down := {}              # field * 100 + tuft -> 0..1, how far it is trodden down


func cast(_run) -> Array:
	return [RIPE, FLAT, "old_set/2", BIRD]


func still(run) -> Array:
	var out := []
	for pl: Dictionary in run.rule.plots:
		var p: Vector2 = pl["p"]
		var spots := PackedVector2Array()
		for i in TUFTS:
			spots.append(p + Vector2.from_angle(i * 2.39996 + _at.size() + 1.0) * sqrt((i + 0.6) / TUFTS) * float(run.rule.PLOT_R) * 0.86)
		var order := PackedVector2Array()
		for i in TUFTS:   # lost here and there, not from the middle out
			order.append(spots[(i * 13 + 5) % TUFTS])
		_at.append(order)
	if run.target != null:   # the drum of the village stands by its store
		out.append(["old_set", 3, Transform3D(Basis(Vector3.UP, -0.25).scaled(Vector3.ONE * 1.15), Coords.to3(run.target.position + Vector2(-95, -30), 0.0)), Color.WHITE, 0.0, false, -1.0])
	return out


static func trodden(run, p: Vector2) -> bool:
	for e: Unit in run.enemies:
		if is_instance_valid(e) and e.hp > 0.0 and e.position.distance_to(p) < run.rule.PLOT_R:
			return true
	return false


func step(v, run, delta: float, calm: bool) -> void:
	for n: int in run.rule.plots.size():
		# not among the still things: those throw a shadow (world/light.gd), and all who stand on the field would stand in it
		v.put("old_set/2", run.rule.plots[n]["p"], 0.3 * n, float(run.rule.PLOT_R) * Coords.M / 12.5, Color.WHITE, Color(0, -0.25, 0, 0), 0.05)
		var left := ceili(float(run.rule.plots[n]["grain"]) / run.rule.FULL * TUFTS)
		for i in TUFTS:
			var id := n * 100 + i
			var k: float = move_toward(float(_down.get(id, 0.0)), 0.0 if i < left else 1.0, delta * 3.0)
			_down[id] = k
			var turn := i * 1.7 + n
			var up := 0.9 + 0.2 * float((i * 7) % 5) / 4.0
			if k < 1.0:
				v.put(RIPE, _at[n][i], turn, 1.18 * up * (1.0 - 0.7 * k), Color.WHITE, Color(0, 0, 0, float(i % 10) * 0.1))
			if k > 0.3:
				v.put(FLAT, _at[n][i], turn, 1.0)
	if v.low or calm:
		return
	var t: float = run.time_total
	var k := fposmod(t + 8.0, ROUND) / 15.0
	if k >= 1.0:
		return
	var way := Vector2(0.94, 0.34)
	var lead: Vector2 = Vector2(-150, 120) + way * (run.WW + 300.0) * k
	for i: int in 5:
		var row := float((i + 1) / 2)
		var p: Vector2 = lead - way * row * 52.0 + way.orthogonal() * row * (34.0 if i % 2 == 0 else -34.0)
		v.put(BIRD, p, Coords.yaw(way.angle()), 1.5, Color.WHITE, Color(fposmod(t * 1.3 + i * 0.21, 1.0), 1.0, 0, i * 0.2), 13.0 + 0.6 * sin(t + i))
		v.fx.flats.lay(p.x * Coords.M + 2.0, 0.1, p.y * Coords.M + 3.0, 1.3, 0.7, 0.3, Color(0.23, 0.14, 0.09, 0.22), 0.0, 0.0)


func marks(c: Node2D, run) -> void:
	for pl: Dictionary in run.rule.plots:
		var g: float = float(pl["grain"]) / run.rule.FULL
		if g <= 0.0:
			continue
		var bad := trodden(run, pl["p"])
		Kit.ring(c, pl["p"], run.rule.PLOT_R, g, run.Pal.pick("bad", UI.RED) if bad else SIGN, bad)


func key(run) -> int:
	var k := 0
	for pl: Dictionary in run.rule.plots:
		k = k * 101 + int(pl["grain"])
		if trodden(run, pl["p"]):
			k += Kit.beat(10) * 1000003
	return k


func words(run) -> Array:
	var out := []
	for pl: Dictionary in run.rule.plots:
		var g: float = float(pl["grain"]) / run.rule.FULL
		if g < 0.995:
			out.append(Kit.word(pl["p"] - Vector2(0, run.rule.PLOT_R * 0.75), "%d%%" % int(round(g * 100.0)), "", g, 4.0, UI.GOLD_LIGHT if g > 0.35 else Color("ff9a7a")))
	return out


func edges(run) -> Array:
	var out := []
	for pl: Dictionary in run.rule.plots:
		if float(pl["grain"]) > 0.0 and trodden(run, pl["p"]):
			out.append({"p": pl["p"], "color": UI.GOLD})
	return out


## What the picture leans to while nobody attacks (extras.gd look()): the same place as the arrow at the rim.
func look(run) -> Vector2:
	var to := edges(run)
	return to[0]["p"] if not to.is_empty() else Vector2.INF
