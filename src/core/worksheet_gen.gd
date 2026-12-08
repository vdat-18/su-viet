extends RefCounted
## Printable worksheet generator (roadmap B4). Pure static functions, no scene needed, testable headless:
##   const WG = preload("res://src/core/worksheet_gen.gd")
##   var html: String = WG.html(["ep01_hongbang", "ep02_aduongvuong"], WG.default_opts())
##   var txt: String = WG.text(ids, opts)
## opts: lang ("vi" | "en" | "both"), nq (int), secs (Array of "summary","people","terms","quiz","order","key").
## All facts come from episode JSON (recap, codex, quiz) and glossary.json. Nothing is invented here.

const Glossary = preload("res://src/core/glossary.gd")
const SECTIONS: Array[String] = ["summary", "people", "terms", "quiz", "order", "key"]
const MAX_TERMS := 12
const MAX_ORDER := 6
const LETTERS := "ABCDEFGHIJ"
const CSS := "@page{size:A4;margin:18mm 16mm}*{box-sizing:border-box}body{font-family:Georgia,'Times New Roman',serif;font-size:12pt;line-height:1.45;color:#111;background:#fff;max-width:182mm;margin:0 auto;padding:8mm}h1{font-size:20pt;margin:0 0 4pt;color:#7a1f10}h2{font-size:15pt;border-bottom:2px solid #7a1f10;padding-bottom:2pt;margin:16pt 0 6pt}h3{font-size:13pt;margin:10pt 0 3pt}.name{margin:6pt 0 10pt}.q{margin:8pt 0;page-break-inside:avoid}.q ol{list-style-type:upper-alpha;margin:3pt 0 0;padding-left:26pt}.tag{font-size:10pt;border:1px solid #555;border-radius:3pt;padding:0 4pt;margin-left:4pt;white-space:nowrap}.note{font-size:10pt;color:#444}.blank{display:inline-block;min-width:60mm;border-bottom:1px solid #000}.key{page-break-before:always}footer{margin-top:18pt;border-top:1px solid #888;padding-top:4pt;font-size:9pt;color:#333}@media print{body{padding:0;max-width:none}}"


static func default_opts() -> Dictionary:
	return {"lang": "vi", "nq": 8, "secs": SECTIONS.duplicate()}


# ---------------------------------------------------------------- text helpers

static func _s(key: String, lang: String) -> String:
	var e: Variant = Loc._ui.get(key)
	if e is Dictionary:
		return _d(e, lang)
	return key


static func _d(d: Variant, lang: String) -> String:
	if d is Dictionary:
		if lang == "both":
			var v := str(d.get("vi", ""))
			var n := str(d.get("en", ""))
			return v if n == "" or n == v else v + " / " + n
		return str(d.get(lang, d.get("vi", "")))
	return str(d)


static func _esc(s: String) -> String:
	return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")


## HTML for a {vi,en} value: in "both" mode the English goes on a second, italic line.
static func _h(d: Variant, lang: String) -> String:
	if lang == "both" and d is Dictionary:
		var v := str(d.get("vi", ""))
		var n := str(d.get("en", ""))
		if n != "" and n != v:
			return _esc(v) + "<br><i>" + _esc(n) + "</i>"
		return _esc(v)
	return _esc(_d(d, lang))


static func _hs(key: String, lang: String) -> String:
	var e: Variant = Loc._ui.get(key)
	return _h(e, lang) if e is Dictionary else _esc(key)


static func _first_sentence(s: String) -> String:
	var i := s.find(". ")
	return s if i < 0 else s.substr(0, i + 1)


static func _kind_key(kind: String) -> String:
	return "kind_" + kind if ["true", "legend", "fiction"].has(kind) else "kind_true"


static func _title_line(ep: Dictionary, lang: String) -> String:
	return "%s - %s" % [_d(ep.get("year", ""), lang), _d(ep.get("title", ""), lang)]


static func _has(opts: Dictionary, sec: String) -> bool:
	return (opts.get("secs", SECTIONS) as Array).has(sec)


static func _merged(opts: Dictionary) -> Dictionary:
	var o := default_opts()
	o.merge(opts, true)
	return o


# ---------------------------------------------------------------- selection (deterministic)

static func _episodes(ids: Array) -> Array:
	var out: Array = []
	for ep in Data.episodes:  # keep game (time) order whatever order the ids came in
		if ids.has(str(ep["id"])):
			out.append(ep)
	return out


## Up to n questions, taken round-robin across episodes so every episode is covered.
static func pick_quiz(eps: Array, n: int) -> Array:
	var out: Array = []
	var i := 0
	var more := true
	while out.size() < n and more:
		more = false
		for ep in eps:
			var qs: Array = ep.get("quiz", [])
			if i < qs.size():
				more = true
				if out.size() < n:
					out.append(qs[i])
		i += 1
	return out


