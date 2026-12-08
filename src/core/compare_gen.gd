extends RefCounted
## "So sanh hai su kien" logic (static, no scene needed, testable headless):
##   const CG = preload("res://src/core/compare_gen.gd")
##   CG.episode_ids() -> episodes offered, oldest first
##   CG.rows(a, b)    -> table rows [{id, a: {vi,en}, b: {vi,en}, same: bool}]
##   CG.pair_text(a, b) -> hand-written same/diff lines and quiz items ({} when the pair has none yet)
##   CG.quiz(a, b, seed) -> up to 6 questions [{q: {vi,en}, answer: "a"|"b"|"both", kind}]
## The table is built from the episode JSON (year, codex cards), dynasties.json, people.json and places.json
## plus short hand-picked cells in src/data/compare.json. Same / different text exists ONLY for the pairs
## curated in compare.json (AI drafts, check:true, sources in docs/research/compare.md). Nothing is auto-written.

const PATH := "res://src/data/compare.json"
const PEOPLE_PATH := "res://src/data/people.json"
const PLACES_PATH := "res://src/data/places.json"
const DYN_PATH := "res://src/data/dynasties.json"
const LANGS: Array[String] = ["vi", "en"]
const ROW_IDS: Array[String] = ["period", "opponent", "leader", "place", "tactic", "result", "sources"]
const MAX_Q := 6

static var _loaded := false
static var _d: Dictionary = {}
static var _people: Dictionary = {}    # id -> entry
static var _places: Dictionary = {}    # id -> entry
static var _periods: Array = []


static func _read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_d = _read(PATH)
	for p in _read(PEOPLE_PATH).get("people", []):
		_people[str(p["id"])] = p
	for p in _read(PLACES_PATH).get("places", []):
		_places[str(p["id"])] = p
	_periods = _read(DYN_PATH).get("periods", [])


# ---------------------------------------------------------------- basic data

static func episodes() -> Dictionary:
	_load()
	return _d.get("episodes", {})


static func has_episode(id: String) -> bool:
	return episodes().has(id)


## Episode ids offered in the picker, oldest first.
static func episode_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in episodes().keys():
		ids.append(str(k))
	ids.sort_custom(func(x: String, y: String) -> bool: return int(episodes()[x]["y"]) < int(episodes()[y]["y"]))
	return ids


static func default_pair() -> Array[String]:
	_load()
	var out: Array[String] = []
	for x in _d.get("default_pair", []):
		out.append(str(x))
	if out.size() != 2 or not has_episode(out[0]) or not has_episode(out[1]):
		var ids := episode_ids()
		return [ids[0], ids[ids.size() - 1]] if ids.size() >= 2 else out
	return out


static func year_sort(id: String) -> int:
	return int(episodes().get(id, {}).get("y", 0))


# ---------------------------------------------------------------- small text helpers (every value is {vi, en})

static func _ui(key: String) -> Dictionary:
	var e: Variant = Loc._ui.get(key)
	return e if e is Dictionary else {"vi": key, "en": key}


static func _txt(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, d.get("vi", "")))
	return str(d)


static func _join(parts: Array, sep: String) -> Dictionary:
	var out := {}
	for l in LANGS:
		var s: Array[String] = []
		for p in parts:
			var t := _txt(p, l)
			if t != "":
				s.append(t)
		out[l] = sep.join(s)
	return out


## "Dong Han (thai thu To Dinh; ...)" -> "Dong Han": the name before the first bracket.
static func _short(d: Dictionary) -> Dictionary:
	var out := {}
	for l in LANGS:
		var s := _txt(d, l)
		var i := s.find(" (")
		out[l] = s.substr(0, i) if i > 0 else s
	return out


