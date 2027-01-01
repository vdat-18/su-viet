extends Node2D
## Battlefield terrain for one level: forests and reeds to hide in, marsh that slows,
## roads the enemy follows, rocks / walls / palisades that block movement and arrows.
##
## run.gd calls setup() once. Area queries (speed_mul / cover / hidden) are O(1) lookups
## in a grid baked at setup; collisions (push_out / blocks) test only the few solids
## registered in the bucket under the point. On big worlds the ground and every static
## shape are painted once into a texture that run.gd draws (draw_ground); on small worlds
## the shapes are drawn once in _draw() over the episode picture. Reeds and grass are
## one mesh in a small child layer, swayed by a vertex shader: built once, never redrawn.
##
## Layouts: src/data/maps.json (fractions of the world size), else a preset generated
## deterministically from the episode id. Water levels keep the river open; tide and
## "line" levels get no solids at all.

const DrawKit := preload("res://src/game/draw_kit.gd")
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
# drawing: on big worlds the ground and all static shapes are painted once into a texture
var _cv: CanvasItem = null   # where the paint helpers draw right now (self, or the Painter)
var _baked := false           # true on big worlds (see draw_ground)
var _vp: SubViewport
var _painter: Node2D
var _pal: Dictionary = {}    # ground colours: base, light, dark, grass, dirt, water, road
# The map of an episode is the same every time, and working it out in script takes a third of a second on the web:
# the searches keep their results, so a replay does not wait for them again. Only read: never change a stored array.
static var _memo := {}
const MEMO_MAX := 24
var _edge := ""              # maps.json "edge": "palisade" draws a post ring on the world edge


class Sway extends Node2D:
	## Reeds and tall grass, gently swaying: one mesh for the whole map, drawn once. Only the shader's phase
	## moves (~12 times a second), so no blade is rebuilt or sent to the GPU again. Still under reduced motion / low effects.
	const TICK := 0.08
	const WARM_FRAMES := 3
	const CODE := "shader_type canvas_item;
uniform float phase = 0.0;
void vertex() {
	VERTEX.x += sin(phase + UV.x) * UV.y;
}
"
	static var _shader: Shader = null   # kept for the session, so only the first battle compiles it
	var mesh: ArrayMesh = null
	var bounds := Rect2()
	var t := 0.0
	var acc := 0.0
	var warm := 0

	func _init() -> void:
		if _shader == null:
			_shader = Shader.new()
			_shader.code = CODE
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("phase", 0.0)
		material = m

	func setup(new_mesh: ArrayMesh, box: Rect2, whole_world: Rect2) -> void:
		mesh = new_mesh
		bounds = box
		# the driver compiles a shader the first time it draws: for the first frames count as on screen even when
		# no reed is, so that this happens while the level opens and not when the hero first walks up to the reeds
		warm = WARM_FRAMES
		RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, whole_world.merge(box))
		queue_redraw()

	func _process(delta: float) -> void:
		if warm > 0:
			warm -= 1
			if warm == 0:
				RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, bounds)
		acc += delta
		if acc < TICK:
			return
		if not (bool(Save.get_v("reduce_motion", false)) or bool(Save.get_v("low_fx", false))):  # same rule as Access.reduce_motion()
			t += acc
			(material as ShaderMaterial).set_shader_parameter("phase", fmod(t * 1.7, TAU))
		acc = 0.0

	func _draw() -> void:
		if mesh != null:
			draw_mesh(mesh, null)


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
	var custom := layout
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
	_cv = self
	_setup_ground(ep, custom)
	queue_redraw()


## Resolve a circle of radius r out of solid obstacles.
func push_out(p: Vector2, r: float) -> Vector2:
	if solids.is_empty():
		return p
	if p.x >= 0.0 and p.y >= 0.0 and p.x < world.x and p.y < world.y and not _fine.is_empty() and not buckets.is_empty():
		var at := int(p.y / FINE) * _fine_w + int(p.x / FINE)
		if _fine[at] == 0:
			_classify(at)
		if r < _room[at]:   # nothing near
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


## True when p lies in a zone of type t ("marsh", "road", ...). Not for per-frame use on
## many units: it loops over the zones (the coach calls it a few times a second).
func in_zone(p: Vector2, t: String) -> bool:
	for z in zones:
		if z["t"] == t and _zone_has(z, p):
			return true
	return false


## A projectile at p hits a wall / rock / palisade / hut.
func blocks(p: Vector2) -> bool:
	if solids.is_empty() or buckets.is_empty():
		return false
	if p.x >= 0.0 and p.y >= 0.0 and p.x < world.x and p.y < world.y and not _fine.is_empty():
		var i := int(p.y / FINE) * _fine_w + int(p.x / FINE)
		var k := _fine[i] if _fine[i] != 0 else _classify(i)
		if k != ASK:
			return k == FULL
	return _blocks_exactly(p)


func _blocks_exactly(p: Vector2) -> bool:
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


# What blocks() answers in each small square of the map, worked out the first time somebody asks: the same answer in the
# whole square (most of them), or ASK where the edge of a solid runs through it.
const FINE := 16.0
enum { FREE = 1, FULL = 2, ASK = 3 }
var _fine := PackedByteArray()
var _fine_w := 0
var _room := PackedFloat32Array()   # pixels from anywhere in the square to the nearest solid, at least


func _classify(i: int) -> int:
	var c := Vector2((i % _fine_w + 0.5) * FINE, (i / _fine_w + 0.5) * FINE)
	var half := FINE * 0.70711 + 0.05   # nobody in the square is farther from its middle
	var near := 72.0
	var arr: Variant = buckets.get(Vector2i(floori(c.x / BUCKET), floori(c.y / BUCKET)))   # holds all within 72 px
	if arr != null:
		for q in arr:
			var s: Dictionary = solids[q]
			var a: Vector2 = s["a"]
			near = minf(near, c.distance_to(a if int(s["kind"]) == 0 else Geometry2D.get_closest_point_to_segment(c, a, s["b"])) - float(s["r"]))
	_room[i] = near - half
	var k := FREE if near > half else (FULL if near < -half else ASK)
	_fine[i] = k
	return k


func entry_points() -> Array:
	return entries.duplicate()


func player_start() -> Vector2:
	return start


## Optional: where the defended object (run.target) fits this layout best; ZERO = keep default.
func target_start() -> Vector2:
	return target_hint


