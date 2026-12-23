extends RefCounted
## "So sanh ba cuoc cai cach" (Ho Quy Ly, Le Thanh Tong, Minh Mang) core. Pure and deterministic: no nodes, no
## Save access, no autoload. Quiz and timeline rounds are built from an integer seed with a small private generator.
##   const RC := preload("res://src/core/reforms_compare.gd")
##   RC.reformers(), RC.axes(), RC.cell("hq", "eco"), RC.views("lt"), RC.events()
##   RC.make_quiz(seed, 8)   -> [{"id": cell id, "options": [3 distinct reformer ids], "answer": index}]
##   RC.make_order(seed, 5)  -> {"ids": [event ids in shuffled order], "solution": [event ids, earliest first]}
## Data: src/data/reforms_compare.json (AI draft from public sources; every cell and event has >= 2 sources, see
## docs/research/reforms_compare.md). Labels: true / disputed.
## The quiz has 3 options (the three reformers): there is no fourth reformer in the data to use as a distractor.

const PATH := "res://src/data/reforms_compare.json"
const LABELS: Array[String] = ["true", "disputed"]
const QUIZ_LEN := 8
const ORDER_LEN := 5
const NAMES_FORBIDDEN: Array[String] = [
	"Hồ Quý Ly", "nhà Hồ", "Đại Ngu", "Hồng Đức", "Lê Thánh Tông", "Minh Mạng",
	"Ho Quy Ly", "Dai Ngu", "Hong Duc", "Le Thanh Tong", "Minh Mang"]

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func reformers() -> Array:
	return data().get("reformers", [])


static func axes() -> Array:
	return data().get("axes", [])


static func cells() -> Array:
	return data().get("cells", [])


static func events() -> Array:
	return data().get("events", [])


static func all_views() -> Array:
	return data().get("views", [])


static func reformer(id: String) -> Dictionary:
	for r in reformers():
		if str(r["id"]) == id:
			return r
	return {}


static func reformer_ids() -> Array[String]:
	var out: Array[String] = []
	for r in reformers():
		out.append(str(r["id"]))
	return out


static func axis_ids() -> Array[String]:
	var out: Array[String] = []
	for a in axes():
		out.append(str(a["id"]))
	return out


static func axis(i: int) -> Dictionary:
	var a := axes()
	return a[clampi(i, 0, a.size() - 1)] if not a.is_empty() else {}


static func axis_count() -> int:
	return axes().size()


static func cell(who: String, axis_id: String) -> Dictionary:
	for c in cells():
		if str(c["who"]) == who and str(c["axis"]) == axis_id:
			return c
	return {}


static func cell_by_id(id: String) -> Dictionary:
	for c in cells():
		if str(c["id"]) == id:
			return c
	return {}


static func views(who: String) -> Array:
	var out: Array = []
	for v in all_views():
		if str(v["who"]) == who:
			out.append(v)
	return out


static func event(id: String) -> Dictionary:
	for e in events():
		if str(e["id"]) == id:
			return e
	return {}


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


## ---- "Cai cach nao?" quiz ---------------------------------------------------------------------

## n questions about n different cells, the answers spread over the three reformers. Options are the three
## reformers in a seeded order.
static func make_quiz(seed: int, n: int = QUIZ_LEN) -> Array:
	var rids := shuffled(reformer_ids(), seed + 3)
	var pools: Dictionary = {}
	for r in rids:
		var ids: Array = []
		for c in cells():
			if str(c["who"]) == str(r):
				ids.append(str(c["id"]))
		pools[r] = shuffled(ids, seed * 7 + 11)
	var used := {}
	var out: Array = []
	var q := 0
	var guard := 0
	while out.size() < n and guard < 200:
		var who: String = str(rids[q % rids.size()])
		q += 1
		guard += 1
		var pool: Array = pools[who]
		var pick := ""
		for id in pool:
			if not used.has(id):
				pick = str(id)
				break
		if pick == "":
			continue
		used[pick] = true
		var opts := shuffled(reformer_ids(), seed * 17 + out.size() * 13 + 5)
		out.append({"id": pick, "options": opts, "answer": opts.find(who)})
	return out


## ---- timeline mini-game -----------------------------------------------------------------------

## n events with distinct years, taken round-robin from the three reformers; shown in a shuffled order that is
## never the correct one. `solution` is earliest first.
static func make_order(seed: int, n: int = ORDER_LEN) -> Dictionary:
	var rids := shuffled(reformer_ids(), seed + 19)
	var pools: Dictionary = {}
	for r in rids:
		var ids: Array = []
		for e in events():
			if str(e["who"]) == str(r):
				ids.append(str(e["id"]))
		pools[r] = shuffled(ids, seed * 5 + 29)
	var chosen: Array = []
	var years := {}
	var k := 0
	var guard := 0
	while chosen.size() < n and guard < 200:
		var who: String = str(rids[k % rids.size()])
		k += 1
		guard += 1
		for id in pools[who]:
			var y := int(event(str(id))["y"])
			if not chosen.has(id) and not years.has(y):
				chosen.append(id)
				years[y] = true
				break
	var sol := chosen.duplicate()
	sol.sort_custom(func(a, b): return int(event(str(a))["y"]) < int(event(str(b))["y"]))
	var shown := shuffled(chosen, seed + 41)
	if shown == sol and shown.size() >= 2:
		shown.append(shown.pop_front())
	return {"ids": shown, "solution": sol}


