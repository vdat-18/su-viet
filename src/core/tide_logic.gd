extends RefCounted
## "Canh nuoc Bach Dang" (tide game) core. Pure and deterministic given the seed: no nodes, no Save access.
##   const TG := preload("res://src/core/tide_logic.gd")
##   var s := TG.new_game(0, false, 1234)     # level index 0, normal mode, seed
##   TG.plant(s, lane, col)                    # only while the tide is low
##   TG.step(s)                                # one logic tick (the screen calls it 10 times a second)
## Data: src/data/tide_game.json (levels + "Em vua hoc" facts, AI draft; the cells, ticks and stakes are game numbers).
##
## Rules (all integers):
##  - The tide goes round a cycle of P ticks: LOW (level 1), RISE, HIGH (level 10), FALL. 10 ticks = 1 second.
##  - Level <= PLANT_MAX: the stakes are in the air, the player may plant (1 stake from the hand, then a short rest = 1 "nhip").
##  - Level >= SAFE: the water is high, the stakes are hidden and the enemy boats move toward the bank (column 0).
##    A boat covers exactly `m` cells per tide cycle (slow 1, normal 2, fast 3), so where it will stop is predictable.
##  - Level < SAFE: boats stand still. A boat that stands on a cell holding enough stakes runs aground and is sunk
##    (light boat: 1 stake, big boat: 2 stakes; the stakes are used up).
##  - A boat that reaches column 0 has leaked. Win = sunk >= goal and leaked <= limit. Stars: 1 win, 2 leaked <= 1, 3 no leak.
## Save keys (used by the screen): tide_best {"<n|e>_<level id>": score}, tide_stars {same keys: 0-3}, tide_easy (bool).

const PATH := "res://src/data/tide_game.json"
const W := 7                 ## columns: 0 = our bank, 6 = where the boats come in
const SAFE := 6              ## water at or above this: boats move, stakes hidden
const PLANT_MAX := 4         ## water at or below this: stakes can be planted
const MAX_STAKES := 2
const RISE := 15
const HIGH := 30
const MAX_CYCLES := 40
const CD_NORMAL := 4
const CD_EASY := 2
const EASY_EXTRA_LOW := 15
const PTS_LIGHT := 100
const PTS_BIG := 200
const PTS_LEFT := 20
const PTS_LEAK := 30
const SPEEDS := {"s": 1, "n": 2, "f": 3}

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
	return _cache


static func levels() -> Array:
	return data().get("levels", [])


static func level_count() -> int:
	return levels().size()


static func facts(i: int) -> Array:
	var lv: Array = levels()
	return (lv[i].get("facts", []) if i >= 0 and i < lv.size() else [])


# ---- tide -----------------------------------------------------------------------------------------

## Water level (1..10) at position `pos` (0..P-1) of the cycle.
static func level_at(low: int, pos: int) -> int:
	if pos < low:
		return 1
	pos -= low
	if pos < RISE:
		return 1 + (9 * (pos + 1)) / RISE
	pos -= RISE
	if pos < HIGH:
		return 10
	pos -= HIGH
	return 10 - (9 * (pos + 1)) / RISE


static func period(low: int) -> int:
	return low + RISE + HIGH + RISE


## Ticks per cycle during which the boats move (level >= SAFE).
static func moving_ticks(low: int) -> int:
	var n := 0
	for p in period(low):
		if level_at(low, p) >= SAFE:
			n += 1
	return n


## "low", "rise", "high" or "fall" (position in the cycle).
static func phase(s: Dictionary) -> String:
	var pos := int(s["t"]) % int(s["P"])
	var low := int(s["low"])
	if pos < low:
		return "low"
	if pos < low + RISE:
		return "rise"
	return "high" if pos < low + RISE + HIGH else "fall"


## "plant" (stakes can be planted), "mid" (neither) or "flow" (boats move).
static func zone(level: int) -> String:
	if level <= PLANT_MAX:
		return "plant"
	return "flow" if level >= SAFE else "mid"


# ---- new game ------------------------------------------------------------------------------------

