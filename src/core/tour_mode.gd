extends RefCounted
## "Tham quan" (guided tour) core. Pure and deterministic: no nodes, no Save access.
## For one episode it builds 4-8 stops ONLY from data that already exists (episode JSON, people.json,
## places.json); the only new text is the generic wording in src/data/ui/tour_mode.json. No new history claims.
##   const TM := preload("res://src/core/tour_mode.gd")
##   TM.tour_ids()            -> episode ids that have a tour
##   TM.skipped()             -> {episode id: reason} for episodes without a tour
##   TM.stops(ep_id)          -> [{type, ref, title, text, kind, art, extra}]   (type: open / place / person / card / why)
##   TM.make_quiz(ep_id, seed, 3) -> [{kind, stop, prompt, options: [{vi,en}], answer, explain}]
##   TM.badge_level(done, total)
## Stop order: opening, places (<= 2), people (<= 2), Su Ky cards (true and legend, never fiction), why it mattered.

const PATH := "res://src/data/tour_mode.json"
const PEOPLE := "res://src/data/people.json"
const PLACES := "res://src/data/places.json"
const MAX_STOPS := 8
const MIN_STOPS := 4
const QUIZ_LEN := 3
const OPTIONS := 4
const BADGE_FIRST := 3

static var _cfg: Dictionary = {}
static var _people: Array = []
static var _places: Array = []
static var _loaded := false
static var _stops_cache: Dictionary = {}


static func _read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else null


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var c: Variant = _read(PATH)
	_cfg = c if c is Dictionary else {}
	var p: Variant = _read(PEOPLE)
	_people = (p as Dictionary).get("people", []) if p is Dictionary else []
	var pl: Variant = _read(PLACES)
	_places = (pl as Dictionary).get("places", []) if pl is Dictionary else []


static func max_stops() -> int:
	_load()
	return clampi(int(_cfg.get("max_stops", MAX_STOPS)), MIN_STOPS, 12)


static func quiz_len() -> int:
	_load()
	return clampi(int(_cfg.get("quiz_len", QUIZ_LEN)), 1, 6)


## ---- small helpers ------------------------------------------------------------------------------

static func _dv(d: Variant) -> Dictionary:
	if d is Dictionary:
		return {"vi": str(d.get("vi", "")), "en": str(d.get("en", d.get("vi", "")))}
	return {"vi": str(d), "en": str(d)}


static func _ok(d: Dictionary) -> bool:
	return str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""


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


static func _fold(s: String) -> String:
	return Loc.fold(s).strip_edges()


## Name without a trailing "(...)" part, folded.
static func _core_name(s: String) -> String:
	var i := s.find("(")
	return _fold(s if i < 0 else s.substr(0, i))


## True when `needle` (a name or title) appears in `hay` in either language (so a question never gives itself away).
static func leaks(needle: Dictionary, hay: Dictionary) -> bool:
	for l in ["vi", "en"]:
		var n := _core_name(str(needle.get(l, "")))
		if n.length() >= 3 and _fold(str(hay.get(l, ""))).contains(n):
			return true
	return false


static func people_of(ep_id: String) -> Array:
	_load()
	return _people.filter(func(p): return str(p.get("episode", "")) == ep_id)


static func places_of(ep_id: String) -> Array:
	_load()
	return _places.filter(func(p): return (p.get("episodes", []) as Array).has(ep_id))


static func find_person(id: String) -> Dictionary:
	_load()
	for p in _people:
		if str(p.get("id", "")) == id:
			return p
	return {}


static func find_place(id: String) -> Dictionary:
	_load()
	for p in _places:
		if str(p.get("id", "")) == id:
			return p
	return {}


static func _card_of(ep: Dictionary, id: String) -> Dictionary:
	for c in ep.get("codex", []):
		if str(c.get("id", "")) == id:
			return c
	return {}


## ---- the tour ------------------------------------------------------------------------------------

## Stops of one episode (cached). Empty array when the episode has no tour (see skipped()).
static func stops(ep_id: String) -> Array:
	if _stops_cache.has(ep_id):
		return _stops_cache[ep_id]
	_load()
	var out: Array = _build(ep_id)
	if out.size() < MIN_STOPS or (_cfg.get("skip", {}) as Dictionary).has(ep_id):
		out = []
	_stops_cache[ep_id] = out
	return out


