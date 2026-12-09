extends RefCounted
## "Hanh quan" (March): a short roguelite on a node map. Pure logic, no UI, fully seeded (so a run can be replayed
## and bot-tested headless). Data: src/data/march_run.json (AI draft, check: true; simulation, not exact history).
## A run = 10 layers. In each layer you pick 1 of 2 nodes (battle / event / rest / market), the last layer is the boss.
## State is a plain Dictionary (st). Everything the UI needs comes from options(st) / st["report"].
## Save keys: march_best, march_stars, march_runs, march_wins, march_xp, march_badges, march_won_routes.

const PATH := "res://src/data/march_run.json"
const LAYERS := 10
const FOOD_MAX := 24
const TROOPS_MAX := 160
const MORALE_MAX := 100
const STANCES := 3        # 0 charges straight in, 1 sits in a fort, 2 is on the march
const TACTICS := 3        # 0 hold the line, 1 siege, 2 ambush (tactic i counters stance i)
const MATCH_BONUS := 4.0
const SIEGE_FOOD := 2
const NORMAL_EXTRA := 1.5   # normal mode: stronger foes than easy mode (easy is -2.0)
const RECRUIT_COST := 3
const RECRUIT_TROOPS := 10
const RECRUIT_MAX := 2
const BADGES: Array[String] = ["first_run", "first_win", "wins3", "relics3", "normal_win", "all_routes", "three_stars"]

static var _data: Dictionary = {}
static var _idx: Dictionary = {}


# ---- data ------------------------------------------------------------------------------------------

static func data() -> Dictionary:
	if _data.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if d is Dictionary else {}
		_idx = {"routes": {}, "relics": {}, "events": {}}
		for k: String in ["routes", "relics", "events"]:
			for e: Dictionary in _data.get(k, []):
				_idx[k][str(e["id"])] = e
	return _data


static func routes() -> Array:
	return data().get("routes", [])


static func relics() -> Array:
	return data().get("relics", [])


static func events() -> Array:
	return data().get("events", [])


static func route(id: String) -> Dictionary:
	data()
	return (_idx["routes"] as Dictionary).get(id, {})


static func relic(id: String) -> Dictionary:
	data()
	return (_idx["relics"] as Dictionary).get(id, {})


static func event(id: String) -> Dictionary:
	data()
	return (_idx["events"] as Dictionary).get(id, {})


# ---- seeded random (integer LCG kept inside the state, so a state is a full snapshot) -----------------

static func _next(st: Dictionary) -> int:
	var rs: int = (int(st["rs"]) * 1103515245 + 12345) & 0x7fffffff
	st["rs"] = rs
	return rs >> 8


static func rnd(st: Dictionary, n: int) -> int:
	return _next(st) % maxi(n, 1)


static func _seed_rs(seed_value: int) -> int:
	return ((seed_value * 2654435761 + 97531) & 0x7fffffff) | 1


# ---- new run ---------------------------------------------------------------------------------------

static func new_run(seed_value: int, route_id: String = "lamson", easy: bool = false) -> Dictionary:
	data()
	var st := {
		"seed": seed_value, "rs": _seed_rs(seed_value), "route": route_id, "easy": easy,
		"food": 18 if easy else 14, "morale": 70 if easy else 60, "troops": 120 if easy else 100,
		"relics": [], "edge": 0, "layer": 0, "phase": "map", "map": [], "cur": {},
		"report": {}, "travel": {}, "won": false, "finished": false, "end": "",
		"battles": 0, "wins": 0, "nodes": 0, "events": 0, "steps": 0,
	}
	for i in 4:
		_next(st)   # warm up: consecutive seeds must not look alike
	_gen_map(st)
	return st


