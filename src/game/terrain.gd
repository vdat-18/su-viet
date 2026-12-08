extends Node2D
## Battlefield terrain for one level: forests and reeds to hide in, marsh that slows,
## roads the enemy follows, rocks / walls / palisades that block movement and arrows.
##
## run.gd calls setup() once. Area queries (speed_mul / cover / hidden) are O(1) lookups
## in a grid baked at setup; collisions (push_out / blocks) test only the few solids
## registered in the bucket under the point. Everything is drawn once in _draw();
## reeds sway in a small child layer redrawn ~12 times a second.
##
## Layouts: src/data/maps.json (fractions of the world size), else a preset generated
## deterministically from the episode id. Water levels keep the river open; tide and
## "line" levels get no solids at all.

const MAPS_PATH := "res://src/data/maps.json"
const CELL := 20.0          # area grid (speed / cover / hidden) and reachability check
const NAV := 40.0           # flow-field grid for path_dir()
const BUCKET := 160.0       # collision buckets
const N4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const N8 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const CLEAR := 21.0         # unit clearance used by the reachability check

const INK := Color("3b2416")
const MOSS := Color("5d7a3a")
const JADE := Color("3f7a5f")
const DEEP := Color("2f5233")
const LEAF := Color("7f9a45")
const OCHRE := Color("d9a12b")
const SAND := Color("ecd59a")
const TERRA := Color("b8562f")
const EARTH := Color("a86a3c")
const WOOD := Color("7a4a26")
const MARSH := Color("4f5a2e")
const WATER := Color("4f8f9a")
const SLATE := Color("7d8fa6")
const THATCH := Color("c7963f")
const REED := Color("a39a4a")
const GRASS := Color("6f8f3a")
const PLUME := Color("f1e4bc")

## per-zone effects. soft cover (forest/reeds/grass) and hiding are cancelled on a road.
const ZONE := {
	"forest": {"speed": 0.88, "cover": 0.45, "soft": true, "hidden": true},
	"reeds": {"speed": 0.85, "cover": 0.35, "soft": true, "hidden": true},
	"grass": {"speed": 0.95, "cover": 0.15, "soft": true, "hidden": true},
	"marsh": {"speed": 0.6, "cover": 0.0},
	"river": {"speed": 0.62, "cover": 0.0},
	"sandbar": {"speed": 0.75, "cover": 0.0},
	"stakes": {"speed": 0.62, "cover": 0.0},
	"trench": {"speed": 0.9, "cover": 0.6},
	"road": {"speed": 1.15, "cover": 0.0},
}
## solid lines: default half-thickness as a fraction of the world height
const WALLS := {"wall": 0.02, "palisade": 0.013, "rampart": 0.021}
const ROUND := {"rock": 0.035, "hut": 0.03, "tree": 0.04}
const DRAW_ORDER := ["river", "sandbar", "marsh", "road", "stakes", "trench", "grass", "reeds", "forest"]

var run
var world := Vector2(1280, 720)
var ep_id := ""
var is_land := true
var zones: Array = []      # {t, kind:"ell"/"line", c, rx, ry, pts, hw, box, seed}
var solids: Array = []     # {t, kind:0 circle / 1 capsule, a, b, r, box, seed}
var trees: Array = []      # forest crowns {p, r, c}
var clumps: Array = []     # reed / grass clumps {p, n, len, ph, reed}
var entries: Array = []
var start := Vector2.ZERO
var target_hint := Vector2.ZERO
var gw := 0
var gh := 0
var g_speed := PackedFloat32Array()
var g_cover := PackedFloat32Array()
var g_hidden := PackedByteArray()
var buckets := {}
var nav_w := 0
var nav_h := 0
var nav_block := PackedByteArray()
var flows := {}
var sway: Node2D
var icon: Node2D
var _rng := RandomNumberGenerator.new()


class Sway extends Node2D:
	## reeds and tall grass, gently swaying (cheap: two batched multiline calls)
	var terrain
	var t := 0.0
	var acc := 0.0

	func _process(delta: float) -> void:
		t += delta
		acc += delta
		if acc >= 0.08:
			acc = 0.0
			queue_redraw()

	func _draw() -> void:
		terrain.draw_clumps(self, t)


class Icon extends Node2D:
	## little leaf over the hero while in cover; a closed eye when hidden
	var terrain
	var state := -1

	func _process(_delta: float) -> void:
		var r = terrain.run
		if r == null or not is_instance_valid(r.get("player")):
			visible = false
			return
		var p: Node2D = r.get("player")
		var th: float = float(p.get("tex_h")) if p.get("tex_h") != null else 84.0
		position = p.position + Vector2(30.0, -th * 0.5 - 6.0)
		var s := 0
		if terrain.cover(p.position) > 0.05:
			s = 1
		if terrain.is_hidden(p.position):
			s = 2
		visible = s > 0
		if s != state:
			state = s
			queue_redraw()

	func _draw() -> void:
		if state <= 0:
			return
		var pts := PackedVector2Array()
		for i in 13:
			var a := PI * float(i) / 12.0
			pts.append(Vector2(cos(a) * 13.0, -sin(a) * 7.0).rotated(-0.6))
		for i in range(1, 12):
			var a := PI + PI * float(i) / 12.0
			pts.append(Vector2(cos(a) * 13.0, -sin(a) * 7.0).rotated(-0.6))
		draw_circle(Vector2.ZERO, 17.0, Color(0.96, 0.9, 0.74, 0.85))
		draw_colored_polygon(pts, Color("5d7a3a"))
		pts.append(pts[0])
		draw_polyline(pts, Color("3b2416"), 2.0)
		draw_line(Vector2(-10, 6), Vector2(10, -6), Color("3b2416"), 1.5)
		draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 24, Color("3b2416"), 2.0)
		if state == 2:
			var c := Vector2(20, 10)
			draw_circle(c, 10.0, Color(0.96, 0.9, 0.74, 0.9))
			draw_arc(c + Vector2(0, -3), 7.0, 0.3, PI - 0.3, 10, Color("3b2416"), 2.0)
			for k in 3:
				var a := 0.6 + k * 0.95
				var e := c + Vector2(0, -3) + Vector2.from_angle(a) * 7.0
				draw_line(e, e + Vector2.from_angle(a) * 3.5, Color("3b2416"), 1.5)


