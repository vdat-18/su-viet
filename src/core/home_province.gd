extends RefCounted
## "Quê em" (home province) logic. Pure static functions, headless-testable.
## Data: src/data/home_province.json (our own: the 34 provincial units in force since 1 July 2025, verified
## people / facts, and id maps that tie heritage.json sites and places.json spots to provinces). Heritage,
## people, places, old_names and episodes are read-only inputs. AI draft: check:true, see docs/research/home_province.md.
##   var d = HP.data(); HP.provinces(); HP.profile("hanoi")
##   HP.quiz("hanoi", seed)   # 5 questions, 4 distinct options each
## Save keys (UI side): hp_seen {province id: true}, hp_home (province id), hp_best {province id: 0-5}.

const PATH := "res://src/data/home_province.json"
const HERITAGE := "res://src/data/heritage.json"
const PLACES := "res://src/data/places.json"
const OLD_NAMES := "res://src/data/old_names.json"
const EPISODES_DIR := "res://src/data/episodes/"
const QUIZ_LEN := 5
const CHOICES := 4
const REGIONS: Array[String] = ["north", "northeast", "northwest", "central", "highlands", "south", "mekong"]

static var _cache: Dictionary = {}
static var _heritage: Dictionary = {}   # site id -> site
static var _places: Dictionary = {}     # place id -> place
static var _titles: Dictionary = {}     # episode id -> {vi,en}
static var _old: Array = []


static func _read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


static func data() -> Dictionary:
	if _cache.is_empty():
		var p: Variant = _read(PATH)
		if p is Dictionary:
			_cache = p
		var h: Variant = _read(HERITAGE)
		if h is Dictionary:
			for s: Dictionary in h.get("sites", []):
				_heritage[str(s["id"])] = s
		var pl: Variant = _read(PLACES)
		if pl is Dictionary:
			for s: Dictionary in pl.get("places", []):
				_places[str(s["id"])] = s
		var on: Variant = _read(OLD_NAMES)
		if on is Dictionary:
			_old = on.get("items", [])
		var idx: Variant = _read(EPISODES_DIR + "index.json")
		if idx is Array:
			for eid in idx:
				var ep: Variant = _read(EPISODES_DIR + str(eid) + ".json")
				if ep is Dictionary and ep.has("title"):
					_titles[str(eid)] = ep["title"]
	return _cache


static func provinces() -> Array:
	return data().get("provinces", [])


static func province(id: String) -> Dictionary:
	for p: Dictionary in provinces():
		if str(p["id"]) == id:
			return p
	return {}


static func name_of(p: Dictionary, lang: String) -> String:
	return str(p.get("vi" if lang == "vi" else "en", p.get("vi", "")))


static func merged_names(p: Dictionary, lang: String) -> Array:
	return p.get("merged" if lang == "vi" else "merged_en", [])


static func heritage_site(id: String) -> Dictionary:
	data()
	return _heritage.get(id, {})


static func place(id: String) -> Dictionary:
	data()
	return _places.get(id, {})


static func episode_title(id: String) -> Dictionary:
	data()
	return _titles.get(id, {})


static func heritage_of(pid: String) -> Array:
	var out: Array = []
	var m: Dictionary = data().get("heritage", {})
	for sid: String in m:
		if (m[sid] as Array).has(pid) and heritage_site(sid).size() > 0:
			out.append(heritage_site(sid))
	return out


## Places of the game's episodes that lie in this province: [{place, episodes:[{id,title}]}].
static func events_of(pid: String) -> Array:
	var out: Array = []
	var m: Dictionary = data().get("events", {})
	for plid: String in m:
		if (m[plid] as Array).has(pid) and place(plid).size() > 0:
			var pl := place(plid)
			var eps: Array = []
			for e in pl.get("episodes", []):
				eps.append({"id": str(e), "title": episode_title(str(e))})
			out.append({"place": pl, "episodes": eps})
	return out


static func people_of(pid: String) -> Array:
	return data().get("people", []).filter(func(x: Dictionary): return str(x["prov"]) == pid)


static func facts_of(pid: String) -> Array:
	return data().get("facts", []).filter(func(x: Dictionary): return str(x["prov"]) == pid)


## Old names (old_names.json items) located in this province.
static func old_names_of(pid: String) -> Array:
	data()
	return _old.filter(func(x: Dictionary): return str(x.get("prov", "")) == pid)