## Optional helper: true when nothing solid lies on the straight line a -> b.
func los(a: Vector2, b: Vector2) -> bool:
	if solids.is_empty() or buckets.is_empty():
		return true
	var d := a.distance_to(b)
	var n := int(d / 22.0)
	if n < 2:
		return true
	if _fine.is_empty() or minf(a.x, b.x) < 0.0 or minf(a.y, b.y) < 0.0 or maxf(a.x, b.x) >= world.x or maxf(a.y, b.y) >= world.y:
		for i in range(1, n):
			if blocks(a.lerp(b, float(i) / float(n))):
				return false
		return true
	for i in range(1, n):   # blocks(), written out: this is asked hundreds of times a frame
		var p := a.lerp(b, float(i) / float(n))
		var at := int(p.y / FINE) * _fine_w + int(p.x / FINE)
		var k := _fine[at]
		if k == FREE:
			continue
		if k == 0:
			k = _classify(at)
		if k == FULL or (k == ASK and _blocks_exactly(p)):
			return false
	return true


const LOS_REUSE_FRAMES := 10   # about 0.17 s; the steering lerp hides the lag
var _los_memo: Dictionary = {}   # key -> [frame, clear]


func _los_cached(key: int, a: Vector2, b: Vector2) -> bool:
	if key == 0:
		return los(a, b)
	var fr := Engine.get_process_frames()
	var m: Variant = _los_memo.get(key)
	if m != null and fr - int(m[0]) < LOS_REUSE_FRAMES and fr >= int(m[0]):
		return bool(m[1])
	if _los_memo.size() > 300:
		_los_memo.clear()
	var ok := los(a, b)
	_los_memo[key] = [fr, ok]
	return ok


## Optional helper for enemy steering: unit direction from `from` toward `to` that goes
## around walls through their gates (cached flow field on a 40 px grid). Direct line when clear.
## `key` (optional, e.g. the enemy's instance id) lets the expensive line-of-sight test be reused for LOS_REUSE_FRAMES frames.
func path_dir(from: Vector2, to: Vector2, key: int = 0) -> Vector2:
	var direct := (to - from).normalized()
	if solids.is_empty() or nav_block.is_empty() or _los_cached(key, from, to):
		return direct
	var now := Time.get_ticks_msec()
	# reuse a field whose goal is close enough: the player moves, the field need not follow every step
	var gc := _nav_cell(to)
	var f: Variant = null
	for k in flows:
		var fl: Dictionary = flows[k]
		# the walls are fixed (a rebuild clears `flows`), so an old field for the same cell is still exact
		if (now - int(fl["t"]) < 1500 or fl["c"] == gc) and (fl["g"] as Vector2).distance_to(to) < 110.0:
			f = fl
			break
	if f == null:
		if flows.size() > 5:
			var oldest = flows.keys()[0]
			for k in flows:
				if int(flows[k]["t"]) < int(flows[oldest]["t"]):
					oldest = k
			flows.erase(oldest)
		f = {"t": now, "c": gc, "g": to, "d": _bfs(nav_block, nav_w, nav_h, gc.y * nav_w + gc.x, true)}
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


## What was worked out before for this map: `what` and everything the result depends on.
func _known(what: String, on: Array) -> Variant:
	return _memo.get([what, ep_id, is_land, world, on].hash())


func _learn(what: String, on: Array, result: Variant) -> void:
	if _memo.size() >= MEMO_MAX:
		_memo.erase(_memo.keys()[0])   # the oldest
	_memo[[what, ep_id, is_land, world, on].hash()] = result


func _block_grid(cell: float, clear: float) -> PackedByteArray:
	var on := [cell, clear, solids]
	var known: Variant = _known("grid", on)
	if known == null:
		known = _make_grid(cell, clear)
		_learn("grid", on, known)
	return known


func _make_grid(cell: float, clear: float) -> PackedByteArray:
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
	var q := PackedInt32Array()
	q.resize(w * h)
	q[0] = src
	dist[src] = 0
	var head := 0
	var tail := 1
	while head < tail:
		var c := q[head]
		head += 1
		var cx := c % w
		var cy := c / w
		var d := dist[c] + 1
		if cx > 0 and cy > 0 and cx < w - 1 and cy < h - 1:   # away from the edge: the loop below, written out
			var e := blocked[c + 1] != 1
			var o := blocked[c - 1] != 1
			var s := blocked[c + w] != 1
			var n := blocked[c - w] != 1
			if e and dist[c + 1] < 0:
				dist[c + 1] = d
				q[tail] = c + 1
				tail += 1
			if o and dist[c - 1] < 0:
				dist[c - 1] = d
				q[tail] = c - 1
				tail += 1
			if s and dist[c + w] < 0:
				dist[c + w] = d
				q[tail] = c + w
				tail += 1
			if n and dist[c - w] < 0:
				dist[c - w] = d
				q[tail] = c - w
				tail += 1
			if not diag:
				continue
			if e and s and dist[c + w + 1] < 0 and blocked[c + w + 1] != 1:
				dist[c + w + 1] = d
				q[tail] = c + w + 1
				tail += 1
			if o and s and dist[c + w - 1] < 0 and blocked[c + w - 1] != 1:
				dist[c + w - 1] = d
				q[tail] = c + w - 1
				tail += 1
			if e and n and dist[c - w + 1] < 0 and blocked[c - w + 1] != 1:
				dist[c - w + 1] = d
				q[tail] = c - w + 1
				tail += 1
			if o and n and dist[c - w - 1] < 0 and blocked[c - w - 1] != 1:
				dist[c - w - 1] = d
				q[tail] = c - w - 1
				tail += 1
			continue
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
			q[tail] = n
			tail += 1
	return dist


## Flood-fill from the start; if an entry / target / pocket of open ground is cut off,
## remove the obstacles on the straight line to it (and warn, so the layout can be fixed).
func _ensure_reachable(defend: bool) -> void:
	if solids.is_empty():
		return
	var keys := _key_points(defend)
	if _known("reach", [keys, solids]) != null:
		return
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
			_learn("reach", [keys, solids], true)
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
	_fine_w = int(ceil(world.x / FINE))
	_fine = PackedByteArray()
	_fine.resize(_fine_w * int(ceil(world.y / FINE)))
	_room = PackedFloat32Array()
	_room.resize(_fine.size())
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
	var known: Variant = _known("bake", [zones, solids])
	if known != null:
		g_speed = known[0]
		g_cover = known[1]
		g_hidden = known[2]
		return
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
	_learn("bake", [zones, solids], [g_speed, g_cover, g_hidden])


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
	_build_sway()
	# the cover icon only matters where there is cover to find
	icon.set_process(not zones.is_empty() or not solids.is_empty())
	icon.visible = false


