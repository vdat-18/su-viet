extends RefCounted
## "Day ban Nhi" (teach the little pupil) core. Pure and deterministic: no nodes, no Save access.
##   const TL := preload("res://src/core/teach_logic.gd")
##   var lessons := TL.lessons()                 # one lesson per era (>= 2 usable people)
##   var g := TL.new_graph()                     # what the pupil has been taught: {person id: {slot: card id}}
##   TL.teach(g, lesson, "ngo_quyen", "ev:ngo_quyen")
##   var quiz := TL.make_quiz(lesson, 1)         # 5 questions, seeded
##   var r := TL.grade(g, quiz)                  # {score, results:[{ok, given, trace}]}
## No history content is created here. Every fact is read from existing data (people.json, places.json and the
## episode files); the pupil only "knows" what the child linked, so a wrong answer is traced to its edge.
##
## Knowledge graph: person - (event | place | year) - card. A card of kind K can only fill slot K of a person.
## A person without a verified place has two slots only. Cards: "ev:<person>" the person's event line, "pl:<place>" a place of the person's episode, "yr:<episode>" the
## period label of the episode. Cards of other people (and other eras) are the wrong-but-plausible distractors.
## A person with a disputed ("uncertain") entry is kept but flagged so the screen can label it.

const SLOTS: Array[String] = ["event", "place", "year"]
const QUIZ_N := 5
const MAX_PEOPLE := 3
const MIN_PEOPLE := 2
const OPTIONS := 4
const PEOPLE_PATH := "res://src/data/people.json"
const PLACES_PATH := "res://src/data/places.json"

## People whose only card-sharing place is about someone else (e.g. Thang Long for Duong Dinh Nghe, whose
## clue is the 1010 move of the capital), so the pupil is simply not asked about their place.
const PLACE_SKIP: Array[String] = ["duong_dinh_nghe", "ho_chi_minh"]

## People whose own dates the episode's period label does not match, so the pupil is not asked "when" for them
## (checked by hand against people.json): the label is the whole episode, e.g. Tran Thu Do (died 1264) under
## 1258-1285, Pham Ngu Lao (born about 1255) under 1258-1285, and the wide 19th-century labels.
const YEAR_SKIP: Array[String] = ["tran_thu_do", "pham_ngu_lao", "ham_nghi", "gia_long", "nguyen_tri_phuong",
	"phan_boi_chau", "phan_chau_trinh", "phan_dinh_phung", "dao_duy_tu", "nguyen_hoang"]
const YEAR_MAX_SPAN := 50

static var _cache: Array = []


## Lessons built from the shipped data (cached).
static func lessons() -> Array:
	if _cache.is_empty():
		var p: Variant = _read_json(PEOPLE_PATH)
		var pl: Variant = _read_json(PLACES_PATH)
		var people: Array = (p as Dictionary).get("people", []) if p is Dictionary else []
		var places: Array = (pl as Dictionary).get("places", []) if pl is Dictionary else []
		_cache = build_lessons(people, places, _episodes())
	return _cache


static func lesson_count() -> int:
	return lessons().size()


static func lesson_by_id(id: String) -> Dictionary:
	for l in lessons():
		if str(l["id"]) == id:
			return l
	return {}


static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


## Episodes in story order: the Data autoload when it is there, the files otherwise (tests / tools).
static func _episodes() -> Array:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		var d: Node = (loop as SceneTree).root.get_node_or_null("Data")
		if d != null and not (d.get("episodes") as Array).is_empty():
			return d.get("episodes")
	var out: Array = []
	var idx: Variant = _read_json("res://src/data/episodes/index.json")
	if idx is Array:
		for id in idx:
			var e: Variant = _read_json("res://src/data/episodes/%s.json" % id)
			if e is Dictionary:
				out.append(e)
	return out


static func _txt(v: Variant) -> Dictionary:
	if v is Dictionary and str(v.get("vi", "")) != "" and str(v.get("en", "")) != "":
		return {"vi": str(v["vi"]), "en": str(v["en"])}
	return {}


