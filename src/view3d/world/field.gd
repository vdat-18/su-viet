extends MeshInstance3D
## What the map of a battle has besides flat ground. Reads the 2D terrain (src/game/terrain.gd) ONCE and never writes to it:
## whatever blocks or hides there stands here, in the same place and as wide. docs/ui/18-ban-3d.md, "Viết một cảnh".
##   setup(run, scene)   colours and one mesh for everything flat: roads, streams, marsh, trenches, sandbanks, shade, hills
##   props()             rows like land.props(): rocks, walls, huts, woods, reeds, stakes, the belt round the map, scene.props
##   step(v, dt, calm)   the water runs, the fog and the thinned-out crowns follow the hero, weather
##   lift(p)             metres the ground is higher at battle position p (only on scene.mounds)
## `scene` = src/data/view3d/<battle>.json; every key may be missing.

const Coords := preload("res://src/view3d/coords.gd")
const Models := preload("res://src/view3d/models.gd")
const MeshKit := preload("res://src/view3d/mesh_kit.gd")
const Paint := preload("res://src/view3d/paint.gd")
const Air := preload("res://src/view3d/world/air.gd")
const M := Coords.M
enum { GROUND, ROAD, STREAM, MARSH, TRENCH, SANDBANK, WOOD, REEDS, TRODDEN, PADDY }   # land.gdshader, UV2.x; PADDY + 0..3 = the stage of models/field.gd
const ORDER := {"river": STREAM, "sandbar": SANDBANK, "marsh": MARSH, "forest": WOOD, "reeds": REEDS, "grass": REEDS, "stakes": TRODDEN, "road": ROAD, "trench": TRENCH}
const WALL := {"palisade": "wall/0", "rampart": "wall/1", "wall": "wall/3"}
const ROUND := {"hut": "hut/0", "tree": "tree/3"}
const SPARE := {"wall": "", "hut": "house", "reeds": "mangrove", "tree_light": "tree", "rock": "hill"}   # until a model exists
const TALLEST := 3.0      # metres: a wall must not hide who stands behind it
const CLEAR := 26.0       # metres round the hero without fog (run.gd hides units from there on)
const THIN := -1.0        # custom.y of things that open up where they cover the hero (toon.gdshader)
const LAMPS := 6          # of the shaders toon and land
const SHORE := 0.45       # where sandbanks end, metres above the water

var run
var scene := {}
var terrain
var flat := true
var size := Vector2(2240, 1260)
var mounds: Array = []        # [a, b (battle px), r (m), h (m)]
var air: Air                  # weather, fire, shells (world/air.gd)
var ground_mat: ShaderMaterial
var counts := {}              # kind -> how many, for tests and tuning
var _v: Node
var _clock := 0.0
var _draped := false
var _out: Array = []
const LAMPLIGHT := Vector3(1.62, 1.12, 0.60)   # what a lamp makes of the colours round it
var _lamps: Array[Vector4] = []   # asked for in this frame
var _lit := false

var _pos := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _idx := PackedInt32Array()


func setup(r, scene_: Dictionary) -> void:
	run = r
	scene = scene_
	terrain = run.terrain
	flat = run.land
	size = Vector2(run.WW, run.WH)
	_v = get_parent()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mounds.clear()
	for q: Dictionary in scene.get("mounds", []):
		var a := _at(q["at"])
		mounds.append([a, _at(q["to"]) if q.has("to") else a, float(q["r"].max() if q.get("r") is Array else q.get("r", 10.0)), float(q.get("h", 1.5))])
	var land = _v.get("land_") if _v != null else null
	if land != null:
		ground_mat = land.mat
		_colour(ground_mat)
	air = Air.new()
	add_child(air)
	air.weather(scene.get("fx", {}))
	if _v != null and _v.get("fx") != null and "air" in _v.fx:
		_v.fx.air = air      # view3d and the rules ask fx3d.gd for a fire or a shell
	_lay()


## Battle position of a fraction of the map.
func _at(a: Array) -> Vector2:
	return Vector2(float(a[0]) * size.x, float(a[1]) * size.y)


# ---------------------------------------------------------------- colours

func _colour(m: ShaderMaterial) -> void:
	var g: Dictionary = scene.get("ground", {})
	if flat:   # the colours of the painted map, a little fresher: paper and light take some of it away
		var pal: Dictionary = terrain._pal if terrain != null else {}
		var base: Color = pal.get("base", Color("c0a066"))
		var green: Color = pal.get("grass", Color("8f9a50"))
		var given := {"grass": base.lerp(Color("a9b05c"), 0.5), "grass2": green.lerp(Color("84964a"), 0.35),
			"earth": pal.get("dirt", Color("b08a5a")), "road": pal.get("road", Color("dcc68e")), "stream": pal.get("water", Color("4f8f9a")), "mist": Color("e6d8b0")}
		for key: String in given:
			m.set_shader_parameter(key, Paint.mixed(key, given[key]))
		m.set_shader_parameter("mud", Color("7d6844"))
		m.set_shader_parameter("haze", 1.0)
	for key: String in ["grass", "grass2", "earth", "road", "mist", "mud"]:
		if g.has(key):
			m.set_shader_parameter(key, Paint.mixed(key, Color(str(g[key]))))
	var w: Dictionary = scene.get("water", {})
	if w.has("tone"):
		m.set_shader_parameter("stream", Color(str(w["tone"])))


