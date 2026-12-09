extends RefCounted
## "Bay binh" (Battle Formation): pure logic of a small turn-based tactics puzzle on a 7x5 grid.
## No nodes, no randomness: the enemy is deterministic (ties are broken with a hash of the level seed).
## Data: src/data/tactics_grid.json (8 levels, AI draft). Screen: src/ui/tactics_grid.gd.
##
## Rules (short version, shown to the player too):
##  - Each of your units may, once per turn, move and then attack (attacking ends its turn).
##  - Forest: a unit in it can only be hit from the next cell. Hill: archers shoot one cell further.
##    Swamp: infantry need 2 steps to enter, mounted units (horse, elephant) get stuck and lose their next
##    move, and anything standing in a swamp takes +1 damage. Water: boats only. Stakes (in water): when the
##    tide falls, a boat standing on them takes 2 damage. Ford: shallow water, land units pay 2 to cross.
##  - Spear does +1 damage to mounted units. A sleeping unit takes +1 damage and wakes when hit.
##  - Objectives: kill_gen (defeat the enemy general), kill_all, reach (stand on a goal cell),
##    hold (survive the turn limit with your general alive and no enemy on a camp cell).
## A state is a Dictionary {"u": Array[PackedInt32Array], "turn", "over", "lost"} so it can be copied cheaply
## (s.duplicate(true)) by the solver. The level itself lives in the Game object and never changes.

const W := 7
const H := 5
const N := W * H
const INF := 999
# unit record fields
const TEAM := 0
const X := 1
const Y := 2
const HP := 3
const TYPE := 4
const MOVED := 5
const ACTED := 6
const SLEEP := 7
const STUCK := 8
const AI := 9      # 0 chase, 1 guard (only attacks what comes in reach), 2 push to the camp cells
const AGGRO := 10  # chase only when a player unit is within this many steps (0 = always)
const GEN := 11    # 1 = a general (its death loses the game for the player / wins it for kill_gen)
const NF := 12

const TYPES := "GASCEB"
const T_MV: Array[int] = [2, 2, 2, 3, 2, 3]
const T_RNG: Array[int] = [1, 2, 1, 1, 1, 1]
const T_ATK: Array[int] = [2, 1, 1, 2, 2, 1]
const T_HP: Array[int] = [3, 2, 2, 2, 3, 2]
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

const DATA_PATH := "res://src/data/tactics_grid.json"
static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_cache = parsed if parsed is Dictionary else {"levels": []}
	return _cache


static func levels() -> Array:
	return data().get("levels", [])


static func level_count() -> int:
	return levels().size()


static func is_mounted(t: int) -> bool:
	return t == 3 or t == 4


static func is_boat(t: int) -> bool:
	return t == 5


static func idx(x: int, y: int) -> int:
	return y * W + x


# ---- game object ----------------------------------------------------------------------------------

var lv: Dictionary = {}
var easy := false
var ter := PackedByteArray()      # terrain char code per cell
var limit := 6
var par := 5
var objective := "kill_all"
var goals := PackedInt32Array()
var camps := PackedInt32Array()
var tide := ""
var wake := 0
var seed_v := 1


func _init(level: Dictionary = {}, easy_mode: bool = false) -> void:
	if level.is_empty():
		return
	lv = level
	easy = easy_mode
	ter.resize(N)
	var rows: Array = lv["map"]
	for y in H:
		for x in W:
			ter[idx(x, y)] = str(rows[y]).unicode_at(x)
	limit = int(lv["limit"]) + (2 if easy else 0)
	par = int(lv["par"]) + (2 if easy else 0)
	objective = str(lv["objective"])
	for g: Variant in lv.get("goal", []):
		goals.append(idx(int(g[0]), int(g[1])))
	for g: Variant in lv.get("camp", []):
		camps.append(idx(int(g[0]), int(g[1])))
	tide = str(lv.get("tide", ""))
	wake = int(lv.get("wake", 0))
	seed_v = int(lv.get("seed", 1))


func tc(i: int) -> String:
	return char(ter[i])


## Fresh game state.
func new_state() -> Dictionary:
	var us: Array = []
	for d: Variant in lv["units"]:
		var u := PackedInt32Array()
		u.resize(NF)
		var t := TYPES.find(str(d["t"]))
		u[TEAM] = int(d["team"])
		u[X] = int(d["x"])
		u[Y] = int(d["y"])
		u[TYPE] = t
		var hp := int(d.get("hp", T_HP[t]))
		if easy and u[TEAM] == 0:
			hp += 1
		u[HP] = hp
		u[SLEEP] = int(d.get("sleep", 0))
		u[AI] = int(d.get("ai", 0))
		u[AGGRO] = int(d.get("aggro", 0))
		u[GEN] = int(d.get("gen", 1 if t == 0 else 0))
		us.append(u)
	return {"u": us, "turn": 1, "over": "", "lost": 0}


