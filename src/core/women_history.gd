extends RefCounted
## "Phu nu trong lich su Viet Nam" (women in Vietnamese history) core. Pure and deterministic: no nodes, no
## Save access, no autoload. The quiz and the matching game are built from an integer seed with a small
## private generator, so a seed always gives the same round.
##   const WH := preload("res://src/core/women_history.gd")
##   WH.women(), WH.find("y_lan"), WH.era_women("e2")
##   WH.make_quiz(seed, 8)   -> [{"id": answer id, "options": [4 distinct ids], "answer": index}]
##   WH.make_match(seed, 5)  -> {"women": [ids], "deeds": [ids in shuffled order]}
##   WH.badge_level(seen, total)
## Data: src/data/women_history.json (AI draft from public sources; every entry has >= 2 sources, see
## docs/research/women_history.md). Labels: true / disputed / tradition / legend.

const PATH := "res://src/data/women_history.json"
const LABELS: Array[String] = ["true", "disputed", "tradition", "legend"]
const CLUES := 3
const OPTIONS := 4
const QUIZ_LEN := 8
const MATCH_LEN := 5
const BADGE_FIRST := 5     ## profiles read for the first badge level

static var _cache: Dictionary = {}
static var _index: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
				for i in (p.get("women", []) as Array).size():
					_index[str(p["women"][i]["id"])] = i
	return _cache


static func women() -> Array:
	return data().get("women", [])


static func eras() -> Array:
	return data().get("eras", [])


static func count() -> int:
	return women().size()


static func find(id: String) -> Dictionary:
	data()
	if _index.has(id):
		return women()[int(_index[id])]
	return {}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for w in women():
		out.append(str(w["id"]))
	return out


static func era_women(era_id: String) -> Array:
	var out: Array = []
	for w in women():
		if str(w["era"]) == era_id:
			out.append(w)
	return out


static func era_of(id: String) -> String:
	return str(find(id).get("era", ""))


static func label_valid(l: String) -> bool:
	return LABELS.has(l)


## ---- seeded helpers ---------------------------------------------------------------------------

static func _next(state: int) -> int:
	return (state * 1103515245 + 12345) & 0x7fffffff


## Fisher-Yates shuffle of a copy, driven by the seed (the high bits of the LCG are used).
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


## Two entries that must never meet as answer and distractor (sisters, for instance).
static func related(a: String, b: String) -> bool:
	return str(find(a).get("pair", "")) == b or str(find(b).get("pair", "")) == a


## ---- "Ai la ai?" quiz -------------------------------------------------------------------------

## n questions about n different women. Options: the answer plus three distractors that are not related
## to it and, as far as the data allows, come from three different other eras.
static func make_quiz(seed: int, n: int = QUIZ_LEN) -> Array:
	var all := ids()
	var order := shuffled(all, seed)
	var out: Array = []
	for q in mini(n, order.size()):
		var ans: String = order[q]
		var era := era_of(ans)
		var pool: Array = []
		for id in shuffled(all, seed * 31 + q * 7 + 5):
			if id != ans and not related(id, ans):
				pool.append(id)
		var picked: Array = []
		var used_eras := {era: true}
		for id in pool:   # first pass: other eras, one per era
			if picked.size() >= OPTIONS - 1:
				break
			var e := era_of(id)
			if not used_eras.has(e):
				used_eras[e] = true
				picked.append(id)
		for id in pool:   # second pass: anyone not yet picked (only if there are too few eras)
			if picked.size() >= OPTIONS - 1:
				break
			if not picked.has(id):
				picked.append(id)
		var opts: Array = picked.duplicate()
		opts.append(ans)
		opts = shuffled(opts, seed * 17 + q * 13 + 3)
		out.append({"id": ans, "options": opts, "answer": opts.find(ans)})
	return out


## Points for a correct answer after `clues_shown` clues were revealed (1..CLUES): 3, 2, 1.
static func clue_points(clues_shown: int) -> int:
	return maxi(1, CLUES + 1 - clamp(clues_shown, 1, CLUES))


static func quiz_max(n: int) -> int:
	return n * CLUES


## ---- "Ghep cap" match: woman <-> deed ---------------------------------------------------------

## n women, from different eras when possible; `deeds` is the same ids in a different order.
static func make_match(seed: int, n: int = MATCH_LEN) -> Dictionary:
	var by_era: Dictionary = {}
	for w in shuffled(women(), seed + 11):
		var e := str(w["era"])
		if not by_era.has(e):
			by_era[e] = []
		(by_era[e] as Array).append(str(w["id"]))
	var era_order := shuffled(by_era.keys(), seed + 23)
	var chosen: Array = []
	var round_i := 0
	while chosen.size() < n and round_i < 10:
		for e in era_order:
			var lst: Array = by_era[e]
			if round_i < lst.size() and chosen.size() < n:
				chosen.append(lst[round_i])
		round_i += 1
	var deeds := shuffled(chosen, seed + 41)
	if chosen.size() >= 2 and deeds == chosen:
		deeds.append(deeds.pop_front())
	return {"women": chosen, "deeds": deeds}


static func match_ok(woman_id: String, deed_id: String) -> bool:
	return woman_id == deed_id


## ---- progress badge ---------------------------------------------------------------------------

## 0 none, 1 after BADGE_FIRST profiles, 2 after half, 3 after all.
static func badge_level(seen: int, total: int) -> int:
	if total > 0 and seen >= total:
		return 3
	if seen >= maxi(BADGE_FIRST + 1, ((total + 1) >> 1)):
		return 2
	if seen >= BADGE_FIRST:
		return 1
	return 0


## ---- data checks (used by the tests) ----------------------------------------------------------

static func problems(episode_ids: Array, people_ids: Array) -> Array:
	var e: Array = []
	var seen := {}
	var era_ids := {}
	for er in eras():
		era_ids[str(er["id"])] = true
	for w in women():
		var id := str(w.get("id", ""))
		if id == "" or seen.has(id):
			e.append("empty or duplicate id: " + id)
		seen[id] = true
		if not era_ids.has(str(w.get("era", ""))):
			e.append("%s: unknown era" % id)
		if not label_valid(str(w.get("label", ""))):
			e.append("%s: bad label" % id)
		for k in ["name", "years", "who", "why", "deed"]:
			var d: Variant = w.get(k)
			if not (d is Dictionary) or str(d.get("vi", "")).strip_edges() == "" or str(d.get("en", "")).strip_edges() == "":
				e.append("%s: %s needs vi and en" % [id, k])
		var clues: Array = w.get("clues", [])
		if clues.size() != CLUES:
			e.append("%s: needs %d clues" % [id, CLUES])
		for c in clues:
			if str(c.get("vi", "")).strip_edges() == "" or str(c.get("en", "")).strip_edges() == "":
				e.append("%s: clue needs vi and en" % id)
		var src: Array = w.get("sources", [])
		if src.size() < 2:
			e.append("%s: needs 2 sources" % id)
		var ep := str(w.get("episode", ""))
		if ep != "" and not episode_ids.has(ep):
			e.append("%s: unknown episode %s" % [id, ep])
		var pr := str(w.get("person", ""))
		if pr != "" and not people_ids.has(pr):
			e.append("%s: unknown person %s" % [id, pr])
		var pair := str(w.get("pair", ""))
		if pair != "" and find(pair).is_empty():
			e.append("%s: unknown pair %s" % [id, pair])
	return e