## Number of content items in a profile (heritage + people + events + facts + old names).
static func count_of(pid: String) -> int:
	return heritage_of(pid).size() + people_of(pid).size() + events_of(pid).size() + facts_of(pid).size() + old_names_of(pid).size()


## True when heritage, people or events exist (the three the brief names); otherwise the UI shows the empty state.
static func has_core(pid: String) -> bool:
	return heritage_of(pid).size() + people_of(pid).size() + events_of(pid).size() > 0


static func coverage(min_items: int = 3) -> Dictionary:
	var n3 := 0
	var core := 0
	for p: Dictionary in provinces():
		var pid := str(p["id"])
		if count_of(pid) >= min_items:
			n3 += 1
		if has_core(pid):
			core += 1
	return {"total": provinces().size(), "with_min": n3, "with_core": core}


## Province ids in data order.
static func ids() -> Array:
	return provinces().map(func(p: Dictionary): return str(p["id"]))


static func by_region(region: String) -> Array:
	return provinces().filter(func(p: Dictionary): return str(p["region"]) == region)


static func seen_count(seen: Variant) -> int:
	var n := 0
	if seen is Dictionary:
		for id: String in ids():
			if seen.get(id, false):
				n += 1
	return n


# ---- quiz ------------------------------------------------------------------------------------------