# ================================================================ ground (big worlds)
## The episode picture is 1280x720; stretched over a 2240-wide world it looks blurry and its
## painted walls / rivers do not match the terrain. On big worlds we paint our own ground
## instead (colours taken from the picture), together with every static terrain shape, ONCE
## into a SubViewport texture. run.gd then draws that texture: one quad per frame, cheap on the web.

func _setup_ground(ep: Dictionary, custom: Dictionary) -> void:
	_baked = world.x > 1280.5 or world.y > 720.5
	_edge = str(custom.get("edge", ""))
	_pal = _palette(ep, custom)
	if not _baked:
		if _vp != null:
			_vp.queue_free()
			_vp = null
			_painter = null
		return
	if _vp == null:
		_vp = SubViewport.new()
		_vp.disable_3d = true
		_vp.transparent_bg = false
		_vp.gui_disable_input = true
		var p := Painter.new()
		p.terrain = self
		_painter = p
		_vp.add_child(_painter)
		add_child(_vp)
	# keep the texture inside common GPU limits if a rule ever makes the world huge
	var k := minf(1.0, 4096.0 / maxf(world.x, world.y))
	_vp.size = Vector2i(ceili(world.x * k), ceili(world.y * k))
	_painter.scale = Vector2(k, k)
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_painter.queue_redraw()


## run.gd calls this first in _draw. true = we painted the ground (big worlds),
## false = run.gd draws the episode picture as before (small tide / line levels).
func draw_ground(canvas: CanvasItem, _bg: Texture2D) -> bool:
	if not _baked or _vp == null:
		return false
	canvas.draw_texture_rect(_vp.get_texture(), Rect2(Vector2.ZERO, world), false)
	return true


## The painted battlefield (null on small worlds): handy for a minimap.
func ground_texture() -> Texture2D:
	return _vp.get_texture() if _baked and _vp != null else null


func _palette(ep: Dictionary, custom: Dictionary) -> Dictionary:
	var avg := _art_average(ep)
	var g: Dictionary = custom.get("ground", {}) if custom.get("ground", {}) is Dictionary else {}
	var base := avg.lerp(Color("c0a066"), 0.3).lightened(0.05)
	if g.has("base"):
		base = Color(str(g["base"]))
	var grass := base.lerp(Color("7f9a45"), 0.55)
	if g.has("grass"):
		grass = Color(str(g["grass"]))
	var water := avg.lerp(Color("4f8f9a"), 0.7) if not is_land else Color("4f8f9a").lerp(avg, 0.15)
	if g.has("water"):
		water = Color(str(g["water"]))
	return {
		"base": base, "light": base.lightened(0.1), "dark": base.darkened(0.1),
		"grass": grass, "dirt": base.lerp(EARTH, 0.5), "water": water,
		"road": SAND.lerp(base, 0.35),
	}


## Average colour of the inner part of the episode picture (frames and borders left out).
func _art_average(ep: Dictionary) -> Color:
	var fallback := Color("b39060")
	var art: Variant = ep.get("art", {})
	if not art is Dictionary or str((art as Dictionary).get("bg", "")) == "":
		return fallback
	var known: Variant = _averages.get(str(art["bg"]))
	if known != null:
		return known
	var tex: Texture2D = Fx.tex(str(art["bg"]))
	if tex == null:
		return fallback
	var img := tex.get_image()
	if img == null or img.is_empty():
		return fallback
	if img.is_compressed() and img.decompress() != OK:
		return fallback
	img.convert(Image.FORMAT_RGBA8)
	img.resize(40, 24, Image.INTERPOLATE_BILINEAR)
	var sum := Vector3.ZERO
	var n := 0
	for y in range(3, 21):
		for x in range(4, 36):
			var c := img.get_pixel(x, y)
			sum += Vector3(c.r, c.g, c.b)
			n += 1
	if n == 0:
		return fallback
	sum /= float(n)
	_averages[str(art["bg"])] = Color(sum.x, sum.y, sum.z)
	return _averages[str(art["bg"])]


static var _averages := {}   # picture -> its average colour (reading a picture back from the graphics card is slow)


class Painter extends Node2D:
	## lives inside a SubViewport that renders once: the ground and all static terrain
	var terrain

	func _draw() -> void:
		terrain.paint_static(self)


func paint_static(ci: CanvasItem) -> void:
	_cv = ci
	if _baked:
		_paint_ground()
	_paint_features()
	_cv = self


func _draw() -> void:
	if _baked:
		return  # everything static lives in the baked ground texture (see draw_ground)
	paint_static(self)


func _paint_ground() -> void:
	var R := RandomNumberGenerator.new()
	R.seed = hash(ep_id + "ground")
	var area := world.x * world.y
	_cv.draw_rect(Rect2(Vector2.ZERO, world), _pal["base"] if is_land else _pal["water"])
	if not is_land:
		_paint_water(R)
		return
	# painterly mottling: big soft blobs a shade lighter / darker than the base
	for i in int(area / 52000.0):
		var c := Vector2(R.randf() * world.x, R.randf() * world.y)
		var rx := R.randf_range(90.0, 240.0)
		var col: Color = _pal["light"] if R.randf() < 0.5 else _pal["dark"]
		_cv.draw_colored_polygon(_blob(c, rx, rx * R.randf_range(0.45, 0.8), R.randi(), 0.12), Color(col, 0.35))
	# meadows with a darker brushed rim
	var grass: Color = _pal["grass"]
	for i in int(area / 140000.0):
		var c := Vector2(R.randf() * world.x, R.randf() * world.y)
		var rx := R.randf_range(110.0, 230.0)
		var b := _blob(c, rx, rx * R.randf_range(0.5, 0.75), R.randi(), 0.14)
		_cv.draw_colored_polygon(b, Color(grass, 0.42))
		_outline(b, Color(grass.darkened(0.3), 0.3), 2.5)
	# bare dirt patches with a few cracks
	for i in int(area / 420000.0) + 2:
		var c := Vector2(R.randf_range(0.1, 0.9) * world.x, R.randf_range(0.1, 0.9) * world.y)
		var rx := R.randf_range(60.0, 120.0)
		_cv.draw_colored_polygon(_blob(c, rx, rx * 0.55, R.randi(), 0.18), Color(_pal["dirt"], 0.3))
		for k in 3:
			var p := c + Vector2(R.randf_range(-rx, rx) * 0.5, R.randf_range(-rx, rx) * 0.25)
			var q := p + Vector2(R.randf_range(10.0, 22.0), R.randf_range(-6.0, 6.0))
			_cv.draw_polyline(PackedVector2Array([p, q, q + Vector2(R.randf_range(6.0, 14.0), R.randf_range(-6.0, 6.0))]), Color(INK, 0.25), 1.5)
	_paint_tufts(R, Rect2(Vector2.ZERO, world), int(area / 6000.0))
	_paint_specks(R, Rect2(Vector2.ZERO, world), int(area / 26000.0))
	_paint_edges(R)