## Glossary terms that occur in the chosen episodes.
static func pick_terms(eps: Array) -> Array:
	var ids := {}
	for ep in eps:
		ids[str(ep["id"])] = true
	var out: Array = []
	for t in Glossary.sorted_terms():
		for o in Glossary.occurrences(str(t["id"])):
			if ids.has(str(o.get("episode", ""))):
				out.append(t)
				break
		if out.size() >= MAX_TERMS:
			break
	return out


## Ordering exercise: [{"ep": episode, "letter": "A"}] listed mixed up. Empty if fewer than 2 episodes.
static func order_items(eps: Array) -> Array:
	if eps.size() < 2:
		return []
	var mixed: Array = eps.slice(0, MAX_ORDER)
	mixed.reverse()
	if mixed.size() > 2:
		mixed.append(mixed.pop_front())
	var out: Array = []
	for i in mixed.size():
		out.append({"ep": mixed[i], "letter": LETTERS[i]})
	return out


## Letters in the true time order, e.g. "C, A, B".
static func order_answer(items: Array, eps: Array) -> String:
	var parts := PackedStringArray()
	for ep in eps.slice(0, MAX_ORDER):
		for it in items:
			if it["ep"] == ep:
				parts.append(str(it["letter"]))
	return ", ".join(parts)


# ---------------------------------------------------------------- HTML

static func html(ids: Array, opts: Dictionary = {}) -> String:
	var o := _merged(opts)
	var lang := str(o["lang"])
	var eps := _episodes(ids)
	var h := "<!DOCTYPE html>\n<html lang=\"%s\"><head><meta charset=\"utf-8\"><title>%s</title><style>%s</style></head><body>\n" % [
		"en" if lang == "en" else "vi", _esc(_s("ws_doc_title", lang)), CSS]
	h += "<h1>%s</h1>\n<p class=\"name\">%s</p>\n" % [_hs("ws_doc_title", lang), _hs("ws_name_line", lang)]
	var names := PackedStringArray()
	for ep in eps:
		names.append(_title_line(ep, lang))
	h += "<p><b>%s</b></p>\n" % _esc("; ".join(names))
	var quiz: Array = pick_quiz(eps, int(o["nq"])) if _has(o, "quiz") else []
	var order: Array = order_items(eps) if _has(o, "order") else []
	if _has(o, "summary"):
		h += "<section id=\"summary\"><h2>%s</h2>\n" % _hs("ws_h_summary", lang)
		for ep in eps:
			h += "<h3>%s</h3>\n<ul>\n" % _esc(_title_line(ep, lang))
			for r in ep.get("recap", []):
				h += "<li>%s</li>\n" % _h(r, lang)
			h += "</ul>\n"
		h += "</section>\n"
	if _has(o, "people"):
		h += "<section id=\"people\"><h2>%s</h2>\n<p class=\"note\">%s</p>\n" % [_hs("ws_h_people", lang), _hs("ws_people_how", lang)]
		for ep in eps:
			h += "<h3>%s</h3>\n<ul>\n" % _esc(_d(ep.get("title", ""), lang))
			for c in ep.get("codex", []):
				var kind := str(c.get("kind", "true"))
				h += "<li><b>%s</b> <span class=\"tag\">%s</span><br>%s</li>\n" % [
					_esc(_d(c.get("title", ""), lang)), _esc(_s(_kind_key(kind), lang)),
					_esc(_first_sentence(_d(c.get("body", ""), "vi" if lang == "both" else lang)))]
			h += "</ul>\n"
		h += "</section>\n"
	if _has(o, "terms"):
		h += "<section id=\"terms\"><h2>%s</h2>\n" % _hs("ws_h_terms", lang)
		var terms := pick_terms(eps)
		if terms.is_empty():
			h += "<p>%s</p>\n" % _hs("ws_no_terms", lang)
		else:
			h += "<ul>\n"
			for t in terms:
				h += "<li><b>%s</b> (%s): %s</li>\n" % [_esc(str(t["vi"])), _esc(str(t["en"])), _h(t.get("def", ""), lang)]
			h += "</ul>\n"
		h += "</section>\n"
	if not quiz.is_empty():
		h += "<section id=\"quiz\"><h2>%s</h2>\n<p class=\"note\">%s</p>\n" % [_hs("ws_h_quiz", lang), _hs("ws_quiz_how", lang)]
		for i in quiz.size():
			var q: Dictionary = quiz[i]
			h += "<div class=\"q\"><b>%d.</b> %s\n<ol>\n" % [i + 1, _h(q.get("q", ""), lang)]
			for c in q.get("choices", []):
				h += "<li>%s</li>\n" % _h(c, lang)
			h += "</ol></div>\n"
		h += "</section>\n"
	if not order.is_empty():
		h += "<section id=\"order\"><h2>%s</h2>\n<p>%s</p>\n<ul style=\"list-style:none;padding-left:0\">\n" % [_hs("ws_h_order", lang), _hs("ws_order_how", lang)]
		for it in order:
			h += "<li><b>%s.</b> %s</li>\n" % [it["letter"], _esc(_d(it["ep"].get("title", ""), lang))]
		h += "</ul>\n<p>%s <span class=\"blank\"></span></p>\n</section>\n" % _hs("ws_order_blank", lang)
	if _has(o, "key"):
		h += "<section id=\"key\" class=\"key\"><h2>%s</h2>\n" % _hs("ws_h_key", lang)
		if not quiz.is_empty():
			h += "<h3>%s</h3>\n<ol>\n" % _hs("ws_quiz_ans", lang)
			for q in quiz:
				var a := int(q.get("answer", 0))
				var ch: Array = q.get("choices", [])
				h += "<li><b>%s</b>. %s<br><span class=\"note\">%s: %s</span></li>\n" % [
					LETTERS[a], _h(ch[a] if a < ch.size() else "", lang), _hs("ws_why", lang), _h(q.get("explain", ""), lang)]
			h += "</ol>\n"
		if not order.is_empty():
			h += "<h3>%s</h3>\n<p>%s</p>\n<ol>\n" % [_hs("ws_order_ans", lang), _esc(order_answer(order, eps))]
			for ep in eps.slice(0, MAX_ORDER):
				h += "<li>%s</li>\n" % _esc(_title_line(ep, lang))
			h += "</ol>\n"
		h += "</section>\n"
	h += "<footer>%s<br>%s</footer>\n</body></html>\n" % [_hs("ws_notice", lang), _hs("ws_credits", lang)]
	return h


