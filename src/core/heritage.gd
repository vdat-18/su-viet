extends RefCounted
## "Di tich Viet Nam" logic (heritage sites map). Pure static functions, headless-testable:
##   const HG = preload("res://src/core/heritage.gd")
##   var d: Dictionary = HG.load_data()
## Data: src/data/heritage.json  {eras: [{id, name{vi,en}}], sites: [{id, name, lat, lon, where, region, era,
##   era_text, label ("true" | "legend" | "disputed"), eps [episode ids], what, fun, clue, source}]}.
## A site is "visited" (unlocked) once any of its episodes is finished (Save.episode_done) or the pupil has
## the unlock-all switch. The "where is it?" quiz reuses the projection and scoring of mapquiz_gen.gd.
## Save keys (namespace hr_): hr_seen (Array of site ids whose card was opened), hr_best (int, best quiz
## score of 600), hr_runs (int, quizzes finished).

const PATH := "res://src/data/heritage.json"
const MG := preload("res://src/core/mapquiz_gen.gd")
const LABELS: Array[String] = ["true", "legend", "disputed"]
const QUIZ_N := 6
const REGIONS: Array[String] = ["north", "central", "south"]


static func load_data(path: String = PATH) -> Dictionary:
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return p if p is Dictionary else {}


static func sites(d: Dictionary) -> Array:
	return d.get("sites", [])


static func eras(d: Dictionary) -> Array:
	return d.get("eras", [])


static func find(d: Dictionary, id: String) -> Dictionary:
	for s: Dictionary in sites(d):
		if s["id"] == id:
			return s
	return {}


## True when any episode of the site is finished (`done` is Save.d["done"]) or everything is unlocked.
static func visited(site: Dictionary, done: Dictionary, unlock_all: bool = false) -> bool:
	if unlock_all:
		return true
	for e in site.get("eps", []):
		if done.has(str(e)):
			return true
	return false


static func visited_count(d: Dictionary, done: Dictionary, unlock_all: bool = false) -> int:
	var n := 0
	for s: Dictionary in sites(d):
		if visited(s, done, unlock_all):
			n += 1
	return n


## Sites of an era id ("" = all), optionally only the visited ones. Keeps the file order.
static func filtered(d: Dictionary, era: String, only_visited: bool, done: Dictionary, unlock_all: bool = false) -> Array:
	var out: Array = []
	for s: Dictionary in sites(d):
		if era != "" and s["era"] != era:
			continue
		if only_visited and not visited(s, done, unlock_all):
			continue
		out.append(s)
	return out


## The episode that explains why the site is locked: the first one listed.
static func unlock_episode(site: Dictionary) -> String:
	var e: Array = site.get("eps", [])
	return str(e[0]) if not e.is_empty() else ""


## n different sites for the quiz, order fixed by the seed.
static func quiz_rounds(d: Dictionary, seed_value: int, n: int = QUIZ_N) -> Array:
	var p: Array = sites(d).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(p.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = p[i]
		p[i] = p[j]
		p[j] = t
	return p.slice(0, mini(n, p.size()))


## Sites whose exact spot is only known roughly (disputed) are judged more generously.
static func uncertain(site: Dictionary) -> bool:
	return str(site.get("label", "")) == "disputed"


## {km, stars 0..3, points 0..100} for a pin dropped at `px` on a map control of `size`.
static func grade(site: Dictionary, px: Vector2, size: Vector2) -> Dictionary:
	var dist := MG.pin_km(px, size, site)
	var u := uncertain(site)
	return {"km": dist, "stars": MG.stars(dist, u), "points": MG.points(dist, u)}


static func best() -> int:
	return int(Save.get_v("hr_best", 0))


## Store a finished quiz: best score and run counter. Returns true when it is a new best.
static func record_quiz(total: int) -> bool:
	Save.set_v("hr_runs", int(Save.get_v("hr_runs", 0)) + 1)
	var is_best := total > best()
	if is_best:
		Save.set_v("hr_best", total)
	return is_best


static func mark_seen(id: String) -> void:
	var a: Array = Save.get_v("hr_seen", [])
	if not a.has(id):
		a.append(id)
		Save.set_v("hr_seen", a)


## Data problems as text (empty = fine). `episode_ids` is the list of known episode ids.
static func validate(d: Dictionary, episode_ids: Array) -> Array:
	var errs: Array = []
	var era_ids: Array = []
	for e: Dictionary in eras(d):
		era_ids.append(e["id"])
	var seen := {}
	for s: Dictionary in sites(d):
		var id := str(s.get("id", ""))
		if id == "" or seen.has(id):
			errs.append("bad or duplicate id: %s" % id)
		seen[id] = true
		for k in ["name", "where", "era_text", "what", "fun", "clue"]:
			var v: Variant = s.get(k)
			if not (v is Dictionary and str(v.get("vi", "")) != "" and str(v.get("en", "")) != ""):
				errs.append("%s: %s needs vi and en" % [id, k])
		if not LABELS.has(str(s.get("label", ""))):
			errs.append("%s: label must be one of %s" % [id, LABELS])
		if not era_ids.has(s.get("era", "")):
			errs.append("%s: unknown era" % id)
		if not REGIONS.has(s.get("region", "")):
			errs.append("%s: unknown region" % id)
		if not str(s.get("source", "")).begins_with("https://"):
			errs.append("%s: source must be an https URL" % id)
		var lat := float(s.get("lat", 0.0))
		var lon := float(s.get("lon", 0.0))
		if lat < MG.VIEW[0] or lat > MG.VIEW[1] or lon < MG.VIEW[2] or lon > MG.VIEW[3]:
			errs.append("%s: outside the map" % id)
		var eps: Array = s.get("eps", [])
		if eps.is_empty():
			errs.append("%s: needs an episode" % id)
		for e in eps:
			if not episode_ids.has(str(e)):
				errs.append("%s: unknown episode %s" % [id, e])
	return errs
