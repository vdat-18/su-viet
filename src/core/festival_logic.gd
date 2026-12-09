extends RefCounted
## Pure rules of "Hoi lang": five quick village-festival arcade games, 1 or 2 players on one device.
## Preload this file; it has no class_name. Everything is fixed-step (HZ ticks per second) and
## deterministic: a game is made with new_game(game, seed, light, players) and advanced with
## step(st, [input0, input1]). Scores are game-only numbers, not history.
##
## Input of one player for one tick (see no_input()):  a, b = button pressed THIS tick (an edge, not a hold);
## dx, dy = held direction (-1, 0, 1).  Meaning per game:
##   keo_co   a = pull                        dap_nieu  dx/dy = walk (dy +1 = farther), a = smash
##   dua_ghe  a = left paddle, b = right      tha_dieu  dy +1 = let the line out (kite climbs), -1 = reel in
##   nem_con  a = lock the meter (power, then angle)
## "light" (Che do nhe) = slower and with bigger windows.

const HZ := 30
const GAMES: Array[String] = ["keo_co", "dap_nieu", "dua_ghe", "tha_dieu", "nem_con"]
## AI skill 0..1. 1.0 is the perfect "expert" bot used by the tests.
const SKILL := {"easy": 0.45, "medium": 0.7, "hard": 0.9, "expert": 1.0}

# --- keo_co (tug of war)
const TUG_P := 15        # ticks between beats
const TUG_W := 3         # half-width of the pull window, in ticks
const TUG_CD := 8        # after a good pull
const TUG_STAGGER := 12  # after a pull off the beat
const TUG_LIMIT := 100.0
# --- dap_nieu (blindfold pot)
const POT_FIELD := 60.0
const POT_SPEED := 0.3
const POT_R := 4.0
const POT_HINT_EVERY := 12
const POT_STUN := 45
const POT_TRIES := 3
# --- dua_ghe (boat race)
const BOAT_P := 18
const BOAT_W := 4
const BOAT_MIN_GAP := 8
const BOAT_LEN := 400.0
# --- tha_dieu (kite)
const KITE_HW := 11.0
# --- nem_con (throw the con)
const CON_THROWS := 6
const CON_TP := 60
const CON_TA := 84
const CON_TOL := 8.0
const CON_GAP := 5

const DURATION := {"keo_co": 1350, "dap_nieu": 1200, "dua_ghe": 1800, "tha_dieu": 1200, "nem_con": 1080}


static func no_input() -> Dictionary:
	return {"a": false, "b": false, "dx": 0, "dy": 0}


static func duration(game: String, light: bool = false) -> int:
	if game == "nem_con":
		return CON_THROWS * con_timeout(light)
	return int(DURATION[game])


static func con_timeout(light: bool) -> int:
	return 270 if light else 180


# ------------------------------------------------------------------ setup