## Flat list of quizzable things: {key, text:{vi,en}, prov:[ids]}.
static func entries() -> Array:
	var out: Array = []
	var her: Dictionary = data().get("heritage", {})
	for sid: String in her:
		var s := heritage_site(sid)
		if s.size() > 0:
			out.append({"key": "h_" + sid, "text": s["name"], "prov": her[sid]})
	for x: Dictionary in data().get("people", []):
		out.append({"key": "p_" + str(x["id"]), "text": {"vi": x["vi"], "en": x["en"]}, "prov": [x["prov"]]})
	var ev: Dictionary = data().get("events", {})
	for plid: String in ev:
		var pl := place(plid)
		if pl.size() > 0 and not her.has(plid):
			out.append({"key": "e_" + plid, "text": pl["name"], "prov": ev[plid]})
	return out


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> Array:
	var b := a.duplicate()
	for i in range(b.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = b[i]
		b[i] = b[j]
		b[j] = t
	return b


static func _opt_text(p: Dictionary) -> Dictionary:
	return {"vi": p["vi"], "en": p["en"]}


## Question: {kind:"where"|"which", key, stem:{vi,en}|null, options:[{text:{vi,en}, ok:bool}] x4, answer:int}
## "where": item -> which province (4 distinct provinces, the right one among them).
## "which": which of 4 distinct items belongs to the province (3 distractors from other provinces).
static func quiz(pid: String, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var all := entries()
	var own: Array = all.filter(func(e: Dictionary): return (e["prov"] as Array).has(pid))
	var other: Array = all.filter(func(e: Dictionary): return not (e["prov"] as Array).has(pid))
	var pool: Array = _shuffle(own, rng)
	var qs: Array = []
	var used := {}
	var turn := 0
	while qs.size() < QUIZ_LEN:
		var it: Dictionary
		var from_other := false
		if turn < pool.size():
			it = pool[turn]
		elif other.size() > 0:
			it = other[rng.randi_range(0, other.size() - 1)]
			from_other = true
			if used.has(it["key"]):
				turn += 1
				if turn > 400:
					break
				continue
		else:
			break
		used[it["key"]] = true
		var q: Dictionary = {}
		# alternate kinds; items from other provinces can only ask "where"
		if not from_other and turn % 2 == 1 and other.size() >= CHOICES - 1:
			q = _which(it, pid, other, rng)
		if q.is_empty():
			var home: String = pid if not from_other else str(it["prov"][0])
			q = _where(it, home, rng)
		if not q.is_empty():
			qs.append(q)
		turn += 1
		if turn > 400:
			break
	return qs


static func _where(it: Dictionary, home: String, rng: RandomNumberGenerator) -> Dictionary:
	var pr := province(home)
	if pr.is_empty():
		return {}
	var others: Array = provinces().filter(func(p: Dictionary): return str(p["id"]) != home and not (it["prov"] as Array).has(str(p["id"])))
	others = _shuffle(others, rng).slice(0, CHOICES - 1)
	var opts: Array = [{"text": _opt_text(pr), "ok": true}]
	for p: Dictionary in others:
		opts.append({"text": _opt_text(p), "ok": false})
	opts = _shuffle(opts, rng)
	return {"kind": "where", "key": it["key"], "stem": it["text"], "options": opts, "answer": _ok_index(opts)}


static func _which(it: Dictionary, pid: String, other: Array, rng: RandomNumberGenerator) -> Dictionary:
	var opts: Array = [{"text": it["text"], "ok": true}]
	var seen := {str(it["text"]["vi"]): true}
	for o: Dictionary in _shuffle(other, rng):
		var k := str(o["text"]["vi"])
		if seen.has(k):
			continue
		seen[k] = true
		opts.append({"text": o["text"], "ok": false})
		if opts.size() == CHOICES:
			break
	if opts.size() < CHOICES:
		return {}
	opts = _shuffle(opts, rng)
	return {"kind": "which", "key": it["key"], "stem": null, "options": opts, "answer": _ok_index(opts), "prov": pid}


static func _ok_index(opts: Array) -> int:
	for i in opts.size():
		if opts[i]["ok"]:
			return i
	return -1


# ---- data checks -----------------------------------------------------------------------------------

## Problems in the data file: dangling references, duplicates, bad provinces, missing text.
static func problems() -> Array:
	var e: Array = []
	var d := data()
	if d.is_empty():
		return ["no data"]
	var pids := {}
	for p: Dictionary in provinces():
		var id := str(p["id"])
		if pids.has(id):
			e.append("duplicate province " + id)
		pids[id] = true
		for f in ["vi", "en", "kind", "region"]:
			if str(p.get(f, "")) == "":
				e.append("%s: empty %s" % [id, f])
		if not REGIONS.has(str(p.get("region", ""))):
			e.append("%s: bad region" % id)
		if not (p.get("lat") is float or p.get("lat") is int) or not (p.get("lon") is float or p.get("lon") is int):
			e.append("%s: no coordinates" % id)
		if p.has("merged") and (p["merged"] as Array).size() != (p.get("merged_en", []) as Array).size():
			e.append("%s: merged / merged_en differ" % id)
	for sid: String in d.get("heritage", {}):
		if heritage_site(sid).is_empty():
			e.append("heritage %s not in heritage.json" % sid)
		for pid in d["heritage"][sid]:
			if not pids.has(str(pid)):
				e.append("heritage %s -> unknown province %s" % [sid, pid])
	for plid: String in d.get("events", {}):
		if place(plid).is_empty():
			e.append("event place %s not in places.json" % plid)
		for pid in d["events"][plid]:
			if not pids.has(str(pid)):
				e.append("event %s -> unknown province %s" % [plid, pid])
	var ids := {}
	var people_ids := {}
	var ppl: Variant = _read("res://src/data/people.json")
	if ppl is Dictionary:
		for x: Dictionary in ppl.get("people", []):
			people_ids[str(x["id"])] = true
	for x: Dictionary in d.get("people", []):
		var id := "p_" + str(x["id"])
		if ids.has(id):
			e.append("duplicate " + id)
		ids[id] = true
		if not pids.has(str(x["prov"])):
			e.append("%s: unknown province" % id)
		if x.get("people_id") != null and not people_ids.has(str(x["people_id"])):
			e.append("%s: people_id %s not in people.json" % [id, x["people_id"]])
		if not ["born", "home"].has(str(x.get("rel", ""))):
			e.append("%s: bad rel" % id)
		if (x.get("sources", []) as Array).size() < 2:
			e.append("%s: needs 2 sources" % id)
		for f in ["vi", "en"]:
			if str(x.get(f, "")) == "" or str(x.get("born", {}).get(f, "")) == "":
				e.append("%s: empty %s" % [id, f])
	for x: Dictionary in d.get("facts", []):
		var id := "f_" + str(x["id"])
		if ids.has(id):
			e.append("duplicate " + id)
		ids[id] = true
		if not pids.has(str(x["prov"])):
			e.append("%s: unknown province" % id)
		if (x.get("sources", []) as Array).size() < 2:
			e.append("%s: needs 2 sources" % id)
		if str(x.get("vi", "")) == "" or str(x.get("en", "")) == "":
			e.append("%s: empty text" % id)
	for it: Dictionary in _old:
		var pr := str(it.get("prov", ""))
		if not pr.begins_with("_") and not pids.has(pr):
			e.append("old_names %s -> unknown province %s" % [it["id"], pr])
	return e
