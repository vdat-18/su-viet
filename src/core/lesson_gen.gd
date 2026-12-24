extends RefCounted
## Teacher lesson-plan generator: a 45-minute plan for one episode (roadmap: teacher tools). Pure static
## functions, no scene needed, testable headless:
##   const LG = preload("res://src/core/lesson_gen.gd")
##   var p: Dictionary = LG.plan(ep_id, "45")
##   var html: String = LG.html(ep_id, {"lang": "vi", "grade": "45"})
##   var txt: String = LG.text(ep_id, opts)
## opts: lang ("vi" | "en" | "both"), grade ("" any, "45" = grades 4-5, "69" = grades 6-9).
## Every fact comes from the episode JSON (Sử Ký cards, recap, intro/outro story, quiz). The only text added
## here is generic teaching wording (src/data/ui/lesson.json). The same input always gives the same output.
## The plan is always flagged AI-drafted / needs teacher review. Nothing here reads or writes the save.

const GRADES: Array[String] = ["", "45", "69"]
## Minutes: warm-up 5 + story 10 + game 15 + discussion 10 + exit ticket 5 = 45.
const MINUTES := {"warm": 5, "story": 10, "game": 15, "discuss": 10, "exit": 5}
const GAME_STEPS := [["timeline", "timeline_title", "lsn_step_play", 8], ["factcheck", "fc_title", "lsn_step_fc", 4], ["classquiz", "cq_title", "lsn_step_cq", 3]]
const LETTERS := "ABCDEFGHIJ"
const CSS := "@page{size:A4;margin:18mm 16mm}*{box-sizing:border-box}body{font-family:Georgia,'Times New Roman',serif;font-size:12pt;line-height:1.45;color:#111;background:#fff;max-width:182mm;margin:0 auto;padding:8mm}h1{font-size:20pt;margin:0 0 4pt;color:#7a1f10}h2{font-size:15pt;border-bottom:2px solid #7a1f10;padding-bottom:2pt;margin:16pt 0 6pt}h3{font-size:13pt;margin:10pt 0 3pt}.review{border:2px solid #7a1f10;padding:6pt 8pt;margin:6pt 0 10pt;font-weight:bold}.name{margin:6pt 0 10pt}.q{margin:8pt 0;page-break-inside:avoid}.q ol{list-style-type:upper-alpha;margin:3pt 0 0;padding-left:26pt}.tag{font-size:10pt;border:1px solid #555;border-radius:3pt;padding:0 4pt;margin-left:4pt;white-space:nowrap}.note{font-size:10pt;color:#444}.min{font-size:11pt;color:#7a1f10;white-space:nowrap}.route{font-family:Consolas,monospace;font-size:10pt;border:1px solid #555;border-radius:3pt;padding:0 4pt}table{border-collapse:collapse;width:100%}td,th{border:1px solid #888;padding:3pt 6pt;text-align:left}.story p{margin:5pt 0}.key,.exit{page-break-before:always}footer{margin-top:18pt;border-top:1px solid #888;padding-top:4pt;font-size:9pt;color:#333}@media print{body{padding:0;max-width:none}}"


static func default_opts() -> Dictionary:
	return {"lang": "vi", "grade": ""}


# ---------------------------------------------------------------- text helpers

static func _entry(key: String) -> Dictionary:
	var e: Variant = Loc._ui.get(key)
	return e if e is Dictionary else {"vi": key, "en": key}


static func _d(d: Variant, lang: String) -> String:
	if d is Dictionary:
		if lang == "both":
			var v := str(d.get("vi", ""))
			var n := str(d.get("en", ""))
			return v if n == "" or n == v else v + " / " + n
		return str(d.get(lang, d.get("vi", "")))
	return str(d)


static func _s(key: String, lang: String) -> String:
	return _d(_entry(key), lang)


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
	return _h(_entry(key), lang)


## Fill the %s slots of a ui string, per language. Args are {vi,en} dictionaries or plain strings.
static func _fmt(key: String, args: Array) -> Dictionary:
	var e := _entry(key)
	var out := {}
	for l in ["vi", "en"]:
		var a: Array = []
		for x in args:
			a.append(str(x.get(l, x.get("vi", ""))) if x is Dictionary else str(x))
		out[l] = str(e.get(l, e.get("vi", ""))) % a
	return out


static func _first_sentence(s: String) -> String:
	var i := s.find(". ")
	return s if i < 0 else s.substr(0, i + 1)