## grass tufts: a few short blades with an ink outline, batched into two multiline calls
func _paint_tufts(R: RandomNumberGenerator, rect: Rect2, n: int) -> void:
	var outl := PackedVector2Array()
	var fill := PackedVector2Array()
	var col: Color = (_pal["grass"] as Color).darkened(0.18)
	for i in n:
		var p := rect.position + Vector2(R.randf() * rect.size.x, R.randf() * rect.size.y)
		if _on_open_ground(p):
			var blades := R.randi_range(3, 5)
			var ln := R.randf_range(7.0, 13.0)
			for b in blades:
				var a := -PI * 0.5 + (float(b) - float(blades - 1) * 0.5) * 0.38 + R.randf_range(-0.1, 0.1)
				var tip := p + Vector2.from_angle(a) * ln * R.randf_range(0.7, 1.0)
				outl.append_array([p, tip])
				fill.append_array([p, tip])
	if outl.is_empty():
		return
	_cv.draw_multiline(outl, Color(INK, 0.4), 3.8)
	_cv.draw_multiline(fill, col, 1.8)


## pebbles and little flowers
func _paint_specks(R: RandomNumberGenerator, rect: Rect2, n: int) -> void:
	var flowers := [PLUME, OCHRE, Color("d9704a"), Color("e8b4c0")]
	for i in n:
		var p := rect.position + Vector2(R.randf() * rect.size.x, R.randf() * rect.size.y)
		if not _on_open_ground(p):
			continue
		if R.randf() < 0.45:
			var r := R.randf_range(2.2, 4.5)
			_disc(p + Vector2(1, 1.5), r + 1.2, Color(INK, 0.45))
			_disc(p, r, Color("b9b2a0").lerp(_pal["base"], 0.3))
			_disc(p + Vector2(-r * 0.3, -r * 0.3), r * 0.4, Color(1, 1, 1, 0.35))
		else:
			var col: Color = flowers[R.randi() % flowers.size()]
			for k in 4:
				_disc(p + Vector2.from_angle(k * PI * 0.5 + 0.4) * 2.6, 2.1, col)
			_disc(p, 1.4, Color(OCHRE.darkened(0.3)))


## not on a road / river / marsh and not under a rock, wall or hut (decor only)
func _on_open_ground(p: Vector2) -> bool:
	for z in zones:
		if z["t"] in ["road", "river", "marsh", "trench", "stakes", "sandbar"] and _zone_has(z, p):
			return false
	return not _on_solid(p, 8.0)


## darker rim and bushes along the edges of the world (the edge itself cannot be walked)
func _paint_edges(R: RandomNumberGenerator) -> void:
	for i in 5:
		var w := 14.0 + i * 12.0
		var col := Color(INK, 0.05)
		_cv.draw_rect(Rect2(0, 0, world.x, w), col)
		_cv.draw_rect(Rect2(0, world.y - w, world.x, w), col)
		_cv.draw_rect(Rect2(0, 0, w, world.y), col)
		_cv.draw_rect(Rect2(world.x - w, 0, w, world.y), col)
	if _edge == "palisade":
		_paint_edge_palisade()
		return
	if _edge == "rampart":
		_paint_edge_rampart()
		return
	# bushes hugging the border
	var pts: Array = []
	var x := R.randf_range(0.0, 40.0)
	while x < world.x:
		pts.append(Vector2(x, R.randf_range(-6.0, 10.0)))
		pts.append(Vector2(x + R.randf_range(-15.0, 15.0), world.y - R.randf_range(-6.0, 10.0)))
		x += R.randf_range(60.0, 120.0)
	var y := R.randf_range(40.0, 80.0)
	while y < world.y:
		pts.append(Vector2(R.randf_range(-6.0, 8.0), y))
		pts.append(Vector2(world.x - R.randf_range(-6.0, 8.0), y + R.randf_range(-15.0, 15.0)))
		y += R.randf_range(60.0, 120.0)
	for p in pts:
		_bush(p, R.randf_range(18.0, 28.0), R)


func _bush(p: Vector2, r: float, R: RandomNumberGenerator) -> void:
	var col: Color = [MOSS, JADE, LEAF.darkened(0.1)][R.randi() % 3]
	var lobes := [Vector2(-r * 0.55, r * 0.1), Vector2(r * 0.55, r * 0.15), Vector2(0, -r * 0.25)]
	for o in lobes:
		_disc(p + o, r * 0.7 + 3.0, INK)
	for o in lobes:
		_disc(p + o, r * 0.7, col)
	for o in lobes:
		_disc(p + o + Vector2(-r * 0.15, -r * 0.2), r * 0.3, Color(col.lightened(0.25), 0.7))


## an earth bank along the world edge (maps.json "edge": "rampart"): for walls that were
## built of earth, such as Co Loa's outer wall; drawn like the rampart solids
func _paint_edge_rampart() -> void:
	var w := 24.0  # units are kept 30-40 px from the edge, so they stand just inside the bank
	var rects := [Rect2(0, 0, world.x, w), Rect2(0, world.y - w, world.x, w), Rect2(0, 0, w, world.y), Rect2(world.x - w, 0, w, world.y)]
	# shadow on the field side, then ink rim, earth body and the walkway on top
	_cv.draw_rect(Rect2(w, w, world.x - w * 2.0, world.y - w * 2.0), Color(INK, 0.2), false, 10.0)
	for r in rects:
		_cv.draw_rect(r, EARTH)
	_cv.draw_rect(Rect2(w, w, world.x - w * 2.0, world.y - w * 2.0), INK, false, 3.0)
	var mid := w * 0.45
	_cv.draw_rect(Rect2(mid, mid, world.x - mid * 2.0, world.y - mid * 2.0), SAND.darkened(0.05), false, w * 0.3)
	# grass marks on the slope
	var k := 8.0
	while k < world.x:
		for y in [w * 0.85, world.y - w * 0.85]:
			_cv.draw_line(Vector2(k, y - 3.0), Vector2(k, y + 3.0), Color(GRASS, 0.85), 2.0)
		k += 14.0
	k = 8.0
	while k < world.y:
		for x in [w * 0.85, world.x - w * 0.85]:
			_cv.draw_line(Vector2(x - 3.0, k), Vector2(x + 3.0, k), Color(GRASS, 0.85), 2.0)
		k += 14.0