static func new_game(game: String, seed_v: int, light: bool = false, players: int = 2) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var st := {"game": game, "seed": seed_v, "light": light, "players": players, "tick": 0, "done": false,
		"duration": duration(game, light), "ai": [{}, {}], "ai_rng": [_rng(seed_v * 7 + 1), _rng(seed_v * 7 + 2)]}
	match game:
		"keo_co":
			st["P"] = TUG_P + (3 if light else 0)
			st["W"] = TUG_W + (2 if light else 0)
			st["pos"] = 0.0
			st["cd"] = [0, 0]
			st["hits"] = [0, 0]
			st["slips"] = [0, 0]
			st["pull"] = [0.0, 0.0]
		"dap_nieu":
			st["tx"] = rng.randf_range(8.0, 52.0)
			st["ty"] = rng.randf_range(20.0, 56.0)
			st["R"] = POT_R + (2.0 if light else 0.0)
			st["x"] = [30.0, 30.0]
			st["y"] = [2.0, 2.0]
			st["stun"] = [0, 0]
			st["misses"] = [0, 0]
			st["finish"] = [-1, -1]   # tick of the hit, or of the last failed try
			st["hit"] = [false, false]
			st["score"] = [0, 0]
			st["hint"] = ["", ""]
			_pot_hints(st)
		"dua_ghe":
			st["P"] = BOAT_P + (3 if light else 0)
			st["W"] = BOAT_W + (2 if light else 0)
			st["pos"] = [0.0, 0.0]
			st["v"] = [0.0, 0.0]
			st["side"] = [-1, -1]
			st["drift"] = [0.0, 0.0]
			st["since"] = [99, 99]
			st["beat_used"] = [-1, -1]
			st["finish"] = [-1, -1]
			st["strokes"] = [0, 0]
			st["good"] = [0, 0]
		"tha_dieu":
			st["hw"] = KITE_HW + (5.0 if light else 0.0)
			st["ph1"] = rng.randf_range(0.0, TAU)
			st["ph2"] = rng.randf_range(0.0, TAU)
			st["ph3"] = rng.randf_range(0.0, TAU)
			st["y"] = [10.0, 10.0]
			st["vy"] = [0.0, 0.0]
			st["down"] = [0, 0]      # crash recovery ticks left
			st["crashes"] = [0, 0]
			st["inband"] = [0, 0]
		"nem_con":
			st["tp"] = (CON_TP * 3) / 2 if light else CON_TP
			st["ta"] = (CON_TA * 3) / 2 if light else CON_TA
			st["tol"] = CON_TOL * (1.5 if light else 1.0)
			st["timeout"] = con_timeout(light)
			var th: Array = []
			for i in CON_THROWS:
				th.append({"tp": rng.randf_range(20.0, 80.0), "ta": rng.randf_range(20.0, 80.0),
					"pp": rng.randi_range(0, 999), "pa": rng.randi_range(0, 999)})
			st["throws"] = th
			st["idx"] = [0, 0]
			st["stage"] = [0, 0]
			st["t"] = [0, 0]
			st["lock_p"] = [-1.0, -1.0]
			st["lock_a"] = [-1.0, -1.0]
			st["t_lock"] = [0, 0]
			st["total"] = [0, 0]
			st["results"] = [[], []]
			st["pdone"] = [false, false]
	return st


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


# ------------------------------------------------------------------ helpers

static func beat_dist(tick: int, period: int) -> int:
	var m := tick % period
	return mini(m, period - m)


static func kite_center(st: Dictionary, t: float) -> float:
	return 50.0 + 22.0 * sin(t / 300.0 + float(st["ph1"])) + 8.0 * sin(t / 110.0 + float(st["ph2"]))


static func kite_gust(st: Dictionary, t: float) -> float:
	return 0.01 * sin(t / 17.0 + float(st["ph3"]))


static func meter(t_local: int, period: int, phase: int) -> float:
	var ph := posmod(t_local + phase, period)
	return 100.0 * absf(2.0 * float(ph) / float(period) - 1.0)


## "left" | "right" | "far" | "near" | "here" : what the crowd shouts at a blindfolded player.
static func pot_hint_for(st: Dictionary, p: int) -> String:
	var dx: float = float(st["tx"]) - float(st["x"][p])
	var dy: float = float(st["ty"]) - float(st["y"][p])
	if dx * dx + dy * dy <= float(st["R"]) * float(st["R"]):
		return "here"
	if absf(dx) > absf(dy):
		return "right" if dx > 0.0 else "left"
	return "far" if dy > 0.0 else "near"


static func _pot_hints(st: Dictionary) -> void:
	for p in 2:
		st["hint"][p] = pot_hint_for(st, p)


# ------------------------------------------------------------------ step

## Advance one tick. inputs = [input of player 0, input of player 1]; missing entries count as idle.
static func step(st: Dictionary, inputs: Array) -> void:
	if bool(st["done"]):
		return
	var inp: Array = [no_input(), no_input()]
	for i in mini(inputs.size(), 2):
		if i < int(st["players"]):
			inp[i] = inputs[i]
	match str(st["game"]):
		"keo_co": _step_tug(st, inp)
		"dap_nieu": _step_pot(st, inp)
		"dua_ghe": _step_boat(st, inp)
		"tha_dieu": _step_kite(st, inp)
		"nem_con": _step_con(st, inp)
	st["tick"] = int(st["tick"]) + 1
	if int(st["tick"]) >= int(st["duration"]):
		st["done"] = true