## The id that must be picked next: the earliest year among those still not placed.
static func order_expected(remaining: Array) -> String:
	var best := ""
	var by := 1 << 30
	for id in remaining:
		var y := int(event(str(id)).get("y", by))
		if y < by:
			by = y
			best = str(id)
	return best


static func order_ok(id: String, remaining: Array) -> bool:
	return remaining.has(id) and id == order_expected(remaining)


## ---- progress ---------------------------------------------------------------------------------

## 0 none, 1 any axis seen, 2 all axes seen, 3 all axes and all viewpoints seen.
static func badge_level(axes_seen: int, axes_total: int, views_seen: int, views_total: int) -> int:
	if axes_total > 0 and axes_seen >= axes_total:
		return 3 if views_total > 0 and views_seen >= views_total else 2
	return 1 if axes_seen > 0 else 0


## ---- data checks (used by the tests) ----------------------------------------------------------

static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""


static func problems(episode_ids: Array, people_ids: Array) -> Array:
	var e: Array = []
	var rids := reformer_ids()
	for r in reformers():
		var id := str(r["id"])
		for k in ["name", "years", "who"]:
			if not _bi_ok(r.get(k)):
				e.append("%s: %s needs vi and en" % [id, k])
		var ep := str(r.get("episode", ""))
		if ep != "" and not episode_ids.has(ep):
			e.append("%s: unknown episode %s" % [id, ep])
		var pr := str(r.get("person", ""))
		if pr != "" and not people_ids.has(pr):
			e.append("%s: unknown person %s" % [id, pr])
	var aids := axis_ids()
	var seen := {}
	for c in cells():
		var id := str(c.get("id", ""))
		if id == "" or seen.has(id):
			e.append("empty or duplicate cell id: " + id)
		seen[id] = true
		if not rids.has(str(c.get("who", ""))):
			e.append("%s: unknown reformer" % id)
		if not aids.has(str(c.get("axis", ""))):
			e.append("%s: unknown axis" % id)
		if not label_valid(str(c.get("label", ""))):
			e.append("%s: bad label" % id)
		for k in ["year", "text"]:
			if not _bi_ok(c.get(k)):
				e.append("%s: %s needs vi and en" % [id, k])
		if c.has("note") and not _bi_ok(c["note"]):
			e.append("%s: note needs vi and en" % id)
		if str(c.get("label", "")) != "true" and not c.has("note"):
			e.append("%s: a non-verified label needs a note" % id)
		var src: Array = c.get("sources", [])
		if src.size() < 2:
			e.append("%s: needs 2 sources" % id)
	for r in rids:
		for a in aids:
			if cell(str(r), str(a)).is_empty():
				e.append("missing cell %s/%s" % [r, a])
	seen = {}
	var years := {}
	for ev in events():
		var id := str(ev.get("id", ""))
		if id == "" or seen.has(id):
			e.append("empty or duplicate event id: " + id)
		seen[id] = true
		if not rids.has(str(ev.get("who", ""))):
			e.append("%s: unknown reformer" % id)
		if not _bi_ok({"vi": ev.get("vi", ""), "en": ev.get("en", "")}) or not _bi_ok(ev.get("year")):
			e.append("%s: needs vi and en text and year" % id)
		var y := int(ev.get("y", 0))
		if y < 1300 or y > 1900 or years.has(y):
			e.append("%s: year missing or duplicated (%d)" % [id, y])
		years[y] = true
		if (ev.get("sources", []) as Array).size() < 2:
			e.append("%s: needs 2 sources" % id)
	seen = {}
	for v in all_views():
		var id := str(v.get("id", ""))
		if id == "" or seen.has(id):
			e.append("empty or duplicate view id: " + id)
		seen[id] = true
		if not rids.has(str(v.get("who", ""))):
			e.append("%s: unknown reformer" % id)
		if not _bi_ok({"vi": v.get("vi", ""), "en": v.get("en", "")}):
			e.append("%s: needs vi and en" % id)
		var vs := {}
		for x in (v.get("src", []) as Array):
			vs[str(x)] = true
		if str(v.get("by", "")).strip_edges() == "" or vs.size() < 2:
			e.append("%s: a view needs an author and two different sources" % id)
	return e