# ---------------------------------------------------------------- plain text

static func text(ids: Array, opts: Dictionary = {}) -> String:
	var o := _merged(opts)
	var lang := str(o["lang"])
	var eps := _episodes(ids)
	var t := _s("ws_doc_title", lang).to_upper() + "\n" + _s("ws_name_line", lang) + "\n\n"
	var quiz: Array = pick_quiz(eps, int(o["nq"])) if _has(o, "quiz") else []
	var order: Array = order_items(eps) if _has(o, "order") else []
	if _has(o, "summary"):
		t += _s("ws_h_summary", lang) + "\n"
		for ep in eps:
			t += "\n" + _title_line(ep, lang) + "\n"
			for r in ep.get("recap", []):
				t += "- " + _d(r, lang) + "\n"
		t += "\n"
	if _has(o, "people"):
		t += _s("ws_h_people", lang) + "\n"
		for ep in eps:
			for c in ep.get("codex", []):
				t += "- %s [%s]: %s\n" % [_d(c.get("title", ""), lang), _s(_kind_key(str(c.get("kind", "true"))), lang),
					_first_sentence(_d(c.get("body", ""), "vi" if lang == "both" else lang))]
		t += "\n"
	if _has(o, "terms"):
		t += _s("ws_h_terms", lang) + "\n"
		for g in pick_terms(eps):
			t += "- %s (%s): %s\n" % [g["vi"], g["en"], _d(g.get("def", ""), lang)]
		t += "\n"
	if not quiz.is_empty():
		t += _s("ws_h_quiz", lang) + "\n" + _s("ws_quiz_how", lang) + "\n"
		for i in quiz.size():
			t += "\n%d. %s\n" % [i + 1, _d(quiz[i].get("q", ""), lang)]
			var cs: Array = quiz[i].get("choices", [])
			for j in cs.size():
				t += "   %s. %s\n" % [LETTERS[j], _d(cs[j], lang)]
		t += "\n"
	if not order.is_empty():
		t += _s("ws_h_order", lang) + "\n" + _s("ws_order_how", lang) + "\n"
		for it in order:
			t += "%s. %s\n" % [it["letter"], _d(it["ep"].get("title", ""), lang)]
		t += _s("ws_order_blank", lang) + " ____________\n\n"
	if _has(o, "key"):
		t += "=====\n" + _s("ws_h_key", lang) + "\n"
		for i in quiz.size():
			var a := int(quiz[i].get("answer", 0))
			var cs2: Array = quiz[i].get("choices", [])
			t += "%d. %s. %s (%s: %s)\n" % [i + 1, LETTERS[a], _d(cs2[a] if a < cs2.size() else "", lang), _s("ws_why", lang), _d(quiz[i].get("explain", ""), lang)]
		if not order.is_empty():
			t += "%s: %s\n" % [_s("ws_order_ans", lang), order_answer(order, eps)]
		t += "\n"
	t += "-----\n" + _s("ws_notice", lang) + "\n" + _s("ws_credits", lang) + "\n"
	return t


# ---------------------------------------------------------------- output

## Desktop: write to user:// and return the real path. Web: browser download.
static func deliver(file_name: String, content: String, mime: String) -> String:
	var bytes := content.to_utf8_buffer()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, file_name, mime)
		return Loc.t("ws_downloaded") + ": " + file_name
	var f := FileAccess.open("user://" + file_name, FileAccess.WRITE)
	if f == null:
		return "! user://" + file_name
	f.store_buffer(bytes)
	return Loc.t("ws_saved") + ": " + ProjectSettings.globalize_path("user://" + file_name)
