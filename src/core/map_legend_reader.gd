extends RefCounted
## "Doc luoc do: huong va chu giai" (reading a sketch map: legend and compass directions). Pure and seeded.
##   const ML := preload("res://src/core/map_legend_reader.gd")
##   ML.make_round(seed, 9)  -> mixed list of questions: "symbol", "direction", "extreme"
##   ML.make_legend(seed)    -> {"symbols": [kinds], "lines": [kinds, shuffled]}
##   ML.bearing(a, b), ML.dir_index(bearing), ML.direction(a_id, b_id)
## Directions and extremes are computed from lat/lon in src/data/places.json; no new facts.
## Symbol kinds per place: src/data/map_legend_reader.json. Notes: docs/research/map_legend_reader.md.

const VN := preload("res://src/ui/vnmap.gd")
const PLACES := "res://src/data/places.json"
const DATA := "res://src/data/map_legend_reader.json"
const KINDS: Array[String] = ["capital", "battle", "relic"]
const LEGEND_KINDS: Array[String] = ["capital", "battle", "relic", "march"]
const DIRS: Array[String] = ["n", "ne", "e", "se", "s", "sw", "w", "nw"]
const EXTREMES: Array[String] = ["north", "south", "sea"]
const ROUND_LEN := 9
const MIN_DIST := 1.5          ## degrees between A and B for a direction question
const BOUNDARY_MARGIN := 6.0   ## degrees away from a sector border
const LAT_GAP := 0.5           ## degrees between the best and the runner-up
const SEA_GAP_KM := 40.0
const COAST_POINTS := 28       ## first 28 points of the vnmap outline are the coast
const SYMBOL_SPREAD := 1.7     ## markers are 56 px buttons: keep them apart on the map
const EXTREME_SPREAD := 0.9
const LABEL_DLAT := 0.7        ## labels are ~100 px wide and ~21 px high: two places need this much latitude gap ...
const LABEL_DLON := 3.0        ## ... or this much longitude gap, so one label never covers another mark
const KM_DEG := 111.0
const LAT_SQUEEZE := 0.96      ## cos(16 deg), as in the vnmap sketch

static var _places: Array = []
static var _index: Dictionary = {}
static var _kinds: Dictionary = {}
static var _pool: Dictionary = {}


static func _load() -> void:
	if not _places.is_empty():
		return
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
	if p is Dictionary:
		_places = p.get("places", [])
		for i in _places.size():
			_index[str(_places[i]["id"])] = i
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if d is Dictionary:
		_kinds = d.get("kinds", {})
		_pool = d.get("symbol_pool", {})


static func places() -> Array:
	_load()
	return _places


static func find(id: String) -> Dictionary:
	_load()
	return _places[int(_index[id])] if _index.has(id) else {}


static func kind_of(id: String) -> String:
	_load()
	return str(_kinds.get(id, ""))


static func kind_ids() -> Dictionary:
	_load()
	return _kinds


static func uncertain(id: String) -> bool:
	return bool(find(id).get("uncertain", false))


static func lat(id: String) -> float:
	return float(find(id).get("lat", 0.0))


static func lon(id: String) -> float:
	return float(find(id).get("lon", 0.0))


# ---- geometry ------------------------------------------------------------------------------------

## Compass bearing 0..360 (0 = north, 90 = east) from place a to place b.
static func bearing(a: String, b: String) -> float:
	var dy := lat(b) - lat(a)
	var dx := (lon(b) - lon(a)) * LAT_SQUEEZE
	var deg := rad_to_deg(atan2(dx, dy))
	return fposmod(deg, 360.0)


static func dir_index(bear: float) -> int:
	return int(floor(fposmod(bear + 22.5, 360.0) / 45.0)) % 8


static func direction(a: String, b: String) -> int:
	return dir_index(bearing(a, b))


## Distance in degrees (lon squeezed) between two places.
static func dist_deg(a: String, b: String) -> float:
	return Vector2((lon(b) - lon(a)) * LAT_SQUEEZE, lat(b) - lat(a)).length()


## Is the bearing at least BOUNDARY_MARGIN away from every border between two of the 8 sectors?
static func bearing_clear(bear: float) -> bool:
	var r := fposmod(bear + 22.5, 45.0)
	return r >= BOUNDARY_MARGIN and r <= 45.0 - BOUNDARY_MARGIN


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Distance in km from a place to the sketched coast line (east and south coast of the vnmap outline).
static func coast_km(id: String) -> float:
	var out: Array = VN.MapView.OUTLINE
	var p := Vector2(lon(id) * LAT_SQUEEZE, lat(id))
	var best := INF
	for i in COAST_POINTS - 1:
		var a := Vector2(float(out[i][1]) * LAT_SQUEEZE, float(out[i][0]))
		var b := Vector2(float(out[i + 1][1]) * LAT_SQUEEZE, float(out[i + 1][0]))
		best = minf(best, _seg_dist(p, a, b))
	return best * KM_DEG


## Value measured for an extreme question: north = lat, south = -lat, sea = coast distance (smaller is better).
static func measure(what: String, id: String) -> float:
	match what:
		"north": return -lat(id)
		"south": return lat(id)
	return coast_km(id)