static func _kind_key(kind: String) -> String:
	return "kind_" + kind if ["true", "legend", "fiction"].has(kind) else "kind_true"


static func _merged(opts: Dictionary) -> Dictionary:
	var o := default_opts()
	o.merge(opts, true)
	if not GRADES.has(str(o["grade"])):
		o["grade"] = ""
	return o


# ---------------------------------------------------------------- the plan (deterministic)

## Everything the printed plan contains, as data. Empty dictionary for an unknown episode.
static func plan(ep_id: String, grade: String = "") -> Dictionary:
	var ep: Dictionary = Data.episode(ep_id)
	if ep.is_empty():
		return {}
	var young := grade == "45"
	var cards: Array = ep.get("codex", [])
	var quiz: Array = ep.get("quiz", [])
	# goals: Sử Ký cards that are history or legend (fiction cards are never a learning goal)
	var goals: Array = []
	for c in cards:
		if str(c.get("kind", "true")) != "fiction" and goals.size() < (3 if young else 5):
			goals.append(c)
	# story: intro + outro pages; the short version keeps the first 3 and the last 2 pages
	var pages: Array = (ep.get("intro", []) as Array) + (ep.get("outro", []) as Array)
	var short := false
	if young and pages.size() > 5:
		# the companion's goodbye (made up, last) must not push a history page out of the short version
		while pages.size() > 5 and str((pages.back() as Dictionary).get("kind", "")) == "fiction":
			pages.pop_back()
		if pages.size() > 5:
			pages = pages.slice(0, 3) + pages.slice(pages.size() - 2)
			short = true
	var story: Array = []
	for pg in pages:
		story.append(pg.get("text", {}))
	# quiz bank: warm-up = first question; exit ticket = 3 others (4-5: the next ones, else the last ones)
	var warm: Dictionary = quiz[0] if not quiz.is_empty() else {}
	var rest: Array = quiz.slice(1)
	var exit_q: Array = rest.slice(0, 3) if young else rest.slice(maxi(0, rest.size() - 3))
	# game activity: exact in-game routes
	var steps: Array = []
	for g in GAME_STEPS:
		var title_key: String = g[1]
		var arg: Variant = _entry(title_key) if g[0] != "timeline" else ep.get("title", {})
		steps.append({"route": g[0], "mins": g[3], "text": _fmt(str(g[2]), [arg]), "screen": _entry(title_key)})
	# discussion: three questions built from the data
	var discuss: Array = []
	var hints: Array = []
	var recap: Array = ep.get("recap", [])
	discuss.append(_fmt("lsn_dq_retell", [recap[0] if not recap.is_empty() else ep.get("blurb", {})]))
	hints.append({"label": "lsn_hint_recap", "texts": recap})
	var pick: Dictionary = {}
	for kind in ["fiction", "legend"]:
		if pick.is_empty():
			for c in cards:
				if str(c.get("kind", "")) == kind:
					pick = c
					break
	if pick.is_empty() and not cards.is_empty():
		pick = cards[0]
	if not pick.is_empty():
		var k := str(pick.get("kind", "true"))
		if k == "fiction":
			discuss.append(_fmt("lsn_dq_fiction", [pick.get("title", {})]))
		elif k == "legend":
			discuss.append(_fmt("lsn_dq_legend", [pick.get("title", {})]))
		else:
			discuss.append(_fmt("lsn_dq_source", [pick.get("title", {}), str(pick.get("source", ""))]))
		hints.append({"label": "lsn_hint_card", "texts": [pick.get("body", {})]})
	discuss.append(_fmt("lsn_dq_obj", [ep.get("objective", ep.get("title", {}))]))
	hints.append({"label": "lsn_hint_blurb", "texts": [ep.get("blurb", {})]})
	# sources: the cards used in the goals and the discussion, in card order, no repeats
	var used := {}
	for c in goals:
		used[str(c.get("id", ""))] = true
	if not pick.is_empty():
		used[str(pick.get("id", ""))] = true
	var sources: Array = []
	for c in cards:
		if used.has(str(c.get("id", ""))):
			sources.append({"title": c.get("title", {}), "source": str(c.get("source", "")), "kind": str(c.get("kind", "true"))})
	return {"ep": ep, "grade": grade, "goals": goals, "story": story, "story_short": short, "warm": warm,
		"exit": exit_q, "steps": steps, "discuss": discuss, "hints": hints, "sources": sources}


static func grade_label_key(grade: String) -> String:
	return "lsn_grade_" + grade if grade != "" else "lsn_grade_any"


