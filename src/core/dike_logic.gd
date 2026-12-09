extends RefCounted
## "Dap de giu lang" (dike building) core. Pure and deterministic: no randomness, no nodes, no Save access.
##   const DK := preload("res://src/core/dike_logic.gd")
##   var s := DK.new_game(0)                          # state Dictionary for level 0
##   DK.do_action(s, "dike", DK.idx(s, 3, 2))         # spend labour/material (see can_do for refusals)
##   var report := DK.end_turn(s)                     # the flood of this turn arrives
##   DK.score(s), DK.stars(s)
## Data: src/data/dike.json (levels + fact cards, AI draft; game numbers are game numbers, not history).
##
## Rules (all integers):
##  - Grid cells: river (water source), land, village, field. Every non-river cell has a ground height.
##  - Each turn the forecast gives a flood level F (in "thuoc"). Water spreads from every river cell to a
##    4-neighbour when that cell's height (ground + dike) is LOWER than F, and keeps spreading from there.
##    A canal (drainage) cell has height 0 and is a sink: water enters it but does not spread beyond it.
##  - A flooded village is lost unless it was evacuated before (then its people are saved: 1 point).
##    A flooded field is lost. Losses are permanent. Water recedes between turns; dikes stay.
##  - Actions in a turn (labour is per turn, material carries over):
##      dike  +1 height on a land cell (max +3)      1 labour, 1 material
##      canal drainage sink on a land cell           2 labour
##      spill spillway on a river-bank land cell, once per level: it is a sink and lowers every flood by 1
##                                                   3 labour, 2 material
##      evac  evacuate a village                     1 labour
##  - Score: village kept dry 3, evacuated-then-flooded 1, field dry 1. Stars from the level's star list.
## Plan format (solutions): Array per turn of [type, x, y] triples, e.g. [["dike",3,2],["evac",5,1]].

const PATH := "res://src/data/dike.json"
const RIVER := 0
const LAND := 1
const VILLAGE := 2
const FIELD := 3
const MAX_DIKE := 3
const PTS_VILLAGE := 3
const PTS_EVAC := 1
const PTS_FIELD := 1
const COST := {
	"dike": {"lab": 1, "mat": 1},
	"canal": {"lab": 2, "mat": 0},
	"spill": {"lab": 3, "mat": 2},
	"evac": {"lab": 1, "mat": 0},
}
const TYPES: Array[String] = ["dike", "canal", "spill", "evac"]
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

static var _cache: Dictionary = {}
static var _custom: Array = []   # levels built by tests (new_custom); their index is CUSTOM_BASE + n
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


static func facts() -> Array:
	return data().get("facts", [])


static func level_count() -> int:
	return levels().size()


static func kind_of(ch: String) -> int:
	match ch:
		"~": return RIVER
		"V": return VILLAGE
		"F": return FIELD
	return LAND


static func idx(s: Dictionary, x: int, y: int) -> int:
	return y * int(s["w"]) + x


static func xy(s: Dictionary, i: int) -> Vector2i:
	return Vector2i(i % int(s["w"]), i / int(s["w"]))