## Why a direction holds: {"lat": "low"/"high"/"", "lon": "east"/"west"/""} (empty when the gap is under 0.25 degree).
static func why_parts(a: String, b: String) -> Dictionary:
	var dl := lat(b) - lat(a)
	var dn := (lon(b) - lon(a)) * LAT_SQUEEZE
	var out := {"lat": "", "lon": ""}
	if absf(dl) >= 0.25:
		out["lat"] = "high" if dl > 0.0 else "low"
	if absf(dn) >= 0.25:
		out["lon"] = "east" if dn > 0.0 else "west"
	return out


# ---- seeded questions ----------------------------------------------------------------------------

static func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


static func _shuffle(a: Array, r: RandomNumberGenerator) -> Array:
	var out := a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


static func _certain_ids() -> Array:
	var out: Array = []
	for p in places():
		if not bool(p.get("uncertain", false)):
			out.append(str(p["id"]))
	return out


## Are all places at least `min_deg` apart, and far enough in latitude or longitude that labels do not overlap?
static func spread(ids: Array, min_deg: float) -> bool:
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a := str(ids[i])
			var b := str(ids[j])
			if dist_deg(a, b) < min_deg:
				return false
			if absf(lat(a) - lat(b)) < LABEL_DLAT and absf(lon(a) - lon(b)) < LABEL_DLON:
				return false
	return true


## Places allowed in the symbol question: the unambiguous ones listed in symbol_pool, never an uncertain place.
static func symbol_pool(kind: String) -> Array:
	_load()
	var out: Array = []
	for id in _pool.get(kind, []):
		if _index.has(str(id)) and not uncertain(str(id)) and str(_kinds.get(str(id), "")) == kind:
			out.append(str(id))
	out.sort()
	return out


static func make_symbol(r: RandomNumberGenerator) -> Dictionary:
	_load()
	var by: Dictionary = {}
	for k in KINDS:
		by[k] = symbol_pool(k)
	var want: String = KINDS[r.randi_range(0, KINDS.size() - 1)]
	var marks: Array = []
	for _t in 300:
		marks = []
		for k in _shuffle(KINDS, r):
			var pool: Array = by[k]
			marks.append({"id": str(pool[r.randi_range(0, pool.size() - 1)]), "kind": k})
		if spread(marks.map(func(m): return str(m["id"])), SYMBOL_SPREAD):
			break
	var ans := ""
	for m in marks:
		if m["kind"] == want:
			ans = str(m["id"])
	return {"type": "symbol", "kind": want, "marks": marks, "answer": ans}


static func make_direction(r: RandomNumberGenerator) -> Dictionary:
	var ids := _certain_ids()
	for _t in 400:
		var a := str(ids[r.randi_range(0, ids.size() - 1)])
		var b := str(ids[r.randi_range(0, ids.size() - 1)])
		if a == b or dist_deg(a, b) < MIN_DIST or not bearing_clear(bearing(a, b)):
			continue
		return {"type": "direction", "from": a, "to": b, "answer": direction(a, b), "bearing": bearing(a, b)}
	return {}


## Four places; the answer is the best by `measure` with a clear gap to the runner-up. At most one uncertain place,
## and never as the answer.
static func make_extreme(r: RandomNumberGenerator, what: String) -> Dictionary:
	var all: Array = []
	for p in places():
		all.append(str(p["id"]))
	for _t in 600:
		var pick: Array = _shuffle(all, r).slice(0, 4)
		var unc := 0
		for id in pick:
			if uncertain(id):
				unc += 1
		if unc > 1 or not spread(pick, EXTREME_SPREAD):
			continue
		var vals: Array = pick.map(func(id): return measure(what, id))
		var best := 0
		for i in 4:
			if vals[i] < vals[best]:
				best = i
		if uncertain(pick[best]):
			continue
		var second := INF
		for i in 4:
			if i != best:
				second = minf(second, vals[i])
		var gap: float = second - vals[best]
		if gap < (SEA_GAP_KM if what == "sea" else LAT_GAP):
			continue
		return {"type": "extreme", "what": what, "ids": pick, "answer": best}
	return {}


static func make_round(seed_value: int, n: int = ROUND_LEN) -> Array:
	var r := _rng(seed_value)
	var out: Array = []
	for i in n:
		var q: Dictionary = {}
		match i % 3:
			0: q = make_symbol(r)
			1: q = make_direction(r)
			_: q = make_extreme(r, EXTREMES[int(i / 3.0) % EXTREMES.size()])
		if not q.is_empty():
			out.append(q)
	return out


static func make_legend(seed_value: int) -> Dictionary:
	var r := _rng(seed_value)
	return {"symbols": _shuffle(LEGEND_KINDS, r), "lines": _shuffle(LEGEND_KINDS, r)}


static func badge_level(correct: int, total: int) -> int:
	if total <= 0:
		return 0
	var pct := correct * 100 / total
	if pct >= 100:
		return 3
	if pct >= 80:
		return 2
	if pct >= 50:
		return 1
	return 0
