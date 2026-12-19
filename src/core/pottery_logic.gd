extends RefCounted
## "Nan gom" (pottery wheel) core. Pure and deterministic: no nodes, no Save access.
##   const PL := preload("res://src/core/pottery_logic.gd")
## A vase profile = 12 integer radii (R_MIN..R_MAX), index 0 = bottom, 11 = top, evenly spaced in height.
## The outline is a Catmull-Rom spline through them (profile()), mirrored left/right so it is always symmetric.
## match_pct(a, b) = 100 - mean |radius difference| over the spline (area between the two outlines), scaled.
## Heat bar: heat_at(t, speed) ping-pongs 0..100; each glaze has an ok range [lo, hi]; a small perfect range sits in the middle.
## Data: src/data/pottery.json (AI draft). Save keys (used by the screen): pot_stars, pot_best, pot_easy, pot_shelf.

const PATH := "res://src/data/pottery.json"
const N := 12
const SEG := 6
const R_MIN := 10
const R_MAX := 100
const START_R := 50
const NORM := 30.0          ## mean radius error that counts as 0 %
const STAR3 := 88.0
const STAR2 := 79.0
const STAR1 := 70.0
const SNAP := 7             ## easy mode: a radius this close to the pattern is pulled onto it
const SHELF_MAX := 12
const FIRE_MAX_TICKS := 240
const PERFECT_HALF := 5
const EASY_WIDEN := 6
const EASY_PERFECT_HALF := 8
const SPEED_NORMAL := 2
const SPEED_EASY := 1
const PTS_MATCH := 3
const PTS_PERFECT := 60
const PTS_GOOD := 30
const PTS_WISH := 20

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
	return _cache


static func templates() -> Array:
	return data().get("templates", [])


static func count() -> int:
	return templates().size()


static func glazes() -> Array:
	return data().get("glazes", [])


static func patterns() -> Array:
	return data().get("patterns", [])


static func glaze(id: String) -> Dictionary:
	for g: Dictionary in glazes():
		if str(g["id"]) == id:
			return g
	return {}


static func pattern(id: String) -> Dictionary:
	for p: Dictionary in patterns():
		if str(p["id"]) == id:
			return p
	return {}


static func tpl_pts(i: int) -> Array:
	var t: Array = templates()
	if i < 0 or i >= t.size():
		return start_pts()
	var out: Array = []
	for v in t[i]["pts"]:
		out.append(int(v))
	return out


static func facts(i: int) -> Array:
	var t: Array = templates()
	return (t[i].get("facts", []) if i >= 0 and i < t.size() else [])


# ---- shape -----------------------------------------------------------------------------------------

static func start_pts() -> Array:
	var a: Array = []
	for i in N:
		a.append(START_R)
	return a


static func clamp_pts(p: Array) -> Array:
	var out: Array = []
	for i in N:
		out.append(clampi(int(p[i]) if i < p.size() else START_R, R_MIN, R_MAX))
	return out


## Spline radii: (N-1)*SEG+1 samples from bottom to top (Catmull-Rom, never below 2).
static func profile(p: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var q := clamp_pts(p)
	for i in N - 1:
		var p0 := float(q[maxi(i - 1, 0)])
		var p1 := float(q[i])
		var p2 := float(q[i + 1])
		var p3 := float(q[mini(i + 2, N - 1)])
		for k in SEG:
			var t := float(k) / SEG
			var v := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t)
			out.append(maxf(v, 2.0))
	out.append(float(q[N - 1]))
	return out


## Both outlines as (x, y) with x = +-radius and y = height 0..1 (0 = bottom). Mirror images by construction.
static func outline(p: Array) -> Dictionary:
	var pr := profile(p)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := pr.size()
	for i in n:
		var y := float(i) / (n - 1)
		left.append(Vector2(-pr[i], y))
		right.append(Vector2(pr[i], y))
	return {"left": left, "right": right}


