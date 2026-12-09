extends RefCounted
## "Hau can" (supply run) core. Pure and deterministic: no nodes, no Save access, seeded schedule.
##   const SL := preload("res://src/core/supply_logic.gd")
##   var s := SL.new_game(0)                  # state Dictionary for level 0
##   SL.load_cargo(s, uid, "rice")            # at a node with stock
##   SL.go(s, uid, "camp1")                   # path = fastest route this unit type may use
##   var rep := SL.step(s)                    # one day passes (the game clock runs this at 1x/2x)
##   SL.score(s), SL.stars(s)
## Data: src/data/supply_run.json (levels + fact cards; AI draft, game numbers are not history).
##
## Rules (integers):
##  - A map of nodes and edges (river, trail, road). An edge takes `days` days; progress is counted in half
##    days (total = days * 2) and a unit adds its speed for that edge kind each day (rain slows trail and road).
##  - Units: porter, boat (rivers only), elephant, ox cart (roads only), bicycle, truck (roads only).
##    A unit has a load capacity and stamina. Starting an edge costs `days` stamina. A unit that is too tired
##    waits and rests (+1 stamina a day, +2 on a rest stop). An edge holds at most `cap` units at once.
##  - Cargo: rice, salt, medicine, arrows. `load_cargo` takes stock from the node the unit stands on. On arrival
##    at a node with a demand for a good the unit delivers it: it scores only on or before the demand's day.
##  - Seeded schedule: rain days and hazard days (an edge on which every unit on it loses half of its cargo,
##    a quarter on covered edges...) are rolled once from the level seed, so the forecast is reliable.
##  - Seize: a node can be seized on a day (grain denial): stock left there and cargo of units standing there is lost.
##  - Score = units delivered on time. Stars from the share of the maximum (STAR_PCT).
## Plan format (stored solutions): flat commands [day, unit, "go", node_id, safe] / [day, unit, "load", good]
## / [day, unit, "unload"], applied before the tick that ends that day.

const PATH := "res://src/data/supply_run.json"
const GOODS: Array[String] = ["rice", "salt", "medicine", "arrows"]
const KINDS: Array[String] = ["river", "trail", "road"]
const STAR_PCT: Array[int] = [60, 80, 90]
const HAZ_PCT := 5            # per risk level, per day, uncovered edge
const UNIT_TYPES := {
	"porter":   {"cap": 2, "stam": 4, "speed": {"trail": 2, "road": 2}},
	"boat":     {"cap": 4, "stam": 99, "speed": {"river": 3}},
	"elephant": {"cap": 4, "stam": 5, "speed": {"trail": 2, "road": 2}},
	"cart":     {"cap": 3, "stam": 4, "speed": {"road": 2}},
	"bicycle":  {"cap": 3, "stam": 4, "speed": {"road": 3, "trail": 2}},
	"truck":    {"cap": 6, "stam": 99, "speed": {"road": 4}},
}

static var _cache: Dictionary = {}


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


static func new_game(li: int) -> Dictionary:
	return new_state(levels()[li], li)


