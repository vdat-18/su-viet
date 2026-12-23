extends RefCounted
## "Hoi nhu nha su hoc" (ask the source) core. Pure and deterministic: no nodes, no Save, no autoload.
## A source card is one short passage (src/data/people.json "line" or src/data/today.json "text"). Six questions
## hang on it: who, when, where, why, result, sure. For each card and question the core decides from the DATA
## whether the passage can answer it, and where in the text the answer sits (spans to highlight).
##   const AS := preload("res://src/core/ask_the_source.gd")
##   AS.cards(), AS.find("p:le_hoan"), AS.analyse(card)  -> {"who": {...}, ...}
##   AS.make_deck(seed, 5), AS.grade(card, {"who": true, ...}), AS.mark(text, spans)
## Rules (docs/research/ask_the_source.md): who / where / sure = a phrase from src/data/ask_the_source.json found
## verbatim in the text; when = a year in the text; result = a result phrase in the text; why = never from the
## passage alone (the data has no cause phrases). A card may be linked to an item of src/data/causes.json: that is
## NOT counted as 'this source answers it'; it is only offered as "other" (another source's answer) in the reveal.
## Nothing is added to the facts: the core only reads, matches and highlights.

const PEOPLE := "res://src/data/people.json"
const TODAY := "res://src/data/today.json"
const CAUSES := "res://src/data/causes.json"
const EXTRA := "res://src/data/ask_the_source.json"
const QS: Array[String] = ["who", "when", "where", "why", "result", "sure"]
const DECK_LEN := 5
const NOTE_CAP := 80
const LANGS: Array[String] = ["vi", "en"]

static var _cards: Array = []
static var _index: Dictionary = {}
static var _extra: Dictionary = {}
static var _causes: Dictionary = {}
static var _regs: Dictionary = {}


static func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func extra() -> Dictionary:
	if _extra.is_empty():
		var p: Variant = _json(EXTRA)
		if p is Dictionary:
			_extra = p
	return _extra


static func cause_items() -> Dictionary:
	if _causes.is_empty():
		var p: Variant = _json(CAUSES)
		if p is Dictionary:
			for it in p.get("items", []):
				_causes[str(it["id"])] = it
	return _causes


## All source cards: 35 people (id "p:<id>") then 41 events (id "t:<id>").
static func cards() -> Array:
	if _cards.is_empty():
		var pp: Variant = _json(PEOPLE)
		if pp is Dictionary:
			for x in pp.get("people", []):
				var label := "uncertain" if bool(x.get("uncertain", false)) else "person"
				_cards.append({"id": "p:" + str(x["id"]), "kind": "person", "label": label,
					"title": x["name"], "text": {"vi": str(x["line"]["vi"]), "en": str(x["line"]["en"])},
					"episode": str(x.get("episode", ""))})
		var tt: Variant = _json(TODAY)
		if tt is Dictionary:
			for e in tt.get("events", []):
				_cards.append({"id": "t:" + str(e["id"]), "kind": "event", "label": str(e.get("kind", "true")),
					"title": e["title"], "text": {"vi": str(e["text"]["vi"]), "en": str(e["text"]["en"])},
					"episode": str(e.get("episode", "")), "year": int(e.get("y", 0))})
		for i in _cards.size():
			_index[str(_cards[i]["id"])] = i
	return _cards


static func find(id: String) -> Dictionary:
	cards()
	if _index.has(id):
		return _cards[int(_index[id])]
	return {}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for c in cards():
		out.append(str(c["id"]))
	return out


# ---- matching ---------------------------------------------------------------------------------------

static func _re(pattern: String) -> RegEx:
	if not _regs.has(pattern):
		var r := RegEx.new()
		r.compile(pattern)
		_regs[pattern] = r
	return _regs[pattern]


## Spans [begin, end) of every occurrence of every phrase in `phrases` (Array of {vi, en}) inside `text`.
static func phrase_spans(text: String, phrases: Array, lang: String) -> Array:
	var out: Array = []
	for ph in phrases:
		var s := str(ph.get(lang, ""))
		if s == "":
			continue
		var from := 0
		while true:
			var i := text.find(s, from)
			if i < 0:
				break
			out.append([i, i + s.length()])
			from = i + s.length()
	return out


