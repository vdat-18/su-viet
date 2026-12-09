extends RefCounted
## "Dia dao" (tunnels) core: a turn-based, fog-of-war maze. Pure and deterministic: no randomness, no nodes,
## no Save access.
##   const TN := preload("res://src/core/tunnels_logic.gd")
##   var s := TN.new_game(0)              # state Dictionary for level 0 (second arg: assist)
##   TN.move(s, TN.RIGHT)                 # one step = one turn; returns a report Dictionary
##   TN.lit(s)                            # cells the lantern shows now (UI keeps the "seen" memory)
##   TN.stars(s)                          # 0 while playing / lost, 1..3 after a win
## Data: src/data/tunnels.json (levels + learning cards, AI draft; the numbers are game numbers).
## The player is a FICTIONAL villager / liaison. Nothing here shows violence: shelter, water, medicine, post.
##
## Map characters (rows of equal length):
##   # rock   . tunnel   , stale tunnel (the air gets thinner)   S start   G goal room   V ventilation shaft
##   D closed trapdoor (opens when the lever is pulled)   L lever   X collapsed section   ~ flooded section
##   items on fresh floor: w water  f food  m medicine  n message  b bucket  o lamp oil
##   the same letters in capitals lie in stale tunnel: W F M N B O
## Rules (all integers):
##  - One step = 1 turn. Turn costs: step 1, dig out a collapse 3 (you stay), bail a flooded cell 2 (needs a
##    bucket, uses it, you stay). `wait` = 1 turn.
##  - Every turn: lamp oil -1 (to 0). Air -1 when you stand on stale floor, and -1 more when the lamp is out
##    (dark: you grope slowly). Standing on a shaft V refills the air. Air 0 = you must be carried back (lost).
##  - Oil jar: +OIL_GAIN oil (up to oil_max). The lantern shows cells within Manhattan distance `lantern`
##    (dark: only the 4 neighbours).
##  - Win: stand on the goal room G holding every water / food / medicine / message that lies on the map.
##  - Too many turns (limit) also ends the level (night falls). Stars: from steps (turns) against par.
## Solutions are move strings such as "RRDL" (U R D L). Moving into a collapse or flood digs / bails.

const PATH := "res://src/data/tunnels.json"
const UP := 0
const RIGHT := 1
const DOWN := 2
const LEFT := 3
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const DIR_CHARS := "URDL"

const WALL := 0
const FLOOR := 1
const VENT := 2
const GOAL := 3
const DOOR := 4
const LEVER := 5
const COLLAPSE := 6
const FLOOD := 7
const WATER := 8
const FOOD := 9
const MED := 10
const NOTE := 11
const BUCKET := 12
const OIL := 13
const NEED_KINDS: Array[int] = [8, 9, 10, 11]

const DIG_COST := 3
const BAIL_COST := 2
const OIL_GAIN := 8
const ASSIST_AIR := 3
const ASSIST_OIL := 10
const DARK_RADIUS := 1

static var _cache: Dictionary = {}
static var _custom: Array = []   # levels built by tests (new_custom); index = CUSTOM_BASE + n
const CUSTOM_BASE := 1000


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func levels() -> Array:
	return data().get("levels", [])


static func level_count() -> int:
	return levels().size()


static func sectors() -> Array:
	return data().get("sectors", [])


static func level_of(li: int) -> Dictionary:
	if li >= CUSTOM_BASE:
		return _custom[li - CUSTOM_BASE]
	return levels()[li]


## Build a level from a test dictionary; returns its index (CUSTOM_BASE + n).
static func add_custom(lv: Dictionary) -> int:
	_custom.append(lv)
	return CUSTOM_BASE + _custom.size() - 1


static func new_custom(lv: Dictionary, assist: bool = false) -> Dictionary:
	return new_game(add_custom(lv), assist)


static func idx(s: Dictionary, x: int, y: int) -> int:
	return y * int(s["w"]) + x


