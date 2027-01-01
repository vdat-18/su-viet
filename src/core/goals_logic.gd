extends RefCounted
## "Next goal" rules for the results screen, per-episode seals and the defend-target warnings.
## Pure: no autoloads, no save access; results.gd passes a snapshot in and stores what comes back.
##
## compute(res, snap, perms) -> {"goals": Array (at most MAX_GOALS, ranked), "seals": Dictionary}
##   res    the results args of run.gd (every field may be missing); "learn" false = played in "Chơi thôi";
##          "third" = the third star was earned, by the rule of either mode when the battle had both
##   snap   {merit: int, perm: {id: level}, unlocks: [weapon], seals: {episode: seal},
##          losses: losses in a row on this episode, this one included}
##   perms  the "perms" list of src/data/upgrades.json
##   goal   {type, lines: [[string key, [values]]], action: ""|"shop"|"difficulty", difficulty?}
##          a {vi, en} value is picked into the UI language by the caller.
## Seal: {best_diff: String, side: bool, best_time: int, best_combo: int}. Seals only ever improve.

const MAX_GOALS := 3
const ORDER := ["easy", "normal", "hard", "hero"]
const CAUSES := ["hero", "target", "line", "rule"]
const HP_STAR := 0.5
const EASY_AFTER := 2  # losses in a row before Easy is offered
const QUIZ_STAR := 0.66
const COMBO_STAR := 40  # just play: about half of the bot battles measured on six episodes reach it
const TOAST_GAP := 8.0


## A real campaign battle: the demo, and anything that is not a battle result, leaves seals alone.
static func is_campaign(res: Dictionary) -> bool:
	return res.has("quiz_total") and not res.has("trial") and str(res.get("side", "")) != "(demo)" and str(res.get("episode", "")) != ""


static func compute(res: Dictionary, snap: Dictionary, perms: Array) -> Dictionary:
	var seals := update_seals(snap.get("seals"), res)
	var win := bool(res.get("win", false))
	var ep := str(res.get("episode", ""))
	var goals: Array = []
	if not win:
		var lines: Array = []
		var cause := str(res.get("cause", ""))
		if CAUSES.has(cause):
			lines.append(["goal_cause_" + cause, []])
			lines.append(["goal_tip_" + cause, []])
		var boss := float(res.get("boss_hp_frac", -1.0))
		if boss >= 0.0:
			lines.append(["goal_boss_hp", [clampi(ceili(boss * 100.0), 0, 100)]])
		if not lines.is_empty():
			goals.append(_goal("cause", lines))
		# optional and for this battle only: the button passes args.difficulty, the saved setting is not touched
		var played := str(res.get("difficulty", ""))
		if is_campaign(res) and played != "easy" and ORDER.has(played) and int(snap.get("losses", 0)) >= EASY_AFTER:
			var easy := _goal("easy", [["goal_easy", []]], "difficulty")
			easy["difficulty"] = "easy"
			goals.append(easy)
	else:
		var stars: Array = []
		if res.has("hp_frac") and float(res["hp_frac"]) < HP_STAR:
			stars.append(["goal_star_hp", [clampi(floori(float(res["hp_frac"]) * 100.0), 0, 49)]])
		var third := bool(res.get("third", third_star(res)))
		if not bool(res.get("learn", true)):
			if not third:
				var key := "learn_star_side" if str(res.get("side", "")) != "" else "learn_star_combo"
				stars.append([key, [COMBO_STAR, int(res.get("best_combo", 0))]])
		elif int(res.get("quiz_total", 0)) > 0 and not third:
			stars.append(["goal_star_quiz", [int(res.get("quiz_right", 0)), int(res["quiz_total"])]])
		if not stars.is_empty():
			goals.append(_goal("stars", stars))
		if str(res.get("side", "")) != "" and not bool(res.get("bonus", false)):
			goals.append(_goal("side", [["goal_side", [str(res["side"])]]]))
		var next := next_difficulty(str(res.get("difficulty", "")), str(_seal(seals, ep).get("best_diff", "")))
		if next != "":
			var g := _goal("difficulty", [["goal_next_" + next, []]], "difficulty")
			g["difficulty"] = next
			goals.append(g)
	var offer := shop_offer(perms, snap)
	if not offer.is_empty():
		var line: Array = ["goal_buy_now", [offer["name"]]] if offer["affordable"] else ["goal_need", [offer["short"], offer["name"]]]
		goals.append(_goal("perm", [line], "shop"))
	var time := int(res.get("time", 0))
	if win and time > 0:
		var before := int(_seal(_dict(snap.get("seals")), ep).get("best_time", 0))
		if before > 0 and time > before:
			goals.append(_goal("time", [["goal_best_beat", [before, time]]]))
		else:
			goals.append(_goal("time", [["goal_best_new", [time]]]))
	return {"goals": goals.slice(0, MAX_GOALS), "seals": seals}