## Spans of years (and "thế kỷ" / "century") in `text`. A number only counts as a year when it has 3 or 4
## digits, is not part of a longer number such as 3.500, and does not follow "Đoàn" / "thứ" / "Group".
static func year_spans(text: String, lang: String) -> Array:
	var rx: RegEx
	if lang == "vi":
		rx = _re("(?<![\\d.,/])(?<!Đoàn )(?<!thứ )(?:(?:\\d{1,2}(?:[-–]\\d{1,2})?/){1,2})?\\d{3,4}(?![\\d.,]\\d)(?:[–-]\\d{3,4})?(?:\\s?TCN)?|thế kỷ [IVX]+")
	else:
		rx = _re("(?:(?:\\d{1,2}(?:-\\d{1,2})?\\s)?(?:January|February|March|April|May|June|July|August|September|October|November|December)\\s(?:\\d{1,2},?\\s)?|(?<=\\b[Ii]n )|(?<=\\b[Ff]rom )|(?<=\\b[Uu]ntil )|(?<=\\b[Bb]y )|(?<=\\b[Yy]ear )|(?<=\\b[Ss]ince )|(?<=\\b[Bb]efore )|(?<=\\b[Aa]fter )|(?<=\\b[Aa]round )|(?<=\\b[Tt]o )|(?<=\\b[Aa]nd )|(?<=\\b[Bb]orn )|(?<=\\b[Dd]ied )|(?<=\\b[Ee]arly )|(?<=\\b[Ll]ate )|(?<=\\()|^)(?<![\\d.,/-])(?<!Group )(?<!th )\\d{3,4}(?![\\d.,]\\d)(?:-\\d{3,4})?(?:\\sBCE)?|\\d+(?:st|nd|rd|th) century")
	var out: Array = []
	for m in rx.search_all(text):
		var sp := [m.get_start(), m.get_end()]
		if _is_century(text.substr(sp[0], sp[1] - sp[0])) and _dates_author(text, sp[0]):
			continue
		out.append(sp)
	return out


static func _is_century(s: String) -> bool:
	return s.begins_with("thế kỷ") or s.ends_with("century")


## True when a century phrase at `pos` dates the AUTHOR of the passage (a historian or chronicler named just
## before it, e.g. "Sử gia Lê Văn Hưu (thế kỷ XIII) ..."), not the event: the same clause holds a trigger word.
static func _dates_author(text: String, pos: int) -> bool:
	if pos <= 0:
		return false
	var from := 0
	for d in [".", ";", ",", "!", "?"]:
		from = maxi(from, text.rfind(d, pos - 1) + 1)
	var seg := text.substr(from, pos - from)
	return _re("(?i)(sử gia|nhà sử học|historian|chronicler|wrote)").search(seg) != null


## Spans that lie inside a double-quoted stretch of `text` (a title or a proper name such as a battle's name).
static func _in_quotes(text: String, sp: Array) -> bool:
	for m in _re("\"[^\"]*\"|“[^”]*”").search_all(text):
		if sp[0] >= m.get_start() and sp[1] <= m.get_end():
			return true
	return false


## Place spans outside quoted names.
static func where_spans(text: String, phrases: Array, lang: String) -> Array:
	var out: Array = []
	for sp in phrase_spans(text, phrases, lang):
		if not _in_quotes(text, sp):
			out.append(sp)
	return out


static func _links(kind: String, card_id: String) -> String:
	return str((extra().get("links", {}).get(kind, {}) as Dictionary).get(card_id, ""))


## The causes.json item a card is linked to for "why" (cause) or "result" (effect), or {}.
static func linked_item(card: Dictionary, q: String) -> Dictionary:
	if q != "why" and q != "result":
		return {}
	var it: Variant = cause_items().get(_links(q, str(card["id"])), null)
	return it if it is Dictionary else {}