static func in_grid(s: Dictionary, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < int(s["w"]) and y < int(s["h"])


## Per-turn value that is either one number or a list of numbers (last one repeats).
static func _per_turn(v: Variant, turn: int) -> int:
	if v is Array:
		var a: Array = v
		if a.is_empty():
			return 0
		return int(a[mini(turn, a.size() - 1)])
	return int(v)


static func _level(li: int) -> Dictionary:
	if li >= CUSTOM_BASE:
		return _custom[li - CUSTOM_BASE]
	return levels()[li]


## Game on a level Dictionary that is not in the data file (unit tests).
static func new_custom(lv: Dictionary) -> Dictionary:
	_custom.append(lv)
	return new_game(CUSTOM_BASE + _custom.size() - 1)


static func new_game(li: int) -> Dictionary:
	var lv: Dictionary = _level(li)
	var rows: Array = lv["kind"]
	var erows: Array = lv["elev"]
	var h := rows.size()
	var w := str(rows[0]).length()
	var kind := PackedInt32Array()
	var elev := PackedInt32Array()
	for y in h:
		for x in w:
			kind.append(kind_of(str(rows[y])[x]))
			elev.append(int(str(erows[y])[x]))
	var n := w * h
	var zeros := PackedInt32Array()
	zeros.resize(n)
	var s := {
		"li": li, "w": w, "h": h, "kind": kind, "elev": elev,
		"dike": zeros.duplicate(), "sink": zeros.duplicate(), "evac": zeros.duplicate(), "lost": zeros.duplicate(),
		"spill": false, "turn": 0, "labour": 0, "stock": int(lv.get("stock0", 0)), "finished": false,
		"flood": (lv["flood"] as Array).duplicate(),
	}
	_start_turn(s)
	return s


static func _lv(s: Dictionary) -> Dictionary:
	return _level(int(s["li"]))


static func _start_turn(s: Dictionary) -> void:
	var lv := _lv(s)
	var t := int(s["turn"])
	s["labour"] = _per_turn(lv["labour"], t)
	s["stock"] = int(s["stock"]) + _per_turn(lv.get("mat", 0), t)


static func turns(s: Dictionary) -> int:
	return (s["flood"] as Array).size()


## Height of a cell against water: ground + dike; a canal cell is dug down to 0.
static func height(s: Dictionary, i: int) -> int:
	if int(s["sink"][i]) == 1:
		return 0
	return int(s["elev"][i]) + int(s["dike"][i])


## Flood level that really arrives in turn t (forecast minus 1 once the spillway is built).
static func level_for(s: Dictionary, t: int) -> int:
	var f := int((s["flood"] as Array)[t])
	return maxi(0, f - (1 if bool(s["spill"]) else 0))


## Wet cells (PackedInt32Array of 0/1) when the water level is `lvl`.
static func flood_map(s: Dictionary, lvl: int) -> PackedInt32Array:
	var w := int(s["w"])
	var n := w * int(s["h"])
	var wet := PackedInt32Array()
	wet.resize(n)
	var q: Array[int] = []
	var kind: PackedInt32Array = s["kind"]
	for i in n:
		if kind[i] == RIVER:
			wet[i] = 1
			q.append(i)
	var head := 0
	while head < q.size():
		var c := q[head]
		head += 1
		if kind[c] != RIVER and int(s["sink"][c]) == 1:
			continue  # a canal swallows the water
		var cx := c % w
		var cy := c / w
		for d in DIRS:
			var nx := cx + d.x
			var ny := cy + d.y
			if not in_grid(s, nx, ny):
				continue
			var ni := ny * w + nx
			if wet[ni] == 1 or kind[ni] == RIVER:
				continue
			if height(s, ni) < lvl:
				wet[ni] = 1
				q.append(ni)
	return wet


static func neighbours(s: Dictionary, i: int) -> Array[int]:
	var out: Array[int] = []
	var p := xy(s, i)
	for d in DIRS:
		if in_grid(s, p.x + d.x, p.y + d.y):
			out.append(idx(s, p.x + d.x, p.y + d.y))
	return out


## "" when the action is allowed, else a reason code: done, type, cell, lab, mat, max, taken, bank, once, off, evac.
static func can_do(s: Dictionary, type: String, i: int) -> String:
	if bool(s["finished"]):
		return "done"
	if not COST.has(type):
		return "type"
	if i < 0 or i >= (s["kind"] as PackedInt32Array).size():
		return "cell"
	var lv := _lv(s)
	var k := int(s["kind"][i])
	match type:
		"dike":
			if k != LAND:
				return "cell"
			if int(s["sink"][i]) == 1:
				return "taken"
			if int(s["dike"][i]) >= MAX_DIKE:
				return "max"
		"canal":
			if not bool(lv.get("canal_ok", false)):
				return "off"
			if k != LAND:
				return "cell"
			if int(s["sink"][i]) == 1:
				return "taken"
		"spill":
			if not bool(lv.get("spill_ok", false)):
				return "off"
			if bool(s["spill"]):
				return "once"
			if k != LAND:
				return "cell"
			if int(s["sink"][i]) == 1:
				return "taken"
			var bank := false
			for nb in neighbours(s, i):
				if int(s["kind"][nb]) == RIVER:
					bank = true
			if not bank:
				return "bank"
		"evac":
			if not bool(lv.get("evac_ok", true)):
				return "off"
			if k != VILLAGE:
				return "cell"
			if int(s["evac"][i]) == 1:
				return "taken"
	var c: Dictionary = COST[type]
	if int(s["labour"]) < int(c["lab"]):
		return "lab"
	if int(s["stock"]) < int(c["mat"]):
		return "mat"
	return ""


static func do_action(s: Dictionary, type: String, i: int) -> bool:
	if can_do(s, type, i) != "":
		return false
	var c: Dictionary = COST[type]
	s["labour"] = int(s["labour"]) - int(c["lab"])
	s["stock"] = int(s["stock"]) - int(c["mat"])
	match type:
		"dike":
			s["dike"][i] = int(s["dike"][i]) + 1
		"canal":
			s["sink"][i] = 1
		"spill":
			s["sink"][i] = 1
			s["spill"] = true
		"evac":
			s["evac"][i] = 1
	return true


## Resolve this turn's flood. Returns {turn, level, wet:Array[int], lost_villages, saved_villages, lost_fields}.
static func end_turn(s: Dictionary) -> Dictionary:
	if bool(s["finished"]):
		return {}
	var t := int(s["turn"])
	var lvl := level_for(s, t)
	var wet := flood_map(s, lvl)
	var rep := {"turn": t, "level": lvl, "wet": [], "lost_villages": 0, "saved_villages": 0, "lost_fields": 0}
	for i in wet.size():
		if wet[i] != 1:
			continue
		var k := int(s["kind"][i])
		if k == RIVER:
			continue
		(rep["wet"] as Array).append(i)
		if int(s["lost"][i]) != 0:
			continue
		if k == VILLAGE:
			if int(s["evac"][i]) == 1:
				s["lost"][i] = 2
				rep["saved_villages"] += 1
			else:
				s["lost"][i] = 1
				rep["lost_villages"] += 1
		elif k == FIELD:
			s["lost"][i] = 1
			rep["lost_fields"] += 1
	s["turn"] = t + 1
	if int(s["turn"]) >= turns(s):
		s["finished"] = true
		s["labour"] = 0
	else:
		_start_turn(s)
	return rep


## Points still alive now (final once finished).
static func score(s: Dictionary) -> int:
	var total := 0
	for i in (s["kind"] as PackedInt32Array).size():
		var k := int(s["kind"][i])
		var l := int(s["lost"][i])
		if k == VILLAGE:
			total += PTS_VILLAGE if l == 0 else (PTS_EVAC if l == 2 else 0)
		elif k == FIELD and l == 0:
			total += PTS_FIELD
	return total


static func max_score(s: Dictionary) -> int:
	var total := 0
	for k in (s["kind"] as PackedInt32Array):
		if k == VILLAGE:
			total += PTS_VILLAGE
		elif k == FIELD:
			total += PTS_FIELD
	return total


static func count_kind(s: Dictionary, kind: int) -> int:
	var n := 0
	for k in (s["kind"] as PackedInt32Array):
		if k == kind:
			n += 1
	return n


## 0-3 stars for a score against the level's thresholds [one, two, three].
static func stars_for(li: int, sc: int) -> int:
	var st: Array = _level(li)["stars"]
	var n := 0
	for v in st:
		if sc >= int(v):
			n += 1
	return n


static func stars(s: Dictionary) -> int:
	return stars_for(int(s["li"]), score(s))


## Forecast list for the UI: raw flood levels from turn `from` on.
static func forecast(s: Dictionary, from: int = -1) -> Array:
	var t := int(s["turn"]) if from < 0 else from
	return (s["flood"] as Array).slice(t)


# ---- plans, replay, solver ---------------------------------------------------------------------

## Play a plan on a fresh game. Returns {ok, state, error}. ok=false when an action is refused.
static func replay(li: int, plan: Array) -> Dictionary:
	var s := new_game(li)
	for t in plan.size():
		for a in (plan[t] as Array):
			var i := idx(s, int(a[1]), int(a[2]))
			var why := can_do(s, str(a[0]), i)
			if why != "":
				return {"ok": false, "state": s, "error": "turn %d action %s: %s" % [t, str(a), why]}
			do_action(s, str(a[0]), i)
		end_turn(s)
	while not bool(s["finished"]):
		end_turn(s)
	return {"ok": true, "state": s, "error": ""}


static func _key(s: Dictionary) -> String:
	return "%s|%s|%s|%s|%d|%d" % [str(s["dike"]), str(s["sink"]), str(s["evac"]), str(s["lost"]), int(s["stock"]), int(s["turn"])]


## Upper bound of the final score: everything not yet lost.
static func _bound(s: Dictionary) -> int:
	return score(s)


static func _cands(s: Dictionary) -> Array:
	var worst := 0
	for t in range(int(s["turn"]), turns(s)):
		worst = maxi(worst, int((s["flood"] as Array)[t]))
	var wet := flood_map(s, worst)
	var out: Array = []
	var lv := _lv(s)
	for i in wet.size():
		var k := int(s["kind"][i])
		if k == RIVER:
			continue
		var near := wet[i] == 1
		if not near:
			for nb in neighbours(s, i):
				if wet[nb] == 1:
					near = true
		if not near:
			continue
		if k == LAND:
			if int(s["sink"][i]) == 0 and height(s, i) < worst:
				out.append(["dike", i])
			if wet[i] == 1 and int(s["sink"][i]) == 0:
				if bool(lv.get("canal_ok", false)):
					out.append(["canal", i])
				if bool(lv.get("spill_ok", false)) and not bool(s["spill"]):
					out.append(["spill", i])
		elif k == VILLAGE and wet[i] == 1 and int(s["evac"][i]) == 0 and bool(lv.get("evac_ok", true)):
			out.append(["evac", i])
	return out


static func _enum_turn(s: Dictionary, cands: Array, start: int, acts: Array, hist: Array, ctx: Dictionary) -> bool:
	if ctx["nodes"] > ctx["limit"]:
		return false
	ctx["nodes"] += 1
	for k in range(start, cands.size()):
		var c: Array = cands[k]
		if can_do(s, str(c[0]), int(c[1])) != "":
			continue
		var s2: Dictionary = s.duplicate(true)
		do_action(s2, str(c[0]), int(c[1]))
		var p := xy(s, int(c[1]))
		if _enum_turn(s2, cands, k, acts + [[str(c[0]), p.x, p.y]], hist, ctx):
			return true
	# end the turn here
	var s3: Dictionary = s.duplicate(true)
	end_turn(s3)
	if _bound(s3) < int(ctx["target"]):
		return false
	var h2 := hist + [acts]
	if bool(s3["finished"]):
		if score(s3) >= int(ctx["target"]):
			ctx["plan"] = h2
			return true
		return false
	return _solve_turn(s3, h2, ctx)


static func _solve_turn(s: Dictionary, hist: Array, ctx: Dictionary) -> bool:
	var key := _key(s)
	if (ctx["seen"] as Dictionary).has(key):
		return false
	ctx["seen"][key] = true
	return _enum_turn(s, _cands(s), 0, [], hist, ctx)


## Depth-first search for a plan reaching `target` points (default: the 3-star threshold).
## Returns {ok, plan, nodes}. Deterministic; gives up after node_limit nodes (ok=false).
static func solve(li: int, target: int = -1, node_limit: int = 200000) -> Dictionary:
	var s := new_game(li)
	var tgt := target if target >= 0 else int((_level(li)["stars"] as Array).back())
	var ctx := {"nodes": 0, "limit": node_limit, "target": tgt, "seen": {}, "plan": []}
	var ok := _solve_turn(s, [], ctx)
	return {"ok": ok, "plan": ctx["plan"], "nodes": ctx["nodes"]}


## Best score when the player does nothing at all (levels must not be won by idling).
static func idle_score(li: int) -> int:
	var s := new_game(li)
	while not bool(s["finished"]):
		end_turn(s)
	return score(s)