# ================================================================ public interface
func setup(run_node, ep: Dictionary, world_size: Vector2) -> void:
	run = run_node
	world = world_size
	ep_id = str(ep.get("id", ""))
	var mode: Dictionary = ep.get("mode", {})
	is_land = str(mode.get("terrain", "water")) == "land"
	var calm := str(mode.get("type", "waves")) == "tide_stakes" or str(mode.get("rule", "")) == "line"
	var defend := str(mode.get("objective", "boss")) == "defend"
	var era: Variant = ep.get("era", {})
	var modern := era is Dictionary and str((era as Dictionary).get("en", "")).contains("Modern")
	zones.clear()
	solids.clear()
	trees.clear()
	clumps.clear()
	entries.clear()
	flows.clear()
	buckets.clear()
	start = Vector2.ZERO
	target_hint = Vector2.ZERO
	_rng.seed = hash(ep_id)
	var layout: Dictionary = {}
	var maps := _load_maps()
	if maps.has(ep_id) and maps[ep_id] is Dictionary:
		layout = maps[ep_id]
	if (layout.get("features", []) as Array).is_empty():
		var preset := str(layout.get("preset", ""))
		if preset == "":
			preset = ("land_defend" if defend else "land_boss") if is_land else ("water_calm" if calm else "water")
		layout = _preset(preset, modern)
	for f in layout.get("features", []):
		if f is Dictionary:
			_feature(f)
	if is_land:
		for e in layout.get("entries", []):
			entries.append(_P(e))
		if layout.has("start"):
			start = _P(layout["start"])
		if layout.has("target"):
			target_hint = _P(layout["target"])
	else:
		_water_rules(calm)
	_ensure_reachable(defend)
	_bucket_solids()
	_bake()
	_build_nav()
	_scatter()
	_make_children()
	queue_redraw()


## Resolve a circle of radius r out of solid obstacles.
func push_out(p: Vector2, r: float) -> Vector2:
	if solids.is_empty():
		return p
	var q := p
	for it in 3:
		var arr: Variant = buckets.get(Vector2i(floori(q.x / BUCKET), floori(q.y / BUCKET)))
		if arr == null:
			return q
		var moved := false
		for i in arr:
			var s: Dictionary = solids[i]
			var a: Vector2 = s["a"]
			var c := a if int(s["kind"]) == 0 else Geometry2D.get_closest_point_to_segment(q, a, s["b"])
			var d := q - c
			var need: float = float(s["r"]) + r
			var l2 := d.length_squared()
			if l2 < need * need:
				var l := sqrt(l2)
				var n := d / l if l > 0.001 else Vector2.RIGHT.rotated(float(i))
				q = c + n * (need + 0.01)
				moved = true
		if not moved:
			break
	return q


## Movement multiplier: marsh / shallows / spikes slow, roads are quick.
func speed_mul(p: Vector2) -> float:
	if g_speed.is_empty():
		return 1.0
	return g_speed[_ci(p)]


## 0 .. 0.6: incoming arrow damage is multiplied by (1 - cover).
func cover(p: Vector2) -> float:
	if g_cover.is_empty():
		return 0.0
	return g_cover[_ci(p)]


## Inside forest / reeds / tall grass (and not on a road): far enemies lose sight of you.
func is_hidden(p: Vector2) -> bool:
	if g_hidden.is_empty():
		return false
	return g_hidden[_ci(p)] == 1


## A projectile at p hits a wall / rock / palisade / hut.
func blocks(p: Vector2) -> bool:
	if solids.is_empty():
		return false
	var arr: Variant = buckets.get(Vector2i(floori(p.x / BUCKET), floori(p.y / BUCKET)))
	if arr == null:
		return false
	for i in arr:
		var s: Dictionary = solids[i]
		var a: Vector2 = s["a"]
		var c := a if int(s["kind"]) == 0 else Geometry2D.get_closest_point_to_segment(p, a, s["b"])
		if p.distance_squared_to(c) < float(s["r"]) * float(s["r"]):
			return true
	return false


func entry_points() -> Array:
	return entries.duplicate()


func player_start() -> Vector2:
	return start


## Optional: where the defended object (run.target) fits this layout best; ZERO = keep default.
func target_start() -> Vector2:
	return target_hint


## Optional helper: true when nothing solid lies on the straight line a -> b.
func los(a: Vector2, b: Vector2) -> bool:
	if solids.is_empty():
		return true
	var d := a.distance_to(b)
	var n := int(d / 22.0)
	for i in range(1, n):
		if blocks(a.lerp(b, float(i) / float(n))):
			return false
	return true


## Optional helper for enemy steering: unit direction from `from` toward `to` that goes
## around walls through their gates (cached flow field on a 40 px grid). Direct line when clear.
func path_dir(from: Vector2, to: Vector2) -> Vector2:
	var direct := (to - from).normalized()
	if solids.is_empty() or nav_block.is_empty() or los(from, to):
		return direct
	var now := Time.get_ticks_msec()
	# reuse a field whose goal is close enough: the player moves, the field need not follow every step
	var f: Variant = null
	for k in flows:
		var fl: Dictionary = flows[k]
		if now - int(fl["t"]) < 1500 and (fl["g"] as Vector2).distance_to(to) < 110.0:
			f = fl
			break
	if f == null:
		if flows.size() > 5:
			var oldest = flows.keys()[0]
			for k in flows:
				if int(flows[k]["t"]) < int(flows[oldest]["t"]):
					oldest = k
			flows.erase(oldest)
		var gc := _nav_cell(to)
		f = {"t": now, "g": to, "d": _bfs(nav_block, nav_w, nav_h, gc.y * nav_w + gc.x, true)}
		flows[now * 1000 + gc.y * nav_w + gc.x] = f
	var dist: PackedInt32Array = f["d"]
	var fc := _nav_cell(from)
	var here := dist[fc.y * nav_w + fc.x]
	var best := here if here >= 0 else 1 << 30
	var bestp := Vector2.INF
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var x: int = fc.x + dx
			var y: int = fc.y + dy
			if x < 0 or y < 0 or x >= nav_w or y >= nav_h:
				continue
			var v := dist[y * nav_w + x]
			if v >= 0 and v < best:
				best = v
				bestp = Vector2((x + 0.5) * NAV, (y + 0.5) * NAV)
	if bestp == Vector2.INF:
		return direct
	return (bestp - from).normalized()


# ================================================================ layout parsing
func _load_maps() -> Dictionary:
	if not FileAccess.file_exists(MAPS_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MAPS_PATH))
	if parsed is Dictionary:
		return parsed
	push_warning("terrain: could not parse " + MAPS_PATH)
	return {}


func _P(a: Variant) -> Vector2:
	if a is Array and (a as Array).size() >= 2:
		return Vector2(float(a[0]) * world.x, float(a[1]) * world.y)
	return Vector2.ZERO


func _feature(f: Dictionary) -> void:
	var t := str(f.get("type", ""))
	if ZONE.has(t):
		_add_zone(t, f)
	elif ROUND.has(t):
		_add_round(t, Vector2(float(f.get("x", 0.5)) * world.x, float(f.get("y", 0.5)) * world.y), float(f.get("r", ROUND[t])) * world.y)
	elif t == "rocks":
		var c := Vector2(float(f.get("x", 0.5)) * world.x, float(f.get("y", 0.5)) * world.y)
		var rx := float(f.get("w", 0.1)) * world.x * 0.5
		var ry := float(f.get("h", 0.1)) * world.y * 0.5
		for i in int(f.get("n", 4)):
			var a := _rng.randf() * TAU
			var k := sqrt(_rng.randf())
			_add_round("rock", c + Vector2(cos(a) * rx * k, sin(a) * ry * k), _rng.randf_range(0.022, 0.038) * world.y)
	elif WALLS.has(t):
		_add_wall(t, f)
	else:
		push_warning("terrain: unknown feature type '%s' in %s" % [t, ep_id])


