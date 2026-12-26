extends RefCounted
## "Nhiệm vụ tuần": three gentle quests per week (Monday to Sunday). Preload this file; no class_name.
## Different from the journal's weekly goals (days / cards / episodes): these point at things to try.
## Progress comes from data the game already keeps: the journal's per-day counts and the sticker list.
## Save keys: "quests" = {week, ids, base, done} and "quests_stamps" = ["w<week start day>"], a cosmetic
## record that only grows. Nothing is lost, counted down or blamed when a week is not finished.
## All logic takes an optional save dictionary (`sv`, default = the live Save) so it can be unit tested.

const Journal := preload("res://src/core/journal.gd")
const Learn := preload("res://src/core/learn.gd")
const KEY := "quests"
const STAMPS_KEY := "quests_stamps"
const MAX_STAMPS := 520
const FREE_STICKERS := 3
const GOALS := {"quiz": 8, "daily": 2, "battle": 2, "battle3": 3, "cards": 3, "stickers": 2}
## "Chơi thôi": an equal quest instead of the ones that ask for quiz answers (texts in learn.json).
const PLAY_FOR := {"quiz": "battle5", "daily": "battle_days"}
const PLAY_GOALS := {"battle5": 5, "battle_days": 2}


## The three quest ids of the week starting on `start`. `room` says how much is left to collect;
## a quest that could no longer be finished is replaced.
static func pick(start: int, room: Dictionary) -> Array:
	var n := floori((start + 3) / 7.0)
	var learn: Array = ["quiz", "daily"]
	var first: String = learn[posmod(n, 2)]
	var second: String = ["battle", "battle3"][posmod(floori(n / 2.0), 2)]
	var third: String = learn[posmod(n + 1, 2)]  # used when nothing is left to collect
	var collect: Array = ["cards", "stickers"]
	for i in 2:
		var id: String = collect[posmod(n + i, 2)]
		if int(room.get(id, 0)) >= int(GOALS[id]):
			third = id
			break
	return [first, second, third]


static func _goal(id: String) -> int:
	return int(PLAY_GOALS.get(id, GOALS.get(id, 0)))


## Quests not finished yet follow the play mode, either way; progress lives in the journal, so none is lost.
static func _fit_mode(st: Dictionary, learn: bool) -> void:
	var ids: Array = st["ids"]
	for i in ids.size():
		if (st["done"] as Array).has(ids[i]):
			continue
		if learn and PLAY_GOALS.has(ids[i]):
			ids[i] = PLAY_FOR.find_key(ids[i])
		elif not learn:
			ids[i] = PLAY_FOR.get(ids[i], ids[i])


static func _count(s: Dictionary, key: String) -> int:
	var v: Variant = s.get(key)
	return (v as Array).size() if v is Array else 0


static func _progress(id: String, st: Dictionary, s: Dictionary) -> int:
	if id == "stickers":
		return maxi(0, _count(s, "stickers_placed") - int(st.get("base", 0)))
	var days: Dictionary = Journal.entries(s)
	var start := int(st["week"])
	var kind: String = {"quiz": "quiz", "daily": "daily", "battle": "battle", "battle3": "battle", "cards": "card",
		"battle5": "battle", "battle_days": "battle"}[id]
	var total := 0
	for d in range(start, start + 7):
		var e: Dictionary = days.get(d, {})
		if e.has(kind):
			total += 1 if id in ["daily", "battle_days"] else int(e[kind])
	return total


static func _valid(st: Variant) -> bool:
	return st is Dictionary and st.get("ids") is Array and st.get("done") is Array and st.has("week") \
		and (st["ids"] as Array).all(func(id): return GOALS.has(id) or PLAY_GOALS.has(id))


## Latch finished quests (a removed sticker does not undo one) and stamp a completed week.
## True when this call added a stamp.
static func _settle(st: Dictionary, s: Dictionary) -> bool:
	var done: Array = st["done"]
	for id: String in st["ids"]:
		if not done.has(id) and _progress(id, st, s) >= _goal(id):
			done.append(id)
	var stamps: Array = s.get(STAMPS_KEY) if s.get(STAMPS_KEY) is Array else []
	var week := "w%d" % int(st["week"])  # a string, so the transfer code can carry it as an id list
	if done.size() < (st["ids"] as Array).size() or stamps.has(week):
		return false
	stamps.append(week)
	while stamps.size() > MAX_STAMPS:
		stamps.pop_front()
	s[STAMPS_KEY] = stamps
	return true


## Bring the week up to date and return {quests: [{id, have, goal, done}], stamps: int, fresh: bool}.
static func refresh(day: int, codex_total: int, sv: Variant = null) -> Dictionary:
	var s: Dictionary = sv if sv is Dictionary else Save.d
	Journal.sync(day, sv)
	var start: int = Journal.week_start(day)
	var st: Variant = s.get(KEY)
	var fresh := false
	if _valid(st) and int(st["week"]) != start:
		fresh = _settle(st, s)  # finished last week without looking: the stamp is still given
	if not _valid(st) or int(st["week"]) != start:
		var placed := _count(s, "stickers_placed")
		var room := {"cards": codex_total - _count(s, "codex"),
			"stickers": maxi(_count(s, "stickers_got"), FREE_STICKERS) - placed}
		st = {"week": start, "ids": pick(start, room), "base": placed, "done": []}
		s[KEY] = st
	fresh = _settle(st, s) or fresh
	_fit_mode(st, Learn.on({}, s))
	fresh = _settle(st, s) or fresh
	var out: Array = []
	for id: String in st["ids"]:
		var goal := _goal(id)
		var done: bool = (st["done"] as Array).has(id)
		out.append({"id": id, "have": goal if done else mini(_progress(id, st, s), goal), "goal": goal, "done": done})
	if not (sv is Dictionary):
		Save.set_v(KEY, st)
		Save.save()
	return {"quests": out, "stamps": _count(s, STAMPS_KEY), "fresh": fresh}


## Where "Làm ngay" goes, or "" when the quest has to wait for another day.
static func route(id: String, daily_done: bool, due: int) -> String:
	match id:
		"daily":
			return "" if daily_done else "daily"
		"quiz":
			if not daily_done:
				return "daily"
			return "review" if due > 0 else "timeline"
		"stickers":
			return "stickers"
	return "timeline"
