extends RefCounted
## "Đấu trường thủ lĩnh" (boss arena): pure helpers, headless-testable. The screen is src/ui/boss_rush.gd, the battle side
## is run.gd (args.boss_only, see docs/modules.md). Nothing here touches the campaign: no stars, no "done" flags.
## Save keys: br_best {episode id or "chain": best winning time in seconds}, br_runs (int), br_wins (int).

const CHAIN_LEN := 3


## Every episode with its boss: [{id, index, name {vi,en}, hp, escort, title}], in campaign order.
static func bosses() -> Array:
	var out: Array = []
	var i := 0
	for ep in Data.episodes:
		var b: Dictionary = (ep.get("mode", {}) as Dictionary).get("boss", {})
		if not b.is_empty():
			out.append({"id": str(ep["id"]), "index": i, "name": b.get("name", ""), "hp": int(b.get("hp", 600)),
				"title": ep.get("title", ""), "year": ep.get("year", "")})
		i += 1
	return out


## Boss entries the player may fight: the episode is unlocked (same rule as the mutator screen).
static func unlocked_bosses() -> Array:
	var out: Array = []
	for b in bosses():
		for ep in Data.episodes:
			if str(ep["id"]) == str(b["id"]):
				if Data.is_unlocked(ep):
					out.append(b)
				break
	return out


static func boss_id_ok(id: String) -> bool:
	for b in unlocked_bosses():
		if str(b["id"]) == id:
			return true
	return false


## Three (CHAIN_LEN) different random unlocked bosses, deterministic for a seed. Fewer when fewer are unlocked.
static func pick_chain(ids: Array, seed_v: int, n: int = CHAIN_LEN) -> Array:
	var pool: Array = ids.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		out.append(pool.pop_at(rng.randi() % pool.size()))
	return out


static func solo_args(id: String, back: String = "explore") -> Dictionary:
	return {"episode": id, "boss_only": true, "no_brief": true, "back": "boss_rush", "br_back": back}


static func chain_args(ids: Array, back: String = "explore") -> Dictionary:
	if ids.is_empty():
		return {}
	var a := solo_args(str(ids[0]), back)
	a["chain"] = ids.duplicate()
	a["chain_i"] = 0
	a["chain_t"] = 0.0
	return a


static func best(key: String) -> float:
	var d: Variant = Save.get_v("br_best", {})
	return float((d as Dictionary).get(key, 0.0)) if d is Dictionary else 0.0


## Record a finished duel / chain. Returns the data the result screen shows.
static func finish(key: String, win: bool, seconds: float, diff: String = "normal") -> Dictionary:
	Save.set_v("br_runs", int(Save.get_v("br_runs", 0)) + 1)
	var prev := best(key)
	var new_best := false
	if win:
		Save.set_v("br_wins", int(Save.get_v("br_wins", 0)) + 1)
		if prev <= 0.0 or seconds < prev:
			var d: Dictionary = Save.get_v("br_best", {}) if Save.get_v("br_best", {}) is Dictionary else {}
			d[key] = snappedf(seconds, 0.1)
			Save.set_v("br_best", d)
			new_best = true
	Save.save()
	return {"key": key, "win": win, "time": seconds, "best": best(key), "new_best": new_best, "diff": diff}


static func fmt_time(sec: float) -> String:
	var s := int(round(sec))
	return "%d:%02d" % [s / 60, s % 60]
