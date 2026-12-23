extends RefCounted
## "Viet Nam va the gioi" (Vietnam and the world, 1945-2025) core. Pure and deterministic: no nodes, no Save
## access, no autoload. Quizzes are built from an integer seed with a small private generator.
##   const VW := preload("res://src/core/vn_world.gd")
##   VW.events(), VW.find("un_1977"), VW.period_events("p4"), VW.orgs(), VW.terms()
##   VW.make_order_quiz(seed, 8)  -> [{"id": earliest id, "options": [4 ids, distinct years], "answer": index}]
##   VW.make_org_quiz(seed, 8)    -> [{"id": org id, "options": [4 distinct org ids], "answer": index}]
##   VW.card_order(seed)          -> term ids in shuffled order
## Data: src/data/vn_world.json (AI draft from public sources; every entry has >= 2 sources, see
## docs/research/vn_world.md). Labels: true (verified) / note (verified, with a date or reading caveat).

const PATH := "res://src/data/vn_world.json"
const LABELS: Array[String] = ["true", "note"]
const OPTIONS := 4
const QUIZ_LEN := 8
const BADGE_FIRST := 6     ## events read for the first badge level

static var _cache: Dictionary = {}
static var _events: Array = []
static var _index: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
				_events = (p.get("events", []) as Array).duplicate()
				_events.sort_custom(func(a, b): return int(a["sort"]) < int(b["sort"]))
				for i in _events.size():
					_index[str(_events[i]["id"])] = i
	return _cache


static func events() -> Array:
	data()
	return _events


static func periods() -> Array:
	return data().get("periods", [])


static func orgs() -> Array:
	return data().get("orgs", [])


static func terms() -> Array:
	return data().get("terms", [])


static func count() -> int:
	return events().size()


static func find(id: String) -> Dictionary:
	data()
	if _index.has(id):
		return _events[int(_index[id])]
	return {}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for e in events():
		out.append(str(e["id"]))
	return out


static func period_events(pid: String) -> Array:
	var out: Array = []
	for e in events():
		if str(e["period"]) == pid:
			out.append(e)
	return out


static func period_of(id: String) -> String:
	return str(find(id).get("period", ""))


static func find_org(id: String) -> Dictionary:
	for o in orgs():
		if str(o["id"]) == id:
			return o
	return {}


static func find_term(id: String) -> Dictionary:
	for t in terms():
		if str(t["id"]) == id:
			return t
	return {}


static func term_ids() -> Array[String]:
	var out: Array[String] = []
	for t in terms():
		out.append(str(t["id"]))
	return out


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


## ---- "Su kien nao truoc?" quiz -----------------------------------------------------------------

## n questions. Each: four events with four DIFFERENT years; the answer is the earliest of them.
## An answer is never reused inside one round.
static func make_order_quiz(seed: int, n: int = QUIZ_LEN) -> Array:
	var out: Array = []
	var order := shuffled(ids(), seed)
	for q in order.size():
		if out.size() >= n:
			break
		var ans: Dictionary = find(str(order[q]))
		var year := int(ans["year"])
		var picked: Array = []
		var used_years := {year: true}
		for id in shuffled(ids(), seed * 31 + q * 7 + 5):
			var e := find(str(id))
			var y := int(e["year"])
			if y > year and not used_years.has(y):
				used_years[y] = true
				picked.append(str(id))
				if picked.size() >= OPTIONS - 1:
					break
		if picked.size() < OPTIONS - 1:
			continue   # too late in the timeline to be the earliest of four
		var opts: Array = picked.duplicate()
		opts.append(str(ans["id"]))
		opts = shuffled(opts, seed * 17 + q * 13 + 3)
		out.append({"id": str(ans["id"]), "options": opts, "answer": opts.find(str(ans["id"]))})
	return out


## The four options in time order (for the explanation after an answer).
static func in_time_order(opts: Array) -> Array:
	var a: Array = opts.duplicate()
	a.sort_custom(func(x, y): return int(find(str(x))["sort"]) < int(find(str(y))["sort"]))
	return a


## ---- "To chuc nao?" quiz -----------------------------------------------------------------------