# ---------------------------------------------------------------- HTML

static func _q_html(q: Dictionary, n: int, lang: String) -> String:
	var h := "<div class=\"q\"><b>%d.</b> %s\n<ol>\n" % [n, _h(q.get("q", ""), lang)]
	for c in q.get("choices", []):
		h += "<li>%s</li>\n" % _h(c, lang)
	return h + "</ol></div>\n"


static func _answer_html(q: Dictionary, lang: String) -> String:
	var a := int(q.get("answer", 0))
	var ch: Array = q.get("choices", [])
	return "<b>%s</b>. %s<br><span class=\"note\">%s: %s<br>%s: %s</span>" % [LETTERS[a], _h(ch[a] if a < ch.size() else "", lang),
		_hs("lsn_why", lang), _h(q.get("explain", ""), lang), _hs("lsn_key_qid", lang), _esc(str(q.get("id", "")))]


static func html(ep_id: String, opts: Dictionary = {}) -> String:
	var o := _merged(opts)
	var lang := str(o["lang"])
	var p := plan(ep_id, str(o["grade"]))
	if p.is_empty():
		return ""
	var ep: Dictionary = p["ep"]
	var mins: String = _s("lsn_minutes", lang)
	var h := "<!DOCTYPE html>\n<html lang=\"%s\"><head><meta charset=\"utf-8\"><title>%s</title><style>%s</style></head><body>\n" % [
		"en" if lang == "en" else "vi", _esc(_s("lsn_doc_title", lang)), CSS]
	h += "<h1>%s</h1>\n<p class=\"review\">%s</p>\n<p class=\"name\">%s</p>\n" % [_hs("lsn_doc_title", lang), _hs("lsn_notice", lang), _hs("lsn_class_line", lang)]
	h += "<p><b>%s:</b> %s - %s<br><b>%s:</b> %s<br><b>%s:</b> %s</p>\n" % [
		_hs("lsn_episode", lang), _esc(_d(ep.get("year", ""), lang)), _esc(_d(ep.get("title", ""), lang)),
		_hs("lsn_era", lang), _esc(_d(ep.get("era", ""), lang)), _hs("lsn_for_grade", lang), _hs(grade_label_key(str(p["grade"])), lang)]
	h += "<table><tr><th>%s</th><th>%s</th></tr>\n" % [_hs("lsn_timeline", lang), mins]
	for sec in ["warm", "story", "game", "discuss", "exit"]:
		h += "<tr><td>%s</td><td>%d</td></tr>\n" % [_hs("lsn_h_" + sec, lang), int(MINUTES[sec])]
	h += "</table>\n"
	# goals
	h += "<section id=\"goals\"><h2>%s</h2>\n<p>%s</p>\n<ul>\n" % [_hs("lsn_h_goals", lang), _hs("lsn_goals_how", lang)]
	for c in p["goals"]:
		var kind := str(c.get("kind", "true"))
		h += "<li><b>%s</b>%s<br>%s</li>\n" % [_esc(_d(c.get("title", ""), lang)), " <span class=\"tag\">%s</span>" % _hs(_kind_key(kind), lang) if kind != "true" else "",
			_esc(_first_sentence(_d(c.get("body", ""), "vi" if lang == "both" else lang)))]
	if (p["goals"] as Array).is_empty():
		h += "<li>%s</li>\n" % _hs("lsn_none", lang)
	h += "</ul>\n</section>\n"
	# warm-up
	h += "<section id=\"warmup\"><h2>%s <span class=\"min\">(%d %s)</span></h2>\n<p class=\"note\">%s</p>\n" % [_hs("lsn_h_warm", lang), int(MINUTES["warm"]), _esc(mins), _hs("lsn_warm_how", lang)]
	if not (p["warm"] as Dictionary).is_empty():
		h += _q_html(p["warm"], 1, lang)
	h += "</section>\n"
	# story
	h += "<section id=\"story\" class=\"story\"><h2>%s <span class=\"min\">(%d %s)</span></h2>\n<p class=\"note\">%s%s</p>\n" % [
		_hs("lsn_h_story", lang), int(MINUTES["story"]), _esc(mins), _hs("lsn_story_how", lang), " " + _hs("lsn_story_short", lang) if bool(p["story_short"]) else ""]
	for t in p["story"]:
		h += "<p>%s</p>\n" % _h(t, lang)
	h += "</section>\n"
	# game activity
	h += "<section id=\"game\"><h2>%s <span class=\"min\">(%d %s)</span></h2>\n<p>%s</p>\n<ol>\n" % [_hs("lsn_h_game", lang), int(MINUTES["game"]), _esc(mins), _hs("lsn_game_how", lang)]
	for st in p["steps"]:
		h += "<li>%s <span class=\"min\">(%d %s)</span> <span class=\"route\">%s: %s</span></li>\n" % [_h(st["text"], lang), int(st["mins"]), _esc(mins), _hs("lsn_route", lang), _esc(str(st["route"]))]
	h += "</ol>\n</section>\n"
	# discussion
	h += "<section id=\"discuss\"><h2>%s <span class=\"min\">(%d %s)</span></h2>\n<p>%s</p>\n<ol>\n" % [_hs("lsn_h_discuss", lang), int(MINUTES["discuss"]), _esc(mins), _hs("lsn_discuss_how", lang)]
	for d in p["discuss"]:
		h += "<li>%s</li>\n" % _h(d, lang)
	h += "</ol>\n</section>\n"
	# exit ticket
	h += "<section id=\"exit\" class=\"exit\"><h2>%s <span class=\"min\">(%d %s)</span></h2>\n<p class=\"name\">%s</p>\n<p class=\"note\">%s</p>\n" % [
		_hs("lsn_h_exit", lang), int(MINUTES["exit"]), _esc(mins), _hs("lsn_name_line", lang), _hs("lsn_exit_how", lang)]
	for i in (p["exit"] as Array).size():
		h += _q_html(p["exit"][i], i + 1, lang)
	h += "</section>\n"
	# key
	h += "<section id=\"key\" class=\"key\"><h2>%s</h2>\n<p class=\"review\">%s</p>\n" % [_hs("lsn_h_key", lang), _hs("lsn_notice", lang)]
	if not (p["warm"] as Dictionary).is_empty():
		h += "<h3>%s</h3>\n<p>%s</p>\n" % [_hs("lsn_key_warm", lang), _answer_html(p["warm"], lang)]
	h += "<h3>%s</h3>\n<ol>\n" % _hs("lsn_key_exit", lang)
	for q in p["exit"]:
		h += "<li>%s</li>\n" % _answer_html(q, lang)
	h += "</ol>\n<h3>%s</h3>\n<ol>\n" % _hs("lsn_key_discuss", lang)
	for hint in p["hints"]:
		h += "<li><b>%s</b><ul>\n" % _hs(str(hint["label"]), lang)
		for t in hint["texts"]:
			h += "<li>%s</li>\n" % _h(t, lang)
		h += "</ul></li>\n"
	h += "</ol>\n<h3>%s</h3>\n<ul>\n" % _hs("lsn_key_sources", lang)
	for s in p["sources"]:
		h += "<li><b>%s</b> [%s]: %s</li>\n" % [_esc(_d(s["title"], lang)), _hs(_kind_key(str(s["kind"])), lang), _esc(str(s["source"]))]
	h += "</ul>\n</section>\n"
	h += "<footer>%s<br>%s</footer>\n</body></html>\n" % [_hs("lsn_notice", lang), _hs("lsn_credits", lang)]
	return h