func _add_round(t: String, p: Vector2, r: float) -> void:
	solids.append({"t": t, "kind": 0, "a": p, "b": p, "r": r, "box": Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), "seed": _rng.randi()})


func _add_cap(t: String, a: Vector2, b: Vector2, r: float) -> void:
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(r)
	solids.append({"t": t, "kind": 1, "a": a, "b": b, "r": r, "box": box, "seed": _rng.randi()})


func _add_wall(t: String, f: Dictionary) -> void:
	var r := float(f.get("t", WALLS[t])) * world.y
	if f.has("pts"):
		var pts: Array = f["pts"]
		for i in range(pts.size() - 1):
			_add_cap(t, _P(pts[i]), _P(pts[i + 1]), r)
	elif f.has("arc"):
		var a: Array = f["arc"]
		var c := Vector2(float(a[0]) * world.x, float(a[1]) * world.y)
		var rad := Vector2(float(a[2]) * world.x, float(a[3]) * world.y)
		var a0 := float(a[4])
		var a1 := float(a[5])
		var gaps: Array = f.get("gaps", [])
		var n := maxi(2, int(ceil((a1 - a0) / 10.0)))
		var step := (a1 - a0) / float(n)
		for i in n:
			var s0 := a0 + step * i
			var s1 := s0 + step
			var open := false
			for g in gaps:
				var g0 := fposmod(float(g[0]), 360.0)
				var g1 := g0 + (float(g[1]) - float(g[0]))
				for m in [fposmod((s0 + s1) * 0.5, 360.0), fposmod((s0 + s1) * 0.5, 360.0) + 360.0]:
					if m > g0 and m < g1:
						open = true
			if open:
				continue
			var p0 := c + Vector2(cos(deg_to_rad(s0)) * rad.x, sin(deg_to_rad(s0)) * rad.y)
			var p1 := c + Vector2(cos(deg_to_rad(s1)) * rad.x, sin(deg_to_rad(s1)) * rad.y)
			_add_cap(t, p0, p1, r)
	else:
		var c := Vector2(float(f.get("x", 0.5)) * world.x, float(f.get("y", 0.5)) * world.y)
		var sz := Vector2(float(f.get("w", 0.1)) * world.x, float(f.get("h", 0.03)) * world.y)
		if sz.x >= sz.y:
			r = sz.y * 0.5
			_add_cap(t, c - Vector2(sz.x * 0.5 - r, 0), c + Vector2(sz.x * 0.5 - r, 0), r)
		else:
			r = sz.x * 0.5
			_add_cap(t, c - Vector2(0, sz.y * 0.5 - r), c + Vector2(0, sz.y * 0.5 - r), r)


func _add_zone(t: String, f: Dictionary) -> void:
	var z := {"t": t, "seed": _rng.randi()}
	if f.has("pts"):
		var raw := PackedVector2Array()
		for p in f["pts"]:
			raw.append(_P(p))
		var pts := _smooth(raw) if t != "trench" else _resample(raw, 24.0)
		var hw := float(f.get("w", 0.07 if t != "river" else 0.1)) * world.y * 0.5
		z["kind"] = "line"
		z["pts"] = pts
		z["hw"] = hw
		var box := Rect2(pts[0], Vector2.ZERO)
		for p in pts:
			box = box.expand(p)
		z["box"] = box.grow(hw)
	else:
		var c := Vector2(float(f.get("x", 0.5)) * world.x, float(f.get("y", 0.5)) * world.y)
		var rx: float
		var ry: float
		if f.has("r"):
			rx = float(f["r"]) * world.y
			ry = rx
		else:
			rx = float(f.get("w", 0.1)) * world.x * 0.5
			ry = float(f.get("h", 0.1)) * world.y * 0.5
		z["kind"] = "ell"
		z["c"] = c
		z["rx"] = rx
		z["ry"] = ry
		z["box"] = Rect2(c - Vector2(rx, ry), Vector2(rx, ry) * 2.0)
	zones.append(z)


func _smooth(raw: PackedVector2Array) -> PackedVector2Array:
	if raw.size() < 3:
		return _resample(raw, 24.0)
	var out := PackedVector2Array()
	for i in range(raw.size() - 1):
		var p0 := raw[maxi(i - 1, 0)]
		var p1 := raw[i]
		var p2 := raw[i + 1]
		var p3 := raw[mini(i + 2, raw.size() - 1)]
		var n := maxi(2, int(p1.distance_to(p2) / 24.0))
		for k in n:
			var t := float(k) / float(n)
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(raw[raw.size() - 1])
	return out


func _resample(raw: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(raw.size() - 1):
		var n := maxi(1, int(raw[i].distance_to(raw[i + 1]) / step))
		for k in n:
			out.append(raw[i].lerp(raw[i + 1], float(k) / float(n)))
	if raw.size() > 0:
		out.append(raw[raw.size() - 1])
	return out


func _zone_has(z: Dictionary, p: Vector2) -> bool:
	if not (z["box"] as Rect2).has_point(p):
		return false
	if z["kind"] == "ell":
		var d: Vector2 = p - z["c"]
		var rx: float = z["rx"]
		var ry: float = z["ry"]
		return (d.x * d.x) / (rx * rx) + (d.y * d.y) / (ry * ry) <= 1.0
	return _dist_line(p, z["pts"]) <= float(z["hw"])


func _dist_line(p: Vector2, pts: PackedVector2Array) -> float:
	var best := 1e9
	for i in range(pts.size() - 1):
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])))
	return best


func _solid_dist(s: Dictionary, p: Vector2) -> float:
	var a: Vector2 = s["a"]
	var c := a if int(s["kind"]) == 0 else Geometry2D.get_closest_point_to_segment(p, a, s["b"])
	return p.distance_to(c) - float(s["r"])


# ================================================================ presets
func _preset(name: String, modern: bool) -> Dictionary:
	match name:
		"water":
			return _preset_water(false)
		"water_calm":
			return _preset_water(true)
		"land_defend":
			return _preset_land(true, modern)
		_:
			return _preset_land(false, modern)


func _poly_y(pts: Array, x: float) -> float:
	for i in range(pts.size() - 1):
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		if (x <= float(a[0]) and x >= float(b[0])) or (x >= float(a[0]) and x <= float(b[0])):
			var dx := float(b[0]) - float(a[0])
			var k := 0.0 if absf(dx) < 0.0001 else (x - float(a[0])) / dx
			return lerpf(float(a[1]), float(b[1]), k)
	return 0.5


