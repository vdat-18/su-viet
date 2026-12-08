extends RefCounted
## Seasonal / holiday events from src/data/seasons.json. Static helper, no class_name:
##   const Seasons = preload("res://src/core/seasons.gd")
##   Seasons.active(Today.today_date()) -> {} or the event dictionary plus "soon" (bool) and "days_to" (int).
## Event: {id, draft, badge, title{vi,en}, rule, story{vi,en}, quiz{q, choices[3], correct, why}}.
## rule: {type:"solar", from:[m,d], to:[m,d]} or {type:"lunar", days:N, start:{"2026":[m,d], ...}} (solar date of the first day).
## All entries are AI drafts (draft: true) until a teacher reviews them. Date logic is pure (date injected).
## Progress: Save key "seasons_done" = array of "<id>@<year>" strings (see mark_done). No edit to Save._defaults.

const PATH := "res://src/data/seasons.json"
const SOON_DAYS := 3
const DONE_KEY := "seasons_done"

static var _loaded := false
static var _events: Array = []


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (parsed is Dictionary):
		push_warning("seasons: cannot read " + PATH)
		return
	for e: Variant in (parsed as Dictionary).get("events", []):
		if e is Dictionary and e.has("id") and e.has("rule") and e.has("title"):
			_events.append(e)


static func all() -> Array:
	_load()
	return _events


static func get_event(id: String) -> Dictionary:
	for e: Dictionary in all():
		if e["id"] == id:
			return e
	return {}


## Years the lunar table covers (union over lunar events), sorted.
static func table_years() -> Array:
	var ys: Array = []
	for e: Dictionary in all():
		var r: Dictionary = e["rule"]
		if r.get("type", "") == "lunar":
			for k: String in r.get("start", {}):
				if not ys.has(int(k)):
					ys.append(int(k))
	ys.sort()
	return ys


## Day number (days since 1970-01-01, proleptic Gregorian); pure arithmetic, no engine time calls.
@warning_ignore("integer_division")
static func day_num(y: int, m: int, d: int) -> int:
	var yy := y - (1 if m <= 2 else 0)
	var era := (yy if yy >= 0 else yy - 399) / 400
	var yoe := yy - era * 400
	var mp := (m + 9) % 12
	var doy := (153 * mp + 2) / 5 + d - 1
	var doe := yoe * 365 + yoe / 4 - yoe / 100 + doy
	return era * 146097 + doe - 719468


## Normalise {d,m,y} or {day,month,year} to {d,m,y}.
static func norm(date: Dictionary) -> Dictionary:
	return {
		"d": int(date.get("d", date.get("day", 0))),
		"m": int(date.get("m", date.get("month", 0))),
		"y": int(date.get("y", date.get("year", 0))),
	}


## Occurrence of event `e` in year `y`: {start, end} day numbers, or {} when the year is not covered.
static func occurrence(e: Dictionary, y: int) -> Dictionary:
	var r: Dictionary = e["rule"]
	if r.get("type", "") == "solar":
		var f: Array = r["from"]
		var t: Array = r.get("to", f)
		return {"start": day_num(y, int(f[0]), int(f[1])), "end": day_num(y, int(t[0]), int(t[1]))}
	if r.get("type", "") == "lunar":
		var st: Variant = (r.get("start", {}) as Dictionary).get(str(y))
		if st is Array and (st as Array).size() == 2:
			var s := day_num(y, int(st[0]), int(st[1]))
			return {"start": s, "end": s + maxi(1, int(r.get("days", 1))) - 1}
	return {}


## The event happening on `date`, or one starting within SOON_DAYS days. Empty when none.
## Result = a copy of the event + "soon" (false = happening now) + "days_to" (0 when now).
## An event happening now beats one that is only coming up; ties go to the earlier start.
static func active(date: Dictionary) -> Dictionary:
	var dt := norm(date)
	if int(dt["m"]) < 1 or int(dt["m"]) > 12 or int(dt["d"]) < 1 or int(dt["d"]) > 31:
		return {}
	var n := day_num(int(dt["y"]), int(dt["m"]), int(dt["d"]))
	var best: Dictionary = {}
	var best_key := 1 << 30
	for e: Dictionary in all():
		for y in [int(dt["y"]) - 1, int(dt["y"]), int(dt["y"]) + 1]:
			var o := occurrence(e, y)
			if o.is_empty():
				continue
			var key := -1
			var soon := false
			var to := 0
			if n >= int(o["start"]) and n <= int(o["end"]):
				key = 0
			elif n < int(o["start"]) and int(o["start"]) - n <= SOON_DAYS:
				soon = true
				to = int(o["start"]) - n
				key = to
			if key < 0:
				continue
			if not soon:
				key = -1000  # happening now always wins
			if key < best_key:
				best_key = key
				best = e.duplicate(true)
				best["soon"] = soon
				best["days_to"] = to
				best["year"] = y  # year the occurrence starts in
	return best


# ---- progress (Save) --------------------------------------------------------------------------

static func _key(id: String, year: int) -> String:
	return id if year <= 0 else "%s@%d" % [id, year]


## True the first time; remembers that the pupil finished the event (per year when `year` > 0).
static func mark_done(id: String, year: int = 0) -> bool:
	var list: Array = (Save.get_v(DONE_KEY, []) as Array).duplicate()
	var k := _key(id, year)
	if list.has(k):
		return false
	list.append(k)
	Save.set_v(DONE_KEY, list)
	Save.save()
	return true


static func is_done(id: String, year: int = 0) -> bool:
	var v: Variant = Save.get_v(DONE_KEY, [])
	return v is Array and (v as Array).has(_key(id, year))


## Badge for finishing an event. badges.gd computes badges from fixed DEFS, so it cannot be hooked
## without editing it: this only stores the progress and returns the badge id on first completion ("" otherwise).
static func award(id: String, year: int = 0) -> String:
	if mark_done(id, year):
		return str(get_event(id).get("badge", ""))
	return ""


## Number of distinct holidays ever finished (any year).
static func done_count() -> int:
	var seen: Dictionary = {}
	var v: Variant = Save.get_v(DONE_KEY, [])
	if v is Array:
		for k: Variant in v:
			seen[str(k).get_slice("@", 0)] = true
	return seen.size()
