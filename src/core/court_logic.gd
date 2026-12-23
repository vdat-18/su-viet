extends RefCounted
## "Trieu dinh" (court swipe, Reigns-style) core. Pure and deterministic: no nodes, no Save access, own seeded RNG.
##   const CT := preload("res://src/core/court_logic.gd")
##   var s := CT.new_reign("ly", 12345)       # state Dictionary; s["cur"] is the first card id
##   CT.choose(s, "L")                        # or "R"; returns {fx, dead, win, ...}; draws the next card
##   CT.wise_side(s)                          # scripted 'wise' policy used by the tests
## Data: src/data/court_swipe.json (4 settings x 30 cards, 32 endings; AI draft, needs a teacher's review).
##
## Rules:
##  - Four meters 0..100, start 50: Dan (people), Quan (army), Kho (treasury), Uy (authority).
##  - A card option has 4 impact LEVELS (-3..3) in that order; AMT[level] points are applied. Any meter <= 0 or >= 100 ends the reign.
##  - Surviving TARGET cards wins the reign.
##  - Drawing: a card never repeats within HIST (10) turns; a follow-up card ("need" flag) appears only after the flag
##    was set by an earlier choice, once, and is boosted; a card where BOTH options would end the reign is skipped
##    (meters stay winnable); when a meter is in the danger band, cards that can pull it back are boosted.
##  - Save keys (used by the screen): tdn_best {set: most cards survived}, tdn_wins {set: times won}, tdn_endings {ending id: 1}.

const PATH := "res://src/data/court_swipe.json"
const AMT := [0, 4, 8, 13]
const START := 50
const TARGET := 40
const HIST := 10
const DANGER_LO := 25
const DANGER_HI := 75
const HELP_BOOST := 2.0
const FOLLOW_BOOST := 4.0
const METERS := 4

static var _cache: Dictionary = {}
static var _by_id: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
				for c: Dictionary in _cache.get("cards", []):
					_by_id[str(c["id"])] = c
	return _cache


static func settings() -> Array:
	return data().get("settings", [])


static func setting_ids() -> Array:
	var out: Array = []
	for s: Dictionary in settings():
		out.append(str(s["id"]))
	return out


static func setting(id: String) -> Dictionary:
	for s: Dictionary in settings():
		if str(s["id"]) == id:
			return s
	return {}


static func cards() -> Array:
	return data().get("cards", [])


static func cards_of(set_id: String) -> Array:
	var out: Array = []
	for c: Dictionary in cards():
		if str(c["set"]) == set_id:
			out.append(c)
	return out


static func card(id: String) -> Dictionary:
	data()
	return _by_id.get(id, {})


static func endings() -> Array:
	return data().get("endings", [])


static func ending_id(set_id: String, meter: int, high: bool) -> String:
	return "%s_%d" % [set_id, meter * 2 + (1 if high else 0)]


static func ending(id: String) -> Dictionary:
	for e: Dictionary in endings():
		if str(e["id"]) == id:
			return e
	return {}


# ---- meters ----------------------------------------------------------------------------------------

static func amount(level: int) -> int:
	return (1 if level > 0 else -1 if level < 0 else 0) * int(AMT[mini(absi(level), 3)])


static func apply_fx(m: Array, fx: Array) -> Array:
	var out: Array = []
	for i in METERS:
		out.append(int(m[i]) + amount(int(fx[i])))
	return out


static func is_dead(m: Array) -> bool:
	for i in METERS:
		if int(m[i]) <= 0 or int(m[i]) >= 100:
			return true
	return false


## Smaller = safer: sum of cubed distance from the centre.
static func danger(m: Array) -> float:
	var d := 0.0
	for i in METERS:
		d += pow(absf(float(m[i]) - 50.0) / 50.0, 3.0)
	return d


static func in_danger(m: Array) -> bool:
	for i in METERS:
		if int(m[i]) <= DANGER_LO or int(m[i]) >= DANGER_HI:
			return true
	return false


# ---- reign state -----------------------------------------------------------------------------------

static func new_reign(set_id: String, seed_v: int) -> Dictionary:
	var s := {"set": set_id, "seed": seed_v, "r": (seed_v * 2654435761 + 97) & 0x7fffffff, "turn": 0, "m": [START, START, START, START],
		"flags": {}, "hist": [], "played": [], "choices": [], "cur": "", "over": false, "win": false, "end_id": "", "last_fx": [0, 0, 0, 0]}
	s["cur"] = _draw(s)
	return s


static func _rnd(s: Dictionary) -> float:
	var r: int = (int(s["r"]) * 1103515245 + 12345) & 0x7fffffff
	s["r"] = r
	return float(r >> 7) / float(1 << 24)


## Eligible cards with their weights, for the current state.
static func candidates(s: Dictionary) -> Array:
	var out: Array = []
	var hist: Array = s["hist"]
	var recent := hist.slice(maxi(hist.size() - HIST, 0))
	var m: Array = s["m"]
	var danger_now := in_danger(m)
	var d0 := danger(m)
	for c: Dictionary in cards_of(str(s["set"])):
		var id := str(c["id"])
		if recent.has(id):
			continue
		var w := float(c.get("w", 1))
		if c.has("need"):
			if not (s["flags"] as Dictionary).has(str(c["need"])) or (s["played"] as Array).has(id):
				continue
			w *= FOLLOW_BOOST
		var rl := apply_fx(m, c["L"]["fx"])
		var rr := apply_fx(m, c["R"]["fx"])
		if is_dead(rl) and is_dead(rr):
			continue
		if danger_now and (danger(rl) < d0 or danger(rr) < d0):
			w *= HELP_BOOST
		out.append([id, w])
	return out


