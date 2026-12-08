extends RefCounted
## Printable double-sided flashcards. Pure static functions, testable headless:
##   const FG = preload("res://src/core/flashcard_gen.gd")
##   var cards: Array = FG.cards(["ep01_hongbang"], {"lang": "vi", "kinds": ["codex", "terms", "quiz"]})
##   var html: String = FG.html(ids, opts)   # 8 cards per A4 page: fronts page, then backs page
##   var txt: String = FG.text(ids, opts)
## Card: {"front": String, "back": String, "label": String, "source": String, "type": String}.
## All facts come from episode JSON (codex, quiz) and glossary.json via worksheet_gen helpers. Nothing invented.

const WG := preload("res://src/core/worksheet_gen.gd")
const KINDS: Array[String] = ["codex", "terms", "quiz"]
const PER_PAGE := 8
const MAX_CARDS := 96
const CSS := "@page{size:A4;margin:10mm}*{box-sizing:border-box}body{font-family:Georgia,'Times New Roman',serif;color:#111;background:#fff;margin:0;padding:6mm}h1{font-size:16pt;margin:0 0 3pt;color:#7a1f10}.note{font-size:9.5pt;color:#444;margin:0 0 6pt}.sheet{width:190mm;page-break-after:always;break-after:page}.sheet:last-of-type{page-break-after:auto}.side{font-size:9pt;color:#555;margin:2pt 0}table.grid{border-collapse:collapse;table-layout:fixed;width:190mm}table.grid td{width:95mm;height:66mm;border:1px dashed #777;padding:5mm;vertical-align:middle;text-align:center;overflow:hidden}.front{font-size:14pt;font-weight:bold}.back{font-size:10.5pt;line-height:1.35}.tag{display:inline-block;font-size:8.5pt;border:1px solid #555;border-radius:3pt;padding:0 4pt;margin-top:4pt}.src{display:block;font-size:8pt;color:#444;margin-top:3pt}.num{display:block;font-size:8pt;color:#777;margin-bottom:3pt}footer{margin-top:8pt;font-size:8.5pt;color:#333}@media print{body{padding:0}.noprint{display:none}}"


static func default_opts() -> Dictionary:
	return {"lang": "vi", "kinds": KINDS.duplicate()}


static func _merged(opts: Dictionary) -> Dictionary:
	var o := default_opts()
	o.merge(opts, true)
	return o


static func _s(key: String, lang: String) -> String:
	return WG._s(key, lang)


static func _ep_name(ep: Dictionary, lang: String) -> String:
	return WG._title_line(ep, lang)


## Build the card list (deterministic, game order). Each field is already plain text in the chosen language.
static func cards(ids: Array, opts: Dictionary = {}) -> Array:
	var o := _merged(opts)
	var lang := str(o["lang"])
	var kinds: Array = o["kinds"]
	var eps: Array = WG._episodes(ids)
	var body_lang := "vi" if lang == "both" else lang
	var out: Array = []
	if kinds.has("codex"):
		for ep in eps:
			for c in ep.get("codex", []):
				var src := WG._d(c.get("source", ""), body_lang)
				out.append({"type": "codex",
					"front": WG._d(c.get("title", ""), lang),
					"back": WG._first_sentence(WG._d(c.get("body", ""), body_lang)),
					"label": _s(WG._kind_key(str(c.get("kind", "true"))), lang),
					"source": _ep_name(ep, lang) + ("" if src == "" else " - " + src)})
	if kinds.has("terms"):
		for t in WG.pick_terms(eps):
			out.append({"type": "terms",
				"front": "%s (%s)" % [str(t.get("vi", "")), str(t.get("en", ""))],
				"back": WG._d(t.get("def", ""), lang),
				"label": _s("fl_lbl_term", lang),
				"source": _s("fl_src_glossary", lang)})
	if kinds.has("quiz"):
		for ep in eps:
			for q in ep.get("quiz", []):
				var ch: Array = q.get("choices", [])
				var a := int(q.get("answer", 0))
				var ans := WG._d(ch[a], lang) if a >= 0 and a < ch.size() else ""
				var ex := WG._d(q.get("explain", ""), lang)
				out.append({"type": "quiz",
					"front": WG._d(q.get("q", ""), lang),
					"back": ans + ("" if ex == "" else "\n" + ex),
					"label": _s("fl_lbl_quiz", lang),
					"source": _ep_name(ep, lang)})
	if out.size() > MAX_CARDS:
		out = out.slice(0, MAX_CARDS)
	return out


