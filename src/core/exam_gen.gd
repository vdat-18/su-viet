extends RefCounted
## Printable test generator (teacher tool). Pure static functions, deterministic for a given seed:
##   const EG = preload("res://src/core/exam_gen.gd")
##   var ex: Dictionary = EG.generate(ids, {"nq": 10, "types": ["mc","tf","year"], "seed": 1, "ver": "A"})
##   var paper: String = EG.html_paper(ex, "vi");  var key: String = EG.html_key(ex, "vi")
## Question types:
##   mc    multiple choice, taken from the episode quiz bank (choices are reshuffled per version)
##   tf    true/false built from Chronicle (codex) cards of kind "true": the true statement is the first
##         sentence of a card; the false one puts that sentence of a card from a distant episode under
##         another card's title. No sentence is written by hand, so nothing is invented here.
##   year  "fill in the date": the episode's own year field. Episodes whose title already contains a year
##         number are skipped (it would give the answer away).
## Never reads or writes the save, SRS or quiz log. Texts are AI drafts: the paper carries the teacher notice.

const WG := preload("res://src/core/worksheet_gen.gd")
const TYPES: Array[String] = ["mc", "tf", "year"]
const LETTERS := "ABCDEFGHIJ"
const MIN_SENT := 30
const MAX_SENT := 230
const ABBREV: Array[String] = ["TP.", "Dr.", "St.", "Mr.", "No."]
const EXTRA_CSS := ".tfo{margin:3pt 0 0 20pt}.ans{border-bottom:1px solid #000;display:inline-block;min-width:70mm}.meta{font-size:11pt;margin:2pt 0}.keyrow{margin:6pt 0;page-break-inside:avoid}.ok{font-weight:bold;color:#1d5a2a}"


static func default_opts() -> Dictionary:
	return {"nq": 10, "types": TYPES.duplicate(), "seed": 1, "ver": "A"}


## Seed actually used: version A and B of the same code differ.
static func eff_seed(seed: int, ver: String) -> int:
	return seed * 2 + (1 if ver == "B" else 0)


# ---------------------------------------------------------------- ui text

static func _tr(key: String) -> Dictionary:
	var e: Variant = Loc._ui.get(key)
	if e is Dictionary:
		return {"vi": str(e.get("vi", key)), "en": str(e.get("en", e.get("vi", key)))}
	return {"vi": key, "en": key}


## {vi,en} from a ui template with % placeholders; args may be plain values or {vi,en} dicts.
static func _fmt(key: String, a: Array) -> Dictionary:
	var t := _tr(key)
	var out := {}
	for l in ["vi", "en"]:
		var parts: Array = []
		for x in a:
			parts.append(str(x.get(l, "")) if x is Dictionary else x)
		out[l] = str(t[l]) % parts
	return out


# ---------------------------------------------------------------- deterministic helpers

static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> Array:
	var a := arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
	return a


