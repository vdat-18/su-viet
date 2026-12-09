extends RefCounted
## "Surprise me": which activities a child can use now, and a random pick that avoids recent ones.
## Pure logic, no engine singletons. Names and descriptions: sp_n_<id> / sp_d_<id> in src/data/ui/surprise.json.

## need = reached episodes (finished, or a card found) the target screen requires to be playable.
const ACTIVITIES := [
	{"id": "daily", "route": "daily"},
	{"id": "review", "route": "review", "need": 1},
	{"id": "who", "route": "minigames", "args": {"game": "who"}},
	{"id": "place", "route": "minigames", "args": {"game": "place"}},
	{"id": "tf", "route": "minigames", "args": {"game": "tf"}},
	{"id": "cause", "route": "minigames2", "args": {"game": "cause"}},
	{"id": "era", "route": "minigames2", "args": {"game": "era"}},
	{"id": "order", "route": "order", "need": 3},
	{"id": "picquiz", "route": "picquiz", "need": 1},
	{"id": "jigsaw", "route": "jigsaw"},
	{"id": "spotdiff", "route": "spotdiff"},
	{"id": "drum", "route": "drum"},
	{"id": "memory", "route": "memory"},
	{"id": "whoami", "route": "whoami"},
	{"id": "blitz", "route": "blitz"},
	{"id": "factcheck", "route": "factcheck"},
	{"id": "sorter", "route": "sorter"},
	{"id": "crossword", "route": "crossword"},
	{"id": "crossroads", "route": "crossroads"},
	{"id": "mapquiz", "route": "mapquiz"},
	{"id": "listen", "route": "listen"},
]
const KEEP := 8  # how many past picks are remembered


## state: {reached: int, daily_done: bool}
static func available(state: Dictionary) -> Array:
	var reached := int(state.get("reached", 0))
	return ACTIVITIES.filter(func(a: Dictionary) -> bool:
		if a["id"] == "daily" and bool(state.get("daily_done", false)):
			return false
		return reached >= int(a.get("need", 0)))


## Chance weight of an id; recent is oldest first. The newer the play, the smaller the weight.
static func weight(id: String, recent: Array) -> float:
	var i := recent.rfind(id)
	if i < 0:
		return 1.0
	return minf(0.8, 0.02 + 0.1 * (recent.size() - 1 - i))


## A random activity from `list`, never one in `avoid` unless nothing else is left.
static func pick(list: Array, recent: Array, rng: RandomNumberGenerator, avoid: Array = []) -> Dictionary:
	var pool := list.filter(func(a: Dictionary) -> bool: return not avoid.has(a["id"]))
	if pool.is_empty():
		pool = list
	if pool.is_empty():
		return {}
	var total := 0.0
	for a: Dictionary in pool:
		total += weight(a["id"], recent)
	var r := rng.randf() * total
	for a: Dictionary in pool:
		r -= weight(a["id"], recent)
		if r <= 0.0:
			return a
	return pool.back()


## New recent list with `id` as the newest entry; the input is left alone.
static func remember(recent: Variant, id: String) -> Array:
	var out: Array = (recent as Array).duplicate() if recent is Array else []
	out.erase(id)
	out.append(id)
	return out.slice(maxi(0, out.size() - KEEP))


static func target_args(a: Dictionary) -> Dictionary:
	var out: Dictionary = (a.get("args", {}) as Dictionary).duplicate()
	out["back"] = "surprise"
	return out
