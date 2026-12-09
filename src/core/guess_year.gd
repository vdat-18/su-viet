extends RefCounted
## "Doan nam" (guess the year): event bank, timeline scale, scoring, daily seed, share text.
## Pure static functions, headless-testable:
##   const GY := preload("res://src/core/guess_year.gd")
##   GY.bank() -> Array of events;  GY.score(ev, guess) -> 0..1000;  GY.daily_pick(day) -> 5 events
## Event (src/data/guess_year.json): {id, year, year_to (optional), label ("true" | "disputed"), ep (episode id),
##   cx (codex card id of that episode, the sentence the date comes from), text {vi,en}, why {vi,en} (optional)}.
## Nothing here is invented: every date is a dated sentence of the codex card `cx` of episode `ep`
## (tests/guess_year_tests.gd fails when the episode or card is missing, or when the date is not in the card text).
## A "disputed" event (sources differ, or a traditional / legendary date) shows a range or "about", is scored with
## twice the tolerance, and its distance is measured to the edge of the range (never presented as a certain year).

const PATH := "res://src/data/guess_year.json"
const YEAR_MIN := -2879   # the traditional start of the Hong Bang period (legend)
const YEAR_MAX := 2025
const ROUNDS := 5
const MISS_YEARS := 100   # endless mode ends when a guess is further than this from the answer
const NO_YEAR := -999999
const SOFT_SLACK := 25    # a disputed single year ("about") counts as exact within this many years
const LABELS: Array[String] = ["true", "disputed"]

## Non-linear timeline: [year, position 0..1]. Each era gets room by how much happens in it, so modern
## centuries are not squashed. Piecewise linear between the anchors.
const ANCHORS: Array = [
	[-2879, 0.0], [-258, 0.10], [-179, 0.12], [939, 0.40], [1009, 0.44], [1225, 0.53], [1400, 0.62],
	[1428, 0.64], [1527, 0.71], [1778, 0.80], [1802, 0.82], [1945, 0.92], [2025, 1.0],
]
## Era bands (ids are the period ids of src/data/dynasties.json; names are strings gy_era_<id>).
const BANDS: Array = [
	{"id": "hong_bang", "from": -2879, "to": -258, "kind": "legend"},
	{"id": "thuc", "from": -257, "to": -179, "kind": "disputed"},
	{"id": "bac_thuoc", "from": -178, "to": 938, "kind": "disputed"},
	{"id": "ngo", "from": 939, "to": 1008, "kind": "true"},
	{"id": "ly", "from": 1009, "to": 1224, "kind": "true"},
	{"id": "tran", "from": 1225, "to": 1399, "kind": "true"},
	{"id": "minh_thuoc", "from": 1400, "to": 1427, "kind": "disputed"},
	{"id": "le_so", "from": 1428, "to": 1527, "kind": "true"},
	{"id": "le_trung_hung", "from": 1528, "to": 1777, "kind": "true"},
	{"id": "tay_son", "from": 1778, "to": 1801, "kind": "true"},
	{"id": "nguyen", "from": 1802, "to": 1944, "kind": "true"},
	{"id": "modern", "from": 1945, "to": 2025, "kind": "true"},
]

static var _bank: Array = []
static var _loaded := false


# ---------------------------------------------------------------- bank

static func _bi(d: Variant) -> Dictionary:
	if d is Dictionary:
		return {"vi": str(d.get("vi", "")), "en": str(d.get("en", d.get("vi", "")))}
	return {"vi": str(d), "en": str(d)}


static func valid(e: Variant) -> bool:
	if not (e is Dictionary):
		return false
	var d := e as Dictionary
	for k in ["id", "year", "label", "ep", "text"]:
		if not d.has(k):
			return false
	if not LABELS.has(str(d["label"])):
		return false
	var y := int(d["year"])
	var y2 := int(d.get("year_to", y))
	if y < YEAR_MIN or y2 > YEAR_MAX or y2 < y:
		return false
	var t := _bi(d["text"])
	return t["vi"] != "" and t["en"] != ""


## Every usable event (invalid entries are skipped; the test reports them).
static func bank() -> Array:
	if _loaded:
		return _bank
	_loaded = true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (parsed is Dictionary):
		push_warning("guess_year: cannot read " + PATH)
		return _bank
	for e: Variant in (parsed as Dictionary).get("events", []):
		if valid(e):
			var d := e as Dictionary
			var ev := {
				"id": str(d["id"]), "year": int(d["year"]), "year_to": int(d.get("year_to", d["year"])),
				"range": d.has("year_to") and int(d["year_to"]) != int(d["year"]),
				"label": str(d["label"]), "ep": str(d["ep"]), "cx": str(d.get("cx", "")),
				"text": _bi(d["text"]), "why": _bi(d.get("why", "")),
			}
			_bank.append(ev)
	return _bank


