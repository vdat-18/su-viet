extends RefCounted
@warning_ignore_start("integer_division")
## "Giao lien" (courier): pure, deterministic fixed-step stealth simulation. No scene tree, no RNG.
## One instance = one attempt at one level. Call setup(level) then step(dx, dy, mode) 20 times a second.
##
## Units: one tile = U (32) units; positions are integers (units), so a replay gives identical results.
## Tiles: '#' wall (house, rock, tree: blocks movement and sight), '.' ground, 'g' tall grass / rice
## (walkable; a player standing in it is only seen from very close), '~' water (blocks movement, not sight),
## 'S' start, 'G' goal. Player mode: 0 crouch (slow, silent, seen from less far), 1 walk, 2 run (loud).
## Guards walk a closed route of tiles, scan their head at each stop, and have a vision cone. A guard that
## sees the player stops and watches (suspicion rises); a guard that hears a noise or loses sight walks to
## the spot, looks around, then goes back to its route. Suspicion 100 = caught (the level is retried).
## All people and maps are fiction; the game numbers are game-only, not history.

const U := 32
const TPS := 20
const MAX_SUSP := 100
const SPEEDS: Array[int] = [2, 4, 8]        # units per tick: crouch, walk, run
const NOISE: Array[int] = [0, 32, 160]      # hearing radius (units) per mode
const EASY_RUN_NOISE := 112
const HALF := 8                             # half the player's body, units
const GRASS_SEE := 40                       # a player standing in grass is only seen within this many units
const NEAR := 36                            # within this distance the guard notices you whatever way it faces
const CROUCH_PCT := 60
const PEBBLE_RANGE := 192
const PEBBLE_HEAR := 160
const PEBBLE_CD := 20
const LOOK_TICKS := 60
const GUARD_SPEED := 2
const GUARD_FAST := 4
const TURN := 12
const WATCH_TURN := 20
const HEAR_CD := 30
const SCAN_PERIOD := 40

const PLAY := 0
const WON := 1
const CAUGHT := 2
const TIMEOUT := 3

const G_PATROL := 0
const G_WATCH := 1
const G_INVEST := 2
const G_LOOK := 3

var w := 0
var h := 0
var cells := PackedByteArray()
var start := Vector2i.ZERO
var goal := Vector2i.ZERO
var px := 0
var py := 0
var fdx := 1
var fdy := 0
var mode := 1
var moving := false
var tick := 0
var susp := 0
var peak := 0
var first_seen := -1
var state := PLAY
var pebbles := 0
var cd := 0
var limit := 0
var easy := false
var guards: Array = []
var noises: Array = []
var events: Array[String] = []
var thrown := 0
var _memo: Dictionary = {}


# ---------------------------------------------------------------- setup

func setup(level: Dictionary, p_easy: bool = false) -> void:
	easy = p_easy
	var rows: Array = level["map"]
	h = rows.size()
	w = str(rows[0]).length()
	cells.resize(w * h)
	for y in h:
		var row := str(rows[y])
		for x in w:
			var v := 0
			match row.substr(x, 1):
				"#":
					v = 1
				"g":
					v = 2
				"~":
					v = 3
				"S":
					start = Vector2i(x, y)
				"G":
					goal = Vector2i(x, y)
			cells[y * w + x] = v
	px = start.x * U + U / 2
	py = start.y * U + U / 2
	pebbles = int(level.get("pebbles", 0))
	limit = int(level.get("time", 60)) * TPS
	for gd: Dictionary in level.get("guards", []):
		guards.append(_make_guard(gd))


func _make_guard(gd: Dictionary) -> Dictionary:
	var route: Array = []
	for p: Array in gd["route"]:
		route.append(Vector2i(int(p[0]), int(p[1])))
	var first: Vector2i = route[0]
	var fov := int(gd.get("fov", 60))
	var rng := int(gd.get("range", 5)) * U
	if easy:
		fov = maxi(24, fov * 6 / 10)
		rng = rng * 85 / 100
	return {
		"x": first.x * U + U / 2, "y": first.y * U + U / 2, "ang": int(gd.get("face", 0)),
		"route": route, "ri": 1 % route.size(), "wait": int(gd.get("wait", 40)), "scan": int(gd.get("scan", 40)),
		"fov": fov, "range": rng, "st": G_PATROL, "path": [], "pi": 0, "wl": 0, "base": 0,
		"look": 0, "hcd": 0, "seen": first, "sees": false, "dist": 0, "pace": int(gd.get("pace", GUARD_SPEED)),
	}


