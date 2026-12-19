extends RefCounted
## Whole-game play streak ("Chuoi ngay"), forgiving. Pure functions over a save Dictionary and a calendar day number
## (SRS.day_number(): whole local days). No nodes, no Save access: the caller passes Save.d.
##   const SL := preload("res://src/core/streak_logic.gd")
##   var r := SL.touch(Save.d, SRS.day_number())   # call once when the player starts playing anything
##   r = {streak, best, freezes, used_freeze, rewards: [milestone ints newly earned this call]}
## Rules: playing again the same day changes nothing. Next day: streak + 1. Missed exactly one day: one rest card is used
## automatically (streak + 1); no card: streak back to 1. Missed 2+ days: back to 1 (the best streak is always kept).
## Cards: at most 2; every 7th day in a row gives back 1. A clock set backwards (today < last day) is ignored.
## Milestones 3/7/14/30/60/100 days each give a title once (never again, even after a reset).
## Save keys (all new, ps_ prefix): ps_streak, ps_best, ps_last_day, ps_freezes, ps_claimed (Array of milestone ints).

const MILESTONES: Array = [3, 7, 14, 30, 60, 100]
const MAX_FREEZES := 2
const REGAIN_EVERY := 7
const NONE_DAY := -1000000


static func _i(save: Dictionary, k: String, fb: int) -> int:
	var v: Variant = save.get(k, fb)
	return int(v) if (v is int or v is float) else fb


static func claimed(save: Dictionary) -> Array:
	var out: Array = []
	var v: Variant = save.get("ps_claimed", [])
	if v is Array:
		for x: Variant in v:
			if (x is int or x is float) and not out.has(int(x)):
				out.append(int(x))
	return out


static func freezes(save: Dictionary) -> int:
	return clampi(_i(save, "ps_freezes", MAX_FREEZES), 0, MAX_FREEZES)


static func best(save: Dictionary) -> int:
	return maxi(_i(save, "ps_best", 0), 0)


## Streak as the player should see it on `today` (no writing): a streak that is already broken shows 0.
static func live(save: Dictionary, today: int) -> int:
	var st := maxi(_i(save, "ps_streak", 0), 0)
	var last := _i(save, "ps_last_day", NONE_DAY)
	if st == 0 or last == NONE_DAY:
		return 0
	var gap := today - last
	if gap < 0 or gap <= 1:
		return st
	if gap == 2 and freezes(save) > 0:
		return st
	return 0


static func played_today(save: Dictionary, today: int) -> bool:
	return _i(save, "ps_last_day", NONE_DAY) == today and _i(save, "ps_streak", 0) > 0


## Next milestone above `streak`, or 0 when all are passed.
static func next_milestone(streak: int) -> int:
	for m: int in MILESTONES:
		if m > streak:
			return m
	return 0


static func touch(save: Dictionary, today: int) -> Dictionary:
	var st := maxi(_i(save, "ps_streak", 0), 0)
	var last := _i(save, "ps_last_day", NONE_DAY)
	var fr := freezes(save)
	var used := false
	if last != NONE_DAY and today <= last and st > 0:
		# same day, or the clock went back: nothing changes
		return {"streak": st, "best": maxi(best(save), st), "freezes": fr, "used_freeze": false, "rewards": []}
	var gap := today - last if last != NONE_DAY else 99999
	if st <= 0 or gap >= 3:
		st = 1
	elif gap == 1:
		st += 1
	elif fr > 0:  # gap == 2: one day missed, a rest card covers it
		fr -= 1
		st += 1
		used = true
	else:
		st = 1
	if st > 1 and st % REGAIN_EVERY == 0 and not used:
		fr = mini(MAX_FREEZES, fr + 1)
	var bst := maxi(best(save), st)
	var cl := claimed(save)
	var got: Array = []
	for m: int in MILESTONES:
		if st >= m and not cl.has(m):
			cl.append(m)
			got.append(m)
	save["ps_streak"] = st
	save["ps_best"] = bst
	save["ps_last_day"] = today
	save["ps_freezes"] = fr
	save["ps_claimed"] = cl
	return {"streak": st, "best": bst, "freezes": fr, "used_freeze": used, "rewards": got}