## a ring of sharpened posts on the world edge (maps.json "edge": "palisade"),
## standing for the outer wall painted in the episode picture; the edge is never walkable anyway
func _paint_edge_palisade() -> void:
	var step := 15.0
	var inset := 13.0
	var posts: Array = []
	var x := inset
	while x <= world.x - inset:
		posts.append(Vector2(x, inset))
		posts.append(Vector2(x, world.y - inset))
		x += step
	var y := inset + step
	while y < world.y - inset:
		posts.append(Vector2(inset, y))
		posts.append(Vector2(world.x - inset, y))
		y += step
	for p in posts:
		_disc(p + Vector2(4, 6), 9.0, Color(INK, 0.25))
	for p in posts:
		_disc(p, 9.0, INK)
	for p in posts:
		_disc(p, 7.0, WOOD.lightened(0.18))
		_disc(p + Vector2(-1.5, -1.5), 2.8, Color(SAND, 0.9))


## water levels: open river in the middle, earth banks along the top and bottom edges
func _paint_water(R: RandomNumberGenerator) -> void:
	var water: Color = _pal["water"]
	var s := world.y / 720.0
	var top := 82.0 * s
	var bot := 638.0 * s
	# slow current: long light and dark streaks
	for i in int(world.x * (bot - top) / 26000.0):
		var p := Vector2(R.randf() * world.x, R.randf_range(top + 30.0, bot - 30.0))
		var l := R.randf_range(40.0, 120.0)
		var light := R.randf() < 0.6
		_cv.draw_line(p, p + Vector2(l, R.randf_range(-3.0, 3.0)), Color(1, 1, 1, 0.09) if light else Color(water.darkened(0.25), 0.25), R.randf_range(2.0, 4.0))
	for i in int(world.x / 260.0):
		var c := Vector2(R.randf() * world.x, R.randf_range(top + 80.0, bot - 80.0))
		_cv.draw_colored_polygon(_blob(c, R.randf_range(120.0, 220.0), R.randf_range(30.0, 60.0), R.randi(), 0.1), Color(water.darkened(0.12), 0.25))
	_paint_bank(R, top, -1.0)
	_paint_bank(R, bot, 1.0)


## one river bank; dir -1 = land above the shore line, +1 = land below it
func _paint_bank(R: RandomNumberGenerator, shore: float, dir: float) -> void:
	var water: Color = _pal["water"]
	var edge := world.y if dir > 0.0 else 0.0
	var line := PackedVector2Array()
	var x := -20.0
	var ph := R.randf() * TAU
	while x <= world.x + 40.0:
		line.append(Vector2(x, shore + dir * (sin(x * 0.013 + ph) * 7.0 + sin(x * 0.041 + ph * 2.0) * 3.0 - 4.0)))
		x += 24.0
	# shallows: a paler band on the water side
	var shallow := PackedVector2Array()
	for p in line:
		shallow.append(p - Vector2(0, dir * 26.0))
	_band(line, shallow, Color(water.lightened(0.18), 0.45))
	# land
	var land := line.duplicate()
	land.append(Vector2(world.x + 40.0, edge))
	land.append(Vector2(-20.0, edge))
	_cv.draw_colored_polygon(land, _pal["base"])
	var mid := PackedVector2Array()
	for p in line:
		mid.append(p + Vector2(0, dir * 22.0))
	var grass_edge := mid.duplicate()
	grass_edge.append(Vector2(world.x + 40.0, edge))
	grass_edge.append(Vector2(-20.0, edge))
	_cv.draw_colored_polygon(grass_edge, Color(_pal["grass"], 0.55))
	# muddy lip, wet line and ink outline along the shore
	_cv.draw_polyline(line, Color(_pal["dirt"], 0.9), 12.0)
	var wet := PackedVector2Array()
	for p in line:
		wet.append(p - Vector2(0, dir * 8.0))
	_cv.draw_polyline(wet, Color(1, 1, 1, 0.3), 2.5)
	_cv.draw_polyline(line, Color(INK, 0.65), 3.0)
	# tufts, specks and bushes on the bank
	var band := Rect2(0, minf(shore, edge), world.x, absf(shore - edge))
	var inner := band.grow_individual(0, -18.0 if dir > 0.0 else 0.0, 0, 0.0 if dir > 0.0 else -18.0)
	_paint_tufts(R, inner, int(world.x / 18.0))
	_paint_specks(R, inner, int(world.x / 60.0))
	var bx := R.randf_range(0.0, 60.0)
	while bx < world.x:
		_bush(Vector2(bx, edge - dir * R.randf_range(4.0, 22.0)), R.randf_range(16.0, 24.0), R)
		bx += R.randf_range(70.0, 150.0)


## filled band between two polylines of the same length
func _band(a: PackedVector2Array, b: PackedVector2Array, col: Color) -> void:
	var poly := a.duplicate()
	for i in range(b.size() - 1, -1, -1):
		poly.append(b[i])
	_cv.draw_colored_polygon(poly, col)


## A dot on the ground. Hundreds of them make up a field, and every draw_circle is a mesh and a draw call of its own (a
## third of a second for the graphics card when a battle opens); small ones are quads that go out together.
func _disc(p: Vector2, r: float, col: Color) -> void:
	if r <= 24.0:
		DrawKit.disc(_cv, p, r, col)
	else:
		_cv.draw_circle(p, r, col)


# ================================================================ drawing (zones and solids)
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
	RenderingServer.canvas_item_add_triangle_array(_cv.get_canvas_item(), idx, verts, cols)