func _preset_land(defend: bool, modern: bool) -> Dictionary:
	var R := _rng
	var f: Array = []
	var rocks: Array = []
	# a road the enemy column follows, from the right edge across the field
	var ey := R.randf_range(0.34, 0.66)
	var pts: Array = [[1.0, ey]]
	var y := ey
	var x := 0.8
	while x > 0.05:
		y = clampf(lerpf(y, 0.5, 0.3) + R.randf_range(-0.07, 0.07), 0.24, 0.76)
		pts.append([x, y])
		x -= 0.2
	pts.append([0.0, y])
	f.append({"type": "road", "pts": pts, "w": 0.07})
	# chokepoint: two rock ridges astride the road with a 170-210 px gap
	var cx := R.randf_range(0.52, 0.64)
	var cy := _poly_y(pts, cx)
	var gap := R.randf_range(170.0, 210.0) / world.y
	for side in [-1.0, 1.0]:
		var edge: float = cy + side * gap * 0.5
		var n := R.randi_range(3, 4)
		for i in n:
			var r := R.randf_range(0.032, 0.042)
			var ry: float = edge + side * r
			if ry < 0.07 or ry > 0.93:
				break
			var rx := cx + (R.randf_range(-0.012, 0.012) if i > 0 else 0.0)
			f.append({"type": "rock", "x": rx, "y": ry, "r": r})
			rocks.append(Vector2(rx, ry))
			edge = ry + side * r * 0.7
	# forest edge beside the road: the ambush spot
	var fs := -1.0 if R.randf() < 0.5 else 1.0
	var fx := R.randf_range(0.3, 0.42)
	var fy := clampf(_poly_y(pts, fx) + fs * R.randf_range(0.2, 0.24), 0.16, 0.84)
	f.append({"type": "forest", "x": fx, "y": fy, "w": 0.2, "h": 0.2})
	var fx2 := R.randf_range(0.78, 0.88)
	f.append({"type": "forest", "x": fx2, "y": clampf(_poly_y(pts, fx2) - fs * 0.27, 0.14, 0.86), "w": 0.14, "h": 0.18})
	# marsh on the other side of the road
	var mx := R.randf_range(0.4, 0.5)
	f.append({"type": "marsh", "x": mx, "y": clampf(_poly_y(pts, mx) - fs * 0.24, 0.15, 0.85), "w": 0.15, "h": 0.15})
	# tall grass near the start
	f.append({"type": "grass", "x": R.randf_range(0.2, 0.28), "y": 0.5 + fs * 0.25, "w": 0.11, "h": 0.13})
	# a couple of loose rocks away from the road and the start
	var tries := 0
	var placed := 0
	while placed < 3 and tries < 40:
		tries += 1
		var p := Vector2(R.randf_range(0.26, 0.92), R.randf_range(0.12, 0.88))
		if absf(p.y - _poly_y(pts, p.x)) < 0.1 or p.x < 0.3 and absf(p.y - 0.5) < 0.2:
			continue
		var ok := true
		for q in rocks:
			if absf((q as Vector2).x - p.x) < 0.08 and absf((q as Vector2).y - p.y) < 0.14:
				ok = false
		if absf(p.x - fx) < 0.12 and absf(p.y - fy) < 0.12:
			ok = false
		if not ok:
			continue
		f.append({"type": "rock", "x": p.x, "y": p.y, "r": R.randf_range(0.028, 0.04)})
		rocks.append(p)
		placed += 1
	var entry_extra := [R.randf_range(0.62, 0.85), 0.04 if fs > 0.0 else 0.96]
	var out := {"features": f, "entries": [[0.98, ey], entry_extra]}
	if defend:
		# a defence line with three gaps in front of the defended object (left middle)
		if modern:
			for seg in [[-62, -30], [-18, 18], [30, 62]]:
				var tp: Array = []
				for a in range(int(seg[0]), int(seg[1]) + 1, 8):
					tp.append([0.06 + 0.22 * cos(deg_to_rad(a)), 0.5 + 0.3 * sin(deg_to_rad(a))])
				f.append({"type": "trench", "pts": tp, "w": 0.045})
		else:
			f.append({"type": "palisade", "arc": [0.06, 0.5, 0.22, 0.3, -66, 66], "gaps": [[-40, -24], [-8, 8], [24, 40]]})
		for h in [[0.08, 0.3], [0.145, 0.36], [0.08, 0.7], [0.145, 0.64]]:
			if R.randf() < 0.8:
				f.append({"type": "hut", "x": h[0], "y": h[1], "r": 0.028})
		out["start"] = [0.22, 0.5]
	else:
		out["start"] = [0.13, 0.5]
	return out


func _preset_water(calm: bool) -> Dictionary:
	var R := _rng
	var f: Array = []
	for row in [0.135, 0.865]:
		var x := R.randf_range(0.04, 0.16)
		while x < 0.92:
			var w := R.randf_range(0.1, 0.18)
			f.append({"type": "reeds", "x": x + w * 0.5, "y": float(row) + R.randf_range(-0.01, 0.01), "w": w, "h": 0.08})
			x += w + R.randf_range(0.12, 0.28)
	if not calm:
		for i in 2:
			var top := R.randf() < 0.5
			f.append({"type": "sandbar", "x": R.randf_range(0.3, 0.85), "y": 0.19 if top else 0.81, "w": R.randf_range(0.1, 0.15), "h": 0.05})
		for i in 3:
			var top := i % 2 == 0
			f.append({"type": "rock", "x": R.randf_range(0.25, 0.9), "y": (0.185 if top else 0.815) + R.randf_range(-0.01, 0.01), "r": 0.028})
	return {"features": f}


## water levels: nothing solid in the middle of the river; tide / line levels get no solids at all
func _water_rules(calm: bool) -> void:
	var s := world.y / 720.0
	var lo := (82.0 + 120.0) * s
	var hi := (638.0 - 120.0) * s
	if calm:
		solids.clear()
		zones = zones.filter(func(z): return z["t"] == "reeds")
		return
	solids = solids.filter(func(o): return (o["box"] as Rect2).end.y < lo or (o["box"] as Rect2).position.y > hi)
	zones = zones.filter(func(z): return z["t"] in ["reeds", "sandbar", "grass"] and ((z["box"] as Rect2).get_center().y < lo or (z["box"] as Rect2).get_center().y > hi))


# ================================================================ reachability
func _margins() -> Rect2:
	if is_land:
		return Rect2(30.0, 40.0, world.x - 60.0, world.y - 80.0)
	var s := world.y / 720.0
	return Rect2(30.0, 82.0 * s + 6.0, world.x - 60.0, (638.0 - 82.0) * s - 12.0)


func _key_points(defend: bool) -> Array:
	var keys: Array = []
	keys.append(start if start != Vector2.ZERO else Vector2(300.0 / 1280.0 * world.x, world.y * 0.5))
	if is_land:
		for e in entries:
			keys.append(e)
		if entries.is_empty():
			keys.append(Vector2(world.x - 60.0, world.y * 0.5))
		if defend:
			keys.append(Vector2(150.0 / 1280.0 * world.x, world.y * 0.5))
		if target_hint != Vector2.ZERO:
			keys.append(target_hint)
		if run != null and run.get("target") != null and is_instance_valid(run.get("target")):
			keys.append((run.get("target") as Node2D).position)
	else:
		keys.append(Vector2(world.x - 60.0, world.y * 0.5))
	var m := _margins()
	for i in keys.size():
		keys[i] = (keys[i] as Vector2).clamp(m.position, m.end)
	return keys