# ---- queries --------------------------------------------------------------------------------------

static func alive(u: PackedInt32Array) -> bool:
	return u[HP] > 0


func at(s: Dictionary, x: int, y: int) -> int:
	for i in (s["u"] as Array).size():
		var u: PackedInt32Array = s["u"][i]
		if u[HP] > 0 and u[X] == x and u[Y] == y:
			return i
	return -1


func occupancy(s: Dictionary) -> PackedInt32Array:
	var occ := PackedInt32Array()
	occ.resize(N)
	occ.fill(-1)
	for i in (s["u"] as Array).size():
		var u: PackedInt32Array = s["u"][i]
		if u[HP] > 0:
			occ[idx(u[X], u[Y])] = i
	return occ


func tide_at(turn: int) -> String:
	if tide == "":
		return ""
	return tide[(turn - 1) % tide.length()]


## Cost of stepping onto cell c for a unit of type t that has used `spent` of its `mv` moves; -1 = not allowed.
func step_cost(t: int, c: int, spent: int, mv: int) -> int:
	var k := tc(c)
	var boat := is_boat(t)
	match k:
		"X":
			return -1
		"W", "P":
			return 1 if boat else -1
		"D":
			return 1 if boat else 2
		"S":
			if boat:
				return -1
			if is_mounted(t):
				return (mv - spent) if mv - spent > 0 else -1
			return 2
	return -1 if boat else 1


## Costs to every reachable cell (INF = unreachable) for unit i. Units block; you cannot end on a unit.
func reach(s: Dictionary, i: int, skip_stakes: bool = false) -> PackedInt32Array:
	var u: PackedInt32Array = s["u"][i]
	var cost := PackedInt32Array()
	cost.resize(N)
	cost.fill(INF)
	var start := idx(u[X], u[Y])
	cost[start] = 0
	if u[MOVED] == 1:
		return cost
	var mv: int = T_MV[u[TYPE]]
	var occ := occupancy(s)
	var queue: Array[int] = [start]
	var qi := 0
	while qi < queue.size():
		var c: int = queue[qi]
		qi += 1
		var cx := c % W
		var cy := c / W
		for d in DIRS:
			var nx := cx + d.x
			var ny := cy + d.y
			if nx < 0 or ny < 0 or nx >= W or ny >= H:
				continue
			var n := idx(nx, ny)
			if occ[n] >= 0:
				continue
			if skip_stakes and ter[n] == 80:   # 'P'
				continue
			var sc := step_cost(u[TYPE], n, cost[c], mv)
			if sc < 0:
				continue
			var nc: int = cost[c] + sc
			if nc <= mv and nc < cost[n]:
				cost[n] = nc
				queue.append(n)
	return cost


func range_at(t: int, c: int) -> int:
	var r: int = T_RNG[t]
	if t == 1 and ter[c] == 72:   # archer on a hill 'H'
		r += 1
	return r


## Enemy unit ids unit i could hit if it stood on cell c.
func targets_from(s: Dictionary, i: int, c: int) -> Array[int]:
	var out: Array[int] = []
	var u: PackedInt32Array = s["u"][i]
	var r := range_at(u[TYPE], c)
	var cx := c % W
	var cy := c / W
	for j in (s["u"] as Array).size():
		var v: PackedInt32Array = s["u"][j]
		if v[HP] <= 0 or v[TEAM] == u[TEAM]:
			continue
		var d: int = absi(v[X] - cx) + absi(v[Y] - cy)
		if d < 1 or d > r:
			continue
		if d > 1 and ter[idx(v[X], v[Y])] == 70:   # 'F': hidden unless adjacent
			continue
		out.append(j)
	return out


func damage(s: Dictionary, i: int, j: int) -> int:
	var u: PackedInt32Array = s["u"][i]
	var v: PackedInt32Array = s["u"][j]
	var d: int = T_ATK[u[TYPE]]
	if u[TYPE] == 2 and is_mounted(v[TYPE]):
		d += 1
	if v[SLEEP] == 1:
		d += 1
	if ter[idx(v[X], v[Y])] == 83:   # 'S' swamp
		d += 1
	return d


