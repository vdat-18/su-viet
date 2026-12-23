extends RefCounted
## "Ho Chi Minh trong lich su" core: a three-part biography path (cards), a "Nam nao? O dau?" quiz and a
## timeline ordering game. Pure and deterministic: no nodes, no Save access. Rounds come from an integer seed.
##   const HCM := preload("res://src/core/ho_chi_minh.gd")
##   HCM.cards(), HCM.find("saigon_1911"), HCM.part_cards(1)
##   HCM.make_quiz(seed, 8)  -> [{"id": card id, "kind": "year"|"place", "options": [4 strings], "answer": index}]
##       year options are year strings; place options are card ids (text = that card's place_short)
##   HCM.make_order(seed, 5) -> {"ids": [cards in shuffled order], "sorted": [same cards oldest first]}
##   HCM.badge_level(seen, total)
## Data: src/data/ho_chi_minh.json (AI draft from public sources; every card has >= 2 sources, see
## docs/research/ho_chi_minh.md). Labels: true / disputed.

const PATH := "res://src/data/ho_chi_minh.json"
const LABELS: Array[String] = ["true", "disputed"]
const OPTIONS := 4
const QUIZ_LEN := 8
const ORDER_LEN := 5
const BADGE_FIRST := 5

static var _cache: Dictionary = {}
static var _index: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
				for i in (p.get("cards", []) as Array).size():
					_index[str(p["cards"][i]["id"])] = i
	return _cache


static func cards() -> Array:
	return data().get("cards", [])


static func parts() -> Array:
	return data().get("parts", [])


static func count() -> int:
	return cards().size()


static func find(id: String) -> Dictionary:
	data()
	if _index.has(id):
		return cards()[int(_index[id])]
	return {}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for c in cards():
		out.append(str(c["id"]))
	return out


static func part_cards(part: int) -> Array:
	var out: Array = []
	for c in cards():
		if int(c["part"]) == part:
			out.append(c)
	return out


static func label_valid(l: String) -> bool:
	return LABELS.has(l)


## Chronological sort key (year, then month); cards are stored oldest first.
static func key_of(id: String) -> int:
	var c := find(id)
	return int(c.get("year", 0)) * 100 + int(c.get("month", 0))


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


## ---- "Nam nao? O dau?" quiz -------------------------------------------------------------------

static func place_key(id: String) -> String:
	return str(find(id).get("place_short", {}).get("vi", ""))


static func _eligible(kind: String) -> Array:
	var out: Array = []
	for c in cards():
		if kind == "year" and bool(c.get("quiz_year", false)):
			out.append(str(c["id"]))
		elif kind == "place" and bool(c.get("quiz_place", false)) and place_key(str(c["id"])) != "":
			out.append(str(c["id"]))
	return out


static func year_options(id: String, seed: int) -> Array:
	var ans := int(find(id)["year"])
	var pool: Dictionary = {}
	for c in cards():
		var y := int(c["year"])
		if y != ans and absi(y - ans) <= 15 and bool(c.get("quiz_year", false)):
			pool[y] = true
	for d in [1, 2, 3, 5, 7]:
		for y in [ans - d, ans + d]:
			if y >= 1885 and y <= 1975 and y != ans:
				pool[y] = true
	var cand: Array = shuffled(pool.keys(), seed)
	var picked: Array = []
	for y in cand:
		if picked.size() >= OPTIONS - 1:
			break
		picked.append(str(y))
	picked.append(str(ans))
	return shuffled(picked, seed + 5)


static func place_options(id: String, seed: int) -> Array:
	var ans := place_key(id)
	var seen := {ans: true}
	var picked: Array = []
	for o in shuffled(ids(), seed):
		var k := place_key(str(o))
		if k != "" and not seen.has(k):
			seen[k] = true
			picked.append(str(o))
			if picked.size() >= OPTIONS - 1:
				break
	picked.append(id)
	return shuffled(picked, seed + 9)


