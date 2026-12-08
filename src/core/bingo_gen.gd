extends RefCounted
## Class bingo generator. Pure static functions, testable headless:
##   const BG = preload("res://src/core/bingo_gen.gd")
##   var pool: Array = BG.pool(["ep21_quangtrung1789", ...])
##   var card: Array = BG.card(pool, seed, 3)        # 25 cells, index 12 is the free centre (-1)
##   var order: Array = BG.call_order(pool, seed)    # pool indices in calling order
##   var lines: int = BG.check(card, called_set)     # complete rows/cols/diagonals
## Items come only from data: people.json (event -> name), places.json (clue -> name),
## today.json (event title -> year). Each item keeps its true / legend / fiction label. Nothing is invented.

const WG := preload("res://src/core/worksheet_gen.gd")
const CELLS := 25
const FREE := 12
const NEED := 24
const CSS := "@page{size:A4;margin:14mm 12mm}*{box-sizing:border-box}body{font-family:Georgia,'Times New Roman',serif;font-size:11pt;color:#111;background:#fff;margin:0 auto;max-width:186mm}h1{font-size:18pt;margin:0 0 2pt;color:#7a1f10}h2{font-size:14pt;border-bottom:2px solid #7a1f10;margin:12pt 0 6pt}.card{page-break-after:always;page-break-inside:avoid;margin-bottom:10mm}.meta{margin:2pt 0 6pt}table.grid{border-collapse:collapse;width:100%;table-layout:fixed}table.grid td{border:2px solid #222;height:32mm;text-align:center;vertical-align:middle;padding:3pt;font-size:11pt;word-wrap:break-word}td.free{background:#f3e3b0;font-weight:bold}.tag{display:block;font-size:8pt;color:#444;margin-top:3pt}table.key{border-collapse:collapse;width:100%}table.key td,table.key th{border:1px solid #888;padding:3pt;font-size:10pt;text-align:left;vertical-align:top}.note{font-size:10pt;color:#444}footer{margin-top:14pt;border-top:1px solid #888;padding-top:4pt;font-size:9pt;color:#333}@media print{body{max-width:none}}"


static func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func _card_kind(card_id: String) -> String:
	var c: Variant = Data.codex.get(card_id)
	if c is Dictionary:
		var k := str(c.get("kind", "true"))
		if ["true", "legend", "fiction"].has(k):
			return k
	return "true"


## Weakest label among the cards an item is based on (fiction > legend > true), so a legend never shows as true.
static func _kind_of(cards: Array) -> String:
	var out := "true"
	for cid in cards:
		var k := _card_kind(str(cid))
		if k == "fiction" or (k == "legend" and out == "true"):
			out = k
	return out


static func _year_text(y: int) -> Dictionary:
	if y < 0:
		return {"vi": "%d TCN" % -y, "en": "%d BCE" % -y}
	return {"vi": str(y), "en": str(y)}


## All bingo items for the chosen episodes, in a fixed order. Answers are unique (first item wins).
## Item: {"id", "type": "year"|"person"|"place", "clue": {vi,en}, "answer": {vi,en}, "kind", "episode"}
static func pool(ids: Array) -> Array:
	var out: Array = []
	var seen := {}
	var want := {}
	for id in ids:
		want[str(id)] = true
	var pd: Variant = _read("res://src/data/people.json")
	if pd is Dictionary:
		for p in pd.get("people", []):
			if not want.has(str(p.get("episode", ""))) or not (p.get("event") is Dictionary) or not (p.get("name") is Dictionary):
				continue
			var cards: Array = (p.get("cards", []) as Array).duplicate()
			var ln: Variant = p.get("line")
			if ln is Dictionary and str(ln.get("card", "")) != "":
				cards.append(str(ln["card"]))
			var k := _kind_of(cards)
			if bool(p.get("uncertain", false)) and k == "true":
				k = "legend"
			_add(out, seen, {"id": "p_" + str(p["id"]), "type": "person", "clue": p["event"], "answer": p["name"], "kind": k, "episode": str(p["episode"])})
	var ld: Variant = _read("res://src/data/places.json")
	if ld is Dictionary:
		for pl in ld.get("places", []):
			var eps: Array = pl.get("episodes", [])
			var hit := ""
			for e in eps:
				if want.has(str(e)):
					hit = str(e)
					break
			if hit == "" or not (pl.get("clue") is Dictionary) or not (pl.get("name") is Dictionary):
				continue
			var k2 := _kind_of(pl.get("cards", []))
			if bool(pl.get("uncertain", false)) and k2 == "true":
				k2 = "legend"
			_add(out, seen, {"id": "l_" + str(pl["id"]), "type": "place", "clue": pl["clue"], "answer": pl["name"], "kind": k2, "episode": hit})
	var td: Variant = _read("res://src/data/today.json")
	if td is Dictionary:
		for ev in td.get("events", []):
			if not want.has(str(ev.get("episode", ""))) or not (ev.get("title") is Dictionary) or ev.get("y") == null:
				continue
			var k3 := str(ev.get("kind", "true"))
			if not ["true", "legend", "fiction"].has(k3):
				k3 = "true"
			_add(out, seen, {"id": "y_" + str(ev.get("id", "")), "type": "year", "clue": ev["title"], "answer": _year_text(int(ev["y"])), "kind": k3, "episode": str(ev["episode"])})
	return out