static func _draw(s: Dictionary) -> String:
	var cs := candidates(s)
	if cs.is_empty():
		# never happens with the shipped data; relax the repeat rule rather than deadlock
		s["hist"] = []
		cs = candidates(s)
		if cs.is_empty():
			return ""
	var tot := 0.0
	for e in cs:
		tot += float(e[1])
	var x := _rnd(s) * tot
	for e in cs:
		x -= float(e[1])
		if x < 0.0:
			return str(e[0])
	return str(cs[cs.size() - 1][0])


## Apply a swipe ("L" or "R") to the current card. Returns {fx, side, dead, win, end_id}.
static func choose(s: Dictionary, side: String) -> Dictionary:
	if bool(s["over"]) or str(s["cur"]) == "":
		return {}
	var c := card(str(s["cur"]))
	var opt: Dictionary = c[side]
	var fx: Array = opt["fx"]
	var old: Array = s["m"]
	var m := apply_fx(old, fx)
	s["m"] = m
	s["last_fx"] = fx.duplicate()
	if opt.has("flag"):
		(s["flags"] as Dictionary)[str(opt["flag"])] = true
	(s["hist"] as Array).append(str(c["id"]))
	(s["played"] as Array).append(str(c["id"]))
	(s["choices"] as Array).append(side)
	s["turn"] = int(s["turn"]) + 1
	var res := {"fx": fx.duplicate(), "side": side, "dead": false, "win": false, "end_id": ""}
	if is_dead(m):
		for i in METERS:
			if int(m[i]) <= 0 or int(m[i]) >= 100:
				s["end_id"] = ending_id(str(s["set"]), i, int(m[i]) >= 100)
				break
		s["over"] = true
		res["dead"] = true
	elif int(s["turn"]) >= TARGET:
		s["over"] = true
		s["win"] = true
		res["win"] = true
	else:
		s["cur"] = _draw(s)
	res["end_id"] = str(s["end_id"])
	return res


# ---- policies (tests, hints) -----------------------------------------------------------------------

## The 'wise' scripted policy: the side that leaves the meters safest (never a side that ends the reign if the other does not).
static func wise_side(s: Dictionary) -> String:
	var c := card(str(s["cur"]))
	var best := "L"
	var bs := INF
	for side in ["L", "R"]:
		var r := apply_fx(s["m"], c[side]["fx"])
		var sc := danger(r) + (100.0 if is_dead(r) else 0.0)
		if sc < bs:
			bs = sc
			best = side
	return best


## Play a whole reign with a policy: "wise", "L" or "R". Returns the final state.
static func play(set_id: String, seed_v: int, policy: String) -> Dictionary:
	var s := new_reign(set_id, seed_v)
	var guard := 0
	while not bool(s["over"]) and guard < 200:
		choose(s, wise_side(s) if policy == "wise" else policy)
		guard += 1
	return s


# ---- "Dieu co that" list ---------------------------------------------------------------------------

## Facts of the cards played in a reign: [{vi, en, illus}] (illustrative scenarios are labelled as such by the screen).
static func reign_facts(s: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for id in s["played"]:
		if seen.has(id):
			continue
		seen[id] = true
		var c := card(str(id))
		if c.is_empty():
			continue
		out.append({"fact": c["fact"], "illus": bool(c.get("illus", false)), "id": str(id)})
	return out


## Real (not illustrative) facts first, so a reign list leads with the documented ones.
static func facts_sorted(list: Array) -> Array:
	var real: Array = []
	var ill: Array = []
	for f in list:
		(ill if bool(f["illus"]) else real).append(f)
	return real + ill


static func illus_share() -> float:
	var n := 0
	for c: Dictionary in cards():
		if bool(c.get("illus", false)):
			n += 1
	return float(n) / maxf(1.0, float(cards().size()))


# ---- save helpers ----------------------------------------------------------------------------------

static func sanitize_map(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k in v:
			out[str(k)] = int(v[k])
	return out


## Record a finished reign: returns the new maps {best, wins, endings} and whether it is a new best / a new ending.
static func record(best: Variant, wins: Variant, found: Variant, s: Dictionary) -> Dictionary:
	var b := sanitize_map(best)
	var w := sanitize_map(wins)
	var f := sanitize_map(found)
	var k := str(s["set"])
	var turn := int(s["turn"])
	var new_best := turn > int(b.get(k, 0))
	if new_best:
		b[k] = turn
	if bool(s["win"]):
		w[k] = int(w.get(k, 0)) + 1
	var new_end := false
	if str(s["end_id"]) != "" and not f.has(str(s["end_id"])):
		f[str(s["end_id"])] = 1
		new_end = true
	return {"best": b, "wins": w, "endings": f, "new_best": new_best, "new_end": new_end}


static func lesson_unlocked(wins: Variant) -> bool:
	var w := sanitize_map(wins)
	for v in w.values():
		if int(v) > 0:
			return true
	return false
