extends RefCounted
## "Hai goc nhin / Nha su hoc nhi" (two views) logic. Pure static functions, headless-testable:
##   const TV = preload("res://src/core/two_views.gd")
##   var cases: Array = TV.session(seed, 5, done)      # topics, not-yet-perfect ones first
##   var steps: Array = TV.steps(topic, rng_seed)      # the 3 questions of one case
## Data: src/data/two_views.json (AI draft, needs teacher / historian review).
##
## Topic: {id, label:"true"|"disputed"|"legend", era, title, question, event:int|null,
##         accounts:[{id, kind, year, event?, source, author, says}] (2-3), earliest:id, earliest_why,
##         explain:{right, wrong:[2], why}, limit:{right, wrong:[2], why}, game, sources:[str], review}
##   year = year the text was written (negative = BC, 0 = cannot be dated); event = year of the event it describes.
## Step:  {type:"earliest", options:[{id, ok}]}  |  {type:"explain"|"limit", options:[{text:{vi,en}, ok}] x3}
## Each case is worth 3 points (one per step answered right on the first try); saved in Save key tv_done.

const PATH := "res://src/data/two_views.json"
const LABELS: Array[String] = ["true", "disputed", "legend"]
const KINDS: Array[String] = ["chronicle", "legend", "archaeology", "modern"]
const POINTS_PER_CASE := 3
const RANK_PCT: Array[int] = [0, 20, 45, 70, 90]   # minimum percent of all points for rank 0..4
const NEAR_GAP := 60
const LATER_GAP := 400

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func topics() -> Array:
	return data().get("topics", [])


static func topic(id: String) -> Dictionary:
	for t in topics():
		if str(t.get("id", "")) == id:
			return t
	return {}


static func primer_cards() -> Array:
	return data().get("primer", {}).get("cards", [])


static func primer_quiz() -> Array:
	return data().get("primer", {}).get("quiz", [])


static func _tx(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, ""))
	return ""


static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and _tx(d, "vi").strip_edges() != "" and _tx(d, "en").strip_edges() != ""


## Years between the event an account describes and the moment it was written; -1 when unknown
## (undated account, or the event has no date).
static func gap(t: Dictionary, acc: Dictionary) -> int:
	var y := int(acc.get("year", 0))
	if y == 0:
		return -1
	var ev: Variant = acc.get("event", t.get("event", null))
	if ev == null:
		return -1
	return maxi(0, y - int(ev))


## Sort key used to decide "which account is earliest": the gap when known, else the writing year.
## Undated accounts return a huge number (they can never be the answer).
static func metric(t: Dictionary, acc: Dictionary) -> int:
	if int(acc.get("year", 0)) == 0:
		return 1 << 30
	var g := gap(t, acc)
	return g if g >= 0 else int(acc["year"]) + 10000


static func gap_band(g: int) -> String:
	if g < 0:
		return ""
	if g <= NEAR_GAP:
		return "near"
	if g <= LATER_GAP:
		return "later"
	return "far"