static func _step_tug(st: Dictionary, inp: Array) -> void:
	var P: int = st["P"]
	var tick: int = st["tick"]
	for p in 2:
		st["pull"][p] = 0.0
		if int(st["cd"][p]) > 0:
			st["cd"][p] = int(st["cd"][p]) - 1
		if bool(inp[p]["a"]) and int(st["cd"][p]) == 0:
			if beat_dist(tick, P) <= int(st["W"]):
				st["pull"][p] = 3.0
				st["hits"][p] = int(st["hits"][p]) + 1
				st["cd"][p] = TUG_CD
			else:
				st["slips"][p] = int(st["slips"][p]) + 1
				st["cd"][p] = TUG_STAGGER
				if not bool(st["light"]):
					st["pull"][p] = -1.0   # slipped: lose footing
	st["pos"] = clampf(float(st["pos"]) + (float(st["pull"][0]) - float(st["pull"][1])) * 0.5, -TUG_LIMIT, TUG_LIMIT)
	if absf(float(st["pos"])) >= TUG_LIMIT:
		st["done"] = true


static func _step_pot(st: Dictionary, inp: Array) -> void:
	var tick: int = st["tick"]
	for p in 2:
		if bool(st["hit"][p]) or int(st["finish"][p]) >= 0:
			continue
		if int(st["stun"][p]) > 0:
			st["stun"][p] = int(st["stun"][p]) - 1
			continue
		if bool(inp[p]["a"]):
			if pot_hint_for(st, p) == "here":
				st["hit"][p] = true
				st["finish"][p] = tick
				var s := 100.0 - float(tick) * 0.2 - 10.0 * int(st["misses"][p])
				st["score"][p] = maxi(10, int(s))
			else:
				st["misses"][p] = int(st["misses"][p]) + 1
				st["stun"][p] = POT_STUN
				if int(st["misses"][p]) >= POT_TRIES:
					st["finish"][p] = tick
			continue
		st["x"][p] = clampf(float(st["x"][p]) + float(clampi(int(inp[p]["dx"]), -1, 1)) * POT_SPEED, 0.0, POT_FIELD)
		st["y"][p] = clampf(float(st["y"][p]) + float(clampi(int(inp[p]["dy"]), -1, 1)) * POT_SPEED, 0.0, POT_FIELD)
	if (tick + 1) % POT_HINT_EVERY == 0:
		_pot_hints(st)
	var over := true
	for p in 2:
		if p < int(st["players"]) and not (bool(st["hit"][p]) or int(st["finish"][p]) >= 0):
			over = false
	if over:
		st["done"] = true


static func _step_boat(st: Dictionary, inp: Array) -> void:
	var tick: int = st["tick"]
	var P: int = st["P"]
	for p in 2:
		if int(st["finish"][p]) >= 0:
			continue
		st["since"][p] = mini(int(st["since"][p]) + 1, 99)
		var side := -1
		if bool(inp[p]["a"]):
			side = 0
		elif bool(inp[p]["b"]):
			side = 1
		if side >= 0 and int(st["since"][p]) >= BOAT_MIN_GAP:
			var k := int(round(float(tick) / float(P)))
			var on_beat: bool = absi(tick - k * P) <= int(st["W"]) and k != int(st["beat_used"][p])
			var boost := 0.0
			st["strokes"][p] = int(st["strokes"][p]) + 1
			if side == int(st["side"][p]):
				st["drift"][p] = float(st["drift"][p]) + 1.0
				boost = 0.05
			elif on_beat:
				boost = 0.35
				st["drift"][p] = maxf(0.0, float(st["drift"][p]) - 0.5)
				st["beat_used"][p] = k
				st["good"][p] = int(st["good"][p]) + 1
			else:
				boost = 0.06
				st["drift"][p] = maxf(0.0, float(st["drift"][p]) - 0.25)
			st["v"][p] = float(st["v"][p]) + boost
			st["side"][p] = side
			st["since"][p] = 0
		st["v"][p] = float(st["v"][p]) * 0.96
		st["pos"][p] = float(st["pos"][p]) + float(st["v"][p]) * maxf(0.35, 1.0 - 0.12 * float(st["drift"][p]))
		if float(st["pos"][p]) >= BOAT_LEN:
			st["finish"][p] = tick
			st["done"] = true


