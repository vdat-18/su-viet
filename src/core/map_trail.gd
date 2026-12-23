extends RefCounted
## "Dau chan tren ban do" (map_trail) core. Pure and deterministic: no nodes, no Save access, no autoload.
## A route is an ordered list of stops (each a place of src/data/places.json). Stop 0 is shown as the start;
## for stops 1..n-1 the player picks the right place out of 3 options.
##   const MT := preload("res://src/core/map_trail.gd")
##   MT.routes(), MT.find("quangtrung1789"), MT.stop_ids(rid)
##   MT.make_question(rid, step, seed) -> {"route", "step", "answer": stop id, "options": [3 option dicts], "answer_index"}
##   MT.is_correct(q, option_id), MT.validate_order(rid, ids), MT.points_for(wrong_tries), MT.stars(points, questions)
## Data: src/data/map_trail.json (AI draft; sources in docs/research/map_trail.md).

const PATH := "res://src/data/map_trail.json"
const PLACES := "res://src/data/places.json"
const LABELS: Array[String] = ["true", "disputed"]
const OPTIONS := 3
const MAX_WRONG := 2           ## after this many wrong taps the answer is shown and scores nothing
const POINTS_FIRST := 10
const POINTS_SECOND := 5
const MIN_STOPS := 3
const MIN_GAP_KM := 25.0       ## a distractor is never closer than this to the answer

static var _cache: Dictionary = {}
static var _places: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if p is Dictionary:
			_cache = p
	return _cache


static func place_table() -> Dictionary:
	if _places.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
		if p is Dictionary:
			for pl in p.get("places", []):
				_places[str(pl["id"])] = pl
	return _places


static func routes() -> Array:
	return data().get("routes", [])


static func count() -> int:
	return routes().size()


static func route_ids() -> Array[String]:
	var out: Array[String] = []
	for r in routes():
		out.append(str(r["id"]))
	return out


static func find(id: String) -> Dictionary:
	for r in routes():
		if str(r["id"]) == id:
			return r
	return {}


static func stops(rid: String) -> Array:
	return find(rid).get("stops", [])


## Stop ids (= place ids) in route order.
static func stop_ids(rid: String) -> Array[String]:
	var out: Array[String] = []
	for s in stops(rid):
		out.append(str(s["place"]))
	return out


static func stop_index(rid: String, stop_id: String) -> int:
	return stop_ids(rid).find(stop_id)


static func place(id: String) -> Dictionary:
	return place_table().get(id, {})


## Number of questions of a route (stop 0 is given).
static func questions(rid: String) -> int:
	return maxi(stops(rid).size() - 1, 0)


static func max_points(rid: String) -> int:
	return questions(rid) * POINTS_FIRST


## Great-circle distance in km.
static func distance_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
	var a := lat1 * PI / 180.0
	var b := lat2 * PI / 180.0
	var dlat := b - a
	var dlon := (lon2 - lon1) * PI / 180.0
	var h := sin(dlat * 0.5) * sin(dlat * 0.5) + cos(a) * cos(b) * sin(dlon * 0.5) * sin(dlon * 0.5)
	return 12742.0 * asin(minf(1.0, sqrt(h)))


static func place_km(a: String, b: String) -> float:
	var pa := place(a)
	var pb := place(b)
	if pa.is_empty() or pb.is_empty():
		return -1.0
	return distance_km(float(pa["lat"]), float(pa["lon"]), float(pb["lat"]), float(pb["lon"]))


## ---- seeded helpers ---------------------------------------------------------------------------

static func _next(state: int) -> int:
	return (state * 1103515245 + 12345) & 0x7fffffff


static func shuffled(arr: Array, seed: int) -> Array:
	var a: Array = arr.duplicate()
	var s := (absi(seed) * 2654435761 + 977) & 0x7fffffff
	for i in range(a.size() - 1, 0, -1):
		s = _next(s)
		var j := (s >> 8) % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
	return a


