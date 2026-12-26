extends RefCounted
## Nhat ky hoc tap: which days the pupil did something, and the gentle weekly goals built on that.
## Preload this file; it has no class_name:   const Journal := preload("res://src/core/journal.gd")
##
## Recording: one line, Journal.touch("daily") etc. (kinds in KINDS). Stored in the local save under
## the key "journal" = {"days": {"<day number>": {kind: count}}, "codex_n": int, "done_n": int}.
## Days are the whole local-calendar day numbers of core/srs.gd (SRS.day_number), at most MAX_DAYS kept.
## Cards read ("card") and episodes passed ("ep") are not touched by anyone: they are noticed as the
## growth of the codex / done lists whenever touch() or sync() runs (the first run only sets the baseline).
## Older play is shown too, as far as the save knows it: the daily-challenge days (daily_last / daily_streak)
## and today's daily set. Nothing here ranks, scores or blames: a quiet day is just a day without a stamp.
## All logic takes an optional save dictionary (`sv`, default = the live Save) so it can be unit tested.

const SRS := preload("res://src/core/srs.gd")
const Learn := preload("res://src/core/learn.gd")
const KEY := "journal"
const MAX_DAYS := 400
## Stamp priority = order here (the first kind a day has gives the stamp its picture).
const KINDS := ["daily", "battle", "ep", "review", "duel", "card", "quiz"]
## Days with one of these count as a day of revising.
const REVISE := ["daily", "review", "quiz", "duel"]
const GOAL_DAYS := 3
const GOAL_CARDS := 2
const GOAL_EPS := 1


static func _sv(sv: Variant) -> Dictionary:
	return sv if sv is Dictionary else Save.d


## The stored structure, repaired if the save holds something odd.
static func _data(sv: Variant = null) -> Dictionary:
	var s := _sv(sv)
	var j: Variant = s.get(KEY)
	if not (j is Dictionary) or not (j.get("days") is Dictionary):
		j = {"days": {}}
		s[KEY] = j
	return j


static func _mark_dirty(sv: Variant) -> void:
	if not (sv is Dictionary):
		Save.set_v(KEY, Save.d[KEY])


## Record that something of `kind` happened today (or on `day`). Cheap; safe to call often.
static func touch(kind: String, day: int = -1, sv: Variant = null) -> void:
	if not KINDS.has(kind):
		return
	var d := day if day >= 0 else SRS.day_number()
	sync(d, sv)
	_add(_data(sv), d, kind, 1)
	_mark_dirty(sv)


static func _add(j: Dictionary, day: int, kind: String, n: int) -> void:
	var days: Dictionary = j["days"]
	var k := str(day)
	if not (days.get(k) is Dictionary):
		days[k] = {}
	var e: Dictionary = days[k]
	e[kind] = int(e.get(kind, 0)) + n
	if days.size() > MAX_DAYS:
		var keys: Array = days.keys().map(func(x): return int(x))
		keys.sort()
		for i in days.size() - MAX_DAYS:
			days.erase(str(keys[i]))


## Credit new codex cards and finished episodes (growth since last time) to `day`.
static func sync(day: int = -1, sv: Variant = null) -> void:
	var s := _sv(sv)
	var d := day if day >= 0 else SRS.day_number()
	var j := _data(sv)
	var cards: Variant = s.get("codex", [])
	var done: Variant = s.get("done", {})
	var cn: int = (cards as Array).size() if cards is Array else 0
	var dn: int = (done as Dictionary).size() if done is Dictionary else 0
	for pair in [["codex_n", cn, "card"], ["done_n", dn, "ep"]]:
		var base: int = int(j.get(pair[0], -1))
		if base >= 0 and int(pair[1]) > base:
			_add(j, d, str(pair[2]), int(pair[1]) - base)
		j[pair[0]] = int(pair[1])
	_mark_dirty(sv)


