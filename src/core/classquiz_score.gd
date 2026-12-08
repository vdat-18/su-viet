extends RefCounted
## Pure scoring and filtering logic for the team mode of "Đố cả lớp" (src/ui/classquiz.gd).
## No scene, no Save, no SRS, no quiz log: a match lives in a plain Dictionary kept in memory.
## Rules: the owner team (rotating) answers first for POINTS_OWN; when it is wrong and steal is on, the
## next team gets one try for POINTS_STEAL. Nobody loses points.

const POINTS_OWN := 2
const POINTS_STEAL := 1
const MIN_TEAMS := 2
const MAX_TEAMS := 4
const TIMER_CHOICES := [0, 15, 30]   # seconds; 0 = off
const MAX_NAME := 24


## Fresh match for the given team names (already cleaned). Teams are indexed from 0.
static func new_match(names: Array, steal: bool) -> Dictionary:
	var m := {"names": names.duplicate(), "scores": [], "right": [], "steals": [], "steal": steal}
	for i in names.size():
		m["scores"].append(0)
		m["right"].append(0)
		m["steals"].append(0)
	return m


static func team_count(m: Dictionary) -> int:
	return (m.get("names", []) as Array).size()


## Which team answers question number qi (0-based) first. The turn rotates every question.
static func owner(m: Dictionary, qi: int) -> int:
	var n := team_count(m)
	return 0 if n <= 0 else posmod(qi, n)


static func next_team(m: Dictionary, team: int) -> int:
	var n := team_count(m)
	return 0 if n <= 0 else posmod(team + 1, n)


## attempts_used = how many teams have already answered wrongly (0 before the first try).
## Only the team right after the owner may steal, and only once.
static func can_steal(m: Dictionary, attempts_used: int) -> bool:
	return bool(m.get("steal", false)) and team_count(m) >= 2 and attempts_used == 1


## Team that answers on attempt 0 (owner) or 1 (stealer).
static func team_for_attempt(m: Dictionary, qi: int, attempt: int) -> int:
	var t := owner(m, qi)
	return t if attempt <= 0 else next_team(m, t)


## Records one answer. Returns the points awarded (0 for a wrong answer).
static func answer(m: Dictionary, team: int, attempt: int, correct: bool) -> int:
	if not correct or team < 0 or team >= team_count(m):
		return 0
	var pts := POINTS_OWN if attempt <= 0 else POINTS_STEAL
	m["scores"][team] += pts
	m["right"][team] += 1
	if attempt > 0:
		m["steals"][team] += 1
	return pts


## [{team, score, rank}] best first. Ties share the rank (1, 2, 2, 4) and keep team order.
static func ranking(m: Dictionary) -> Array:
	var rows: Array = []
	for i in team_count(m):
		rows.append({"team": i, "score": int(m["scores"][i])})
	rows.sort_custom(func(a, b): return a["score"] > b["score"] or (a["score"] == b["score"] and a["team"] < b["team"]))
	var prev_score := -1
	var prev_rank := 0
	for i in rows.size():
		if int(rows[i]["score"]) == prev_score:
			rows[i]["rank"] = prev_rank
		else:
			rows[i]["rank"] = i + 1
			prev_rank = i + 1
			prev_score = int(rows[i]["score"])
	return rows


## Team indices that share first place (several on a tie). Empty when nobody scored.
static func winners(m: Dictionary) -> Array:
	var out: Array = []
	for r: Dictionary in ranking(m):
		if int(r["rank"]) == 1 and int(r["score"]) > 0:
			out.append(r["team"])
	return out


## Plain-text summary a teacher can paste. L (already localised) needs: title, row, steal_row,
## winner, tie, nobody. row is formatted with [rank, name, score, right, total];
## steal_row with [name, steals] and only appears for teams that stole.
static func summary(m: Dictionary, L: Dictionary, total_questions: int) -> String:
	var lines: Array = [str(L.get("title", ""))]
	for r: Dictionary in ranking(m):
		var t: int = r["team"]
		lines.append(str(L.get("row", "%d. %s: %d (%d/%d)")) % [r["rank"], m["names"][t], r["score"], m["right"][t], total_questions])
	var w := winners(m)
	if w.is_empty():
		lines.append(str(L.get("nobody", "")))
	elif w.size() == 1:
		lines.append(str(L.get("winner", "%s")) % m["names"][w[0]])
	else:
		var nm: Array = []
		for t in w:
			nm.append(m["names"][t])
		lines.append(str(L.get("tie", "%s")) % ", ".join(nm))
	for r: Dictionary in ranking(m):
		var t: int = r["team"]
		if int(m["steals"][t]) > 0:
			lines.append(str(L.get("steal_row", "%s: %d")) % [m["names"][t], m["steals"][t]])
	return "\n".join(lines)


# ---------------------------------------------------------------- names

## Trims, collapses spaces, removes control characters and BBCode brackets, caps the length.
## An empty result falls back to the given default.
static func clean_name(raw: String, fallback: String) -> String:
	var s := raw.replace("[", "").replace("]", "")
	var out := ""
	for i in s.length():
		var c := s.unicode_at(i)
		out += " " if c < 32 or c == 127 else s[i]
	out = " ".join(out.split(" ", false))
	if out.length() > MAX_NAME:
		out = out.substr(0, MAX_NAME).strip_edges()
	return fallback if out.is_empty() else out


## Cleans every name and makes duplicates distinct ("Red", "Red (2)") so the scoreboard is unambiguous.
static func clean_names(raws: Array, fallbacks: Array) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for i in raws.size():
		var fb := str(fallbacks[i]) if i < fallbacks.size() else str(i + 1)
		var nm := clean_name(str(raws[i]), fb)
		var base := nm
		var k := 2
		while seen.has(nm.to_lower()):
			nm = "%s (%d)" % [base, k]
			k += 1
		seen[nm.to_lower()] = true
		out.append(nm)
	return out


# ---------------------------------------------------------------- question source filter

## Eras in order of first appearance: [{vi, en, ids}]. Grouped by the Vietnamese era name.
static func eras(episodes: Array) -> Array:
	var out: Array = []
	var idx: Dictionary = {}
	for ep: Dictionary in episodes:
		var e: Variant = ep.get("era", "")
		var vi := str(e.get("vi", "")) if e is Dictionary else str(e)
		var en := str(e.get("en", vi)) if e is Dictionary else vi
		if vi.is_empty():
			continue
		if not idx.has(vi):
			idx[vi] = out.size()
			out.append({"vi": vi, "en": en, "ids": []})
		out[idx[vi]]["ids"].append(str(ep.get("id", "")))
	return out


## Questions whose episode is selected and that the skip callable (vocabulary cards etc.) does not reject.
static func pool(quiz: Array, selected: Dictionary, skip: Callable = Callable()) -> Array:
	return quiz.filter(func(q):
		if not bool(selected.get(str(q.get("episode", "")), false)):
			return false
		return skip.is_null() or not bool(skip.call(q)))


## True when every id is selected (used to show an era button as chosen).
static func all_selected(ids: Array, selected: Dictionary) -> bool:
	for id in ids:
		if not bool(selected.get(str(id), false)):
			return false
	return not ids.is_empty()