## Problems found in the raw file (empty = fine). Used by the test.
static func problems() -> Array:
	var out: Array = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (parsed is Dictionary):
		return ["cannot read " + PATH]
	var seen := {}
	for e: Variant in (parsed as Dictionary).get("events", []):
		var id := str((e as Dictionary).get("id", "?")) if e is Dictionary else "?"
		if not valid(e):
			out.append("%s: invalid entry" % id)
			continue
		var d := e as Dictionary
		if seen.has(id):
			out.append("%s: duplicate id" % id)
		seen[id] = true
		var ep: Dictionary = Data.episode(str(d["ep"]))
		if ep.is_empty():
			out.append("%s: no source episode '%s'" % [id, d["ep"]])
			continue
		var body := ""
		var found := false
		for c in ep.get("codex", []):
			if str(c.get("id", "")) == str(d.get("cx", "")):
				found = true
				body = str(_bi(c.get("body", ""))["vi"])
		if not found:
			out.append("%s: codex card '%s' not in episode %s" % [id, d.get("cx", ""), d["ep"]])
			continue
		var y := int(d["year"])
		var y2 := int(d.get("year_to", y))
		for yy in [y, y2]:
			if not body.contains(str(absi(int(yy)))):
				out.append("%s: year %d is not written in card %s" % [id, yy, d["cx"]])
		for lang in ["vi", "en"]:
			var txt := str(_bi(d["text"])[lang])
			for yy in [y, y2]:
				if txt.contains(str(absi(int(yy)))) and absi(int(yy)) > 99:
					out.append("%s: the question text gives away the year %d (%s)" % [id, yy, lang])
		if str(d["label"]) == "disputed" and not (d.has("why") and str(_bi(d["why"])["vi"]) != ""):
			out.append("%s: a disputed entry needs a 'why' note" % id)
	return out


# ---------------------------------------------------------------- timeline scale

## Slider position 0..1 -> year (rounded).
static func year_at(t: float) -> int:
	t = clampf(t, 0.0, 1.0)
	for i in range(1, ANCHORS.size()):
		var a: Array = ANCHORS[i - 1]
		var b: Array = ANCHORS[i]
		if t <= float(b[1]):
			var k := (t - float(a[1])) / maxf(float(b[1]) - float(a[1]), 0.000001)
			return roundi(lerpf(float(a[0]), float(b[0]), k))
	return YEAR_MAX


## Year -> slider position 0..1.
static func pos_of(year: int) -> float:
	var y := clampi(year, YEAR_MIN, YEAR_MAX)
	for i in range(1, ANCHORS.size()):
		var a: Array = ANCHORS[i - 1]
		var b: Array = ANCHORS[i]
		if y <= int(b[0]):
			var k := float(y - int(a[0])) / maxf(float(int(b[0]) - int(a[0])), 1.0)
			return lerpf(float(a[1]), float(b[1]), k)
	return 1.0


static func band_of(year: int) -> Dictionary:
	for b: Dictionary in BANDS:
		if year >= int(b["from"]) and year <= int(b["to"]):
			return b
	return BANDS[0] if year < YEAR_MIN else BANDS[BANDS.size() - 1]


## "257 BCE" / "938" ("about" prefix when approx).
static func fmt_year(y: int, approx: bool = false) -> String:
	var s := (Loc.t("gy_bce") % str(-y)) if y < 0 else (Loc.t("gy_ce") % str(y))
	return (Loc.t("gy_about") % s) if approx else s


## The answer text of an event: a range, "about X" for a disputed single year, or the year.
static func fmt_answer(ev: Dictionary) -> String:
	var a := int(ev["year"])
	var b := int(ev["year_to"])
	if a != b:
		if a < 0 and b < 0:
			return Loc.t("gy_bce") % ("%d – %d" % [-a, -b])
		if a > 0 and b > 0:
			return Loc.t("gy_ce") % ("%d – %d" % [a, b])
		return fmt_year(a) + " – " + fmt_year(b)
	return fmt_year(a, str(ev["label"]) == "disputed")


## Typed input: "938", "-207", "207 TCN", "207 bce", "207 tr. CN"... NO_YEAR when it is not a year.
static func parse_year(s: String) -> int:
	var t := s.strip_edges().to_lower()
	if t == "":
		return NO_YEAR
	var neg := t.begins_with("-") or t.contains("tcn") or t.contains("bce") or t.contains("trước")
	var digits := ""
	for ch in t:
		if ch >= "0" and ch <= "9":
			digits += ch
	if digits == "" or digits.length() > 5:
		return NO_YEAR
	var v := int(digits)
	return clampi(-v if neg else v, YEAR_MIN, YEAR_MAX)


# ---------------------------------------------------------------- scoring

