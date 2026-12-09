extends RefCounted
## "Tim diem sai thoi dai" (anachronism hunt). Pure static functions, headless-testable:
##   const AN = preload("res://src/core/anachron.gd")
##   var ids: Array = AN.session(seed, 6, done)      # random scenes, unmastered first
##   var order: Array = AN.item_order(scene, seed)   # shuffled item indices
##   var r: Dictionary = AN.grade(scene, picked)     # picked = item indices the player tapped
## Data: src/data/anachron.json (AI draft, needs teacher review). Scene:
##   {id, era, kind:"true"|"legend", title, desc, items:[{id, text, bad:bool, why}]}
## 7-9 items per scene, 2-3 of them anachronisms (bad). Every item has a why-line with its real dating.

const PATH := "res://src/data/anachron.json"
const KINDS: Array[String] = ["true", "legend"]

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func scenes() -> Array:
	return data().get("scenes", [])


static func eras() -> Array:
	return data().get("eras", [])


static func scene_by_id(id: String) -> Dictionary:
	for s in scenes():
		if str(s["id"]) == id:
			return s
	return {}


static func era_scenes(era: String) -> Array:
	var out: Array = []
	for s in scenes():
		if str(s["era"]) == era:
			out.append(s)
	return out


static func _tx(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, ""))
	return ""


static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and _tx(d, "vi").strip_edges() != "" and _tx(d, "en").strip_edges() != ""


## Problems found in a scene (empty = fine).
static func validate_scene(s: Dictionary, era_ids: Array) -> Array:
	var errs: Array = []
	var id := str(s.get("id", ""))
	if id == "":
		errs.append("scene without id")
	if not era_ids.has(str(s.get("era", ""))):
		errs.append("%s: unknown era" % id)
	if not KINDS.has(str(s.get("kind", ""))):
		errs.append("%s: bad kind" % id)
	for k in ["title", "desc"]:
		if not _bi_ok(s.get(k, null)):
			errs.append("%s: %s missing vi/en" % [id, k])
	var items: Array = s.get("items", [])
	if items.size() < 7 or items.size() > 9:
		errs.append("%s: needs 7-9 items, has %d" % [id, items.size()])
	var bad := bad_count(s)
	if bad < 2 or bad > 3:
		errs.append("%s: needs 2-3 anachronisms, has %d" % [id, bad])
	var seen := {}
	for it in items:
		var iid := str(it.get("id", ""))
		if iid == "" or seen.has(iid):
			errs.append("%s: missing or duplicate item id %s" % [id, iid])
		seen[iid] = true
		if not _bi_ok(it.get("text", null)):
			errs.append("%s: item text missing vi/en" % iid)
		if not _bi_ok(it.get("why", null)):
			errs.append("%s: item why missing vi/en" % iid)
		if not (it.get("bad", null) is bool):
			errs.append("%s: item bad flag missing" % iid)
	return errs


static func bad_count(s: Dictionary) -> int:
	var n := 0
	for it in s.get("items", []):
		if it.get("bad", false):
			n += 1
	return n


static func shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


## Item indices of a scene in a stable shuffled order for this seed.
static func item_order(s: Dictionary, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var idx: Array = []
	for i in (s["items"] as Array).size():
		idx.append(i)
	return shuffled(idx, rng)


## n scene ids: scenes not yet solved cleanly come first (shuffled), then solved ones (shuffled).
static func session(seed_value: int, n: int = 6, done: Dictionary = {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var fresh: Array = []
	var known: Array = []
	for s in scenes():
		if done.get(str(s["id"]), false):
			known.append(str(s["id"]))
		else:
			fresh.append(str(s["id"]))
	var all: Array = shuffled(fresh, rng) + shuffled(known, rng)
	return all.slice(0, mini(n, all.size()))


## Endless order for the streak mode: every scene once (shuffled), repeated with a new shuffle.
static func streak_order(seed_value: int, length: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array = []
	var ids: Array = []
	for s in scenes():
		ids.append(str(s["id"]))
	while out.size() < length and not ids.is_empty():
		var round_ids: Array = shuffled(ids, rng)
		# do not repeat the previous scene back to back
		if not out.is_empty() and round_ids[0] == out[-1] and round_ids.size() > 1:
			var t: Variant = round_ids[0]
			round_ids[0] = round_ids[1]
			round_ids[1] = t
		out.append_array(round_ids)
	return out.slice(0, length)


## Grade a guess. picked = item indices tapped. hits = anachronisms found, wrong = tapped but fine,
## missed = anachronisms not found. perfect = all found and nothing wrong. points = 10 per hit, -5 per wrong, min 0.
static func grade(s: Dictionary, picked: Array) -> Dictionary:
	var items: Array = s["items"]
	var hits := 0
	var wrong := 0
	var missed := 0
	var picked_set := {}
	for p in picked:
		picked_set[int(p)] = true
	for i in items.size():
		var bad: bool = items[i].get("bad", false)
		var tapped: bool = picked_set.has(i)
		if bad and tapped:
			hits += 1
		elif bad:
			missed += 1
		elif tapped:
			wrong += 1
	return {"hits": hits, "wrong": wrong, "missed": missed,
		"perfect": wrong == 0 and missed == 0, "points": maxi(0, hits * 10 - wrong * 5)}
