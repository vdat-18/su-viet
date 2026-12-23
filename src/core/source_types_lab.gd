extends RefCounted
## "Phong tu lieu" (source types lab) core. Pure and deterministic: no nodes, no Save access, no autoload.
## Teaches the "Tim hieu lich su" strand (Thong tu 32/2018/TT-BGDDT, Lich su va Dia li): what kind of source is it,
## who made it and when compared with the event, what can it prove and what can it NOT prove.
## Data: src/data/source_types_lab.json (card text reused from two_views / letters / excavation / proverb_hist).
##   const STL := preload("res://src/core/source_types_lab.gd")
##   STL.make_deck(seed)            -> Array of card ids (DECK_LEN, every bin present)
##   STL.bin_ok(id, "oral")         -> bool          (1 point per correct bin)
##   STL.gap_class(card)            -> "close" | "later" | "much_later" | "undated"
##   STL.make_check(id, seed)       -> {"id", "qs": [3 questions]}   (up to 3 points per card)
##   STL.make_ladder(seed)          -> {"event", "ids" (shuffled), "answer" (closest in time first)}   (3 points)
##   STL.stars(points, max)         -> 0..3
## Draft, needs a teacher's review: docs/research/source_types_lab.md.

const DATA_PATH := "res://src/data/source_types_lab.json"
const BINS: Array[String] = ["artefact", "written", "oral", "pictorial"]
const LABELS: Array[String] = ["true", "legend-disputed", "fiction", "reconstruction"]
const REQ_TEXT: Array[String] = ["name", "text", "maker", "date_made", "event", "can_prove", "cannot_prove", "trap_prove", "trap_prove2",
	"over_claim", "also_true", "trap_cannot", "because"]
const DECK_LEN := 8
const CHECKS := 4              ## cards that get the 3-question check per round
const CLOSE_YEARS := 100       ## up to this many years after the event: "close"
const MUCH_YEARS := 1000       ## more than this many years after: "much_later"
const GAP_CLASSES: Array[String] = ["close", "later", "much_later", "undated"]
const LADDER_LEN := 3

static var _cards: Dictionary = {}
static var _order: Array = []
static var _ladders: Array = []
static var _valid := false


static func _load() -> void:
	if not _cards.is_empty():
		return
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not p is Dictionary:
		return
	for c in p.get("cards", []):
		if c is Dictionary and c.has("id"):
			_cards[str(c["id"])] = c
			_order.append(str(c["id"]))
	_ladders = p.get("ladders", [])
	_valid = _validate()


## Every card has the fields the screen reads and every ladder card exists with a made_year (else the screen would crash).
static func _validate() -> bool:
	for id in _order:
		var c: Dictionary = _cards[id]
		if not BINS.has(str(c.get("type", ""))) or not LABELS.has(str(c.get("confidence", ""))):
			return false
		if not c.has("modern") or not c.has("made_year") or not c.has("event_year"):
			return false
		for k in REQ_TEXT:
			if not (c.get(k) is Dictionary):
				return false
	for lad in _ladders:
		if not (lad is Dictionary) or not lad.has("cards") or lad.get("event_year") == null or not (lad.get("event") is Dictionary):
			return false
		for id in lad["cards"]:
			var c: Dictionary = _cards.get(str(id), {})
			if c.is_empty() or c.get("made_year") == null:
				return false
	return true


static func all_ids() -> Array:
	_load()
	return _order.duplicate()


static func card(id: String) -> Dictionary:
	_load()
	return _cards.get(id, {})


static func ladders() -> Array:
	_load()
	return _ladders


static func playable() -> bool:
	_load()
	return _valid and _order.size() >= DECK_LEN and not _ladders.is_empty()


static func ids_of_type(t: String) -> Array:
	_load()
	var out: Array = []
	for id in _order:
		if str(_cards[id]["type"]) == t:
			out.append(id)
	return out


