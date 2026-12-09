extends RefCounted
## "Thử thách đột biến" (mutator challenge): pure data and scoring, headless-testable.
## A mutator is a rule that makes a normal battle harder; the player picks 1-3 and earns a score multiplier.
## The battle side lives in src/game/mutators.gd, the screen in src/ui/mutators.gd.
## Save keys (all separate from the campaign): mu_best {episode id: best score}, mu_stars {episode id: best stars 0-3},
## mu_runs (int), mu_wins (int), mu_sel (last chosen ids).

const MAX_PICK := 3

## id -> score bonus (the multiplier is 1 + the sum of the picked bonuses) and its tuning value.
const DEFS := [
	{"id": "fog", "bonus": 0.2},
	{"id": "fast", "bonus": 0.3, "speed": 1.3},
	{"id": "brittle", "bonus": 0.3, "hurt": 1.5},
	{"id": "onelife", "bonus": 0.5, "hp": 0.4},
	{"id": "fewallies", "bonus": 0.2},
	{"id": "horde", "bonus": 0.4, "extra": 0.5},
	{"id": "timer", "bonus": 0.3},
	{"id": "nosupply", "bonus": 0.2},
]


static func ids() -> Array:
	var out: Array = []
	for d in DEFS:
		out.append(str(d["id"]))
	return out


static func def(id: String) -> Dictionary:
	for d in DEFS:
		if str(d["id"]) == id:
			return d
	return {}


## Clean a list of ids: known ids only, no duplicates, at most MAX_PICK, in the canonical order.
static func clean(list: Array) -> Array:
	var out: Array = []
	for id in ids():
		if list.has(id) and out.size() < MAX_PICK:
			out.append(id)
	return out


## "a,b,c" (a --mutators= argument) -> clean id list.
static func parse(text: String) -> Array:
	var raw: Array = []
	for p in text.split(",", false):
		raw.append(p.strip_edges())
	return clean(raw)


static func multiplier(picked: Array) -> float:
	var m := 1.0
	for id in clean(picked):
		m += float(def(id).get("bonus", 0.0))
	return snappedf(m, 0.01)


static func speed_mul(picked: Array) -> float:
	return float(def("fast")["speed"]) if picked.has("fast") else 1.0


static func hurt_mul(picked: Array) -> float:
	return float(def("brittle")["hurt"]) if picked.has("brittle") else 1.0


static func hp_mul(picked: Array) -> float:
	return float(def("onelife")["hp"]) if picked.has("onelife") else 1.0


## Allies kept at the start: half (rounded up, at least 1 when there was any).
static func ally_keep(n: int, picked: Array) -> int:
	if n <= 0 or not picked.has("fewallies"):
		return n
	return maxi(1, int(ceil(float(n) / 2.0)))


## Number of extra enemies on top of `n` in a wave.
static func horde_extra(n: int, picked: Array) -> int:
	if not picked.has("horde"):
		return 0
	return int(round(float(n) * float(def("horde")["extra"])))


## Seconds allowed (game time, quizzes and upgrade screens do not count).
static func time_limit(cycles: int) -> float:
	return 120.0 + 90.0 * float(cycles + 1)


## Score of a finished run. A lost run still scores half of what it earned.
static func score(merit: int, kills: int, win: bool, picked: Array) -> int:
	var base := float(maxi(0, merit) + 3 * maxi(0, kills) + (100 if win else 0))
	if not win:
		base *= 0.5
	return int(round(base * multiplier(picked)))


## 0 for a lost run; 1 for a win; +1 when the hero ended with at least half health; +1 with a multiplier of 1.7 or more.
static func stars(win: bool, hp_frac: float, picked: Array) -> int:
	if not win:
		return 0
	var s := 1
	if hp_frac >= 0.5:
		s += 1
	if multiplier(picked) >= 1.7:
		s += 1
	return s


static func _save() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Save")


static func _map(key: String) -> Dictionary:
	var v: Variant = _save().get_v(key, {})
	return v if v is Dictionary else {}


static func best(ep_id: String) -> int:
	return int(_map("mu_best").get(ep_id, 0))


static func best_stars(ep_id: String) -> int:
	return int(_map("mu_stars").get(ep_id, 0))


static func total_stars() -> int:
	var n := 0
	for k in _map("mu_stars"):
		n += int(_map("mu_stars")[k])
	return n


## Record a finished run. Returns {"score", "stars", "new_best"}. Never touches the campaign keys
## (done, stars, merit, unlocks).
static func record(ep_id: String, win: bool, merit: int, kills: int, hp_frac: float, picked: Array) -> Dictionary:
	var sv := _save()
	var p := clean(picked)
	var sc := score(merit, kills, win, p)
	var st := stars(win, hp_frac, p)
	var b := _map("mu_best").duplicate()
	var s := _map("mu_stars").duplicate()
	var new_best := sc > int(b.get(ep_id, 0))
	if new_best:
		b[ep_id] = sc
	if st > int(s.get(ep_id, 0)):
		s[ep_id] = st
	sv.set_v("mu_best", b)
	sv.set_v("mu_stars", s)
	sv.set_v("mu_runs", int(sv.get_v("mu_runs", 0)) + 1)
	if win:
		sv.set_v("mu_wins", int(sv.get_v("mu_wins", 0)) + 1)
	sv.save()
	return {"score": sc, "stars": st, "new_best": new_best}