static func _rng(seed: int, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed * 1000 + salt + 7
	return r


## Round-robin over per-episode lists (episode order shuffled once), so each chosen episode is covered.
static func _interleave(lists: Array, rng: RandomNumberGenerator) -> Array:
	var ls := _shuffle(lists, rng)
	var out: Array = []
	var i := 0
	var more := true
	while more:
		more = false
		for l in ls:
			if i < (l as Array).size():
				more = true
				out.append(l[i])
		i += 1
	return out


static func _title_ep(ep: Dictionary) -> Dictionary:
	var t: Variant = ep.get("title", "")
	return {"vi": Loc.pick(t, "vi"), "en": Loc.pick(t, "en")}


static func _ep_by_id(id: String) -> Dictionary:
	for ep in Data.episodes:
		if str(ep["id"]) == id:
			return ep
	return {}


# ---------------------------------------------------------------- pools

static func _sentence(s: String) -> String:
	var f := WG._first_sentence(s).strip_edges()
	if f.length() < MIN_SENT or f.length() > MAX_SENT or not f.ends_with("."):
		return ""
	for ab in ABBREV:
		if f.ends_with(ab):
			return ""
	return f


## Usable cards of an episode: [{"ep","id","title":{vi,en},"s":{vi,en},"src"}]. Only kind "true" cards.
static func cards_of(ep: Dictionary) -> Array:
	var out: Array = []
	for c in ep.get("codex", []):
		if str(c.get("kind", "true")) != "true":
			continue
		var b: Variant = c.get("body", {})
		if not b is Dictionary:
			continue
		var sv := _sentence(str(b.get("vi", "")))
		var se := _sentence(str(b.get("en", "")))
		if sv == "" or se == "":
			continue
		out.append({"ep": str(ep["id"]), "id": str(c.get("id", "")),
			"title": {"vi": Loc.pick(c.get("title", ""), "vi"), "en": Loc.pick(c.get("title", ""), "en")},
			"s": {"vi": sv, "en": se}, "src": str(c.get("source", ""))})
	return out


static func _has_year_digits(s: String) -> bool:
	var run := 0
	for ch in s:
		if ch >= "0" and ch <= "9":
			run += 1
			if run >= 3:
				return true
		else:
			run = 0
	return false


## Episodes usable for fill-in-the-date: the year field has a number and the title has none.
static func year_eps(eps: Array) -> Array:
	var out: Array = []
	for ep in eps:
		var y: Variant = ep.get("year", {})
		var yv := Loc.pick(y, "vi")
		if not _has_year_digits(yv):
			continue
		if _has_year_digits(Loc.pick(ep.get("title", ""), "vi")) or _has_year_digits(Loc.pick(ep.get("title", ""), "en")):
			continue
		out.append(ep)
	return out


static func _selected(ids: Array) -> Array:
	var out: Array = []
	for ep in Data.episodes:  # game (time) order whatever order the ids came in
		if ids.has(str(ep["id"])):
			out.append(ep)
	return out


static func _pool_mc(eps: Array, rng: RandomNumberGenerator) -> Array:
	var lists: Array = []
	for ep in eps:
		var qs: Array = []
		for q in ep.get("quiz", []):
			if (q.get("choices", []) as Array).size() >= 2:
				qs.append({"q": q, "ep": str(ep["id"])})
		lists.append(_shuffle(qs, rng))
	return _interleave(lists, rng)


static func _pool_tf(eps: Array, rng: RandomNumberGenerator) -> Array:
	var lists: Array = []
	for ep in eps:
		lists.append(_shuffle(cards_of(ep), rng))
	return _interleave(lists, rng)


static func _pool_year(eps: Array, rng: RandomNumberGenerator) -> Array:
	return _shuffle(year_eps(eps), rng)


## How many questions each type can supply for these episodes (for the UI).
static func capacity(ids: Array) -> Dictionary:
	var eps := _selected(ids)
	var r := RandomNumberGenerator.new()
	return {"mc": _pool_mc(eps, r).size(), "tf": _pool_tf(eps, r).size(), "year": year_eps(eps).size()}


# ---------------------------------------------------------------- building questions

static func _build_mc(item: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var q: Dictionary = item["q"]
	var ch: Array = q.get("choices", [])
	var order: Array = _shuffle(range(ch.size()), rng)
	var choices: Array = []
	var ans := 0
	for i in order.size():
		var src_i: int = order[i]
		choices.append(ch[src_i])
		if src_i == int(q.get("answer", 0)):
			ans = i
	var ep := _ep_by_id(str(item["ep"]))
	return {"type": "mc", "ep": item["ep"], "q": q.get("q", ""), "choices": choices, "answer_idx": ans,
		"answer": choices[ans], "explain": q.get("explain", ""),
		"source": _fmt("exm_src_quiz", [str(q.get("id", "?")), _title_ep(ep)])}


## Statement for a card: "About «title»: sentence" (vi and en).
static func _statement(title: Dictionary, sent: Dictionary) -> Dictionary:
	var about := _tr("exm_tf_about")
	return {"vi": "%s «%s»: %s" % [about["vi"], title["vi"], sent["vi"]], "en": "%s «%s»: %s" % [about["en"], title["en"], sent["en"]]}


static func _ep_index(id: String) -> int:
	for i in Data.episodes.size():
		if str(Data.episodes[i]["id"]) == id:
			return i
	return -1


static func _partners(card: Dictionary) -> Array:
	var me := _ep_index(str(card["ep"]))
	var out: Array = []
	for i in Data.episodes.size():
		if absi(i - me) < 5:  # never from the same or a nearby episode (nearby cards can overlap in topic and read as true)
			continue
		out.append_array(cards_of(Data.episodes[i]))
	return out


static func _build_tf(card: Dictionary, make_true: bool, rng: RandomNumberGenerator) -> Dictionary:
	var src_s: String = str(card["src"]) if str(card["src"]) != "" else "-"
	var q := {"type": "tf", "ep": card["ep"], "truth": make_true,
		"source": _fmt("exm_src_card", [card["id"], card["title"], src_s])}
	var pool: Array = [] if make_true else _partners(card)
	if pool.is_empty():  # true statement (or no distant card to borrow a sentence from)
		q["truth"] = true
		q["q"] = _statement(card["title"], card["s"])
		q["explain"] = ""
		return q
	var other: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	q["q"] = _statement(card["title"], other["s"])
	q["explain"] = _fmt("exm_false_note", [card["s"]])
	q["from"] = _fmt("exm_false_from", [other["title"], other["id"]])
	return q


static func _build_year(ep: Dictionary) -> Dictionary:
	var y: Variant = ep.get("year", {})
	var yd := {"vi": Loc.pick(y, "vi"), "en": Loc.pick(y, "en")}
	return {"type": "year", "ep": str(ep["id"]), "q": _title_ep(ep), "answer": yd, "explain": "",
		"source": _fmt("exm_src_year", [str(ep["id"])])}


# ---------------------------------------------------------------- generate

## opts: nq (int), types (Array of "mc","tf","year"), seed (int), ver ("A" | "B").
## Returns {"qs": Array, "ids": Array, "seed": int, "ver": String, "asked": int, "counts": Dictionary}.
## qs is in paper order: all mc, then all tf, then all year. Fewer than nq if the material runs out.
static func generate(ids: Array, opts: Dictionary = {}) -> Dictionary:
	var o := default_opts()
	o.merge(opts, true)
	var ver := "B" if str(o["ver"]) == "B" else "A"
	var seed := int(o["seed"])
	var es := eff_seed(seed, ver)
	var eps := _selected(ids)
	var types: Array = []
	for t in TYPES:
		if (o["types"] as Array).has(t):
			types.append(t)
	var nq := maxi(0, int(o["nq"]))
	var res := {"qs": [], "ids": ids.duplicate(), "seed": seed, "ver": ver, "asked": nq, "counts": {}}
	if types.is_empty() or eps.is_empty():
		return res
	var pools := {}
	for k in types.size():
		var rng := _rng(es, k)
		match types[k]:
			"mc": pools["mc"] = _pool_mc(eps, rng)
			"tf": pools["tf"] = _pool_tf(eps, rng)
			"year": pools["year"] = _pool_year(eps, rng)
	# quotas: even split, remainder to the first types, shortages moved to types that still have material
	var quota := {}
	for k in types.size():
		quota[types[k]] = nq / types.size() + (1 if k < nq % types.size() else 0)
	var left := 0
	for t in types:
		var cap: int = (pools[t] as Array).size()
		if quota[t] > cap:
			left += quota[t] - cap
			quota[t] = cap
	while left > 0:
		var moved := false
		for t in types:
			if left > 0 and quota[t] < (pools[t] as Array).size():
				quota[t] += 1
				left -= 1
				moved = true
		if not moved:
			break
	var qs: Array = []
	for k in types.size():
		var t: String = types[k]
		var rng := _rng(es, 100 + k)
		var sec: Array = []
		var n: int = quota[t]
		for i in n:
			var item: Variant = pools[t][i]
			match t:
				"mc": sec.append(_build_mc(item, rng))
				"tf": sec.append(_build_tf(item, i % 2 == 0, rng))
				"year": sec.append(_build_year(item))
		qs.append_array(_shuffle(sec, _rng(es, 200 + k)))
		res["counts"][t] = n
	res["qs"] = qs
	return res


# ---------------------------------------------------------------- text / html

static func _s(key: String, lang: String) -> String:
	return WG._s(key, lang)


## "Version A - code 5" (both languages joined with " / " in bilingual mode).
static func _ver_line(ex: Dictionary, lang: String) -> String:
	var langs: Array = ["vi", "en"] if lang == "both" else [lang]
	var parts := PackedStringArray()
	for l in langs:
		parts.append(_s("exm_ver_line", l) % [ex["ver"], int(ex["seed"])])
	return " / ".join(parts)


static func _score_line(n: int, lang: String) -> String:
	var langs: Array = ["vi", "en"] if lang == "both" else [lang]
	var parts := PackedStringArray()
	for l in langs:
		parts.append(_s("exm_score_line", l) % n)
	return " / ".join(parts)


static func _eps_line(ex: Dictionary, lang: String) -> String:
	var names := PackedStringArray()
	for ep in _selected(ex["ids"]):
		names.append(WG._d(ep.get("title", ""), lang))
	return "; ".join(names)


static func _types_in(ex: Dictionary) -> Array:
	var out: Array = []
	for q in ex["qs"]:
		if not out.has(q["type"]):
			out.append(q["type"])
	return out


static func _head(ex: Dictionary, lang: String, key_mode: bool) -> String:
	var tk := "exm_key_title" if key_mode else "exm_doc_title"
	var h := "<!DOCTYPE html>\n<html lang=\"%s\"><head><meta charset=\"utf-8\"><title>%s</title><style>%s%s</style></head><body>\n" % [
		"en" if lang == "en" else "vi", WG._esc(_s(tk, lang)), WG.CSS, EXTRA_CSS]
	h += "<h1>%s</h1>\n" % WG._hs(tk, lang)
	h += "<p class=\"meta\"><b>%s</b></p>\n" % WG._esc(_ver_line(ex, lang))
	if not key_mode:
		h += "<p class=\"name\">%s</p>\n<p class=\"meta\">%s</p>\n" % [WG._hs("exm_name_line", lang), WG._esc(_score_line((ex["qs"] as Array).size(), lang))]
	h += "<p class=\"note\"><b>%s:</b> %s</p>\n" % [WG._hs("exm_topics", lang), WG._esc(_eps_line(ex, lang))]
	return h


static func _foot(lang: String) -> String:
	return "<footer>%s<br>%s</footer>\n</body></html>\n" % [WG._hs("exm_notice", lang), WG._hs("exm_credits", lang)]


## The student paper (no answers anywhere in it).
static func html_paper(ex: Dictionary, lang: String = "vi") -> String:
	var h := _head(ex, lang, false)
	var n := 0
	for t in _types_in(ex):
		h += "<section id=\"sec_%s\"><h2>%s</h2>\n<p class=\"note\">%s</p>\n" % [t, WG._hs("exm_sec_" + t, lang), WG._hs("exm_how_" + t, lang)]
		for q in ex["qs"]:
			if q["type"] != t:
				continue
			n += 1
			match t:
				"mc":
					h += "<div class=\"q\"><b>%d.</b> %s\n<ol>\n" % [n, WG._h(q["q"], lang)]
					for c in q["choices"]:
						h += "<li>%s</li>\n" % WG._h(c, lang)
					h += "</ol></div>\n"
				"tf":
					h += "<div class=\"q\"><b>%d.</b> %s\n<div class=\"tfo\">( ) %s &nbsp;&nbsp;&nbsp; ( ) %s</div></div>\n" % [
						n, WG._h(q["q"], lang), WG._hs("exm_true", lang), WG._hs("exm_false", lang)]
				"year":
					h += "<div class=\"q\"><b>%d.</b> %s: <b>%s</b><br><span class=\"ans\"></span></div>\n" % [
						n, WG._hs("exm_year_q", lang), WG._h(q["q"], lang)]
		h += "</section>\n"
	return h + _foot(lang)


## The answer key with the source of every answer.
static func html_key(ex: Dictionary, lang: String = "vi") -> String:
	var h := _head(ex, lang, true)
	var n := 0
	for t in _types_in(ex):
		h += "<section id=\"key_%s\"><h2>%s</h2>\n" % [t, WG._hs("exm_sec_" + t, lang)]
		for q in ex["qs"]:
			if q["type"] != t:
				continue
			n += 1
			var ans: String
			match t:
				"mc": ans = "%s. %s" % [LETTERS[int(q["answer_idx"])], WG._h(q["answer"], lang)]
				"tf": ans = WG._hs("exm_true" if q["truth"] else "exm_false", lang)
				_: ans = WG._h(q["answer"], lang)
			h += "<div class=\"keyrow\"><b>%d.</b> <span class=\"ok\">%s</span>\n" % [n, ans]
			if not _empty(q["explain"]):
				h += "<br><span class=\"note\">%s: %s</span>\n" % [WG._hs("exm_why", lang), WG._h(q["explain"], lang)]
			if q.has("from"):
				h += "<br><span class=\"note\">%s</span>\n" % WG._h(q["from"], lang)
			h += "<br><span class=\"note\">%s: %s</span></div>\n" % [WG._hs("exm_source", lang), WG._h(q["source"], lang)]
		h += "</section>\n"
	return h + _foot(lang)


static func _empty(d: Variant) -> bool:
	return d is String and d == ""


static func _answer_text(q: Dictionary, lang: String) -> String:
	match str(q["type"]):
		"mc":
			return "%s. %s" % [LETTERS[int(q["answer_idx"])], WG._d(q["answer"], lang)]
		"tf":
			return _s("exm_true" if q["truth"] else "exm_false", lang)
	return WG._d(q["answer"], lang)


## One plain-text file: the paper, then the key after a ===== line.
static func text(ex: Dictionary, lang: String = "vi") -> String:
	var t := _s("exm_doc_title", lang).to_upper() + "\n" + _ver_line(ex, lang) + "\n" + _s("exm_name_line", lang) + "\n"
	t += _score_line((ex["qs"] as Array).size(), lang) + "\n" + _s("exm_topics", lang) + ": " + _eps_line(ex, lang) + "\n"
	var n := 0
	for ty in _types_in(ex):
		t += "\n" + _s("exm_sec_" + ty, lang) + "\n" + _s("exm_how_" + ty, lang) + "\n"
		for q in ex["qs"]:
			if q["type"] != ty:
				continue
			n += 1
			if ty == "year":
				t += "\n%d. %s: %s\n   ________________________\n" % [n, _s("exm_year_q", lang), WG._d(q["q"], lang)]
				continue
			t += "\n%d. %s\n" % [n, WG._d(q["q"], lang)]
			if ty == "mc":
				var cs: Array = q["choices"]
				for j in cs.size():
					t += "   %s. %s\n" % [LETTERS[j], WG._d(cs[j], lang)]
			else:
				t += "   ( ) %s    ( ) %s\n" % [_s("exm_true", lang), _s("exm_false", lang)]
	t += "\n=====\n" + _s("exm_key_title", lang) + "\n"
	n = 0
	for q in ex["qs"]:
		n += 1
		t += "%d. %s\n" % [n, _answer_text(q, lang)]
		if not _empty(q["explain"]):
			t += "   %s: %s\n" % [_s("exm_why", lang), WG._d(q["explain"], lang)]
		if q.has("from"):
			t += "   %s\n" % WG._d(q["from"], lang)
		t += "   %s: %s\n" % [_s("exm_source", lang), WG._d(q["source"], lang)]
	t += "\n-----\n" + _s("exm_notice", lang) + "\n" + _s("exm_credits", lang) + "\n"
	return t


## Writes the three files for one generated test and returns a status message.
static func deliver_all(ex: Dictionary, lang: String) -> String:
	var v := str(ex["ver"])
	var m := WG.deliver("exam_%s.html" % v, html_paper(ex, lang), "text/html")
	m += "\n" + WG.deliver("exam_%s_key.html" % v, html_key(ex, lang), "text/html")
	m += "\n" + WG.deliver("exam_%s.txt" % v, text(ex, lang), "text/plain")
	return m