## the polyline shifted sideways by off (positive = left of the direction of travel)
func _offset(pts: PackedVector2Array, off: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var d := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		out.append(pts[i] + Vector2(-d.y, d.x) * off)
	return out


func _outline(pts: PackedVector2Array, col: Color, width: float) -> void:
	var p := pts.duplicate()
	p.append(pts[0])
	_cv.draw_polyline(p, col, width, true)


func _paint_features() -> void:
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
				var pts: PackedVector2Array = z["pts"]
				var hw: float = z["hw"]
				var road: Color = _pal.get("road", SAND)
				_ribbon(pts, hw + 7.0, Color(EARTH, 0.4))
				_ribbon(pts, hw, Color(road, 0.85))
				_ribbon(pts, hw * 0.5, Color(road.lightened(0.1), 0.5))
				# cart ruts and stones on the verge
				for off in [-hw * 0.4, hw * 0.4]:
					_cv.draw_polyline(_offset(pts, off), Color(WOOD, 0.22), 2.5, true)
				_dashes(pts, 38.0, Color(WOOD, 0.2), 3.0, 0.0)
				_road_stones(pts, hw, sd)
			else:
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.03)
				_cv.draw_colored_polygon(b, Color(_pal.get("road", SAND), 0.7))
		"river":
			var water: Color = Color(_pal.get("water", WATER))
			if line:
				var pts: PackedVector2Array = z["pts"]
				var hw: float = z["hw"]
				_ribbon(pts, hw + 15.0, Color(_pal.get("dirt", EARTH), 0.85))   # muddy bank
				_ribbon(pts, hw + 6.0, Color(SAND.lerp(water, 0.25), 0.9))       # wet sand
				_ribbon(pts, hw, water)
				_ribbon(pts, hw * 0.55, water.lightened(0.1))                     # paler middle
				for off in [-hw - 6.0, hw + 6.0]:
					_cv.draw_polyline(_offset(pts, off), Color(INK, 0.45), 2.5, true)
				_ripples_line(pts, hw)
			else:
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.05)
				_cv.draw_colored_polygon(_blob(z["c"], float(z["rx"]) + 12.0, float(z["ry"]) + 12.0, sd, 0.05), Color(_pal.get("dirt", EARTH), 0.8))
				_cv.draw_colored_polygon(b, water)
				_outline(b, Color(INK, 0.45), 2.5)
		"marsh":
			if line:
				_ribbon(z["pts"], float(z["hw"]), Color(MARSH, 0.55))
				return
			_draw_marsh(z)
		"sandbar":
			if line:
				_ribbon(z["pts"], float(z["hw"]), Color(SAND, 0.6))
				return
			var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.12)
			_cv.draw_colored_polygon(b, Color(SAND, 0.75))
			_outline(b, Color(OCHRE, 0.7), 3.0)
		"stakes":
			var R := RandomNumberGenerator.new()
			R.seed = sd
			var box: Rect2 = z["box"]
			if not line:
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.08)
				_cv.draw_colored_polygon(b, Color(EARTH, 0.25))
			var y := box.position.y + 18.0
			while y < box.end.y:
				var x := box.position.x + 18.0
				while x < box.end.x:
					var p := Vector2(x + R.randf_range(-8, 8), y + R.randf_range(-8, 8))
					if _inside_shrunk(z, p, 0.92):
						var a := R.randf_range(-0.4, 0.4)
						_disc(p + Vector2(4, 6), 6.0, Color(INK, 0.18))
						for k in 2:
							var d := Vector2.from_angle(a + PI * 0.25 + k * PI * 0.5) * 11.0
							_cv.draw_line(p - d, p + d, INK, 5.0)
							_cv.draw_line(p - d, p + d, WOOD.lightened(0.15), 2.5)
						_disc(p, 2.5, INK)
					x += 34.0
				y += 30.0
		"trench":
			var pts: PackedVector2Array = z["pts"]
			var hw: float = z["hw"]
			_ribbon(pts, hw * 1.3, Color(EARTH, 0.5))
			var zz := PackedVector2Array()
			for i in pts.size():
				var dn := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
				zz.append(pts[i] + Vector2(-dn.y, dn.x) * hw * 0.38 * (1.0 if i % 2 == 0 else -1.0))
			_cv.draw_polyline(zz, INK, hw * 1.05 + 4.0, true)
			_cv.draw_polyline(zz, Color("2a1a10"), hw * 1.05, true)
			_dashes(pts, 26.0, Color(SAND, 0.75), 5.0, hw * 1.05)
			_dashes(pts, 26.0, Color(SAND, 0.75), 5.0, -hw * 1.05)
		"forest":
			if not line:
				# shade under the canopy, with fallen leaves
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.06)
				_cv.draw_colored_polygon(b, Color(DEEP, 0.32))
				_outline(b, Color(INK, 0.3), 3.0)
				var R := RandomNumberGenerator.new()
				R.seed = sd
				for i in int(float(z["rx"]) * float(z["ry"]) / 900.0):
					var a := R.randf() * TAU
					var p: Vector2 = z["c"] + Vector2(cos(a) * float(z["rx"]), sin(a) * float(z["ry"])) * sqrt(R.randf()) * 0.95
					_disc(p, R.randf_range(1.5, 3.0), Color(OCHRE.darkened(0.2), 0.5))
		"reeds", "grass":
			var col := Color(MARSH.lerp(WATER, 0.3), 0.4) if t == "reeds" else Color(_pal.get("grass", GRASS), 0.55)
			if line:
				_ribbon(z["pts"], float(z["hw"]), col)
			else:
				var b := _blob(z["c"], z["rx"], z["ry"], sd, 0.1)
				_cv.draw_colored_polygon(b, col)
				_outline(b, Color(col.darkened(0.35), 0.4), 2.0)


## marsh: dark wet ground with pools of water, a few reed stems and mud bubbles
func _draw_marsh(z: Dictionary) -> void:
	var sd: int = int(z["seed"])
	var c: Vector2 = z["c"]
	var rx: float = z["rx"]
	var ry: float = z["ry"]
	var b := _blob(c, rx, ry, sd, 0.1)
	var mud := MARSH.lerp(_pal.get("dirt", EARTH), 0.25)
	_cv.draw_colored_polygon(b, Color(mud, 0.75))
	_cv.draw_colored_polygon(_blob(c + Vector2(rx * 0.08, ry * 0.05), rx * 0.7, ry * 0.65, sd + 7, 0.14), Color(Color("3c4a2c"), 0.4))
	_outline(b, Color(INK, 0.5), 3.0)
	var R := RandomNumberGenerator.new()
	R.seed = sd
	var water: Color = Color(_pal.get("water", WATER)).darkened(0.1)
	for i in int(rx * ry / 2200.0) + 3:
		var a := R.randf() * TAU
		var p := c + Vector2(cos(a) * rx, sin(a) * ry) * sqrt(R.randf()) * 0.72
		var pr := R.randf_range(12.0, 26.0)
		var pool := _blob(p, pr, pr * 0.5, R.randi(), 0.16)
		_cv.draw_colored_polygon(pool, Color(water, 0.85))
		_outline(pool, Color(INK, 0.4), 1.5)
		_cv.draw_set_transform(p + Vector2(-pr * 0.2, -pr * 0.12), 0.0, Vector2(1.0, 0.45))
		_cv.draw_arc(Vector2.ZERO, pr * 0.55, PI * 1.1, PI * 1.8, 8, Color(PLUME, 0.6), 2.0)
		_cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if R.randf() < 0.5:
			var q := p + Vector2(pr * R.randf_range(0.8, 1.2), R.randf_range(-6.0, 6.0))
			for s in 3:
				var tip := q + Vector2((s - 1) * 4.0, -12.0 - s % 2 * 5.0)
				_cv.draw_line(q, tip, Color(INK, 0.6), 3.2)
				_cv.draw_line(q, tip, REED.darkened(0.1), 1.6)
		else:
			_cv.draw_arc(p + Vector2(pr * 0.9, 4.0), 2.5, 0.0, TAU, 8, Color(PLUME, 0.5), 1.2)