## Problems found in a topic (empty = fine).
static func validate_topic(t: Dictionary) -> Array:
	var errs: Array = []
	var id := str(t.get("id", ""))
	if id == "":
		errs.append("topic without id")
	if not LABELS.has(str(t.get("label", ""))):
		errs.append("%s: bad label" % id)
	for k in ["era", "title", "question", "earliest_why", "game", "review"]:
		if not _bi_ok(t.get(k, null)):
			errs.append("%s: %s missing vi/en" % [id, k])
	if (t.get("sources", []) as Array).is_empty():
		errs.append("%s: no sources" % id)
	var accs: Array = t.get("accounts", [])
	if accs.size() < 2 or accs.size() > 3:
		errs.append("%s: needs 2-3 accounts, has %d" % [id, accs.size()])
	var ids := {}
	var dated := 0
	for a in accs:
		var aid := str(a.get("id", ""))
		if aid == "" or ids.has(aid):
			errs.append("%s: missing or duplicate account id" % id)
		ids[aid] = true
		if not KINDS.has(str(a.get("kind", ""))):
			errs.append("%s/%s: bad kind" % [id, aid])
		for k in ["source", "author", "says"]:
			if not _bi_ok(a.get(k, null)):
				errs.append("%s/%s: %s missing vi/en" % [id, aid, k])
		if int(a.get("year", 0)) != 0:
			dated += 1
	if dated < 1:
		errs.append("%s: no dated account" % id)
	var e := str(t.get("earliest", ""))
	if not ids.has(e):
		errs.append("%s: earliest points to an unknown account" % id)
	else:
		var best := {}
		for a in accs:
			if str(a["id"]) == e:
				best = a
		if int(best.get("year", 0)) == 0:
			errs.append("%s: earliest account must be dated" % id)
		for a in accs:
			if str(a["id"]) != e and metric(t, a) < metric(t, best):
				errs.append("%s: account %s is closer to its event than the 'earliest' answer" % [id, a["id"]])
	for qk in ["explain", "limit"]:
		var q: Variant = t.get(qk, null)
		if not (q is Dictionary):
			errs.append("%s: %s missing" % [id, qk])
			continue
		for k in ["right", "why"]:
			if not _bi_ok(q.get(k, null)):
				errs.append("%s: %s.%s missing vi/en" % [id, qk, k])
		var wr: Array = q.get("wrong", [])
		if wr.size() != 2:
			errs.append("%s: %s needs exactly 2 wrong answers" % [id, qk])
		for w in wr:
			if not _bi_ok(w):
				errs.append("%s: %s wrong answer missing vi/en" % [id, qk])
			elif _tx(w, "vi") == _tx(q.get("right", {}), "vi"):
				errs.append("%s: %s wrong equals right" % [id, qk])
	return errs


static func validate_quiz(q: Dictionary) -> Array:
	var errs: Array = []
	for k in ["q", "right", "why"]:
		if not _bi_ok(q.get(k, null)):
			errs.append("quiz: %s missing vi/en" % k)
	var wr: Array = q.get("wrong", [])
	if wr.size() != 2:
		errs.append("quiz: needs exactly 2 wrong answers")
	for w in wr:
		if not _bi_ok(w):
			errs.append("quiz: wrong answer missing vi/en")
	return errs


static func shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out


## Cases the player has not yet got 3/3 on come first (shuffled), then the rest (shuffled).
## done: {topic id: best points 0-3}.
static func session(seed_value: int, n: int = 5, done: Dictionary = {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var fresh: Array = []
	var known: Array = []
	for t in topics():
		if int(done.get(str(t["id"]), 0)) >= POINTS_PER_CASE:
			known.append(t)
		else:
			fresh.append(t)
	var all: Array = shuffled(fresh, rng) + shuffled(known, rng)
	return all.slice(0, mini(n, all.size()))


## The three questions of one case. Options are shuffled (deterministic for a seed).
static func steps(t: Dictionary, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var opts1: Array = []
	for a in t["accounts"]:
		opts1.append({"id": str(a["id"]), "ok": str(a["id"]) == str(t["earliest"])})
	var out: Array = [{"type": "earliest", "options": shuffled(opts1, rng)}]
	for qk in ["explain", "limit"]:
		var q: Dictionary = t[qk]
		var o: Array = [{"text": q["right"], "ok": true}]
		for w in q["wrong"]:
			o.append({"text": w, "ok": false})
		out.append({"type": qk, "options": shuffled(o, rng)})
	return out


static func quiz_options(q: Dictionary, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var o: Array = [{"text": q["right"], "ok": true}]
	for w in q["wrong"]:
		o.append({"text": w, "ok": false})
	return shuffled(o, rng)


static func points_max() -> int:
	return topics().size() * POINTS_PER_CASE


## Sum of best points over all known topics (ignores stale ids).
static func points_total(done: Dictionary) -> int:
	var sum := 0
	for t in topics():
		sum += clampi(int(done.get(str(t["id"]), 0)), 0, POINTS_PER_CASE)
	return sum


## 0..4: Trainee detective ... Young historian.
static func rank_index(done: Dictionary) -> int:
	var mx := points_max()
	if mx <= 0:
		return 0
	var pct := points_total(done) * 100.0 / mx
	var r := 0
	for i in RANK_PCT.size():
		if pct >= RANK_PCT[i]:
			r = i
	return r