## State from a level Dictionary (tests may pass their own).
static func new_state(lv: Dictionary, li: int = -1) -> Dictionary:
	var nodes: Array = []
	var idx := {}
	for nd: Dictionary in lv["nodes"]:
		idx[str(nd["id"])] = nodes.size()
		nodes.append({"id": str(nd["id"]), "x": float(nd["x"]), "y": float(nd["y"]), "kind": str(nd.get("kind", "junction")),
			"rest": bool(nd.get("rest", false)), "stock": (nd.get("stock", {}) as Dictionary).duplicate(),
			"seize": int(nd.get("seize", 0))})
	var edges: Array = []
	var adj: Array = []
	for _i in nodes.size():
		adj.append([])
	for ed: Dictionary in lv["edges"]:
		var a: int = idx[str(ed["a"])]
		var b: int = idx[str(ed["b"])]
		edges.append({"a": a, "b": b, "kind": str(ed["kind"]), "days": int(ed["days"]), "cap": int(ed.get("cap", 2)),
			"risk": int(ed.get("risk", 0)), "cover": bool(ed.get("cover", false)), "on": 0})
		(adj[a] as Array).append(edges.size() - 1)
		(adj[b] as Array).append(edges.size() - 1)
	var units: Array = []
	for u: Dictionary in lv["units"]:
		var t: Dictionary = UNIT_TYPES[str(u["type"])]
		units.append({"id": units.size(), "type": str(u["type"]), "node": idx[str(u["at"])], "edge": -1, "to": -1, "prog": 0, "total": 0,
			"stam": int(t["stam"]), "cargo": {}, "path": [], "moved": false, "wait": ""})
	var dem: Array = []
	for d: Dictionary in lv["demands"]:
		dem.append({"node": idx[str(d["node"])], "good": str(d["good"]), "n": int(d["n"]), "by": int(d["by"]), "got": 0})
	var limit := int(lv["limit"])
	var s := {
		"li": li, "lv": lv, "day": 0, "limit": limit, "nodes": nodes, "idx": idx, "edges": edges, "adj": adj, "units": units,
		"dem": dem, "drops": (lv.get("drops", []) as Array).duplicate(true), "pts": 0, "late": 0, "lost": 0, "finished": false,
		"assist": false, "rain": [], "haz": {},
	}
	_schedule(s)
	return s