static func _gen_map(st: Dictionary) -> void:
	var ids: Array = []
	for e: Dictionary in events():
		ids.append(str(e["id"]))
	for i in range(ids.size() - 1, 0, -1):   # Fisher-Yates
		var j := rnd(st, i + 1)
		var tmp: Variant = ids[i]
		ids[i] = ids[j]
		ids[j] = tmp
	var ei := 0
	var layers: Array = []
	for l in LAYERS:
		var kinds: Array = []
		if l == LAYERS - 1:
			kinds = ["boss"]
		elif l == LAYERS - 2:
			kinds = ["rest", "market"]
		elif l <= 1:
			kinds = ["battle", "event"]
		else:
			var pool: Array = ["battle", "battle", "event", "event", "rest", "market"]
			var a: String = pool[rnd(st, pool.size())]
			var b: String = pool[rnd(st, pool.size())]
			var guard := 0
			while b == a and a != "battle" and guard < 20:
				b = pool[rnd(st, pool.size())]
				guard += 1
			kinds = [a, b]
		if kinds.size() == 2 and rnd(st, 2) == 1:
			kinds.reverse()
		var nodes: Array = []
		for k: String in kinds:
			var n := {"kind": k, "stance": rnd(st, STANCES), "adj": rnd(st, 3) - 1, "event": ""}
			if k == "event":
				n["event"] = ids[ei % ids.size()]
				ei += 1
			nodes.append(n)
		layers.append(nodes)
	st["map"] = layers


# ---- queries ---------------------------------------------------------------------------------------

static func has_relic(st: Dictionary, id: String) -> bool:
	return (st["relics"] as Array).has(id)


static func layer_nodes(st: Dictionary) -> Array:
	var l := int(st["layer"])
	return st["map"][l] if l < LAYERS else []


static func foe_base(st: Dictionary, boss: bool, adj: int) -> float:
	var b := 7.5 + float(st["layer"]) * 0.8 + float(adj) * 0.5
	if boss:
		b += 3.0
	b += float(route(str(st["route"])).get("hard", 0.0))
	if bool(st["easy"]):
		b -= 2.0
	else:
		b += NORMAL_EXTRA
	return b


## Power of the army for a tactic, before the dice. Returns the parts so the UI can show them.
static func my_base(st: Dictionary, tactic: int) -> Dictionary:
	var cur: Dictionary = st["cur"]
	var match_it := int(cur.get("stance", -1)) == tactic
	var tb := 0.0
	if match_it:
		tb = MATCH_BONUS + (2.0 if has_relic(st, "flag") else 0.0)
		if tactic == 2:
			tb += 2.0
	elif tactic == 2:
		tb = -3.0
	var rb := 0.0
	if tactic == 2 and has_relic(st, "nothan"):
		rb += 2.0
	if tactic == 0 and has_relic(st, "coc"):
		rb += 2.0
	if has_relic(st, "binhthu"):
		rb += 1.0
	if has_relic(st, "voi") and str(cur.get("kind", "")) == "boss":
		rb += 3.0
	var army := float(st["troops"]) / 12.0 + float(st["morale"]) / 14.0
	return {"army": army, "tactic": tb, "relic": rb, "edge": float(st["edge"]), "match": match_it,
		"total": army + tb + rb + float(st["edge"])}


## Exact chance (0..1) that a tactic wins the current battle, counting all 36 dice pairs.
static func win_chance(st: Dictionary, tactic: int) -> float:
	var cur: Dictionary = st["cur"]
	var me: float = my_base(st, tactic)["total"]
	var foe := foe_base(st, str(cur.get("kind", "")) == "boss", int(cur.get("adj", 0)))
	var w := 0
	for a in range(1, 7):
		for b in range(1, 7):
			if me + a >= foe + b:
				w += 1
	return float(w) / 36.0


static func chance_word(p: float) -> String:
	if p >= 0.70:
		return "high"
	if p >= 0.40:
		return "mid"
	return "low"