# ---- actions --------------------------------------------------------------------------------------

## Move unit i to (x, y). Returns "" or a refusal code.
func do_move(s: Dictionary, i: int, x: int, y: int) -> String:
	if s["over"] != "":
		return "over"
	var u: PackedInt32Array = s["u"][i]
	if u[HP] <= 0 or u[ACTED] == 1:
		return "done"
	var c := idx(x, y)
	if c == idx(u[X], u[Y]):
		return ""
	if u[MOVED] == 1:
		return "moved"
	var cost := reach(s, i)
	if cost[c] >= INF:
		return "far"
	u[X] = x
	u[Y] = y
	u[MOVED] = 1
	if is_mounted(u[TYPE]) and ter[c] == 83:
		u[STUCK] = 1
	_check(s)
	return ""


func do_attack(s: Dictionary, i: int, j: int) -> String:
	if s["over"] != "":
		return "over"
	var u: PackedInt32Array = s["u"][i]
	if u[HP] <= 0 or u[ACTED] == 1:
		return "done"
	if not targets_from(s, i, idx(u[X], u[Y])).has(j):
		return "range"
	var v: PackedInt32Array = s["u"][j]
	v[HP] = maxi(0, v[HP] - damage(s, i, j))
	v[SLEEP] = 0
	u[MOVED] = 1
	u[ACTED] = 1
	if v[HP] <= 0 and v[TEAM] == 0:
		s["lost"] = int(s["lost"]) + 1
	_check(s)
	return ""


func do_finish(s: Dictionary, i: int) -> void:
	var u: PackedInt32Array = s["u"][i]
	u[MOVED] = 1
	u[ACTED] = 1


## Move then (optionally) attack, then the unit is done. target < 0: no attack.
func do_macro(s: Dictionary, i: int, x: int, y: int, target: int) -> String:
	var why := do_move(s, i, x, y)
	if why != "":
		return why
	if target >= 0:
		why = do_attack(s, i, target)
		if why != "":
			return why
	else:
		do_finish(s, i)
	return ""