static func _build(ep_id: String) -> Array:
	var ep: Dictionary = Data.episode(ep_id)
	if ep.is_empty():
		return []
	var art := str((ep.get("art", {}) as Dictionary).get("card", ""))
	var out: Array = []
	var used_cards := {}
	out.append({"type": "open", "ref": ep_id, "title": _dv(ep.get("title")), "text": _dv(ep.get("blurb")),
		"extra": _dv(ep.get("objective")), "kind": "", "art": art})
	var room := max_stops() - 2   # opening and closing are always there
	var npl := 0
	for pl in places_of(ep_id):
		if npl >= 2 or out.size() - 1 >= room:
			break
		var key := ep_id + "|" + str(pl["id"])
		if (_cfg.get("skip_places", []) as Array).has(key):
			continue   # the generic clue is about another period and there is no better one
		var text := _dv(pl.get("clue"))
		var unsure := bool(pl.get("uncertain", false))
		var ov: Variant = (_cfg.get("place_clues", {}) as Dictionary).get(key)
		if ov is Dictionary:   # clue written for this episode's period (taken from the episode's own cards)
			text = {"vi": str((ov as Dictionary).get("vi", "")), "en": str((ov as Dictionary).get("en", ""))}
			unsure = unsure or bool((ov as Dictionary).get("uncertain", false))
		var extra := {}
		for cid in pl.get("cards", []):
			var c := _card_of(ep, str(cid))
			if not c.is_empty() and str(c.get("kind", "true")) != "fiction" and not used_cards.has(str(cid)):
				extra = _dv(c.get("body"))
				used_cards[str(cid)] = true
				break
		if not _ok(text):
			continue
		out.append({"type": "place", "ref": str(pl["id"]), "title": _dv(pl.get("name")), "text": text, "extra": extra,
			"kind": "", "art": art, "uncertain": unsure})
		npl += 1
	var npe := 0
	for pe in people_of(ep_id):
		if npe >= 2 or out.size() - 1 >= room:
			break
		var line: Variant = pe.get("line")
		var text := {}
		if line is Dictionary:
			text = {"vi": str((line as Dictionary).get("vi", "")), "en": str((line as Dictionary).get("en", ""))}
			var lc := str((line as Dictionary).get("card", ""))
			if lc != "":
				used_cards[lc] = true
		if not _ok(text):
			text = _dv(pe.get("event"))
		if not _ok(text):
			continue
		var yrs := _dv(pe.get("years")) if pe.get("years") is Dictionary else {}
		out.append({"type": "person", "ref": str(pe["id"]), "title": _dv(pe.get("name")), "text": text, "extra": yrs,
			"kind": "", "art": art, "uncertain": bool(pe.get("uncertain", false))})
		npe += 1
	for c in ep.get("codex", []):
		if out.size() - 1 >= room:
			break
		var cid := str(c.get("id", ""))
		var kind := str(c.get("kind", "true"))
		if kind == "fiction" or used_cards.has(cid) or not _ok(_dv(c.get("title"))) or not _ok(_dv(c.get("body"))):
			continue
		used_cards[cid] = true
		out.append({"type": "card", "ref": cid, "title": _dv(c.get("title")), "text": _dv(c.get("body")),
			"extra": _vocab(c), "kind": kind, "art": art})
	# why it mattered: the episode's own recap lines
	var recap: Array = ep.get("recap", [])
	var rv := {"vi": "", "en": ""}
	for r in recap:
		var d := _dv(r)
		rv["vi"] = (str(rv["vi"]) + " " + str(d["vi"])).strip_edges()
		rv["en"] = (str(rv["en"]) + " " + str(d["en"])).strip_edges()
	if not _ok(rv):
		rv = _dv(ep.get("objective"))
	out.append({"type": "why", "ref": ep_id, "title": _dv(ep.get("title")), "text": rv, "extra": {}, "kind": "", "art": art})
	return out


static func _vocab(c: Dictionary) -> Dictionary:
	var vi: Array = []
	var en: Array = []
	for v in c.get("vocab", []):
		if v is Dictionary and str(v.get("vi", "")) != "" and str(v.get("en", "")) != "":
			vi.append("%s = %s" % [v["en"], v["vi"]])
			en.append("%s = %s" % [v["en"], v["vi"]])
	return {"vi": "; ".join(PackedStringArray(vi)), "en": "; ".join(PackedStringArray(en))}


static func tour_ids() -> Array[String]:
	var out: Array[String] = []
	for e in Data.episodes:
		if not stops(str(e["id"])).is_empty():
			out.append(str(e["id"]))
	return out


static func skipped() -> Dictionary:
	var out := {}
	for e in Data.episodes:
		var id := str(e["id"])
		if stops(id).is_empty():
			out[id] = "needs at least %d stops" % MIN_STOPS if not (_cfg.get("skip", {}) as Dictionary).has(id) else str((_cfg["skip"] as Dictionary)[id])
	return out


## Episodes with a tour, grouped by era: [{era: {vi,en}, ids: [ep ids]}] in index order.
static func eras() -> Array:
	var out: Array = []
	for id in tour_ids():
		var era := _dv(Data.episode(id).get("era"))
		if out.is_empty() or str(out[out.size() - 1]["era"]["vi"]) != str(era["vi"]):
			out.append({"era": era, "ids": []})
		(out[out.size() - 1]["ids"] as Array).append(id)
	return out