## n questions about n different organisations or agreements, four distinct options each.
static func make_org_quiz(seed: int, n: int = QUIZ_LEN) -> Array:
	var all: Array = []
	for o in orgs():
		all.append(str(o["id"]))
	var order := shuffled(all, seed)
	var out: Array = []
	for q in mini(n, order.size()):
		var ans: String = order[q]
		var pool: Array = []
		for id in shuffled(all, seed * 31 + q * 7 + 5):
			if id != ans:
				pool.append(id)
		var opts: Array = pool.slice(0, OPTIONS - 1)
		opts.append(ans)
		opts = shuffled(opts, seed * 17 + q * 13 + 3)
		out.append({"id": ans, "options": opts, "answer": opts.find(ans)})
	return out


## ---- flashcards --------------------------------------------------------------------------------

static func card_order(seed: int) -> Array:
	return shuffled(term_ids(), seed)


## ---- progress badge ---------------------------------------------------------------------------

## 0 none, 1 after BADGE_FIRST events, 2 after half, 3 after all.
static func badge_level(seen: int, total: int) -> int:
	if total > 0 and seen >= total:
		return 3
	if seen >= maxi(BADGE_FIRST + 1, ((total + 1) >> 1)):
		return 2
	if seen >= BADGE_FIRST:
		return 1
	return 0


## ---- data checks (used by the tests) ----------------------------------------------------------

static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""


static func problems(episode_ids: Array, people_ids: Array) -> Array:
	var e: Array = []
	var seen := {}
	var period_ids := {}
	for p in periods():
		period_ids[str(p["id"])] = true
		if not _bi_ok(p.get("name")) or not _bi_ok(p.get("span")):
			e.append("period %s needs vi and en" % p.get("id", "?"))
	var org_ids := {}
	for o in orgs():
		var oid := str(o.get("id", ""))
		if oid == "" or org_ids.has(oid):
			e.append("empty or duplicate org id: " + oid)
		org_ids[oid] = true
		for k in ["name", "clue"]:
			if not _bi_ok(o.get(k)):
				e.append("org %s: %s needs vi and en" % [oid, k])
		if (o.get("sources", []) as Array).size() < 2:
			e.append("org %s: needs 2 sources" % oid)
	for ev in events():
		var id := str(ev.get("id", ""))
		if id == "" or seen.has(id):
			e.append("empty or duplicate id: " + id)
		seen[id] = true
		if not period_ids.has(str(ev.get("period", ""))):
			e.append("%s: unknown period" % id)
		if not label_valid(str(ev.get("label", ""))):
			e.append("%s: bad label" % id)
		for k in ["title", "date", "what", "why"]:
			if not _bi_ok(ev.get(k)):
				e.append("%s: %s needs vi and en" % [id, k])
		if str(ev["label"]) == "note" and not _bi_ok(ev.get("note")):
			e.append("%s: a noted entry needs a note in vi and en" % id)
		var y := int(ev.get("year", 0))
		if y < 1945 or y > 2025 or int(ev.get("sort", 0)) / 10000 != y:
			e.append("%s: year and sort key disagree or are out of range" % id)
		if (ev.get("sources", []) as Array).size() < 2:
			e.append("%s: needs 2 sources" % id)
		var ep := str(ev.get("episode", ""))
		if ep != "" and not episode_ids.has(ep):
			e.append("%s: unknown episode %s" % [id, ep])
		var pr := str(ev.get("person", ""))
		if pr != "" and not people_ids.has(pr):
			e.append("%s: unknown person %s" % [id, pr])
		var og := str(ev.get("org", ""))
		if og != "" and not org_ids.has(og):
			e.append("%s: unknown org %s" % [id, og])
	var tseen := {}
	for t in terms():
		var tid := str(t.get("id", ""))
		if tid == "" or tseen.has(tid):
			e.append("empty or duplicate term id: " + tid)
		tseen[tid] = true
		for k in ["term", "def"]:
			if not _bi_ok(t.get(k)):
				e.append("term %s: %s needs vi and en" % [tid, k])
		if (t.get("sources", []) as Array).size() < 2:
			e.append("term %s: needs 2 sources" % tid)
	return e
