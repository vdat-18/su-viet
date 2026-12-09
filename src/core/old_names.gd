extends RefCounted
## "Ten xua, ten nay" (old names, new names) logic. Pure static functions, headless-testable:
##   const ON = preload("res://src/core/old_names.gd")
##   var rounds: Array = ON.quiz_session(seed, 8, era, known)   # "which place is this today?" (4 choices)
##   var set: Dictionary = ON.match_session(seed, 5)             # pair old names with today's places
##   var pins: Array = ON.pin_session(seed, 6)                   # tap the place on the sketch map
## Data: src/data/old_names.json (AI draft, needs teacher / historian review, see docs/research/old_names.md).
## "where" + "prov" give the place under the administrative structure in force since 1 July 2025 (34
## provincial-level units). Item "was" notes the pre-2025 province where that name is still common.
## Pin rounds reuse the coordinates of src/data/places.json (read only) through an item's "place" id.
##
## Item:  {id, kind, era, old:{vi,en}, prov, where:{vi,en}, what, when, who, label:"true"|"legend", quiz:bool,
##         place?:places.json id, was?:{vi,en}, note?:{vi,en}}
## Quiz round:  {type:"quiz", item, options:[{text:{vi,en}, ok:bool, prov}] x4}
## Match set:   {items:[item x n], right:[item idx in display order], left:[item idx shuffled]}  (see is_pair)
## Pin round:   {id, name:{vi,en}, lat, lon, uncertain, place, item}  (one round per spot)

const PATH := "res://src/data/old_names.json"
const PLACES := "res://src/data/places.json"
const KINDS: Array[String] = ["country", "region", "capital", "city", "citadel"]
const LABELS: Array[String] = ["true", "legend"]

static var _cache: Dictionary = {}
static var _places: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func items() -> Array:
	return data().get("items", [])


static func eras() -> Array:
	return data().get("eras", [])


static func provinces() -> Dictionary:
	return data().get("provinces", {})


static func _tx(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, ""))
	return ""


static func _bi(vi: String, en: String) -> Dictionary:
	return {"vi": vi, "en": en}


static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and _tx(d, "vi").strip_edges() != "" and _tx(d, "en").strip_edges() != ""


static func item(id: String) -> Dictionary:
	for it: Dictionary in items():
		if str(it.get("id", "")) == id:
			return it
	return {}


## Items of one era ("" = all), in data order.
static func of_era(era: String) -> Array:
	var out: Array = []
	for it: Dictionary in items():
		if era == "" or str(it.get("era", "")) == era:
			out.append(it)
	return out


## Text of a province-level unit (or area) in one language.
static func prov_name(prov_id: String, lang: String) -> String:
	var p: Variant = provinces().get(prov_id, {})
	if p is Dictionary:
		return _tx(p.get("name", {}), lang)
	return ""


## "Hoi An, Da Nang": the place today, under the current structure.
static func now_text(it: Dictionary, lang: String) -> String:
	var pn := prov_name(str(it.get("prov", "")), lang)
	var w := _tx(it.get("where", {}), lang)
	if w == "" or w == pn:
		return pn
	if provinces().get(str(it.get("prov", "")), {}).get("area", false):
		return w
	return "%s, %s" % [w, pn]


static func now_bi(it: Dictionary) -> Dictionary:
	return _bi(now_text(it, "vi"), now_text(it, "en"))


## True when the answer depends on the 2025 merger (the item notes a pre-2025 province).
static func exposed(it: Dictionary) -> bool:
	return it.has("was")


## Problems found in the data (empty = fine). place_ids: ids of src/data/places.json (may be empty to skip).
static func problems(d: Dictionary, place_ids: Array = []) -> Array:
	var out: Array = []
	var its: Array = d.get("items", [])
	var provs: Dictionary = d.get("provinces", {})
	var era_ids: Array = []
	for e: Dictionary in d.get("eras", []):
		era_ids.append(str(e.get("id", "")))
		if not _bi_ok(e):
			out.append("era %s: missing text" % e.get("id", "?"))
	var seen := {}
	for it: Dictionary in its:
		var id := str(it.get("id", ""))
		if id == "" or seen.has(id):
			out.append("bad or duplicate id '%s'" % id)
		seen[id] = true
		for k in ["old", "what", "when", "who"]:
			if not _bi_ok(it.get(k, null)):
				out.append("%s: %s needs vi and en" % [id, k])
		if it.has("where") and not (it["where"] is Dictionary):
			out.append("%s: where must be a dictionary" % id)
		if it.has("was") and not _bi_ok(it["was"]):
			out.append("%s: was needs vi and en" % id)
		if it.has("note") and not _bi_ok(it["note"]):
			out.append("%s: note needs vi and en" % id)
		if not KINDS.has(str(it.get("kind", ""))):
			out.append("%s: bad kind" % id)
		if not era_ids.has(str(it.get("era", ""))):
			out.append("%s: bad era" % id)
		if not LABELS.has(str(it.get("label", ""))):
			out.append("%s: bad label" % id)
		var pv := str(it.get("prov", ""))
		if not provs.has(pv):
			out.append("%s: unknown prov '%s'" % [id, pv])
		elif not _bi_ok(provs[pv].get("name", null)):
			out.append("%s: prov %s has no name" % [id, pv])
		if bool(it.get("quiz", false)) and str(it.get("kind", "")) == "country":
			out.append("%s: a country name cannot be a quiz item" % id)
		if it.has("place") and not place_ids.is_empty() and not place_ids.has(str(it["place"])):
			out.append("%s: place '%s' is not in places.json" % [id, it["place"]])
	return out


