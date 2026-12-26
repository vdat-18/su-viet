extends RefCounted
## Knowledge badges, computed from existing Save data. Static only: preload this file.
## The save key "badges" holds the ids already announced; a badge in it stays earned
## (the quiz log is capped, so some conditions can stop being true later).

const STRINGS := "res://src/data/ui/album.json"
const SEEN_KEY := "badges"
const Learn := preload("res://src/core/learn.gd")
## Need quiz answers: left out in "Chơi thôi" unless already earned (a holiday event ends with a question too).
const QUIZ_IDS := ["quiz10", "quiz50", "streak5", "comeback", "festival", "festival3"]
## [id, goal]. Names and descriptions are "badge_<id>" / "badge_<id>_d" in album.json.
const DEFS: Array = [
	["first_card", 1], ["cards25", 25], ["cards100", 100], ["cards_all", 0],
	["true50", 50], ["legend10", 10], ["fiction5", 5],
	["full_episode", 1], ["full_era", 1],
	["quiz10", 10], ["quiz50", 50], ["streak5", 5], ["comeback", 1],
	["first_win", 1], ["done10", 10], ["stars3", 1], ["curious", 3],
	["festival", 1], ["festival3", 3],
]


## Loc does not merge src/data/ui/*.json by itself yet, so merge our own file.
static func ensure_strings() -> void:
	if Loc.t("album_title") != "album_title":
		return
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
	if p is Dictionary:
		for k in p:
			if not Loc._ui.has(k):
				Loc._ui[k] = p[k]


## Every badge in display order: {id, have, goal, earned}.
static func all() -> Array:
	var s := _stats()
	var seen: Array = Save.get_v(SEEN_KEY, [])
	var out: Array = []
	var play := not Learn.on()
	for def in DEFS:
		var id: String = def[0]
		var goal: int = def[1] if def[1] > 0 else maxi(1, Data.codex.size())
		var have := mini(int(s.get(id, 0)), goal)
		var earned := have >= goal or seen.has(id)
		if play and not earned and QUIZ_IDS.has(id):
			continue
		out.append({"id": id, "have": goal if earned else have, "goal": goal, "earned": earned})
	return out


## Ids earned since the last call; they are stored so each is announced only once.
static func take_new() -> Array:
	var seen: Array = (Save.get_v(SEEN_KEY, []) as Array).duplicate()
	var fresh: Array = []
	for b in all():
		if b["earned"] and not seen.has(b["id"]):
			fresh.append(b["id"])
	if not fresh.is_empty():
		Save.set_v(SEEN_KEY, seen + fresh)
		Save.save()
	return fresh


static func _stats() -> Dictionary:
	var kinds := {"true": 0, "legend": 0, "fiction": 0}
	var cards := 0
	var full_episode := 0
	var eras := {}  # Vietnamese era name -> all cards so far collected
	for ep in Data.episodes:
		var list: Array = ep.get("codex", [])
		var have := 0
		for c in list:
			if Save.has_codex(str(c["id"])):
				have += 1
				var k := str(c.get("kind", "true"))
				kinds[k] = int(kinds.get(k, 0)) + 1
		cards += have
		var complete := not list.is_empty() and have == list.size()
		if complete:
			full_episode += 1
		var era := Loc.pick(ep.get("era", ""), "vi")
		eras[era] = bool(eras.get(era, true)) and complete
	var right := 0
	for t in (Save.get_v("quiz", {}) as Dictionary).values():
		right += int(t.get("right", 0))
	var run := 0
	var streak := 0
	var comeback := 0
	var missed := {}
	for e in Save.get_v("qlog", []):
		var q := str(e.get("q", ""))
		if bool(e.get("ok", false)):
			run += 1
			streak = maxi(streak, run)
			if missed.has(q):
				comeback = 1
		else:
			run = 0
			missed[q] = true
	var stars3 := 0
	for v in (Save.get_v("stars", {}) as Dictionary).values():
		if int(v) >= 3:
			stars3 = 1
	return {
		"first_card": cards, "cards25": cards, "cards100": cards, "cards_all": cards,
		"true50": kinds["true"], "legend10": kinds["legend"], "fiction5": kinds["fiction"],
		"full_episode": full_episode, "full_era": eras.values().count(true),
		"quiz10": right, "quiz50": right, "streak5": streak, "comeback": comeback,
		"first_win": int(Save.get_v("wins", 0)), "done10": (Save.get_v("done", {}) as Dictionary).size(),
		"stars3": stars3, "curious": int(Save.get_v("tutor_questions", 0)),
		"festival": (Save.get_v("seasons_done", []) as Array).size(), "festival3": (Save.get_v("seasons_done", []) as Array).size(),
	}