## What the player may choose right now. Each entry is a Dictionary; act(st, i) takes an index into it.
static func options(st: Dictionary) -> Array:
	var out: Array = []
	match str(st["phase"]):
		"map":
			for n: Dictionary in layer_nodes(st):
				out.append({"kind": n["kind"], "stance": n["stance"]})
		"battle":
			for t in TACTICS:
				out.append({"tactic": t, "chance": win_chance(st, t), "food": SIEGE_FOOD if t == 1 else 0})
		"event":
			var ev := event(str((st["cur"] as Dictionary)["event"]))
			for o: Dictionary in ev.get("options", []):
				out.append(o)
		"rest":
			out.append({"id": "rest"})
			out.append({"id": "drill"})
		"market":
			var cur: Dictionary = st["cur"]
			var offers: Array = cur["offers"]
			for i in offers.size():
				if not bool(cur["sold"][i]):
					var p := price(st, str(offers[i]))
					out.append({"type": "relic", "id": offers[i], "slot": i, "price": p, "ok": int(st["food"]) >= p})
			if int(cur["recruits"]) < RECRUIT_MAX:
				out.append({"type": "recruit", "price": RECRUIT_COST, "troops": RECRUIT_TROOPS, "ok": int(st["food"]) >= RECRUIT_COST})
			out.append({"type": "leave"})
	return out


static func price(st: Dictionary, relic_id: String) -> int:
	var p := int(relic(relic_id).get("cost", 4))
	if has_relic(st, "thedong"):
		p -= 1
	return maxi(1, p)


# ---- acting ----------------------------------------------------------------------------------------

## Take option i of options(st). Returns false (and changes nothing) when the index is not allowed.
static func act(st: Dictionary, i: int) -> bool:
	if bool(st["finished"]):
		return false
	var opts := options(st)
	if i < 0 or i >= opts.size():
		return false
	st["steps"] = int(st["steps"]) + 1
	match str(st["phase"]):
		"map":
			_enter(st, i)
		"battle":
			_battle(st, i)
		"event":
			_event(st, opts[i])
		"rest":
			_rest(st, i)
		"market":
			if not _market(st, opts[i]):
				st["steps"] = int(st["steps"]) - 1
				return false
	_check(st)
	return true


static func _enter(st: Dictionary, i: int) -> void:
	var n: Dictionary = (layer_nodes(st)[i] as Dictionary).duplicate(true)
	st["report"] = {}
	var hunger := false
	if int(st["food"]) > 0:
		st["food"] = int(st["food"]) - 1
	else:
		hunger = true
		st["troops"] = maxi(0, int(st["troops"]) - 8)
		st["morale"] = maxi(0, int(st["morale"]) - 6)
	st["travel"] = {"hunger": hunger}
	var kind := str(n["kind"])
	if kind == "market":
		var pool: Array = []
		for r: Dictionary in relics():
			if not has_relic(st, str(r["id"])):
				pool.append(str(r["id"]))
		for a in range(pool.size() - 1, 0, -1):
			var j := rnd(st, a + 1)
			var tmp: Variant = pool[a]
			pool[a] = pool[j]
			pool[j] = tmp
		var offers: Array = pool.slice(0, 3)
		var sold: Array = []
		for k in offers.size():
			sold.append(false)
		n["offers"] = offers
		n["sold"] = sold
		n["recruits"] = 0
	st["cur"] = n
	st["phase"] = "battle" if kind == "boss" else kind
	if kind == "boss":
		n["kind"] = "boss"


static func _gain(st: Dictionary, d: Dictionary, key: String, v: int, lo: int, hi: int) -> void:
	var before := int(st[key])
	st[key] = clampi(before + v, lo, hi)
	d[key] = int(d.get(key, 0)) + (int(st[key]) - before)


static func grant_relic(st: Dictionary, id: String, d: Dictionary) -> bool:
	if id == "" or has_relic(st, id):
		return false
	(st["relics"] as Array).append(id)
	if id == "hich":
		_gain(st, d, "morale", 12, 0, MORALE_MAX)
	elif id == "banh":
		_gain(st, d, "food", 4, 0, FOOD_MAX)
	return true