static func _step_kite(st: Dictionary, inp: Array) -> void:
	var t: float = float(st["tick"])
	var c := kite_center(st, t)
	var gust := kite_gust(st, t)
	for p in 2:
		if int(st["down"][p]) > 0:
			st["down"][p] = int(st["down"][p]) - 1
			if int(st["down"][p]) == 0:
				st["y"][p] = 8.0
				st["vy"][p] = 0.0
			continue
		var y: float = st["y"][p]
		var vy: float = st["vy"][p]
		var inside := absf(y - c) <= float(st["hw"])
		vy += -0.02 + 0.06 * float(clampi(int(inp[p]["dy"]), -1, 1)) + (0.012 if inside else 0.0) + gust
		vy *= 0.9
		y += vy
		if y >= 100.0:
			y = 100.0
			vy = minf(vy, 0.0)
		if y <= 0.0:
			st["y"][p] = 0.0
			st["vy"][p] = 0.0
			st["down"][p] = 60
			st["crashes"][p] = int(st["crashes"][p]) + 1
			continue
		st["y"][p] = y
		st["vy"][p] = vy
		if absf(y - c) <= float(st["hw"]):
			st["inband"][p] = int(st["inband"][p]) + 1


static func con_meters(st: Dictionary, p: int) -> Array:
	var i: int = st["idx"][p]
	if i >= CON_THROWS:
		return [0.0, 0.0]
	var th: Dictionary = st["throws"][i]
	var t: int = st["t"][p]
	return [meter(t, int(st["tp"]), int(th["pp"])), meter(t, int(st["ta"]), int(th["pa"]))]


static func _step_con(st: Dictionary, inp: Array) -> void:
	var all_done := true
	for p in 2:
		if bool(st["pdone"][p]):
			continue
		if p >= int(st["players"]):
			continue
		all_done = false
		var i: int = st["idx"][p]
		var m: Array = con_meters(st, p)
		if bool(inp[p]["a"]):
			if int(st["stage"][p]) == 0:
				st["lock_p"][p] = m[0]
				st["stage"][p] = 1
				st["t_lock"][p] = int(st["t"][p])
			elif int(st["t"][p]) - int(st["t_lock"][p]) >= CON_GAP:
				st["lock_a"][p] = m[1]
				_con_resolve(st, p)
				continue
		st["t"][p] = int(st["t"][p]) + 1
		if int(st["t"][p]) >= int(st["timeout"]):
			_con_resolve(st, p)
	if all_done:
		st["done"] = true


static func _con_resolve(st: Dictionary, p: int) -> void:
	var i: int = st["idx"][p]
	var th: Dictionary = st["throws"][i]
	var pts := 0
	var kind := "miss"
	if float(st["lock_p"][p]) >= 0.0 and float(st["lock_a"][p]) >= 0.0:
		var ep := absf(float(st["lock_p"][p]) - float(th["tp"]))
		var ea := absf(float(st["lock_a"][p]) - float(th["ta"]))
		var tol: float = st["tol"]
		if ep <= tol and ea <= tol:
			pts = 10
			kind = "hoop"
		elif ep <= tol * 2.0 and ea <= tol * 2.0:
			pts = 4
			kind = "rim"
	st["total"][p] = int(st["total"][p]) + pts
	st["results"][p].append(kind)
	st["idx"][p] = i + 1
	st["stage"][p] = 0
	st["t"][p] = 0
	st["lock_p"][p] = -1.0
	st["lock_a"][p] = -1.0
	if i + 1 >= CON_THROWS:
		st["pdone"][p] = true