func _block_grid(cell: float, clear: float) -> PackedByteArray:
	var w := int(ceil(world.x / cell))
	var h := int(ceil(world.y / cell))
	var b := PackedByteArray()
	b.resize(w * h)
	b.fill(0)
	var m := _margins()
	for y in h:
		for x in w:
			if not m.has_point(Vector2((x + 0.5) * cell, (y + 0.5) * cell)):
				b[y * w + x] = 1
	for s in solids:
		var box: Rect2 = (s["box"] as Rect2).grow(clear)
		for y in range(maxi(0, int(box.position.y / cell)), mini(h, int(box.end.y / cell) + 1)):
			for x in range(maxi(0, int(box.position.x / cell)), mini(w, int(box.end.x / cell) + 1)):
				if _solid_dist(s, Vector2((x + 0.5) * cell, (y + 0.5) * cell)) < clear:
					b[y * w + x] = 1
	return b


func _bfs(blocked: PackedByteArray, w: int, h: int, src: int, diag: bool) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(w * h)
	dist.fill(-1)
	if src < 0 or src >= w * h:
		return dist
	var q := PackedInt32Array([src])
	dist[src] = 0
	var head := 0
	while head < q.size():
		var c := q[head]
		head += 1
		var cx := c % w
		var cy := c / w
		var d := dist[c] + 1
		for o: Vector2i in (N8 if diag else N4):
			var nx: int = cx + o.x
			var ny: int = cy + o.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var n := ny * w + nx
			if dist[n] >= 0 or blocked[n] == 1:
				continue
			if o.x != 0 and o.y != 0 and (blocked[cy * w + nx] == 1 or blocked[ny * w + cx] == 1):
				continue
			dist[n] = d
			q.append(n)
	return dist


## Flood-fill from the start; if an entry / target / pocket of open ground is cut off,
## remove the obstacles on the straight line to it (and warn, so the layout can be fixed).
func _ensure_reachable(defend: bool) -> void:
	if solids.is_empty():
		return
	var keys := _key_points(defend)
	var w := int(ceil(world.x / CELL))
	var h := int(ceil(world.y / CELL))
	for it in 12:
		var blocked := _block_grid(CELL, CLEAR)
		var s0 := _free_cell(blocked, w, h, keys[0])
		var dist := _bfs(blocked, w, h, s0, false)
		var bad := Vector2.INF
		var why := ""
		for k in keys:
			var c := _free_cell(blocked, w, h, k)
			if dist[c] < 0 or (k as Vector2).distance_to(Vector2((c % w + 0.5) * CELL, (c / w + 0.5) * CELL)) > CELL * 2.5:
				bad = k
				why = "key point %s" % str(k.round())
				break
		if bad == Vector2.INF:
			for c in w * h:
				if blocked[c] == 0 and dist[c] < 0:
					bad = Vector2((c % w + 0.5) * CELL, (c / w + 0.5) * CELL)
					why = "enclosed pocket at %s" % str(bad.round())
					break
		if bad == Vector2.INF:
			return
		var removed := _carve(keys[0], bad)
		push_warning("terrain %s: %s was cut off, removed %d obstacle(s)" % [ep_id, why, removed])
		print("terrain WARNING %s: %s was cut off, removed %d obstacle(s)" % [ep_id, why, removed])
		if removed == 0:
			return


func _free_cell(blocked: PackedByteArray, w: int, h: int, p: Vector2) -> int:
	var cx := clampi(int(p.x / CELL), 0, w - 1)
	var cy := clampi(int(p.y / CELL), 0, h - 1)
	for r in 4:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var x := cx + dx
				var y := cy + dy
				if x >= 0 and y >= 0 and x < w and y < h and blocked[y * w + x] == 0:
					return y * w + x
	return cy * w + cx


func _carve(a: Vector2, b: Vector2) -> int:
	var n := maxi(1, int(a.distance_to(b) / 10.0))
	var before := solids.size()
	for i in n + 1:
		var p := a.lerp(b, float(i) / float(n))
		solids = solids.filter(func(s): return _solid_dist(s, p) >= CLEAR + 6.0)
	return before - solids.size()


# ================================================================ baking
func _ci(p: Vector2) -> int:
	return clampi(int(p.y / CELL), 0, gh - 1) * gw + clampi(int(p.x / CELL), 0, gw - 1)


func _bucket_solids() -> void:
	buckets.clear()
	for i in solids.size():
		var box: Rect2 = (solids[i]["box"] as Rect2).grow(72.0)
		for by in range(floori(box.position.y / BUCKET), floori(box.end.y / BUCKET) + 1):
			for bx in range(floori(box.position.x / BUCKET), floori(box.end.x / BUCKET) + 1):
				var k := Vector2i(bx, by)
				if not buckets.has(k):
					buckets[k] = []
				buckets[k].append(i)


func _bake() -> void:
	gw = int(ceil(world.x / CELL))
	gh = int(ceil(world.y / CELL))
	var n := gw * gh
	var slow := PackedFloat32Array()
	var soft := PackedFloat32Array()
	var hard := PackedFloat32Array()
	var road := PackedByteArray()
	var hid := PackedByteArray()
	for arr in [slow, soft, hard]:
		arr.resize(n)
	slow.fill(1.0)
	soft.fill(0.0)
	hard.fill(0.0)
	road.resize(n)
	road.fill(0)
	hid.resize(n)
	hid.fill(0)
	for z in zones:
		var spec: Dictionary = ZONE[z["t"]]
		var box: Rect2 = z["box"]
		for y in range(maxi(0, int(box.position.y / CELL)), mini(gh, int(box.end.y / CELL) + 1)):
			for x in range(maxi(0, int(box.position.x / CELL)), mini(gw, int(box.end.x / CELL) + 1)):
				if not _zone_has(z, Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)):
					continue
				var c := y * gw + x
				if z["t"] == "road":
					road[c] = 1
					continue
				slow[c] = minf(slow[c], float(spec["speed"]))
				if spec.get("soft", false):
					soft[c] = maxf(soft[c], float(spec["cover"]))
				else:
					hard[c] = maxf(hard[c], float(spec["cover"]))
				if spec.get("hidden", false):
					hid[c] = 1
	# standing right behind a wall / palisade / rampart, a rock or a hut gives cover too
	for s in solids:
		var wallish := WALLS.has(s["t"])
		var reach := 44.0 if wallish else 26.0
		var val := 0.4 if wallish else 0.25
		var box: Rect2 = (s["box"] as Rect2).grow(reach)
		for y in range(maxi(0, int(box.position.y / CELL)), mini(gh, int(box.end.y / CELL) + 1)):
			for x in range(maxi(0, int(box.position.x / CELL)), mini(gw, int(box.end.x / CELL) + 1)):
				if _solid_dist(s, Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)) < reach:
					hard[y * gw + x] = maxf(hard[y * gw + x], val)
	g_speed = PackedFloat32Array()
	g_cover = PackedFloat32Array()
	g_hidden = PackedByteArray()
	g_speed.resize(n)
	g_cover.resize(n)
	g_hidden.resize(n)
	for c in n:
		var on_road := road[c] == 1
		g_speed[c] = 1.15 if on_road else slow[c]
		g_cover[c] = minf(0.6, maxf(hard[c], 0.0 if on_road else soft[c]))
		g_hidden[c] = 0 if on_road else hid[c]