static func _add(out: Array, seen: Dictionary, it: Dictionary) -> void:
	var a := str((it["answer"] as Dictionary).get("vi", ""))
	if a == "" or seen.has(a):
		return
	seen[a] = true
	out.append(it)


static func _rng(seed_v: int, salt: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed_v, salt, "su_viet_bingo"])
	return r


static func _shuffled(n: int, r: RandomNumberGenerator) -> Array:
	var a: Array = range(n)
	for i in range(n - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
	return a


## Card number n (1-based) for this seed: 25 pool indices, FREE cell is -1. Empty if the pool is too small.
static func card(pl: Array, seed_v: int, n: int) -> Array:
	if pl.size() < NEED:
		return []
	var picks: Array = _shuffled(pl.size(), _rng(seed_v, n)).slice(0, NEED)
	var out: Array = picks.slice(0, FREE)
	out.append(-1)
	out.append_array(picks.slice(FREE, NEED))
	return out


## The order the teacher reads the clues (all pool indices).
static func call_order(pl: Array, seed_v: int) -> Array:
	return _shuffled(pl.size(), _rng(seed_v, 0))


static func _lines() -> Array:
	var out: Array = []
	for r in 5:
		out.append([r * 5, r * 5 + 1, r * 5 + 2, r * 5 + 3, r * 5 + 4])
	for c in 5:
		out.append([c, c + 5, c + 10, c + 15, c + 20])
	out.append([0, 6, 12, 18, 24])
	out.append([4, 8, 12, 16, 20])
	return out


## Number of complete lines (rows, columns, diagonals). called: {pool index: true}
static func check(cd: Array, called: Dictionary) -> int:
	if cd.size() != CELLS:
		return 0
	var n := 0
	for ln in _lines():
		var ok := true
		for i in ln:
			var v := int(cd[i])
			if v >= 0 and not called.has(v):
				ok = false
				break
		if ok:
			n += 1
	return n


## Cells of the card already called (free centre included), for showing a claim.
static func marked(cd: Array, called: Dictionary) -> int:
	var n := 0
	for v in cd:
		if int(v) < 0 or called.has(int(v)):
			n += 1
	return n


static func type_key(t: String) -> String:
	return "bg_type_" + t


# ---------------------------------------------------------------- HTML

static func html(ids: Array, seed_v: int, ncards: int, lang: String = "vi") -> String:
	var pl := pool(ids)
	var h := "<!DOCTYPE html>\n<html lang=\"%s\"><head><meta charset=\"utf-8\"><title>%s</title><style>%s</style></head><body>\n" % [
		"en" if lang == "en" else "vi", WG._esc(WG._s("bg_doc_title", lang)), CSS]
	if pl.size() < NEED:
		h += "<h1>%s</h1>\n<p>%s</p>\n</body></html>\n" % [WG._hs("bg_doc_title", lang), WG._hs("bg_need_more", lang)]
		return h
	for n in range(1, ncards + 1):
		var cd := card(pl, seed_v, n)
		h += "<div class=\"card\"><h1>%s</h1>\n<p class=\"meta\"><b>%s %d</b> &middot; %s %d &middot; %s</p>\n<table class=\"grid\">\n" % [
			WG._hs("bg_doc_title", lang), WG._hs("bg_card_no", lang), n, WG._hs("bg_seed", lang), seed_v, WG._hs("bg_name_line", lang)]
		for r in 5:
			h += "<tr>"
			for c in 5:
				var v := int(cd[r * 5 + c])
				if v < 0:
					h += "<td class=\"free\">%s</td>" % WG._hs("bg_free", lang)
				else:
					var it: Dictionary = pl[v]
					h += "<td>%s<span class=\"tag\">%s</span></td>" % [WG._h(it["answer"], lang), WG._esc(WG._s(WG._kind_key(str(it["kind"])), lang))]
			h += "</tr>\n"
		h += "</table>\n<p class=\"note\">%s</p></div>\n" % WG._hs("bg_card_how", lang)
	# teacher key: the calling order with clue, answer and label
	h += "<section id=\"key\"><h2>%s</h2>\n<p class=\"note\">%s %d</p>\n<table class=\"key\"><tr><th>#</th><th>%s</th><th>%s</th><th>%s</th></tr>\n" % [
		WG._hs("bg_key", lang), WG._hs("bg_seed", lang), seed_v, WG._hs("bg_clue", lang), WG._hs("bg_answer", lang), WG._hs("bg_label", lang)]
	var order := call_order(pl, seed_v)
	for i in order.size():
		var it2: Dictionary = pl[int(order[i])]
		h += "<tr><td>%d</td><td>%s</td><td><b>%s</b></td><td>%s</td></tr>\n" % [
			i + 1, WG._h(it2["clue"], lang), WG._h(it2["answer"], lang), WG._esc(WG._s(WG._kind_key(str(it2["kind"])), lang))]
	h += "</table></section>\n<footer>%s<br>%s</footer>\n</body></html>\n" % [WG._hs("ws_notice", lang), WG._hs("ws_credits", lang)]
	return h
