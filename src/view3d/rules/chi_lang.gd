extends RefCounted
## ep18 Chi Lăng 1427 in 3D: reads src/game/rules/chi_lang.gd. Our men crouch in the leaves at the edge of both woods; the Ming
## column comes down the road with its carts behind it; when its head reaches the red flag they rise and shoot.
## Sure: feigned flight, men in ambush, carts, horses and oxen taken (Toàn thư). Inferred: how they hid. The game's: the flag.

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const CROUCH := "soldier_dai/6"
const BOW := "soldier_dai/5"
const SPEAR := "soldier_dai/4"
const TALL := 2.55          # as large as our other soldiers (scenes.gd TALL)
const CART_PACE := 88.0     # the slowest of the column
const AIM := 3.0            # toon.gdshader, INSTANCE_CUSTOM.y
const STRIKE := 4.0

var _cart := Vector2.INF    # where the first cart is; it stays where the column was caught
var _tail := 0.0            # how far behind their last man it goes
var _waited := false
var _up := 0.0              # 0 hidden .. 1 on their feet


func cast(_run) -> Array:
	return [CROUCH, BOW, SPEAR, "flag/0", "projectile/0", "cart/0", "horse/2"]


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	var before: bool = r.state in ["wait", "march"]
	if _waited and r.state == "sprung":      # the hero may stand far off in the mist: show him what he waited for
		v._push_in(r._w(r.TRAP) + Vector2(150.0, 0.0), 3.2, 1.0, 7.0, 0.62)
	_waited = before
	v.put("flag/0", r._w(r.TRAP), 0.0, 1.35, Color("ff5a40"), Color(0, 0, 0, 0.2))
	_up = move_toward(_up, 0.0 if before else 1.0, delta * 3.0)
	var t: float = 0.0 if calm else r._time
	for i in r.ambushers.size():
		var p: Vector2 = r.ambushers[i]
		var north: bool = i < 5
		var turn := PI if north else 0.0    # they look at the road
		var beat := fposmod(t * 0.35 + i * 0.37, 1.0)
		if _up < 0.5:
			v.put(CROUCH, p, turn, TALL * (1.0 - 0.25 * _up), Color.WHITE, Color(beat, 0.0, 0.0, i * 0.1))
			continue
		var act := 0.0
		if r.volley_t > 0.0 and not calm:
			var k := fposmod(t * 1.15 + i * 0.29, 1.0)
			act = AIM + k * 1.9 if k < 0.5 else STRIKE + lerpf(0.25, 0.98, (k - 0.5) * 2.0)
		var out := p + Vector2(0.0, 14.0 if north else -14.0)
		v.put(BOW if i % 5 != 2 else SPEAR, out, turn, TALL * (0.75 + 0.25 * _up), Color.WHITE, Color(beat, act, 0.0, i * 0.1))
	for sh: Dictionary in r.shots:
		var k := clampf(float(sh["t"]) / 0.3, 0.0, 1.0)
		var a: Vector2 = sh["a"]
		var b: Vector2 = sh["b"]
		v.put("projectile/0", a.lerp(b, k), Coords.yaw((b - a).angle()), 1.0, Color.WHITE, Color(0, 0, 0, 0), 2.6 + 3.0 * sin(k * PI) - 1.0 * k)
	_carts(v, run, r, delta, calm)


