extends SceneTree
## Headless unit tests for src/core/journal.gd (date logic, recording, retro derivation, weekly goals).
## Run:  bash tools/godot.sh --headless --path . -s res://tests/journal_tests.gd --quit-after 3000

var J: GDScript = null
var S: GDScript = null
var _pass := 0
var _fail := 0


func _initialize() -> void:
	await process_frame
	J = load("res://src/core/journal.gd")
	S = load("res://src/core/srs.gd")
	var tests: Array[Callable] = [t_months, t_weekday, t_ymd_roundtrip, t_shift, t_touch, t_cap, t_retro, t_streak, t_week, t_sync, t_junk]
	for t in tests:
		var errs: Array = t.call()
		for m in errs:
			_fail += 1
			print("FAIL  %s: %s" % [t.get_method(), m])
		if errs.is_empty():
			_pass += 1
			print("PASS  %s" % t.get_method())
	print("---- %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)


func _d(y: int, m: int, d: int) -> int:
	return S.day_number({"year": y, "month": m, "day": d})


func t_months() -> Array:
	var e: Array = []
	for c in [[2024, 2, 29], [2023, 2, 28], [1900, 2, 28], [2000, 2, 29], [2026, 4, 30], [2026, 12, 31], [2026, 1, 31]]:
		if J.days_in_month(c[0], c[1]) != c[2]:
			e.append("%s should have %d days" % [str(c), c[2]])
	return e


func t_weekday() -> Array:
	var e: Array = []
	# 2026-12-07 is a Monday, 2026-12-13 a Sunday, 2024-02-29 a Thursday, 1970-01-01 a Thursday
	for c in [[2026, 12, 7, 0], [2026, 12, 13, 6], [2024, 2, 29, 3], [1970, 1, 1, 3], [2026, 12, 8, 1]]:
		var w: int = J.weekday(_d(c[0], c[1], c[2]))
		if w != c[3]:
			e.append("%s weekday %d, want %d" % [str(c), w, c[3]])
		var sys := Time.get_date_dict_from_unix_time(_d(c[0], c[1], c[2]) * 86400)
		if (int(sys["weekday"]) + 6) % 7 != c[3]:
			e.append("engine weekday disagrees for %s" % str(c))
	if J.week_start(_d(2026, 12, 13)) != _d(2026, 12, 7):
		e.append("week of Sunday 13 should start Monday 7")
	if J.week_start(_d(2026, 12, 7)) != _d(2026, 12, 7):
		e.append("Monday starts its own week")
	if J.week_start(_d(2027, 1, 1)) != _d(2026, 12, 28):
		e.append("week across the year end")
	return e


func t_ymd_roundtrip() -> Array:
	var e: Array = []
	for c in [[2024, 2, 29], [2026, 12, 31], [2027, 1, 1], [2026, 3, 29], [2026, 10, 25], [1999, 12, 31]]:
		var r: Dictionary = J.ymd(_d(c[0], c[1], c[2]))
		if r["year"] != c[0] or r["month"] != c[1] or r["day"] != c[2]:
			e.append("roundtrip %s -> %s" % [str(c), str(r)])
		if J.day_of(c[0], c[1], c[2]) != _d(c[0], c[1], c[2]):
			e.append("day_of mismatch %s" % str(c))
	if J.day_of(2026, 12, 1) + 31 != J.day_of(2027, 1, 1):
		e.append("Dec has 31 days")
	return e


func t_shift() -> Array:
	var e: Array = []
	for c in [[2026, 12, 1, [2027, 1]], [2026, 1, -1, [2025, 12]], [2026, 5, 0, [2026, 5]], [2026, 3, -14, [2025, 1]], [2026, 11, 14, [2028, 1]]]:
		if J.shift_month(c[0], c[1], c[2]) != c[3]:
			e.append("shift %s -> %s" % [str(c), str(J.shift_month(c[0], c[1], c[2]))])
	return e


func t_touch() -> Array:
	var e: Array = []
	var sv := {}
	J.touch("daily", 100, sv)
	J.touch("quiz", 100, sv)
	J.touch("quiz", 100, sv)
	J.touch("bogus", 100, sv)
	var en: Dictionary = J.entries(sv)
	if not en.has(100) or en[100].get("quiz", 0) != 2 or en[100].get("daily", 0) != 1 or en[100].has("bogus"):
		e.append("recorded entry wrong: %s" % str(en))
	if J.kinds_of(en[100]) != ["daily", "quiz"]:
		e.append("kinds order: %s" % str(J.kinds_of(en[100])))
	return e


func t_cap() -> Array:
	var e: Array = []
	var sv := {}
	for d in range(1000, 1450):
		J.touch("review", d, sv)
	var days: Dictionary = (sv["journal"] as Dictionary)["days"]
	if days.size() != J.MAX_DAYS:
		e.append("size %d" % days.size())
	if days.has("1000") or not days.has("1449"):
		e.append("should drop the oldest, keep the newest")
	return e


func t_retro() -> Array:
	var e: Array = []
	var sv := {"daily_last": 200, "daily_streak": 3, "daily_total": 10, "daily_set": {"day": 200, "done": 3}}
	var en: Dictionary = J.entries(sv)
	for d in [198, 199, 200]:
		if not en.has(d) or not en[d].has("daily"):
			e.append("day %d should be a daily day" % d)
	if en.has(197) or en.has(201):
		e.append("only the streak run is derived")
	if en[200].get("quiz", 0) != 3:
		e.append("today's set shows as quiz answers")
	J.touch("duel", 199, sv)
	if not J.entries(sv)[199].has("duel") or not J.entries(sv)[199].has("daily"):
		e.append("recorded and derived should merge")
	return e


func t_streak() -> Array:
	var e: Array = []
	var sv := {}
	for d in [10, 11, 12, 14, 15]:
		J.touch("quiz", d, sv)
	if J.streak(15, sv) != 2:
		e.append("15,14 -> 2, got %d" % J.streak(15, sv))
	if J.streak(16, sv) != 2:
		e.append("a quiet today keeps yesterday's run: %d" % J.streak(16, sv))
	if J.streak(17, sv) != 0:
		e.append("two quiet days -> 0")
	if J.total_days(sv) != 5:
		e.append("total")
	return e


func t_week() -> Array:
	var e: Array = []
	var mon := _d(2026, 12, 7)
	var sv := {}
	J.touch("review", mon, sv)
	J.touch("quiz", mon, sv)  # same day: still one revising day
	J.touch("daily", mon + 2, sv)
	J.touch("battle", mon + 3, sv)  # a battle is not revising
	J.touch("quiz", mon + 6, sv)  # Sunday, still this week
	J.touch("quiz", mon + 7, sv)  # next Monday: a new week
	J.touch("quiz", mon - 1, sv)  # last Sunday
	var p: Dictionary = J.week_progress(mon + 4, sv)
	if p["days"] != 3:
		e.append("revising days %s" % str(p))
	var q: Dictionary = J.week_progress(mon + 7, sv)
	if q["days"] != 1 or q["cards"] != 0:
		e.append("new week starts fresh: %s" % str(q))
	var g: Array = J.week_goals(mon, sv)
	if g.size() != 3 or not g[0]["done"] or g[1]["done"] or g[0]["have"] != 3:
		e.append("goals %s" % str(g))
	return e


func t_sync() -> Array:
	var e: Array = []
	var sv := {"codex": ["a"], "done": {"x": true}}
	J.sync(50, sv)  # baseline only
	if not J.entries(sv).is_empty():
		e.append("first sync must not credit old progress")
	(sv["codex"] as Array).append("b")
	(sv["codex"] as Array).append("c")
	sv["done"]["y"] = true
	J.touch("battle", 51, sv)
	var en: Dictionary = J.entries(sv)
	if en[51].get("card", 0) != 2 or en[51].get("ep", 0) != 1:
		e.append("growth credited: %s" % str(en))
	J.touch("battle", 51, sv)
	if J.entries(sv)[51].get("card", 0) != 2:
		e.append("growth must not be counted twice")
	sv["codex"] = []  # a reset save
	J.sync(52, sv)
	(sv["codex"] as Array).append("z")
	J.sync(52, sv)
	if J.entries(sv)[52].get("card", 0) != 1:
		e.append("after a reset the baseline follows")
	return e


func t_junk() -> Array:
	var e: Array = []
	var sv := {"journal": "oops", "daily_last": "x"}
	var en: Dictionary = J.entries(sv)
	if not en.is_empty():
		e.append("junk save should give no days: %s" % str(en))
	J.touch("quiz", 5, sv)
	if not J.entries(sv).has(5):
		e.append("touch repairs a junk journal")
	var sv2 := {"journal": {"days": {"7": {"daily": -3, "zzz": 2}, "bad": {}, "8": 5}}}
	if not J.entries(sv2).is_empty():
		e.append("bad entries ignored: %s" % str(J.entries(sv2)))
	return e
