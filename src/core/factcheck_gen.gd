extends RefCounted
## "Tìm chỗ sai" round generator. Pure static functions, deterministic for a given seed, testable headless:
##   const FG = preload("res://src/core/factcheck_gen.gd")
##   var rounds: Array = FG.session(seed, era_episode_ids, 10)
## A round = 3 short statements, exactly one wrong. Nothing is invented: the wrong statement is a TRUE fact
## whose answer part is swapped with the answer part of another true fact already in the game data
## (quiz distractors written for the same question, or the event / clue of a far-away person or place).
## Sources of truth: episode quiz + Sử Ký cards, src/data/people.json, src/data/places.json.
## Items marked uncertain (disputed dates or places) are never used. Quiz distractors and the swapped
## statements are machine-built from AI-drafted data: they need teacher review (see docs/research notes).
##
## Round: {"items": [{"vi","en","ok":bool,"ep":String,"id":String}, ...] (shuffled),
##         "wrong": int (index of the wrong statement),
##         "fact": {"vi","en"} the correct version of the wrong statement,
##         "why": {"vi","en"} explanation text, may be empty,
##         "src": {"vi","en"} source line,
##         "ep": episode id of the wrong statement, "qids": quiz ids to put into the review list}

const MIN_EP_DIST := 4          # donor facts must come from episodes at least this far away in the story
const ATTEMPTS := 40
const STOP := ["noi", "cua", "nam", "khoi", "nghia", "thanh", "quan", "nuoc", "trong", "voi", "cho", "cac", "mot",
	"nhung", "duoc", "den", "the", "and", "with", "from", "that", "where", "this", "were", "was", "into", "year",
	"the", "for", "its", "his", "her", "who", "has", "had", "are", "not"]

static var _items: Array = []
static var _built := false


# ---------------------------------------------------------------- text helpers

static func _d(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, d.get("vi", "")))
	return str(d)


static func _trim(s: String) -> String:
	s = s.strip_edges()
	while s.ends_with(".") or s.ends_with("?"):
		s = s.left(s.length() - 1).strip_edges()
	return s


static func _fold(s: String) -> String:
	return Loc.fold(s)


