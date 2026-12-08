extends RefCounted
## "Dat dia danh len ban do" logic. Pure static functions, headless-testable:
##   const MG = preload("res://src/core/mapquiz_gen.gd")
##   var rounds: Array = MG.session(seed, 10, era_id)
## Nothing is invented: every round is a place of src/data/places.json (name, one-line clue, lat / lon, the
## episodes it belongs to). Those coordinates are approximate, hand-traced for the sketch map
## (docs/research/ep*.md); places flagged uncertain=true get a wider tolerance. The era of a place is the era of
## the first episode (in game order) that lists it.
##
## Round: {"id","name":{vi,en},"clue":{vi,en},"lat","lon","uncertain","ep","era":String (vi era name),
##         "era_name":{vi,en},"qids":Array of quiz ids for the review list}

const PLACES := "res://src/data/places.json"
## Distances (km) for 3 / 2 / 1 stars. Generous on purpose: the sketch map is small and the players are children.
const TOL: Array[float] = [60.0, 140.0, 280.0]
const UNCERTAIN_MUL := 1.6
const VIEW := [7.6, 23.7, 101.8, 116.2]   # lat min, lat max, lon min, lon max (same as MapView "all")
const SQUEEZE_LAT := 16.0
const EARTH_KM := 6371.0


static func _d(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, d.get("vi", "")))
	return str(d)


static func _bi(d: Variant) -> Dictionary:
	return {"vi": _d(d, "vi"), "en": _d(d, "en")}


## Rounds usable by the game. `eps` is the ordered episode list ([{id, era, quiz...}]); defaults to Data.episodes.
static func pool(era: String = "", eps: Array = [], places: Array = []) -> Array:
	if eps.is_empty():
		eps = Data.episodes
	if places.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
		if p is Dictionary:
			places = p.get("places", [])
	var out: Array = []
	for pl: Dictionary in places:
		var r := _round(pl, eps)
		if r.is_empty():
			continue
		if era != "" and r["era"] != era:
			continue
		out.append(r)
	return out


static func _round(pl: Dictionary, eps: Array) -> Dictionary:
	if not (pl.has("lat") and pl.has("lon") and pl.has("name") and pl.has("clue")):
		return {}
	var listed: Array = pl.get("episodes", [])
	var ep: Dictionary = {}
	for e: Dictionary in eps:
		if listed.has(e.get("id", "")):
			ep = e
			break
	if ep.is_empty():
		return {}
	var era_bi := _bi(ep.get("era", {}))
	return {
		"id": str(pl["id"]), "name": _bi(pl["name"]), "clue": _bi(pl["clue"]),
		"lat": float(pl["lat"]), "lon": float(pl["lon"]), "uncertain": bool(pl.get("uncertain", false)),
		"ep": str(ep["id"]), "era": era_bi["vi"], "era_name": era_bi, "qids": _qids(ep),
	}


## One history question of the episode (not an English-vocabulary one) for the review list.
static func _qids(ep: Dictionary) -> Array:
	for q: Dictionary in ep.get("quiz", []):
		var t := _d(q.get("q", {}), "vi")
		if not (t.contains("tiếng Anh") or t.contains("tiếng Việt")) and q.has("id"):
			return [str(q["id"])]
	return []


## Eras that have at least one place, in game order: [{id (vi name), name {vi,en}, count}].
static func eras(eps: Array = [], places: Array = []) -> Array:
	var out: Array = []
	var idx := {}
	for r: Dictionary in pool("", eps, places):
		if not idx.has(r["era"]):
			idx[r["era"]] = out.size()
			out.append({"id": r["era"], "name": r["era_name"], "count": 0})
		out[idx[r["era"]]]["count"] += 1
	# order by first episode position
	var order: Array = []
	for e: Dictionary in (eps if not eps.is_empty() else Data.episodes):
		var vi := _d(e.get("era", {}), "vi")
		if not order.has(vi):
			order.append(vi)
	out.sort_custom(func(a, b): return order.find(a["id"]) < order.find(b["id"]))
	return out


## n different rounds, order fixed by the seed.
static func session(seed_value: int, n: int = 10, era: String = "", eps: Array = [], places: Array = []) -> Array:
	var p := pool(era, eps, places)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(p.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = p[i]
		p[i] = p[j]
		p[j] = t
	return p.slice(0, mini(n, p.size()))


# ---- geometry -----------------------------------------------------------------------------------------

## Great-circle distance in km.
static func km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
	var a := deg_to_rad(lat1)
	var b := deg_to_rad(lat2)
	var dl := deg_to_rad(lon2 - lon1)
	var h := pow(sin((b - a) * 0.5), 2.0) + cos(a) * cos(b) * pow(sin(dl * 0.5), 2.0)
	return 2.0 * EARTH_KM * asin(minf(1.0, sqrt(h)))


static func _scale(size: Vector2) -> float:
	var squeeze := cos(deg_to_rad(SQUEEZE_LAT))
	return minf(size.x / ((VIEW[3] - VIEW[2]) * squeeze), size.y / (VIEW[1] - VIEW[0]))


## Same projection as vnmap.gd MapView in view "all": lat / lon -> pixel in a control of `size`.
static func project(lat: float, lon: float, size: Vector2) -> Vector2:
	var squeeze := cos(deg_to_rad(SQUEEZE_LAT))
	var k := _scale(size)
	return size * 0.5 + Vector2((lon - (VIEW[2] + VIEW[3]) * 0.5) * squeeze, (VIEW[0] + VIEW[1]) * 0.5 - lat) * k


## Pixels per kilometre (north-south) on a map control of `size`.
static func px_per_km(size: Vector2) -> float:
	return _scale(size) / 111.2


## Inverse of project(): pixel -> [lat, lon].
static func unproject(px: Vector2, size: Vector2) -> Array:
	var squeeze := cos(deg_to_rad(SQUEEZE_LAT))
	var k := _scale(size)
	var d := (px - size * 0.5) / k
	return [(VIEW[0] + VIEW[1]) * 0.5 - d.y, (VIEW[2] + VIEW[3]) * 0.5 + d.x / squeeze]


## Kilometres between a pin at pixel `px` and the place.
static func pin_km(px: Vector2, size: Vector2, place: Dictionary) -> float:
	var ll := unproject(px, size)
	return km(ll[0], ll[1], float(place["lat"]), float(place["lon"]))


## Stars 0..3 for a distance in km (uncertain places are judged 1.6 times more generously).
static func stars(dist_km: float, uncertain: bool = false) -> int:
	var mul := UNCERTAIN_MUL if uncertain else 1.0
	for i in TOL.size():
		if dist_km <= TOL[i] * mul:
			return 3 - i
	return 0


## Points for a round: 0..100, 100 inside the first radius, falling linearly to 0 at 2.5 x the last radius.
static func points(dist_km: float, uncertain: bool = false) -> int:
	var mul := UNCERTAIN_MUL if uncertain else 1.0
	var inner: float = TOL[0] * mul
	var outer: float = TOL[2] * mul * 2.5
	if dist_km <= inner:
		return 100
	if dist_km >= outer:
		return 0
	return int(round(100.0 * (outer - dist_km) / (outer - inner)))