## Mean absolute radius difference between two vases (the area between their outlines, divided by the height).
static func gap(a: Array, b: Array) -> float:
	var pa := profile(a)
	var pb := profile(b)
	var s := 0.0
	for i in pa.size():
		s += absf(pa[i] - pb[i])
	return s / pa.size()


## 0..100: 100 = same outline, 0 = very far apart.
static func match_pct(a: Array, b: Array) -> float:
	return clampf(100.0 * (1.0 - gap(a, b) / NORM), 0.0, 100.0)


static func shape_stars(m: float) -> int:
	if m >= STAR3:
		return 3
	if m >= STAR2:
		return 2
	if m >= STAR1:
		return 1
	return 0


## Which control point is closest to a pointer at height fraction f (0 = bottom, 1 = top).
static func idx_for_frac(f: float) -> int:
	return clampi(roundi(clampf(f, 0.0, 1.0) * (N - 1)), 0, N - 1)


## Set radius `r` at point `idx`; in easy mode a value near the pattern is pulled onto it. Returns a new array.
static func set_point(p: Array, idx: int, r: int, easy: bool, target: Array = []) -> Array:
	var out := clamp_pts(p)
	if idx < 0 or idx >= N:
		return out
	var v := clampi(r, R_MIN, R_MAX)
	if easy and target.size() == N and absi(v - int(target[idx])) <= SNAP:
		v = int(target[idx])
	out[idx] = v
	return out


## One soft pass: every inner point moves halfway to the average of its neighbours (ends stay).
static func smooth(p: Array) -> Array:
	var q := clamp_pts(p)
	var out := q.duplicate()
	for i in range(1, N - 1):
		out[i] = roundi(0.5 * float(q[i]) + 0.25 * float(q[i - 1] + q[i + 1]))
	return out


# ---- firing ----------------------------------------------------------------------------------------

static func heat_at(t: int, speed: int) -> int:
	var p := (maxi(t, 0) * maxi(speed, 1)) % 200
	return p if p <= 100 else 200 - p


static func speed_for(easy: bool) -> int:
	return SPEED_EASY if easy else SPEED_NORMAL


## {"lo","hi","c","pw"} - the green zone and the narrow perfect zone for a glaze.
static func fire_zone(glaze_id: String, easy: bool) -> Dictionary:
	var g := glaze(glaze_id)
	var lo := int(g.get("lo", 50))
	var hi := int(g.get("hi", 74))
	var c := (lo + hi) / 2
	if easy:
		lo -= EASY_WIDEN
		hi += EASY_WIDEN
	return {"lo": lo, "hi": hi, "c": c, "pw": EASY_PERFECT_HALF if easy else PERFECT_HALF}


## "under", "good", "perfect" or "over".
static func fire_quality(heat: int, glaze_id: String, easy: bool) -> String:
	var z := fire_zone(glaze_id, easy)
	if heat < int(z["lo"]):
		return "under"
	if heat > int(z["hi"]):
		return "over"
	return "perfect" if absi(heat - int(z["c"])) <= int(z["pw"]) else "good"


## First tick at which the heat is exactly in the perfect zone's centre (used by the bot).
static func perfect_tick(glaze_id: String, easy: bool) -> int:
	var z := fire_zone(glaze_id, easy)
	var sp := speed_for(easy)
	for t in FIRE_MAX_TICKS:
		if heat_at(t, sp) == int(z["c"]):
			return t
	return FIRE_MAX_TICKS


# ---- result ----------------------------------------------------------------------------------------

## Everything about a finished vase. `heat` = the heat the player stopped the kiln at.
static func finish(tpl: int, pts: Array, glaze_id: String, pattern_id: String, heat: int, easy: bool) -> Dictionary:
	var t: Dictionary = templates()[tpl] if tpl >= 0 and tpl < count() else {}
	var m := match_pct(pts, tpl_pts(tpl))
	var ss := shape_stars(m)
	var q := fire_quality(heat, glaze_id, easy)
	var cap := 3 if (q == "good" or q == "perfect") else 2
	var wish_g := glaze_id == str(t.get("glaze", ""))
	var wish_p := pattern_id == str(t.get("pattern", ""))
	var score := roundi(m) * PTS_MATCH + (PTS_PERFECT if q == "perfect" else (PTS_GOOD if q == "good" else 0))
	score += (PTS_WISH if wish_g else 0) + (PTS_WISH if wish_p else 0)
	return {"match": m, "shape_stars": ss, "quality": q, "stars": mini(ss, cap), "score": score,
		"wish_glaze": wish_g, "wish_pattern": wish_p, "heat": heat}


