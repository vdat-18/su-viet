extends RefCounted
## Global search over episodes, codex cards, glossary terms, people and dynasties (pure logic, no UI).
##   const SearchIndex = preload("res://src/core/search_index.gd")
##   SearchIndex.query("trung", 40) -> [{kind, id, title, snippet, route, args}]
## Case and Vietnamese diacritics are ignored (đ = d); both languages are searched at once.
## Rank: title starts with the query, then title contains it, then body contains it.
## Every route is in the SCENES table of src/main.gd and every arg is read by that screen:
##   person -> people {person}   dynasty -> dynasties {id}   term -> glossary {term}
##   episode -> codex {episode}  card -> codex {episode, card}

const MIN_LEN := 2
const SNIPPET_LEN := 90
const PEOPLE_FILE := "res://src/data/people.json"
const DYNASTY_FILE := "res://src/data/dynasties.json"
const GLOSSARY_FILE := "res://src/data/glossary.json"
## Display order of the kinds (also the tie-break inside one rank).
const KINDS: Array[String] = ["person", "dynasty", "term", "episode", "card"]

static var _items: Array = []   # {kind, id, title{vi,en}, body{vi,en}, route, args, t (folded title), b (folded body)}
static var _built := false


## Lowercase and strip Vietnamese diacritics (đ -> d). Also removes combining marks (decomposed input).
static func normalize(s: String) -> String:
	var out := ""
	for ch in Loc.fold(s):
		var c := ch.unicode_at(0)
		if c >= 0x300 and c <= 0x36F:
			continue
		out += ch
	return out


static func reset() -> void:
	_built = false
	_items = []


static func _pair(d: Variant) -> Dictionary:
	if d is Dictionary:
		var vi := str(d.get("vi", ""))
		return {"vi": vi, "en": str(d.get("en", vi))}
	return {"vi": str(d), "en": str(d)}


static func _join(parts: Array) -> Dictionary:
	var vi: Array = []
	var en: Array = []
	for p in parts:
		var q := _pair(p)
		if q["vi"] != "":
			vi.append(q["vi"])
			en.append(q["en"])
	return {"vi": " · ".join(vi), "en": " · ".join(en)}


static func _add(kind: String, id: String, title: Dictionary, body: Dictionary, route: String, args: Dictionary) -> void:
	if id == "" or str(title["vi"]) == "":
		return
	_items.append({
		"kind": kind, "id": id, "title": title, "body": body, "route": route, "args": args,
		"t": normalize(str(title["vi"]) + " | " + str(title["en"])),
		"b": normalize(str(body["vi"]) + " | " + str(body["en"])),
	})


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return p if p is Dictionary else {}


static func _build() -> void:
	if _built:
		return
	_built = true
	_items = []
	for e in Data.episodes:
		var ep: Dictionary = e
		var id := str(ep.get("id", ""))
		_add("episode", id, _pair(ep.get("title")),
			_join([ep.get("blurb", ""), ep.get("era", ""), ep.get("year", "")]), "codex", {"episode": id})
	for cid in Data.codex:
		var c: Dictionary = Data.codex[cid]
		_add("card", str(cid), _pair(c.get("title")), _pair(c.get("body", "")), "codex",
			{"episode": str(c.get("episode", "")), "card": str(cid)})
	for t in _read(GLOSSARY_FILE).get("terms", []):
		var forms: Array = t.get("match", [])
		var body := _join([t.get("def", ""), " ".join(PackedStringArray(forms.map(func(m): return str(m))))])
		_add("term", str(t.get("id", "")), _pair({"vi": t.get("vi", ""), "en": t.get("en", "")}), body,
			"glossary", {"term": str(t.get("id", ""))})
	for p in _read(PEOPLE_FILE).get("people", []):
		_add("person", str(p.get("id", "")), _pair(p.get("name")),
			_join([p.get("event", ""), p.get("line", {})]), "people", {"person": str(p.get("id", ""))})
	for d in _read(DYNASTY_FILE).get("periods", []):
		var rulers: Array = []
		for r in d.get("rulers", []):
			rulers.append(r)
		_add("dynasty", str(d.get("id", "")), _pair(d.get("name")),
			_join([d.get("summary", ""), d.get("capital", ""), d.get("years", "")] + rulers), "dynasties",
			{"id": str(d.get("id", ""))})


## One line of body text in the current language, around the first hit when the body matched.
static func _snippet(item: Dictionary, q: String) -> String:
	var body: String = Loc.pick(item["body"])
	body = body.replace("\n", " ").replace("[i]", "").replace("[/i]", "").strip_edges()
	var at := Loc.fold(body).find(q)
	var from := 0
	if at > SNIPPET_LEN / 2:
		from = at - SNIPPET_LEN / 4
		var sp := body.find(" ", from)
		if sp >= 0 and sp < at:
			from = sp + 1
	var s := body.substr(from, SNIPPET_LEN + 1)
	if s.length() > SNIPPET_LEN:
		s = s.substr(0, SNIPPET_LEN).strip_edges() + "…"
	return ("…" if from > 0 else "") + s


## Matches for `q`, best first, at most `limit`. Queries under 2 characters return [].
static func query(q: String, limit: int = 40) -> Array:
	var nq := normalize(q.strip_edges())
	if nq.length() < MIN_LEN or limit <= 0:
		return []
	_build()
	var hits: Array = []   # [rank, kind index, item index]
	for i in _items.size():
		var it: Dictionary = _items[i]
		var rank := 3
		var t: String = it["t"]
		if t.begins_with(nq):
			rank = 0
		elif t.find(nq) >= 0:
			rank = 1
		elif str(it["b"]).find(nq) >= 0:
			rank = 2
		if rank < 3:
			hits.append([rank, KINDS.find(str(it["kind"])), i])
	hits.sort_custom(func(a, b):
		for k in 3:
			if a[k] != b[k]:
				return a[k] < b[k]
		return false)
	var out: Array = []
	for h in hits:
		if out.size() >= limit:
			break
		var it: Dictionary = _items[h[2]]
		out.append({
			"kind": it["kind"], "id": it["id"], "title": Loc.pick(it["title"]),
			"snippet": _snippet(it, nq), "route": it["route"], "args": (it["args"] as Dictionary).duplicate(),
		})
	return out