## The distance (in years) at which a guess scores 0. Older eras have longer spans, so more room.
static func tolerance(ev: Dictionary) -> int:
	var y := int(ev["year"])
	var base := 40
	if y < -257:
		base = 600
	elif y < 939:
		base = 300
	elif y < 1528:
		base = 150
	elif y < 1885:
		base = 80
	return base * (2 if str(ev["label"]) == "disputed" else 1)


## Years between the guess and the answer (0 inside a range; a disputed single year has a small slack).
static func distance(ev: Dictionary, guess: int) -> int:
	var a := int(ev["year"])
	var b := int(ev["year_to"])
	var d := 0
	if guess < a:
		d = a - guess
	elif guess > b:
		d = guess - b
	if a == b and str(ev["label"]) == "disputed":
		d = maxi(0, d - SOFT_SLACK)
	return d


## 1000 minus a penalty that grows with the distance, scaled by the era's span; 0 at the tolerance.
static func score(ev: Dictionary, guess: int) -> int:
	var d := distance(ev, guess)
	return clampi(roundi(1000.0 * (1.0 - float(d) / float(tolerance(ev)))), 0, 1000)


## Endless mode: a miss is more than MISS_YEARS away.
static func is_miss(ev: Dictionary, guess: int) -> bool:
	return distance(ev, guess) > MISS_YEARS


# ---------------------------------------------------------------- picking

static func _h(day: int, id: String) -> int:
	return ("%d:%s" % [day, id]).hash()


## The daily set: the same for everybody on one date. The bank is cut into n time slices (oldest to newest),
## one event per slice (lowest hash of date + id), shown in hash order.
static func daily_pick(day: int, n: int = ROUNDS) -> Array:
	var b: Array = bank().duplicate()
	b.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["year"]) < int(y["year"]) if int(x["year"]) != int(y["year"]) else str(x["id"]) < str(y["id"]))
	var out: Array = []
	if b.is_empty():
		return out
	n = mini(n, b.size())
	for i in n:
		var lo := b.size() * i / n
		var hi := b.size() * (i + 1) / n
		var best: Dictionary = b[lo]
		for j in range(lo, hi):
			if _h(day, str(b[j]["id"])) < _h(day, str(best["id"])):
				best = b[j]
		out.append(best)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return _h(day, "o" + str(x["id"])) < _h(day, "o" + str(y["id"])))
	return out


## n random distinct events (the game round order).
static func random_pick(n: int, rng: RandomNumberGenerator) -> Array:
	var b: Array = bank().duplicate()
	for i in range(b.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = b[i]
		b[i] = b[j]
		b[j] = t
	return b.slice(0, mini(n, b.size()))


static func day_label(day: int) -> String:
	var d := Time.get_date_dict_from_unix_time(day * 86400)
	return "%02d/%02d/%04d" % [d["day"], d["month"], d["year"]]


# ---------------------------------------------------------------- share text

## Plain ASCII only (no emoji, no diacritics), so no web font shows empty squares.
static func bar(score_v: int) -> String:
	var n := clampi(ceili(float(score_v) / 200.0), 0, 5)
	return "[" + "#".repeat(n) + ".".repeat(5 - n) + "]"


static func share_text(day: int, scores: Array) -> String:
	var total := 0
	var lines: Array[String] = ["Su Viet - Doan nam " + day_label(day)]
	for i in scores.size():
		total += int(scores[i])
		lines.append("%d %s %d" % [i + 1, bar(int(scores[i])), int(scores[i])])
	lines.append("Tong: %d/%d" % [total, scores.size() * 1000])
	return "\n".join(lines)


# ---------------------------------------------------------------- explanation

## One or two sentences shown after the answer: the event's own "why" note, else the sentence(s) of its
## codex card that carry the date (so the explanation is always the game's own wording).
static func explain(ev: Dictionary) -> String:
	var why := Loc.pick(ev.get("why", ""))
	if why != "":
		return why
	var ep: Dictionary = Data.episode(str(ev["ep"]))
	for c in ep.get("codex", []):
		if str(c.get("id", "")) != str(ev.get("cx", "")):
			continue
		var body := Loc.pick(c.get("body", ""))
		var parts := body.split(". ")
		var year_s := str(absi(int(ev["year"])))
		var out: Array[String] = []
		for p in parts:
			var s := str(p).strip_edges()
			if s != "" and not (s.ends_with(".") or s.ends_with("?") or s.ends_with("!")):
				s += "."
			if s.contains(year_s):
				out.append(s)
				break
		if out.is_empty() and parts.size() > 0:
			var s0 := str(parts[0]).strip_edges()
			out.append(s0 if s0.ends_with(".") else s0 + ".")
		return Loc.pick(c.get("title", "")) + ": " + " ".join(out)
	return ""