## ---- questions --------------------------------------------------------------------------------

static func _option(id: String, name: Variant) -> Dictionary:
	var p := place(id)
	return {"id": id, "name": name, "lat": float(p.get("lat", 0.0)), "lon": float(p.get("lon", 0.0))}


## Name of a stop as shown on the route (its own name, else the place name).
static func stop_name(rid: String, stop_id: String) -> Variant:
	for s in stops(rid):
		if str(s["place"]) == stop_id:
			return s.get("name", place(stop_id).get("name", {}))
	return place(stop_id).get("name", {})


## Candidate distractor ids for question `step`: not the answer, not a stop already visited, at least
## MIN_GAP_KM from the answer. Later stops of the same route come first in `later`, other places in `other`.
static func distractor_pools(rid: String, step: int) -> Dictionary:
	var ids := stop_ids(rid)
	var ans: String = ids[step]
	var later: Array = []
	var other: Array = []
	var view := str(find(rid).get("view", "all"))
	for pid in place_table():
		var id := str(pid)
		if id == ans or ids.find(id) in range(0, step):
			continue
		if place_km(id, ans) < MIN_GAP_KM:
			continue
		if ids.has(id):
			later.append(id)
		else:
			var pl := place(id)
			if view == "all" or _in_view(view, pl):
				other.append(id)
	later.sort()
	other.sort()
	return {"later": later, "other": other}


static func _in_view(view: String, pl: Dictionary) -> bool:
	var v: Dictionary = {"north": [19.4, 22.9, 102.4, 108.0], "central": [13.4, 19.4, 104.4, 110.0], "south": [8.4, 13.4, 103.6, 109.6]}
	if not v.has(view):
		return true
	var b: Array = v[view]
	return float(pl["lat"]) >= b[0] and float(pl["lat"]) <= b[1] and float(pl["lon"]) >= b[2] and float(pl["lon"]) <= b[3]


## Question for stop `step` (1..n-1): the answer plus two distractors, in a seed-dependent order. Up to one
## distractor is a later stop of the same route (tests the order), the rest are other places of the map.
## Two options never share a name. {} when the step is out of range or too few distractors exist.
static func make_question(rid: String, step: int, seed: int = 0) -> Dictionary:
	var ids := stop_ids(rid)
	if step < 1 or step >= ids.size():
		return {}
	var ans: String = ids[step]
	var pools := distractor_pools(rid, step)
	var picked: Array = []
	var names := {str(_vi(stop_name(rid, ans))): true}
	var order_later: Array = shuffled(pools["later"], seed * 13 + step)
	var order_other: Array = shuffled(pools["other"], seed * 31 + step * 7 + 5)
	if not order_later.is_empty():
		_try_add(picked, names, order_later[0], rid)
	for id in order_other:
		if picked.size() >= OPTIONS - 1:
			break
		_try_add(picked, names, id, rid)
	for id in order_later:
		if picked.size() >= OPTIONS - 1:
			break
		_try_add(picked, names, id, rid)
	if picked.size() < OPTIONS - 1:
		return {}
	var opts: Array = [_option(ans, stop_name(rid, ans))]
	for id in picked:
		opts.append(_option(id, stop_name(rid, id)))
	opts = shuffled(opts, seed * 17 + step * 3 + 1)
	var ai := 0
	for i in opts.size():
		if opts[i]["id"] == ans:
			ai = i
	return {"route": rid, "step": step, "answer": ans, "options": opts, "answer_index": ai}


static func _try_add(picked: Array, names: Dictionary, id: String, rid: String) -> void:
	if picked.has(id):
		return
	var nm := str(_vi(stop_name(rid, id)))
	if names.has(nm):
		return
	names[nm] = true
	picked.append(id)


## Vietnamese text of a {vi, en} entry, used only to compare names (language independent).
static func _vi(d: Variant) -> String:
	if d is Dictionary:
		return str(d.get("vi", ""))
	return str(d)


