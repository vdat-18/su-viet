extends RefCounted
## "Phan loai nguon" card generator. Pure static functions, headless-testable:
##   const SG = preload("res://src/core/sorter_gen.gd")
##   var cards: Array = SG.session(seed, 10)
## Nothing is invented. A card is one existing Su Ky (codex) card of the episode JSON files that already
## carries a trust label ("true" / "legend" / "fiction"); cards without one of those labels are skipped.
## The player sees only the card title and its episode; the answer, the reason (first sentence of the
## card's own wording) and the source are the card's own text.
##
## Card: {"id","kind","ep","title":{vi,en},"year":{vi,en},"ep_title":{vi,en},"reason":{vi,en},"body":{vi,en},
##        "src":String,"qids":Array of quiz ids for the review list}

const KINDS: Array[String] = ["true", "legend", "fiction"]
const STOP := ["cua", "nhung", "duoc", "trong", "nguoi", "nhieu", "cung", "khong", "cac", "mot", "nam", "nuoc"]


static func _d(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, d.get("vi", "")))
	return str(d)


static func _bi(d: Variant) -> Dictionary:
	return {"vi": _d(d, "vi"), "en": _d(d, "en")}


## First sentence of a text (up to and including the first ". " / "? " / "! " or the end).
static func first_sentence(s: String) -> String:
	s = s.strip_edges()
	var best := s.length()
	for m in [". ", "? ", "! "]:
		var i := s.find(m)
		if i >= 0 and i + 1 < best:
			best = i + 1
	return s.left(best).strip_edges()


## Every usable card (labelled true / legend / fiction, with a title, a body and a source).
static func pool() -> Array:
	var out: Array = []
	for ep in Data.episodes:
		for c in ep.get("codex", []):
			var kind := str(c.get("kind", ""))
			if not KINDS.has(kind) or not c.has("title") or not c.has("body"):
				continue
			var body := _bi(c["body"])
			if body["vi"] == "" or body["en"] == "":
				continue
			var card := {
				"id": str(c["id"]), "kind": kind, "ep": str(ep["id"]),
				"title": _bi(c["title"]), "year": _bi(ep.get("year", "")), "ep_title": _bi(ep.get("title", "")),
				"reason": {"vi": first_sentence(body["vi"]), "en": first_sentence(body["en"])},
				"body": body, "src": str(c.get("source", "")), "qids": [],
			}
			out.append(card)
	return out


static func _tokens(s: String) -> Array:
	var out: Array = []
	for w in Loc.fold(s).split(" ", false):
		var t: String = w.strip_edges().trim_prefix("(").trim_suffix(")").trim_suffix(",").trim_suffix(".")
		if t.length() >= 4 and not STOP.has(t) and not out.has(t):
			out.append(t)
	return out


## At most one quiz question of the same episode that shares the most words with the card (needs >= 2),
## so a miss puts a related question on the review list (SRS.record, same call quiz_panel and review use).
static func related_quiz_ids(card: Dictionary) -> Array:
	var ct := _tokens(_d(card["title"], "vi") + " " + _d(card["body"], "vi"))
	var best := ""
	var best_n := 1
	for q in Data.quiz:
		if str(q.get("topic", q.get("episode", ""))) != str(card["ep"]):
			continue
		var n := 0
		for t in _tokens(_d(q.get("q", {}), "vi")):
			if ct.has(t):
				n += 1
		if n > best_n:
			best_n = n
			best = str(q.get("id", ""))
	return [] if best == "" else [best]


## Bin counts for a session of n cards: as even as possible; the odd cards go to a seed-chosen bin.
static func targets(n: int, avail: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var t := {"true": n / 3, "legend": n / 3, "fiction": n / 3}
	var extra: Array = KINDS.duplicate()
	_shuffle(extra, rng)
	for i in n % 3:
		t[extra[i]] += 1
	# a bin that has too few cards hands its share to the bins that still have some
	var left := 0
	for k in KINDS:
		if t[k] > int(avail.get(k, 0)):
			left += t[k] - int(avail.get(k, 0))
			t[k] = int(avail.get(k, 0))
	while left > 0:
		var moved := false
		for k in KINDS:
			if left > 0 and t[k] < int(avail.get(k, 0)):
				t[k] += 1
				left -= 1
				moved = true
		if not moved:
			break
	return t


## A shuffled session of up to n cards, balanced across the three bins when possible. Deterministic per seed.
static func session(seed_value: int, n: int = 10) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var by: Dictionary = {"true": [], "legend": [], "fiction": []}
	for c in pool():
		by[c["kind"]].append(c)
	var avail: Dictionary = {}
	for k in KINDS:
		avail[k] = (by[k] as Array).size()
		_shuffle(by[k], rng)
	var t := targets(n, avail, rng)
	var out: Array = []
	for k in KINDS:
		for i in int(t[k]):
			var c: Dictionary = by[k][i]
			c["qids"] = related_quiz_ids(c)
			out.append(c)
	_shuffle(out, rng)
	return out


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = a[i]
		a[i] = a[j]
		a[j] = tmp


## Safety check of one card: problems (empty = fine).
static func validate(c: Dictionary) -> Array:
	var errs: Array = []
	if not KINDS.has(str(c.get("kind", ""))):
		errs.append("bad kind")
	for k in ["title", "reason", "body", "ep_title"]:
		for l in ["vi", "en"]:
			if _d(c.get(k, {}), l) == "":
				errs.append("missing %s.%s" % [k, l])
	return errs