## Player-side units that can still act this turn.
func ready_units(s: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for i in (s["u"] as Array).size():
		var u: PackedInt32Array = s["u"][i]
		if u[TEAM] == 0 and u[HP] > 0 and u[ACTED] == 0:
			out.append(i)
	return out


func general_of(s: Dictionary, team: int) -> int:
	for i in (s["u"] as Array).size():
		var u: PackedInt32Array = s["u"][i]
		if u[TEAM] == team and u[GEN] == 1:
			return i
	return -1


func _check(s: Dictionary) -> void:
	if s["over"] != "":
		return
	var mg := general_of(s, 0)
	if mg >= 0 and (s["u"][mg] as PackedInt32Array)[HP] <= 0:
		s["over"] = "lose"
		return
	var enemies := 0
	for u: PackedInt32Array in s["u"]:
		if u[HP] > 0 and u[TEAM] == 1:
			enemies += 1
	if objective == "kill_gen":
		var eg := general_of(s, 1)
		if eg >= 0 and (s["u"][eg] as PackedInt32Array)[HP] <= 0:
			s["over"] = "win"
			return
	elif objective == "reach":
		for u: PackedInt32Array in s["u"]:
			if u[HP] > 0 and u[TEAM] == 0 and goals.has(idx(u[X], u[Y])):
				s["over"] = "win"
				return
	elif objective == "hold":
		for u: PackedInt32Array in s["u"]:
			if u[HP] > 0 and u[TEAM] == 1 and camps.has(idx(u[X], u[Y])):
				s["over"] = "lose"
				return
	if enemies == 0:
		s["over"] = "win"


# ---- enemy phase ----------------------------------------------------------------------------------

func _hash(a: int) -> int:
	var h := (a * 2654435761 + seed_v * 40503) & 0x7fffffff
	h = ((h >> 13) ^ h) * 1274126177 & 0x7fffffff
	return h ^ (h >> 16)


## Steps from every cell to the nearest of `from_cells`, walking where a unit of type t could walk (units ignored).
func dist_map(t: int, from_cells: Array[int]) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(N)
	d.fill(INF)
	var queue: Array[int] = []
	for c in from_cells:
		d[c] = 0
		queue.append(c)
	var qi := 0
	while qi < queue.size():
		var c: int = queue[qi]
		qi += 1
		for dir in DIRS:
			var nx := c % W + dir.x
			var ny := c / W + dir.y
			if nx < 0 or ny < 0 or nx >= W or ny >= H:
				continue
			var n := idx(nx, ny)
			if d[n] <= d[c] + 1:
				continue
			if step_cost(t, n, 0, 9) < 0:
				continue
			d[n] = d[c] + 1
			queue.append(n)
	return d


## How many player units could plausibly hit cell c next turn (cheap, by distance only).
func threat(s: Dictionary, c: int, ignore: int) -> int:
	var n := 0
	for j in (s["u"] as Array).size():
		var v: PackedInt32Array = s["u"][j]
		if v[HP] <= 0 or v[TEAM] != 0 or j == ignore:
			continue
		if absi(v[X] - c % W) + absi(v[Y] - c / W) <= T_MV[v[TYPE]] + T_RNG[v[TYPE]]:
			n += 1
	return n


func enemy_move(s: Dictionary, i: int) -> void:
	var u: PackedInt32Array = s["u"][i]
	if u[HP] <= 0 or u[SLEEP] == 1:
		return
	var t := u[TYPE]
	var seen_stakes := tide_at(int(s["turn"])) == "L"
	var cost := reach(s, i, seen_stakes)
	# where to walk to: nearest player unit, or the camp for pushers
	var goal_cells: Array[int] = []
	if u[AI] == 2 and not camps.is_empty():
		for c in camps:
			goal_cells.append(c)
	else:
		for j in (s["u"] as Array).size():
			var v: PackedInt32Array = s["u"][j]
			if v[HP] > 0 and v[TEAM] == 0:
				goal_cells.append(idx(v[X], v[Y]))
	var dm := dist_map(t, goal_cells)
	var start := idx(u[X], u[Y])
	if u[AGGRO] > 0 and u[AI] != 2 and dm[start] > u[AGGRO]:
		var any := false
		for c in N:
			if cost[c] < INF and not targets_from(s, i, c).is_empty():
				any = true
				break
		if not any:
			return
	var best := -999999
	var best_c := start
	var best_t := -1
	for c in N:
		if cost[c] >= INF:
			continue
		var tg := targets_from(s, i, c)
		if tg.is_empty():
			if u[AI] == 1:
				continue
			var sc := -3 * (dm[c] if dm[c] < INF else 60) - 2 * threat(s, c, -1)
			sc = sc * 4 + (_hash(int(s["turn"]) * 97 + i * 13 + c) & 3)
			if sc > best:
				best = sc
				best_c = c
				best_t = -1
		else:
			for j in tg:
				var v: PackedInt32Array = s["u"][j]
				var dmg := damage(s, i, j)
				var sc := 400 + dmg * 10
				if dmg >= v[HP]:
					sc += 60
				if v[GEN] == 1:
					sc += 40
				sc -= 2 * threat(s, c, j if dmg >= v[HP] else -1)
				if absi(v[X] - c % W) + absi(v[Y] - c / W) > 1:
					sc += 3
				sc = sc * 4 + (_hash(int(s["turn"]) * 97 + i * 13 + c * 5 + j) & 3)
				if sc > best:
					best = sc
					best_c = c
					best_t = j
	if best_c != start:
		do_move(s, i, best_c % W, best_c / W)
	if best_t >= 0:
		do_attack(s, i, best_t)


## Ends the player's turn: the enemy acts, the tide turns, the next round begins (or the game ends).
func end_turn(s: Dictionary) -> void:
	if s["over"] != "":
		return
	# unmoved leftover player units are simply done; the enemy goes in unit order
	for i in (s["u"] as Array).size():
		var u: PackedInt32Array = s["u"][i]
		if u[TEAM] == 1 and u[HP] > 0:
			enemy_move(s, i)
			if s["over"] != "":
				return
	var turn := int(s["turn"])
	# the tide falls: boats on stakes are hurt
	if tide != "" and tide_at(turn) == "H" and tide_at(turn + 1) == "L":
		for u: PackedInt32Array in s["u"]:
			if u[HP] > 0 and u[TYPE] == 5 and ter[idx(u[X], u[Y])] == 80:
				u[HP] = maxi(0, u[HP] - 2)
				if u[HP] <= 0 and u[TEAM] == 0:
					s["lost"] = int(s["lost"]) + 1
		_check(s)
		if s["over"] != "":
			return
	if turn >= limit:
		s["over"] = "win" if objective == "hold" else "lose"
		return
	s["turn"] = turn + 1
	for u: PackedInt32Array in s["u"]:
		if u[HP] <= 0:
			continue
		u[MOVED] = 0
		u[ACTED] = 0
		if wake > 0 and turn + 1 >= wake:
			u[SLEEP] = 0
		if u[STUCK] == 1:
			u[STUCK] = 0
			u[MOVED] = 1


# ---- scoring --------------------------------------------------------------------------------------

## 0 = not won; 1 = won; 2 = won within par turns; 3 = also no unit lost.
func stars(s: Dictionary) -> int:
	if s["over"] != "win":
		return 0
	var st := 1
	var used := int(s["turn"])
	if used <= par:
		st = 2
		if int(s["lost"]) == 0:
			st = 3
	return st


func signature(s: Dictionary) -> String:
	var parts := PackedStringArray()
	parts.append(str(s["turn"]))
	for u: PackedInt32Array in s["u"]:
		if u[HP] > 0:
			parts.append("%d,%d,%d,%d,%d%d%d%d" % [u[X], u[Y], u[HP], u[TYPE], u[MOVED], u[ACTED], u[SLEEP], u[STUCK]])
		else:
			parts.append("x")
	return "|".join(parts)


## Cheap 63-bit fingerprint of a state (same information as signature()), used by the solver.
func fingerprint(s: Dictionary) -> int:
	var h: int = int(s["turn"]) + 1
	for u: PackedInt32Array in s["u"]:
		var k := 0
		if u[HP] > 0:
			k = 1 + u[X] + u[Y] * 8 + u[HP] * 64 + u[MOVED] * 1024 + u[ACTED] * 2048 + u[SLEEP] * 4096 + u[STUCK] * 8192
		h = (h * 1000003 + k) & 0x7fffffffffffffff
	return h


# ---- bot (beam search) ----------------------------------------------------------------------------

## How good a state looks for the player (bigger = better). Used by the solver and the hint.
func evaluate(s: Dictionary) -> int:
	if s["over"] == "win":
		return 100000 - int(s["turn"]) * 100 - int(s["lost"]) * 50
	if s["over"] == "lose":
		return -100000
	var v := 0
	var ex := PackedInt32Array()
	var ey := PackedInt32Array()
	for u: PackedInt32Array in s["u"]:
		if u[HP] <= 0:
			if u[TEAM] == 0:
				v -= 120
			continue
		if u[TEAM] == 1:
			v -= u[HP] * 100
			ex.append(u[X])
			ey.append(u[Y])
			var tk := ter[idx(u[X], u[Y])]
			if (tk == 83 and is_mounted(u[TYPE])) or tk == 80:   # stuck in a swamp / standing on stakes: good for us
				v += 60
			if objective == "kill_gen" and u[GEN] == 1:
				v -= u[HP] * 150
			if objective == "hold":
				var best := 99
				for c in camps:
					best = mini(best, absi(u[X] - c % W) + absi(u[Y] - c / W))
				v += mini(best, 12) * 10
		else:
			v += u[HP] * 40
	if objective == "reach":
		var best := 99
		for u: PackedInt32Array in s["u"]:
			if u[HP] > 0 and u[TEAM] == 0:
				for c in goals:
					best = mini(best, absi(u[X] - c % W) + absi(u[Y] - c / W))
		v -= best * 40
	elif objective != "hold" and not ex.is_empty():
		for u: PackedInt32Array in s["u"]:
			if u[HP] > 0 and u[TEAM] == 0 and u[GEN] != 1:
				var best := 99
				for k in ex.size():
					best = mini(best, absi(u[X] - ex[k]) + absi(u[Y] - ey[k]))
				v -= mini(best, 14) * 3
	return v


func _arr(p: PackedInt32Array) -> Array[int]:
	var a: Array[int] = []
	for x in p:
		a.append(x)
	return a


## Every (unit, cell, target) macro for the ready player units. Move-only options are limited to useful
## cells (stay, closer to an enemy, cover, ground that mounted units avoid) to keep the search small.
func macros(s: Dictionary, wide: bool) -> Array:
	var out: Array = []
	for i in ready_units(s):
		var u: PackedInt32Array = s["u"][i]
		var cost := reach(s, i)
		var here := idx(u[X], u[Y])
		for c in N:
			if cost[c] >= INF:
				continue
			var tg := targets_from(s, i, c)
			for j in tg:
				out.append([i, c % W, c / W, j])
			var keep := wide or c == here or tg.is_empty()
			if keep:
				out.append([i, c % W, c / W, -1])
	return out


## Beam search over whole turns. Returns {"ok", "plan", "turns", "stars", "nodes"}; plan = macros
## [unit, x, y, target] with [-1,0,0,-1] marking "end turn".
func solve(beam: int = 40, wide: bool = true, want_stars: bool = true) -> Dictionary:
	var s0 := new_state()
	var nodes := 0
	var frontier: Array = [{"s": s0, "plan": [], "v": 0}]
	var best: Dictionary = {}
	for _round in limit + 1:
		var step := frontier
		var ended: Array = []
		var seen := {}
		var rounds_left := 12
		while not step.is_empty() and rounds_left > 0:
			rounds_left -= 1
			var nxt: Array = []
			for node: Dictionary in step:
				var s: Dictionary = node["s"]
				# end the turn here
				var se := s.duplicate(true)
				end_turn(se)
				nodes += 1
				var plan_e: Array = (node["plan"] as Array).duplicate()
				plan_e.append([-1, 0, 0, -1])
				if se["over"] == "win":
					var st := stars(se)
					if best.is_empty() or st > int(best["stars"]):
						best = {"ok": true, "plan": plan_e, "turns": int(se["turn"]), "stars": st, "nodes": nodes}
				elif se["over"] == "":
					var sig := fingerprint(se)
					if not seen.has(sig):
						seen[sig] = true
						ended.append({"s": se, "plan": plan_e, "v": evaluate(se)})
				for m: Array in macros(s, wide):
					var sc := s.duplicate(true)
					if do_macro(sc, m[0], m[1], m[2], m[3]) != "":
						continue
					nodes += 1
					if sc["over"] == "lose":
						continue
					var plan_c: Array = (node["plan"] as Array).duplicate()
					plan_c.append(m)
					if sc["over"] == "win":
						var st := stars(sc)
						if best.is_empty() or st > int(best["stars"]):
							best = {"ok": true, "plan": plan_c, "turns": int(sc["turn"]), "stars": st, "nodes": nodes}
						continue
					var sig2 := fingerprint(sc)
					if seen.has(sig2):
						continue
					seen[sig2] = true
					nxt.append({"s": sc, "plan": plan_c, "v": evaluate(sc)})
			nxt.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["v"] > b["v"])
			if nxt.size() > beam:
				nxt.resize(beam)
			step = nxt
		if not best.is_empty() and (not want_stars or int(best["stars"]) >= 3):
			return best
		ended.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["v"] > b["v"])
		if ended.size() > beam:
			ended.resize(beam)
		if ended.is_empty():
			break
		frontier = ended
	if best.is_empty():
		return {"ok": false, "plan": [], "turns": 0, "stars": 0, "nodes": nodes}
	best["nodes"] = nodes
	return best


