extends RefCounted
## ep25 Điện Biên Phủ 1954 in 3D: the trench that grows towards hill A1 (src/game/rules/vay_lan.gd knows how far it is, nothing
## here changes it). Dug pieces with their sandbags, pegs and cord where the diggers go next, men with shovels at its head,
## planks over the Nậm Rốm, shells round the head, the hill with its bunker, porters with pack bicycles on the road. The
## silence at the end is smoke and a lowered flag: no hour is told, nobody waves on a roof (docs/research/3d-can-hien-dai.md).

const Kit := preload("res://src/view3d/rules_kit.gd")
const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const Shells := preload("res://src/view3d/shells.gd")
const PIECE := 40.0          # battle pixels of one model of trench
const HILL := Vector2(0, -74)   # the bunker stands behind the spot the garrison holds
const DIGGER := "soldier_vm/4"
const GREY := Color("77808a")   # the flag of the post: plain, of no state
const HIGH := 2.55           # soldiers 1.8 m -> 4.6 m, as everywhere on land
const STRIKE := 4.0
const WALK := 1.0
const LEAVE := 9.0

var shells := Shells.new()
var _bits: Array = []        # [from, to (pixels along the route), middle, turn, wet]
var _over := 0.0             # seconds since the post fell silent
var _seen := false
var _beat := 0.0


func cast(_run) -> Array:
	return ["trench/0", "trench/1", "bridge/0", DIGGER, "people_new/7", "people_new/0", "cart/2", "flag/0", "goods/4", Shells.SHELL]


func still(run) -> Array:
	var r = run.rule
	var at: Vector2 = r.a1 + HILL
	var out: Array = [["fort", 1, Transform3D(Basis(Vector3.UP, PI), Coords.to3(at)), Color.WHITE, 0.0, false, -1.0]]
	for q: Array in [[0.0, 86.0, 0.5], [34.0, -78.0, 2.2], [-30.0, -84.0, -0.4]]:   # sacks at the mouth of the trench
		out.append(["goods", 4, Transform3D(Basis(Vector3.UP, q[2]), Coords.to3(r.pts[0] + Vector2(q[0], q[1]))), Color.WHITE, 0.0, q[0] != 0.0, 0.0])
	return out


## The route never changes: its pieces are worked out once.
func _lay(r) -> void:
	var d := 0.0
	while d < r.total - 1.0:
		var wet: bool = r._wet_at(d)
		var to := minf(d + PIECE, r.total)
		if wet:          # the whole crossing is one footbridge
			while to < r.total and r._wet_at(to):
				to += r.WET_STEP
		else:
			var e: float = d
			while e < to and not r._wet_at(e):
				e += r.WET_STEP
			to = minf(maxf(e, d + r.WET_STEP), to)
		var a: Vector2 = r.point_at(d)
		var b: Vector2 = r.point_at(to)
		_bits.append([d, to, a, b, wet])
		d = to


func step(v, run, delta: float, calm: bool) -> void:
	var r = run.rule
	if _bits.is_empty():
		_lay(r)
	_beat = fposmod(_beat + delta * 0.8, 1.0)
	for i in _bits.size():
		var q: Array = _bits[i]
		var from: float = q[0]
		if from >= r.dug:
			if not r.done and not q[4] and from < r.dug + PIECE * 2.5:
				_piece(v, "trench/1", q[2], q[3], 1.0, PIECE)
			continue
		var k: float = clampf((r.dug - from) / (float(q[1]) - from), 0.12, 1.0)
		if q[4]:
			_piece(v, "bridge/0", q[2], q[3], k, 84.0)
		else:
			_piece(v, "trench/0", q[2], q[3], k, PIECE)
	_crew(v, r, calm)
	_porters(v, run, calm)
	shells.step(v, r, 1.5)
	_post(v, run, delta)


## A model that lies along X from `a` towards `b`, as far as `k` of the way.
func _piece(v, key: String, a: Vector2, b: Vector2, k: float, long: float) -> void:
	var way := b - a
	var mid := a + way * 0.5 * k
	var sx := maxf(way.length() * k / long, 0.15)
	v._batch(key).add(Transform3D(Basis(Vector3.UP, -way.angle()).scaled_local(Vector3(sx, 1.0, 1.0)), Coords.to3(mid, v.foot(mid))), Color.WHITE, Color(0, 0, 0, 0))