static func _same_set(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for x in a:
		if not b.has(x):
			return false
	return true


# ---------------------------------------------------------------- table cells

static func period_cell(ep: String) -> Dictionary:
	_load()
	var e: Dictionary = Data.episode(ep)
	var names: Array = []
	for p in _periods:
		if (p.get("episodes", []) as Array).has(ep):
			names.append(p["name"])
	var yr: Variant = e.get("year", {"vi": "", "en": ""})
	return _join([yr, _join(names, " / ")], "\n")


static func leader_cell(ep: String) -> Dictionary:
	_load()
	var names: Array = []
	for id in episodes().get(ep, {}).get("leaders", []):
		var p: Dictionary = _people.get(str(id), {})
		if not p.is_empty():
			names.append(p["name"])
	var cell := _join(names, ", ")
	var note: Variant = episodes().get(ep, {}).get("leader_note")
	if note is Dictionary:
		cell = _join([cell, note], "\n")
	return cell


static func place_cell(ep: String) -> Dictionary:
	_load()
	var names: Array = []
	for id in episodes().get(ep, {}).get("places", []):
		var p: Dictionary = _places.get(str(id), {})
		if not p.is_empty():
			names.append(p["name"])
	return _join(names, ", ")


## Titles of the codex cards the cells were built from, with a mark for legend / fiction cards.
static func sources_cell(ep: String) -> Dictionary:
	_load()
	var parts: Array = []
	for cid in episodes().get(ep, {}).get("cards", []):
		var c: Dictionary = Data.codex.get(str(cid), {})
		if c.is_empty():
			continue
		var kind := str(c.get("kind", "true"))
		var t: Dictionary = c["title"]
		if kind == "legend" or kind == "fiction":
			t = _join([t, _join([_ui("cmp_kind_" + kind)], "")], " - ")
		parts.append(t)
	return _join(parts, "; ")


static func cell(ep: String, row: String) -> Dictionary:
	_load()
	var e: Dictionary = episodes().get(ep, {})
	match row:
		"period": return period_cell(ep)
		"opponent": return e.get("opp", {"vi": "", "en": ""})
		"leader": return leader_cell(ep)
		"place": return place_cell(ep)
		"tactic": return e.get("tactic", {"vi": "", "en": ""})
		"result": return e.get("result", {"vi": "", "en": ""})
		"sources": return sources_cell(ep)
	return {"vi": "", "en": ""}


static func rows(a: String, b: String) -> Array:
	var out: Array = []
	for r in ROW_IDS:
		var ca := cell(a, r)
		var cb := cell(b, r)
		out.append({"id": r, "a": ca, "b": cb, "same": ca == cb})
	return out


# ---------------------------------------------------------------- curated pair text

static func _pair_index(a: String, b: String) -> int:
	_load()
	var arr: Array = _d.get("pairs", [])
	for i in arr.size():
		var p: Dictionary = arr[i]
		if (p["a"] == a and p["b"] == b) or (p["a"] == b and p["b"] == a):
			return i
	return -1


static func is_curated(a: String, b: String) -> bool:
	return a != b and _pair_index(a, b) >= 0


## The hand-written comparison for this pair (quiz answers "a"/"b" are relative to the order asked), or {}.
static func pair_text(a: String, b: String) -> Dictionary:
	var i := _pair_index(a, b)
	if a == b or i < 0:
		return {}
	var p: Dictionary = (_d["pairs"][i] as Dictionary).duplicate(true)
	if p["a"] != a:   # asked the other way round: swap the answers
		for q in p.get("quiz", []):
			if q["answer"] == "a":
				q["answer"] = "b"
			elif q["answer"] == "b":
				q["answer"] = "a"
		p["a"] = a
		p["b"] = b
	return p


# ---------------------------------------------------------------- quiz

static func _fmt(tkey: String, arg: Dictionary) -> Dictionary:
	var t := _ui(tkey)
	var out := {}
	for l in LANGS:
		out[l] = _txt(t, l) % _txt(arg, l)
	return out


## Questions that come from table rows in which the two events differ. Facts only from compare.json /
## people.json / places.json; skipped when a row would be ambiguous (equal, or a leader note is present).
static func _dim_questions(a: String, b: String, rng: RandomNumberGenerator) -> Array:
	var ea: Dictionary = episodes().get(a, {})
	var eb: Dictionary = episodes().get(b, {})
	var out: Array = []
	if ea.is_empty() or eb.is_empty():
		return out
	if int(ea["y"]) != int(eb["y"]):
		var first := "a" if int(ea["y"]) < int(eb["y"]) else "b"
		out.append({"q": _ui("cmp_qt_first"), "answer": first, "kind": "order"})
	if ea["opp_key"] != eb["opp_key"]:
		var pick_a := rng.randi() % 2 == 0
		out.append({"q": _fmt("cmp_qt_opp", _short((ea if pick_a else eb)["opp"])), "answer": "a" if pick_a else "b", "kind": "opponent"})
	if not ea.has("leader_note") and not eb.has("leader_note") and not _same_set(ea["leaders"], eb["leaders"]):
		var pa := rng.randi() % 2 == 0
		var src: Dictionary = ea if pa else eb
		var oth: Dictionary = eb if pa else ea
		var who := ""
		for id in src["leaders"]:
			if not (oth["leaders"] as Array).has(id):
				who = str(id)
				break
		if who != "" and _people.has(who):
			out.append({"q": _fmt("cmp_qt_leader", _people[who]["name"]), "answer": "a" if pa else "b", "kind": "leader"})
	var cands: Array = []   # [place id, "a"/"b"]
	for side in ["a", "b"]:
		var s: Dictionary = ea if side == "a" else eb
		var o: Dictionary = eb if side == "a" else ea
		var o_id := b if side == "a" else a
		var s_id := a if side == "a" else b
		for id in s["places"]:
			var pl: Dictionary = _places.get(str(id), {})
			if pl.is_empty() or (o["places"] as Array).has(id):
				continue
			var eps: Array = pl.get("episodes", [])
			if eps.has(s_id) and not eps.has(o_id) and not pl.get("uncertain", false):
				cands.append([str(id), side])
	if not cands.is_empty():
		var c: Array = cands[rng.randi() % cands.size()]
		out.append({"q": _fmt("cmp_qt_place", _places[c[0]]["name"]), "answer": c[1], "kind": "place"})
	if ea["tactic_key"] != eb["tactic_key"]:
		var ta := rng.randi() % 2 == 0
		out.append({"q": _fmt("cmp_qt_tactic", (ea if ta else eb)["tactic"]), "answer": "a" if ta else "b", "kind": "tactic"})
	if ea["result_key"] != eb["result_key"]:
		var ra := rng.randi() % 2 == 0
		out.append({"q": _fmt("cmp_qt_result", (ea if ra else eb)["result"]), "answer": "a" if ra else "b", "kind": "result"})
	return out


## Up to MAX_Q questions for the pair: the curated ones (if any, at most 3) first, then row questions.
static func quiz(a: String, b: String, seed_value: int = 0) -> Array:
	_load()
	if a == b or not has_episode(a) or not has_episode(b):
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cur: Array = []
	for q in pair_text(a, b).get("quiz", []):
		cur.append({"q": q["q"], "answer": q["answer"], "kind": "curated"})
	_shuffle(cur, rng)
	var dim := _dim_questions(a, b, rng)
	_shuffle(dim, rng)
	var out: Array = cur.slice(0, 3)
	for q in dim:
		if out.size() >= MAX_Q:
			break
		out.append(q)
	for q in cur.slice(3):
		if out.size() >= MAX_Q:
			break
		out.append(q)
	_shuffle(out, rng)
	return out


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t


# ---------------------------------------------------------------- data check

## Problems in compare.json (empty = fine). Used by tests/compare_check.gd.
static func validate() -> Array[String]:
	_load()
	var errs: Array[String] = []
	var eps := episodes()
	if eps.is_empty():
		errs.append("no episodes")
	for id in eps:
		var e: Dictionary = eps[id]
		if Data.episode(str(id)).is_empty():
			errs.append("unknown episode " + str(id))
		for k in ["opp", "tactic", "result"]:
			for l in LANGS:
				if _txt(e.get(k, {}), l).strip_edges() == "":
					errs.append("%s.%s.%s empty" % [id, k, l])
		for k in ["y", "opp_key", "tactic_key", "result_key"]:
			if not e.has(k):
				errs.append("%s missing %s" % [id, k])
		for p in e.get("leaders", []):
			if not _people.has(str(p)):
				errs.append("%s unknown person %s" % [id, p])
		if (e.get("leaders", []) as Array).is_empty():
			errs.append("%s has no leader" % id)
		for p in e.get("places", []):
			if not _places.has(str(p)):
				errs.append("%s unknown place %s" % [id, p])
		for c in e.get("cards", []):
			var card: Dictionary = Data.codex.get(str(c), {})
			if card.is_empty():
				errs.append("%s unknown card %s" % [id, c])
			elif str(card.get("episode", "")) != str(id):
				errs.append("%s card %s belongs to %s" % [id, c, card.get("episode", "")])
	var seen := {}
	for p in _d.get("pairs", []):
		var a := str(p.get("a", ""))
		var b := str(p.get("b", ""))
		var tag := "pair %s/%s" % [a, b]
		if not eps.has(a) or not eps.has(b) or a == b:
			errs.append(tag + ": bad episodes")
		var key := "|".join(PackedStringArray([a, b] if a < b else [b, a]))
		if seen.has(key):
			errs.append(tag + ": duplicate pair")
		seen[key] = true
		if not p.get("check", false) or str(p.get("status", "")) != "draft":
			errs.append(tag + ": must be status draft + check true")
		if (p.get("src", []) as Array).is_empty():
			errs.append(tag + ": no sources")
		for c in p.get("src", []):
			if Data.codex.get(str(c), {}).is_empty():
				errs.append("%s: unknown source card %s" % [tag, c])
		for k in ["same", "diff"]:
			if (p.get(k, []) as Array).is_empty():
				errs.append("%s: no %s lines" % [tag, k])
			for line in p.get(k, []):
				for l in LANGS:
					if _txt(line, l).strip_edges() == "":
						errs.append("%s: empty %s line (%s)" % [tag, k, l])
		if (p.get("quiz", []) as Array).size() < 2:
			errs.append(tag + ": fewer than 2 quiz items")
		for q in p.get("quiz", []):
			if not (str(q.get("answer", "")) in ["a", "b", "both"]):
				errs.append(tag + ": bad quiz answer")
			for l in LANGS:
				if _txt(q.get("q", {}), l).strip_edges() == "":
					errs.append("%s: empty quiz question (%s)" % [tag, l])
	return errs
