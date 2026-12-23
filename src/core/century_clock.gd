extends RefCounted
## "Dong ho the ky" (century clock) core. Pure and deterministic: no nodes, no Save access, no autoload.
## Trains the time skills of the 2018 History and Geography programme: which century a year is in,
## BCE / CE (there is NO year 0), and the distance between years. All dates come from src/data/guess_year.json
## and src/data/today.json (read only); every answer is computed by formula, no new historical fact is added.
##   const CC := preload("res://src/core/century_clock.gd")
##   CC.century_of(938)            -> {"n": 10, "bce": false}      CC.roman(10) -> "X"
##   CC.years_between(-111, 938)   -> 1048  (crossing the era: one year fewer, no year 0)
##   CC.make_century(seed, 8, legend), CC.make_ago(seed, 8, legend), CC.make_span(seed, 8, legend)
## Rounds (make_*): the optional `now` argument of make_ago / make_round sets the "years ago" target year.
## Rounds: Array of question dictionaries, each with "type": "century" | "ago" | "span".
## "legend" mode also uses the disputed dates (labelled "disputed": a traditional date), normal mode only verified ones.
## Draft, needs a teacher's review: docs/research/century_clock.md.

const GUESS_PATH := "res://src/data/guess_year.json"
const TODAY_PATH := "res://src/data/today.json"
const NOW := 2025            ## default "years ago" target year; the screen passes the system year (a `now` argument keeps tests fixed)
const MIN_POOL := 4          ## fewest usable events a round needs
const ROUND_LEN := 8
const SPAN_LIMIT := 100      ## span groups: below 100 years / 100 years or more
const TYPES: Array[String] = ["century", "ago", "span"]

static var _events: Dictionary = {}   ## id -> event
static var _order: Array = []         ## ids in file order


## ---- data ---------------------------------------------------------------------------------------

static func _load() -> void:
	if not _events.is_empty():
		return
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(GUESS_PATH))
	if p is Dictionary:
		for e in p.get("events", []):
			var y := int(e.get("year", 0))
			if y == 0:
				continue
			var label := str(e.get("label", ""))
			if label != "true" and label != "disputed":
				continue
			var yt := int(e.get("year_to", y))
			if century_of(y) != century_of(yt):
				continue   # a range that straddles a century boundary has no single answer
			_add({"id": str(e["id"]), "year": y, "year_to": yt, "label": label, "text": e["text"],
				"why": e.get("why", {}), "src": "guess_year"})
	var t: Variant = JSON.parse_string(FileAccess.get_file_as_string(TODAY_PATH))
	if t is Dictionary:
		for e in t.get("events", []):
			if str(e.get("kind", "")) != "true" or int(e.get("y", 0)) == 0:
				continue
			_add({"id": "td_" + str(e["id"]), "year": int(e["y"]), "year_to": int(e["y"]), "label": "true",
				"text": e["text"], "why": {}, "src": "today"})


static func _add(ev: Dictionary) -> void:
	_events[ev["id"]] = ev
	_order.append(ev["id"])


static func event(id: String) -> Dictionary:
	_load()
	return _events.get(id, {})


## Ids usable in a round: verified ones always, disputed ones only in legend mode.
static func pool(legend: bool) -> Array:
	_load()
	var out: Array = []
	for id in _order:
		if legend or str(_events[id]["label"]) == "true":
			out.append(id)
	return out


static func disputed_ids(exact_only: bool = false) -> Array:
	_load()
	var out: Array = []
	for id in _order:
		if str(_events[id]["label"]) == "disputed" and (not exact_only or not has_range(str(id))):
			out.append(id)
	return out


## True when the data gives a range of years (sources differ): its single "year" is only the start of the range.
static func has_range(id: String) -> bool:
	var ev := event(id)
	return not ev.is_empty() and int(ev["year_to"]) != int(ev["year"])


## Events for a round. exact_only drops ranged dates (ago / span rounds need one exact year);
## no_today drops the today.json events, whose text already states the full date (the century question would be trivial).
static func usable(legend: bool, exact_only: bool = false, no_today: bool = false) -> Array:
	var out: Array = []
	for id in pool(legend):
		var ev := event(str(id))
		if exact_only and has_range(str(id)):
			continue
		if no_today and str(ev["src"]) == "today":
			continue
		out.append(id)
	return out


## Enough events for all three round types in this mode.
static func playable(legend: bool) -> bool:
	return usable(legend, true, false).size() >= MIN_POOL and usable(legend, false, true).size() >= MIN_POOL


## ---- time arithmetic ------------------------------------------------------------------------------

