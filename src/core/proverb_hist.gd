extends RefCounted
## "Cau noi, cau chuyen" (famous sayings and who or what they belong to) core. Pure and deterministic: no nodes,
## no Save access. Rounds are built from an integer seed.
##   const PH := preload("res://src/core/proverb_hist.gd")
##   PH.items(), PH.find("thu_do"), PH.ids()
##   PH.make_session(seed)   -> [{"sayings": [3 ids], "whos": [same 3 ids, other order]}] (every saying once)
##   PH.match_ok(saying_id, who_id), PH.stars(wrong)
## Data: src/data/proverb_hist.json (AI draft; each entry has sources + confidence, see docs/research/proverb_hist.md).
## Labels: true / disputed / tradition / legend.

const PATH := "res://src/data/proverb_hist.json"
const LABELS: Array[String] = ["true", "disputed", "tradition", "legend"]
const CONFIDENCE: Array[String] = ["high", "medium", "low"]
const ROUND_LEN := 3

static var _cache: Dictionary = {}
static var _index: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
				for i in (p.get("items", []) as Array).size():
					_index[str(p["items"][i]["id"])] = i
	return _cache


static func items() -> Array:
	return data().get("items", [])


static func count() -> int:
	return items().size()


static func find(id: String) -> Dictionary:
	data()
	if _index.has(id):
		return items()[int(_index[id])]
	return {}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for it in items():
		out.append(str(it["id"]))
	return out


static func label_valid(l: String) -> bool:
	return LABELS.has(l)


static func _next(state: int) -> int:
	return (state * 1103515245 + 12345) & 0x7fffffff


## Fisher-Yates shuffle of a copy driven by the seed.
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


## One round for the given ids: sayings in the given order, "whos" shuffled so that no position lines up
## with its saying when that is possible (3 or more entries).
static func make_round(round_ids: Array, seed: int) -> Dictionary:
	var whos: Array = shuffled(round_ids, seed)
	for k in 8:
		if round_ids.size() < 2 or not _aligned(round_ids, whos):
			break
		whos = shuffled(round_ids, seed + 101 * (k + 1))
	return {"sayings": round_ids.duplicate(), "whos": whos}


static func _aligned(a: Array, b: Array) -> bool:
	for i in a.size():
		if a[i] == b[i]:
			return true
	return false


## All entries once, in rounds of ROUND_LEN (the last round may be shorter; a lone leftover is folded into
## the previous round so no round has a single pair).
static func make_session(seed: int) -> Array:
	var order: Array = shuffled(ids(), seed)
	var groups: Array = []
	var i := 0
	while i < order.size():
		groups.append(order.slice(i, i + ROUND_LEN))
		i += ROUND_LEN
	if groups.size() > 1 and (groups[groups.size() - 1] as Array).size() == 1:
		var lone: Array = groups.pop_back()
		(groups[groups.size() - 1] as Array).append_array(lone)
	var out: Array = []
	for g in groups.size():
		out.append(make_round(groups[g], seed * 7 + g * 13 + 1))
	return out


static func match_ok(saying_id: String, who_id: String) -> bool:
	return saying_id != "" and saying_id == who_id and not find(saying_id).is_empty()


## 3 stars for a round with no mistakes, 2 for one or two, 1 otherwise.
static func stars(wrong: int) -> int:
	if wrong <= 0:
		return 3
	if wrong <= 2:
		return 2
	return 1


## Problems in the data (empty = fine). Every saying needs an attribution, a label, a confidence, a context and
## at least one source; saying texts and attributions must be unique.
static func problems() -> Array:
	var out: Array = []
	var sayings := {}
	var whos := {}
	var seen_ids := {}
	for it in items():
		var id := str(it.get("id", ""))
		if id == "" or seen_ids.has(id):
			out.append("missing or duplicate id " + id)
		seen_ids[id] = true
		for k in ["saying", "who", "when", "context"]:
			var d: Variant = it.get(k, null)
			if not (d is Dictionary) or str(d.get("vi", "")).strip_edges() == "" or str(d.get("en", "")).strip_edges() == "":
				out.append("%s: %s needs vi and en" % [id, k])
		if not label_valid(str(it.get("label", ""))):
			out.append("%s: bad label" % id)
		if not CONFIDENCE.has(str(it.get("confidence", ""))):
			out.append("%s: bad confidence" % id)
		var src: Variant = it.get("sources", [])
		if not (src is Array) or (src as Array).is_empty():
			out.append("%s: no source" % id)
		elif not bool(it.get("single_source", false)) and (src as Array).size() < 2:
			out.append("%s: one source must be marked single_source" % id)
		if str(it.get("label", "")) != "true" and not (it.get("note", null) is Dictionary):
			out.append("%s: a non-verified entry needs a note" % id)
		var sv: String = str((it.get("saying", {}) as Dictionary).get("vi", ""))
		var wv: String = str((it.get("who", {}) as Dictionary).get("vi", ""))
		if sayings.has(sv):
			out.append("duplicate saying " + id)
		if whos.has(wv):
			out.append("duplicate attribution " + id)
		sayings[sv] = true
		whos[wv] = true
	return out