## Pure builder (the tests feed it small synthetic data). Returns an Array of lessons:
## {id, era{vi,en}, people:[{id, name, uncertain, episode, cards:{event, place, year}}],
##  cards:{card id: {id, kind, text, uncertain}}, order:[card ids: true cards then distractors]}
static func build_lessons(people: Array, places: Array, episodes: Array) -> Array:
	var ep_by: Dictionary = {}
	var ep_order: Dictionary = {}
	var era_first: Dictionary = {}    # era vi -> first episode id
	var era_list: Array = []
	for i in episodes.size():
		var e: Dictionary = episodes[i]
		ep_by[str(e.get("id", ""))] = e
		ep_order[str(e.get("id", ""))] = i
		var ev := str(_txt(e.get("era")).get("vi", ""))
		if ev != "" and not era_first.has(ev):
			era_first[ev] = str(e["id"])
			era_list.append(ev)
	# Usable people: have an episode with an era + period label, an event line, a name and a place.
	var usable: Array = []
	var all_cards: Dictionary = {}
	for p in people:
		var d: Dictionary = p
		var ep: Dictionary = ep_by.get(str(d.get("episode", "")), {})
		var era := _txt(ep.get("era"))
		var year := _txt(ep.get("year"))
		var event := _txt(d.get("event"))
		var name := _txt(d.get("name"))
		if ep.is_empty() or era.is_empty() or year.is_empty() or event.is_empty() or name.is_empty():
			continue
		var place := _pick_place(d, places)
		var pid := str(d["id"])
		var unc := bool(d.get("uncertain", false))
		var cards := {"event": "ev:" + pid}
		var keep_year := _year_fits(pid, event, year)
		if keep_year:
			cards["year"] = "yr:" + str(ep["id"])
		all_cards[cards["event"]] = {"id": cards["event"], "kind": "event", "text": event, "uncertain": unc}
		if not place.is_empty():
			cards["place"] = "pl:" + str(place["id"])
			all_cards[cards["place"]] = {"id": cards["place"], "kind": "place", "text": _txt(place.get("name")), "uncertain": bool(place.get("uncertain", false))}
		if keep_year:
			all_cards[cards["year"]] = {"id": cards["year"], "kind": "year", "text": year, "uncertain": bool(ep.get("year_uncertain", false))}
		usable.append({"id": pid, "name": name, "uncertain": unc, "episode": str(ep["id"]), "era": str(era["vi"]),
			"era_t": era, "cards": cards, "ord": int(ep_order[str(ep["id"])])})
	usable.sort_custom(func(a, b): return a["ord"] < b["ord"] or (a["ord"] == b["ord"] and str(a["id"]) < str(b["id"])))
	var out: Array = []
	for era_vi in era_list:
		var in_era: Array = usable.filter(func(u): return u["era"] == era_vi)
		var chosen := _choose(in_era)
		var edges := 0
		for u in chosen:
			edges += (u["cards"] as Dictionary).size()
		if chosen.size() < MIN_PEOPLE or edges < QUIZ_N:
			continue
		var lesson := {"id": str(era_first[era_vi]), "era": chosen[0]["era_t"], "people": [], "cards": {}, "order": []}
		for u in chosen:
			lesson["people"].append({"id": u["id"], "name": u["name"], "uncertain": u["uncertain"], "episode": u["episode"], "cards": u["cards"]})
			for k in SLOTS:
				if not u["cards"].has(k):
					continue
				var cid: String = u["cards"][k]
				if not lesson["cards"].has(cid):
					lesson["cards"][cid] = all_cards[cid]
					lesson["order"].append(cid)
		_add_distractors(lesson, all_cards, usable, out.size())
		out.append(lesson)
	return out