static func _kind_of(ch: String) -> Array:
	## -> [kind, stale]
	match ch:
		"#": return [WALL, 0]
		".", "S": return [FLOOR, 0]
		",": return [FLOOR, 1]
		"G": return [GOAL, 0]
		"V": return [VENT, 0]
		"D": return [DOOR, 0]
		"L": return [LEVER, 0]
		"X": return [COLLAPSE, 0]
		"~": return [FLOOD, 0]
		"w": return [WATER, 0]
		"W": return [WATER, 1]
		"f": return [FOOD, 0]
		"F": return [FOOD, 1]
		"m": return [MED, 0]
		"M": return [MED, 1]
		"n": return [NOTE, 0]
		"N": return [NOTE, 1]
		"b": return [BUCKET, 0]
		"B": return [BUCKET, 1]
		"o": return [OIL, 0]
		"O": return [OIL, 1]
	return [WALL, 0]


static func new_game(li: int, assist: bool = false) -> Dictionary:
	var lv := level_of(li)
	var rows: Array = lv["rows"]
	var h := rows.size()
	var w := str(rows[0]).length()
	var tiles := PackedByteArray()
	var stale := PackedByteArray()
	tiles.resize(w * h)
	stale.resize(w * h)
	var start := 0
	var goal := 0
	var need := 0
	for y in h:
		var row := str(rows[y])
		for x in w:
			var ch := row[x] if x < row.length() else "#"
			var ks := _kind_of(ch)
			var i := y * w + x
			tiles[i] = int(ks[0])
			stale[i] = int(ks[1])
			if ch == "S":
				start = i
			elif ch == "G":
				goal = i
			if NEED_KINDS.has(int(ks[0])):
				need += 1
	var air := int(lv.get("air", 8)) + (ASSIST_AIR if assist else 0)
	var oil := int(lv.get("oil", 20)) + (ASSIST_OIL if assist else 0)
	var par := int(lv.get("par", 0))
	return {
		"li": li, "w": w, "h": h, "tiles": tiles, "stale": stale, "pos": start, "start": start, "goal": goal,
		"air": air, "air_max": air, "oil": oil, "oil_max": int(lv.get("oil_max", oil)) + (ASSIST_OIL if assist else 0),
		"lantern": int(lv.get("lantern", 2)) + (1 if assist else 0), "steps": 0, "moves": 0,
		"limit": int(lv.get("limit", par * 2 + 10 if par > 0 else 150)), "bucket": 0, "need_left": need, "need_total": need,
		"status": "play", "assist": assist,
	}


static func clone(s: Dictionary) -> Dictionary:
	var c := s.duplicate()
	c["tiles"] = (s["tiles"] as PackedByteArray).duplicate()
	return c


static func kind_at(s: Dictionary, i: int) -> int:
	return int((s["tiles"] as PackedByteArray)[i])


static func is_stale(s: Dictionary, i: int) -> bool:
	return int((s["stale"] as PackedByteArray)[i]) == 1


static func finished(s: Dictionary) -> bool:
	return str(s["status"]) != "play"


static func won(s: Dictionary) -> bool:
	return str(s["status"]) == "won"


## "" when the step is allowed, else a refusal code: done, edge, wall, door, flood.
static func can_move(s: Dictionary, dir: int) -> String:
	if finished(s):
		return "done"
	var w := int(s["w"])
	var h := int(s["h"])
	var p := int(s["pos"])
	var nx := p % w + DIRS[dir].x
	var ny := p / w + DIRS[dir].y
	if nx < 0 or ny < 0 or nx >= w or ny >= h:
		return "edge"
	var k := kind_at(s, ny * w + nx)
	if k == WALL:
		return "wall"
	if k == DOOR:
		return "door"
	if k == FLOOD and int(s["bucket"]) < 1:
		return "flood"
	return ""