## Two with shovels at the head, faster while somebody helps them; one behind hands on the bags.
func _crew(v, r, calm: bool) -> void:
	if r.done:
		return
	var h: Vector2 = r.head()
	var way: Vector2 = (r.point_at(r.dug + 20.0) - r.point_at(r.dug - 20.0)).normalized()
	var side := way.orthogonal()
	var turn := Coords.yaw(way.angle())
	var pace := 2.0 if r.digging else 1.0
	for s: float in [-1.0, 1.0]:
		var k := fposmod(_beat * pace + 0.25 + 0.25 * s, 1.0)
		v.put(DIGGER, h + way * 24.0 + side * 15.0 * s, turn + 0.35 * s, HIGH, Color.WHITE, Color(0.2, STRIKE + (0.0 if calm else k * 0.98), 0.0, 0.3 + 0.2 * s))
		if not calm and k > 0.45 and k < 0.45 + 0.03 * pace:
			v.fx.dust(h + way * 40.0 + side * 15.0 * s, -way)
	var back: Vector2 = r.point_at(r.dug - 46.0)
	if r.dug > 90.0 and not r._river_at(back):
		v.put("people_new/7", back, turn + 2.2, HIGH, Color.WHITE, Color(_beat, 0.0, 0.0, 0.7))


## The supply came on bicycles and on foot: three of them, on the road into the valley, never among the fighters.
func _porters(v, run, calm: bool) -> void:
	for i in 3:
		var t: float = fposmod((0.35 if calm else run.time_total * 0.018) + i / 3.0, 1.0)
		var p: Vector2 = Vector2(lerpf(-90.0, run.WW * 0.15, t), run.WH * 0.55)
		var act := WALK if t < 0.8 else LEAVE + minf((t - 0.8) * 5.0, 0.98)
		if calm:
			act = 0.0
		var beat: float = fposmod(run.time_total * 0.7 + i * 0.3, 1.0)
		v.put("cart/2", p, -PI * 0.5, 1.25, Color.WHITE, Color(beat, act, 0.0, i * 0.2))
		v.put("people_new/0", p + Vector2(-22, 12), -PI * 0.5, HIGH, Color.WHITE, Color(beat, act, 0.0, i * 0.3))


## The flag over the bunker comes down and smoke stands over it once the post has fallen silent.
func _post(v, run, delta: float) -> void:
	var at: Vector2 = run.rule.a1 + HILL
	var b = run.boss
	if b != null and is_instance_valid(b) and b.hp > 0.0:
		_seen = true
	elif _seen:
		_over += delta
	if _over < 1.6:
		v.put("flag/0", at + Vector2(42, 24), 0.0, 0.95, GREY, Color(0, 0, 0, 0.2), 4.4 - _over * 3.0)
	if _over > 0.0 and fmod(_over, 0.35) < delta:
		v.smoke(at + Vector2(20.0 * sin(_over * 9.0), 0), 2.4, 6.0)


func marks(c: Node2D, run) -> void:
	var r = run.rule
	if not r.done:
		var d: float = r.dug + PIECE * 2.0
		while d < r.total:       # the way the trench will take
			var e := minf(d + 22.0, r.total)
			DrawKit.line(c, r.point_at(d), r.point_at(e), Color(UI.INK, 0.5), 10.0)
			DrawKit.line(c, r.point_at(d), r.point_at(e), Color(UI.GOLD, 0.9), 5.0)
			d += 42.0
		Kit.ring(c, r.head(), r.HEAD_R, -1.0, UI.JADE if r.digging else UI.GOLD)
	elif run.boss != null and is_instance_valid(run.boss) and run.boss.hp > 0.0 and not r.sally:
		Kit.ring(c, r.a1, 176.0, -1.0, Color(UI.GOLD, 0.8))
	shells.marks(c, r, r.SHELL_R, 1.5)


func key(run) -> int:
	var r = run.rule
	return Kit.beat() if not r.done or shells.busy(r) or run.boss != null else 0


func words(run) -> Array:
	var r = run.rule
	var out: Array = []
	if not r.done:
		out.append(Kit.word(r.point_at(r.dug + 24.0), r._s("rule_vay_lan_hud") % int(round(r.dug / r.total * 100.0)), "", r.dug / r.total, 7.5))
	if _over <= 0.0:
		out.append(Kit.word(r.a1 + HILL, Loc.pick(run.mode["boss"]["name"]), "", -1.0, 12.5, UI.PAPER))
	return out


## Where to go next: the head of the trench while it is being dug, then the hill.
func edges(run) -> Array:
	var r = run.rule
	if not r.done:
		return [{"p": r.head(), "color": UI.GOLD}]
	return [{"p": r.a1, "color": UI.RED}] if _over <= 0.0 else []