## The sheet with the warnings and every shadow follow the same hills (flat.gdshader), so a circle still covers what it hits.
func _drape(v) -> void:
	_draped = true
	if mounds.is_empty() or v.get("ground") == null or v.fx == null:
		return
	var at: Array[Vector4] = []
	var big := PackedVector2Array()
	for m: Array in mounds.slice(0, 4):
		at.append(Vector4(m[0].x * M, m[0].y * M, m[1].x * M, m[1].y * M))
		big.append(Vector2(m[2], m[3]))
	while at.size() < 4:
		at.append(Vector4.ZERO)
		big.append(Vector2(1, 0))
	var sheet: PlaneMesh = v.ground.multimesh.mesh
	sheet.subdivide_width = 71
	sheet.subdivide_depth = 47
	for m: ShaderMaterial in [sheet.material, (v.fx.flats.multimesh.mesh as PlaneMesh).material, (air.quads.multimesh.mesh as PlaneMesh).material]:
		m.set_shader_parameter("mound_at", at)
		m.set_shader_parameter("mound_size", big)


func lift(p: Vector2) -> float:
	var y := 0.0
	for m: Array in mounds:
		y = maxf(y, _hill(m, p))
	return y


static func _hill(m: Array, p: Vector2) -> float:
	var q := p if m[0] == m[1] else Geometry2D.get_closest_point_to_segment(p, m[0], m[1])
	if m[0] == m[1]:
		q = m[0]
	return float(m[3]) * smoothstep(1.0, 0.3, p.distance_to(q) * M / float(m[2]))


# ---------------------------------------------------------------- what lies flat: one mesh, the program of the ground

func _lay() -> void:
	_pos.clear()
	_uv.clear()
	_uv2.clear()
	_idx.clear()
	for m: Array in mounds:
		_mound(m)
	var up := 0.004
	for q: Dictionary in scene.get("patches", []) if flat else []:   # a yard, a threshing floor: looks only, blocks nobody
		var kind: int = {"road": ROAD, "marsh": MARSH, "sandbank": SANDBANK, "wood": WOOD}.get(str(q.get("kind", "")), TRODDEN)
		_blob(_at(q["at"]), float(q["r"][0]), float(q["r"][1]), kind, up, hash(str(q["at"])) % 1000)
		up += 0.008      # the next one lies on it
	if flat and _v != null and _v.get("extras") != null:
		for z: Dictionary in _v.extras.lay():
			_strip(z["pts"], float(z["hw"]) * M, ORDER.get(str(z["t"]), ROAD), 0.075)
	if terrain != null:
		var layer := 0
		for t: String in ORDER:
			layer += 1
			for z: Dictionary in terrain.zones:
				if str(z["t"]) != t:
					continue
				if not flat and t != "sandbar":
					continue
				if z["kind"] == "line":
					_strip(z["pts"], float(z["hw"]) * M, ORDER[t], layer * 0.008)
				else:
					_blob(z["c"], float(z["rx"]) * M, float(z["ry"]) * M, ORDER[t], layer * 0.008, int(z["seed"]))
		if flat:
			for s: Dictionary in terrain.solids:
				if int(s["kind"]) == 0:
					_blob(s["a"], float(s["r"]) * M + 0.7, float(s["r"]) * M + 0.7, TRODDEN, layer * 0.008 + 0.01, int(s["seed"]))
				else:
					_strip(PackedVector2Array([s["a"], (s["a"] + s["b"]) * 0.5, s["b"]]), float(s["r"]) * M + 0.5, TRODDEN, layer * 0.008 + 0.01)
	for q: Dictionary in scene.get("paint", []):
		_paint(q)
	for q: Dictionary in scene.get("props", []) if flat else []:
		if _is_plot(str(q["m"])):
			_plot(_at(q["at"]), float(q.get("s", 1.0)), deg_to_rad(float(q.get("turn", 0.0))), int(str(q["m"]).get_slice("/", 1)))
	if _idx.is_empty():
		mesh = null
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _pos
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TEX_UV2] = _uv2
	arr[Mesh.ARRAY_INDEX] = _idx
	var a := ArrayMesh.new()
	a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh = a
	material_override = ground_mat


## scene.paint: water, a road, sand ... that only this picture has; the rules know nothing of it, so nothing deep or steep.
## {"t": a kind of ORDER, "pts": [[x, y], ...], "w": metres to each side} or {"t", "at": [x, y], "r": [metres, metres]}
func _paint(q: Dictionary) -> void:
	var kind: int = ORDER.get(str(q.get("t", "road")), ROAD)
	var y := float(q.get("y", 0.005))
	if q.has("pts"):
		var curve := Curve2D.new()
		for a: Array in q["pts"]:
			curve.add_point(_at(a))
		_strip(curve.get_baked_points() if q["pts"].size() > 1 else PackedVector2Array(), float(q.get("w", 5.0)), kind, y)
	else:
		_blob(_at(q["at"]), float(q["r"][0]), float(q["r"][1]), kind, y, int(q.get("seed", 7)))


func _corner(p: Vector2, y: float, run_: Vector2, kind: int, e: float) -> void:
	var up := lift(p)
	_pos.append(Coords.to3(p, y + up + (_rise(p) if flat else 0.0) + (0.14 * minf(1.0, up) if kind != GROUND else 0.0)))
	_uv.append(run_)
	_uv2.append(Vector2(kind, e))