## Spend n turns: lamp oil, air, then the turn limit. Does not touch tiles.
static func _tick(s: Dictionary, n: int) -> void:
	var p := int(s["pos"])
	var stale := is_stale(s, p)
	var air := int(s["air"])
	var oil := int(s["oil"])
	for _t in n:
		var dark := oil <= 0
		oil = maxi(0, oil - 1)
		air -= (1 if stale else 0) + (1 if dark else 0)
	s["oil"] = oil
	s["air"] = air
	s["steps"] = int(s["steps"]) + n


static func _settle(s: Dictionary) -> void:
	var p := int(s["pos"])
	if kind_at(s, p) == VENT:
		s["air"] = int(s["air_max"])
	if int(s["air"]) <= 0:
		s["status"] = "lost_air"
	elif int(s["need_left"]) == 0 and p == int(s["goal"]):
		s["status"] = "won"
	elif int(s["steps"]) > int(s["limit"]):
		s["status"] = "lost_time"


## One step in direction dir. Returns {"ok", "event", "turns"}; event is one of: step, dig, bail, item_water,
## item_food, item_med, item_note, item_bucket, item_oil, lever, vent, goal, goal_need, or a refusal code.
static func move(s: Dictionary, dir: int) -> Dictionary:
	var why := can_move(s, dir)
	if why != "":
		return {"ok": false, "event": why, "turns": 0}
	var w := int(s["w"])
	var p := int(s["pos"])
	var np := (p / w + DIRS[dir].y) * w + p % w + DIRS[dir].x
	var tiles: PackedByteArray = s["tiles"]
	var k := int(tiles[np])
	var event := "step"
	var turns := 1
	s["moves"] = int(s["moves"]) + 1
	if k == COLLAPSE:
		tiles[np] = FLOOR
		turns = DIG_COST
		event = "dig"
	elif k == FLOOD:
		tiles[np] = FLOOR
		s["bucket"] = int(s["bucket"]) - 1
		turns = BAIL_COST
		event = "bail"
	else:
		s["pos"] = np
		match k:
			WATER, FOOD, MED, NOTE:
				tiles[np] = FLOOR
				s["need_left"] = int(s["need_left"]) - 1
				event = "item_" + ["water", "food", "med", "note"][k - WATER]
			BUCKET:
				tiles[np] = FLOOR
				s["bucket"] = int(s["bucket"]) + 1
				event = "item_bucket"
			OIL:
				tiles[np] = FLOOR
				event = "item_oil"
			LEVER:
				tiles[np] = FLOOR
				for i in tiles.size():
					if tiles[i] == DOOR:
						tiles[i] = FLOOR
				event = "lever"
			VENT:
				event = "vent"
			GOAL:
				event = "goal" if int(s["need_left"]) == 0 else "goal_need"
	s["tiles"] = tiles
	_tick(s, turns)
	if k == OIL:
		s["oil"] = mini(int(s["oil_max"]), int(s["oil"]) + OIL_GAIN)
	_settle(s)
	return {"ok": true, "event": event, "turns": turns}


## Pass one turn (breathe, wait). Costs oil and, on stale floor, air.
static func wait(s: Dictionary) -> Dictionary:
	if finished(s):
		return {"ok": false, "event": "done", "turns": 0}
	_tick(s, 1)
	_settle(s)
	return {"ok": true, "event": "wait", "turns": 1}


## Cells the lantern shows right now (1 = lit). Dark: only the 4 neighbours and the own cell.
static func lit(s: Dictionary) -> PackedByteArray:
	var w := int(s["w"])
	var h := int(s["h"])
	var out := PackedByteArray()
	out.resize(w * h)
	var p := int(s["pos"])
	var px := p % w
	var py := p / w
	var r := int(s["lantern"]) if int(s["oil"]) > 0 else DARK_RADIUS
	for y in range(maxi(0, py - r), mini(h, py + r + 1)):
		for x in range(maxi(0, px - r), mini(w, px + r + 1)):
			if absi(x - px) + absi(y - py) <= r:
				out[y * w + x] = 1
	return out