## The period label may be a person's "when" card only if it does not contradict the person's own event text:
## every 3-4 digit year in the event must lie inside the label's years, the label must be narrow, and not in YEAR_SKIP.
static func _year_fits(pid: String, event: Dictionary, label: Dictionary) -> bool:
	if YEAR_SKIP.has(pid):
		return false
	var re := RegEx.new()
	re.compile("\\b\\d{3,4}\\b")
	var lo := 99999
	var hi := -1
	if not str(label["vi"]).contains("TCN"):
		for m in re.search_all(str(label["vi"])):
			var y := int(m.get_string())
			lo = mini(lo, y)
			hi = maxi(hi, y)
	if hi >= 0 and hi - lo > YEAR_MAX_SPAN:
		return false
	for m in re.search_all(str(event["vi"])):
		var y := int(m.get_string())
		if hi < 0 or y < lo or y > hi:
			return false
	return true


## Up to MAX_PEOPLE people, one per episode first (so a card is not shared), in story order.
static func _choose(in_era: Array) -> Array:
	var chosen: Array = []
	var seen: Dictionary = {}
	for u in in_era:
		if chosen.size() < MAX_PEOPLE and not seen.has(u["episode"]):
			seen[u["episode"]] = true
			chosen.append(u)
	for u in in_era:
		if chosen.size() < MAX_PEOPLE and not chosen.has(u):
			chosen.append(u)
	chosen.sort_custom(func(a, b): return a["ord"] < b["ord"] or (a["ord"] == b["ord"] and str(a["id"]) < str(b["id"])))
	return chosen


## The place for a person: only one that shares a codex card with the person (the episode alone is not
## enough: a place of the same episode may belong to somebody else). Empty when there is none, and for people in
## PLACE_SKIP (the place's clue is about another event, checked by hand against places.json).
static func _pick_place(p: Dictionary, places: Array) -> Dictionary:
	if PLACE_SKIP.has(str(p.get("id", ""))):
		return {}
	var ep := str(p.get("episode", ""))
	var mine: Array = p.get("cards", [])
	for pl in places:
		var d: Dictionary = pl
		if not (d.get("episodes", []) as Array).has(ep) or _txt(d.get("name")).is_empty():
			continue
		for c in d.get("cards", []):
			if mine.has(c):
				return d
	return {}


## Two distractor cards per kind: taken from someone outside this lesson, text differing from every true card.
static func _add_distractors(lesson: Dictionary, all_cards: Dictionary, usable: Array, salt: int) -> void:
	var texts: Dictionary = {}
	for cid in lesson["cards"]:
		texts[str(lesson["cards"][cid]["kind"]) + "|" + str(lesson["cards"][cid]["text"]["vi"])] = true
	var mine: Dictionary = {}
	for p in lesson["people"]:
		mine[p["id"]] = true
	# other people's names pad the "who?" options up to four
	var extra: Array = []
	var cand: Array = usable.filter(func(u): return not mine.has(u["id"]) and u["era"] != lesson["era"]["vi"])
	for i in cand.size():
		if extra.size() >= OPTIONS - lesson["people"].size():
			break
		var u: Dictionary = cand[(salt * 3 + i * 5) % cand.size()]
		if not extra.any(func(x): return x["id"] == u["id"]):
			extra.append({"id": u["id"], "name": u["name"]})
	lesson["extra"] = extra
	for ki in SLOTS.size():
		var kind: String = SLOTS[ki]
		for n in 2:
			var pool: Array = []
			for u in usable:
				if mine.has(u["id"]) or not u["cards"].has(kind):
					continue
				var cid: String = u["cards"][kind]
				var c: Dictionary = all_cards[cid]
				if texts.has(kind + "|" + str(c["text"]["vi"])) or pool.has(cid) or lesson["cards"].has(cid):
					continue
				pool.append(cid)
			if pool.is_empty():
				break
			var pick: String = pool[(salt * 5 + ki * 3 + n * 7) % pool.size()]
			lesson["cards"][pick] = all_cards[pick]
			lesson["order"].append(pick)
			texts[kind + "|" + str(all_cards[pick]["text"]["vi"])] = true