## Applies a plan macro list to a fresh state, returning the final state (used by tests and the hint).
func replay(plan: Array) -> Dictionary:
	var s := new_state()
	for m: Array in plan:
		if int(m[0]) < 0:
			end_turn(s)
		else:
			do_macro(s, int(m[0]), int(m[1]), int(m[2]), int(m[3]))
		if s["over"] != "":
			break
	return s


## Next macro of a stored plan that matches the current state, or [] when the player has left the plan.
func plan_hint(s: Dictionary, plan: Array) -> Array:
	var cur := signature(s)
	var t := new_state()
	if signature(t) == cur and not plan.is_empty():
		return plan[0]
	for k in plan.size():
		var m: Array = plan[k]
		if int(m[0]) < 0:
			end_turn(t)
		else:
			do_macro(t, int(m[0]), int(m[1]), int(m[2]), int(m[3]))
		if t["over"] != "":
			break
		if signature(t) == cur and k + 1 < plan.size():
			return plan[k + 1]
	return []


## Greedy one-step hint: the best single macro by evaluate() after it. [] means "end the turn".
func greedy_hint(s: Dictionary) -> Array:
	var best: Array = []
	var best_v := -1000000
	var base := evaluate(s)
	for m: Array in macros(s, false):
		var sc := s.duplicate(true)
		if do_macro(sc, m[0], m[1], m[2], m[3]) != "":
			continue
		var v := evaluate(sc)
		if m[3] < 0 and m[1] == (s["u"][m[0]] as PackedInt32Array)[X] and m[2] == (s["u"][m[0]] as PackedInt32Array)[Y]:
			v -= 1   # staying put is a weak suggestion
		if v > best_v:
			best_v = v
			best = m
	if best_v <= base and not best.is_empty() and best[3] < 0:
		return []
	return best