## Analysis of one card in one language: question -> {"ok": bool, "spans": [[b, e]], "how": "text"|"",
## "other": linked causes item or {} (why / result only; not part of "ok"), "flag": bool (sure only)}. The yes / no decision is language free (made on the Vietnamese text and the data),
## spans are looked up in `lang` and may be empty for English when the paraphrase differs.
static func analyse(card: Dictionary, lang: String = "vi") -> Dictionary:
	var out: Dictionary = {}
	var ph: Dictionary = extra().get("phrases", {})
	var vi := str(card["text"]["vi"])
	var tx := str(card["text"].get(lang, vi))
	# who
	var sv := phrase_spans(vi, ph.get("who", []), "vi")
	out["who"] = _q(not sv.is_empty(), phrase_spans(tx, ph.get("who", []), lang), "text")
	# when
	var yv := year_spans(vi, "vi")
	out["when"] = _q(not yv.is_empty(), year_spans(tx, lang), "text")
	# where
	var wv := where_spans(vi, ph.get("where", []), "vi")
	out["where"] = _q(not wv.is_empty(), where_spans(tx, ph.get("where", []), lang), "text")
	# why: no cause phrase exists in the data, so a passage alone never answers it; a linked causes.json item is
	# kept in "other" (it comes from another source card, not from this passage)
	var why := linked_item(card, "why")
	out["why"] = _q(false, [], "")
	out["why"]["other"] = why
	# result: only a result phrase in the passage; a linked effect is "other"
	var res := linked_item(card, "result")
	var rv := phrase_spans(vi, ph.get("result", []), "vi")
	out["result"] = _q(not rv.is_empty(), phrase_spans(tx, ph.get("result", []), lang), "text")
	out["result"]["other"] = res
	# sure: only when the passage itself states its footing (an attribution or hedge phrase). The data flag
	# (uncertain / legend) is context for the reveal, never a reason to say the passage answers it.
	var hv := phrase_spans(vi, ph.get("sure", []), "vi")
	out["sure"] = _q(not hv.is_empty(), phrase_spans(tx, ph.get("sure", []), lang), "text")
	out["sure"]["flag"] = str(card["label"]) == "uncertain" or str(card["label"]) == "legend"
	return out


static func _q(ok: bool, spans: Array, how: String) -> Dictionary:
	return {"ok": ok, "spans": merge_spans(spans) if ok else [], "how": how if ok else "", "other": {}}


static func answerable(card: Dictionary) -> Array[String]:
	var a := analyse(card)
	var out: Array[String] = []
	for q in QS:
		if bool(a[q]["ok"]):
			out.append(q)
	return out


## Sort spans and merge the ones that overlap or touch.
static func merge_spans(spans: Array) -> Array:
	var s := spans.duplicate()
	s.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	var out: Array = []
	for sp in s:
		if not out.is_empty() and int(sp[0]) <= int(out[-1][1]):
			out[-1][1] = maxi(int(out[-1][1]), int(sp[1]))
		else:
			out.append([int(sp[0]), int(sp[1])])
	return out


## BBCode for `text` with the spans on a yellow marker. "[" in the text is escaped.
static func mark(text: String, spans: Array, bg: String = "#f2d35c", fg: String = "#1d1409") -> String:
	var out := ""
	var pos := 0
	for sp in merge_spans(spans):
		out += _esc(text.substr(pos, int(sp[0]) - pos))
		out += "[bgcolor=%s][color=%s]%s[/color][/bgcolor]" % [bg, fg, _esc(text.substr(int(sp[0]), int(sp[1]) - int(sp[0])))]
		pos = int(sp[1])
	return out + _esc(text.substr(pos))


static func _esc(s: String) -> String:
	return s.replace("[", "[lb]")


static func quote(text: String, spans: Array) -> String:
	var parts: Array[String] = []
	for sp in merge_spans(spans):
		parts.append(text.substr(int(sp[0]), int(sp[1]) - int(sp[0])))
	return " ... ".join(PackedStringArray(parts))


## True when the card is from the colonial / modern age (year >= 1858 or episode ep22 and later): its sources are
## archives, newspapers, treaty texts, memoirs and photos rather than steles and chronicles.
static func is_modern(card: Dictionary) -> bool:
	if int(card.get("year", 0)) >= 1858:
		return true
	var m := _re("^ep(\\d+)").search(str(card.get("episode", "")))
	return m != null and int(m.get_string(1)) >= 22


## Kinds of source to look for next when a question cannot be answered (ids; names live in the ui strings).
## Pass the card to get era-fit kinds; without a card the older-period kinds are returned.
static func hints(q: String, card: Dictionary = {}) -> Array:
	var key := "hints_modern" if (not card.is_empty() and is_modern(card)) else "hints"
	return (extra().get(key, {}) as Dictionary).get(q, [])


## The valid entries of a saved notebook (unknown cards / questions dropped, newest last, capped).
static func valid_notes(book: Variant) -> Array:
	return add_note(book, "", "")


# ---- decks and grading --------------------------------------------------------------------------------

class Rng:
	var s: int

	func _init(seed: int) -> void:
		s = (seed * 2654435761 + 40503) & 0x7fffffff
		if s == 0:
			s = 1

	func next() -> int:
		s = (s * 1103515245 + 12345) & 0x7fffffff
		return s >> 8

	func below(n: int) -> int:
		return next() % n


