extends RefCounted
## Spaced repetition for missed quiz questions: due the same day, then +3 days, then +7 days.
## Stored only in the local save (key "daily_srs": question id -> {"stage", "due"}).
## Days are whole local-calendar day numbers. Preload this file; it has no class_name.

const KEY := "daily_srs"
## Days to wait after a correct review at stage 0 and 1 (0 -> +3 -> +7). Correct at stage 2 = learnt.
const GAPS := [3, 4]
const MAX_WAIT := 7
## Confident-but-wrong cards (confidence rating on) come back sooner: 0 -> +1 -> +2.
const FAST_GAPS := [1, 2]
const CL := preload("res://src/core/confidence_logic.gd")


## Day number of a local date; defaults to today on this device.
static func day_number(date: Dictionary = {}) -> int:
	var d := date if not date.is_empty() else Time.get_date_dict_from_system()
	var noon := {"year": d["year"], "month": d["month"], "day": d["day"], "hour": 12, "minute": 0, "second": 0}
	return floori(float(Time.get_unix_time_from_datetime_dict(noon)) / 86400.0)


## The schedule. Created on first use from the answer log, so earlier misses are not lost.
static func cards() -> Dictionary:
	var v: Variant = Save.get_v(KEY)
	if v is Dictionary:
		return v
	var last: Dictionary = {}
	for r in Save.get_v("qlog", []):
		last[str(r["q"])] = bool(r["ok"])
	var out: Dictionary = {}
	for id in last:
		if not last[id]:
			out[id] = {"stage": 0, "due": day_number()}
	Save.set_v(KEY, out)
	return out


## Call for every answered question. A miss (re)starts the schedule; a correct answer only
## advances a card that is due, so answering early does not skip the waiting.
## stars (0 = not rated) is the optional confidence rating, see confidence_logic.gd: sure + wrong
## uses the shorter FAST_GAPS; right but unsure stays in review one more day instead of advancing.
static func record(qid: String, ok: bool, day: int = -1, stars: int = 0) -> void:
	if qid == "":
		return
	var today := day if day >= 0 else day_number()
	var c := cards()
	var oc := CL.outcome(ok, stars)
	if oc == "sure_wrong":
		c[qid] = {"stage": 0, "due": today, "fast": true}
	elif not ok:
		c[qid] = {"stage": 0, "due": today}
	elif oc == "unsure_right":
		if not c.has(qid):
			c[qid] = {"stage": 0, "due": today + 1}
		elif is_due(c[qid], today):
			(c[qid] as Dictionary)["due"] = today + 1
		else:
			return
	elif c.has(qid) and is_due(c[qid], today):
		var stage := int(c[qid]["stage"])
		var fast: bool = bool(c[qid].get("fast", false))
		if stage >= GAPS.size():
			c.erase(qid)
		elif fast:
			c[qid] = {"stage": stage + 1, "due": today + int(FAST_GAPS[stage]), "fast": true}
		else:
			c[qid] = {"stage": stage + 1, "due": today + int(GAPS[stage])}
	else:
		return
	Save.set_v(KEY, c)


## A date further ahead than any gap means the device clock was moved back: show it again.
static func is_due(card: Dictionary, today: int) -> bool:
	var due := int(card.get("due", 0))
	return due <= today or due > today + MAX_WAIT


## English-vocabulary questions have their own practice screen.
static func is_vocab(q: Dictionary) -> bool:
	var t := str((q.get("q", {}) as Dictionary).get("vi", ""))
	return t.contains("tiếng Anh") or t.contains("tiếng Việt")


## History questions due on `day`, longest waiting first.
static func due_questions(day: int = -1) -> Array:
	var today := day if day >= 0 else day_number()
	var c := cards()
	var out: Array = Data.quiz.filter(func(q):
		return c.has(str(q["id"])) and is_due(c[str(q["id"])], today) and not is_vocab(q))
	out.sort_custom(func(a, b): return int(c[str(a["id"])]["due"]) < int(c[str(b["id"])]["due"]))
	return out


static func due_count(day: int = -1) -> int:
	return due_questions(day).size()
