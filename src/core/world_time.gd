extends RefCounted
## "The World at the Same Time" (Thế giới cùng thời) logic. Pure static functions, headless-testable:
##   const WT = preload("res://src/core/world_time.gd")
##   var qs: Array = WT.quiz_session(seed, 6, done)     # "who else was happening": pick the contemporaneous world event
##   var os: Array = WT.order_session(seed, 8)          # "who came first": order two events
## Data: src/data/world_time.json (AI draft, needs teacher review). Sources: docs/research/world_time.md.
##
## Event: {id, year:int (negative = BCE), approx:bool, episode, label:"true"|"legend", vi, en, why:{vi,en},
##         world:[{id, year, approx, region, vi, en}]}   (1-3 world events within a few years or the same century)
## Quiz round:  {type:"quiz", ev, options:[{w: world event, ok:bool} x3]}
## Order round: {type:"order", a:item, b:item, earlier:"a"|"b"}   item: {id, year, approx, side:"vn"|"world", region, vi, en}

const PATH := "res://src/data/world_time.json"
const LABELS: Array[String] = ["true", "legend"]
const REGIONS: Array[String] = ["cn", "ea", "sea", "in", "wa", "eu", "af", "am"]
const MIN_QUIZ_GAP := 150      # distractors come from events at least this many years away
const MIN_ORDER_GAP := 5       # years between the two events of an order round
const MIN_ORDER_GAP_APPROX := 30

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


## Vietnamese events, oldest first.
static func events() -> Array:
	var a: Array = (data().get("events", []) as Array).duplicate()
	a.sort_custom(func(x, y): return int(x["year"]) < int(y["year"]))
	return a


## All world events (deduplicated by year + text), oldest first. Each gets "via": [vn event ids].
static func world_events() -> Array:
	var seen: Dictionary = {}
	var out: Array = []
	for e in events():
		for w in e.get("world", []):
			var key := "%d|%s" % [int(w["year"]), str(w["vi"])]
			if seen.has(key):
				(seen[key]["via"] as Array).append(str(e["id"]))
				continue
			var c: Dictionary = (w as Dictionary).duplicate()
			c["via"] = [str(e["id"])]
			seen[key] = c
			out.append(c)
	out.sort_custom(func(x, y): return int(x["year"]) < int(y["year"]))
	return out


static func _tx(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, ""))
	return ""


static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and _tx(d, "vi").strip_edges() != "" and _tx(d, "en").strip_edges() != ""


# ---- years and centuries -------------------------------------------------------------------------

## "257 TCN" / "257 BCE", with "khoảng " / "c. " in front when approximate.
static func year_label(y: int, approx: bool, lang: String) -> String:
	var n := absi(y)
	var s := str(n)
	if lang == "en":
		s += " BCE" if y < 0 else " CE"
		return ("c. " if approx else "") + s
	s += " TCN" if y < 0 else ""
	return ("khoảng " if approx else "") + s


## Century index: 1..21 for CE, -1..-5 for BCE (there is no year 0). 1 = years 1-100.
static func century_of(y: int) -> int:
	if y > 0:
		return int(floor((y - 1) / 100.0)) + 1
	return -(int(floor((-y - 1) / 100.0)) + 1)