## Roll the rain and hazard days from the level seed (does not depend on the player).
static func _schedule(s: Dictionary) -> void:
	var lv: Dictionary = s["lv"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(lv.get("seed", 1))
	var rain_pct := int(lv.get("rain_pct", 0))
	var rain: Array = [false]
	for _d in range(1, int(s["limit"]) + 3):
		rain.append(rng.randi() % 100 < rain_pct)
	for r: Variant in lv.get("rain_days", []):
		for d in range(int((r as Array)[0]), int((r as Array)[1]) + 1):
			if d < rain.size():
				rain[d] = true
	s["rain"] = rain
	var haz := {}
	for d in range(1, int(s["limit"]) + 3):
		var list: Array = []
		for e in (s["edges"] as Array).size():
			var ed: Dictionary = s["edges"][e]
			var roll := rng.randi() % 100
			var chance := int(ed["risk"]) * HAZ_PCT
			if bool(ed["cover"]):
				chance /= 2
			if roll < chance:
				list.append(e)
		haz[d] = list
	s["haz"] = haz


static func unit_cap(u: Dictionary) -> int:
	return int((UNIT_TYPES[str(u["type"])] as Dictionary)["cap"])


static func unit_stam_max(u: Dictionary) -> int:
	return int((UNIT_TYPES[str(u["type"])] as Dictionary)["stam"])


static func cargo_total(u: Dictionary) -> int:
	var n := 0
	for g in u["cargo"]:
		n += int(u["cargo"][g])
	return n


## Units added per day on an edge of this kind (0 = the type cannot use it).
static func speed_of(type: String, kind: String, raining: bool) -> int:
	var sp: Dictionary = (UNIT_TYPES[type] as Dictionary)["speed"]
	var v := int(sp.get(kind, 0))
	if v > 0 and raining and kind != "river":
		v = maxi(1, v - 1)
	return v


static func is_rain(s: Dictionary, day: int) -> bool:
	var r: Array = s["rain"]
	return day >= 0 and day < r.size() and bool(r[day])


static func hazards_on(s: Dictionary, day: int) -> Array:
	return (s["haz"] as Dictionary).get(day, [])


## What the scouts report for day `day` (normally tomorrow).
static func forecast(s: Dictionary, day: int) -> Dictionary:
	return {"rain": is_rain(s, day), "haz": hazards_on(s, day)}


static func other_end(s: Dictionary, e: int, n: int) -> int:
	var ed: Dictionary = s["edges"][e]
	return int(ed["b"]) if int(ed["a"]) == n else int(ed["a"])


static func usable(u: Dictionary, ed: Dictionary) -> bool:
	return speed_of(str(u["type"]), str(ed["kind"]), false) > 0 and int(ed["days"]) <= unit_stam_max(u)


## Fastest path (list of edge indices) for this unit from its node to `dest`. `safe` adds a penalty on risky
## edges. Empty when there is none (or the unit is already there).
static func path_for(s: Dictionary, u: Dictionary, dest: int, safe: bool = false) -> Array:
	var from := int(u["node"]) if int(u["edge"]) < 0 else int(u["to"])
	var n: int = (s["nodes"] as Array).size()
	var dist: Array = []
	var via: Array = []
	var done: Array = []
	for _i in n:
		dist.append(1000000)
		via.append(-1)
		done.append(false)
	dist[from] = 0
	for _k in n:
		var best := -1
		for i in n:
			if not done[i] and int(dist[i]) < 1000000 and (best < 0 or int(dist[i]) < int(dist[best])):
				best = i
		if best < 0:
			break
		done[best] = true
		for e: int in s["adj"][best]:
			var ed: Dictionary = s["edges"][e]
			if not usable(u, ed):
				continue
			var nb := other_end(s, e, best)
			var sp := speed_of(str(u["type"]), str(ed["kind"]), false)
			var cost := int(ceil(float(int(ed["days"]) * 2) / float(sp))) * 10 + (int(ed["risk"]) * (0 if bool(ed["cover"]) else 10) + (2 if int(ed["risk"]) > 0 else 0) if safe else 0)
			if int(dist[best]) + cost < int(dist[nb]):
				dist[nb] = int(dist[best]) + cost
				via[nb] = e
	if int(dist[dest]) >= 1000000 or dest == from:
		return []
	var path: Array = []
	var cur := dest
	while cur != from:
		var e2: int = via[cur]
		path.push_front(e2)
		cur = other_end(s, e2, cur)
	return path


static func node_index(s: Dictionary, id: String) -> int:
	return int((s["idx"] as Dictionary).get(id, -1))


## Order a unit to travel (it also can be re-ordered while on an edge: it finishes the edge first).
## Returns "" or a refusal code: "unit", "node", "here", "none" (no route for this unit type), "done".
static func go(s: Dictionary, uid: int, dest: Variant, safe: bool = false) -> String:
	if bool(s["finished"]):
		return "done"
	if uid < 0 or uid >= (s["units"] as Array).size():
		return "unit"
	var di: int = node_index(s, str(dest)) if dest is String else int(dest)
	if di < 0 or di >= (s["nodes"] as Array).size():
		return "node"
	var u: Dictionary = s["units"][uid]
	var here := int(u["node"]) if int(u["edge"]) < 0 else int(u["to"])
	if di == here:
		if int(u["edge"]) < 0:
			return "here"
		u["path"] = []
		return ""
	var p := path_for(s, u, di, safe)
	if p.is_empty():
		return "none"
	u["path"] = p
	u["wait"] = ""
	return ""


static func stop(s: Dictionary, uid: int) -> void:
	(s["units"][uid] as Dictionary)["path"] = []


## Take up to n (default all that fits) of `good` from the stock of the node the unit stands on.
## Returns "" or: "unit", "away" (on an edge), "good", "stock", "full".
static func load_cargo(s: Dictionary, uid: int, good: String, n: int = -1) -> String:
	if bool(s["finished"]):
		return "done"
	if uid < 0 or uid >= (s["units"] as Array).size():
		return "unit"
	var u: Dictionary = s["units"][uid]
	if int(u["edge"]) >= 0:
		return "away"
	if not GOODS.has(good):
		return "good"
	var nd: Dictionary = s["nodes"][int(u["node"])]
	var have := int((nd["stock"] as Dictionary).get(good, 0))
	if have <= 0:
		return "stock"
	var room := unit_cap(u) - cargo_total(u)
	if room <= 0:
		return "full"
	var take := mini(have, room if n < 0 else mini(room, n))
	(nd["stock"] as Dictionary)[good] = have - take
	(u["cargo"] as Dictionary)[good] = int((u["cargo"] as Dictionary).get(good, 0)) + take
	return ""


## Put the whole cargo into the stock of the node (a relay store). Returns "" or "unit"/"away"/"empty".
static func unload(s: Dictionary, uid: int) -> String:
	if bool(s["finished"]):
		return "done"
	if uid < 0 or uid >= (s["units"] as Array).size():
		return "unit"
	var u: Dictionary = s["units"][uid]
	if int(u["edge"]) >= 0:
		return "away"
	if cargo_total(u) == 0:
		return "empty"
	var nd: Dictionary = s["nodes"][int(u["node"])]
	for g in u["cargo"]:
		(nd["stock"] as Dictionary)[g] = int((nd["stock"] as Dictionary).get(g, 0)) + int(u["cargo"][g])
	u["cargo"] = {}
	_deliver(s, u)    # a store at a demand node also counts
	return ""


## Hand over what the node asks for (earliest deadline first). Late deliveries are stored but do not score.
static func _deliver(s: Dictionary, u: Dictionary) -> int:
	var got := 0
	var here := int(u["node"])
	var order: Array = []
	for i in (s["dem"] as Array).size():
		var d: Dictionary = s["dem"][i]
		if int(d["node"]) == here and int(d["got"]) < int(d["n"]):
			order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return int(s["dem"][a]["by"]) < int(s["dem"][b]["by"]))
	for i: int in order:
		var d: Dictionary = s["dem"][i]
		var have := int((u["cargo"] as Dictionary).get(str(d["good"]), 0))
		if have <= 0:
			continue
		var amt := mini(have, int(d["n"]) - int(d["got"]))
		(u["cargo"] as Dictionary)[str(d["good"])] = have - amt
		if int((u["cargo"] as Dictionary)[str(d["good"])]) == 0:
			(u["cargo"] as Dictionary).erase(str(d["good"]))
		if int(s["day"]) <= int(d["by"]):
			d["got"] = int(d["got"]) + amt
			s["pts"] = int(s["pts"]) + amt
			got += amt
		else:
			s["late"] = int(s["late"]) + amt
			d["got"] = int(d["got"]) + amt
	return got


