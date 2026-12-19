extends RefCounted
## "Tham tu su" (history detective) core. Pure and deterministic given the seed: no nodes, no Save access.
##   const DG := preload("res://src/core/detective_logic.gd")
##   var s := DG.new_game(Data.episodes, 0, false, 1234)   # episodes, level index, easy mode, seed
##   DG.open_next(s); DG.set_mark(s, 0, 1); DG.set_slot(s, 0, 2); DG.accuse(s, 1)
## A case = one history question with an answer, plus 4-6 clues. Every clue is an entry of the game's own codex
## (src/data/episodes/*.json); its reliability is the codex label: kind "true" = history source (trust it),
## "legend" = legend, "fiction" = invented by the game (neither is evidence).
## Cases come from two places: hand-written ones in src/data/detective.json (clues are codex ids), and cases
## generated from the episodes' own quiz questions (the answer text must appear in 2+ true codex entries of the
## same episode, so the answer can always be found in the evidence). AI draft, needs a teacher's review.
##
## Rules: clues are opened one by one (some are open at the start). The player marks each open clue
## "trust" (1) or "doubt" (2), may tag it with a slot (who / when / where; hand-written cases only), then accuses
## one answer. A wrong accusation crosses that answer out, costs points and opens one more clue for free.
## The case always ends: at most (choices - 1) wrong accusations.
## Score: solve 60 - 20 per wrong accusation (not below 0) + 6 per correctly marked open clue
## + 4 per correct slot - 4 per clue the player opened by choice. Stars: 1 solved, 2 at most 1 wrong and
## half of the open clues marked right, 3 no wrong and 3/4 of them marked right.
## Save keys (used by the screen): det_stars {"n_d01": 0-3, "e_d01": ...}, det_best {same keys: score}, det_easy.

const PATH := "res://src/data/detective.json"
const PTS_SOLVE := 60
const PTS_WRONG := 20
const PTS_MARK := 6
const PTS_SLOT := 4
const PTS_OPEN := 4
const SLOTS: Array[String] = ["", "who", "when", "where"]
const TIER_CLUES := [4, 5, 6]
const TIER_UNREL := [1, 2, 3]
const TIER_OPEN := [3, 2, 2]

static var _cache: Dictionary = {}
static var _idx_cache: Dictionary = {}
static var _cand_cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func levels() -> Array:
	return data().get("levels", [])


static func level_count() -> int:
	return levels().size()


static func level_id(i: int) -> String:
	return str(levels()[i]["id"])


static func level_name(i: int) -> Dictionary:
	return levels()[i].get("name", {})


static func case_by_id(id: String) -> Dictionary:
	for c: Dictionary in data().get("cases", []):
		if str(c["id"]) == id:
			return c
	return {}


# ---- codex index -------------------------------------------------------------------------------------

## Every codex entry of the episodes: id -> {id, ep, ei, kind, title, body, source}. Cached per episode list.
static func index(episodes: Array) -> Dictionary:
	var key := "%d_%s" % [episodes.size(), str(episodes[0].get("id", "")) if episodes.size() > 0 else ""]
	if _idx_cache.has(key):
		return _idx_cache[key]
	var out: Dictionary = {}
	for ei in episodes.size():
		var ep: Dictionary = episodes[ei]
		for c: Dictionary in ep.get("codex", []):
			out[str(c["id"])] = {"id": str(c["id"]), "ep": str(ep["id"]), "ei": ei, "kind": str(c.get("kind", "true")),
				"title": c.get("title", {}), "body": c.get("body", {}), "source": str(c.get("source", ""))}
	_idx_cache = {key: out}
	return out