func _build_nav() -> void:
	nav_block = PackedByteArray()
	if solids.is_empty():
		return
	nav_w = int(ceil(world.x / NAV))
	nav_h = int(ceil(world.y / NAV))
	nav_block = _block_grid(NAV, 14.0)


func _nav_cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / NAV), 0, nav_w - 1), clampi(int(p.y / NAV), 0, nav_h - 1))


# ================================================================ decoration placement
func _scatter() -> void:
	var R := RandomNumberGenerator.new()
	R.seed = hash(ep_id + "deco")
	for z in zones:
		var t: String = z["t"]
		if t == "forest":
			var box: Rect2 = z["box"]
			var sp := 50.0
			var y := box.position.y + sp * 0.4
			var row := 0
			while y < box.end.y:
				var x := box.position.x + (sp * 0.5 if row % 2 == 1 else 0.0) + sp * 0.3
				while x < box.end.x:
					var p := Vector2(x + R.randf_range(-12, 12), y + R.randf_range(-10, 10))
					if _inside_shrunk(z, p, 0.9) and not _on_solid(p, 10.0):
						var cols := [MOSS, JADE, LEAF, DEEP.lerp(MOSS, 0.5)]
						trees.append({"p": p, "r": R.randf_range(25.0, 34.0), "c": cols[R.randi() % cols.size()]})
					x += sp
				y += sp * 0.86
				row += 1
		elif t == "reeds" or t == "grass":
			var box: Rect2 = z["box"]
			var sp := 30.0 if t == "reeds" else 28.0
			var y := box.position.y + sp * 0.5
			while y < box.end.y:
				var x := box.position.x + sp * 0.5
				while x < box.end.x:
					var p := Vector2(x + R.randf_range(-9, 9), y + R.randf_range(-8, 8))
					if _inside_shrunk(z, p, 0.92) and not _on_solid(p, 6.0):
						clumps.append({"p": p, "n": R.randi_range(5, 8), "len": R.randf_range(24.0, 36.0) if t == "reeds" else R.randf_range(18.0, 26.0), "ph": R.randf() * TAU, "reed": t == "reeds"})
					x += sp
				y += sp * 0.8
	# draw back to front so lower crowns overlap upper ones
	trees.sort_custom(func(a, b): return (a["p"] as Vector2).y < (b["p"] as Vector2).y)
	clumps.sort_custom(func(a, b): return (a["p"] as Vector2).y < (b["p"] as Vector2).y)


func _inside_shrunk(z: Dictionary, p: Vector2, k: float) -> bool:
	if z["kind"] == "ell":
		var d: Vector2 = p - z["c"]
		var rx: float = float(z["rx"]) * k
		var ry: float = float(z["ry"]) * k
		return (d.x * d.x) / (rx * rx) + (d.y * d.y) / (ry * ry) <= 1.0
	return _dist_line(p, z["pts"]) <= float(z["hw"]) * k


func _on_solid(p: Vector2, pad: float) -> bool:
	for s in solids:
		if (s["box"] as Rect2).grow(pad).has_point(p) and _solid_dist(s, p) < pad:
			return true
	return false


func _make_children() -> void:
	if sway == null:
		var s := Sway.new()
		s.terrain = self
		sway = s
		add_child(sway)
	if icon == null:
		var ic := Icon.new()
		ic.terrain = self
		ic.z_index = 60
		icon = ic
		add_child(icon)
	sway.visible = not clumps.is_empty()
	sway.set_process(not clumps.is_empty())
	sway.queue_redraw()
	# the cover icon only matters where there is cover to find
	icon.set_process(not zones.is_empty() or not solids.is_empty())
	icon.visible = false


# ================================================================ drawing
func _blob(c: Vector2, rx: float, ry: float, seed: int, wob: float = 0.07) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := clampi(int((rx + ry) / 9.0), 20, 64)
	var ph := float(seed % 1000) * 0.01
	for i in n:
		var a := TAU * float(i) / float(n)
		var k := 1.0 + wob * (sin(a * 3.0 + ph) * 0.6 + sin(a * 7.0 + ph * 2.0) * 0.4)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry) * k)
	return pts


func _ribbon(pts: PackedVector2Array, hw: float, col: Color) -> void:
	if pts.size() < 2:
		return
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var n := pts.size()
	for i in n:
		var dn := (pts[mini(i + 1, n - 1)] - pts[i]).normalized() if i < n - 1 else (pts[i] - pts[i - 1]).normalized()
		var dp := (pts[i] - pts[i - 1]).normalized() if i > 0 else dn
		var tan := (dn + dp).normalized()
		if tan == Vector2.ZERO:
			tan = dn
		var nrm := Vector2(-tan.y, tan.x)
		var k := hw / maxf(0.4, nrm.dot(Vector2(-dn.y, dn.x)))
		verts.append(pts[i] + nrm * k)
		verts.append(pts[i] - nrm * k)
		cols.append(col)
		cols.append(col)
	for i in n - 1:
		var a := i * 2
		idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, verts, cols)


func _outline(pts: PackedVector2Array, col: Color, width: float) -> void:
	var p := pts.duplicate()
	p.append(pts[0])
	draw_polyline(p, col, width, true)


func _draw() -> void:
	for t in DRAW_ORDER:
		for z in zones:
			if z["t"] == t:
				_draw_zone(z)
	# walls in passes so joined segments read as one continuous wall
	for pass_i in 4:
		for s in solids:
			if WALLS.has(s["t"]):
				_draw_wall(s, pass_i)
	for s in solids:
		match str(s["t"]):
			"rock":
				_draw_rock(s)
			"hut":
				_draw_hut(s)
			"tree":
				_draw_big_tree(s)
	_draw_crowns()


