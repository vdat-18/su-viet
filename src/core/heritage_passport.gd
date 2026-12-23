extends RefCounted
## "Ho chieu di san" (heritage passport) core. Pure and deterministic: no nodes, no Save access.
## For real family visits to the 40 sites of src/data/heritage.json (read-only, already fact-checked).
##   const HP := preload("res://src/core/heritage_passport.gd")
##   HP.ids(), HP.site(id) (the heritage.json entry), HP.extra(id) (questions, know, provinces, sources)
##   HP.provinces_used(), HP.sites_in("hai_phong")   ("" = every site)
##   HP.stamp_count(visited_map), HP.badge_level(n, total), HP.clean_note(text)
## Data: src/data/heritage_passport.json (AI draft from public sources, >= 2 sources per site, see
## docs/research/heritage_passport.md). Province ids follow the 34-province structure of 1 July 2025.
## Save keys (prefix hp_, written by the screen): hp_visited {id: true}, hp_notes {id: text <= NOTE_MAX}.
## Nothing here uses location, camera or network.

const PATH := "res://src/data/heritage_passport.json"
const HERITAGE_PATH := "res://src/data/heritage.json"
const QUESTIONS_PER_SITE := 2
const NOTE_MAX := 160
const BADGE_FIRST := 5

static var _cache: Dictionary = {}
static var _heri: Dictionary = {}
static var _idx: Dictionary = {}      # site id -> index in the passport file
static var _hidx: Dictionary = {}     # site id -> index in heritage.json


static func data() -> Dictionary:
	if _cache.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if p is Dictionary:
			_cache = p
			var arr: Array = p.get("sites", [])
			for i in arr.size():
				_idx[str((arr[i] as Dictionary).get("id", ""))] = i
	return _cache


static func heritage() -> Dictionary:
	if _heri.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(HERITAGE_PATH))
		if p is Dictionary:
			_heri = p
			var arr: Array = p.get("sites", [])
			for i in arr.size():
				_hidx[str((arr[i] as Dictionary).get("id", ""))] = i
	return _heri


static func extras() -> Array:
	return data().get("sites", [])


static func count() -> int:
	return extras().size()


## The heritage.json entry (name, where, era_text, what, lat, lon, eps ...).
static func site(id: String) -> Dictionary:
	heritage()
	if _hidx.has(id):
		return (_heri["sites"] as Array)[int(_hidx[id])]
	return {}


## The passport extras for a site (provinces, questions, know, sources).
static func extra(id: String) -> Dictionary:
	data()
	if _idx.has(id):
		return extras()[int(_idx[id])]
	return {}


static func has_site(id: String) -> bool:
	data()
	return _idx.has(id)


static func ids() -> Array[String]:
	var out: Array[String] = []
	for s in extras():
		out.append(str((s as Dictionary)["id"]))
	return out


static func provinces() -> Array:
	return data().get("provinces", [])


static func province(id: String) -> Dictionary:
	for p in provinces():
		if str(p["id"]) == id:
			return p
	return {}


## Provinces that have at least one site, in file order.
static func provinces_used() -> Array[String]:
	var used := {}
	for s in extras():
		for p in s.get("provinces", []):
			used[str(p)] = true
	var out: Array[String] = []
	for p in provinces():
		if used.has(str(p["id"])):
			out.append(str(p["id"]))
	return out


## Site ids in the heritage.json order; prov "" = all, otherwise the sites that touch that province.
static func sites_in(prov: String) -> Array[String]:
	var out: Array[String] = []
	var order: Array[String] = []
	for s in heritage().get("sites", []):
		order.append(str(s["id"]))
	for id in order:
		if not has_site(id):
			continue
		if prov == "" or (extra(id).get("provinces", []) as Array).has(prov):
			out.append(id)
	return out


## Next province in the cycle "" (all) -> p1 -> p2 ... -> "" ; `step` is +1 or -1.
static func cycle_province(current: String, step: int = 1) -> String:
	var list: Array[String] = [""]
	list.append_array(provinces_used())
	var i := list.find(current)
	if i < 0:
		i = 0
	return list[(i + step + list.size()) % list.size()]