static func century_label(c: int, lang: String) -> String:
	var n := absi(c)
	if lang == "en":
		var suf := "th"
		if n % 100 < 11 or n % 100 > 13:
			suf = {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
		return "%d%s century %s" % [n, suf, "BCE" if c < 0 else "CE"]
	return "Thế kỷ %d%s" % [n, " TCN" if c < 0 else ""]


## Centuries that have at least one Vietnamese or world event, oldest first.
static func centuries() -> Array:
	var seen: Dictionary = {}
	for e in events():
		seen[century_of(int(e["year"]))] = true
	for w in world_events():
		seen[century_of(int(w["year"]))] = true
	var out: Array = seen.keys()
	out.sort()
	return out


static func in_century(items: Array, c: int) -> Array:
	var out: Array = []
	for it in items:
		if century_of(int(it["year"])) == c:
			out.append(it)
	return out


# ---- validation ----------------------------------------------------------------------------------

static func validate_event(e: Dictionary, ep_ids: Array) -> Array:
	var errs: Array = []
	var id := str(e.get("id", ""))
	if id == "":
		errs.append("event without id")
	if not LABELS.has(str(e.get("label", ""))):
		errs.append("%s: bad label" % id)
	if not (e.get("year") is float or e.get("year") is int) or int(e.get("year", 0)) == 0:
		errs.append("%s: bad year" % id)
	if not _bi_ok(e):
		errs.append("%s: missing vi/en" % id)
	if not _bi_ok(e.get("why", null)):
		errs.append("%s: why note missing vi/en" % id)
	if not ep_ids.has(str(e.get("episode", ""))):
		errs.append("%s: unknown episode %s" % [id, str(e.get("episode", ""))])
	var ws: Array = e.get("world", [])
	if ws.is_empty() or ws.size() > 3:
		errs.append("%s: needs 1-3 world events, has %d" % [id, ws.size()])
	for w in ws:
		var wid := str(w.get("id", ""))
		if wid == "":
			errs.append("%s: world event without id" % id)
		if not REGIONS.has(str(w.get("region", ""))):
			errs.append("%s/%s: bad region" % [id, wid])
		if not _bi_ok(w):
			errs.append("%s/%s: missing vi/en" % [id, wid])
		if int(w.get("year", 0)) == 0:
			errs.append("%s/%s: bad year" % [id, wid])
		elif not near(e, w):
			errs.append("%s/%s: %d is not within a few years or the same century of %d" % [id, wid, int(w["year"]), int(e["year"])])
	return errs


## "Within a few years or the same century" - the data rule for a pairing.
static func near(e: Dictionary, w: Dictionary) -> bool:
	var a := int(e["year"])
	var b := int(w["year"])
	if century_of(a) == century_of(b):
		return true
	if bool(e.get("approx", false)) or bool(w.get("approx", false)):
		return absi(a - b) <= 60  # "khoảng" dates carry their own margin
	return absi(a - b) <= 25


# ---- shuffling helpers ---------------------------------------------------------------------------

static func shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


static func _order(items: Array, done: Dictionary, rng: RandomNumberGenerator) -> Array:
	var fresh: Array = []
	var known: Array = []
	for it in items:
		if done.get(str(it["id"]), false):
			known.append(it)
		else:
			fresh.append(it)
	return shuffled(fresh, rng) + shuffled(known, rng)


# ---- quiz: who else was happening ----------------------------------------------------------------

## n rounds; events not yet solved without a mistake come first. done: {event id: true}.
static func quiz_session(seed_value: int, n: int = 6, done: Dictionary = {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var all := events()
	var picked := _order(all, done, rng).slice(0, mini(n, all.size()))
	var pool := world_events()
	var out: Array = []
	for e in picked:
		out.append(quiz_round(e, pool, rng))
	return out


## One right answer (a contemporaneous world event of `ev`) and 2 distractors from other eras and,
## where possible, other regions than the right answer.
static func quiz_round(ev: Dictionary, pool: Array, rng: RandomNumberGenerator) -> Dictionary:
	var rights: Array = ev["world"]
	var right: Dictionary = rights[rng.randi_range(0, rights.size() - 1)]
	var cands: Array = []
	for w in pool:
		if absi(int(w["year"]) - int(ev["year"])) >= MIN_QUIZ_GAP and str(w["vi"]) != str(right["vi"]):
			cands.append(w)
	cands = shuffled(cands, rng)
	var opts: Array = [{"w": right, "ok": true}]
	var used_regions := {str(right["region"]): true}
	for w in cands:
		if opts.size() >= 3:
			break
		if not used_regions.has(str(w["region"])):
			used_regions[str(w["region"])] = true
			opts.append({"w": w, "ok": false})
	for w in cands:
		if opts.size() >= 3:
			break
		var dup := false
		for o in opts:
			if str(o["w"]["vi"]) == str(w["vi"]):
				dup = true
		if not dup:
			opts.append({"w": w, "ok": false})
	return {"type": "quiz", "ev": ev, "options": shuffled(opts, rng)}


# ---- who came first ------------------------------------------------------------------------------

## All events as flat items {id, year, approx, side, region, vi, en}.
static func items() -> Array:
	var out: Array = []
	for e in events():
		out.append({"id": str(e["id"]), "year": int(e["year"]), "approx": bool(e["approx"]), "side": "vn", "region": "vn", "vi": e["vi"], "en": e["en"]})
	for w in world_events():
		out.append({"id": str(w["id"]), "year": int(w["year"]), "approx": bool(w["approx"]), "side": "world", "region": str(w["region"]), "vi": w["vi"], "en": w["en"]})
	return out


## True when the two items may be asked about: different years, with a margin that covers "khoảng".
static func pair_ok(a: Dictionary, b: Dictionary) -> bool:
	var gap := absi(int(a["year"]) - int(b["year"]))
	if gap < MIN_ORDER_GAP:
		return false
	if (bool(a["approx"]) or bool(b["approx"])) and gap < MIN_ORDER_GAP_APPROX:
		return false
	return str(a["vi"]) != str(b["vi"])


## "a" if a came first, "b" otherwise.
static func earlier(a: Dictionary, b: Dictionary) -> String:
	return "a" if int(a["year"]) < int(b["year"]) else "b"


## n rounds of two events each; most rounds pair a Vietnamese event with a world one.
static func order_session(seed_value: int, n: int = 8) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var all := items()
	var out: Array = []
	var guard := 0
	while out.size() < n and guard < 2000:
		guard += 1
		var a: Dictionary = all[rng.randi_range(0, all.size() - 1)]
		var b: Dictionary = all[rng.randi_range(0, all.size() - 1)]
		if not pair_ok(a, b):
			continue
		if out.size() % 3 != 2 and str(a["side"]) == str(b["side"]):
			continue  # two out of three rounds cross the two lanes
		var key := str(a["id"]) + "|" + str(b["id"])
		var dup := false
		for r in out:
			var k2 := str(r["a"]["id"]) + "|" + str(r["b"]["id"])
			if k2 == key or k2 == str(b["id"]) + "|" + str(a["id"]):
				dup = true
		if dup:
			continue
		out.append({"type": "order", "a": a, "b": b, "earlier": earlier(a, b)})
	return out