# ---- the pupil's knowledge ------------------------------------------------------------------------

static func new_graph() -> Dictionary:
	return {}


## Teach a card to a person: the card fills the person's slot of the same kind. False when the person or card
## is not in the lesson, or the person has no slot of that kind.
static func teach(g: Dictionary, lesson: Dictionary, pid: String, cid: String) -> bool:
	if not _has_person(lesson, pid) or not (lesson["cards"] as Dictionary).has(cid):
		return false
	var kind := str(lesson["cards"][cid]["kind"])
	if not (person(lesson, pid)["cards"] as Dictionary).has(kind):
		return false   # this person has no such slot (no verified place)
	if not g.has(pid):
		g[pid] = {}
	g[pid][kind] = cid
	return true


## Forget one link (the child changed their mind). Returns whether it existed.
static func unteach(g: Dictionary, pid: String, kind: String) -> bool:
	if not g.has(pid) or not (g[pid] as Dictionary).has(kind):
		return false
	(g[pid] as Dictionary).erase(kind)
	if (g[pid] as Dictionary).is_empty():
		g.erase(pid)
	return true


static func taught(g: Dictionary, pid: String, kind: String) -> String:
	return str((g.get(pid, {}) as Dictionary).get(kind, ""))


static func link_count(g: Dictionary) -> int:
	var n := 0
	for pid in g:
		n += (g[pid] as Dictionary).size()
	return n


## Nodes on the concept map: every person with a link, plus every card linked to someone (a card taught to two
## people is drawn once). At most MAX_PEOPLE + 3 * MAX_PEOPLE = 12 for a lesson.
static func node_count(g: Dictionary) -> int:
	var cards: Dictionary = {}
	var n := 0
	for pid in g:
		if (g[pid] as Dictionary).is_empty():
			continue
		n += 1
		for k in g[pid]:
			cards[g[pid][k]] = true
	return n + cards.size()


## The complete, correct graph of a lesson (what a perfect teacher would teach). Used by tests and the demo.
static func full_graph(lesson: Dictionary) -> Dictionary:
	var g := new_graph()
	for p in lesson["people"]:
		for k in p["cards"]:
			teach(g, lesson, str(p["id"]), str(p["cards"][k]))
	return g


static func _has_person(lesson: Dictionary, pid: String) -> bool:
	for p in lesson["people"]:
		if str(p["id"]) == pid:
			return true
	return false


static func person(lesson: Dictionary, pid: String) -> Dictionary:
	for p in lesson["people"]:
		if str(p["id"]) == pid:
			return p
	return {}


static func true_card(lesson: Dictionary, pid: String, kind: String) -> String:
	return str(person(lesson, pid).get("cards", {}).get(kind, ""))


# ---- quiz -----------------------------------------------------------------------------------------