static func _apply(st: Dictionary, fx: Dictionary, in_event: bool) -> Dictionary:
	var d := {}
	for k: String in fx:
		var v := int(fx[k])
		match k:
			"food":
				_gain(st, d, "food", v, 0, FOOD_MAX)
			"morale":
				_gain(st, d, "morale", v, 0, MORALE_MAX)
			"troops":
				if in_event and v < 0 and has_relic(st, "boat"):
					v = mini(0, v + 4)
				_gain(st, d, "troops", v, 0, TROOPS_MAX)
			"edge":
				st["edge"] = int(st["edge"]) + v
				d["edge"] = v
			"relic":
				var pool: Array = []
				for r: Dictionary in relics():
					if not has_relic(st, str(r["id"])):
						pool.append(str(r["id"]))
				if pool.is_empty():
					_gain(st, d, "food", 3, 0, FOOD_MAX)
				else:
					var id: String = pool[rnd(st, pool.size())]
					grant_relic(st, id, d)
					d["relic"] = id
	return d


static func _event(st: Dictionary, opt: Dictionary) -> void:
	var rep := {"kind": "event", "event": str((st["cur"] as Dictionary)["event"]), "ok": true, "risk": false}
	if opt.has("risk"):
		var r: Dictionary = opt["risk"]
		var ok := rnd(st, 100) < int(r["p"])
		rep["risk"] = true
		rep["ok"] = ok
		rep["fx"] = _apply(st, r["ok"] if ok else r["bad"], true)
	else:
		rep["fx"] = _apply(st, opt.get("fx", {}), true)
	st["events"] = int(st["events"]) + 1
	st["report"] = rep
	_advance(st)


static func _rest(st: Dictionary, i: int) -> void:
	var fx := {}
	if i == 0:
		fx = {"morale": 20, "troops": 6}
	else:
		fx = {"morale": 5, "edge": 4}
	if has_relic(st, "banh"):
		fx["food"] = 2
	if has_relic(st, "thuocnam"):
		fx["troops"] = int(fx.get("troops", 0)) + 8
	st["report"] = {"kind": "rest", "drill": i == 1, "fx": _apply(st, fx, false)}
	_advance(st)


static func _market(st: Dictionary, o: Dictionary) -> bool:
	var cur: Dictionary = st["cur"]
	var t := str(o["type"])
	if t == "leave":
		st["report"] = {"kind": "market", "fx": {}}
		_advance(st)
		return true
	if not bool(o.get("ok", false)):
		return false
	var d := {}
	_gain(st, d, "food", -int(o["price"]), 0, FOOD_MAX)
	if t == "relic":
		cur["sold"][int(o["slot"])] = true
		grant_relic(st, str(o["id"]), d)
		d["relic"] = str(o["id"])
	else:
		cur["recruits"] = int(cur["recruits"]) + 1
		_gain(st, d, "troops", int(o["troops"]), 0, TROOPS_MAX)
	st["report"] = {"kind": "buy", "fx": d}
	return true   # stays in the market


static func _battle(st: Dictionary, tactic: int) -> void:
	var cur: Dictionary = st["cur"]
	var boss := str(cur["kind"]) == "boss"
	var mb := my_base(st, tactic)
	var foe := foe_base(st, boss, int(cur.get("adj", 0)))
	var da := 1 + rnd(st, 6)
	var db := 1 + rnd(st, 6)
	var me: float = float(mb["total"]) + da
	var them := foe + db
	var margin := me - them
	var win := margin >= 0.0
	var d := {}
	var loss: int
	if win:
		loss = clampi(int(round(7.0 - margin * 0.6)), 2, 9)
	else:
		loss = clampi(int(round(12.0 + (-margin) * 1.5)), 10, 26)
	var f := 1.0
	if tactic == 0:
		f *= 0.7
	if has_relic(st, "khien"):
		f *= 0.7
	loss = maxi(1, int(round(float(loss) * f)))
	_gain(st, d, "troops", -loss, 0, TROOPS_MAX)
	if tactic == 1:
		_gain(st, d, "food", -SIEGE_FOOD, 0, FOOD_MAX)
	if win:
		_gain(st, d, "morale", 4 + (4 if has_relic(st, "drum") else 0), 0, MORALE_MAX)
		_gain(st, d, "food", 1 + rnd(st, 2), 0, FOOD_MAX)
		_gain(st, d, "troops", 3, 0, TROOPS_MAX)
	else:
		_gain(st, d, "morale", -5 if has_relic(st, "hich") else -10, 0, MORALE_MAX)
	st["edge"] = 0
	st["battles"] = int(st["battles"]) + 1
	if win:
		st["wins"] = int(st["wins"]) + 1
	st["report"] = {"kind": "boss" if boss else "battle", "win": win, "tactic": tactic, "match": mb["match"],
		"dice": [da, db], "me": me, "foe": them, "fx": d}
	if boss:
		st["finished"] = true
		st["won"] = win
		st["end"] = "win" if win else "beaten"
		st["nodes"] = int(st["nodes"]) + (1 if win else 0)
		st["phase"] = "end"
		return
	_advance(st)