## Deterministic Fisher-Yates shuffle (own RNG, so a seed always gives the same order).
static func shuffled(a: Array, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var out := a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


# ---- sorting ---------------------------------------------------------------------------------------

## DECK_LEN card ids; one card of every bin is always in, the rest are random.
static func make_deck(seed: int, n: int = DECK_LEN) -> Array:
	_load()
	var deck: Array = []
	for b in BINS:
		var pool := shuffled(ids_of_type(b), seed + deck.size() + 1)
		if not pool.is_empty():
			deck.append(pool[0])
	var rest: Array = []
	for id in shuffled(_order, seed):
		if not deck.has(id):
			rest.append(id)
	while deck.size() < mini(n, _order.size()) and not rest.is_empty():
		deck.append(rest.pop_front())
	return shuffled(deck, seed + 99)


static func bin_ok(id: String, bin: String) -> bool:
	return str(card(id).get("type", "")) == bin


## Cards that get the check: the first CHECKS of a seeded shuffle of the deck.
static func pick_checks(deck: Array, seed: int, n: int = CHECKS) -> Array:
	var s := shuffled(deck, seed + 7)
	return s.slice(0, mini(n, s.size()))


# ---- time ------------------------------------------------------------------------------------------

## Years from the event to the making of the source. There is NO year 0, so crossing from BCE to CE is one year fewer.
static func years_after(event_year: int, made_year: int) -> int:
	var d := made_year - event_year
	if event_year < 0 and made_year > 0:
		d -= 1
	return d


static func gap_class(c: Dictionary) -> String:
	if c.get("made_year") == null or c.get("event_year") == null:
		return "undated"
	var d := years_after(int(c["event_year"]), int(c["made_year"]))
	if d <= CLOSE_YEARS:
		return "close"
	if d <= MUCH_YEARS:
		return "later"
	return "much_later"


## Years after the event, or -1 when there is no single event or no date.
static func gap_years(c: Dictionary) -> int:
	if c.get("made_year") == null or c.get("event_year") == null:
		return -1
	return years_after(int(c["event_year"]), int(c["made_year"]))


# ---- per-card check --------------------------------------------------------------------------------

## Three questions. "kind": "when" (options are gap classes, key only, shuffled), "prove" or "cannot" (options carry bilingual text).
## Each question: {"kind", "options": Array of {"key"} or {"text"}, "answer": index}. Option order is seeded.
## prove:  right = can_prove, wrong = trap_prove, trap_prove2 (all positive statements of similar form).
## cannot: right = over_claim (a claim beyond the source), wrong = trap_cannot, also_true (both true). No option is shared
## between prove and cannot, so answering one never gives the other away by elimination.
static func make_check(id: String, seed: int) -> Dictionary:
	var c := card(id)
	if c.is_empty():
		return {}
	var q1_opts: Array = []
	for i in shuffled([0, 1, 2, 3], seed + 3):
		q1_opts.append({"key": GAP_CLASSES[int(i)]})
	var ans1 := 0
	for i in q1_opts.size():
		if str(q1_opts[i]["key"]) == gap_class(c):
			ans1 = i
	var q1 := {"kind": "when", "options": q1_opts, "answer": ans1}
	var q2 := _text_question("prove", [c["can_prove"], c["trap_prove"], c["trap_prove2"]], seed + 1)
	var q3 := _text_question("cannot", [c["over_claim"], c["trap_cannot"], c["also_true"]], seed + 2)
	return {"id": id, "qs": [q1, q2, q3]}


## texts[0] is the right option; the others are wrong. Returns the shuffled question.
static func _text_question(kind: String, texts: Array, seed: int) -> Dictionary:
	var idx := shuffled([0, 1, 2], seed)
	var opts: Array = []
	for i in idx:
		opts.append({"text": texts[int(i)]})
	return {"kind": kind, "options": opts, "answer": idx.find(0)}


static func score_check(chk: Dictionary, answers: Array) -> int:
	var pts := 0
	var qs: Array = chk.get("qs", [])
	for i in qs.size():
		if i < answers.size() and int(answers[i]) == int(qs[i]["answer"]):
			pts += 1
	return pts


# ---- reliability ladder ----------------------------------------------------------------------------

## Card ids ordered by closeness to the event: smallest |made_year - event_year| first (ties: earlier made_year).
static func ladder_order(ids: Array, event_year: int) -> Array:
	var out := ids.duplicate()
	out.sort_custom(func(a, b):
		var ya := int(card(str(a)).get("made_year", 0))
		var yb := int(card(str(b)).get("made_year", 0))
		var da := absi(ya - event_year)
		var db := absi(yb - event_year)
		if da != db:
			return da < db
		return ya < yb)
	return out


static func make_ladder(seed: int, which: int = -1) -> Dictionary:
	_load()
	if _ladders.is_empty() or not _valid:
		return {}
	var lad: Dictionary = _ladders[(which if which >= 0 else absi(seed)) % _ladders.size()]
	var ans := ladder_order(lad["cards"], int(lad["event_year"]))
	var start := shuffled(ans, seed)
	var tries := 0
	while start == ans and tries < 8:
		tries += 1
		start = shuffled(ans, seed + tries * 31)
	if start == ans:    # a tiny deck can shuffle back to the answer: rotate it
		start = ans.slice(1) + ans.slice(0, 1)
	return {"id": str(lad["id"]), "event": lad["event"], "event_year": int(lad["event_year"]), "ids": start, "answer": ans}


## One point per source in the right place (up to LADDER_LEN).
static func score_ladder(placed: Array, answer: Array) -> int:
	var pts := 0
	for i in answer.size():
		if i < placed.size() and str(placed[i]) == str(answer[i]):
			pts += 1
	return pts


# ---- totals ----------------------------------------------------------------------------------------

static func max_points(deck_n: int, checks_n: int) -> int:
	return deck_n + 3 * checks_n + LADDER_LEN


static func stars(points: int, max_pts: int) -> int:
	if max_pts <= 0:
		return 0
	var pct := float(points) * 100.0 / float(max_pts)
	if pct >= 85.0:
		return 3
	if pct >= 60.0:
		return 2
	if pct >= 35.0:
		return 1
	return 0