## 0 none, 1 after BADGE_FIRST tours, 2 after half, 3 after all.
static func badge_level(done: int, total: int) -> int:
	if total > 0 and done >= total:
		return 3
	if done >= maxi(BADGE_FIRST + 1, (total + 1) >> 1):
		return 2
	if done >= BADGE_FIRST:
		return 1
	return 0


## ---- the retrieval quiz ----------------------------------------------------------------------------

## What one stop can be asked as: {kind, prompt, answer: {vi,en}} or {} when it would give itself away.
static func _asked(s: Dictionary) -> Dictionary:
	var t := str(s["type"])
	var title: Dictionary = s["title"]
	if t == "person":
		var p := find_person(str(s["ref"]))
		var prompt := _dv(p.get("event"))
		if _ok(prompt) and not leaks(title, prompt):
			return {"kind": "person", "prompt": prompt, "answer": title}
	elif t == "place":
		if not leaks(title, s["text"]):
			return {"kind": "place", "prompt": s["text"], "answer": title}
	elif t == "card":
		if not leaks(title, s["text"]):
			return {"kind": "card", "prompt": s["text"], "answer": title}
	return {}


## Distractor candidates for a question kind, same episode first, then every episode (distinct, not equal to the answer).
static func _pool(kind: String, ep_id: String) -> Array:
	var out: Array = []
	if kind == "person":
		for p in people_of(ep_id) + _people:
			out.append(_dv(p.get("name")))
	elif kind == "place":
		for p in places_of(ep_id) + _places:
			out.append(_dv(p.get("name")))
	else:
		for s in stops(ep_id):
			if str(s["type"]) == "card":
				out.append(s["title"])
		for e in Data.episodes:
			if str(e["id"]) != ep_id:
				for c in e.get("codex", []):
					if str(c.get("kind", "true")) != "fiction":
						out.append(_dv(c.get("title")))
	return out


static func _key(d: Dictionary) -> String:
	return _fold(str(d.get("vi", ""))) + "|" + _fold(str(d.get("en", "")))


static func _options(q: Dictionary, ep_id: String, seed: int) -> Array:
	var ans: Dictionary = q["answer"]
	var used := {_key(ans): true, _fold(str(ans["vi"])): true, _fold(str(ans["en"])): true}
	var picks: Array = []
	var pool := _pool(str(q["kind"]), ep_id)
	var near: int = mini(pool.size(), 6)   # keep a little variety but prefer the first (same episode) entries
	var head: Array = shuffled(pool.slice(0, near), seed)
	for cand in head + pool.slice(near):
		if picks.size() >= OPTIONS - 1:
			break
		var d: Dictionary = cand
		if not _ok(d) or used.has(_key(d)) or used.has(_fold(str(d["vi"]))) or used.has(_fold(str(d["en"]))):
			continue
		if leaks(d, q["prompt"]):
			continue   # a wrong option that the question text itself names would be unfair
		used[_key(d)] = true
		used[_fold(str(d["vi"]))] = true
		used[_fold(str(d["en"]))] = true
		picks.append(d)
	return picks


## `n` questions about different stops of the episode, one per kind first (person, place, card), then more cards.
## Same seed, same questions. Empty when the episode has fewer than n askable stops.
static func make_quiz(ep_id: String, seed: int, n: int = QUIZ_LEN) -> Array:
	var all := stops(ep_id)
	var by_kind := {"person": [], "place": [], "card": []}
	for i in all.size():
		var a := _asked(all[i])
		if a.is_empty():
			continue
		a["stop"] = i
		(by_kind[a["kind"]] as Array).append(a)
	var order: Array = []
	for k in ["person", "place", "card"]:
		var lst := shuffled(by_kind[k], seed + k.length() * 7)
		if not lst.is_empty():
			order.append(lst[0])
			by_kind[k] = lst.slice(1)
	# fill the rest from what is left (cards first, they are the most plentiful)
	var rest: Array = []
	for k in ["card", "place", "person"]:
		rest.append_array(by_kind[k])
	order = shuffled(order, seed + 3) + shuffled(rest, seed + 5)
	var out: Array = []
	for q in order:
		if out.size() >= n:
			break
		var wrong := _options(q, ep_id, seed * 31 + out.size() * 7 + 1)
		if wrong.size() < OPTIONS - 1:
			continue
		var opts: Array = wrong.duplicate()
		opts.append(q["answer"])
		opts = shuffled(opts, seed * 17 + out.size() * 13 + 3)
		var item := {"kind": q["kind"], "stop": q["stop"], "prompt": q["prompt"], "options": opts, "answer": 0}
		for i in opts.size():
			if _key(opts[i]) == _key(q["answer"]):
				item["answer"] = i
		item["explain"] = all[int(q["stop"])]["text"]
		out.append(item)
	return out


## Friendly summary tier for the result screen: 0 (keep exploring) .. 2 (all correct). Never a failure.
static func tier(correct: int, total: int) -> int:
	if total > 0 and correct >= total:
		return 2
	if correct * 2 >= total:
		return 1
	return 0