static func _advance(st: Dictionary) -> void:
	st["nodes"] = int(st["nodes"]) + 1
	st["layer"] = int(st["layer"]) + 1
	st["cur"] = {}
	st["phase"] = "map"


static func _check(st: Dictionary) -> void:
	if bool(st["finished"]):
		return
	if int(st["troops"]) <= 0 or int(st["morale"]) <= 0:
		st["finished"] = true
		st["won"] = false
		st["end"] = "dispersed"
		st["phase"] = "end"


# ---- scoring ---------------------------------------------------------------------------------------

static func score(st: Dictionary) -> int:
	var s := int(st["nodes"]) * 60 + int(st["wins"]) * 80 + int(st["troops"]) * 3 + int(st["morale"]) * 2
	s += int(st["food"]) * 4 + (st["relics"] as Array).size() * 40
	if bool(st["won"]):
		s += 600
	if not bool(st["easy"]):
		s = int(round(s * 1.25))
	return s


static func stars(st: Dictionary) -> int:
	if not bool(st["won"]):
		return 0
	var n := 1
	if int(st["troops"]) >= 60:
		n += 1
	if int(st["morale"]) >= 60:
		n += 1
	return n


static func xp(st: Dictionary) -> int:
	return score(st) / 10 + (30 if bool(st["won"]) else 0)


# ---- saving progress -------------------------------------------------------------------------------

static func _arr(sv: Object, key: String) -> Array:
	var v: Variant = sv.call("get_v", key, [])
	return (v as Array).duplicate() if v is Array else []


static func unlocked_routes(sv: Object) -> Array:
	var wins := int(sv.call("get_v", "march_wins", 0))
	var out: Array = []
	for r: Dictionary in routes():
		if wins >= int(r.get("need_wins", 0)):
			out.append(str(r["id"]))
	return out


## Writes a finished run into the save (any object with get_v / set_v). Returns what is new for the result screen.
static func record(sv: Object, st: Dictionary) -> Dictionary:
	var sc := score(st)
	var best := int(sv.call("get_v", "march_best", 0))
	var res := {"score": sc, "stars": stars(st), "xp": xp(st), "new_best": sc > best, "badges": [], "routes": []}
	var before := unlocked_routes(sv)
	sv.call("set_v", "march_runs", int(sv.call("get_v", "march_runs", 0)) + 1)
	if sc > best:
		sv.call("set_v", "march_best", sc)
	sv.call("set_v", "march_xp", int(sv.call("get_v", "march_xp", 0)) + int(res["xp"]))
	if int(res["stars"]) > int(sv.call("get_v", "march_stars", 0)):
		sv.call("set_v", "march_stars", res["stars"])
	var won_routes := _arr(sv, "march_won_routes")
	if bool(st["won"]):
		sv.call("set_v", "march_wins", int(sv.call("get_v", "march_wins", 0)) + 1)
		if not won_routes.has(str(st["route"])):
			won_routes.append(str(st["route"]))
			sv.call("set_v", "march_won_routes", won_routes)
	var have := _arr(sv, "march_badges")
	var wins := int(sv.call("get_v", "march_wins", 0))
	var earned: Array = ["first_run"]
	if bool(st["won"]):
		earned.append("first_win")
		if not bool(st["easy"]):
			earned.append("normal_win")
		if int(res["stars"]) >= 3:
			earned.append("three_stars")
	if wins >= 3:
		earned.append("wins3")
	if (st["relics"] as Array).size() >= 3:
		earned.append("relics3")
	if won_routes.size() >= routes().size():
		earned.append("all_routes")
	for b: String in earned:
		if not have.has(b):
			have.append(b)
			(res["badges"] as Array).append(b)
	sv.call("set_v", "march_badges", have)
	for r: String in unlocked_routes(sv):
		if not before.has(r):
			(res["routes"] as Array).append(r)
	return res