func _draw_zone(z: Dictionary) -> void:
	var t: String = z["t"]
	var sd: int = int(z["seed"])
	var line: bool = z["kind"] == "line"
	match t:
		"road":
			if line:
				_ribbon(z["pts"], float(z["hw"]) + 5.0, Color(EARTH, 0.32))
				_ribbon(z["pts"], float(z["hw"]), Color(SAND, 0.5))
				_dashes(z["pts"], 38.0, Color(WOOD, 0.28), 4.0, 0.0)
			else:
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.03)
				draw_colored_polygon(b, Color(SAND, 0.5))
		"river":
			if line:
				_ribbon(z["pts"], float(z["hw"]) + 6.0, Color(JADE, 0.16))
				_ribbon(z["pts"], float(z["hw"]), Color(WATER, 0.24))
				_ripples_line(z["pts"], float(z["hw"]))
			else:
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.05)
				draw_colored_polygon(b, Color(WATER, 0.42))
				_outline(b, Color(JADE, 0.5), 3.0)
		"marsh":
			if line:
				_ribbon(z["pts"], float(z["hw"]), Color(MARSH, 0.45))
				return
			var c: Vector2 = z["c"]
			var rx: float = z["rx"]
			var ry: float = z["ry"]
			var b := _blob(c, rx, ry, sd, 0.1)
			draw_colored_polygon(b, Color(MARSH, 0.42))
			draw_colored_polygon(_blob(c + Vector2(rx * 0.1, ry * 0.05), rx * 0.62, ry * 0.58, sd + 7, 0.14), Color(Color("3c4a2c"), 0.32))
			_outline(b, Color(INK, 0.45), 3.0)
			var R := RandomNumberGenerator.new()
			R.seed = sd
			for i in int(rx * ry / 2600.0) + 3:
				var a := R.randf() * TAU
				var k := sqrt(R.randf()) * 0.8
				var p := c + Vector2(cos(a) * rx, sin(a) * ry) * k
				draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
				draw_arc(Vector2.ZERO, R.randf_range(9.0, 16.0), PI * 1.1, PI * 1.9, 8, Color(PLUME, 0.45), 2.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				if R.randf() < 0.4:
					var q := p + Vector2(R.randf_range(-20, 20), R.randf_range(-12, 12))
					for s in 3:
						draw_line(q, q + Vector2((s - 1) * 4.0, -10.0 - s % 2 * 4.0), Color(INK, 0.55), 2.0)
		"sandbar":
			if line:
				_ribbon(z["pts"], float(z["hw"]), Color(SAND, 0.6))
				return
			var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.12)
			draw_colored_polygon(b, Color(SAND, 0.62))
			_outline(b, Color(OCHRE, 0.6), 3.0)
		"stakes":
			var R := RandomNumberGenerator.new()
			R.seed = sd
			var box: Rect2 = z["box"]
			if not line:
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.08)
				draw_colored_polygon(b, Color(EARTH, 0.2))
			var y := box.position.y + 18.0
			while y < box.end.y:
				var x := box.position.x + 18.0
				while x < box.end.x:
					var p := Vector2(x + R.randf_range(-8, 8), y + R.randf_range(-8, 8))
					if _inside_shrunk(z, p, 0.92):
						var a := R.randf_range(-0.4, 0.4)
						for k in 2:
							var d := Vector2.from_angle(a + PI * 0.25 + k * PI * 0.5) * 11.0
							draw_line(p - d, p + d, INK, 5.0)
							draw_line(p - d, p + d, WOOD.lightened(0.15), 2.5)
						draw_circle(p, 2.5, INK)
					x += 34.0
				y += 30.0
		"trench":
			var pts: PackedVector2Array = z["pts"]
			var hw: float = z["hw"]
			_ribbon(pts, hw * 1.3, Color(EARTH, 0.4))
			var zz := PackedVector2Array()
			for i in pts.size():
				var dn := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
				zz.append(pts[i] + Vector2(-dn.y, dn.x) * hw * 0.38 * (1.0 if i % 2 == 0 else -1.0))
			draw_polyline(zz, INK, hw * 1.05 + 4.0, true)
			draw_polyline(zz, Color("2a1a10"), hw * 1.05, true)
			_dashes(pts, 26.0, Color(SAND, 0.75), 5.0, hw * 1.05)
			_dashes(pts, 26.0, Color(SAND, 0.75), 5.0, -hw * 1.05)
		"forest":
			if not line:
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.06)
				draw_colored_polygon(b, Color(DEEP, 0.24))
				_outline(b, Color(INK, 0.3), 3.0)
		"reeds", "grass":
			var col := Color(MARSH, 0.22) if t == "reeds" else Color(GRASS, 0.3)
			if line:
				_ribbon(z["pts"], float(z["hw"]), col)
			else:
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.1)
				draw_colored_polygon(b, col)


func _dashes(pts: PackedVector2Array, every: float, col: Color, size: float, off: float) -> void:
	var carry := every * 0.5
	for i in range(pts.size() - 1):
		var a := pts[i]
		var b := pts[i + 1]
		var l := a.distance_to(b)
		if l < 0.001:
			continue
		var d := (b - a) / l
		var nrm := Vector2(-d.y, d.x)
		var s := carry
		while s < l:
			var p := a + d * s + nrm * off
			if off == 0.0:
				draw_line(p - d * size, p + d * size, col, size * 0.7)
			else:
				draw_circle(p, size, col)
				draw_arc(p, size, 0.0, TAU, 10, Color(INK, 0.6), 1.5)
			s += every
		carry = s - l


func _ripples_line(pts: PackedVector2Array, hw: float) -> void:
	var k := 0
	for i in range(0, pts.size() - 1, 3):
		var a := pts[i]
		var d := (pts[mini(i + 1, pts.size() - 1)] - a).normalized()
		var nrm := Vector2(-d.y, d.x)
		var p := a + nrm * hw * (0.45 if k % 2 == 0 else -0.35)
		draw_line(p - d * 12.0, p + d * 12.0, Color(1, 1, 1, 0.32), 3.0)
		k += 1


func _draw_wall(s: Dictionary, pass_i: int) -> void:
	var a: Vector2 = s["a"]
	var b: Vector2 = s["b"]
	var r: float = s["r"]
	var t: String = s["t"]
	var d := (b - a).normalized()
	var nrm := Vector2(-d.y, d.x)
	var l := a.distance_to(b)
	var fill := EARTH if t == "rampart" else (TERRA if t == "wall" else WOOD)
	match pass_i:
		0:  # ground shadow + ink outline
			draw_line(a + Vector2(5, 9), b + Vector2(5, 9), Color(INK, 0.2), r * 2.0)
			draw_line(a, b, INK, r * 2.0 + 6.0)
			draw_circle(a, r + 3.0, INK)
			draw_circle(b, r + 3.0, INK)
		1:  # body
			draw_line(a, b, fill, r * 2.0)
			draw_circle(a, r, fill)
			draw_circle(b, r, fill)
		2:  # top: walkway / brick band
			if t == "rampart":
				draw_line(a, b, SAND.darkened(0.05), r * 0.6)
			elif t == "wall":
				draw_line(a - nrm * r * 0.25, b - nrm * r * 0.25, Color(OCHRE, 0.6), 4.0)
		3:  # details
			match t:
				"rampart":
					var k := 6.0
					while k < l:
						var p := a + d * k
						draw_line(p + nrm * r * 0.55, p + nrm * r * 0.95, Color(GRASS, 0.85), 2.0)
						draw_line(p - nrm * r * 0.55, p - nrm * r * 0.95, Color(GRASS, 0.85), 2.0)
						k += 14.0
				"wall":
					var k := 8.0
					while k < l - 4.0:
						var p := a + d * k + nrm * r * 0.55
						draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), TERRA.darkened(0.3))
						k += 22.0
				"palisade":
					var k := 0.0
					var sr := maxf(5.0, r * 0.85)
					while k <= l:
						var p := a + d * k
						draw_circle(p, sr + 1.5, INK)
						draw_circle(p, sr, WOOD.lightened(0.18))
						draw_circle(p + Vector2(-1, -1), sr * 0.4, Color(SAND, 0.9))
						k += sr * 1.8