func _road_stones(pts: PackedVector2Array, hw: float, sd: int) -> void:
	var R := RandomNumberGenerator.new()
	R.seed = sd
	for i in range(1, pts.size() - 1):
		if R.randf() < 0.82:
			continue
		var d := (pts[i + 1] - pts[i - 1]).normalized()
		var side := 1.0 if R.randf() < 0.5 else -1.0
		var p := pts[i] + Vector2(-d.y, d.x) * side * (hw + R.randf_range(2.0, 9.0))
		var r := R.randf_range(3.0, 5.5)
		_disc(p, r + 1.5, Color(INK, 0.55))
		_disc(p, r, Color("c9c0aa"))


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
				_cv.draw_line(p - d * size, p + d * size, col, size * 0.7)
			else:
				_disc(p, size, col)
				_cv.draw_arc(p, size, 0.0, TAU, 10, Color(INK, 0.6), 1.5)
			s += every
		carry = s - l


func _ripples_line(pts: PackedVector2Array, hw: float) -> void:
	var k := 0
	for i in range(0, pts.size() - 1, 3):
		var a := pts[i]
		var d := (pts[mini(i + 1, pts.size() - 1)] - a).normalized()
		var nrm := Vector2(-d.y, d.x)
		var p := a + nrm * hw * (0.45 if k % 2 == 0 else -0.35)
		_cv.draw_line(p - d * 12.0, p + d * 12.0, Color(1, 1, 1, 0.32), 3.0)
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
			_cv.draw_line(a + Vector2(5, 9), b + Vector2(5, 9), Color(INK, 0.2), r * 2.0)
			_cv.draw_line(a, b, INK, r * 2.0 + 6.0)
			_disc(a, r + 3.0, INK)
			_disc(b, r + 3.0, INK)
		1:  # body
			_cv.draw_line(a, b, fill, r * 2.0)
			_disc(a, r, fill)
			_disc(b, r, fill)
		2:  # top: walkway / brick band
			if t == "rampart":
				_cv.draw_line(a, b, SAND.darkened(0.05), r * 0.6)
			elif t == "wall":
				_cv.draw_line(a - nrm * r * 0.25, b - nrm * r * 0.25, Color(OCHRE, 0.6), 4.0)
		3:  # details
			match t:
				"rampart":
					var k := 6.0
					while k < l:
						var p := a + d * k
						_cv.draw_line(p + nrm * r * 0.55, p + nrm * r * 0.95, Color(GRASS, 0.85), 2.0)
						_cv.draw_line(p - nrm * r * 0.55, p - nrm * r * 0.95, Color(GRASS, 0.85), 2.0)
						k += 14.0
				"wall":
					var k := 8.0
					while k < l - 4.0:
						var p := a + d * k + nrm * r * 0.55
						_cv.draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), TERRA.darkened(0.3))
						k += 22.0
				"palisade":
					var k := 0.0
					var sr := maxf(5.0, r * 0.85)
					while k <= l:
						var p := a + d * k
						_disc(p, sr + 1.5, INK)
						_disc(p, sr, WOOD.lightened(0.18))
						_disc(p + Vector2(-1, -1), sr * 0.4, Color(SAND, 0.9))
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
	_cv.draw_colored_polygon(sh, Color(INK, 0.3))
	_cv.draw_colored_polygon(poly, SLATE)
	var hi := PackedVector2Array()
	for p in poly:
		hi.append(c + (p - c) * 0.58 + Vector2(-r * 0.18, -r * 0.24))
	_cv.draw_colored_polygon(hi, Color("c9d2d8"))
	_outline(poly, INK, 3.0)
	_cv.draw_line(c + Vector2(-r * 0.1, r * 0.1), c + Vector2(r * 0.4, r * 0.45), Color(INK, 0.5), 2.0)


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
	_cv.draw_colored_polygon(sh, Color(INK, 0.3))
	_cv.draw_colored_polygon(PackedVector2Array([corners[0], corners[1], ridge_b, ridge_a]), THATCH.lightened(0.18))
	_cv.draw_colored_polygon(PackedVector2Array([corners[3], ridge_a, ridge_b, corners[2]]), THATCH.darkened(0.12))
	_cv.draw_colored_polygon(PackedVector2Array([corners[0], ridge_a, corners[3]]), THATCH)
	_cv.draw_colored_polygon(PackedVector2Array([corners[1], corners[2], ridge_b]), THATCH.darkened(0.05))
	_outline(corners, INK, 3.0)
	_cv.draw_line(ridge_a, ridge_b, INK, 3.0)
	for p in [corners[0], corners[1], corners[2], corners[3]]:
		_cv.draw_line(p, ridge_a if p == corners[0] or p == corners[3] else ridge_b, Color(INK, 0.7), 2.0)
	# thatch strokes
	for i in 4:
		var k := (float(i) + 0.5) / 4.0
		var p := corners[0].lerp(corners[1], k)
		_cv.draw_line(p, p.lerp(ridge_a.lerp(ridge_b, k), 0.7), Color(INK, 0.25), 1.5)