func clone() -> RefCounted:
	var c = (get_script() as GDScript).new()
	c.w = w
	c.h = h
	c.cells = cells
	c.start = start
	c.goal = goal
	c.px = px
	c.py = py
	c.fdx = fdx
	c.fdy = fdy
	c.mode = mode
	c.moving = moving
	c.tick = tick
	c.susp = susp
	c.peak = peak
	c.first_seen = first_seen
	c.state = state
	c.pebbles = pebbles
	c.cd = cd
	c.limit = limit
	c.easy = easy
	c.thrown = thrown
	c._memo = _memo
	for g: Dictionary in guards:
		c.guards.append(g.duplicate())
	return c


# ---------------------------------------------------------------- grid helpers

func cell(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= w or y >= h:
		return 1
	return cells[y * w + x]


func walkable(x: int, y: int) -> bool:
	var c := cell(x, y)
	return c == 0 or c == 2


func player_tile() -> Vector2i:
	return Vector2i(px / U, py / U)


func in_grass() -> bool:
	return cell(px / U, py / U) == 2


func _blocked_at(x: int, y: int) -> bool:
	for sx in [-HALF, HALF - 1]:
		for sy in [-HALF, HALF - 1]:
			var c := cell((x + sx) / U if x + sx >= 0 else -1, (y + sy) / U if y + sy >= 0 else -1)
			if c == 1 or c == 3:
				return true
	return false


## Shortest 4-neighbour tile path (start excluded). Empty when the same tile or unreachable. Memoised.
func path(a: Vector2i, b: Vector2i) -> Array:
	var key := a.x | (a.y << 8) | (b.x << 16) | (b.y << 24)
	if _memo.has(key):
		return _memo[key]
	var out: Array = []
	if a != b:
		var prev: Dictionary = {a: a}
		var queue: Array[Vector2i] = [a]
		var qi := 0
		var found := false
		while qi < queue.size() and not found:
			var cur: Vector2i = queue[qi]
			qi += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var n := cur + d
				if prev.has(n) or not walkable(n.x, n.y):
					continue
				prev[n] = cur
				if n == b:
					found = true
					break
				queue.append(n)
		if found:
			var t := b
			while t != a:
				out.push_front(t)
				t = prev[t]
	_memo[key] = out
	return out


# ---------------------------------------------------------------- seeing and hearing

func _los(x0: int, y0: int, x1: int, y1: int) -> bool:
	var dx := x1 - x0
	var dy := y1 - y0
	var n := maxi(absi(dx), absi(dy)) / 8 + 1
	for i in range(1, n):
		var x := x0 + dx * i / n
		var y := y0 + dy * i / n
		if cell(x / U, y / U) == 1:
			return false
	return true


## How far (units) this guard sees the player at the moment, given what the player is doing.
func view_range(g: Dictionary) -> int:
	var r: int = g["range"]
	if mode == 0:
		r = r * CROUCH_PCT / 100
	if in_grass():
		r = mini(r, GRASS_SEE)
	return r


func sees(g: Dictionary) -> bool:
	var dx := px - int(g["x"])
	var dy := py - int(g["y"])
	var d2 := dx * dx + dy * dy
	var r := view_range(g)
	if d2 > r * r:
		return false
	if d2 > NEAR * NEAR:
		var bearing := int(round(rad_to_deg(atan2(float(dy), float(dx)))))
		var diff := absi(((bearing - int(g["ang"]) + 540) % 360) - 180)
		if diff * 2 > int(g["fov"]):
			return false
	return _los(int(g["x"]), int(g["y"]), px, py)


## Outline of a guard's vision cone, in tile units, cut short by walls. Used only for drawing.
func cone(g: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var gx := float(g["x"]) / U
	var gy := float(g["y"]) / U
	pts.append(Vector2(gx, gy))
	var fov: int = g["fov"]
	var a0: int = int(g["ang"]) - fov / 2
	var steps := maxi(4, fov / 6)
	var rr := float(g["range"]) / U
	for i in steps + 1:
		var a := deg_to_rad(float(a0) + float(fov) * i / steps)
		var dir := Vector2(cos(a), sin(a))
		var dist := 0.0
		while dist < rr:
			dist += 0.2
			var p := Vector2(gx, gy) + dir * dist
			if cell(int(floor(p.x)), int(floor(p.y))) == 1:
				dist -= 0.2
				break
		pts.append(Vector2(gx, gy) + dir * maxf(0.3, minf(dist, rr)))
	return pts


# ---------------------------------------------------------------- one tick

## dx, dy in -1..1 (the direction asked for); p_mode 0 crouch, 1 walk, 2 run.
func step(dx: int, dy: int, p_mode: int) -> void:
	if state != PLAY:
		return
	events.clear()
	mode = clampi(p_mode, 0, 2)
	moving = false
	dx = signi(dx)
	dy = signi(dy)
	if dx != 0 or dy != 0:
		fdx = dx
		fdy = dy
		moving = _move(dx, dy)
	var noise := 0
	if moving:
		noise = NOISE[mode]
		if easy and mode == 2:
			noise = EASY_RUN_NOISE
	if noise > 0 and tick % 6 == 0:
		noises.append({"x": px, "y": py, "r": noise, "age": 0})
	for g: Dictionary in guards:
		_update_guard(g, noise)
	_update_suspicion()
	cd = maxi(0, cd - 1)
	for i in range(noises.size() - 1, -1, -1):
		noises[i]["age"] = int(noises[i]["age"]) + 1
		if int(noises[i]["age"]) > 12:
			noises.remove_at(i)
	tick += 1
	if state != PLAY:
		return
	if player_tile() == goal:
		state = WON
		events.append("won")
	elif tick >= limit:
		state = TIMEOUT
		events.append("timeout")


func _move(dx: int, dy: int) -> bool:
	var s: int = SPEEDS[mode]
	if dx != 0 and dy != 0:
		s = (s * 3) >> 2
	var moved := false
	var nx := px + dx * s
	if not _blocked_at(nx, py):
		px = nx
		moved = true
	var ny := py + dy * s
	if not _blocked_at(px, ny):
		py = ny
		moved = true
	return moved


func _update_suspicion() -> void:
	var gain := 0
	for g: Dictionary in guards:
		if bool(g["sees"]):
			var d := int(g["dist"])
			var r: int = g["range"]
			var gn := 6
			if d > 2 * U:
				gn = 2 + 4 * maxi(0, r - d) / maxi(1, r)
			gain = maxi(gain, gn)
	if gain > 0:
		if easy:
			gain = maxi(1, gain * 7 / 10)
		if susp == 0:
			events.append("spot")
		susp = mini(MAX_SUSP, susp + gain)
		peak = maxi(peak, susp)
		if first_seen < 0:
			first_seen = tick
		if susp >= MAX_SUSP:
			state = CAUGHT
			events.append("caught")
	else:
		susp = maxi(0, susp - 1)


# ---------------------------------------------------------------- guards

func _tile_of(g: Dictionary) -> Vector2i:
	return Vector2i(int(g["x"]) / U, int(g["y"]) / U)


static func _norm(a: int) -> int:
	return ((a % 360) + 360) % 360


static func _turn(a: int, want: int, rate: int) -> int:
	var d := ((want - a + 540) % 360) - 180
	if absi(d) <= rate:
		return _norm(want)
	return _norm(a + signi(d) * rate)


func _investigate(g: Dictionary, t: Vector2i) -> void:
	g["st"] = G_INVEST
	g["path"] = path(_tile_of(g), t)
	g["pi"] = 0
	if (g["path"] as Array).is_empty():
		_start_look(g)


func _start_look(g: Dictionary) -> void:
	g["st"] = G_LOOK
	g["look"] = LOOK_TICKS
	g["base"] = g["ang"]


## Walk along g.path; returns the facing wanted (degrees) or -1 when it did not move.
func _walk(g: Dictionary, speed: int) -> int:
	var p: Array = g["path"]
	var pi: int = g["pi"]
	var left := speed
	var want := -1
	while left > 0 and pi < p.size():
		var t: Vector2i = p[pi]
		var dx := t.x * U + U / 2 - int(g["x"])
		var dy := t.y * U + U / 2 - int(g["y"])
		if dx != 0:
			var m := mini(left, absi(dx))
			g["x"] = int(g["x"]) + signi(dx) * m
			left -= m
			want = 0 if dx > 0 else 180
		elif dy != 0:
			var m2 := mini(left, absi(dy))
			g["y"] = int(g["y"]) + signi(dy) * m2
			left -= m2
			want = 90 if dy > 0 else 270
		if int(g["x"]) == t.x * U + U / 2 and int(g["y"]) == t.y * U + U / 2:
			pi += 1
	g["pi"] = pi
	return want


func _sweep(g: Dictionary, elapsed: int) -> int:
	var p := elapsed % SCAN_PERIOD
	var v := p if p < 10 else (20 - p if p < 30 else p - 40)
	return _norm(int(g["base"]) + int(g["scan"]) * v / 10)


func _update_guard(g: Dictionary, noise: int) -> void:
	g["hcd"] = maxi(0, int(g["hcd"]) - 1)
	var seen := sees(g)
	g["sees"] = seen
	if seen:
		var dx := px - int(g["x"])
		var dy := py - int(g["y"])
		g["dist"] = int(sqrt(float(dx * dx + dy * dy)))
		g["st"] = G_WATCH
		g["seen"] = player_tile()
		var bearing := int(round(rad_to_deg(atan2(float(dy), float(dx)))))
		g["ang"] = _turn(int(g["ang"]), bearing, WATCH_TURN)
		return
	if int(g["st"]) == G_WATCH:
		_investigate(g, g["seen"])
	elif noise > 0 and int(g["hcd"]) == 0:
		var gx := int(g["x"]) - px
		var gy := int(g["y"]) - py
		if gx * gx + gy * gy <= noise * noise:
			_investigate(g, player_tile())
			g["hcd"] = HEAR_CD
	match int(g["st"]):
		G_INVEST:
			var want := _walk(g, GUARD_FAST)
			if want >= 0:
				g["ang"] = _turn(int(g["ang"]), want, TURN)
			if int(g["pi"]) >= (g["path"] as Array).size():
				_start_look(g)
		G_LOOK:
			g["look"] = int(g["look"]) - 1
			g["ang"] = _sweep(g, LOOK_TICKS - int(g["look"]))
			if int(g["look"]) <= 0:
				g["st"] = G_PATROL
				var route: Array = g["route"]
				g["path"] = path(_tile_of(g), route[int(g["ri"])])
				g["pi"] = 0
				g["wl"] = 0
				g["ri"] = (int(g["ri"]) + 1) % route.size()
		_:
			_patrol(g)


func _patrol(g: Dictionary) -> void:
	var p: Array = g["path"]
	if int(g["pi"]) < p.size():
		var want := _walk(g, int(g["pace"]))
		if want >= 0:
			g["ang"] = _turn(int(g["ang"]), want, TURN)
		if int(g["pi"]) >= p.size():
			g["wl"] = g["wait"]
			g["base"] = g["ang"]
	elif int(g["wl"]) > 0:
		g["wl"] = int(g["wl"]) - 1
		g["ang"] = _sweep(g, int(g["wait"]) - int(g["wl"]))
	else:
		var route: Array = g["route"]
		var target: Vector2i = route[int(g["ri"])]
		g["ri"] = (int(g["ri"]) + 1) % route.size()
		g["path"] = path(_tile_of(g), target)
		g["pi"] = 0
		if (g["path"] as Array).is_empty():
			g["wl"] = g["wait"]
			g["base"] = g["ang"]


# ---------------------------------------------------------------- pebble

## Throw a pebble at tile (tx, ty). Guards within hearing go and look, unless they see the player right now.
func throw_at(tx: int, ty: int) -> bool:
	if state != PLAY or pebbles <= 0 or cd > 0 or cell(tx, ty) == 1:
		return false
	var dx := tx * U + U / 2 - px
	var dy := ty * U + U / 2 - py
	if dx * dx + dy * dy > PEBBLE_RANGE * PEBBLE_RANGE:
		return false
	pebbles -= 1
	thrown += 1
	cd = PEBBLE_CD
	events.append("throw")
	noises.append({"x": tx * U + U / 2, "y": ty * U + U / 2, "r": PEBBLE_HEAR, "age": 0, "pebble": true})
	for g: Dictionary in guards:
		if bool(g["sees"]) or int(g["st"]) == G_WATCH:
			continue
		var gx := int(g["x"]) - (tx * U + U / 2)
		var gy := int(g["y"]) - (ty * U + U / 2)
		if gx * gx + gy * gy <= PEBBLE_HEAR * PEBBLE_HEAR:
			_investigate(g, Vector2i(tx, ty))
			g["hcd"] = HEAR_CD
	return true


## Where a pebble thrown straight ahead lands: up to `dist` tiles in the facing direction, stopping at a wall.
func ahead_target(dist: int = 4) -> Vector2i:
	var t := player_tile()
	var best := t
	for i in range(1, dist + 1):
		var n := Vector2i(t.x + fdx * i, t.y + fdy * i)
		if cell(n.x, n.y) == 1:
			break
		best = n
	return best


# ---------------------------------------------------------------- results and scripts

## Stars: 1 = reached the goal, 2 = also (nearly) unseen, 3 = also within the par time.
static func stars_for(won: bool, p_peak: int, ticks: int, par_ticks: int) -> int:
	if not won:
		return 0
	var s := 1
	if p_peak <= 30:
		s += 1
		if ticks <= par_ticks:
			s += 1
	return s


func summary() -> Dictionary:
	return {"state": state, "ticks": tick, "peak": peak, "susp": susp, "first_seen": first_seen, "won": state == WON}


static func new_sim(level: Dictionary, p_easy: bool = false) -> RefCounted:
	var s = load("res://src/core/courier_logic.gd").new()
	s.setup(level, p_easy)
	return s


## Run a script and then stand still until the attempt ends. Script ops (arrays):
## [dx, dy, mode, ticks] = hold that input for that many ticks;  ["t", tx, ty] = throw a pebble.
static func run_script(level: Dictionary, script: Array, p_easy: bool = false) -> Dictionary:
	var s = new_sim(level, p_easy)
	for op: Array in script:
		if s.state != PLAY:
			break
		if op[0] is String:
			s.throw_at(int(op[1]), int(op[2]))
			continue
		for i in int(op[3]):
			s.step(int(op[0]), int(op[1]), int(op[2]))
			if s.state != PLAY:
				break
	while s.state == PLAY:
		s.step(0, 0, 1)
	return s.summary()


## The "walk straight to the goal" bot: shortest path, walking, ignoring every guard.
static func straight_script(level: Dictionary) -> Array:
	var s = new_sim(level, false)
	var tiles: Array = s.path(s.start, s.goal)
	var ops: Array = []
	var cur: Vector2i = s.start
	for t: Vector2i in tiles:
		_push_op(ops, [t.x - cur.x, t.y - cur.y, 1, 8])
		cur = t
	return ops


static func _push_op(ops: Array, op: Array) -> void:
	if not ops.is_empty():
		var last: Array = ops[ops.size() - 1]
		if not (last[0] is String) and last[0] == op[0] and last[1] == op[1] and last[2] == op[2]:
			last[3] = int(last[3]) + int(op[3])
			return
	ops.append(op)


## Search for a script that reaches the goal with suspicion never above 0 (the "unseen" solution).
## Macro steps from tile centre to tile centre: walk (8 ticks), crouch (16), wait (4), run (4, optional)
## and pebbles thrown at the level's "targets". Returns the merged script, or [] when none is found.
static func solve(level: Dictionary, p_easy: bool = false, allow_run: bool = false, horizon: int = -1) -> Array:
	var root = new_sim(level, p_easy)
	var targets: Array = level.get("targets", [])
	var frontier: Dictionary = {0: [[root, [], ""]]}
	var seen: Dictionary = {}
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	var t := 0
	var end_t: int = root.limit if horizon < 0 else mini(horizon, root.limit)
	while t <= end_t:
		if frontier.has(t):
			var list: Array = frontier[t]
			var i := 0
			while i < list.size():
				var node: Array = list[i]
				i += 1
				var sim = node[0]
				var ops: Array = node[1]
				var tl: String = node[2]
				# pebbles: zero-time action
				if sim.pebbles > 0 and sim.cd == 0:
					for tg: Array in targets:
						if tg.size() >= 4 and (int(tg[2]) != sim.player_tile().x or int(tg[3]) != sim.player_tile().y):
							continue
						var c = sim.clone()
						if c.throw_at(int(tg[0]), int(tg[1])):
							var o2 := ops.duplicate(true)
							o2.append(["t", int(tg[0]), int(tg[1])])
							var k2 := "%d,%d,%d,%s" % [c.px, c.py, t, tl + "|%d,%d" % [tg[0], tg[1]]]
							if not seen.has(k2):
								seen[k2] = true
								list.append([c, o2, tl + "|%d,%d" % [tg[0], tg[1]]])
				var options: Array = [[0, 0, 0, 4]]
				for d in dirs:
					var pt: Vector2i = sim.player_tile() + d
					if not sim.walkable(pt.x, pt.y):
						continue
					options.append([d.x, d.y, 1, 8])
					options.append([d.x, d.y, 0, 16])
					if allow_run:
						options.append([d.x, d.y, 2, 4])
				for opt: Array in options:
					var c = sim.clone()
					for k in int(opt[3]):
						c.step(int(opt[0]), int(opt[1]), int(opt[2]))
						if c.state != PLAY or c.peak > 0:
							break
					if c.peak > 0 or c.state == CAUGHT or c.state == TIMEOUT:
						continue
					var o3 := ops.duplicate(true)
					_push_op(o3, opt.duplicate())
					if c.state == WON:
						return o3
					var nt: int = t + int(opt[3])
					var key := "%d,%d,%d,%s" % [c.px, c.py, nt, tl]
					if seen.has(key):
						continue
					seen[key] = true
					if not frontier.has(nt):
						frontier[nt] = []
					frontier[nt].append([c, o3, tl])
			frontier.erase(t)
		t += 4
	return []