static func max_points(s: Dictionary) -> int:
	var n := 0
	for d: Dictionary in s["dem"]:
		n += int(d["n"])
	return n


static func score(s: Dictionary) -> int:
	return int(s["pts"])


static func star_need(s: Dictionary, k: int) -> int:
	var pct: Array = (s["lv"] as Dictionary).get("star_pct", STAR_PCT)
	return int(ceil(float(max_points(s)) * float(int(pct[k])) / 100.0))


static func stars(s: Dictionary) -> int:
	var st := 0
	for k in 3:
		if score(s) >= star_need(s, k):
			st = k + 1
	return st


## Total demand still open on time (not yet delivered, deadline not passed).
static func open_need(s: Dictionary, good: String = "") -> int:
	var n := 0
	for d: Dictionary in s["dem"]:
		if (good == "" or str(d["good"]) == good) and int(d["by"]) >= int(s["day"]):
			n += int(d["n"]) - int(d["got"])
	return n


## One day passes. Returns {"day", "events": [[code, unit_or_node, extra]...]}.
static func step(s: Dictionary) -> Dictionary:
	var ev: Array = []
	if bool(s["finished"]):
		return {"day": s["day"], "events": ev}
	s["day"] = int(s["day"]) + 1
	var day: int = s["day"]
	var raining := is_rain(s, day)
	for dr: Dictionary in s["drops"]:
		if int(dr["day"]) == day:
			var nd0: Dictionary = s["nodes"][s["idx"][str(dr["node"])]]
			(nd0["stock"] as Dictionary)[str(dr["good"])] = int((nd0["stock"] as Dictionary).get(str(dr["good"]), 0)) + int(dr["n"])
			ev.append(["drop", int(s["idx"][str(dr["node"])]), str(dr["good"])])
	for u: Dictionary in s["units"]:
		u["moved"] = false
		u["wait"] = ""
	# 1. start moves
	for u: Dictionary in s["units"]:
		if int(u["edge"]) >= 0 or (u["path"] as Array).is_empty():
			continue
		var e: int = (u["path"] as Array)[0]
		var ed: Dictionary = s["edges"][e]
		if int(ed["on"]) >= int(ed["cap"]):
			u["wait"] = "jam"
		elif int(u["stam"]) < int(ed["days"]):
			u["wait"] = "tired"
		else:
			(u["path"] as Array).pop_front()
			u["to"] = other_end(s, e, int(u["node"]))
			u["edge"] = e
			u["prog"] = 0
			u["total"] = int(ed["days"]) * 2
			u["stam"] = int(u["stam"]) - int(ed["days"])
			ed["on"] = int(ed["on"]) + 1
	# 2. move
	var haz: Array = hazards_on(s, day)
	for u: Dictionary in s["units"]:
		if int(u["edge"]) < 0:
			continue
		u["moved"] = true
		var e: int = u["edge"]
		var ed: Dictionary = s["edges"][e]
		u["prog"] = int(u["prog"]) + speed_of(str(u["type"]), str(ed["kind"]), raining)
		if haz.has(e):
			var tot := cargo_total(u)
			if tot > 0:
				var loss := ceili(float(tot) / 3.0) if bool(s["assist"]) else ceili(float(tot) / 2.0)
				_lose(u, loss)
				s["lost"] = int(s["lost"]) + loss
				ev.append(["hazard", int(u["id"]), loss])
		if int(u["prog"]) >= int(u["total"]):
			ed["on"] = int(ed["on"]) - 1
			u["node"] = u["to"]
			u["edge"] = -1
			u["to"] = -1
			var got := _deliver(s, u)
			ev.append(["arrive", int(u["id"]), got])
	# 3. rest
	for u: Dictionary in s["units"]:
		if int(u["edge"]) < 0 and not bool(u["moved"]):
			var nd: Dictionary = s["nodes"][int(u["node"])]
			u["stam"] = mini(unit_stam_max(u), int(u["stam"]) + (2 if bool(nd["rest"]) else 1))
	# 4. seizures (grain denial)
	for i in (s["nodes"] as Array).size():
		var nd2: Dictionary = s["nodes"][i]
		if int(nd2["seize"]) > 0 and int(nd2["seize"]) == day:
			var lostn := 0
			for g in nd2["stock"]:
				lostn += int(nd2["stock"][g])
			nd2["stock"] = {}
			for u: Dictionary in s["units"]:
				if int(u["edge"]) < 0 and int(u["node"]) == i:
					lostn += cargo_total(u)
					u["cargo"] = {}
			if lostn > 0:
				s["lost"] = int(s["lost"]) + lostn
				ev.append(["seized", i, lostn])
	if day >= int(s["limit"]) or score(s) >= max_points(s):
		s["finished"] = true
	return {"day": day, "events": ev}