func _draw_big_tree(s: Dictionary) -> void:
	var c: Vector2 = s["a"]
	var r: float = s["r"]
	var R := RandomNumberGenerator.new()
	R.seed = int(s["seed"])
	var cr := r * 2.1
	_disc(c + Vector2(8, 12), cr, Color(INK, 0.25))
	# trunk and roots peeking out under the crown
	for i in 5:
		var a := PI * 0.15 + PI * 0.7 * float(i) / 4.0
		_cv.draw_line(c, c + Vector2.from_angle(a) * cr * 1.05, INK, 9.0)
		_cv.draw_line(c, c + Vector2.from_angle(a) * cr * 1.02, TERRA, 5.0)
	var lobes: Array = []
	for i in 7:
		var a := TAU * float(i) / 7.0 + R.randf_range(-0.2, 0.2)
		lobes.append({"p": c + Vector2.from_angle(a) * cr * 0.55 + Vector2(0, -r * 0.3), "r": cr * R.randf_range(0.5, 0.62)})
	lobes.append({"p": c + Vector2(0, -r * 0.3), "r": cr * 0.6})
	for l in lobes:
		_disc(l["p"], float(l["r"]) + 3.0, INK)
	for l in lobes:
		_disc(l["p"], float(l["r"]), DEEP.lerp(MOSS, 0.55))
	for l in lobes:
		_disc((l["p"] as Vector2) + Vector2(-5, -6), float(l["r"]) * 0.45, Color(LEAF, 0.7))


## forest trees, back to front: ground shadows first, then per tree a trunk and a crown of
## overlapping lobes (ink rim, fill, sunlit top-left, shaded underside)
func _draw_crowns() -> void:
	if trees.is_empty():
		return
	for t in trees:
		var r: float = t["r"]
		_cv.draw_set_transform((t["p"] as Vector2) + Vector2(r * 0.35, r * 0.85), 0.0, Vector2(1.0, 0.42))
		_disc(Vector2.ZERO, r * 1.15, Color(INK, 0.22))
	_cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for t in trees:
		var p: Vector2 = t["p"]
		var r: float = t["r"]
		var col: Color = t["c"]
		var sd := int(p.x * 7.0 + p.y * 13.0)
		# trunk peeking out below the crown
		var trunk := Rect2(p + Vector2(-r * 0.13, r * 0.2), Vector2(r * 0.26, r * 0.85))
		_cv.draw_rect(trunk.grow(2.0), INK)
		_cv.draw_rect(trunk, WOOD)
		_cv.draw_rect(Rect2(trunk.position, Vector2(trunk.size.x * 0.35, trunk.size.y)), WOOD.lightened(0.2))
		var lobes := [
			[Vector2(-r * 0.45, r * 0.02), r * 0.6],
			[Vector2(r * 0.45, r * 0.06), r * 0.58],
			[Vector2(r * 0.05 * float(sd % 3 - 1), -r * 0.42), r * 0.62],
			[Vector2(0, r * 0.1), r * 0.66],
		]
		for l in lobes:
			_disc(p + (l[0] as Vector2), float(l[1]) + 3.0, INK)
		for l in lobes:
			_disc(p + (l[0] as Vector2), float(l[1]), col)
		# shaded underside, then light on the upper left
		_cv.draw_arc(p + Vector2(0, r * 0.12), r * 0.58, 0.35, PI - 0.35, 10, Color(col.darkened(0.3), 0.8), r * 0.16)
		for l in lobes:
			var lp: Vector2 = p + (l[0] as Vector2) + Vector2(-float(l[1]) * 0.25, -float(l[1]) * 0.3)
			_disc(lp, float(l[1]) * 0.42, Color(col.lightened(0.22), 0.75))
		# a few leaf marks
		for k in 3:
			var a := 0.6 + k * 1.7 + float(sd % 5) * 0.3
			var q := p + Vector2.from_angle(a) * r * 0.45
			_cv.draw_arc(q, r * 0.16, PI * 1.1, PI * 1.9, 5, Color(INK, 0.35), 1.6)


## Reed / grass clumps as one mesh for the Sway child: every blade is a quad with its colour in the vertices.
## UV.x = phase of the clump, UV.y = how far this end swings (px); the foot of a blade stays put.
## Four layers, back to front: ink outline, blade, dark plume, light plume.
func _build_sway() -> void:
	if clumps.is_empty():
		sway.setup(null, Rect2(), Rect2())
		return
	var quads := 0
	for c in clumps:
		var n: int = c["n"]
		quads += n * 2 + (((n + 1) >> 1) * 2 if c["reed"] else 0)
	var pos := PackedVector2Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	pos.resize(quads * 4)
	col.resize(quads * 4)
	uv.resize(quads * 4)
	idx.resize(quads * 6)
	var outline := Color(INK, 0.75)
	var grass := GRASS.lightened(0.1)
	var plume_dark := Color(INK, 0.6)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	var v := 0
	for layer in 4:
		for c in clumps:
			var reed: bool = c["reed"]
			if layer >= 2 and not reed:
				continue
			var p: Vector2 = c["p"]
			var n: int = c["n"]
			var ln: float = c["len"]
			var ph: float = c["ph"]
			var still := Vector2(ph + p.x * 0.004, 0.0)
			var swing := Vector2(still.x, ln * 0.09)
			var tint: Color = [outline, REED if reed else grass, plume_dark, PLUME][layer]
			var half: float = [2.25, 1.1, 3.6, 2.6][layer]
			for i in range(0, n, 1 if layer < 2 else 2):
				var ang := -PI * 0.5 + (float(i) - float(n - 1) * 0.5) * 0.2
				var a := p
				var b := p + Vector2.from_angle(ang) * ln * (0.75 + 0.25 * sin(float(i) * 2.3 + ph))
				var side := Vector2(half, 0.0)
				if layer < 2:
					side = Vector2.from_angle(ang + PI * 0.5) * half
				else:
					var h := Vector2(0, 3.0 if layer == 2 else 1.8)
					a = b - h
					b += h
				pos[v] = a + side
				pos[v + 1] = b + side
				pos[v + 2] = b - side
				pos[v + 3] = a - side
				var foot := still if layer < 2 else swing
				uv[v] = foot
				uv[v + 1] = swing
				uv[v + 2] = swing
				uv[v + 3] = foot
				for k in 4:
					col[v + k] = tint
				var q := (v >> 2) * 6
				idx[q] = v
				idx[q + 1] = v + 1
				idx[q + 2] = v + 2
				idx[q + 3] = v
				idx[q + 4] = v + 2
				idx[q + 5] = v + 3
				v += 4
				lo = lo.min(a).min(b)
				hi = hi.max(a).max(b)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	sway.setup(m, Rect2(lo, hi - lo).grow(8.0), Rect2(Vector2.ZERO, world))  # 8 px: swing (at most 3.3) + line width
