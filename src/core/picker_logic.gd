extends RefCounted
## "Chơi gì hôm nay?" pure logic: choose 3 suggestions from src/data/game_catalog.json by the answers
## {"time": 0|2|5|15 (0 = any), "mood": ""|calm|action|think|creative, "who": ""|solo|family}.
## Deterministic for a seed. Prefers things not played lately, mixes types and topics, and always
## returns at least 3 different routes: filters are relaxed one by one (who, mood, time) when too few match.

const CATALOG := "res://src/data/game_catalog.json"
const TIMES := [2, 5, 15]
const MOODS := ["calm", "action", "think", "creative"]
const WHOS := ["solo", "family"]
const N := 3

static var _cache: Array = []


static func catalog() -> Array:
	if _cache.is_empty():
		var f := FileAccess.open(CATALOG, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary and p.get("items") is Array:
				_cache = p["items"]
	return _cache


static func _match(it: Dictionary, a: Dictionary, use_who: bool, use_mood: bool, use_time: bool) -> bool:
	var who := str(a.get("who", ""))
	var mood := str(a.get("mood", ""))
	var t := int(a.get("time", 0))
	if use_who and who != "" and str(it["players"]) != who:
		return false
	if use_mood and mood != "" and str(it["mood"]) != mood:
		return false
	if use_time and t > 0 and int(it["minutes"]) > t:
		return false
	return true


## Candidate routes, best match first: exact matches, then drop "who", then "mood", then "time".
static func pool(items: Array, a: Dictionary) -> Array:
	var tiers := [[true, true, true], [false, true, true], [false, false, true], [false, true, false], [false, false, false]]
	var out: Array = []
	var seen := {}
	for tier in tiers:
		var part: Array = []
		for it: Dictionary in items:
			if not seen.has(it["route"]) and _match(it, a, tier[0], tier[1], tier[2]):
				part.append(it)
		for it: Dictionary in part:
			seen[it["route"]] = true
		out.append(part)
	return out


## recent: routes played lately (newest last), exclude: routes shown a moment ago ("Other picks").
static func pick(items: Array, a: Dictionary, seed_v: int, recent: Array = [], exclude: Array = [], n: int = N) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 7919 + 17
	var ordered: Array = []
	var late: Array = []  # shown a moment ago: only used when nothing else is left
	for part: Array in pool(items, a):
		var fresh: Array = []
		var stale: Array = []
		var shuffled := part.duplicate()
		_shuffle(shuffled, rng)
		for it: Dictionary in shuffled:
			if exclude.has(it["route"]):
				late.append(it)
			elif recent.has(it["route"]):
				stale.append(it)
			else:
				fresh.append(it)
		ordered.append_array(fresh)
		ordered.append_array(stale)
		if ordered.size() >= n * 3:
			break
	ordered.append_array(late)
	var res: Array = []
	var types := {}
	var topics := {}
	# pass 1: different type and topic, pass 2: different type, pass 3: anything
	for pass_i in 3:
		for it: Dictionary in ordered:
			if res.size() >= n:
				break
			if res.has(it):
				continue
			var ok := true
			if pass_i == 0:
				ok = not types.has(it["type"]) and (str(it["topic"]) == "general" or not topics.has(it["topic"]))
			elif pass_i == 1:
				ok = not types.has(it["type"])
			if ok:
				res.append(it)
				types[it["type"]] = true
				topics[it["topic"]] = true
	return res


static func random_pick(items: Array, seed_v: int, n: int = N) -> Array:
	return pick(items, {}, seed_v, [], [], n)


static func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t


## Safe read of the "recently played" routes: our own list plus the older "Surprise me" list if it holds strings.
static func recent_routes(save_d: Dictionary) -> Array:
	var out: Array = []
	for k in ["sp_recent", "gp_recent"]:
		var v: Variant = save_d.get(k, [])
		if v is Array:
			for x in v:
				if x is String and not out.has(x):
					out.append(x)
	return out


static func push_recent(list: Variant, route: String, cap: int = 12) -> Array:
	var out: Array = []
	if list is Array:
		for x in list:
			if x is String and x != route:
				out.append(x)
	out.append(route)
	while out.size() > cap:
		out.pop_front()
	return out
