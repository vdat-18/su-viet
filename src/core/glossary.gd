extends RefCounted
## Glossary of Han-Viet and period terms (src/data/glossary.json). Static helper, no class_name:
##   const Glossary = preload("res://src/core/glossary.gd")
##   Glossary.find_terms("Lý Bí xưng đế") -> [{"id": "xung_de", "start": 6, "end": 13, "text": "xưng đế"}]
## Other screens can use find_terms() to highlight terms and open the "glossary" route with {"term": id}.
## Matching is on whole words, lowercase, with exact diacritics (folding would make "đê" hit "để").

const PATH := "res://src/data/glossary.json"
const MIN_SENTENCE := 20
## Which parts of an episode to read first when looking for example sentences.
const KEY_ORDER: Array[String] = ["blurb", "intro", "outro", "recap", "codex", "objective", "tips", "barks", "events"]
const SKIP_KEYS: Array[String] = ["vocab", "quiz"]

static var _loaded := false
static var _terms: Array = []        # entries in file order
static var _by_id: Dictionary = {}   # id -> entry
static var _cats: Dictionary = {}    # category id -> {vi, en}
static var _variants: Array = []     # {s, id, ex}; longest first
static var _texts: Array = []        # {ep, vi, en} of every episode text
static var _occ: Dictionary = {}     # id -> Array of {episode, vi, en}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (parsed is Dictionary):
		push_warning("glossary: cannot read " + PATH)
		return
	_cats = parsed.get("cats", {})
	for e in parsed.get("terms", []):
		_terms.append(e)
		_by_id[str(e["id"])] = e
		var seen := {}
		var forms: Array = [str(e["vi"])]
		forms.append_array(e.get("match", []))
		for f in forms:
			var s := str(f).to_lower()
			if s == "" or seen.has(s):
				continue
			seen[s] = true
			var ex: Array = []
			for x in e.get("exclude", []):
				ex.append(str(x).to_lower())
			_variants.append({"s": s, "id": str(e["id"]), "ex": ex})
	_variants.sort_custom(func(a, b): return a["s"].length() > b["s"].length())


## All entries, in file order.
static func all() -> Array:
	_load()
	return _terms


static func get_term(id: String) -> Dictionary:
	_load()
	return _by_id.get(id, {})


## Category id -> {vi, en}.
static func categories() -> Dictionary:
	_load()
	return _cats


static func is_letter(ch: String) -> bool:
	return ch.to_lower() != ch.to_upper()


## Key for Vietnamese alphabetical order: diacritics folded, but đ sorts after every d.
static func sort_key(s: String) -> String:
	return Loc.fold(s.to_lower().replace("đ", "d{"))


## Section letter for the alphabetical list ("Đ" has its own).
static func initial(s: String) -> String:
	var low := s.to_lower()
	if low.begins_with("đ"):
		return "Đ"
	return Loc.fold(low.substr(0, 1)).to_upper()


## Entries ordered alphabetically by their Vietnamese term.
static func sorted_terms() -> Array:
	_load()
	var out := _terms.duplicate()
	out.sort_custom(func(a, b):
		var ka := sort_key(str(a["vi"]))
		var kb := sort_key(str(b["vi"]))
		return ka < kb if ka != kb else str(a["vi"]) < str(b["vi"]))
	return out


## True when [i, e) of `low` is a whole word (not inside a longer word) and inside no excluded phrase.
static func _word_at(low: String, i: int, e: int, ex: Array) -> bool:
	if i > 0 and is_letter(low[i - 1]):
		return false
	if e < low.length() and is_letter(low[e]):
		return false
	for x: String in ex:
		var p := low.find(x)
		while p >= 0:
			if p <= i and p + x.length() >= e:
				return false
			p = low.find(x, p + 1)
	return true


## Every glossary term in `text`: [{id, start, end, text}] ordered by position, no overlaps
## (the longest form wins, so "tổng khởi nghĩa" beats "khởi nghĩa"). `end` is exclusive.
static func find_terms(text: String) -> Array:
	_load()
	var low := text.to_lower()
	var cand: Array = []
	for v in _variants:
		var s: String = v["s"]
		var from := 0
		while true:
			var i := low.find(s, from)
			if i < 0:
				break
			from = i + 1
			var e := i + s.length()
			if _word_at(low, i, e, v["ex"]):
				cand.append({"id": v["id"], "start": i, "end": e, "text": text.substr(i, e - i)})
	# _variants is longest first and sort_custom is not stable, so order by length explicitly.
	cand.sort_custom(func(a, b):
		var la: int = a["end"] - a["start"]
		var lb: int = b["end"] - b["start"]
		return la > lb if la != lb else a["start"] < b["start"])
	var out: Array = []
	for c in cand:
		var clash := false
		for o in out:
			if c["start"] < o["end"] and o["start"] < c["end"]:
				clash = true
				break
		if not clash:
			out.append(c)
	out.sort_custom(func(a, b): return a["start"] < b["start"])
	return out