func _rock_poly(c: Vector2, r: float, seed: int) -> PackedVector2Array:
	var R := RandomNumberGenerator.new()
	R.seed = seed
	var pts := PackedVector2Array()
	var n := 9
	for i in n:
		var a := TAU * float(i) / float(n) + R.randf_range(-0.15, 0.15)
		pts.append(c + Vector2(cos(a), sin(a) * 0.86) * r * R.randf_range(0.86, 1.08))
	return pts


func _draw_rock(s: Dictionary) -> void:
	var c: Vector2 = s["a"]
	var r: float = s["r"]
	var poly := _rock_poly(c, r, int(s["seed"]))
	var sh := PackedVector2Array()
	for p in poly:
		sh.append(p + Vector2(6, 9))
	draw_colored_polygon(sh, Color(INK, 0.3))
	draw_colored_polygon(poly, SLATE)
	var hi := PackedVector2Array()
	for p in poly:
		hi.append(c + (p - c) * 0.58 + Vector2(-r * 0.18, -r * 0.24))
	draw_colored_polygon(hi, Color("c9d2d8"))
	_outline(poly, INK, 3.0)
	draw_line(c + Vector2(-r * 0.1, r * 0.1), c + Vector2(r * 0.4, r * 0.45), Color(INK, 0.5), 2.0)


func _draw_hut(s: Dictionary) -> void:
	var c: Vector2 = s["a"]
	var r: float = s["r"]
	var rot := float(int(s["seed"]) % 100) * 0.004 - 0.2
	var h := r * 0.95
	var corners := PackedVector2Array()
	for v in [Vector2(-h, -h * 0.8), Vector2(h, -h * 0.8), Vector2(h, h * 0.8), Vector2(-h, h * 0.8)]:
		corners.append(c + (v as Vector2).rotated(rot))
	var ridge_a := c + Vector2(-h * 0.45, 0).rotated(rot)
	var ridge_b := c + Vector2(h * 0.45, 0).rotated(rot)
	var sh := PackedVector2Array()
	for p in corners:
		sh.append(p + Vector2(7, 9))
	draw_colored_polygon(sh, Color(INK, 0.3))
	draw_colored_polygon(PackedVector2Array([corners[0], corners[1], ridge_b, ridge_a]), THATCH.lightened(0.18))
	draw_colored_polygon(PackedVector2Array([corners[3], ridge_a, ridge_b, corners[2]]), THATCH.darkened(0.12))
	draw_colored_polygon(PackedVector2Array([corners[0], ridge_a, corners[3]]), THATCH)
	draw_colored_polygon(PackedVector2Array([corners[1], corners[2], ridge_b]), THATCH.darkened(0.05))
	_outline(corners, INK, 3.0)
	draw_line(ridge_a, ridge_b, INK, 3.0)
	for p in [corners[0], corners[1], corners[2], corners[3]]:
		draw_line(p, ridge_a if p == corners[0] or p == corners[3] else ridge_b, Color(INK, 0.7), 2.0)
	# thatch strokes
	for i in 4:
		var k := (float(i) + 0.5) / 4.0
		var p := corners[0].lerp(corners[1], k)
		draw_line(p, p.lerp(ridge_a.lerp(ridge_b, k), 0.7), Color(INK, 0.25), 1.5)


func _draw_big_tree(s: Dictionary) -> void:
	var c: Vector2 = s["a"]
	var r: float = s["r"]
	var R := RandomNumberGenerator.new()
	R.seed = int(s["seed"])
	var cr := r * 2.1
	draw_circle(c + Vector2(8, 12), cr, Color(INK, 0.25))
	# trunk and roots peeking out under the crown
	for i in 5:
		var a := PI * 0.15 + PI * 0.7 * float(i) / 4.0
		draw_line(c, c + Vector2.from_angle(a) * cr * 1.05, INK, 9.0)
		draw_line(c, c + Vector2.from_angle(a) * cr * 1.02, TERRA, 5.0)
	var lobes: Array = []
	for i in 7:
		var a := TAU * float(i) / 7.0 + R.randf_range(-0.2, 0.2)
		lobes.append({"p": c + Vector2.from_angle(a) * cr * 0.55 + Vector2(0, -r * 0.3), "r": cr * R.randf_range(0.5, 0.62)})
	lobes.append({"p": c + Vector2(0, -r * 0.3), "r": cr * 0.6})
	for l in lobes:
		draw_circle(l["p"], float(l["r"]) + 3.0, INK)
	for l in lobes:
		draw_circle(l["p"], float(l["r"]), DEEP.lerp(MOSS, 0.55))
	for l in lobes:
		draw_circle((l["p"] as Vector2) + Vector2(-5, -6), float(l["r"]) * 0.45, Color(LEAF, 0.7))


func _draw_crowns() -> void:
	if trees.is_empty():
		return
	for t in trees:
		draw_circle((t["p"] as Vector2) + Vector2(7, 10), float(t["r"]), Color(INK, 0.2))
	for t in trees:
		draw_circle(t["p"], float(t["r"]) + 3.0, Color(INK, 0.92))
	for t in trees:
		draw_circle(t["p"], float(t["r"]), Color(t["c"], 0.94))
	for t in trees:
		var p: Vector2 = t["p"]
		var r: float = t["r"]
		draw_circle(p + Vector2(-r * 0.28, -r * 0.3), r * 0.42, Color(LEAF.lightened(0.15), 0.55))
		draw_arc(p + Vector2(r * 0.1, r * 0.12), r * 0.55, 0.2, 1.6, 6, Color(INK, 0.35), 2.0)


## called by the Sway child: reed / grass clumps with swaying tips
func draw_clumps(ci: CanvasItem, t: float) -> void:
	if clumps.is_empty():
		return
	var outl := PackedVector2Array()
	var reed := PackedVector2Array()
	var grass := PackedVector2Array()
	var tips: Array = []
	for c in clumps:
		var p: Vector2 = c["p"]
		var n: int = c["n"]
		var ln: float = c["len"]
		var sw := sin(t * 1.7 + float(c["ph"]) + p.x * 0.004) * ln * 0.09
		for i in n:
			var a := -PI * 0.5 + (float(i) - float(n - 1) * 0.5) * 0.2
			var l := ln * (0.75 + 0.25 * sin(float(i) * 2.3 + float(c["ph"])))
			var tip := p + Vector2.from_angle(a) * l + Vector2(sw, 0)
			outl.append(p)
			outl.append(tip)
			if c["reed"]:
				reed.append(p)
				reed.append(tip)
				if i % 2 == 0:
					tips.append(tip)
			else:
				grass.append(p)
				grass.append(tip)
	ci.draw_multiline(outl, Color(INK, 0.75), 4.5)
	if not reed.is_empty():
		ci.draw_multiline(reed, REED, 2.2)
	if not grass.is_empty():
		ci.draw_multiline(grass, GRASS.lightened(0.1), 2.2)
	for tp in tips:
		ci.draw_circle(tp, 3.6, Color(INK, 0.6))
		ci.draw_circle(tp, 2.6, PLUME)