# ---- randomness ---------------------------------------------------------------------------------

static func _shuffle(a: Array, rng: RandomNumberGenerator) -> Array:
	var b := a.duplicate()
	for i in range(b.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = b[i]
		b[i] = b[j]
		b[j] = t
	return b


static func quizzable(era: String = "") -> Array:
	var out: Array = []
	for it: Dictionary in of_era(era):
		if bool(it.get("quiz", false)):
			out.append(it)
	return out


## Items not yet answered right first time come before the ones already known (each group shuffled).
static func _prefer_new(pool: Array, known: Dictionary, rng: RandomNumberGenerator) -> Array:
	var fresh: Array = []
	var seen: Array = []
	for it: Dictionary in pool:
		if known.has(str(it["id"])):
			seen.append(it)
		else:
			fresh.append(it)
	return _shuffle(fresh, rng) + _shuffle(seen, rng)


# ---- quiz ---------------------------------------------------------------------------------------

## 3 wrong answers for `it`: places of other provinces, no two with the same text. Era-mates come first so
## the wrong answers are not obviously from another age.
static func distractors(it: Dictionary, rng: RandomNumberGenerator, n: int = 3) -> Array:
	var all := quizzable()
	var same: Array = []
	var other: Array = []
	for c: Dictionary in all:
		if str(c["prov"]) == str(it["prov"]) or str(c["id"]) == str(it["id"]):
			continue
		if str(c["era"]) == str(it["era"]):
			same.append(c)
		else:
			other.append(c)
	var out: Array = []
	var used := {now_text(it, "vi"): true}
	var provs_used := {str(it["prov"]): true}
	for c: Dictionary in _shuffle(same, rng) + _shuffle(other, rng):
		var t := now_text(c, "vi")
		if used.has(t) or provs_used.has(str(c["prov"])):
			continue
		used[t] = true
		provs_used[str(c["prov"])] = true
		out.append(c)
		if out.size() >= n:
			break
	return out


static func quiz_round(it: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var opts: Array = [{"text": now_bi(it), "ok": true, "prov": str(it["prov"])}]
	for c: Dictionary in distractors(it, rng):
		opts.append({"text": now_bi(c), "ok": false, "prov": str(c["prov"])})
	return {"type": "quiz", "item": it, "options": _shuffle(opts, rng)}


## n quiz rounds (default 8) from the era ("" = all). `known` = {item id: true} answered right before.
static func quiz_session(seed_value: int, n: int = 8, era: String = "", known: Dictionary = {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool := _prefer_new(quizzable(era), known, rng)
	var out: Array = []
	for it: Dictionary in pool.slice(0, n):
		out.append(quiz_round(it, rng))
	return out


# ---- matching -----------------------------------------------------------------------------------

## A set of n items with different current places. Left column = old names (in `left` order, item idx),
## right column = today's places (in `right` order, item idx). Old name a pairs with place b when a == b.
static func match_session(seed_value: int, n: int = 5, era: String = "", known: Dictionary = {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var chosen: Array = []
	var provs_used := {}
	var texts_used := {}
	for it: Dictionary in _prefer_new(quizzable(era), known, rng):
		var t := now_text(it, "vi")
		if provs_used.has(str(it["prov"])) or texts_used.has(t):
			continue
		provs_used[str(it["prov"])] = true
		texts_used[t] = true
		chosen.append(it)
		if chosen.size() >= n:
			break
	var idx: Array = []
	for i in chosen.size():
		idx.append(i)
	return {"items": chosen, "left": _shuffle(idx, rng), "right": _shuffle(idx, rng)}


static func is_pair(left_idx: int, right_idx: int) -> bool:
	return left_idx == right_idx


# ---- map pins -----------------------------------------------------------------------------------

static func _place_table() -> Dictionary:
	if _places.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
		if p is Dictionary:
			for pl: Dictionary in p.get("places", []):
				_places[str(pl.get("id", ""))] = pl
	return _places


static func place_ids() -> Array:
	return _place_table().keys()


## Rounds usable for the map: items whose "place" is in src/data/places.json (coordinates reused, not copied).
static func pin_pool() -> Array:
	var out: Array = []
	var tbl := _place_table()
	for it: Dictionary in items():
		var pid := str(it.get("place", ""))
		if pid == "" or not tbl.has(pid):
			continue
		var pl: Dictionary = tbl[pid]
		if not (pl.has("lat") and pl.has("lon")):
			continue
		out.append({"id": str(it["id"]), "name": it["old"], "lat": float(pl["lat"]), "lon": float(pl["lon"]),
			"uncertain": bool(pl.get("uncertain", false)), "place": pid, "item": it})
	return out


static func pin_session(seed_value: int, n: int = 6, known: Dictionary = {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool := pin_pool()
	var fresh: Array = []
	var seen: Array = []
	for r: Dictionary in pool:
		if known.has(str(r["id"])):
			seen.append(r)
		else:
			fresh.append(r)
	var out: Array = []
	var spots := {}
	for r: Dictionary in _shuffle(fresh, rng) + _shuffle(seen, rng):
		if spots.has(str(r["place"])):
			continue   # several names of one city share a spot: ask it once
		spots[str(r["place"])] = true
		out.append(r)
		if out.size() >= n:
			break
	return out