## The supplies of the column: they follow its last squad, and stand on the road once the ambush has sprung.
func _carts(v, run, r, delta: float, calm: bool) -> void:
	var road: Vector2 = r._w(r.ENTRY)
	if r.state == "wait":
		_cart = Vector2(run.WW + 160.0, road.y)
		return
	if _cart == Vector2.INF:
		return
	var moving := false
	if r.state == "march":
		var last := 0.0
		for e: Unit in run.enemies:
			if is_instance_valid(e) and not r._alerted(e):
				last = maxf(last, e.position.x)
		if last > 0.0 and _cart.x > last + 120.0:
			_cart.x -= CART_PACE * delta
			moving = true
	elif r.state == "early" and _cart.x > r.PASS_X * run.WW and _cart.x < run.WW + 200.0:   # they get away with the rest
		_cart.x += CART_PACE * 1.5 * delta
		moving = true
	var away: bool = r.state == "early" and moving
	for i in 3:
		var p := Vector2(_cart.x + 82.0 * i, _cart.y)
		if p.x > run.WW + 140.0:
			continue
		p.y = _road(r, run, p.x) + (12.0 if i % 2 == 0 else -14.0)
		var beat := 0.0 if calm else fposmod(p.x * 0.012 + i * 0.3, 1.0)
		var act := 1.0 if moving else 0.0
		var turn := Coords.yaw(0.0 if away else PI)
		if i == 1:
			v.put("horse/2", p, turn, 2.3, Color.WHITE, Color(beat, act, 0.0, 0.4))
		else:
			v.put("cart/0", p, turn, 1.0, Color.WHITE, Color(beat, act, 0.0, 0.1 + 0.4 * i))


static func _road(r, run, x: float) -> float:
	var f: float = x / run.WW
	for i in r.ROAD.size() - 1:
		if f <= r.ROAD[i].x and f >= r.ROAD[i + 1].x:
			return lerpf(r.ROAD[i].y, r.ROAD[i + 1].y, (r.ROAD[i].x - f) / (r.ROAD[i].x - r.ROAD[i + 1].x)) * run.WH
	return r.ROAD[0].y * run.WH


func marks(c: Node2D, run) -> void:
	var r = run.rule
	var before: bool = r.state in ["wait", "march"]
	var at: Vector2 = r._w(r.TRAP)
	var wide: float = r.TRAP_R * run.WH
	if before:   # where they will march
		var off := 0.0 if Kit.Access.reduce_motion() else fposmod(float(r._time) * 40.0, 120.0)
		for i in r.ROAD.size() - 1:
			var a: Vector2 = r._w(r.ROAD[i])
			var b: Vector2 = r._w(r.ROAD[i + 1])
			var d := (b - a).normalized()
			var n := d.orthogonal()
			var s := off
			while s < a.distance_to(b):
				var p := a + d * s
				var arrow := PackedVector2Array([p - d * 13.0 + n * 17.0, p + d * 9.0, p - d * 13.0 - n * 17.0])
				DrawKit.pline(c, arrow, Color(UI.INK, 0.35), 9.0)
				DrawKit.pline(c, arrow, Color(0.98, 0.93, 0.78, 0.85), 5.0)
				s += 120.0
		DrawKit.disc(c, at, wide, Color(UI.RED, 0.10))
	var turn := 0.0 if Kit.Access.reduce_motion() else float(r._time) * 0.3
	for i in range(0, 24, 2):
		var a0 := TAU * i / 24.0 + turn
		if before:
			DrawKit.arc(c, at, wide, a0, a0 + TAU / 24.0, 6, Color(UI.INK, 0.5), 9.0)
		DrawKit.arc(c, at, wide, a0, a0 + TAU / 24.0, 6, Color(Color("ff5a3c"), 1.0 if before else 0.35), 6.0)


func key(run) -> int:
	return Kit.beat(12) if run.rule.state in ["wait", "march"] else 0


func words(run) -> Array:
	var r = run.rule
	if not r.state in ["wait", "march"]:
		return []
	return [Kit.word(r._w(r.TRAP), r._s("chl_flag"), "", r.hud_ratio(), 15.2)]


func edges(run) -> Array:
	return [{"p": run.rule._w(run.rule.TRAP), "color": UI.RED}] if run.rule.state in ["wait", "march"] else []


## The flag where the ambush springs: the hero waits far from it, and with nobody near him the fight is there too.
func look(run) -> Vector2:
	return run.rule._w(run.rule.TRAP)