## `text` as BBCode with each term of id `only` (or of every term when empty) in bold vermilion.
static func highlight(text: String, only: String = "", color: String = "b8321f") -> String:
	var out := ""
	var pos := 0
	for m in find_terms(text):
		if only != "" and m["id"] != only:
			continue
		out += _esc(text.substr(pos, m["start"] - pos))
		out += "[b][color=#%s]%s[/color][/b]" % [color, _esc(m["text"])]
		pos = m["end"]
	return out + _esc(text.substr(pos))


static func _esc(s: String) -> String:
	return s.replace("[", "[lb]")


## Matching entries for a search box, best first. Diacritics and case are ignored.
## Order: term starts with the query, term contains it, English name or definition contains it.
static func search(query: String, cat: String = "") -> Array:
	_load()
	var q := Loc.fold(query.strip_edges())
	var first: Array = []
	var second: Array = []
	var third: Array = []
	for e in sorted_terms():
		if cat != "" and str(e.get("cat", "")) != cat:
			continue
		if q == "":
			first.append(e)
			continue
		var vi := Loc.fold(str(e["vi"]))
		var forms := [vi]
		for m in e.get("match", []):
			forms.append(Loc.fold(str(m)))
		var hit := 0
		for f: String in forms:
			if f.begins_with(q):
				hit = 1
				break
			if f.find(q) >= 0:
				hit = maxi(hit, 2)
		if hit == 0:
			var rest := Loc.fold(str(e.get("en", "")) + " " + Loc.pick(e["def"], "vi") + " " + Loc.pick(e["def"], "en"))
			if rest.find(q) >= 0:
				hit = 3
		match hit:
			1: first.append(e)
			2: second.append(e)
			3: third.append(e)
	return first + second + third


static func _sentences(s: String) -> Array:
	var out: Array = []
	var cur := ""
	for i in s.length():
		cur += s[i]
		if s[i] in ".!?" and (i + 1 >= s.length() or s[i + 1] == " " or s[i + 1] == "\n"):
			out.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "":
		out.append(cur.strip_edges())
	return out


static func _collect(node: Variant, ep_id: String, key: String) -> void:
	if node is Dictionary:
		var d: Dictionary = node
		if d.get("vi") is String:
			if not SKIP_KEYS.has(key):
				_texts.append({"ep": ep_id, "vi": str(d["vi"]), "en": str(d.get("en", ""))})
			return
		var keys: Array = []
		for k in KEY_ORDER:
			if d.has(k):
				keys.append(k)
		for k in d.keys():
			if not keys.has(k):
				keys.append(k)
		for k in keys:
			if SKIP_KEYS.has(str(k)):
				continue
			_collect(d[k], ep_id, str(k))
	elif node is Array:
		for v in node:
			_collect(v, ep_id, key)


static func _index_texts() -> void:
	if not _texts.is_empty():
		return
	for ep in Data.episodes:
		_collect(ep, str(ep["id"]), "")


## Where a term appears in the episodes: one entry per episode, in timeline order:
## [{episode, vi, en}] with the vi sentence containing the term and the matching en sentence.
static func occurrences(id: String) -> Array:
	_load()
	if _occ.has(id):
		return _occ[id]
	_index_texts()
	var out: Array = []
	var forms: Array = []
	var ex: Array = []
	for v in _variants:
		if v["id"] == id:
			forms.append(v["s"])
			ex = v["ex"]
	var done := {}
	var fallback := {}
	for t in _texts:
		var ep_id: String = t["ep"]
		if done.has(ep_id):
			continue
		var vi: String = t["vi"]
		if not _has_form(vi.to_lower(), forms, ex):
			continue
		var vs := _sentences(vi)
		var es := _sentences(t["en"])
		for i in vs.size():
			if not _has_form(str(vs[i]).to_lower(), forms, ex):
				continue
			var en_s: String = str(es[i]) if es.size() == vs.size() else (str(t["en"]) if str(t["en"]).length() <= 300 else "")
			var rec := {"episode": ep_id, "vi": vs[i], "en": en_s}
			if str(vs[i]).length() >= MIN_SENTENCE:
				done[ep_id] = rec
			elif not fallback.has(ep_id):
				fallback[ep_id] = rec
			break
	for ep in Data.episodes:
		var eid := str(ep["id"])
		if done.has(eid):
			out.append(done[eid])
		elif fallback.has(eid):
			out.append(fallback[eid])
	_occ[id] = out
	return out


static func _has_form(low: String, forms: Array, ex: Array) -> bool:
	for s: String in forms:
		var from := 0
		while true:
			var i := low.find(s, from)
			if i < 0:
				break
			from = i + 1
			if _word_at(low, i, i + s.length(), ex):
				return true
	return false