static func _lose(u: Dictionary, amount: int) -> void:
	var left := amount
	for g in GOODS:
		if left <= 0:
			break
		var have := int((u["cargo"] as Dictionary).get(g, 0))
		var t := mini(have, left)
		if t > 0:
			(u["cargo"] as Dictionary)[g] = have - t
			if have - t == 0:
				(u["cargo"] as Dictionary).erase(g)
			left -= t


## Apply one stored command (see the plan format). Returns "" or the refusal code.
static func apply(s: Dictionary, c: Array) -> String:
	var uid := int(c[1])
	match str(c[2]):
		"go": return go(s, uid, str(c[3]), int(c[4]) == 1 if c.size() > 4 else false)
		"load": return load_cargo(s, uid, str(c[3]), int(c[4]) if c.size() > 4 else -1)
		"unload": return unload(s, uid)
		"stop":
			stop(s, uid)
			return ""
	return "cmd"


## Replay a plan from the start. Returns {"ok", "error", "state"}; commands refused count as errors.
static func replay(li: int, plan: Array, assist: bool = false) -> Dictionary:
	var s := new_game(li)
	s["assist"] = assist
	return replay_on(s, plan)


static func replay_on(s: Dictionary, plan: Array) -> Dictionary:
	var err := ""
	var by_day := {}
	for c: Array in plan:
		var d := int(c[0])
		if not by_day.has(d):
			by_day[d] = []
		(by_day[d] as Array).append(c)
	while not bool(s["finished"]):
		for c: Array in by_day.get(int(s["day"]), []):
			var r := apply(s, c)
			if r != "" and err == "":
				err = "day %d %s: %s" % [int(s["day"]), str(c), r]
		step(s)
	return {"ok": err == "", "error": err, "state": s}