## Content tokens of a {vi,en} value: folded words of 4+ letters or any number, minus filler words.
static func tokens(d: Variant) -> Array:
	var out: Array = []
	for lang in ["vi", "en"]:
		var txt := _fold(_d(d, lang))
		var cur := ""
		for ch in txt + " ":
			var is_w := (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9")
			if is_w:
				cur += ch
			else:
				if cur != "" and (cur.length() >= 4 or cur.is_valid_int()) and not STOP.has(cur) and not out.has(cur):
					out.append(cur)
				cur = ""
	return out


static func shares_token(a: Variant, b: Variant) -> bool:
	var tb := tokens(b)
	for t in tokens(a):
		if tb.has(t):
			return true
	return false


static func _contains(hay: Variant, needle: Variant) -> bool:
	for lang in ["vi", "en"]:
		var n := _fold(_d(needle, lang))
		if n.length() >= 3 and _fold(_d(hay, lang)).contains(n):
			return true
	return false


static func _same(a: Variant, b: Variant) -> bool:
	return _fold(_d(a, "vi")) == _fold(_d(b, "vi")) or _fold(_d(a, "en")) == _fold(_d(b, "en"))


static func _short_name(d: Dictionary) -> Dictionary:
	var out := {}
	for lang in ["vi", "en"]:
		var s := _d(d, lang)
		var p := s.find(" (")
		out[lang] = s.left(p) if p > 0 else s
	return out


# ---------------------------------------------------------------- pool

static func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


static func _ep_index(id: String) -> int:
	for i in Data.episodes.size():
		if str(Data.episodes[i]["id"]) == id:
			return i
	return -1


static func _era_key(ep_id: String) -> String:
	return _d(Data.episode(ep_id).get("era", ""), "vi")


static func _true_card(id: String) -> Dictionary:
	var c: Variant = Data.codex.get(id)
	if c is Dictionary and str(c.get("kind", "")) == "true":
		return c
	return {}


static func _ep_title(ep_id: String) -> Dictionary:
	var t: Variant = Data.episode(ep_id).get("title", ep_id)
	return {"vi": _d(t, "vi"), "en": _d(t, "en")}


## Every usable fact. Item: {kind, id, eps:[ep ids], subj{vi,en}|{}, ans{vi,en}, fact{vi,en}, why, src, qid, distract:[{vi,en}]}
static func pool(force: bool = false) -> Array:
	if _built and not force:
		return _items
	_items = []
	for q in Data.quiz:
		var it := _quiz_item(q)
		if not it.is_empty():
			_items.append(it)
	var pj: Variant = _read("res://src/data/people.json")
	if pj is Dictionary:
		for p in pj.get("people", []):
			var it := _entity_item("person", p, [str((p as Dictionary).get("episode", ""))], p.get("name", {}), p.get("event", {}), [(p.get("line", {}) as Dictionary).get("card", "")], p.get("line", {}))
			if not it.is_empty():
				_items.append(it)
	var lj: Variant = _read("res://src/data/places.json")
	if lj is Dictionary:
		for p in lj.get("places", []):
			var eps: Array = []
			for e in p.get("episodes", []):
				eps.append(str(e))
			var it := _entity_item("place", p, eps, p.get("name", {}), p.get("clue", {}), p.get("cards", []), {})
			if not it.is_empty():
				_items.append(it)
	_built = true
	return _items


static func _quiz_item(q: Dictionary) -> Dictionary:
	if SRS_is_vocab(q):
		return {}
	var q0: String = _d(q.get("q", {}), "vi")
	if q0.contains("'") and (q0.contains("nghĩa") or q0.contains("là gì")):
		return {}  # word-meaning questions: not a statement about events
	var ep := str(q.get("topic", q.get("episode", "")))
	if not Data.episode_by_id.has(ep):
		return {}
	var qd: Dictionary = q.get("q", {})
	var ch: Array = q.get("choices", [])
	var a := int(q.get("answer", -1))
	if ch.size() < 3 or a < 0 or a >= ch.size() or not qd.has("en"):
		return {}
	# negative / "all of the above" questions turn into the opposite statement: skip them
	var qv := _fold(_d(qd, "vi"))
	var qe := _d(qd, "en").to_lower()
	# "which of these ..." questions: the other options can be partly true, so they make poor statements
	for pick in ["duoi day", "dieu nao", "cau nao", "nao sau day", "nhan dinh nao", "which of", "which statement", "following", "which one"]:
		if qv.contains(pick) or qe.contains(pick):
			return {}
	for bad in [" khong ", "khong phai", "ngoai tru", " except", " not ", "cau nao sai", "false"]:
		if (" " + qv + " ").contains(bad) or (" " + qe + " ").contains(bad):
			return {}
	var right: Dictionary = ch[a]
	for c in ch:
		var cv := _fold(_d(c, "vi"))
		if cv.begins_with("ca ") or cv.contains("tat ca") or _d(c, "en").to_lower().contains("all of"):
			return {}
	var wrong: Array = []
	var qtitle := {"vi": _d(qd, "vi") + " " + _ep_title(ep)["vi"], "en": _d(qd, "en") + " " + _ep_title(ep)["en"]}
	for i in ch.size():
		if i == a:
			continue
		var c: Dictionary = ch[i]
		# a wrong answer that contains the right one (or the reverse) could be read as also true
		if _contains(c, right) or _contains(right, c) or _contains(qtitle, c) or _same(c, right):
			continue
		wrong.append({"vi": _trim(_d(c, "vi")), "en": _trim(_d(c, "en"))})
	if wrong.is_empty():
		return {}
	# the episode title goes first so a question like "which general ...?" is not left without its context
	var tt := _ep_title(ep)
	var qtxt := {"vi": "[%s] %s?" % [tt["vi"], _trim(_d(qd, "vi"))], "en": "[%s] %s?" % [tt["en"], _trim(_d(qd, "en"))]}
	var ans := {"vi": _trim(_d(right, "vi")), "en": _trim(_d(right, "en"))}
	return {"kind": "quiz", "id": str(q.get("id", "")), "eps": [ep], "subj": qtxt, "ans": ans,
		"fact": {"vi": qtxt["vi"] + " " + ans["vi"] + ".", "en": qtxt["en"] + " " + ans["en"] + "."},
		"why": q.get("explain", {}), "qid": str(q.get("id", "")), "distract": wrong,
		"src": {"vi": "Sử Ký, " + _ep_title(ep)["vi"], "en": "Sử Ký, " + _ep_title(ep)["en"]}}


static func SRS_is_vocab(q: Dictionary) -> bool:
	var t := str((q.get("q", {}) as Dictionary).get("vi", ""))
	return t.contains("tiếng Anh") or t.contains("tiếng Việt")


static func _entity_item(kind: String, p: Dictionary, eps: Array, name: Variant, text: Variant, cards: Array, line: Dictionary) -> Dictionary:
	if bool(p.get("uncertain", false)) or eps.is_empty():
		return {}
	for e in eps:
		if not Data.episode_by_id.has(str(e)):
			return {}
	var card: Dictionary = {}
	for cid in cards:
		card = _true_card(str(cid))
		if not card.is_empty():
			break
	if card.is_empty() or not (text is Dictionary) or not (name is Dictionary):
		return {}
	var nm := _short_name(name)
	var ans := {"vi": _trim(_d(text, "vi")), "en": _trim(_d(text, "en"))}
	var why: Dictionary = {}
	if not line.is_empty():
		why = {"vi": line.get("vi", ""), "en": line.get("en", "")}
	else:
		why = card.get("title", {})
	var src := str(card.get("source", ""))
	var ctitle: Dictionary = card.get("title", {})
	return {"kind": kind, "id": str(p.get("id", "")), "eps": eps, "subj": nm, "ans": ans,
		"fact": {"vi": nm["vi"] + ": " + ans["vi"] + ".", "en": nm["en"] + ": " + ans["en"] + "."},
		"why": why, "qid": "", "distract": [],
		"name_vi": nm["vi"],
		"src": {"vi": "Sử Ký \"%s\". %s" % [_d(ctitle, "vi"), src], "en": "Sử Ký \"%s\". %s" % [_d(ctitle, "en"), src]}}


# ---------------------------------------------------------------- eras

## Eras in story order: [{"key": vi era name, "name": {vi,en}, "eps": [episode ids]}]
static func eras() -> Array:
	var out: Array = []
	var by_key := {}
	for e in Data.episodes:
		var k := _d(e.get("era", ""), "vi")
		if not by_key.has(k):
			by_key[k] = {"key": k, "name": {"vi": k, "en": _d(e.get("era", ""), "en")}, "eps": []}
			out.append(by_key[k])
		by_key[k]["eps"].append(str(e["id"]))
	return out


static func _in_eps(it: Dictionary, eps: Array) -> bool:
	if eps.is_empty():
		return true
	for e in it["eps"]:
		if eps.has(str(e)):
			return true
	return false


## True when every episode of a and every episode of b are in other eras AND far apart in the story.
static func far_apart(a: Array, b: Array) -> bool:
	for x in a:
		for y in b:
			if _era_key(str(x)) == _era_key(str(y)):
				return false
			if absi(_ep_index(str(x)) - _ep_index(str(y))) < MIN_EP_DIST:
				return false
	return true


# ---------------------------------------------------------------- statements

static func _statement(it: Dictionary, ans: Dictionary) -> Dictionary:
	var out := {}
	for lang in ["vi", "en"]:
		if it["kind"] == "quiz":
			out[lang] = "%s\n-> %s" % [it["subj"][lang], ans[lang]]
		else:
			out[lang] = "%s: %s" % [it["subj"][lang], ans[lang]]
	return out


## Build one round whose wrong statement comes from `base`. Returns {} when no safe round was found.
static func make_round(base: Dictionary, rng: RandomNumberGenerator, scope: Array) -> Dictionary:
	var all := pool()
	var family := "quiz" if base["kind"] == "quiz" else "ent"
	var same_fam: Array = all.filter(func(it): return (it["kind"] == "quiz") == (family == "quiz"))
	for _a in ATTEMPTS:
		# 1. the wrong answer
		var bad: Dictionary = {}
		if family == "quiz":
			var ds: Array = base["distract"]
			bad = ds[rng.randi() % ds.size()]
		else:
			var donors: Array = same_fam.filter(func(d): return d["id"] != base["id"] and far_apart(d["eps"], base["eps"]) \
				and not shares_token(d["ans"], base["ans"]) and not _contains(d["ans"], base["subj"]) and not _contains(base["subj"], d["ans"]))
			if donors.is_empty():
				return {}
			bad = (donors[rng.randi() % donors.size()] as Dictionary)["ans"]
		# 2. two true statements from other episodes (same era first), other subjects
		var cands: Array = same_fam.filter(func(t): return t["id"] != base["id"] and not _share_ep(t["eps"], base["eps"]))
		var near: Array = cands.filter(func(t): return _in_eps(t, scope))
		var picks: Array = []
		var pool_order: Array = _shuffled(near, rng) + _shuffled(cands.filter(func(t): return not near.has(t)), rng)
		for t in pool_order:
			if picks.size() >= 2:
				break
			var ok := true
			for q in picks:
				if _share_ep(t["eps"], q["eps"]) or shares_token(t["ans"], q["ans"]):
					ok = false
			if ok:
				picks.append(t)
		if picks.size() < 2:
			continue
		var r := _assemble(base, bad, picks, rng)
		if validate(r).is_empty():
			return r
	return {}


static func _shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out := a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


static func _share_ep(a: Array, b: Array) -> bool:
	for x in a:
		if b.has(x):
			return true
	return false


static func _assemble(base: Dictionary, bad: Dictionary, picks: Array, rng: RandomNumberGenerator) -> Dictionary:
	var items: Array = []
	var w := _statement(base, bad)
	w["ok"] = false
	w["ep"] = str(base["eps"][0])
	w["id"] = str(base["id"])
	w["ans"] = bad
	w["subj"] = base["subj"]
	items.append(w)
	for t in picks:
		var s := _statement(t, t["ans"])
		s["ok"] = true
		s["ep"] = str(t["eps"][0])
		s["id"] = str(t["id"])
		s["ans"] = t["ans"]
		s["subj"] = t["subj"]
		items.append(s)
	items = _shuffled(items, rng)
	var wrong := 0
	for i in items.size():
		if not items[i]["ok"]:
			wrong = i
	var qids: Array = []
	if str(base["qid"]) != "":
		qids.append(str(base["qid"]))
	else:
		qids = related_quiz_ids(base)
	var why: Dictionary = base.get("why", {})
	return {"items": items, "wrong": wrong, "fact": base["fact"], "why": {"vi": _d(why, "vi"), "en": _d(why, "en")},
		"src": base["src"], "ep": str(base["eps"][0]), "qids": qids, "kind": base["kind"], "id": base["id"]}


## Quiz questions of the same episode(s) that name the person / place: these go to the review list on a miss.
static func related_quiz_ids(base: Dictionary) -> Array:
	var out: Array = []
	var nm := _fold(str(base.get("name_vi", "")))
	if nm.length() < 4:
		return out
	for q in Data.quiz:
		if base["eps"].has(str(q.get("topic", q.get("episode", "")))) and _fold(_d(q.get("q", {}), "vi")).contains(nm):
			out.append(str(q.get("id", "")))
	return out.slice(0, 2)


## Safety check for one round. Returns a list of problems (empty = fine). Used by make_round and the tests.
static func validate(r: Dictionary) -> Array:
	var errs: Array = []
	var items: Array = r.get("items", [])
	if items.size() != 3:
		return ["need 3 statements"]
	var wrongs := 0
	for it in items:
		if not bool(it["ok"]):
			wrongs += 1
	if wrongs != 1:
		errs.append("exactly one wrong statement needed, have %d" % wrongs)
	var w: Dictionary = items[int(r["wrong"])]
	for i in items.size():
		for j in range(i + 1, items.size()):
			if _same(items[i], items[j]):
				errs.append("duplicate statements")
			if _contains(items[i]["subj"], items[j]["ans"]) or _contains(items[j]["subj"], items[i]["ans"]):
				errs.append("one statement gives away another")
			if shares_token(items[i]["ans"], items[j]["ans"]):
				errs.append("statements share a key word (ambiguous): %s | %s" % [_d(items[i]["ans"], "vi"), _d(items[j]["ans"], "vi")])
	if _same(w["ans"], {"vi": _d(r["fact"], "vi"), "en": _d(r["fact"], "en")}):
		errs.append("wrong statement equals the fact")
	if _d(r["fact"], "vi") == "" or _d(r["fact"], "en") == "" or _d(r["src"], "vi") == "":
		errs.append("missing fact or source")
	for it in items:
		if _contains(it["subj"], it["ans"]):
			errs.append("answer already inside the question / name")
		for lang in ["vi", "en"]:
			if str(it[lang]).strip_edges().length() < 8:
				errs.append("empty statement")
	return errs


# ---------------------------------------------------------------- session

## Up to `n` rounds for the episodes in `eps` (empty = every episode), deterministic for `seed`.
static func session(seed_value: int, eps: Array, n: int = 10) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bases: Array = pool().filter(func(it): return _in_eps(it, eps))
	bases = _shuffled(bases, rng)
	var out: Array = []
	var used_eps: Dictionary = {}
	var rest: Array = []
	# spread over episodes first (one round per episode), then fill up
	for b in bases:
		if out.size() >= n:
			break
		var e := str(b["eps"][0])
		if used_eps.has(e) and used_eps.size() < _distinct_eps(bases):
			rest.append(b)
			continue
		var r := make_round(b, rng, eps)
		if not r.is_empty():
			used_eps[e] = true
			out.append(r)
	for b in rest:
		if out.size() >= n:
			break
		var r := make_round(b, rng, eps)
		if not r.is_empty():
			out.append(r)
	return out


static func _distinct_eps(bases: Array) -> int:
	var s := {}
	for b in bases:
		s[str(b["eps"][0])] = true
	return s.size()