## n questions about n different cards, mixing year and place questions.
static func make_quiz(seed: int, n: int = QUIZ_LEN) -> Array:
	var both := {}
	for id in shuffled(ids(), seed):
		var c := find(str(id))
		if bool(c.get("quiz_year", false)) or (bool(c.get("quiz_place", false)) and place_key(str(id)) != ""):
			both[str(id)] = true
	var out: Array = []
	var q := 0
	for id in shuffled(both.keys(), seed + 3):
		if out.size() >= n:
			break
		var c := find(str(id))
		var can_y := bool(c.get("quiz_year", false))
		var can_p := bool(c.get("quiz_place", false)) and place_key(str(id)) != ""
		var kind := "year"
		if can_y and can_p:
			kind = "year" if ((seed + q) & 1) == 0 else "place"
		elif can_p:
			kind = "place"
		var opts: Array = year_options(str(id), seed * 13 + q * 7 + 1) if kind == "year" else place_options(str(id), seed * 11 + q * 5 + 2)
		var ans_val: String = str(int(c["year"])) if kind == "year" else str(id)
		out.append({"id": str(id), "kind": kind, "options": opts, "answer": opts.find(ans_val)})
		q += 1
	return out


static func quiz_correct(q: Dictionary, i: int) -> bool:
	return i == int(q.get("answer", -1))


## ---- ordering game ----------------------------------------------------------------------------

## n cards with different years (so the order is unambiguous), shown in a shuffled order.
static func make_order(seed: int, n: int = ORDER_LEN) -> Dictionary:
	var chosen: Array = []
	var years := {}
	for id in shuffled(ids(), seed):
		var c := find(str(id))
		if not bool(c.get("order", true)):
			continue
		var y := int(c["year"])
		if years.has(y):
			continue
		years[y] = true
		chosen.append(str(id))
		if chosen.size() >= n:
			break
	var sorted_ids: Array = chosen.duplicate()
	sorted_ids.sort_custom(func(a, b): return key_of(str(a)) < key_of(str(b)))
	var shown := shuffled(chosen, seed + 41)
	if shown == sorted_ids and shown.size() >= 2:
		shown.append(shown.pop_front())
	return {"ids": shown, "sorted": sorted_ids}


## True when `id` is the earliest card among those not yet placed.
static func order_ok(sorted_ids: Array, placed: int, id: String) -> bool:
	return placed < sorted_ids.size() and str(sorted_ids[placed]) == id


## ---- progress badge ---------------------------------------------------------------------------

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
	var last := -1
	for c in cards():
		var id := str(c.get("id", ""))
		if id == "" or seen.has(id):
			e.append("empty or duplicate id: " + id)
		seen[id] = true
		var k := int(c.get("year", 0)) * 100 + int(c.get("month", 0))
		if k < last:
			e.append("%s: cards must be oldest first" % id)
		last = k
		if not label_valid(str(c.get("label", ""))):
			e.append("%s: bad label" % id)
		if int(c.get("part", 0)) < 1 or int(c.get("part", 0)) > 3:
			e.append("%s: bad part" % id)
		for f in ["title", "what", "why", "year_label", "place", "name_used"]:
			var d: Variant = c.get(f)
			if not (d is Dictionary) or str(d.get("vi", "")).strip_edges() == "" or str(d.get("en", "")).strip_edges() == "":
				e.append("%s: %s needs vi and en" % [id, f])
		var ps: Variant = c.get("place_short")
		if not (ps is Dictionary) or (str(ps.get("vi", "")) == "") != (str(ps.get("en", "")) == ""):
			e.append("%s: place_short needs both languages or none" % id)
		if bool(c.get("quiz_place", false)) and place_key(id) == "":
			e.append("%s: quiz_place needs place_short" % id)
		if (c.get("sources", []) as Array).size() < 2:
			e.append("%s: needs 2 sources" % id)
		var ep := str(c.get("episode", ""))
		if ep != "" and not episode_ids.has(ep):
			e.append("%s: unknown episode %s" % [id, ep])
		var pr := str(c.get("person", ""))
		if pr != "" and not people_ids.has(pr):
			e.append("%s: unknown person %s" % [id, pr])
	return e
