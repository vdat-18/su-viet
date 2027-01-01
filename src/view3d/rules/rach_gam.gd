extends RefCounted
## ep20 Rạch Gầm – Xoài Mút in 3D; the worked example of docs/ui/18-ban-3d.md, "Viết một cảnh". Draws what src/game/rules/rach_gam.gd
## knows and changes nothing of it: two creek mouths with our boats waiting in them, a lookout that gives the signal, the
## ends of the stretch, the wings that row out, fire on the boats they hit.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const WING := "light_boat/9"
const CREW := "soldier_dai/0"
const ROWING := 2.0   # toon.gdshader: action 2 + progress


func cast(_run) -> Array:
	return [WING, CREW, "flag/0"]


## The two mouths, tongues of mud and reeds out into the river, and the lookout's post on the bank above its ring.
func still(run) -> Array:
	var r = run.rule
	var out := []
	for g: Vector2 in [r._gate_a(), r._gate_b()]:
		var north: bool = g == r._gate_a()
		out.append(["jetty", 1, Transform3D(Basis(Vector3.UP, PI if north else 0.0), Coords.to3(g + Vector2(0, 26 if north else -26), -0.1)), Color.WHITE, 0.0, false, -1.0])
	out.append(["tower", 0, Transform3D(Basis(Vector3.UP, 0.15), Coords.to3(Vector2(r._ring().x - 20.0, run._bank_top() - 34.0), 2.2)), Color.WHITE, 0.0, false, 0.0])
	return out


## Battle positions are the rule's own: never a second copy of the numbers here.
func step(v, run, _delta: float, calm: bool) -> void:
	var r = run.rule
	var ready: bool = r.in_count >= r.MIN_IN and r.meter >= r.READY
	Kit.flag(v, r._ring() - Vector2(0, r.RING_R * 0.8), 1.0 if r.sprung else (0.5 if ready else 0.0))
	var beat := 0.0 if calm else fposmod(r._t * 0.9, 1.0)
	if not r.sprung:       # they wait in the two mouths, bows to the river
		for g: Vector2 in [r._gate_a(), r._gate_b()]:
			var out := PI if g == r._gate_a() else 0.0
			for j in 2:
				_boat(v, g + Vector2((j * 2 - 1) * 15.0, 30.0 if out == PI else -30.0), out, 0.0, beat)
	elif r.spring_t < r.TRAVEL + 3.0:
		var k: float = clampf(r.spring_t / r.TRAVEL, 0.0, 1.0)
		for w: Dictionary in r.wings:
			var way: Vector2 = ((w["to"] as Vector2) - (w["from"] as Vector2)).normalized()
			var p: Vector2 = (w["from"] as Vector2).lerp(w["to"], k)
			for j: int in [-1, 0, 1]:
				_boat(v, p + way.orthogonal() * j * 46.0 - way * absf(j) * 30.0, Coords.yaw(way.angle()), ROWING + (0.5 if k < 1.0 else 0.0), beat)
	for b: Dictionary in r.burning.values():
		if is_instance_valid(b["u"]):
			v.flame((b["u"] as Unit).position, 1.4, 1.6)


func _boat(v, p: Vector2, turn: float, act: float, beat: float) -> void:
	v.put(WING, p, turn, 0.9, Color.WHITE, Color(beat, act, 0.0, 0.3))
	v.put(CREW, p, turn, 1.5, Color.WHITE, Color(beat, act, 0.0, 0.6), 0.7)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	var top: float = run._bank_top()
	for x: float in [r._x0(), r._x1()]:
		DrawKit.dashed(c, Vector2(x, top), Vector2(x, run._bank_bot()), Color(UI.GOLD, 0.6), 5.0, 18.0)
	var ready: bool = not r.sprung and r.in_count >= r.MIN_IN and r.meter >= r.READY
	Kit.ring(c, r._ring(), r.RING_R, -1.0 if r.sprung else r.ring_prog, UI.JADE if ready else (Color(UI.GOLD, 0.4) if r.sprung else UI.GOLD), ready)
	for s: Dictionary in r.splashes:
		var a := float(s["age"]) / 0.6
		DrawKit.circle_line(c, s["p"], 30.0 + 60.0 * a, Color(UI.RED if s["ram"] else Color("f08a24"), 1.0 - a), 5.0, 28)


func key(run) -> int:
	return Kit.beat() if run.rule.ring_prog > 0.0 or run.rule.in_count > 0 or not run.rule.splashes.is_empty() else 0


func words(run) -> Array:
	var r = run.rule
	var out: Array = [Kit.word(r._ring(), r._s("rg_lookout"), "✓" if r.sprung else "", -1.0 if r.sprung else clampf(r.meter / r.READY, 0.0, 1.0), 1.0)]
	if not r.sprung:
		out.append(Kit.word(r._gate_a() + Vector2(0, 30), r._s("rg_gate_a"), "", -1.0, 3.0, UI.PAPER))
		out.append(Kit.word(r._gate_b() - Vector2(0, 30), r._s("rg_gate_b"), "", -1.0, 5.0, UI.PAPER))
	return out


## Only while it is worth going there.
func edges(run) -> Array:
	var r = run.rule
	return [{"p": r._ring(), "color": UI.GREEN}] if not r.sprung and r.in_count >= r.MIN_IN and r.meter >= r.READY else []