static func roman(n: int) -> String:
	var vals := [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
	var syms := ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
	var out := ""
	var x := n
	for i in vals.size():
		while x >= int(vals[i]):
			out += str(syms[i])
			x -= int(vals[i])
	return out


## Century of a year. Year 1..100 is century I, 101..200 is II ... ; 1 BCE..100 BCE is I BCE ... Year 0 does not exist: n = 0.
static func century_of(year: int) -> Dictionary:
	if year == 0:
		return {"n": 0, "bce": false}
	var a := absi(year)
	return {"n": (a - 1) / 100 + 1, "bce": year < 0}


## Distance in years between two years, a <= b. There is no year 0, so crossing from BCE to CE loses one year.
static func years_between(a: int, b: int) -> int:
	var lo := mini(a, b)
	var hi := maxi(a, b)
	if lo < 0 and hi > 0:
		return hi - lo - 1
	return hi - lo


static func years_ago(year: int, now: int = NOW) -> int:
	return years_between(year, now)


static func crosses_era(a: int, b: int) -> bool:
	return mini(a, b) < 0 and maxi(a, b) > 0


## Parts of the century step "938 = 9 x 100 + 38": {"q": 9, "r": 38, "edge": r == 0}.
static func century_parts(year: int) -> Dictionary:
	var a := absi(year)
	return {"q": a / 100, "r": a % 100, "edge": a % 100 == 0}


## ---- seeded helpers (same generator as the other rounds) ------------------------------------------

static func _next(state: int) -> int:
	return (state * 1103515245 + 12345) & 0x7fffffff


static func shuffled(arr: Array, seed: int) -> Array:
	var a: Array = arr.duplicate()
	var s := (absi(seed) * 2654435761 + 977) & 0x7fffffff
	for i in range(a.size() - 1, 0, -1):
		s = _next(s)
		var j := (s >> 8) % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
	return a


static func _year(id: String) -> int:
	return int(event(id)["year"])


## n distinct events with distinct years. Normal mode: one BCE event, and in about half of the rounds one "boundary" year (..00, ..01) when
## the data has them (the verified BCE events are all in century II BCE, see docs/research/century_clock.md); legend mode: about half of the round is disputed dates.
static func pick_events(seed: int, n: int, legend: bool, exclude: Array = [], exact_only: bool = false, no_today: bool = false) -> Array:
	var all := usable(legend, exact_only, no_today)
	var out: Array = []
	var years := {}
	for id in exclude:
		years[_year(str(id))] = true
	var add := func(id: String) -> void:
		var y := _year(id)
		if out.size() < n and not years.has(y) and not out.has(id) and not exclude.has(id):
			years[y] = true
			out.append(id)
	if legend:
		var dis := shuffled(disputed_ids(exact_only), seed * 3 + 1)
		for id in dis:
			if out.size() >= (n + 1) / 2:
				break
			add.call(str(id))
	else:
		for id in shuffled(all, seed * 5 + 2):
			if _year(str(id)) < 0:
				add.call(str(id))
				break
	if (_next(seed * 31 + 17) >> 11) % 2 == 0:   # the boundary-year trap in about half of the rounds, not every one
		for id in shuffled(all, seed * 7 + 3):
			var m := absi(_year(str(id))) % 100
			if m == 0 or m == 1:
				add.call(str(id))
				break
	for id in shuffled(all, seed):
		add.call(str(id))
	return shuffled(out, seed * 11 + 9)


## ---- round 1: which century? ----------------------------------------------------------------------

static func make_century(seed: int, n: int = ROUND_LEN, legend: bool = false) -> Array:
	var out: Array = []
	for id in pick_events(seed, n, legend, [], false, true):
		var y := _year(str(id))
		var c := century_of(y)
		out.append({"type": "century", "ev": str(id), "year": y, "answer": int(c["n"]), "bce": bool(c["bce"]),
			"parts": century_parts(y)})
	return out


## ---- round 2: how many years ago / between two events -----------------------------------------------

## Three distinct positive options; the first wrong one is the typical slip (`slip`), the rest are digit-sized errors.
static func make_options(answer: int, slip: int, seed: int) -> Dictionary:
	var cands: Array = []
	if slip > 0 and slip != answer:
		cands.append(slip)
	for d in shuffled([10, -10, 100, -100, 1, -1], seed):
		var v: int = answer + int(d)
		if v > 0 and v != answer and not cands.has(v):
			cands.append(v)
	var opts: Array = [answer]
	for v in cands:
		if opts.size() >= 3:
			break
		opts.append(v)
	opts = shuffled(opts, seed * 13 + 5)
	return {"options": opts, "answer": opts.find(answer)}


static func make_ago(seed: int, n: int = ROUND_LEN, legend: bool = false, now: int = NOW) -> Array:
	var between_count := n / 3
	var singles := pick_events(seed, n - between_count, legend, [], true)
	var out: Array = []
	var used: Array = singles.duplicate()
	var bi := 0
	var si := 0
	for q in n:
		var qs := seed * 101 + q * 17 + 4
		if q % 3 == 2 and bi < between_count:
			var pr := _pick_pair(qs, legend, bi % 2 == 0, used)
			bi += 1
			if pr.is_empty():
				continue
			used.append_array(pr)
			var ya := _year(str(pr[0]))
			var yb := _year(str(pr[1]))
			var ans := years_between(ya, yb)
			var cross := crosses_era(ya, yb)
			var o := make_options(ans, ans + 1, qs)   # typical slip: counted both ends / forgot there is no year 0
			out.append({"type": "ago", "form": "between", "a": str(pr[0]), "b": str(pr[1]), "ya": ya, "yb": yb,
				"value": ans, "cross": cross, "now": now, "options": o["options"], "answer": o["answer"]})
		elif si < singles.size():
			var id := str(singles[si])
			si += 1
			var y := _year(id)
			var ans := years_ago(y, now)
			var o := make_options(ans, ans + 1, qs)
			out.append({"type": "ago", "form": "now", "ev": id, "year": y, "value": ans, "cross": y < 0, "now": now,
				"options": o["options"], "answer": o["answer"]})
	return out


## Two events with different years, ordered by year. `cross` asks for a BCE and a CE event when the pool has them.
static func _pick_pair_ids(seed: int, legend: bool, cross: bool, exclude: Array) -> Array:
	var all := usable(legend, true)
	var bce: Array = []
	var ce: Array = []
	for id in shuffled(all, seed):
		if exclude.has(id):
			continue
		if _year(str(id)) < 0:
			bce.append(id)
		else:
			ce.append(id)
	if cross and not bce.is_empty() and not ce.is_empty():
		return _ordered([bce[0], ce[0]])
	var src: Array = bce + ce if not cross else ce
	if src.size() < 2:
		src = bce + ce
	if src.size() < 2:
		return []
	var s2 := shuffled(src, seed + 7)
	for i in range(1, s2.size()):
		if _year(str(s2[i])) != _year(str(s2[0])):
			return _ordered([s2[0], s2[i]])
	return []


static func _pick_pair(seed: int, legend: bool, cross: bool, exclude: Array) -> Array:
	var r := _pick_pair_ids(seed, legend, cross, exclude)
	if r.is_empty():
		r = _pick_pair_ids(seed, legend, cross, [])
	return r


static func _ordered(pair: Array) -> Array:
	if _year(str(pair[0])) <= _year(str(pair[1])):
		return pair
	return [pair[1], pair[0]]


## ---- round 3: span groups ---------------------------------------------------------------------------

## Answer 0 = under 100 years, 1 = 100 years or more. About half of each; in legend mode the first pairs hold a disputed date.
static func make_span(seed: int, n: int = ROUND_LEN, legend: bool = false) -> Array:
	var all := usable(legend, true)
	var dis := disputed_ids(true)
	var out: Array = []
	var seen := {}
	for q in n:
		var want := q % 2
		var base_pool: Array = dis if (legend and q < n / 2 and not dis.is_empty()) else all
		var found: Array = []
		var firsts := shuffled(base_pool, seed * 19 + q * 3 + 1)
		var tries := 0
		for a in firsts:
			var others := shuffled(all, seed * 23 + q * 5 + tries)
			for b in others:
				if _year(str(a)) == _year(str(b)):
					continue
				var pr := _ordered([a, b])
				var key := "%s|%s" % [pr[0], pr[1]]
				if seen.has(key):
					continue
				var sp := years_between(_year(str(pr[0])), _year(str(pr[1])))
				if int(sp >= SPAN_LIMIT) == want:
					found = pr
					break
			tries += 1
			if not found.is_empty() or tries >= 12:
				break
		if found.is_empty():
			found = _pick_pair(seed + q, legend, false, [])
		var ya := _year(str(found[0]))
		var yb := _year(str(found[1]))
		var span := years_between(ya, yb)
		seen["%s|%s" % [found[0], found[1]]] = true
		out.append({"type": "span", "a": str(found[0]), "b": str(found[1]), "ya": ya, "yb": yb, "span": span,
			"cross": crosses_era(ya, yb), "answer": int(span >= SPAN_LIMIT)})
	return shuffled(out, seed * 29 + 1)


static func make_round(type: String, seed: int, n: int = ROUND_LEN, legend: bool = false, now: int = NOW) -> Array:
	match type:
		"ago": return make_ago(seed, n, legend, now)
		"span": return make_span(seed, n, legend)
	return make_century(seed, n, legend)


## Number of cells of the century bar: BCE row, CE row. The BCE row stops at the highest BCE century of the pool
## (normal mode: II BCE only, because the verified BCE events are all in century II BCE).
static func bar_sizes(legend: bool) -> Dictionary:
	var max_bce := 0
	var max_ce := 0
	for id in usable(legend, false, true):
		var c := century_of(_year(str(id)))
		if bool(c["bce"]):
			max_bce = maxi(max_bce, int(c["n"]))
		else:
			max_ce = maxi(max_ce, int(c["n"]))
	return {"bce": maxi(max_bce, 1), "ce": maxi(max_ce, 21)}