static func key(tpl: int, easy: bool) -> String:
	return ("e_" if easy else "n_") + str(templates()[tpl]["id"])


# ---- shelf (Tu gom) --------------------------------------------------------------------------------

static func make_entry(tpl: int, pts: Array, glaze_id: String, pattern_id: String, res: Dictionary) -> Dictionary:
	return {"tpl": str(templates()[tpl]["id"]), "pts": clamp_pts(pts), "glaze": glaze_id, "pat": pattern_id,
		"score": int(res["score"]), "stars": int(res["stars"])}


## Keeps only well-formed entries, at most SHELF_MAX (a broken save never crashes the screen).
static func sanitize_shelf(v: Variant) -> Array:
	var out: Array = []
	if not (v is Array):
		return out
	for e in v:
		if not (e is Dictionary) or not (e.get("pts") is Array) or (e["pts"] as Array).size() != N:
			continue
		if glaze(str(e.get("glaze", ""))).is_empty() or pattern(str(e.get("pat", ""))).is_empty():
			continue
		out.append({"tpl": str(e.get("tpl", "")), "pts": clamp_pts(e["pts"]), "glaze": str(e["glaze"]), "pat": str(e["pat"]),
			"score": clampi(int(e.get("score", 0)), 0, 9999), "stars": clampi(int(e.get("stars", 0)), 0, 3)})
		if out.size() >= SHELF_MAX:
			break
	return out


## Adds a vase; when the shelf is full the lowest-scoring one (the oldest of equals) makes room.
static func shelf_add(shelf: Array, entry: Dictionary) -> Array:
	var out := sanitize_shelf(shelf)
	if out.size() >= SHELF_MAX:
		var worst := 0
		for i in out.size():
			if int(out[i]["score"]) < int(out[worst]["score"]):
				worst = i
		out.remove_at(worst)
	out.append(entry)
	return out


# ---- bots (tests) ----------------------------------------------------------------------------------

static func noisy_pts(tpl: int, rng: RandomNumberGenerator, noise: int) -> Array:
	var a: Array = []
	for v in tpl_pts(tpl):
		a.append(clampi(int(v) + rng.randi_range(-noise, noise), R_MIN, R_MAX))
	return a


## kind: "skilled" (template + noise, perfect heat), "random" (random points and heat), "idle" (the untouched lump, any heat).
static func play_bot(tpl: int, easy: bool, seed_v: int, kind: String, noise: int = 4) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var pts: Array = start_pts()
	var gl := str(glazes()[rng.randi() % glazes().size()]["id"])
	var pat := str(patterns()[rng.randi() % patterns().size()]["id"])
	var heat := 0
	match kind:
		"skilled":
			pts = noisy_pts(tpl, rng, noise)
			if easy:
				for i in N:
					pts = set_point(pts, i, int(pts[i]), true, tpl_pts(tpl))
			gl = str(templates()[tpl]["glaze"])
			pat = str(templates()[tpl]["pattern"])
			heat = heat_at(perfect_tick(gl, easy), speed_for(easy))
		"random":
			for i in N:
				pts = set_point(pts, i, rng.randi_range(R_MIN, R_MAX), easy, tpl_pts(tpl))
			heat = heat_at(rng.randi_range(0, FIRE_MAX_TICKS), speed_for(easy))
		_:
			heat = heat_at(FIRE_MAX_TICKS, speed_for(easy))
	var res := finish(tpl, pts, gl, pat, heat, easy)
	res["pts"] = pts
	res["glaze"] = gl
	res["pat"] = pat
	return res