static func new_game(li: int, easy: bool = false, seed_value: int = 1) -> Dictionary:
	var lv: Dictionary = levels()[clampi(li, 0, level_count() - 1)]
	var low := int(lv["low"]) + (EASY_EXTRA_LOW if easy else 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var lanes := int(lv["lanes"])
	var total := 0
	for wave: Array in lv["waves"]:
		total += wave.size()
	var s := {
		"li": li, "id": str(lv["id"]), "easy": easy, "lanes": lanes, "low": low, "P": period(low), "mw": moving_ticks(low),
		"t": 0, "cycle": 0, "level": 1,
		"stakes": [], "boats": [], "next_id": 1,
		"hand": int(lv["hand"]) + (3 if easy else 0), "refill": int(lv["refill"]) + (1 if easy else 0),
		"cap": int(lv["cap"]) + (2 if easy else 0), "cd": 0, "cd_len": CD_EASY if easy else CD_NORMAL,
		"goal": maxi(1, int(lv["goal"]) - (1 if easy else 0)), "limit": int(lv["limit"]) + (2 if easy else 0),
		"ghost": easy or bool(lv.get("ghost", false)),
		"sunk": 0, "sunk_big": 0, "leaked": 0, "total": total, "spawned": 0,
		"waves": lv["waves"], "rng": rng, "events": [], "finished": false, "won": false, "why": "",
	}
	(s["stakes"] as Array).resize(lanes * W)
	(s["stakes"] as Array).fill(0)
	_spawn_wave(s, 0)
	return s


static func idx(s: Dictionary, lane: int, col: int) -> int:
	return lane * W + col


## Boat codes: letter = speed (s n f), capital = big boat (needs 2 stakes), optional digit = start column.
static func _spawn_wave(s: Dictionary, n: int) -> void:
	var waves: Array = s["waves"]
	if n >= waves.size():
		return
	var lanes := int(s["lanes"])
	var rng: RandomNumberGenerator = s["rng"]
	var order: Array = range(lanes)
	for i in range(lanes - 1, 0, -1):   # seeded shuffle: the boats of one wave start in different lanes where possible
		var j := rng.randi_range(0, i)
		var tmp: Variant = order[i]
		order[i] = order[j]
		order[j] = tmp
	var k := 0
	for code: String in waves[n]:
		var cls := code.substr(0, 1)
		var big := cls != cls.to_lower()
		var col := int(code.substr(1)) if code.length() > 1 else W - 1
		var lane := int(order[k % lanes])
		k += 1
		s["boats"].append({"id": s["next_id"], "lane": lane, "col": col, "m": int(SPEEDS[cls.to_lower()]), "big": big, "acc": 0})
		s["next_id"] = int(s["next_id"]) + 1
		s["spawned"] = int(s["spawned"]) + 1
		(s["events"] as Array).append("spawn")


# ---- actions -------------------------------------------------------------------------------------

## "" when a stake can be planted at (lane, col), else a refusal code.
static func can_plant(s: Dictionary, lane: int, col: int) -> String:
	if bool(s["finished"]):
		return "done"
	if lane < 0 or lane >= int(s["lanes"]) or col < 1 or col >= W:
		return "bank"
	if int(s["level"]) > PLANT_MAX:
		return "tide"
	if int(s["cd"]) > 0:
		return "rest"
	if int(s["hand"]) <= 0:
		return "hand"
	for b: Dictionary in s["boats"]:
		if int(b["lane"]) == lane and int(b["col"]) == col:
			return "boat"
	if (s["stakes"] as Array)[idx(s, lane, col)] >= MAX_STAKES:
		return "full"
	return ""


static func plant(s: Dictionary, lane: int, col: int) -> String:
	var why := can_plant(s, lane, col)
	if why != "":
		return why
	var i := idx(s, lane, col)
	(s["stakes"] as Array)[i] += 1
	s["hand"] = int(s["hand"]) - 1
	s["cd"] = int(s["cd_len"])
	return ""


static func stakes_at(s: Dictionary, lane: int, col: int) -> int:
	return int((s["stakes"] as Array)[idx(s, lane, col)])


## Column where the boat will stand when the tide next falls (<= 0: it would leak). Valid while the boats rest.
static func predicted(b: Dictionary) -> int:
	return int(b["col"]) - int(b["m"])


static func need(b: Dictionary) -> int:
	return 2 if bool(b["big"]) else 1


# ---- one tick ------------------------------------------------------------------------------------

## Advance the game by one tick. Returns the events of this tick: "spawn", "sink", "sink_big", "leak", "win", "lose".
static func step(s: Dictionary) -> Array:
	var ev: Array = []
	s["events"] = ev
	if bool(s["finished"]):
		return ev
	var t := int(s["t"]) + 1
	s["t"] = t
	var p := int(s["P"])
	if t % p == 0:
		s["cycle"] = t / p
		_spawn_wave(s, int(s["cycle"]))
		s["hand"] = mini(int(s["cap"]), int(s["hand"]) + int(s["refill"]))
		for b: Dictionary in s["boats"]:
			b["acc"] = 0
	var lvl := level_at(int(s["low"]), t % p)
	s["level"] = lvl
	if int(s["cd"]) > 0:
		s["cd"] = int(s["cd"]) - 1
	var boats: Array = s["boats"]
	if lvl >= SAFE:
		var mw := int(s["mw"])
		for b: Dictionary in boats:
			b["acc"] = int(b["acc"]) + int(b["m"])
			if int(b["acc"]) >= mw:
				b["acc"] = int(b["acc"]) - mw
				b["col"] = int(b["col"]) - 1
		for i in range(boats.size() - 1, -1, -1):
			if int(boats[i]["col"]) <= 0:
				boats.remove_at(i)
				s["leaked"] = int(s["leaked"]) + 1
				ev.append("leak")
	else:
		for i in range(boats.size() - 1, -1, -1):
			var b: Dictionary = boats[i]
			var k := idx(s, int(b["lane"]), int(b["col"]))
			var n := need(b)
			if (s["stakes"] as Array)[k] >= n:
				(s["stakes"] as Array)[k] -= n
				boats.remove_at(i)
				s["sunk"] = int(s["sunk"]) + 1
				if bool(b["big"]):
					s["sunk_big"] = int(s["sunk_big"]) + 1
					ev.append("sink_big")
				else:
					ev.append("sink")
	_check_end(s, ev)
	return ev


static func _check_end(s: Dictionary, ev: Array) -> void:
	var left := (s["boats"] as Array).size() + int(s["total"]) - int(s["spawned"])   # boats still in play or yet to come
	var lose := ""
	if int(s["leaked"]) > int(s["limit"]):
		lose = "leaks"
	elif int(s["sunk"]) + left < int(s["goal"]):
		lose = "goal"
	elif int(s["cycle"]) >= MAX_CYCLES:
		lose = "time"
	if lose != "":
		s["finished"] = true
		s["won"] = false
		s["why"] = lose
		ev.append("lose")
	elif left == 0:
		s["finished"] = true
		s["won"] = int(s["sunk"]) >= int(s["goal"])
		s["why"] = "" if bool(s["won"]) else "goal"
		ev.append("win" if bool(s["won"]) else "lose")


# ---- score ---------------------------------------------------------------------------------------

static func score(s: Dictionary) -> int:
	var light := int(s["sunk"]) - int(s["sunk_big"])
	var v := light * PTS_LIGHT + int(s["sunk_big"]) * PTS_BIG - int(s["leaked"]) * PTS_LEAK
	if bool(s["won"]):
		v += int(s["hand"]) * PTS_LEFT
	return maxi(0, v)


static func stars(s: Dictionary) -> int:
	if not bool(s["won"]):
		return 0
	if int(s["leaked"]) == 0:
		return 3
	return 2 if int(s["leaked"]) <= 1 else 1


## Save key part for a mode: "n_l1" / "e_l1".
static func key(s: Dictionary) -> String:
	return ("e_" if bool(s["easy"]) else "n_") + str(s["id"])


# ---- bots (tests use these; they only read the state and call plant) --------------------------------

## A bot that knows where every boat will stop: plants where a boat is about to stand, the boats nearest
## to leaking first. `skill` 0..1 is the share of (boat, tide) pairs it notices (1 = perfect).
static func bot_plant(s: Dictionary, rng: RandomNumberGenerator, skill: float = 1.0) -> void:
	if int(s["level"]) > PLANT_MAX or int(s["cd"]) > 0 or int(s["hand"]) <= 0 or bool(s["finished"]):
		return
	var targets: Array = []
	for b: Dictionary in s["boats"]:
		var pc := predicted(b)
		if pc < 1:
			continue
		if (int(b["id"]) * 37 + int(s["cycle"]) * 11 + int(rng.seed)) % 100 >= int(skill * 100.0):
			continue   # this boat is not noticed in this tide
		if stakes_at(s, int(b["lane"]), pc) >= need(b):
			continue
		# a boat that would leak at the next window if missed now is the most urgent
		var urgent := 0 if pc - int(b["m"]) <= 0 else 1
		targets.append([urgent, pc, b])
	targets.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	for tg: Array in targets:
		var b: Dictionary = tg[2]
		if plant(s, int(b["lane"]), int(tg[1])) == "":
			return


## A bot that taps random cells whenever it is allowed (a child pressing everywhere).
static func bot_random(s: Dictionary, rng: RandomNumberGenerator) -> void:
	if int(s["level"]) > PLANT_MAX:
		return
	plant(s, rng.randi_range(0, int(s["lanes"]) - 1), rng.randi_range(1, W - 1))


## Play a whole game with a bot. kind: "oracle", "random", "idle". Returns the final state.
static func play_bot(li: int, easy: bool, seed_value: int, kind: String, skill: float = 1.0) -> Dictionary:
	var s := new_game(li, easy, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7 + 3
	var guard := 0
	while not bool(s["finished"]) and guard < 60000:
		match kind:
			"oracle": bot_plant(s, rng, skill)
			"random": bot_random(s, rng)
		step(s)
		guard += 1
	s["ticks_played"] = guard
	return s
