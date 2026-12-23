extends RefCounted
## "Hai nua ban do" (two halves of one map) core. Pure and deterministic: no nodes, no Save access, no autoload.
## Cooperative describe-and-place game: one player (describer) reads a source card naming a place and describes it
## without naming it, the other (placer) sees only an unlabelled outline of Vietnam and places a pin.
## Scoring is by REGION (8 coarse regions) plus a generous radius around the true spot, never by exact coordinates:
##   in_region (2 points): the pin is in the card's region (nearest region centre) OR within radius_km of the true spot
##   neighbour (1 point):  the pin is in a region that borders the card's region AND within max(2 x radius_km, 150 km) of the spot
##   miss      (0 points)
##   const HB := preload("res://src/core/hai_nua_ban_do.gd")
##   HB.score_pin("bach_dang", 20.9, 106.8) -> {"result": "in_region", "points": 2, ...}
## Data: src/data/hai_nua_ban_do.json (VI + EN, AI draft, teacher review). Notes: docs/research/hai_nua_ban_do.md.
## Region hit test: nearest region centre (Voronoi cells of the 8 centres), distances by an equirectangular formula.

const PATH := "res://src/data/hai_nua_ban_do.json"
const LABELS: Array[String] = ["true", "legend-disputed", "unverified"]
const RESULTS: Array[String] = ["in_region", "neighbour", "miss"]
const POINTS := {"in_region": 2, "neighbour": 1, "miss": 0}
const PINS_PER_ROUND := 3
## Neighbour credit (1 point) also needs the pin to be reasonably near: within max(2 x radius_km, this) of the true spot.
## Stops a blind tap in the middle of an open region from collecting half marks on every card.
const NEIGHBOUR_MIN_KM := 150.0
## Map frame (degrees). Every card must lie inside it.
const LAT_MIN := 8.0
const LAT_MAX := 23.6
const LON_MIN := 102.0
const LON_MAX := 109.6
const KM_LAT := 110.57
const KM_LON := 111.32
const FILL := 0.94           ## share of the pad the map frame fills

static var _regions: Dictionary = {}   ## id -> region
static var _region_order: Array = []
static var _cards: Dictionary = {}     ## id -> card
static var _card_order: Array = []


static func _load() -> void:
	if not _regions.is_empty():
		return
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (p is Dictionary):
		return
	for r in (p as Dictionary).get("regions", []):
		_regions[str(r["id"])] = r
		_region_order.append(str(r["id"]))
	for c in (p as Dictionary).get("cards", []):
		_cards[str(c["id"])] = c
		_card_order.append(str(c["id"]))


static func region_ids() -> Array:
	_load()
	return _region_order.duplicate()


static func region(id: String) -> Dictionary:
	_load()
	return _regions.get(id, {})


static func card_ids() -> Array:
	_load()
	return _card_order.duplicate()


static func card(id: String) -> Dictionary:
	_load()
	return _cards.get(id, {})


static func playable() -> bool:
	_load()
	return _card_order.size() >= PINS_PER_ROUND


# ---- geometry -------------------------------------------------------------------------------------

## Distance in km between two points (equirectangular: plenty for a coarse game at this scale).
static func dist_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
	var dy := (lat2 - lat1) * KM_LAT
	var dx := (lon2 - lon1) * KM_LON * cos(deg_to_rad((lat1 + lat2) * 0.5))
	return sqrt(dx * dx + dy * dy)


## The region a point falls in: the region with the nearest centre (ties go to the first in file order).
static func region_at(lat: float, lon: float) -> String:
	_load()
	var best := ""
	var best_d := INF
	for id in _region_order:
		var c: Array = _regions[id]["centre"]
		var d := dist_km(lat, lon, float(c[0]), float(c[1]))
		if d < best_d - 1e-9:
			best_d = d
			best = str(id)
	return best


static func are_neighbours(a: String, b: String) -> bool:
	_load()
	return (_regions.get(a, {}).get("neighbours", []) as Array).has(b)


## Furthest a pin may be from the true spot and still earn neighbour credit.
static func neighbour_reach_km(c: Dictionary) -> float:
	return maxf(2.0 * float(c.get("radius_km", 0.0)), NEIGHBOUR_MIN_KM)


## Score one pin against a card. Never uses exact coordinates: region first, then the radius, then neighbouring regions.
static func score_pin(card_id: String, lat: float, lon: float) -> Dictionary:
	var c := card(card_id)
	if c.is_empty():
		return {}
	var pin_region := region_at(lat, lon)
	var km := dist_km(lat, lon, float(c["lat"]), float(c["lon"]))
	var target := str(c["region"])
	var res := "miss"
	if pin_region == target or km <= float(c["radius_km"]):
		res = "in_region"
	elif are_neighbours(pin_region, target) and km <= neighbour_reach_km(c):
		res = "neighbour"
	return {"result": res, "points": int(POINTS[res]), "pin_region": pin_region, "target_region": target, "km": km}


# ---- map frame (pad pixels <-> lat/lon) ----------------------------------------------------------