static func is_correct(q: Dictionary, option_id: String) -> bool:
	return not q.is_empty() and str(q.get("answer", "")) == option_id


## True when `picked` is exactly the route's stops in order from the start (a prefix of the route).
static func validate_order(rid: String, picked: Array) -> bool:
	var ids := stop_ids(rid)
	if picked.is_empty() or picked.size() > ids.size():
		return false
	for i in picked.size():
		if str(picked[i]) != ids[i]:
			return false
	return true


## The stop to find next, given how many stops are already revealed (the start counts). -1 when done.
static func next_step(rid: String, revealed: int) -> int:
	return revealed if revealed < stop_ids(rid).size() else -1


## ---- scoring ----------------------------------------------------------------------------------

static func points_for(wrong_tries: int) -> int:
	if wrong_tries <= 0:
		return POINTS_FIRST
	if wrong_tries == 1:
		return POINTS_SECOND
	return 0


static func total_points(wrong_list: Array) -> int:
	var t := 0
	for w in wrong_list:
		t += points_for(int(w))
	return t


static func stars(points: int, max_pts: int) -> int:
	if max_pts <= 0:
		return 0
	if points * 10 >= max_pts * 9:
		return 3
	if points * 10 >= max_pts * 6:
		return 2
	return 1


## 0 none finished, 1 any route finished, 2 every route finished, 3 every route with three stars.
static func badge_level(best: Dictionary) -> int:
	var done := 0
	var full := 0
	for rid in route_ids():
		var s := int(best.get(rid, 0))
		if s >= 1:
			done += 1
		if s >= 3:
			full += 1
	var n := count()
	if n > 0 and full == n:
		return 3
	if n > 0 and done == n:
		return 2
	return 1 if done > 0 else 0


## ---- validation (used by tests and tools) -----------------------------------------------------

static func validate() -> Array:
	var e: Array = []
	var seen := {}
	for r in routes():
		var rid := str(r.get("id", ""))
		if rid == "" or seen.has(rid):
			e.append("empty or duplicate route id: " + rid)
		seen[rid] = true
		if not LABELS.has(str(r.get("label", ""))):
			e.append("%s: bad label" % rid)
		for k in ["title", "intro"]:
			if not _bi(r.get(k)):
				e.append("%s: %s needs vi and en" % [rid, k])
		if (r.get("sources", []) as Array).size() < 2:
			e.append("%s: needs 2 sources" % rid)
		if not ["all", "north", "central", "south"].has(str(r.get("view", "all"))):
			e.append("%s: bad view" % rid)
		var ss: Array = r.get("stops", [])
		if ss.size() < MIN_STOPS:
			e.append("%s: needs %d stops" % [rid, MIN_STOPS])
		var ids := {}
		var last_key := -1
		var any_disputed := false
		for s in ss:
			var pid := str(s.get("place", ""))
			if place(pid).is_empty():
				e.append("%s: unknown place %s" % [rid, pid])
			if ids.has(pid):
				e.append("%s: place %s twice" % [rid, pid])
			ids[pid] = true
			for k in ["name", "date", "hint", "fact"]:
				if not _bi(s.get(k)):
					e.append("%s/%s: %s needs vi and en" % [rid, pid, k])
			var key := int(s.get("key", -1))
			if key < last_key or key < 0:
				e.append("%s/%s: stops out of date order" % [rid, pid])
			last_key = key
			if bool(s.get("disputed", false)):
				any_disputed = true
				if not _bi(s.get("note")):
					e.append("%s/%s: disputed stop needs a note" % [rid, pid])
		if str(r.get("label", "")) == "disputed" and not any_disputed:
			e.append("%s: label disputed but no stop is marked" % rid)
		# every stop must be reachable as an answer, for several seeds
		for st in range(1, ss.size()):
			for sd in range(6):
				var q := make_question(rid, st, sd)
				if q.is_empty():
					e.append("%s step %d seed %d: no question" % [rid, st, sd])
					break
	return e


static func _bi(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""