# ---------------------------------------------------------------- plain text

static func _q_text(q: Dictionary, n: int, lang: String) -> String:
	var t := "\n%d. %s\n" % [n, _d(q.get("q", ""), lang)]
	var cs: Array = q.get("choices", [])
	for j in cs.size():
		t += "   %s. %s\n" % [LETTERS[j], _d(cs[j], lang)]
	return t


static func _answer_text(q: Dictionary, lang: String) -> String:
	var a := int(q.get("answer", 0))
	var cs: Array = q.get("choices", [])
	return "%s. %s (%s: %s) [%s]" % [LETTERS[a], _d(cs[a] if a < cs.size() else "", lang), _s("lsn_why", lang), _d(q.get("explain", ""), lang), str(q.get("id", ""))]


static func text(ep_id: String, opts: Dictionary = {}) -> String:
	var o := _merged(opts)
	var lang := str(o["lang"])
	var p := plan(ep_id, str(o["grade"]))
	if p.is_empty():
		return ""
	var ep: Dictionary = p["ep"]
	var mins := _s("lsn_minutes", lang)
	var t := _s("lsn_doc_title", lang).to_upper() + "\n*** " + _s("lsn_notice", lang) + " ***\n" + _s("lsn_class_line", lang) + "\n\n"
	t += "%s: %s - %s\n%s: %s\n%s: %s\n\n" % [_s("lsn_episode", lang), _d(ep.get("year", ""), lang), _d(ep.get("title", ""), lang),
		_s("lsn_era", lang), _d(ep.get("era", ""), lang), _s("lsn_for_grade", lang), _s(grade_label_key(str(p["grade"])), lang)]
	t += _s("lsn_timeline", lang) + "\n"
	for sec in ["warm", "story", "game", "discuss", "exit"]:
		t += "- %s: %d %s\n" % [_s("lsn_h_" + sec, lang), int(MINUTES[sec]), mins]
	t += "\n== " + _s("lsn_h_goals", lang) + "\n" + _s("lsn_goals_how", lang) + "\n"
	for c in p["goals"]:
		var kind := str(c.get("kind", "true"))
		t += "- %s%s: %s\n" % [_d(c.get("title", ""), lang), " [" + _s(_kind_key(kind), lang) + "]" if kind != "true" else "",
			_first_sentence(_d(c.get("body", ""), "vi" if lang == "both" else lang))]
	t += "\n== %s (%d %s)\n%s\n" % [_s("lsn_h_warm", lang), int(MINUTES["warm"]), mins, _s("lsn_warm_how", lang)]
	if not (p["warm"] as Dictionary).is_empty():
		t += _q_text(p["warm"], 1, lang)
	t += "\n== %s (%d %s)\n%s\n" % [_s("lsn_h_story", lang), int(MINUTES["story"]), mins, _s("lsn_story_how", lang)]
	if bool(p["story_short"]):
		t += _s("lsn_story_short", lang) + "\n"
	for s in p["story"]:
		t += "\n" + _d(s, lang) + "\n"
	t += "\n== %s (%d %s)\n%s\n" % [_s("lsn_h_game", lang), int(MINUTES["game"]), mins, _s("lsn_game_how", lang)]
	var i := 1
	for st in p["steps"]:
		t += "%d. %s (%d %s) [%s: %s]\n" % [i, _d(st["text"], lang), int(st["mins"]), mins, _s("lsn_route", lang), str(st["route"])]
		i += 1
	t += "\n== %s (%d %s)\n%s\n" % [_s("lsn_h_discuss", lang), int(MINUTES["discuss"]), mins, _s("lsn_discuss_how", lang)]
	i = 1
	for d in p["discuss"]:
		t += "%d. %s\n" % [i, _d(d, lang)]
		i += 1
	t += "\n== %s (%d %s)\n%s\n%s\n" % [_s("lsn_h_exit", lang), int(MINUTES["exit"]), mins, _s("lsn_name_line", lang), _s("lsn_exit_how", lang)]
	for j in (p["exit"] as Array).size():
		t += _q_text(p["exit"][j], j + 1, lang)
	t += "\n=====\n" + _s("lsn_h_key", lang) + "\n"
	if not (p["warm"] as Dictionary).is_empty():
		t += "%s: %s\n" % [_s("lsn_key_warm", lang), _answer_text(p["warm"], lang)]
	t += _s("lsn_key_exit", lang) + "\n"
	for j in (p["exit"] as Array).size():
		t += "%d. %s\n" % [j + 1, _answer_text(p["exit"][j], lang)]
	t += _s("lsn_key_discuss", lang) + "\n"
	for hint in p["hints"]:
		t += "* " + _s(str(hint["label"]), lang) + "\n"
		for x in hint["texts"]:
			t += "  - " + _d(x, lang) + "\n"
	t += _s("lsn_key_sources", lang) + "\n"
	for s in p["sources"]:
		t += "- %s [%s]: %s\n" % [_d(s["title"], lang), _s(_kind_key(str(s["kind"])), lang), str(s["source"])]
	t += "\n-----\n" + _s("lsn_notice", lang) + "\n" + _s("lsn_credits", lang) + "\n"
	return t


# ---------------------------------------------------------------- output

## Desktop: write to user:// and return the real path. Web: browser download.
static func deliver(file_name: String, content: String, mime: String) -> String:
	var bytes := content.to_utf8_buffer()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(bytes, file_name, mime)
		return Loc.t("lsn_downloaded") + ": " + file_name
	var f := FileAccess.open("user://" + file_name, FileAccess.WRITE)
	if f == null:
		return "! user://" + file_name
	f.store_buffer(bytes)
	return Loc.t("lsn_saved") + ": " + ProjectSettings.globalize_path("user://" + file_name)