## Pixels per degree of latitude for a pad of this size (longitude is squeezed by cos 16 degrees).
static func scale(size: Vector2) -> float:
	var sq := cos(deg_to_rad(16.0))
	return minf(size.x / ((LON_MAX - LON_MIN) * sq), size.y / (LAT_MAX - LAT_MIN)) * FILL


static func to_px(lat: float, lon: float, size: Vector2) -> Vector2:
	var sq := cos(deg_to_rad(16.0))
	var k := scale(size)
	return size * 0.5 + Vector2((lon - (LON_MIN + LON_MAX) * 0.5) * sq, (LAT_MIN + LAT_MAX) * 0.5 - lat) * k


## Inverse of to_px, clamped to the map frame. Returns Vector2(lat, lon).
static func to_ll(px: Vector2, size: Vector2) -> Vector2:
	var sq := cos(deg_to_rad(16.0))
	var k := maxf(scale(size), 0.001)
	var d := (px - size * 0.5) / k
	var lon := (LON_MIN + LON_MAX) * 0.5 + d.x / sq
	var lat := (LAT_MIN + LAT_MAX) * 0.5 - d.y
	return Vector2(clampf(lat, LAT_MIN, LAT_MAX), clampf(lon, LON_MIN, LON_MAX))


## Pixel radius of a km radius on a pad of this size.
static func km_to_px(km: float, size: Vector2) -> float:
	return km / KM_LAT * scale(size)


# ---- stars chart and rounds -----------------------------------------------------------------------

## Regions in unlock order: [{id, need, open}] for the team's total stars.
static func chart(stars: int) -> Array:
	_load()
	var out: Array = []
	for id in _region_order:
		var need := int(_regions[id].get("stars", 0))
		out.append({"id": id, "need": need, "open": stars >= need})
	out.sort_custom(func(a, b): return int(a["need"]) < int(b["need"]))
	return out


static func unlocked(stars: int) -> Array:
	var out: Array = []
	for r in chart(stars):
		if bool(r["open"]):
			out.append(r["id"])
	return out


static func newly_unlocked(before: int, after: int) -> Array:
	var b := unlocked(before)
	var out: Array = []
	for id in unlocked(after):
		if not b.has(id):
			out.append(id)
	return out


## Next locked region, or {} when everything is open.
static func next_goal(stars: int) -> Dictionary:
	for r in chart(stars):
		if not bool(r["open"]):
			return r
	return {}


## Card ids usable for the team's stars.
static func pool(stars: int) -> Array:
	_load()
	var open := unlocked(stars)
	var out: Array = []
	for id in _card_order:
		if open.has(str(_cards[id]["region"])):
			out.append(id)
	return out


## PINS_PER_ROUND distinct cards from the unlocked pool. Cards in `used` are skipped while enough others remain
## (then the used ones are recycled, still never twice in one round). Deterministic per seed.
static func make_round(seed: int, stars: int, used: Array = []) -> Array:
	var all := pool(stars)
	var fresh: Array = all.filter(func(id): return not used.has(id))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var picks: Array = []
	_draw(rng, fresh, picks)
	if picks.size() < PINS_PER_ROUND:
		var rest: Array = all.filter(func(id): return not picks.has(id))
		_draw(rng, rest, picks)
	return picks


static func _draw(rng: RandomNumberGenerator, from: Array, picks: Array) -> void:
	var bag := from.duplicate()
	while picks.size() < PINS_PER_ROUND and not bag.is_empty():
		var i := rng.randi_range(0, bag.size() - 1)
		picks.append(bag[i])
		bag.remove_at(i)


static func round_points(results: Array) -> int:
	var n := 0
	for r in results:
		n += int(POINTS.get(str(r), 0))
	return n


static func max_points() -> int:
	return PINS_PER_ROUND * int(POINTS["in_region"])


# ---- roles and phases -----------------------------------------------------------------------------

## Seats swap every round: seat A places in rounds 0, 2, 4 ... seat B in rounds 1, 3 ...
static func seats(round_idx: int) -> Dictionary:
	var a_places := round_idx % 2 == 0
	return {"placer": "A" if a_places else "B", "describer": "B" if a_places else "A"}


## Phases of one pin. Two players on one device cover the screen between roles; a solo player has no cover pages.
static func phases(solo: bool) -> Array:
	if solo:
		return ["describe", "place", "reveal"]
	return ["cover_describer", "describe", "cover_placer", "place", "reveal"]


## Phase after `phase`, or "" when the pin is finished (after "reveal").
static func next_phase(phase: String, solo: bool) -> String:
	var ph := phases(solo)
	var i := ph.find(phase)
	if i < 0 or i + 1 >= ph.size():
		return ""
	return str(ph[i + 1])


## Whole sequence of a round as [[phase, pin index]...] (used by tests and the screen to count steps).
static func round_sequence(solo: bool) -> Array:
	var out: Array = []
	for pin in PINS_PER_ROUND:
		for ph in phases(solo):
			out.append([ph, pin])
	return out