## 5 questions, each about a different edge (person, slot) of the lesson. Forward: "what did X do / where /
## when" with 4 card options. Reverse (event edges only, since an event belongs to one person): "who did this?"
## with 4 person options. Question: {pid, slot, rev, fact (the true card of the edge), answer (option id),
## options:[{id, text{vi,en}}]}. The same seed gives the same quiz.
static func make_quiz(lesson: Dictionary, seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7919 + 17
	var edges: Array = []
	for p in lesson["people"]:
		for k in SLOTS:
			if p["cards"].has(k):
				edges.append([str(p["id"]), k])
	_shuffle(edges, rng)
	var out: Array = []
	for i in mini(QUIZ_N, edges.size()):
		var pid: String = edges[i][0]
		var kind: String = edges[i][1]
		var fact := true_card(lesson, pid, kind)
		var rev := kind == "event" and rng.randi() % 2 == 0
		var q := {"pid": pid, "slot": kind, "rev": rev, "fact": fact, "answer": pid if rev else fact, "options": []}
		q["options"] = _person_options(lesson, pid, rng) if rev else _card_options(lesson, fact, kind, rng)
		out.append(q)
	return out


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


static func _card_options(lesson: Dictionary, fact: String, kind: String, rng: RandomNumberGenerator) -> Array:
	var texts: Dictionary = {str(lesson["cards"][fact]["text"]["vi"]): true}
	var opts: Array = [{"id": fact, "text": lesson["cards"][fact]["text"]}]
	var others: Array = []
	for cid in lesson["order"]:
		if cid != fact and lesson["cards"][cid]["kind"] == kind:
			others.append(cid)
	_shuffle(others, rng)
	for cid in others:
		var t: String = str(lesson["cards"][cid]["text"]["vi"])
		if opts.size() < OPTIONS and not texts.has(t):
			texts[t] = true
			opts.append({"id": cid, "text": lesson["cards"][cid]["text"]})
	_shuffle(opts, rng)
	return opts


static func _person_options(lesson: Dictionary, pid: String, rng: RandomNumberGenerator) -> Array:
	var opts: Array = []
	for p in lesson["people"]:
		opts.append({"id": str(p["id"]), "text": p["name"]})
	for p in lesson.get("extra", []):
		if opts.size() < OPTIONS:
			opts.append({"id": str(p["id"]), "text": p["name"]})
	_shuffle(opts, rng)
	return opts


## What the pupil answers from the graph alone: an option id, or "" (leaves it blank).
static func pupil_answer(g: Dictionary, lesson: Dictionary, q: Dictionary) -> String:
	var ids: Array = []
	for o in q["options"]:
		ids.append(str(o["id"]))
	if bool(q["rev"]):
		for pid in ids:
			if taught(g, pid, "event") == str(q["fact"]):
				return pid
		return ""
	var t := taught(g, str(q["pid"]), str(q["slot"]))
	return t if ids.has(t) else ""


## Why an answer was wrong: {type: "missing"|"wrong"|"crossed", pid, slot, fact (true card), given (what the
## pupil was taught for this edge or ""), other (person the pupil mixed it up with, "crossed" only)}.
## Empty when the pupil is right.
static func trace(g: Dictionary, lesson: Dictionary, q: Dictionary) -> Dictionary:
	var given := pupil_answer(g, lesson, q)
	if given == str(q["answer"]):
		return {}
	var pid := str(q["pid"])
	var slot := str(q["slot"])
	var have := taught(g, pid, slot)
	var tr := {"type": "missing", "pid": pid, "slot": slot, "fact": str(q["fact"]), "given": have, "other": ""}
	if have == "":
		return tr
	if have != str(q["fact"]):
		tr["type"] = "wrong"
	else:
		tr["type"] = "crossed"       # the edge is right, but the card was also taught to someone else
		tr["other"] = given
	return tr


## {score, results:[{ok, given, trace}]}
static func grade(g: Dictionary, lesson: Dictionary, quiz: Array) -> Dictionary:
	var score := 0
	var res: Array = []
	for q in quiz:
		var given := pupil_answer(g, lesson, q)
		var ok := given == str(q["answer"])
		if ok:
			score += 1
		res.append({"ok": ok, "given": given, "trace": {} if ok else trace(g, lesson, q)})
	return {"score": score, "results": res}


# ---- progress -------------------------------------------------------------------------------------

## Personal best only (no punishment: a lower score changes nothing). `best` is the Save map
## {lesson id: best score}. Returns true when this is a new best above 0.
static func record(best: Dictionary, lesson_id: String, score: int) -> bool:
	var old := int(best.get(lesson_id, -1))
	if score > old:
		best[lesson_id] = score
		return score > 0
	return false


static func mastered(best: Dictionary, lesson_id: String, total: int = QUIZ_N) -> bool:
	return int(best.get(lesson_id, 0)) >= total


static func mastered_count(best: Dictionary) -> int:
	var n := 0
	for l in lessons():
		if mastered(best, str(l["id"])):
			n += 1
	return n