static func _clue(e: Dictionary, slot: String) -> Dictionary:
	return {"id": e["id"], "ep": e["ep"], "kind": e["kind"], "title": e["title"], "body": e["body"], "source": e["source"], "slot": slot}


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> Array:
	var r := a.duplicate()
	for i in range(r.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = r[i]
		r[i] = r[j]
		r[j] = t
	return r


static func _text(d: Variant) -> String:
	if d is Dictionary:
		return str(d.get("vi", ""))
	return str(d)


# ---- generated candidates ------------------------------------------------------------------------------

## Quiz questions whose answer text appears in 2+ true codex entries of their own episode.
## [{ep, ei, q: quiz dict, sup: [codex ids, fewest other choices mentioned first]}]
static func candidates(episodes: Array) -> Array:
	var key := "%d_%s" % [episodes.size(), str(episodes[0].get("id", "")) if episodes.size() > 0 else ""]
	if _cand_cache.has(key):
		return _cand_cache[key]
	var out: Array = []
	for ei in episodes.size():
		var ep: Dictionary = episodes[ei]
		for q: Dictionary in ep.get("quiz", []):
			var ch: Array = q.get("choices", [])
			var ai := int(q.get("answer", -1))
			if ch.size() < 3 or ai < 0 or ai >= ch.size():
				continue
			var ans := _text(ch[ai]).strip_edges()
			if ans.length() < 3 or ans.length() > 32 or ans.begins_with("Cả ") or ans.begins_with("Tất cả") or ans.contains("đều"):
				continue
			var al := ans.to_lower()
			var scored: Array = []
			var order := 0
			for c: Dictionary in ep.get("codex", []):
				order += 1
				if str(c.get("kind", "")) != "true":
					continue
				var txt := (_text(c.get("title", {})) + " " + _text(c.get("body", {}))).to_lower()
				if not txt.contains(al):
					continue
				var others := 0
				for k in ch.size():
					if k != ai and txt.contains(_text(ch[k]).strip_edges().to_lower()):
						others += 1
				scored.append([others, order, str(c["id"])])
			scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
			if scored.size() >= 2:
				var ids: Array = []
				for r: Array in scored:
					ids.append(r[2])
				out.append({"ep": str(ep["id"]), "ei": ei, "q": q, "sup": ids})
	_cand_cache = {key: out}
	return out


## Legend / fiction entries, nearest episodes first (same episode first), in a deterministic shuffled order.
static func _unreliable_pool(episodes: Array, ei: int, rng: RandomNumberGenerator) -> Array:
	var idx := index(episodes)
	var by_ep: Dictionary = {}
	for id: String in idx:
		var e: Dictionary = idx[id]
		if str(e["kind"]) != "true":
			if not by_ep.has(int(e["ei"])):
				by_ep[int(e["ei"])] = []
			(by_ep[int(e["ei"])] as Array).append(id)
	var out: Array = []
	for d in range(0, episodes.size()):
		for sgn in [0, 1] if d > 0 else [0]:
			var k: int = ei + d if sgn == 0 else ei - d
			if by_ep.has(k):
				var ids: Array = (by_ep[k] as Array).duplicate()
				ids.sort()
				out.append_array(_shuffle(ids, rng))
	return out


## Build a generated case. Returns {} when no candidate exists.
static func gen_case(episodes: Array, tier: int, rng: RandomNumberGenerator) -> Dictionary:
	var cands := candidates(episodes)
	if cands.is_empty():
		return {}
	tier = clampi(tier, 0, 2)
	var cd: Dictionary = cands[rng.randi_range(0, cands.size() - 1)]
	var idx := index(episodes)
	var total: int = TIER_CLUES[tier]
	var unrel_n: int = TIER_UNREL[tier]
	var sup: Array = cd["sup"]
	var n_true := mini(sup.size(), total - unrel_n)
	var clues: Array = []
	for k in n_true:
		clues.append(_clue(idx[sup[k]], ""))
	var pool := _unreliable_pool(episodes, int(cd["ei"]), rng)
	var need := total - clues.size()
	var k2 := 0
	while need > 0 and k2 < pool.size():
		clues.append(_clue(idx[pool[k2]], ""))
		k2 += 1
		need -= 1
	var q: Dictionary = cd["q"]
	var ch: Array = q["choices"]
	var ai := int(q["answer"])
	var choices: Array = []
	for c in ch:
		choices.append(c)
	if tier == 0 and choices.size() > 3:
		# drop one wrong answer: 3 choices at the start
		var wrong: Array = []
		for k in choices.size():
			if k != ai:
				wrong.append(k)
		var drop: int = wrong[rng.randi_range(0, wrong.size() - 1)]
		choices.remove_at(drop)
		if drop < ai:
			ai -= 1
	var ans_vi := _text(choices[ai])
	return {"id": "gen_" + str(q.get("id", "")), "q": q["q"], "choices": choices, "answer": ai, "hint": {}, "board": false,
		"learn": [q.get("explain", {})], "clues": clues, "open": TIER_OPEN[tier], "key": ans_vi, "gen": true}


# ---- game state ----------------------------------------------------------------------------------------

static func _hand_case(episodes: Array, c: Dictionary) -> Dictionary:
	var idx := index(episodes)
	var clues: Array = []
	for r: Dictionary in c["clues"]:
		if not idx.has(str(r["ref"])):
			continue
		clues.append(_clue(idx[str(r["ref"])], str(r.get("slot", ""))))
	var out := c.duplicate()
	out["clues"] = clues
	out["board"] = true
	out["gen"] = false
	return out


## Start a case. li = level index of detective.json. Returns {} if the data is missing.
static func new_game(episodes: Array, li: int, easy: bool, seed_value: int) -> Dictionary:
	if li < 0 or li >= level_count():
		return {}
	var lv: Dictionary = levels()[li]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 2654435761 + li * 97 + 11
	var c: Dictionary
	if str(lv.get("kind", "hand")) == "gen":
		c = gen_case(episodes, int(lv.get("tier", 0)), rng)
	else:
		c = _hand_case(episodes, case_by_id(str(lv.get("case", ""))))
	if c.is_empty() or (c["clues"] as Array).size() < 3:
		return {}
	# shuffle the clues; make sure something trustworthy is open at the start
	var clues: Array = _shuffle(c["clues"], rng)
	var open0 := clampi(int(c.get("open", 3)) + (1 if easy else 0), 1, clues.size())
	var first_true := -1
	for k in open0:
		if str(clues[k]["kind"]) == "true":
			first_true = k
			break
	if first_true < 0:
		for k in range(open0, clues.size()):
			if str(clues[k]["kind"]) == "true":
				var t: Variant = clues[0]
				clues[0] = clues[k]
				clues[k] = t
				break
	# shuffle the answers
	var order: Array = _shuffle(range(c["choices"].size()), rng)
	var choices: Array = []
	var answer := 0
	for k in order.size():
		choices.append(c["choices"][order[k]])
		if int(order[k]) == int(c["answer"]):
			answer = k
	var elim: Array = []
	elim.resize(choices.size())
	elim.fill(false)
	if easy and choices.size() >= 4:
		var wrong: Array = []
		for k in choices.size():
			if k != answer:
				wrong.append(k)
		elim[wrong[rng.randi_range(0, wrong.size() - 1)]] = true
	var marks: Array = []
	marks.resize(clues.size())
	marks.fill(0)
	var slots: Array = []
	slots.resize(clues.size())
	slots.fill(0)
	var src: Array = []
	for cl: Dictionary in clues:
		if not src.has(cl["ep"]):
			src.append(cl["ep"])
	return {
		"lid": str(lv["id"]), "li": li, "easy": easy, "seed": seed_value, "gen": bool(c.get("gen", false)),
		"case_id": str(c["id"]), "q": c["q"], "choices": choices, "answer": answer, "hint": c.get("hint", {}),
		"learn": c.get("learn", []), "board": bool(c["board"]), "clues": clues, "key": str(c.get("key", "")),
		"open": open0, "open0": open0, "bought": 0, "free": 0, "marks": marks, "slots": slots, "elim": elim,
		"wrong": 0, "solved": false, "finished": false, "sources": src,
	}


static func key(s: Dictionary) -> String:
	return ("e_" if bool(s["easy"]) else "n_") + str(s["lid"])


## Open the next clue by choice (costs a few points). False when none are left.
static func open_next(s: Dictionary) -> bool:
	if bool(s["finished"]) or int(s["open"]) >= (s["clues"] as Array).size():
		return false
	s["open"] = int(s["open"]) + 1
	s["bought"] = int(s["bought"]) + 1
	return true


## mark: 0 none, 1 trust, 2 doubt. Only open clues.
static func set_mark(s: Dictionary, i: int, v: int) -> bool:
	if bool(s["finished"]) or i < 0 or i >= int(s["open"]) or v < 0 or v > 2:
		return false
	(s["marks"] as Array)[i] = v
	return true


## slot: index into SLOTS (0 none, 1 who, 2 when, 3 where).
static func set_slot(s: Dictionary, i: int, v: int) -> bool:
	if bool(s["finished"]) or not bool(s["board"]) or i < 0 or i >= int(s["open"]) or v < 0 or v >= SLOTS.size():
		return false
	(s["slots"] as Array)[i] = v
	return true


static func mark_ok(s: Dictionary, i: int) -> bool:
	var m := int((s["marks"] as Array)[i])
	var is_true := str(s["clues"][i]["kind"]) == "true"
	return (is_true and m == 1) or (not is_true and m == 2)


static func slot_ok(s: Dictionary, i: int) -> bool:
	return SLOTS[int((s["slots"] as Array)[i])] == str(s["clues"][i]["slot"])


static func marks_right(s: Dictionary) -> int:
	var n := 0
	for i in int(s["open"]):
		if mark_ok(s, i):
			n += 1
	return n


## Slot-tagged clues (those with an expected slot) that are open and tagged right.
static func slots_right(s: Dictionary) -> int:
	var n := 0
	if not bool(s["board"]):
		return 0
	for i in int(s["open"]):
		if str(s["clues"][i]["slot"]) != "" and slot_ok(s, i):
			n += 1
	return n


static func accuracy(s: Dictionary) -> float:
	return float(marks_right(s)) / maxf(1.0, float(int(s["open"])))


## "right" | "wrong" | "gone" (already crossed out) | "done" | "bad".
static func accuse(s: Dictionary, ci: int) -> String:
	if bool(s["finished"]):
		return "done"
	if ci < 0 or ci >= (s["choices"] as Array).size():
		return "bad"
	if bool((s["elim"] as Array)[ci]):
		return "gone"
	if ci == int(s["answer"]):
		s["solved"] = true
		s["finished"] = true
		return "right"
	(s["elim"] as Array)[ci] = true
	s["wrong"] = int(s["wrong"]) + 1
	if int(s["open"]) < (s["clues"] as Array).size():
		s["open"] = int(s["open"]) + 1
		s["free"] = int(s["free"]) + 1
	return "wrong"


static func choices_left(s: Dictionary) -> int:
	var n := 0
	for e in s["elim"]:
		if not bool(e):
			n += 1
	return n


static func score(s: Dictionary) -> int:
	if not bool(s["solved"]):
		return 0
	var v := maxi(0, PTS_SOLVE - PTS_WRONG * int(s["wrong"]))
	v += PTS_MARK * marks_right(s) + PTS_SLOT * slots_right(s) - PTS_OPEN * int(s["bought"])
	return maxi(0, v)


static func stars(s: Dictionary) -> int:
	if not bool(s["solved"]):
		return 0
	var acc := accuracy(s)
	if int(s["wrong"]) == 0 and acc >= 0.75:
		return 3
	if int(s["wrong"]) <= 1 and acc >= 0.5:
		return 2
	return 1


static func max_score(s: Dictionary) -> int:
	var slot_n := 0
	for c: Dictionary in s["clues"]:
		if str(c["slot"]) != "":
			slot_n += 1
	return PTS_SOLVE + PTS_MARK * (s["clues"] as Array).size() + (PTS_SLOT * slot_n if bool(s["board"]) else 0)


## The facts shown after the case: 1-2 lines {vi, en}.
static func facts(s: Dictionary) -> Array:
	var out: Array = []
	for f in s["learn"]:
		if f is Dictionary and _text(f) != "":
			out.append(f)
		if out.size() >= 2:
			break
	return out


# ---- bots (tests) -----------------------------------------------------------------------------------------

## kind: "idle" (never accuses), "random" (random marks, random accusations), "oracle" (marks right, accuses right),
## "reader" (marks right, then accuses the answer that its true clues point to: tries each in turn).
static func play_bot(episodes: Array, li: int, easy: bool, seed_value: int, kind: String) -> Dictionary:
	var s := new_game(episodes, li, easy, seed_value)
	if s.is_empty():
		return s
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 7
	match kind:
		"idle":
			pass
		"oracle":
			for i in int(s["open"]):
				set_mark(s, i, 1 if str(s["clues"][i]["kind"]) == "true" else 2)
				set_slot(s, i, SLOTS.find(str(s["clues"][i]["slot"])))
			accuse(s, int(s["answer"]))
		"random":
			while rng.randf() < 0.5 and open_next(s):
				pass
			for i in int(s["open"]):
				set_mark(s, i, rng.randi_range(0, 2))
				set_slot(s, i, rng.randi_range(0, 3))
			var guard := 0
			while not bool(s["finished"]) and guard < 20:
				accuse(s, rng.randi_range(0, (s["choices"] as Array).size() - 1))
				guard += 1
		"reader":
			# opens everything, marks by label, then accuses the choices in order of how often their text is in true clues
			while open_next(s):
				pass
			for i in int(s["open"]):
				set_mark(s, i, 1 if str(s["clues"][i]["kind"]) == "true" else 2)
			var order: Array = []
			for k in (s["choices"] as Array).size():
				var hits := 0
				var needle := str(s["key"]).to_lower() if k == int(s["answer"]) else _text(s["choices"][k]).to_lower()
				for c: Dictionary in s["clues"]:
					if str(c["kind"]) == "true" and (_text(c["title"]) + " " + _text(c["body"])).to_lower().contains(needle):
						hits += 1
				order.append([hits, k])
			order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			for r: Array in order:
				if bool(s["finished"]):
					break
				accuse(s, int(r[1]))
	return s