## Along a line: `w` metres to each side, and a margin the shader tears the edge in.
func _strip(line: PackedVector2Array, w: float, kind: int, y: float) -> void:
	var pts := PackedVector2Array()
	for p in line:   # the smoothed line has a point every 24 px; streams and roads do not need them all
		if pts.is_empty() or p.distance_to(pts[-1]) > (34.0 if mounds.is_empty() else 16.0) or p == line[-1]:
			pts.append(p)
	if pts.size() < 2:
		return
	var beyond := PackedFloat32Array()   # metres past the end of the line: a road that stops on the field gets a round end
	beyond.resize(pts.size())
	if flat and kind != TRENCH:
		for last: bool in [true, false]:
			var end := pts[-1] if last else pts[0]
			var way := (end - (pts[-2] if last else pts[1])).normalized()
			var near := 140.0 if kind == STREAM else 30.0   # no brook begins out of nothing a few steps from the edge
			var out := not Rect2(Vector2.ONE * near, size - Vector2.ONE * near * 2.0).has_point(end)
			for k: float in ([9.0, 15.0, 21.0, 28.0, 36.0, 46.0, 58.0, 70.0] if out else [w * 0.5, w, w + 1.4]):   # one that leaves the map runs on out of the picture
				var p := end + way * k / M
				pts.insert(pts.size() if last else 0, p)
				beyond.insert(beyond.size() if last else 0, 0.0 if out else k)
	var margin: float = {STREAM: 2.2, ROAD: 0.8, TRENCH: 0.0}.get(kind, 1.2)
	# distance across, height
	var across: Array = [[-w - margin, 0.0], [0.0, 0.0], [w + margin, 0.0]]
	if kind == TRENCH:
		across = [[-w - 1.1, 0.0], [-w - 0.1, 0.7], [-w + 0.7, 0.55], [-w + 1.1, 0.03], [w - 1.1, 0.03], [w - 0.7, 0.55], [w + 0.1, 0.7], [w + 1.1, 0.0]]
	elif not mounds.is_empty():   # bends over a hill with the ground under it
		across.clear()
		for i in 9:
			across.append([(w + margin) * (i - 4) / 4.0, 0.0])
	var shut := [false, false]   # a trench that ends on the field: earth closes round it
	if kind == TRENCH and flat:
		for last: bool in [true, false]:
			var end := pts[-1] if last else pts[0]
			if not Rect2(Vector2.ZERO, size).has_point(end):
				continue
			var way := (end - (pts[-2] if last else pts[1])).normalized()
			shut[int(last)] = true
			for k: float in [0.9, 1.9]:
				pts.insert(pts.size() if last else 0, end + way * k / M)
				beyond.insert(beyond.size() if last else 0, 0.0)
	var n := across.size()
	var first := _pos.size()
	var far := 0.0
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := Vector2(-d.y, d.x)
		if i > 0:
			far += pts[i].distance_to(pts[i - 1]) * M
		var from_end := mini(i if shut[0] else 9, pts.size() - 1 - i if shut[1] else 9)
		if from_end < 2:
			for j in n:
				var q: Array = across[j]
				var x := float(q[0]) * (0.55 if from_end == 0 else 0.92)
				_corner(pts[i] + side * x / M, y + (0.0 if from_end == 0 else maxf(float(q[1]), 0.62 if absf(q[0]) < w else 0.0)), Vector2(far, x), kind, 0.0 if from_end == 0 else minf(1.1, w + 1.1 - absf(q[0])))
			continue
		for q: Array in across:
			_corner(pts[i] + side * float(q[0]) / M, y + float(q[1]), Vector2(far, q[0]), kind, w - Vector2(q[0], beyond[i]).length() if kind != TRENCH else w + 1.1 - absf(q[0]))
	for i in pts.size() - 1:
		for j in n - 1:
			var a := first + i * n + j
			_idx.append_array([a, a + n, a + n + 1, a, a + n + 1, a + 1])