static func _cell(inner: String) -> String:
	return "<td>%s</td>" % inner


static func _br(s: String) -> String:
	return WG._esc(s).replace("\n", "<br>")


## One table of 8 cells, 2 columns x 4 rows. mirror=true swaps columns so backs line up with fronts
## when the sheet is printed double-sided (flip on the long edge).
static func _grid(cells: Array, mirror: bool) -> String:
	var h := "<table class=\"grid\">\n"
	for r in PER_PAGE / 2:
		var a := str(cells[r * 2]) if r * 2 < cells.size() else "&nbsp;"
		var b := str(cells[r * 2 + 1]) if r * 2 + 1 < cells.size() else "&nbsp;"
		h += "<tr>" + (_cell(b) + _cell(a) if mirror else _cell(a) + _cell(b)) + "</tr>\n"
	return h + "</table>\n"


static func html(ids: Array, opts: Dictionary = {}) -> String:
	var o := _merged(opts)
	var lang := str(o["lang"])
	var cs := cards(ids, o)
	var h := "<!DOCTYPE html>\n<html lang=\"%s\"><head><meta charset=\"utf-8\"><title>%s</title><style>%s</style></head><body>\n" % [
		"en" if lang == "en" else "vi", WG._esc(_s("fl_doc_title", lang)), CSS]
	h += "<h1>%s</h1>\n<p class=\"note\">%s</p>\n" % [WG._esc(_s("fl_doc_title", lang)), WG._esc(_s("fl_print_how", lang))]
	if cs.is_empty():
		h += "<p>%s</p>\n" % WG._esc(_s("fl_none", lang))
	var i := 0
	while i < cs.size():
		var fronts: Array = []
		var backs: Array = []
		for k in range(i, mini(i + PER_PAGE, cs.size())):
			var c: Dictionary = cs[k]
			fronts.append("<span class=\"num\">%d</span><span class=\"front\">%s</span>" % [k + 1, _br(str(c["front"]))])
			backs.append("<span class=\"num\">%d</span><span class=\"back\">%s</span><br><span class=\"tag\">%s</span><span class=\"src\">%s</span>" % [
				k + 1, _br(str(c["back"])), WG._esc(str(c["label"])), WG._esc(str(c["source"]))])
		var pg := i / PER_PAGE + 1
		h += "<div class=\"sheet\"><p class=\"side\">%s %d - %s</p>\n%s</div>\n" % [WG._esc(_s("fl_page", lang)), pg, WG._esc(_s("fl_side_front", lang)), _grid(fronts, false)]
		h += "<div class=\"sheet\"><p class=\"side\">%s %d - %s</p>\n%s</div>\n" % [WG._esc(_s("fl_page", lang)), pg, WG._esc(_s("fl_side_back", lang)), _grid(backs, true)]
		i += PER_PAGE
	h += "<footer>%s<br>%s</footer>\n</body></html>\n" % [WG._esc(_s("ws_notice", lang)), WG._esc(_s("ws_credits", lang))]
	return h


static func text(ids: Array, opts: Dictionary = {}) -> String:
	var o := _merged(opts)
	var lang := str(o["lang"])
	var cs := cards(ids, o)
	var t := _s("fl_doc_title", lang).to_upper() + "\n\n"
	for k in cs.size():
		var c: Dictionary = cs[k]
		t += "%d. %s\n   -> %s\n   [%s] %s\n\n" % [k + 1, c["front"], str(c["back"]).replace("\n", "\n      "), c["label"], c["source"]]
	t += "-----\n" + _s("ws_notice", lang) + "\n" + _s("ws_credits", lang) + "\n"
	return t


static func deliver(file_name: String, content: String, mime: String) -> String:
	return WG.deliver(file_name, content, mime)