## Cards worth playing: at least one question the passage answers and at least one it does not.
static func playable() -> Array[String]:
	var out: Array[String] = []
	for c in cards():
		var n := answerable(c).size()
		if n >= 1 and n < QS.size():
			out.append(str(c["id"]))
	return out


## `n` distinct playable card ids from a seed; people and events are mixed (at least 2 of each from n >= 4).
static func make_deck(seed: int, n: int = DECK_LEN) -> Array[String]:
	var rng := Rng.new(seed)
	var ppl: Array = []
	var evs: Array = []
	for id in playable():
		(ppl if id.begins_with("p:") else evs).append(id)
	_shuffle(ppl, rng)
	_shuffle(evs, rng)
	var deck: Array = []
	for i in n:
		var from_p: bool = (i % 2 == 0 and not ppl.is_empty()) or evs.is_empty()
		if from_p and not ppl.is_empty():
			deck.append(ppl.pop_back())
		elif not evs.is_empty():
			deck.append(evs.pop_back())
	_shuffle(deck, rng)
	var out: Array[String] = []
	for id in deck:
		out.append(str(id))
	return out


static func _shuffle(a: Array, rng: Rng) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.below(i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


## The player's placement {question: true (answerable) / false (needs more sources)} against the data.
## Returns {"right": [q], "wrong": [q], "missing": [q]}. There is no score: it only feeds the explanation.
static func grade(card: Dictionary, placement: Dictionary) -> Dictionary:
	var a := analyse(card)
	var right: Array[String] = []
	var wrong: Array[String] = []
	var missing: Array[String] = []
	for q in QS:
		if not placement.has(q):
			missing.append(q)
		elif bool(placement[q]) == bool(a[q]["ok"]):
			right.append(q)
		else:
			wrong.append(q)
	return {"right": right, "wrong": wrong, "missing": missing}


# ---- historian's notebook --------------------------------------------------------------------------------

## Adds "card|question" to the notebook list (no duplicates, newest last, at most NOTE_CAP). Returns the new list.
static func add_note(book: Variant, card_id: String, q: String) -> Array:
	var out: Array = []
	if book is Array:
		for x in book:
			if typeof(x) == TYPE_STRING and valid_note(str(x)):
				out.append(str(x))
	var key := card_id + "|" + q
	if not valid_note(key):
		return out
	out.erase(key)
	out.append(key)
	while out.size() > NOTE_CAP:
		out.pop_front()
	return out


static func valid_note(key: String) -> bool:
	var parts := key.split("|")
	return parts.size() == 2 and not find(parts[0]).is_empty() and QS.has(parts[1])


# ---- data checks ------------------------------------------------------------------------------------------

## Problems in the data files (empty when everything is consistent). Used by the tests.
static func problems() -> Array:
	var e: Array = []
	var ex := extra()
	if ex.is_empty():
		return ["ask_the_source.json could not be read"]
	var all := cards()
	for k in ["who", "where", "sure", "result"]:
		for ph in ex.get("phrases", {}).get(k, []):
			var hit := false
			for c in all:
				if str(c["text"]["vi"]).contains(str(ph["vi"])):
					hit = true
					if not str(c["text"]["en"]).contains(str(ph["en"])):
						e.append("%s: '%s' found in %s but its English twin '%s' is not" % [k, ph["vi"], c["id"], ph["en"]])
			if not hit:
				e.append("%s: phrase '%s' is in no card text" % [k, ph["vi"]])
	for kind in ["why", "result"]:
		for cid in ex.get("links", {}).get(kind, {}):
			var c := find(str(cid))
			var it: Variant = cause_items().get(str(ex["links"][kind][cid]), null)
			if c.is_empty():
				e.append("link %s: unknown card %s" % [kind, cid])
			elif not (it is Dictionary):
				e.append("link %s/%s: unknown causes item" % [kind, cid])
			else:
				if str(it["kind"]) != ("cause" if kind == "why" else "effect"):
					e.append("link %s/%s: wrong kind %s" % [kind, cid, it["kind"]])
				if str(it["episode"]) != str(c["episode"]):
					e.append("link %s/%s: episode differs" % [kind, cid])
				if bool(it.get("uncertain", false)):
					e.append("link %s/%s: uncertain item" % [kind, cid])
	for q in QS:
		for k in ["hints", "hints_modern"]:
			if (ex.get(k, {}) as Dictionary).get(q, []).is_empty():
				e.append("no %s for %s" % [k, q])
	return e