## A patch round `c`, its outline a little uneven, always the same for the same seed.
func _blob(c: Vector2, rx: float, ry: float, kind: int, y: float, seed_: int) -> void:
	var sides := clampi(int((rx + ry) * 1.4), 14, 40)
	var margin := 1.2
	var small := minf(rx, ry)
	var hump := 0.0 if kind != SANDBANK else SHORE
	var rings: Array = [0.0, 0.55, 1.0] if mounds.is_empty() else [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
	var first := _pos.size()
	var ph := float(seed_ % 628) * 0.01
	for k: float in rings:
		for i in sides:
			var a := TAU * i / sides
			var wob := 1.0 + k * (0.05 * sin(a * 3.0 + ph) + 0.03 * sin(a * 5.0 + ph * 2.0))
			var way := Vector2(cos(a) * (rx * k + margin * k), sin(a) * (ry * k + margin * k)) * wob
			var h := hump * (1.0 - k * k * 2.2) if hump > 0.0 else 0.0
			_corner(c + way / M, y + h, Vector2(a * (rx + ry) * 0.5, way.y), kind, small * (1.0 - k) - margin * k)
	for j in rings.size() - 1:
		for i in sides:
			var a := first + j * sides + i
			var b := first + j * sides + (i + 1) % sides
			_idx.append_array([a, b + sides, b, a, a + sides, b + sides])


static func _is_plot(key: String) -> bool:
	return key.get_slice("/", 0) == "field" and int(key.get_slice("/", 1)) < 4


## A plot of wet rice: a low bank of mud all round it, water, mud or straw in it (land.gdshader). Its plants stand there as a
## model of their own (models/field.gd, 4-7). Plots laid side by side share the bank between them.
func _plot(c: Vector2, s: float, turn: float, stage: int) -> void:
	var half := Vector2(5.62, 4.12)
	var first := _pos.size()
	# metres in from the edge, height
	var rings: Array = [[0.0, -0.03], [0.30, 0.34], [0.74, 0.34], [1.02, 0.0]]
	for q: Array in rings:
		for i in 4:
			var at := Vector2(1.0 if i in [1, 2] else -1.0, 1.0 if i > 1 else -1.0) * (half - Vector2.ONE * float(q[0]))
			_corner(c + at.rotated(-turn) * s / M, 0.07 + float(q[1]), at, PADDY + stage, q[0])
	for j in 3:
		for i in 4:
			var a := first + j * 4 + i
			var b := first + j * 4 + (i + 1) % 4
			_idx.append_array([a, b, b + 4, a, b + 4, a + 4])
	# the floor: a ridge line in the middle carries the distance from the banks
	var l := _pos.size()
	var deep := half.y - 1.0
	for x: float in [-1.0, 1.0]:
		var at := Vector2(x * (half.x - 1.0 - deep), 0.0)
		_corner(c + at.rotated(-turn) * s / M, 0.07, at, PADDY + stage, 1.0 + deep)
	var r := first + 12
	_idx.append_array([r, r + 1, l + 1, r, l + 1, l, r + 1, r + 2, l + 1, r + 2, r + 3, l, r + 2, l, l + 1, r + 3, r, l])


func _mound(m: Array) -> void:
	var r: float = m[2]
	var a: Vector2 = m[0]
	var b: Vector2 = m[1]
	var first := _pos.size()
	var along := (b - a).normalized() if a != b else Vector2.RIGHT
	var side := Vector2(-along.y, along.x)
	var steps := maxi(1, int(a.distance_to(b) * M / 1.6))
	var nx := steps + 17          # columns: two round ends and the length between them
	var ny := 23
	for i in nx:
		var u: float
		if i < 9:
			u = lerpf(-r, 0.0, i / 8.0) / M
		elif i >= nx - 8:
			u = a.distance_to(b) + lerpf(0.0, r, (i - nx + 9) / 8.0) / M
		else:
			u = a.distance_to(b) * (i - 8) / steps
		for j in ny:
			var p := a + along * u + side * lerpf(-r, r, j / (ny - 1.0)) / M
			_corner(p, -0.02, Vector2.ZERO, GROUND, 0.0)
	for i in nx - 1:
		for j in ny - 1:
			var q := first + i * ny + j
			_idx.append_array([q, q + ny, q + ny + 1, q, q + ny + 1, q + 1])


# ---------------------------------------------------------------- what stands

## [model, variant, transform, tint (alpha = weight of the ink line), haze 0..1, left out with lighter effects, THIN or 0]
func props() -> Array:
	_out = []
	counts.clear()
	var land = _v.get("land_") if _v != null else null
	if land != null and land.home:   # Bạch Đằng 938 has its own banks (world/land.gd)
		_dress()
		return _out
	if terrain != null:
		for s: Dictionary in terrain.solids:
			if int(s["kind"]) == 0:
				_stone(s)
			else:
				_wall(str(s["t"]), s["a"], s["b"], float(s["r"]))
		_wood()
		_reeds()
		for z: Dictionary in terrain.zones:
			if str(z["t"]) == "stakes":
				_stakes(z)
		if flat:
			_rim()
	_dress()
	return _out


## "model/variant" for a kind of terrain: scene.features, else `usual`. Empty = not drawn.
func _look(kind: String, usual: String) -> String:
	var f = scene.get("features", {}).get(kind)
	if f is String:
		return "" if f == "none" else f
	return str(f.get("m", usual)) if f is Dictionary else usual


func _feature(kind: String, key: String, usual: float) -> float:
	var f = scene.get("features", {}).get(kind)
	return float(f.get(key, usual)) if f is Dictionary else usual


static func exists(id: String) -> bool:
	return id != "" and ResourceLoader.exists("res://src/view3d/models/%s.gd" % id)


## Name and variant, with a stand-in while nobody has made that model yet.
func _pick(key: String) -> Array:
	var id := key.get_slice("/", 0)
	var n := int(key.get_slice("/", 1)) if key.contains("/") else 0
	if not exists(id):
		var spare: String = SPARE.get(id, "")
		if exists(spare):
			return [spare, {"mangrove": 1, "hill": 1}.get(spare, 0)]
		return [id, n]
	return [id, n if n < Models.variants(id) else 0]


## Size of a model; SIZES, where a file has it, gives each of its kinds its own.
func _span(id: String, variant := 0) -> Vector3:
	if not exists(id):
		return Vector3(4, 2, 4)
	var each: Array = Models.file(id).get_script_constant_map().get("SIZES", [])
	return each[variant] if variant < each.size() else Models.file(id).SIZE


func _put(what: Array, p: Vector2, scale_: Vector3, turn: float, tint := Color.WHITE, haze := 0.0, extra := false, thin := 0.0, y := 0.0) -> void:
	var at := Coords.to3(p, y + lift(p) + (_rise(p) if flat else _bank(p)))
	_out.append([what[0], what[1], Transform3D(Basis(Vector3.UP, turn).scaled_local(scale_), at), Color(tint.r, tint.g, tint.b, 1.0 - haze), haze, extra, thin])


## Beyond the edges of a field the land goes up (world/land.gd).
func _rise(p: Vector2) -> float:
	var land = _v.get("land_") if _v != null else null
	return land.height(p) if land != null and land.flat else 0.0


## On a river the same solids stand on the slope of the bank or in the shallows.
func _bank(p: Vector2) -> float:
	var land = _v.get("land_") if _v != null else null
	return maxf(land.height(p), -0.5) if land != null else 0.0


## Rock, hut, big tree: its foot is exactly the circle that blocks.
func _stone(s: Dictionary) -> void:
	var t := str(s["t"])
	var sd := int(s["seed"])
	var odd := float(sd % 997) / 997.0
	var key := _look(t, "rock/%d" % (sd % 3) if t == "rock" else str(ROUND.get(t, "rock/0")))
	if key == "":
		return
	var what := _pick(key)
	var r := float(s["r"]) * M
	var span := _span(what[0], what[1])
	var up := _feature(t, "scale", 1.0)
	counts[t] = int(counts.get(t, 0)) + 1
	var tone := lerpf(0.92, 1.05, odd)
	if t == "tree":   # the circle is its roots: the crown hangs over, but not as tall as it would grow
		var s_ := r * 3.2 / maxf(span.x, span.z)
		_put(what, s["a"], Vector3(s_, minf(s_, 10.5 / span.y) * up, s_), odd * TAU, Color(tone, tone, tone), 0.0, false, THIN)
		return
	var s2 := r * 2.0 / maxf(span.x, span.z)
	if t == "hut":
		_put(what, s["a"], Vector3(s2, s2 * up, s2), -(float(sd % 100) * 0.004 - 0.2) + deg_to_rad(_feature(t, "turn", 0.0)), Color(tone, tone, tone), 0.0, false, THIN)
	else:
		_put(what, s["a"], Vector3(s2, s2 * up * lerpf(0.9, 1.3, odd), s2), odd * TAU, Color(tone, tone, tone), 0.0, false, THIN)


## a -> b in pieces of about four metres that close up; as thick as the rules say, as high as one can still see over.
func _wall(t: String, a: Vector2, b: Vector2, r: float, extra := false) -> void:
	var key := _look(t, str(WALL.get(t, "wall/0")))
	if key == "":
		return
	var what := _pick(key)
	var span := _span(what[0], what[1])
	var level: bool = span.x >= span.z or (exists(what[0]) and Models.file(what[0]).get_script_constant_map().has("STEP"))   # lies along X
	var piece := span.x if level else span.z
	var thick := span.z if level else span.x
	var d := (b - a).normalized()
	a -= d * r * 0.6          # the rounded ends of what blocks
	b += d * r * 0.6
	var long := a.distance_to(b) * M
	var n := maxi(1, roundi(long / piece))
	var along := long / n / piece
	var wide := clampf(r * 2.0 * M / thick, 0.6, 2.4)
	var high := minf(lerpf(1.0, wide, 0.5), TALLEST / span.y) * _feature(t, "scale", 1.0)
	var turn := -d.angle() + (0.0 if level else PI * 0.5)
	var sc := Vector3(along, high, wide) if level else Vector3(wide, high, along)
	var f = scene.get("features", {}).get(t)
	var tint := Color(str(f.get("tint", "#ffffff"))) if f is Dictionary else Color.WHITE   # burnt earth instead of grass (ep25)
	for i in n:
		_put(what, a.lerp(b, (i + 0.5) / n), sc, turn, tint, 0.0, extra, THIN)
	counts[t] = int(counts.get(t, 0)) + n


func _wood() -> void:
	var key := _look("forest", "tree_light/0")
	if key == "" or terrain.trees.is_empty():
		return
	var what := _pick(key)
	var wide := maxf(_span(what[0], what[1]).x, _span(what[0], what[1]).z)
	var k := _feature("forest", "scale", 1.0)
	var i := 0
	for t: Dictionary in terrain.trees:
		i += 1
		var p: Vector2 = t["p"]
		if _cleared(p):
			continue
		var odd := fposmod(p.x * 0.137 + p.y * 0.271, 1.0)
		var s := float(t["r"]) * M * 2.1 / wide * k
		var tone := lerpf(0.86, 1.06, odd)
		_put(what, p, Vector3(s, s * lerpf(0.85, 1.12, fposmod(odd * 7.0, 1.0)), s), odd * TAU * 3.0, Color(tone, tone, tone * lerpf(0.9, 1.05, odd)), 0.0, i % 3 == 0, THIN)
	counts["forest"] = i


## scene.clear: [[x, y, metres], ...]: no tree of a wood is drawn there, where a rule has its own house (ep21b).
func _cleared(p: Vector2) -> bool:
	for c: Array in scene.get("clear", []):
		if p.distance_to(_at(c)) * M < float(c[2]):
			return true
	return false


func _reeds() -> void:
	var n := 0
	for c: Dictionary in terrain.clumps:
		var t := "reeds" if c["reed"] else "grass"
		var key := _look(t, "reeds/0" if c["reed"] else "reeds/1")
		if key == "":
			continue
		n += 1
		var what := _pick(key)
		var p: Vector2 = c["p"]
		var s: float = float(c["len"]) / (30.0 if c["reed"] else 22.0) * 1.15 * _feature(t, "scale", 1.0)
		var tone := lerpf(0.9, 1.08, fposmod(float(c["ph"]), 1.0))
		_put(what, p, Vector3.ONE * s, c["ph"], Color(tone, tone, tone), 0.0, n % 3 == 0, THIN)
	counts["reeds"] = n
	if not flat:
		return
	var sedge := _look("marsh", "reeds/2")
	for z: Dictionary in terrain.zones:
		if str(z["t"]) != "marsh" or z["kind"] == "line" or sedge == "":
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = int(z["seed"])
		var every := _feature("marsh", "every", 62.0)
		for i in int(float(z["rx"]) * float(z["ry"]) * PI / every / every):
			var p: Vector2 = z["c"] + Vector2.from_angle(rng.randf() * TAU) * Vector2(z["rx"], z["ry"]) * sqrt(rng.randf()) * 0.95
			_put(_pick(sedge), p, Vector3.ONE * rng.randf_range(0.8, 1.25), rng.randf() * TAU, Color.WHITE, 0.0, i % 3 == 0)


func _stakes(z: Dictionary) -> void:
	var key := _look("stakes", "stake/2" if exists("stake") and Models.variants("stake") > 2 else "stake/0")
	if key == "":
		return
	var what := _pick(key)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(z["seed"])
	var every := _feature("stakes", "every", 50.0)
	var box: Rect2 = z["box"]
	var y := box.position.y + every * 0.4
	var row := 0
	while y < box.end.y:
		var x := box.position.x + every * (0.25 if row % 2 == 0 else 0.75)
		while x < box.end.x:
			var p := Vector2(x + rng.randf_range(-8, 8), y + rng.randf_range(-8, 8))
			var turn := rng.randf_range(-0.5, 0.5)
			if terrain._inside_shrunk(z, p, 0.92):
				_put(what, p, Vector3.ONE * 0.9, turn)
			x += every
		y += every * 0.85
		row += 1


## Round the map: a rampart or a fence where the 2D map has one, else a belt of growth that leaves the roads open. High
## behind (north), low in front (south), so that nobody is hidden by the frame.
func _rim() -> void:
	var w := size.x
	var h := size.y
	if terrain._edge in ["palisade", "rampart"]:
		var r: float = float(terrain.WALLS[terrain._edge]) * h
		var c := [Vector2(-14, -14), Vector2(w + 14, -14), Vector2(w + 14, h + 14), Vector2(-14, h + 14)]
		for i in 4:
			var a: Vector2 = c[i]
			var b: Vector2 = c[(i + 1) % 4]
			var from := a
			var steps := int(a.distance_to(b) / 40.0)
			var open := false
			for k in steps + 1:
				var p := a.lerp(b, float(k) / steps)
				if _gate(p) != open or k == steps:
					if not open and from.distance_to(p) > 30.0:
						_wall(terrain._edge, from, p, r)
					from = p
					open = not open
	var border = scene.get("border", {})
	if border is String:
		return
	var usual := "tree_light/0"
	var north: Array = border.get("north", [usual, "tree_light/1", usual, usual, usual, "tree/0"])
	var south: Array = border.get("south", ["reeds/1", "reeds/1", "reeds/0"])
	var every := float(border.get("every", 54.0)) * maxf(1.0, sqrt((w + h) / 3600.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(terrain.ep_id) + "rim")
	var n := 0
	for row in 3:          # north, three deep into the mist
		var x := -260.0 + row * 19.0
		while x < w + 260.0:
			var p := Vector2(x + rng.randf_range(-16, 16), -38.0 - row * 46.0 - rng.randf_range(0, 22))
			var s := rng.randf_range(0.85, 1.2)
			var what := _pick(north[rng.randi() % north.size()])
			var turn := rng.randf() * TAU
			if not _gate(p, 30.0):
				n += 1
				_put(what, p, Vector3(s, s, s), turn, Color.WHITE.darkened(0.06 * row), 0.10 * row, row == 1)
			x += every * (1.0 + 0.3 * row)
	for side in 2:         # west and east, two deep
		for row in 2:
			var y := 10.0
			while y < h + 60.0:
				var off := 42.0 + row * 48.0 + rng.randf_range(0, 20)
				var p := Vector2(-off if side == 0 else w + off, y + rng.randf_range(-14, 14))
				var s := rng.randf_range(0.8, 1.1)
				var what := _pick(north[rng.randi() % north.size()])
				var turn := rng.randf() * TAU
				if not _gate(p, 30.0):
					n += 1
					_put(what, p, Vector3(s, s, s), turn, Color.WHITE, 0.06 * row, row == 1, THIN)
				y += every * 1.15
	for row in 2:          # south: only what reaches the knee of the picture, in loose drifts
		var x := -200.0
		while x < w + 200.0:
			var p := Vector2(x + rng.randf_range(-18, 18), h + 30.0 + row * 44.0 + rng.randf_range(0, 46))
			var what := _pick(south[rng.randi() % south.size()])
			var s := rng.randf_range(0.8, 1.35)
			var turn := rng.randf() * TAU
			if sin(x * 0.013 + row * 2.0) + 0.6 * sin(x * 0.041) > -0.55 and not _gate(p, 20.0):
				n += 1
				_put(what, p, Vector3(s, s, s), turn, Color(0.86, 0.86, 0.86), 0.0, n % 2 == 0)
			x += every * 0.62
	counts["rim"] = n


## Where a road or a stream leaves the map, or an enemy column comes in: nothing may stand there.
func _gate(p: Vector2, pad := 20.0) -> bool:
	var q := p.clamp(Vector2(4, 4), size - Vector2(4, 4))
	for z: Dictionary in terrain.zones:
		if str(z["t"]) in ["road", "river"] and z["kind"] == "line":
			var pts: PackedVector2Array = z["pts"]
			if terrain._dist_line(q, pts) < float(z["hw"]) + pad:
				return true
	for e: Vector2 in terrain.entries:
		if e.distance_to(q) < 90.0:
			return true
	return false


## scene.props: {"m": "hill/1", "at": [0..1, 0..1, may lie outside], "s", "turn" degrees, "haze", "y", "tint", "extra"}
func _dress() -> void:
	for q: Dictionary in scene.get("props", []):
		var s := float(q.get("s", 1.0))
		var p := _at(q["at"])
		if flat and _is_plot(str(q["m"])):   # the ground of it is painted (_plot), here only what grows there
			_put(_pick("field/%d" % (4 + int(str(q["m"]).get_slice("/", 1)))), p, Vector3.ONE * s, deg_to_rad(float(q.get("turn", 0.0))), Color.WHITE, 0.0, false, THIN, 0.05)
			continue
		_put(_pick(str(q["m"])), p, Vector3(s, s * float(q.get("tall", 1.0)), s), deg_to_rad(float(q.get("turn", 0.0))), Color(str(q.get("tint", "#ffffff"))),
			float(q.get("haze", 0.0)), bool(q.get("extra", false)), THIN if q.get("thin", Rect2(Vector2.ZERO, size).has_point(p)) else 0.0, float(q.get("y", 0.0)))


# ---------------------------------------------------------------- small growth

const STEP := 31.0        # battle pixels between two places where something may grow
## Grass, flowers, ferns, pebbles: rows like props(), in drifts, thick along the edges of roads, woods and the map, thin where
## the fight is. Only looks; nothing on roads, water, yards and plots.
func meadow(stands: Array) -> Array:
	_out = []
	if not flat or terrain == null or str(scene.get("meadow", "")) == "none":
		return _out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(terrain.ep_id) + "meadow")
	var bare: Array = []      # [point, metres]: what stands there already, or is painted there
	var lines: Array = []     # [points, metres]
	for q: Array in stands:
		if str(q[0]) in ["field", "hut", "granary", "tent", "house", "market_stilt", "hall", "camp", "gate"]:
			bare.append([Coords.to2(q[2].origin), 6.2 if q[0] == "field" else 5.0])
	for q: Dictionary in scene.get("patches", []):
		bare.append([_at(q["at"]), maxf(q["r"][0], q["r"][1]) * 0.9])
	for q: Dictionary in scene.get("paint", []):
		if q.has("pts"):
			var pts := PackedVector2Array()
			for a: Array in q["pts"]:
				pts.append(_at(a))
			lines.append([pts, float(q.get("w", 5.0)) + 0.8])
		else:
			bare.append([_at(q["at"]), maxf(q["r"][0], q["r"][1]) * 0.9])
	if _v != null and _v.get("extras") != null:
		for z: Dictionary in _v.extras.lay():
			lines.append([z["pts"], float(z["hw"]) * M + 0.8])
	for s: Dictionary in terrain.solids:   # round the foot of every stone and tree
		if int(s["kind"]) != 0 or str(s["t"]) == "hut":
			continue
		var r := float(s["r"]) + 4.0
		for i in 6:
			var a := rng.randf() * TAU
			_sprout(rng, s["a"] + Vector2.from_angle(a) * r * rng.randf_range(0.95, 1.25), [0, 3, 0, 3, 1, 0][i], i > 2)
	for z: Dictionary in terrain.zones:   # stones and ferns along a stream, in families
		if str(z["t"]) != "river" or z["kind"] != "line":
			continue
		var pts: PackedVector2Array = z["pts"]
		for i in range(1, pts.size()):
			var at := pts[i]
			var side := (pts[i] - pts[i - 1]).normalized().orthogonal() * (1.0 if i % 2 == 0 else -1.0)
			var near_bank := 13.0 if side.y > 0.0 else 27.0   # the far bank shows its whole cut: they stand above it
			var what := rng.randi() % 5
			if sin(at.x * 0.021 + at.y * 0.034 + i % 2) < -0.1 or _on_road(at, 46.0):
				continue
			at += side * (float(z["hw"]) + near_bank + rng.randf_range(0.0, 7.0))
			_sprout(rng, at, [5, 5, 0, 3, 0][what], i % 3 == 0)
			_sprout(rng, at + Vector2(rng.randf_range(-14, 14), side.y * rng.randf_range(4, 12)), 0, true)
	var y := -150.0
	while y < size.y + 90.0:
		var x := -190.0
		while x < size.x + 190.0:
			var p := Vector2(x + rng.randf_range(-15, 15), y + rng.randf_range(-15, 15))
			var dice := rng.randf()
			var pick := rng.randi()
			x += STEP
			var drift := 0.5 + 0.28 * sin(p.x * 0.019 + 1.7 * sin(p.y * 0.011)) + 0.28 * sin(p.y * 0.023 + 1.3 * sin(p.x * 0.013 + 2.0))
			var rim := maxf(maxf(-p.x, p.x - size.x), maxf(-p.y, p.y - size.y))
			var want := smoothstep(0.52, 1.0, drift) * 0.55 + 0.015 + (0.16 if rim > 0.0 else 0.0)
			var verge := false
			var free := true
			for z: Dictionary in terrain.zones:
				var t := str(z["t"])
				if t in ["road", "river"] and z["kind"] == "line":
					var d: float = terrain._dist_line(p, z["pts"]) - float(z["hw"])
					if d < 7.0:
						free = false
						break
					verge = verge or d < 26.0
				elif terrain._zone_has(z, p):
					free = t in ["forest", "grass"]
					want = 0.22 if t == "forest" else 0.0
					if not free:
						break
			if not free or dice > want + (0.24 if verge else 0.0):
				continue
			for b: Array in bare:
				if p.distance_to(b[0]) * M < float(b[1]):
					free = false
					break
			for l: Array in lines:
				if free and terrain._dist_line(p, l[0]) * M < float(l[1]):
					free = false
			for s: Dictionary in terrain.solids:
				if free and terrain._solid_dist(s, p) < 4.0:
					free = false
			if free:
				var flowers := drift > 0.86
				_sprout(rng, p, [0, 0, 0, 1 if flowers else 0, 1 if flowers else 0, 3, 0, 5 if verge else 0][pick % 8], pick % 5 > 1)
				if drift > 0.80 and pick % 3 == 0:   # where it grows well it grows together
					_sprout(rng, p + Vector2.from_angle(pick % 7) * 13.0, 1 if flowers else 0, true)
		y += STEP * 0.9
	return _out


func _on_road(p: Vector2, pad: float) -> bool:
	for z: Dictionary in terrain.zones:
		if str(z["t"]) == "road" and z["kind"] == "line" and terrain._dist_line(p, z["pts"]) < float(z["hw"]) + pad:
			return true
	return false


func _sprout(rng: RandomNumberGenerator, p: Vector2, what: int, extra: bool) -> void:
	var s := rng.randf_range(0.95, 1.6) * (1.5 if what == 5 else 1.0)
	var g: Color = ground_mat.get_shader_parameter("grass") if ground_mat != null and ground_mat.get_shader_parameter("grass") != null else Color("93b652")
	var own := Color(g.r / 0.58, g.g / 0.71, g.b / 0.32).lerp(Color.WHITE, 0.35) if what in [0, 3, 4] else Color.WHITE * (1.3 if what == 5 else 1.0)   # the green of this battle's ground
	_put(["meadow", what], p, Vector3(s, s * rng.randf_range(0.85, 1.2), s), rng.randf() * TAU, own * rng.randf_range(0.9, 1.08), 0.0, extra)


# ---------------------------------------------------------------- frame

## Light round a lamp or a fire, asked for EVERY frame: `r` metres wide, `k` how strong 0..1. Worth it only where ground.day
## is dark; it also opens the fog. The six strongest count.
func lamp(p: Vector2, r: float, k := 1.0) -> void:
	_lamps.append(Vector4(p.x * M, p.y * M, r, clampf(k, 0.0, 1.0)))


func _shine(water: ShaderMaterial) -> void:
	if _lamps.is_empty() and not _lit:
		return
	_lit = not _lamps.is_empty()
	if _lamps.size() > LAMPS:
		_lamps.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z * a.w > b.z * b.w)
		_lamps.resize(LAMPS)
	air.lamps = _lamps.duplicate()
	var n := _lamps.size()
	while _lamps.size() < LAMPS:
		_lamps.append(Vector4(0, 0, 1, 0))
	for m: ShaderMaterial in [ground_mat, MeshKit.material(), water]:
		if m != null:
			m.set_shader_parameter("lamps", n)
			m.set_shader_parameter("lamp", _lamps)
			m.set_shader_parameter("lamplight", LAMPLIGHT)
	_lamps.clear()