# ------------------------------------------------------------------ result

## {"scores": [s0, s1], "winner": 0 | 1 | -1 (draw)}. Valid at any time (leader so far).
static func result(st: Dictionary) -> Dictionary:
	var s: Array = [0, 0]
	var w := -1
	match str(st["game"]):
		"keo_co":
			var pos: float = st["pos"]
			s = [int(clampf(50.0 + pos * 0.5, 0.0, 100.0)), int(clampf(50.0 - pos * 0.5, 0.0, 100.0))]
			w = 0 if pos > 0.0 else (1 if pos < 0.0 else -1)
		"dap_nieu":
			s = [int(st["score"][0]), int(st["score"][1])]
			w = 0 if s[0] > s[1] else (1 if s[1] > s[0] else -1)
		"dua_ghe":
			s = [int(minf(float(st["pos"][0]), BOAT_LEN)), int(minf(float(st["pos"][1]), BOAT_LEN))]
			var f0: int = st["finish"][0]
			var f1: int = st["finish"][1]
			if f0 >= 0 and (f1 < 0 or f0 < f1):
				w = 0
			elif f1 >= 0 and (f0 < 0 or f1 < f0):
				w = 1
			elif f0 >= 0 and f0 == f1:
				w = 0 if float(st["pos"][0]) > float(st["pos"][1]) else (1 if float(st["pos"][1]) > float(st["pos"][0]) else -1)
			else:
				w = 0 if s[0] > s[1] else (1 if s[1] > s[0] else -1)
		"tha_dieu":
			s = [int(st["inband"][0]), int(st["inband"][1])]
			w = 0 if s[0] > s[1] else (1 if s[1] > s[0] else -1)
		"nem_con":
			s = [int(st["total"][0]), int(st["total"][1])]
			w = 0 if s[0] > s[1] else (1 if s[1] > s[0] else -1)
	if int(st["players"]) < 2:
		w = 0
	return {"scores": s, "winner": w}


## Best possible single-player score, for "x% of the best" bars.
static func max_score(game: String) -> int:
	match game:
		"keo_co": return 100
		"dap_nieu": return 100
		"dua_ghe": return int(BOAT_LEN)
		"tha_dieu": return DURATION["tha_dieu"]
		_: return CON_THROWS * 10
	return 100


# ------------------------------------------------------------------ AI