## What a player who does nothing gets.
static func idle_score(li: int) -> int:
	return score(replay(li, [])["state"])


# ---- auto-planner bot ------------------------------------------------------------------------------
## Greedy planner that plays through the same API. params: {"safe": bool (avoid risky edges), "wait_fc": bool
## (hold loaded units when tomorrow's hazard is on their first edge), "dl": bool (skip demands that cannot be
## met in time), "seed": int (0 = nearest first, else random preference), "rain_wait": bool}.
## Returns {"plan": commands, "state": final state}.
static func bot_play(li: int, params: Dictionary = {}, lv_override: Dictionary = {}) -> Dictionary:
	var s := new_state(lv_override, li) if not lv_override.is_empty() else new_game(li)
	var plan: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(params.get("seed", 0)) * 7919 + 13
	var noise := int(params.get("seed", 0)) != 0
	var safe := bool(params.get("safe", false))
	var prefs: Dictionary = {}   # unit id -> {demand index -> bias}
	if noise:
		for u: Dictionary in s["units"]:
			var b := {}
			for i in (s["dem"] as Array).size():
				b[i] = rng.randi() % 60
			prefs[int(u["id"])] = b
	while not bool(s["finished"]):
		var day: int = s["day"]
		for u: Dictionary in s["units"]:
			if int(u["edge"]) >= 0 or not (u["path"] as Array).is_empty():
				continue
			if bool(params.get("mix", false)):
				if rng.randi() % 10 == 0:
					continue
				var par := {"wait_fc": rng.randi() % 2 == 1, "dl": rng.randi() % 3 != 0}
				_bot_unit(s, u, par, rng.randi() % 2 == 1, prefs, plan, day)
			else:
				_bot_unit(s, u, params, safe, prefs, plan, day)
		step(s)
	return {"plan": plan, "state": s}


static func _committed(s: Dictionary, good: String) -> int:
	var n := 0
	for u: Dictionary in s["units"]:
		n += int((u["cargo"] as Dictionary).get(good, 0))
	return n


static func _bot_cmd(s: Dictionary, plan: Array, c: Array) -> String:
	var r := apply(s, c)
	if r == "":
		plan.append(c)
	return r