## The star beside "won" and "half health left". Learn: two thirds of the quiz. Just play (res.learn false) has no
## quiz: the side objective (res.bonus) or a long combo, so three stars are possible in every episode.
static func third_star(res: Dictionary) -> bool:
	var total := int(res.get("quiz_total", 0))
	if total > 0 and float(res.get("quiz_right", 0)) / float(total) >= QUIZ_STAR:
		return true
	return not bool(res.get("learn", true)) and (bool(res.get("bonus", false)) or int(res.get("best_combo", 0)) >= COMBO_STAR)


## The step after a won battle: normal -> hard -> hero, skipping what a seal shows is already beaten.
static func next_difficulty(played: String, best: String) -> String:
	if played != "normal" and played != "hard":
		return ""
	var top := maxi(ORDER.find(played), ORDER.find(best))
	return ORDER[top + 1] if top + 1 < ORDER.size() else ""


## The cheapest thing that can be bought now, else the one that needs the least extra merit; {} when all owned.
static func shop_offer(perms: Array, snap: Dictionary) -> Dictionary:
	var merit := int(snap.get("merit", 0))
	var levels := _dict(snap.get("perm"))
	var unlocks: Array = snap.get("unlocks", []) if snap.get("unlocks") is Array else []
	var best: Dictionary = {}
	for p in perms:
		if not (p is Dictionary):
			continue
		var weapon := str(p.get("weapon", ""))
		var lvl := int(levels.get(str(p.get("id", "")), 0))
		if (unlocks.has(weapon) if weapon != "" else lvl >= int(p.get("max", 1))):
			continue
		var cost := int(p.get("cost", 0)) * (lvl + 1)  # same price rule as src/ui/shop.gd
		var short := maxi(0, cost - merit)
		if best.is_empty() or short < int(best["short"]) or (short == int(best["short"]) and cost < int(best["cost"])):
			best = {"id": str(p.get("id", "")), "name": p.get("name", ""), "cost": cost, "short": short, "affordable": short == 0}
	return best


## A new seals dictionary with this result folded in (the input is not changed).
static func update_seals(all: Variant, res: Dictionary) -> Dictionary:
	var out := _dict(all).duplicate(true)
	if not is_campaign(res):
		return out
	var ep := str(res["episode"])
	var s := _seal(out, ep).duplicate()
	var combo := int(res.get("best_combo", 0))
	if combo > int(s.get("best_combo", 0)):
		s["best_combo"] = combo
	if bool(res.get("win", false)):
		var diff := str(res.get("difficulty", ""))
		if ORDER.find(diff) > ORDER.find(str(s.get("best_diff", ""))):
			s["best_diff"] = diff
		if bool(res.get("bonus", false)):
			s["side"] = true
		var time := int(res.get("time", 0))
		var old := int(s.get("best_time", 0))
		if time > 0 and (old <= 0 or time < old):
			s["best_time"] = time
	if not s.is_empty():
		out[ep] = s
	return out


## Defend-target warnings: level 1 first hit, 2 at half health, 3 at a quarter.
static func watch_level(frac: float) -> int:
	if frac <= 0.25:
		return 3
	if frac <= 0.5:
		return 2
	return 1 if frac < 1.0 else 0


## The level to announce now (0 = nothing): only a worse level than already told, and never within TOAST_GAP.
static func watch_toast(frac: float, told: int, since: float) -> int:
	var lv := watch_level(frac)
	return lv if frac > 0.0 and lv > told and since >= TOAST_GAP else 0


static func _goal(type: String, lines: Array, action: String = "") -> Dictionary:
	return {"type": type, "lines": lines, "action": action}


static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


static func _seal(all: Dictionary, ep: String) -> Dictionary:
	return _dict(all.get(ep))
