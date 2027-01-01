extends RefCounted
## ep04 in 3D: five masts of the Lạc lords (src/game/rules/tap_hop.gd). Before: a furled pale flag. While the ring fills, people
## come running, women and men; then the red cloth flies and they stay, a drum among them.

const Kit := preload("res://src/view3d/rules_kit.gd")
const SIGN := Color("ffd24d")   # gold that stays gold over its ink line, flat on the ground
const Coords := preload("res://src/view3d/coords.gd")
const RED := Color("d23a26")
const PALE := Color("d8b48c")
const FOLK := ["villager/1", "villager/4", "soldier_lac/2", "villager/1", "villager/5", "soldier_lac/0"]
const SPREAD := 15.0   # metres from which they come

var _up: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]    # how far each cloth has run up its mast
var _come: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func cast(_run) -> Array:
	return ["flag/0", "flag/3", "drum_flag/0"] + FOLK


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	for i in r.posts.size():
		var po: Dictionary = r.posts[i]
		var p: Vector2 = po["p"]
		_up[i] = move_toward(_up[i], 1.0 if po["joined"] else 0.0, delta * 1.4)
		_come[i] = move_toward(_come[i], 1.0 if po["joined"] else float(po["prog"]) * 0.75, delta * 0.8)
		var u := _up[i]
		if u < 0.5:
			v.put("flag/3", p, 0.0, 1.7, PALE, Color(0, -1.0, 0, 0))
		else:
			var spring := 1.0 + 0.18 * sin(u * PI)
			v.put("flag/0", p, 0.0, 1.65 * spring, RED, Color(0, -1.0, 0, float(i) * 0.2))
			v.put("drum_flag/0", p + Vector2(-34, 12), 0.25, 1.5 * spring, Color.WHITE, Color(0, -1.0, 0, 0))
		if _come[i] <= 0.02:
			continue
		for j in FOLK.size():
			var k := clampf(_come[i] * 1.5 - 0.1 * j, 0.0, 1.0)
			if k <= 0.0:
				continue
			var a := PI * 0.12 + TAU * j / FOLK.size() + 0.35 * sin(j * 5.0 + i)
			var stay := Vector2.from_angle(a) * (38.0 + 9.0 * (j % 2))
			var q := p + stay * lerpf(SPREAD / 3.8, 1.0, k)
			var walks := k < 1.0
			var beat := 0.0 if calm else fposmod(r._t * (1.5 if walks else 0.35) + j * 0.37, 1.0)
			# they look at the flag as they run, then outwards with their weapons
			v.put(FOLK[j], q, Coords.yaw((-stay).angle()) if walks else PI + 0.5 * sin(j * 2.0), 2.45, Color.WHITE,
				Color(beat, 1.0 if walks else 0.0, 0.0, j * 0.16), 0.0)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for po: Dictionary in r.posts:
		if po["joined"]:
			Kit.ring(c, po["p"], r.RALLY_R * 0.55, -1.0, Color(UI.GREEN, 0.55), false)
		else:
			Kit.ring(c, po["p"], r.RALLY_R, float(po["prog"]), SIGN, true)


func key(run) -> int:
	return run.rule.joined + (Kit.beat() * 10 if run.rule.joined < run.rule.posts.size() else 0)


func words(run) -> Array:
	var out := []
	for po: Dictionary in run.rule.posts:
		if po["joined"]:
			out.append(Kit.word(po["p"], "✓", "", -1.0, 12.6, Color("b9e08a")))
		elif float(po["prog"]) > 0.0:
			out.append(Kit.word(po["p"], "", "", float(po["prog"]), 9.5))
	return out


## The nearest one still to be won, while the governor waits for three.
func edges(run) -> Array:
	var r = run.rule
	if r.joined >= r.NEED:
		return []
	var best := Vector2.INF
	for po: Dictionary in r.posts:
		if not po["joined"] and (best == Vector2.INF or run.player.position.distance_to(po["p"]) < run.player.position.distance_to(best)):
			best = po["p"]
	return [{"p": best, "color": UI.GOLD}] if best != Vector2.INF else []


## What the picture leans to while nobody attacks (extras.gd look()): the same place as the arrow at the rim.
func look(run) -> Vector2:
	var to := edges(run)
	return to[0]["p"] if not to.is_empty() else Vector2.INF
