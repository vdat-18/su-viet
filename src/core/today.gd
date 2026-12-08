extends RefCounted
## "This day in history": events from src/data/today.json by solar day and month. Static helper, no class_name:
##   const Today = preload("res://src/core/today.gd")
##   Today.todays_events() -> Array of event dictionaries for the real date (for a main-menu banner)
## Event: {id, d, m, y, kind ("true" | "legend"), episode, card, title{vi,en}, text{vi,en}, source, note{vi,en}, check}.
## All entries are AI drafts (check: true) until a teacher reviews them. Reads nothing from the save.

const PATH := "res://src/data/today.json"

static var _loaded := false
static var _events: Array = []


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (parsed is Dictionary):
		push_warning("today: cannot read " + PATH)
		return
	for e: Variant in (parsed as Dictionary).get("events", []):
		if e is Dictionary and _valid(e):
			_events.append(e)


static func _valid(e: Dictionary) -> bool:
	for k in ["id", "d", "m", "y", "title", "text"]:
		if not e.has(k):
			return false
	return int(e["m"]) >= 1 and int(e["m"]) <= 12 and int(e["d"]) >= 1 and int(e["d"]) <= 31


static func all_events() -> Array:
	_load()
	return _events


static func get_event(id: String) -> Dictionary:
	for e: Dictionary in all_events():
		if e["id"] == id:
			return e
	return {}


## Real date from the system clock: {d, m, y}.
static func today_date() -> Dictionary:
	var t := Time.get_date_dict_from_system()
	return {"d": int(t["day"]), "m": int(t["month"]), "y": int(t["year"])}


## Events on a given day and month, oldest year first.
static func events_on(d: int, m: int) -> Array:
	var out: Array = []
	for e: Dictionary in all_events():
		if int(e["d"]) == d and int(e["m"]) == m:
			out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["y"]) < int(b["y"]))
	return out


## Events for today's real date.
static func todays_events() -> Array:
	var t := today_date()
	return events_on(int(t["d"]), int(t["m"]))


## Whole days from (d, m, y) until the next occurrence of day/month `to_d`/`to_m` (0 = same day), or -1 if none.
static func days_until(d: int, m: int, y: int, to_d: int, to_m: int) -> int:
	var from_u := _unix(d, m, y)
	if from_u < 0:
		return -1
	var best := -1
	for yy in [y, y + 1, y + 2, y + 3, y + 4]:  # a few years ahead, so 29 Feb can still be found
		var u := _unix(to_d, to_m, yy)
		if u >= from_u:
			best = int((u - from_u) / 86400)
			break
	return best


static func _unix(d: int, m: int, y: int) -> int:
	if m < 1 or m > 12 or d < 1 or d > days_in_month(m, y):
		return -1  # (Time.get_unix_time_from_datetime_dict raises an engine error on such dates)
	var dt := {"year": y, "month": m, "day": d, "hour": 12, "minute": 0, "second": 0}
	return Time.get_unix_time_from_datetime_dict(dt)


static func days_in_month(m: int, y: int) -> int:
	if m == 2:
		return 29 if (y % 4 == 0 and y % 100 != 0) or y % 400 == 0 else 28
	return 30 if m in [4, 6, 9, 11] else 31


## The next days that have events, after (and not including) the given day: [{days, d, m, events}] up to `limit` days.
static func upcoming(d: int, m: int, y: int, limit: int = 5) -> Array:
	var seen: Dictionary = {}  # "d/m" -> true
	var rows: Array = []
	for e: Dictionary in all_events():
		var key := "%d/%d" % [int(e["d"]), int(e["m"])]
		if seen.has(key):
			continue
		seen[key] = true
		var n := days_until(d, m, y, int(e["d"]), int(e["m"]))
		if n > 0:
			rows.append({"days": n, "d": int(e["d"]), "m": int(e["m"]), "events": events_on(int(e["d"]), int(e["m"]))})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["days"]) < int(b["days"]))
	return rows.slice(0, limit)


## Date shifted by `delta` days: {d, m, y}.
static func shift(d: int, m: int, y: int, delta: int) -> Dictionary:
	var u := _unix(d, m, y)
	if u < 0:
		return {"d": d, "m": m, "y": y}
	var t := Time.get_date_dict_from_unix_time(u + delta * 86400)
	return {"d": int(t["day"]), "m": int(t["month"]), "y": int(t["year"])}


## One-line text for a banner: the first event of today (localized with Loc), or "" when there is none.
static func banner_text(events: Array = []) -> String:
	var list: Array = events if not events.is_empty() else todays_events()
	if list.is_empty():
		return ""
	var first: Dictionary = list[0]
	var line := "%d/%d/%d: %s" % [int(first["d"]), int(first["m"]), int(first["y"]), Loc.pick(first["title"])]
	if list.size() > 1:
		return Loc.t("td_banner_more") % [line, list.size() - 1]
	return line