## Most turns that still give 3 stars.
static func three_star_limit(par: int) -> int:
	return par * 115 / 100


## Stars after a win: 3 within 15 percent of par, 2 within 50 percent, else 1. 0 if not won.
static func stars_for(par: int, steps: int) -> int:
	if par <= 0:
		return 1
	if steps * 100 <= par * 115:
		return 3
	if steps * 100 <= par * 150:
		return 2
	return 1


static func stars(s: Dictionary) -> int:
	if not won(s):
		return 0
	return stars_for(int(level_of(int(s["li"])).get("par", 0)), int(s["steps"]))


## Play a move string from a fresh game. {"ok", "state", "error"}.
static func replay(li: int, moves: String, assist: bool = false) -> Dictionary:
	var s := new_game(li, assist)
	for i in moves.length():
		var d := DIR_CHARS.find(moves[i])
		if d < 0:
			return {"ok": false, "state": s, "error": "bad char at %d" % i}
		var r := move(s, d)
		if not r["ok"]:
			return {"ok": false, "state": s, "error": "move %d (%s) refused: %s" % [i, moves[i], r["event"]]}
		if finished(s) and i < moves.length() - 1:
			return {"ok": won(s), "state": s, "error": "finished early at move %d (%s)" % [i + 1, s["status"]]}
	return {"ok": won(s), "state": s, "error": "" if won(s) else "not won: " + str(s["status"])}


## Exhaustive best-first (by turns) search over the full-information game: proves a level can be won and finds
## the fewest turns. Dominance pruning: a state is dropped when the same position + map + buckets was reached
## earlier with at least as much air and oil. Returns {"ok", "moves", "turns", "nodes"}.
static func solve(li: int, max_nodes: int = 400000, assist: bool = false) -> Dictionary:
	var s0 := new_game(li, assist)
	var nodes: Array = [s0]        # state per node
	var parent: Array = [-1]
	var pmove: Array = [-1]
	var buckets: Array = []        # buckets[c] = node indexes with steps == c
	buckets.append([0])
	var seen: Dictionary = {}      # key -> Array of Vector2i(air, oil)
	var cur := 0
	var guard := 0
	while cur < buckets.size():
		var q: Array = buckets[cur]
		var qi := 0
		while qi < q.size():
			var ni: int = q[qi]
			qi += 1
			var st: Dictionary = nodes[ni]
			if int(st["steps"]) != cur:
				continue
			if won(st):
				var mv := ""
				var j := ni
				while parent[j] >= 0:
					mv = DIR_CHARS[int(pmove[j])] + mv
					j = parent[j]
				return {"ok": true, "moves": mv, "turns": cur, "nodes": nodes.size()}
			var key := "%d:%d:%s" % [int(st["pos"]), int(st["bucket"]), (st["tiles"] as PackedByteArray).hex_encode()]
			var lst: Array = seen.get(key, [])
			var dominated := false
			for e in lst:
				if int(e.x) >= int(st["air"]) and int(e.y) >= int(st["oil"]):
					dominated = true
					break
			if dominated:
				continue
			lst.append(Vector2i(int(st["air"]), int(st["oil"])))
			seen[key] = lst
			for d in 4:
				if can_move(st, d) != "":
					continue
				var c := clone(st)
				move(c, d)
				if str(c["status"]).begins_with("lost"):
					continue
				if nodes.size() >= max_nodes:
					return {"ok": false, "moves": "", "turns": -1, "nodes": nodes.size()}
				nodes.append(c)
				parent.append(ni)
				pmove.append(d)
				var cs := int(c["steps"])
				while buckets.size() <= cs:
					buckets.append([])
				(buckets[cs] as Array).append(nodes.size() - 1)
		cur += 1
		guard += 1
	return {"ok": false, "moves": "", "turns": -1, "nodes": nodes.size()}