## Visited ids that exist in the passport (a damaged save or unknown ids never count).
static func stamp_count(visited: Variant) -> int:
	if not (visited is Dictionary):
		return 0
	var n := 0
	for id in ids():
		if (visited as Dictionary).get(id, false) == true:
			n += 1
	return n


static func stamp_count_in(visited: Variant, prov: String) -> int:
	if not (visited is Dictionary):
		return 0
	var n := 0
	for id in sites_in(prov):
		if (visited as Dictionary).get(id, false) == true:
			n += 1
	return n


## 0 none, 1 after BADGE_FIRST stamps, 2 after half, 3 when the passport is full.
static func badge_level(stamps: int, total: int) -> int:
	if total > 0 and stamps >= total:
		return 3
	if stamps >= maxi(BADGE_FIRST + 1, (total + 1) >> 1):
		return 2
	if stamps >= BADGE_FIRST:
		return 1
	return 0


## A note is plain text of at most NOTE_MAX characters: control characters and line breaks become spaces.
static func clean_note(t: Variant) -> String:
	var s := str(t) if (t is String) else ""
	var out := ""
	for i in s.length():
		var c := s.unicode_at(i)
		out += " " if c < 32 or c == 127 else s[i]
	out = out.strip_edges()
	if out.length() > NOTE_MAX:
		out = out.substr(0, NOTE_MAX).strip_edges()
	return out


## ---- data checks (used by the tests) ----------------------------------------------------------

static func problems(episode_ids: Array) -> Array:
	var e: Array = []
	var seen := {}
	var prov_ids := {}
	for p in provinces():
		var pid := str(p.get("id", ""))
		if pid == "" or prov_ids.has(pid):
			e.append("empty or duplicate province id: " + pid)
		prov_ids[pid] = true
		var nm: Variant = p.get("name")
		if not (nm is Dictionary) or str(nm.get("vi", "")).strip_edges() == "" or str(nm.get("en", "")).strip_edges() == "":
			e.append("province %s needs vi and en" % pid)
	for s in extras():
		var id := str(s.get("id", ""))
		if id == "" or seen.has(id):
			e.append("empty or duplicate id: " + id)
		seen[id] = true
		var h := site(id)
		if h.is_empty():
			e.append("%s: not in heritage.json" % id)
		else:
			for ep in h.get("eps", []):
				if not episode_ids.has(str(ep)):
					e.append("%s: unknown episode %s" % [id, ep])
		var provs: Array = s.get("provinces", [])
		if provs.is_empty():
			e.append("%s: needs a province" % id)
		for p in provs:
			if not prov_ids.has(str(p)):
				e.append("%s: unknown province %s" % [id, p])
		var qs: Array = s.get("questions", [])
		if qs.size() != QUESTIONS_PER_SITE:
			e.append("%s: needs %d questions" % [id, QUESTIONS_PER_SITE])
		for q in qs:
			for k in ["q", "a"]:
				var d: Variant = q.get(k)
				if not (d is Dictionary) or str(d.get("vi", "")).strip_edges() == "" or str(d.get("en", "")).strip_edges() == "":
					e.append("%s: question %s needs vi and en" % [id, k])
		var kn: Variant = s.get("know")
		if not (kn is Dictionary) or str(kn.get("vi", "")).strip_edges() == "" or str(kn.get("en", "")).strip_edges() == "":
			e.append("%s: know needs vi and en" % id)
		var src: Array = s.get("sources", [])
		var u := {}
		for x in src:
			if str(x).strip_edges() == "":
				e.append("%s: empty source" % id)
			u[str(x)] = true
		if src.size() < 2 or u.size() < 2:
			e.append("%s: needs 2 different sources" % id)
	for hid in heritage().get("sites", []):
		if not seen.has(str(hid["id"])):
			e.append("heritage site without passport entry: %s" % hid["id"])
	return e