func step(v, delta: float, calm: bool) -> void:
	_shine(v.water.mat)
	if not _draped:
		_drape(v)
	if not calm:
		_clock = fposmod(_clock + delta, 3600.0)
	var at := Vector3.ZERO
	if is_instance_valid(run.player):
		at = Coords.to3(run.player.position, lift(run.player.position))
	if ground_mat != null:
		ground_mat.set_shader_parameter("clock", _clock)
	var mist: Variant = ground_mat.get_shader_parameter("mist") if ground_mat != null else null
	var ring := Vector4(at.x, at.z, CLEAR, float((v.scene.get("fog", {}) as Dictionary).get("thick", 1.0)) if run.fog else 0.0)
	var land = v.land_
	for m: ShaderMaterial in land._lit if land != null else []:
		m.set_shader_parameter("fog_ring", ring)
		if mist != null:
			m.set_shader_parameter("mist", mist)
	var chest := at + Vector3(0, v.level + 2.2, 0)   # things that stand before him open up there
	MeshKit.material().set_shader_parameter("clock", _clock)
	MeshKit.material().set_shader_parameter("hero", Vector4(chest.x, chest.y, chest.z, 1.0 if is_instance_valid(run.player) else 0.0))
	air.low = v.low
	air.calm = calm
	air.light = v.land_._day
	air.sun = v.light.sun
	air.mist = mist if mist is Color else Color("e8dcc0")
	air.land = run.land
	air.foggy = run.fog
	air.step(delta, v.eye, v.focus, v.dist, v.level)


func _exit_tree() -> void:
	MeshKit.material().set_shader_parameter("hero", Vector4.ZERO)
	MeshKit.material().set_shader_parameter("fog_ring", Vector4.ZERO)
	MeshKit.material().set_shader_parameter("lamps", 0)
	MeshKit.material().set_shader_parameter("mist", null)   # a battle that names no mist (938) had that of the night before