## Input for player p this tick. skill: see SKILL (1.0 = perfect). Uses st["ai"][p] and st["ai_rng"][p].
static func ai_input(st: Dictionary, p: int, skill: float) -> Dictionary:
	var out := no_input()
	if bool(st["done"]):
		return out
	var rng: RandomNumberGenerator = st["ai_rng"][p]
	var mem: Dictionary = st["ai"][p]
	var miss := 1.0 - skill
	var tick: int = st["tick"]
	match str(st["game"]):
		"keo_co":
			var P: int = st["P"]
			if tick % P == 1:
				mem["plan"] = tick + P - 1 + int(round(rng.randfn(0.0, miss * float(st["W"]) * 1.6)))
				mem["skip"] = rng.randf() < miss * 0.5
			if int(mem.get("plan", -1)) == tick and not bool(mem.get("skip", false)):
				out["a"] = true
		"dap_nieu":
			if bool(st["hit"][p]) or int(st["finish"][p]) >= 0:
				return out
			if tick % POT_HINT_EVERY == 0 or not mem.has("h"):
				# a slow or distracted AI listens to the crowd only some of the time
				mem["h"] = str(st["hint"][p]) if (rng.randf() >= miss * 0.8 or not mem.has("h")) else str(mem["h"])
				if rng.randf() < miss * 0.25:
					mem["h"] = ["left", "right", "far", "near"][rng.randi_range(0, 3)]
				elif rng.randf() < miss * 0.6:
					mem["h"] = "idle"   # distracted for a moment
			match str(mem["h"]):
				"left": out["dx"] = -1
				"right": out["dx"] = 1
				"far": out["dy"] = 1
				"near": out["dy"] = -1
				"here":
					if str(st["hint"][p]) == "here" and rng.randf() >= miss * 0.5:
						out["a"] = true
		"dua_ghe":
			var P: int = st["P"]
			if tick % P == 1:
				mem["plan"] = tick + P - 1 + int(round(rng.randfn(0.0, miss * float(st["W"]) * 1.6)))
				mem["skip"] = rng.randf() < miss * 0.6
				mem["same"] = rng.randf() < miss * 0.3
			if int(mem.get("plan", -1)) == tick and not bool(mem.get("skip", false)):
				var side: int = 1 - int(mem.get("side", 1))
				if bool(mem.get("same", false)):
					side = 1 - side
				mem["side"] = side
				if side == 0:
					out["a"] = true
				else:
					out["b"] = true
		"tha_dieu":
			var lag := int(round(miss * 150.0))
			if tick % 15 == 0 or not mem.has("bias"):
				mem["bias"] = rng.randfn(0.0, miss * 30.0)
			var c := kite_center(st, float(maxi(0, tick - lag))) + float(mem["bias"])
			var pred: float = float(st["y"][p]) + float(st["vy"][p]) * 6.0
			var err := c - pred
			if err > 2.0:
				out["dy"] = 1
			elif err < -2.0:
				out["dy"] = -1
		"nem_con":
			if bool(st["pdone"][p]):
				return out
			var i: int = st["idx"][p]
			if not mem.has("i") or int(mem["i"]) != i:
				mem["i"] = i
				mem["np"] = rng.randfn(0.0, miss * float(st["tol"]) * 4.0)
				mem["na"] = rng.randfn(0.0, miss * float(st["tol"]) * 4.0)
			var th: Dictionary = st["throws"][i]
			var m: Array = con_meters(st, p)
			var half := float(st["tol"]) * 0.4
			if int(st["stage"][p]) == 0:
				if absf(m[0] - (float(th["tp"]) + float(mem["np"]))) <= half:
					out["a"] = true
			elif int(st["t"][p]) - int(st["t_lock"][p]) >= CON_GAP:
				if absf(m[1] - (float(th["ta"]) + float(mem["na"]))) <= half:
					out["a"] = true
	return out


# ------------------------------------------------------------------ match (best of N rounds)

static func new_match(rounds: int) -> Dictionary:
	return {"rounds": clampi(rounds, 1, 9), "wins": [0, 0], "draws": 0, "played": 0}


static func record_round(m: Dictionary, winner: int) -> void:
	m["played"] = int(m["played"]) + 1
	if winner < 0:
		m["draws"] = int(m["draws"]) + 1
	else:
		m["wins"][winner] = int(m["wins"][winner]) + 1


static func wins_needed(m: Dictionary) -> int:
	return int(m["rounds"]) / 2 + 1


## -1 = still going, 0/1 = that player won the match. Drawn rounds are replayed (a draw cap of 3 ends it).
static func match_winner(m: Dictionary) -> int:
	var need := wins_needed(m)
	for p in 2:
		if int(m["wins"][p]) >= need:
			return p
	if int(m["draws"]) >= 3 and int(m["played"]) >= int(m["rounds"]):
		if int(m["wins"][0]) > int(m["wins"][1]):
			return 0
		if int(m["wins"][1]) > int(m["wins"][0]):
			return 1
		return 2   # a shared win
	return -1


## Run a whole round with two controllers (Callables st, player -> input). Used by tests and the autoplay.
static func play_round(game: String, seed_v: int, c0: Callable, c1: Callable, light: bool = false, players: int = 2) -> Dictionary:
	var st := new_game(game, seed_v, light, players)
	while not bool(st["done"]):
		step(st, [c0.call(st, 0), c1.call(st, 1)])
	return st
