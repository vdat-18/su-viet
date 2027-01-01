extends RefCounted
## ep19b, the village behind its rampart: what src/game/rules/luy_thay.gd knows, seen in 3D. Four long mounds in the scene file
## lift the hero over the bank (the bandits cannot cross it); here stand the bank itself, its stakes, the watch posts, the three gates from whole to
## broken, the villagers who mend them, and how strong each still is.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const SIDE := PI * 0.5      # the bank runs from north to south
const TOP := 2.25           # metres: the bank; the mounds of the scene file lift the hero over it
const LEAF := "village_gate/%d"
const TOWER := 0.78

var _swing: Array = [0.0, 0.0, 0.0]


func cast(_run) -> Array:
	return ["village_gate/0", "village_gate/1", "village_gate/2", "village_gate/3", "villager/4", "villager/1", "flag/1"]


## Earth in steps, stakes of hard wood on the outer side as the books say of Luy Thay, a watch post of bamboo at every gate.
func still(run) -> Array:
	var r = run.rule
	var out := []
	var y := 0.0
	for g: float in r.gys + [run.WH + r.GAP * 0.5]:
		var end: float = g - r.GAP * 0.5
		var n := maxi(1, roundi((end - y) / 40.0))
		for i in n:
			var at := y + (end - y) * (i + 0.5) / n
			var long: float = (end - y) / n / 40.0
			out.append(_piece("wall/1", r.wx, at, Vector3(long, TOP / 4.1, 1.0), 0.0))
			out.append(_piece("wall/0", r.wx + 25.0, at, Vector3(long, 0.36, 0.8), 0.0))
		if y > 0.0:
			out.append(_tower(r.wx, y + 26.0))
		if end < run.WH - 1.0:
			out.append(_tower(r.wx, end - 26.0))
		y = g + r.GAP * 0.5
	return out


static func _tower(x: float, y: float) -> Array:
	return ["tower", 0, Transform3D(Basis(Vector3.UP, 0.12).scaled(Vector3.ONE * TOWER), Coords.to3(Vector2(x, y), TOP * 0.8)), Color.WHITE, 0.0, false, -1.0]


static func _piece(key: String, x: float, y: float, size: Vector3, up: float) -> Array:
	return [key.get_slice("/", 0), int(key.get_slice("/", 1)), Transform3D(Basis(Vector3.UP, -SIDE).scaled_local(size), Coords.to3(Vector2(x, y), up)), Color.WHITE, 0.0, false, 0.0]


static func state(r, i: int) -> int:
	return 2 if r.breached[i] else (0 if float(r.gstr[i]) > 0.5 else 1)


## Somebody is in the gate or pushes at it: it gives way.
static func _pushed(run, g: Vector2) -> bool:
	if absf(run.player.position.x - g.x) < 70.0 and absf(run.player.position.y - g.y) < 80.0:
		return true
	for e: Unit in run.enemies:
		if is_instance_valid(e) and absf(e.position.x - g.x) < 75.0 and absf(e.position.y - g.y) < 75.0:
			return true
	return false


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	var hero: Vector2 = run.player.position
	for i in r.gys.size():
		var g := Vector2(r.wx, r.gys[i])
		var st := state(r, i)
		_swing[i] = move_toward(float(_swing[i]), 1.0 if st == 2 or _pushed(run, g) else 0.0, delta * 2.2)
		for s: float in [-1.0, 1.0]:   # the two leaves open inwards, to the west
			var wide := (SIDE if s > 0.0 else -SIDE) * (1.0 + 0.86 * float(_swing[i]))
			v.put(LEAF % st, g + Vector2(0, s * 71.0), wide, 1.0, Color.WHITE, Color(0, 0, 0, 0.2))
			v.put("flag/1", g + Vector2(4, s * (r.GAP * 0.5 + 26.0)), 0.0, 0.62, [Color("5d9a54"), UI.GOLD, Color("b8321f")][st], Color(0, 0, 0, 0.5 + 0.2 * s), 8.0)
		if st == 2:
			v.put("village_gate/3", g + Vector2(-14, 0), 0.2 * i, 1.0)
		var mending: bool = hero.distance_to(g) < r.MEND_R and float(r.gstr[i]) < 1.0
		for s: float in [-1.0, 1.0]:   # two of the village at every gate, inside; they lend a hand when he does
			var beat := 0.0 if calm else fposmod(r._t * (1.3 if mending else 0.3) + s * 0.25, 1.0)
			v.put("villager/4" if s > 0.0 else "villager/1", g + Vector2(-62.0, s * 96.0), -SIDE, 2.3, Color.WHITE, Color(beat, 4.0 + beat * 0.9 if mending and not calm else 0.0, 0.0, 0.5 + 0.2 * s))


func marks(c: Node2D, run) -> void:
	var r = run.rule
	for i in r.gys.size():
		var g := Vector2(r.wx, r.gys[i])
		var s := float(r.gstr[i])
		var near: bool = run.player.position.distance_to(g) < r.MEND_R
		var tone: Color = [UI.JADE_LIGHT, UI.GOLD, UI.RED][state(r, i)]
		if near or s < 0.95:
			Kit.ring(c, g, r.MEND_R, s, tone, near)
		else:
			DrawKit.circle_line(c, g, r.MEND_R, Color(tone, 0.35), 4.0, 40)
		if int(r.waiting[i]) > 0:   # where they press: strokes towards the gate, more for more of them
			for j in mini(int(r.waiting[i]), 5):
				var y: float = g.y + (j - 2) * 24.0
				var x: float = g.x + r.WAIT_DIST * 0.55
				DrawKit.line(c, Vector2(x + 34.0, y), Vector2(x, y), Color(UI.RED, 0.75), 6.0)
				DrawKit.tri_q(c, Vector2(x - 16.0, y), Vector2(x + 4.0, y - 10.0), Vector2(x + 4.0, y + 10.0), Color(UI.RED, 0.75))


func key(_run) -> int:
	return Kit.beat(10)


func words(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.gys.size():
		var s := float(r.gstr[i])
		var st := state(r, i)
		out.append(Kit.word(Vector2(r.wx, r.gys[i] - r.GAP * 0.3), r._s("lt_rule_hud_breach") if st == 2 else "%d%%" % roundi(s * 100.0), "", s, 6.5, [UI.PAPER, UI.GOLD_LIGHT, Color("ff9a7a")][st]))
	return out


func edges(run) -> Array:
	var r = run.rule
	var out := []
	for i in r.gys.size():
		if state(r, i) > 0:
			out.append({"p": Vector2(r.wx, r.gys[i]), "color": UI.RED if state(r, i) == 2 else UI.GOLD})
	return out