## Every known day as {day number: {kind: count}}: what was recorded, plus what older keys reveal.
static func entries(sv: Variant = null) -> Dictionary:
	var s := _sv(sv)
	var out: Dictionary = {}
	var days: Dictionary = (s.get(KEY, {}) as Dictionary).get("days", {}) if s.get(KEY) is Dictionary else {}
	for k in days:
		if days[k] is Dictionary and str(k).is_valid_int():
			var e := {}
			for kind in days[k]:
				if KINDS.has(str(kind)) and int(days[k][kind]) > 0:
					e[str(kind)] = int(days[k][kind])
			if not e.is_empty():
				out[int(k)] = e
	# daily-challenge days: the streak run that ends on daily_last was played one challenge per day
	var last := int(s.get("daily_last", -10))
	var run := mini(int(s.get("daily_streak", 0)), mini(int(s.get("daily_total", 0)), MAX_DAYS))
	if last > 0:
		if run < 1 and int(s.get("daily_total", 0)) > 0:
			run = 1
		for i in run:
			_derive(out, last - i, "daily", 1)
	var ds: Variant = s.get("daily_set")
	if ds is Dictionary and int(ds.get("done", 0)) > 0:
		_derive(out, int(ds.get("day", -1)), "quiz", int(ds["done"]))
	return out


static func _derive(out: Dictionary, day: int, kind: String, n: int) -> void:
	if day <= 0:
		return
	if not out.has(day):
		out[day] = {}
	if not (out[day] as Dictionary).has(kind):
		out[day][kind] = n


## The kinds of an entry in stamp order.
static func kinds_of(e: Dictionary) -> Array:
	return KINDS.filter(func(k): return e.has(k))


static func stamped(day: int, sv: Variant = null) -> bool:
	return entries(sv).has(day)


## Number of days with a stamp.
static func total_days(sv: Variant = null) -> int:
	return entries(sv).size()


## Days in a row with a stamp, counted back from `today`; a quiet today does not break it yet
## (the run through yesterday still counts), so nobody loses a streak by opening the game in the morning.
static func streak(today: int, sv: Variant = null) -> int:
	var e := entries(sv)
	var d := today if e.has(today) else today - 1
	var n := 0
	while e.has(d):
		n += 1
		d -= 1
	return n


# ---- weekly goals (the week starts on Monday and resets by itself) -------------------------------

## 0 = Monday ... 6 = Sunday. Day 0 (1970-01-01) was a Thursday.
static func weekday(day: int) -> int:
	return posmod(day + 3, 7)


static func week_start(day: int) -> int:
	return day - weekday(day)


## {days: revising days so far (in "Chơi thôi" days with a battle count too), cards: new cards read, eps: episodes passed} for the week of `day`.
static func week_progress(day: int, sv: Variant = null) -> Dictionary:
	var e := entries(sv)
	var start := week_start(day)
	var out := {"days": 0, "cards": 0, "eps": 0}
	var kinds := REVISE if Learn.on({}, sv) else REVISE + ["battle"]
	for d in range(start, start + 7):
		if not e.has(d):
			continue
		var en: Dictionary = e[d]
		if kinds.any(func(k): return en.has(k)):
			out["days"] += 1
		out["cards"] += int(en.get("card", 0))
		out["eps"] += int(en.get("ep", 0))
	return out


## In "Chơi thôi" the first goal is "play_days", which battles fill, instead of "days" (revising).
## Goals of the week: [{id, have (capped at goal), goal, done}] in a fixed order.
static func week_goals(day: int, sv: Variant = null) -> Array:
	var p := week_progress(day, sv)
	var out: Array = []
	for g in [["days", GOAL_DAYS], ["cards", GOAL_CARDS], ["eps", GOAL_EPS]]:
		var have := int(p[g[0]])
		out.append({"id": "play_days" if g[0] == "days" and not Learn.on({}, sv) else g[0], "have": mini(have, int(g[1])), "goal": int(g[1]), "done": have >= int(g[1])})
	return out


# ---- calendar helpers (local-calendar days, consistent with SRS.day_number) ----------------------

static func is_leap(y: int) -> bool:
	return (y % 4 == 0 and y % 100 != 0) or y % 400 == 0


static func days_in_month(y: int, m: int) -> int:
	if m == 2:
		return 29 if is_leap(y) else 28
	return 30 if [4, 6, 9, 11].has(m) else 31


## {year, month, day} of a day number.
static func ymd(day: int) -> Dictionary:
	var d := Time.get_date_dict_from_unix_time(day * 86400)
	return {"year": int(d["year"]), "month": int(d["month"]), "day": int(d["day"])}


static func day_of(y: int, m: int, d: int) -> int:
	return SRS.day_number({"year": y, "month": m, "day": d})


## Month before / after (year, month) as [year, month].
static func shift_month(y: int, m: int, by: int) -> Array:
	var idx := y * 12 + (m - 1) + by
	return [floori(float(idx) / 12.0), posmod(idx, 12) + 1]