# ---- bots (used by tests; also handy for an "auto" demo) ---------------------------------------------

static func _ev_value(o: Dictionary) -> float:
	var fx: Dictionary = o.get("fx", {})
	if o.has("risk"):
		var r: Dictionary = o["risk"]
		var p := float(r["p"]) / 100.0
		return p * _fx_value(r["ok"]) + (1.0 - p) * _fx_value(r["bad"])
	return _fx_value(fx)


static func _fx_value(fx: Dictionary) -> float:
	return float(fx.get("food", 0)) * 1.0 + float(fx.get("morale", 0)) * 0.25 + float(fx.get("troops", 0)) * 0.5 \
		+ float(fx.get("edge", 0)) * 0.9 + float(fx.get("relic", 0)) * 5.0


const BUY_ORDER: Array[String] = ["binhthu", "flag", "khien", "drum", "coc", "nothan", "voi", "thuocnam", "hich", "banh", "boat", "thedong"]


## Which option index a bot takes. smart = reads the odds and the needs; otherwise uniformly random.
static func bot_choice(st: Dictionary, smart: bool, rng: RandomNumberGenerator) -> int:
	var opts := options(st)
	if not smart:
		return rng.randi_range(0, opts.size() - 1)
	match str(st["phase"]):
		"map":
			var best := 0
			var bv := -1000.0
			for i in opts.size():
				var k := str(opts[i]["kind"])
				var v := 0.0
				var need := maxf(0.0, (100.0 - float(st["troops"])) / 12.0) + maxf(0.0, (70.0 - float(st["morale"])) / 12.0)
				match k:
					"rest":
						v = 1.0 + need
					"market":
						v = 3.0 if int(st["food"]) >= 9 else -1.0
					"event":
						v = 2.5 + (2.0 if int(st["food"]) < 6 else 0.0)
					"battle":
						v = 2.0
					"boss":
						v = 0.0
				if v > bv:
					bv = v
					best = i
			return best
		"battle":
			var best_t := 0
			var bp := -1.0
			for i in opts.size():
				var p: float = float(opts[i]["chance"]) - (0.03 if int(opts[i]["food"]) > 0 and int(st["food"]) < 6 else 0.0)
				if p > bp:
					bp = p
					best_t = i
			return best_t
		"event":
			var best_o := 0
			var bv2 := -1000.0
			for i in opts.size():
				var v2 := _ev_value(opts[i])
				if v2 > bv2:
					bv2 = v2
					best_o = i
			return best_o
		"rest":
			return 0 if (int(st["morale"]) < 75 or int(st["troops"]) < 95) else 1
		"market":
			var leave := opts.size() - 1
			var pick := -1
			var rank := 99
			for i in opts.size():
				var o: Dictionary = opts[i]
				if str(o["type"]) == "relic" and bool(o["ok"]) and int(st["food"]) - int(o["price"]) >= 4:
					var r := BUY_ORDER.find(str(o["id"]))
					if r < rank:
						rank = r
						pick = i
			if pick >= 0:
				return pick
			for i in opts.size():
				if str(opts[i]["type"]) == "recruit" and bool(opts[i]["ok"]) and int(st["troops"]) < 85 and int(st["food"]) - RECRUIT_COST >= 4:
					return i
			return leave
	return 0


static func play_bot(seed_value: int, route_id: String, easy: bool, smart: bool) -> Dictionary:
	var st := new_run(seed_value, route_id, easy)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var guard := 0
	while not bool(st["finished"]) and guard < 200:
		act(st, bot_choice(st, smart, rng))
		guard += 1
	return st
