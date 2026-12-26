extends RefCounted
## "Today's tip" for the main menu: one next action chosen from the save, using only existing routes.
## Pure logic, no engine singletons, so it can be unit tested:
##   const Suggest = preload("res://src/core/suggest.gd")
##   Suggest.suggest(save_dict, today_dict) -> {route, args, label_key, fmt}
## today_dict: {day: int (Srs.day_number()), due: int (SRS cards due), episodes: Array of episode ids in order}.
## save_dict keys read: done, runs, daily_last, daily_streak. Order: new player -> first episode; else the daily
## challenge if not done today; else a review if cards are due; else the next unfinished episode; else the explore hub.
## In "Chơi thôi" (learn.gd) the daily challenge and the review, which are quizzes, are never the tip.
## label_key is a string key in src/data/ui/home.json; fmt are values for its %s/%d placeholders.

const Learn := preload("res://src/core/learn.gd")


static func suggest(save: Dictionary, today: Dictionary) -> Dictionary:
	var day := int(today.get("day", 0))
	var due := int(today.get("due", 0))
	var done: Dictionary = save.get("done", {}) if save.get("done", {}) is Dictionary else {}
	var next_ep := ""
	for id: Variant in today.get("episodes", []):
		if not done.has(str(id)):
			next_ep = str(id)
			break
	var fresh := done.is_empty() and int(save.get("runs", 0)) <= 0
	var ep_pick := {"route": "story", "args": {"episode": next_ep, "beats": "intro", "then": "run"},
		"label_key": "hm_s_episode", "fmt": [next_ep]}
	var learn := Learn.on({}, save)
	if not learn:
		ep_pick["route"] = "run"
		ep_pick["args"] = {"episode": next_ep}
	if fresh and next_ep != "":
		return ep_pick
	if learn and not daily_done(save, day):
		return {"route": "daily", "args": {"back": "menu"}, "label_key": "hm_s_daily", "fmt": []}
	if learn and due > 0:
		return {"route": "review", "args": {"back": "menu"}, "label_key": "hm_s_review", "fmt": [due]}
	if next_ep != "":
		return ep_pick
	return {"route": "explore", "args": {"back": "menu"}, "label_key": "hm_s_explore", "fmt": []}


static func daily_done(save: Dictionary, day: int) -> bool:
	return int(save.get("daily_last", -10)) == day


## Daily-challenge streak still alive on `day` (same rule as ui/daily.gd: played today or yesterday), else 0.
static func streak(save: Dictionary, day: int) -> int:
	var last := int(save.get("daily_last", -10))
	return int(save.get("daily_streak", 0)) if absi(day - last) <= 1 else 0