static func _bot_unit(s: Dictionary, u: Dictionary, params: Dictionary, safe: bool, prefs: Dictionary, plan: Array, day: int) -> void:
	var uid := int(u["id"])
	var here := int(u["node"])
	var dem: Array = s["dem"]
	var noise := not prefs.is_empty()
	var dl := bool(params.get("dl", false))
	# 1. load the most needed good that is in stock here and not yet covered by what units already carry
	if cargo_total(u) < unit_cap(u):
		var nd: Dictionary = s["nodes"][here]
		var best_g := ""
		var best_need := 0
		for g in GOODS:
			if int((nd["stock"] as Dictionary).get(g, 0)) <= 0:
				continue
			var need := _reachable_need(s, u, g, dl) - _committed(s, g)
			if need > best_need:
				best_need = need
				best_g = g
		if best_g != "" and best_need > 0:
			_bot_cmd(s, plan, [day, uid, "load", best_g, mini(best_need, unit_cap(u) - cargo_total(u))])
	# 2. loaded: go to the best demand it can serve
	if cargo_total(u) > 0:
		var target := -1
		var best_key := 1000000
		for i in dem.size():
			var d: Dictionary = dem[i]
			if int(d["got"]) >= int(d["n"]) or int((u["cargo"] as Dictionary).get(str(d["good"]), 0)) <= 0:
				continue
			if int(d["by"]) < day + 1:
				continue
			var p := path_for(s, u, int(d["node"]), safe)
			if p.is_empty() and int(d["node"]) != here:
				continue
			var t := _eta(s, u, p)
			if dl and day + t > int(d["by"]):
				continue
			var key := t * 10 + (int(prefs[int(u["id"])][i]) if noise else 0)
			if dl and not noise:
				key = int(d["by"]) * 10 + t
			if key < best_key:
				best_key = key
				target = i
		if target >= 0:
			var node_t := int(dem[target]["node"])
			if node_t != here:
				var first_e: int = path_for(s, u, node_t, safe)[0]
				if bool(params.get("wait_fc", false)) and (hazards_on(s, day + 1) as Array).has(first_e):
					return
				_bot_cmd(s, plan, [day, uid, "go", (s["nodes"][node_t] as Dictionary)["id"], 1 if safe else 0])
		elif (s["nodes"][here] as Dictionary)["kind"] != "camp":
			_bot_cmd(s, plan, [day, uid, "unload"])   # nothing it can serve: put the load back
		return
	# 3. empty: head for the nearest stock of a good that is still needed
	var tn := -1
	var tkey := 1000000
	for i in (s["nodes"] as Array).size():
		if i == here:
			continue
		var nd2: Dictionary = s["nodes"][i]
		var useful := false
		for g in GOODS:
			if int((nd2["stock"] as Dictionary).get(g, 0)) > 0 and open_need(s, g) - _committed(s, g) > 0:
				useful = true
		if not useful:
			continue
		var p2 := path_for(s, u, i, safe)
		if p2.is_empty():
			continue
		var k2 := _eta(s, u, p2) * 10 + (rng_bias(prefs, uid, i) if noise else 0)
		if k2 < tkey:
			tkey = k2
			tn = i
	if tn >= 0:
		_bot_cmd(s, plan, [day, uid, "go", (s["nodes"][tn] as Dictionary)["id"], 1 if safe else 0])


static func rng_bias(prefs: Dictionary, uid: int, i: int) -> int:
	var b: Dictionary = prefs[uid]
	return int(b.get(i % maxi(1, b.size()), 0))


## Need of good g that a unit leaving now could still meet before the deadline (ignores rest and jams).
static func _reachable_need(s: Dictionary, u: Dictionary, g: String, use_dl: bool = true) -> int:
	var n := 0
	for d: Dictionary in s["dem"]:
		if str(d["good"]) != g or int(d["got"]) >= int(d["n"]):
			continue
		var p := path_for(s, u, int(d["node"]), false)
		if int(d["node"]) == int(u["node"]) or (not p.is_empty() and (not use_dl or int(s["day"]) + _eta(s, u, p) <= int(d["by"]))):
			n += int(d["n"]) - int(d["got"])
	return n


## Days a unit needs for a path (fair weather, no waiting).
static func _eta(s: Dictionary, u: Dictionary, path: Array) -> int:
	var t := 0
	for e: int in path:
		var ed: Dictionary = s["edges"][e]
		t += int(ceil(float(int(ed["days"]) * 2) / float(speed_of(str(u["type"]), str(ed["kind"]), false))))
	return t
