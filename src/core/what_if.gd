extends RefCounted
## "Nếu như..." (What if...) counterfactual explorer core. Pure and deterministic: no nodes, no Save access.
## For each turning point the REAL event comes first (>= 2 sources), then clearly labelled conjectural
## branches with the factors that make each more or less likely, and a historian's note. Only real events
## are quizzed.
##   const WI := preload("res://src/core/what_if.gd")
##   WI.points(), WI.find("bach_dang_938"), WI.ids()
##   WI.make_question(id, seed) -> {"id", "options": [4 option keys], "answer": index}
##   WI.make_quiz(seed, n)      -> n questions about n different turning points
##   WI.option_text(key)        -> {"vi", "en"}; keys look like "<id>:real" or "<id>:wrong"
## Data: src/data/what_if.json (AI draft from public sources, see docs/research/what_if.md).

const PATH := "res://src/data/what_if.json"
const LABELS: Array[String] = ["true", "disputed", "tradition", "legend"]
const OPTIONS := 4
const QUIZ_LEN := 6
const BADGE_FIRST := 4

static var _cache: Dictionary = {}
static var _index: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
				for i in (p.get("points", []) as Array).size():
					_index[str(p["points"][i]["id"])] = i
	return _cache


static func points() -> Array:
	return data().get("points", [])


static func eras() -> Array:
	return data().get("eras", [])


static func count() -> int:
	return points().size()


static func find(id: String) -> Dictionary:
	data()
	if _index.has(id):
		return points()[int(_index[id])]
	return {}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for p in points():
		out.append(str(p["id"]))
	return out


static func era_points(era_id: String) -> Array:
	var out: Array = []
	for p in points():
		if str(p["era"]) == era_id:
			out.append(p)
	return out


static func label_valid(l: String) -> bool:
	return LABELS.has(l)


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


## ---- quiz: "What REALLY happened?" ------------------------------------------------------------

## Text of an option key ("<id>:real" is the true short summary, "<id>:wrong" an obviously false one).
static func option_text(key: String) -> Dictionary:
	var id := key.get_slice(":", 0)
	var kind := key.get_slice(":", 1)
	var p := find(id)
	if p.is_empty():
		return {}
	return p["short"] if kind == "real" else p["wrong"]


## One question about `id`: the real summary, its false twin and two real summaries of other turning
## points (from other eras when the data allows). The distractors are never shown as true for this point.
static func make_question(id: String, seed: int) -> Dictionary:
	var ans := id + ":real"
	var picked: Array = [id + ":wrong"]
	var era := str(find(id).get("era", ""))
	var others: Array = []
	for oid in shuffled(ids(), seed * 31 + 7):
		if oid != id:
			others.append(oid)
	var used_eras := {era: true}
	for oid in others:
		if picked.size() >= OPTIONS - 1:
			break
		var e := str(find(oid)["era"])
		if not used_eras.has(e):
			used_eras[e] = true
			picked.append(oid + ":real")
	for oid in others:
		if picked.size() >= OPTIONS - 1:
			break
		if not picked.has(oid + ":real"):
			picked.append(oid + ":real")
	var opts: Array = picked.duplicate()
	opts.append(ans)
	opts = shuffled(opts, seed * 17 + 3)
	return {"id": id, "options": opts, "answer": opts.find(ans)}


## n questions about n different turning points.
static func make_quiz(seed: int, n: int = QUIZ_LEN) -> Array:
	var out: Array = []
	var order := shuffled(ids(), seed)
	for q in mini(n, order.size()):
		out.append(make_question(str(order[q]), seed * 13 + q))
	return out


## ---- progress badge ---------------------------------------------------------------------------

## 0 none, 1 after BADGE_FIRST turning points opened, 2 after half, 3 after all.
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
	var era_ids := {}
	for er in eras():
		era_ids[str(er["id"])] = true
	for p in points():
		var id := str(p.get("id", ""))
		if id == "" or seen.has(id):
			e.append("empty or duplicate id: " + id)
		seen[id] = true
		if not era_ids.has(str(p.get("era", ""))):
			e.append("%s: unknown era" % id)
		if not label_valid(str(p.get("label", ""))):
			e.append("%s: bad label" % id)
		for k in ["years", "title", "real", "short", "wrong", "historian"]:
			if not _bi_ok(p.get(k)):
				e.append("%s: %s needs vi and en" % [id, k])
		var src: Array = p.get("sources", [])
		if src.size() < 2:
			e.append("%s: needs 2 sources" % id)
		var ep := str(p.get("episode", ""))
		if ep != "" and not episode_ids.has(ep):
			e.append("%s: unknown episode %s" % [id, ep])
		var pr := str(p.get("person", ""))
		if pr != "" and not people_ids.has(pr):
			e.append("%s: unknown person %s" % [id, pr])
		var br: Array = p.get("branches", [])
		if br.size() < 2 or br.size() > 3:
			e.append("%s: needs 2-3 branches" % id)
		var bids := {}
		for b in br:
			bids[str(b.get("id", ""))] = true
			for k in ["text", "more", "less"]:
				if not _bi_ok(b.get(k)):
					e.append("%s/%s: %s needs vi and en" % [id, b.get("id", "?"), k])
		if bids.size() != br.size():
			e.append("%s: branch ids must be unique" % id)
	return e
