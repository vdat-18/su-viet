extends RefCounted
## "Thuong cang" (trading ports) core. Pure and deterministic: seeded integer RNG, no nodes, no Save access.
##   const TL := preload("res://src/core/trade_logic.gd")
##   var s := TL.new_game(0, 1234)            # era index, seed
##   TL.buy(s, "beads", 5); TL.sail(s, 1); TL.sell(s, "beads", 5); TL.wait_month(s); TL.finish(s)
## Data: src/data/trade_ports.json (4 eras, ports, goods, events, port cards; AI draft). ALL prices, fees,
## capacities and risk percentages are game numbers, not history.
##
## Rules:
##  - One turn = one month. The era has a fixed number of turns; the goal is a profit (gold at the end minus
##    gold at the start) of at least the era target. At finish() unsold cargo is sold at the current port.
##  - Price of a good at a port = base x season x (1 + drift) x event. Drift is noise that fades 45% a month;
##    buying pushes the local price up, selling pushes it down (market depth), so shuttling in one port loses.
##  - Sailing: every route has a length in months. "Sea" routes need the monsoon: the north-east monsoon
##    (Nov-Feb) blows toward the south-west, the south-west monsoon (Jun-Sep) toward the north-east,
##    Mar/Apr/May/Oct are calm. A sea route against the wind cannot be started; a coastal/river route
##    against the wind takes one more month. Steamships (last era) ignore the wind but burn coal (fuel fee).
##  - Risk per voyage: storm (more likely in the storm months) and pirates (sea routes). Insurance refunds
##    70% of the purchase cost of lost cargo (premium = a % of the cargo cost). An escort stops pirates.
##  - Each month at sea or in port costs the crew upkeep; each arrival pays the port fee; each sale pays
##    the port tax. Assist mode halves storm and pirate chances.

const PATH := "res://src/data/trade_ports.json"
const INSURED_REFUND := 70
const SEA_TAX_NONE := 0
const MONTH_NE: Array[int] = [11, 12, 1, 2]
const MONTH_SW: Array[int] = [6, 7, 8, 9]
const DEPTH := 10          # per mille price change per unit traded
const DECAY := 45          # percent of the drift that fades each month
const NOISE := 70          # drift noise, per mille either way

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func eras() -> Array:
	return data().get("eras", [])


static func era_count() -> int:
	return eras().size()


static func era(i: int) -> Dictionary:
	return eras()[i]


static func good_names() -> Dictionary:
	return data().get("goods", {})


# ---- RNG -----------------------------------------------------------------------------------------

static func rnd(s: Dictionary, n: int) -> int:
	var r := (int(s["rng"]) * 1103515245 + 12345) & 0x7fffffff
	s["rng"] = r
	return (r >> 8) % maxi(n, 1)


# ---- setup ---------------------------------------------------------------------------------------

static func port_index(e: Dictionary, id: String) -> int:
	var ps: Array = e["ports"]
	for i in ps.size():
		if str(ps[i]["id"]) == id:
			return i
	return -1


static func new_game(ei: int, seed_v: int = -1, assist: bool = false) -> Dictionary:
	var e: Dictionary = era(ei)
	var sd := int(e.get("seed", 1)) if seed_v < 0 else seed_v
	var s := {
		"era": ei, "rng": (sd * 7919 + 13) & 0x7fffffff, "seed": sd, "assist": assist,
		"turn": 0, "month": int(e["start_month"]), "gold": int(e["gold"]), "start_gold": int(e["gold"]),
		"at": 0, "cargo": {}, "paid": {}, "drift": {}, "seen": {}, "insured": false, "escort": false,
		"finished": false, "won": false, "log": [], "last": [], "trips": 0, "lost_total": 0,
	}
	for gd in e["goods"]:
		s["cargo"][str(gd["id"])] = 0
		s["paid"][str(gd["id"])] = 0
	for p in (e["ports"] as Array).size():
		for gd in e["goods"]:
			s["drift"][_k(p, str(gd["id"]))] = 0
	for p in (e["ports"] as Array).size():
		s["seen"][p] = {}
		for gd in e["goods"]:
			s["seen"][p][str(gd["id"])] = price(s, p, str(gd["id"]))
	return s


static func _k(p: int, g: String) -> String:
	return "%d|%s" % [p, g]


static func _e(s: Dictionary) -> Dictionary:
	return era(int(s["era"]))


static func goods_ids(e: Dictionary) -> Array:
	var out: Array = []
	for gd in e["goods"]:
		out.append(str(gd["id"]))
	return out


static func _gd(e: Dictionary, g: String) -> Dictionary:
	for gd in e["goods"]:
		if str(gd["id"]) == g:
			return gd
	return {}


# ---- prices --------------------------------------------------------------------------------------

static func season_pct(gd: Dictionary, month: int) -> int:
	if has_month(gd.get("cheap", []), month):
		return 88
	if has_month(gd.get("dear", []), month):
		return 114
	return 100


## JSON numbers are floats, so Array.has(int) would miss: compare as ints.
static func has_month(a: Variant, month: int) -> bool:
	for v in (a as Array):
		if int(v) == month:
			return true
	return false


static func event_pct(s: Dictionary, p: int, g: String) -> int:
	var e := _e(s)
	var pid := str((e["ports"] as Array)[p]["id"])
	var pct := 100
	for ev in e.get("events", []):
		var t0 := int(ev["turn"])
		if int(s["turn"]) >= t0 and int(s["turn"]) < t0 + int(ev["dur"]) and str(ev["port"]) == pid and str(ev["good"]) == g:
			pct = pct * int(ev["pct"]) / 100
	return pct


static func price(s: Dictionary, p: int, g: String) -> int:
	var e := _e(s)
	var gd := _gd(e, g)
	var base := int((gd["base"] as Array)[p])
	var v: int = base * season_pct(gd, int(s["month"])) * (1000 + int(s["drift"][_k(p, g)])) * event_pct(s, p, g)
	return maxi(1, int(round(float(v) / 10000000.0)))


static func tax_of(s: Dictionary, p: int) -> int:
	return int((_e(s)["ports"] as Array)[p]["tax"])


## Money received for selling q units here now (after port tax).
static func sale_value(s: Dictionary, p: int, g: String, q: int) -> int:
	return price(s, p, g) * q * (100 - tax_of(s, p)) / 100


static func cargo_count(s: Dictionary) -> int:
	var n := 0
	for g in s["cargo"]:
		n += int(s["cargo"][g])
	return n


static func capacity(s: Dictionary) -> int:
	return int(_e(s)["cap"])


static func free_space(s: Dictionary) -> int:
	return capacity(s) - cargo_count(s)


static func cargo_cost(s: Dictionary) -> int:
	var n := 0
	for g in s["paid"]:
		n += int(s["paid"][g])
	return n


# ---- wind and routes -----------------------------------------------------------------------------

static func wind_of(month: int) -> String:
	if MONTH_NE.has(month):
		return "ne"
	if MONTH_SW.has(month):
		return "sw"
	return "calm"


## Route Dictionary between port indices a and b (either order), or {}.
static func route(s: Dictionary, a: int, b: int) -> Dictionary:
	var e := _e(s)
	var ps: Array = e["ports"]
	var ia := str(ps[a]["id"])
	var ib := str(ps[b]["id"])
	for r in e["routes"]:
		if (str(r["a"]) == ia and str(r["b"]) == ib) or (str(r["a"]) == ib and str(r["b"]) == ia):
			return r
	return {}


## +1 with the wind, -1 against it, 0 calm / no wind effect.
static func wind_effect(s: Dictionary, a: int, b: int) -> int:
	var e := _e(s)
	if bool(e.get("steam", false)):
		return 0
	var w := wind_of(int(s["month"]))
	if w == "calm":
		return 0
	var ps: Array = e["ports"]
	var dx := float(ps[b]["x"]) - float(ps[a]["x"])
	var dy := float(ps[b]["y"]) - float(ps[a]["y"])
	# NE monsoon pushes toward the south-west (screen: -x, +y); SW monsoon toward the north-east.
	var dot := (-dx + dy) if w == "ne" else (dx - dy)
	if absf(dot) < 4.0:
		return 0
	return 1 if dot > 0.0 else -1


## Months the voyage would take now, or 0 when it cannot start (no route, or sea route against the wind).
static func voyage_months(s: Dictionary, a: int, b: int) -> int:
	var r := route(s, a, b)
	if r.is_empty():
		return 0
	var m := int(r["months"])
	var we := wind_effect(s, a, b)
	if we < 0:
		if bool(r.get("sea", false)):
			return 0
		m += 1
	return m


## "" when allowed, else: done, same, noroute, wind, late, escort (cannot pay).
static func can_sail(s: Dictionary, to: int) -> String:
	if bool(s["finished"]):
		return "done"
	var a := int(s["at"])
	if to == a:
		return "same"
	if route(s, a, to).is_empty():
		return "noroute"
	var m := voyage_months(s, a, to)
	if m == 0:
		return "wind"
	if int(s["turn"]) + m > int(_e(s)["turns"]):
		return "late"
	if int(s["gold"]) < sail_cost(s, to):
		return "gold"
	return ""


static func risk_storm(s: Dictionary, a: int, b: int) -> int:
	var r := route(s, a, b)
	var v := int(r.get("storm", 0))
	if has_month(_e(s)["storm_months"], int(s["month"])):
		v *= 2
	if bool(s["assist"]):
		v /= 2
	return v


static func risk_pirate(s: Dictionary, a: int, b: int) -> int:
	var v := int(route(s, a, b).get("pirates", 0))
	if bool(s["assist"]):
		v /= 2
	return v


static func premium(s: Dictionary) -> int:
	return cargo_cost(s) * int(_e(s)["ins_rate"]) / 100


## Gold the departure costs right now: fuel + escort (if chosen) + insurance premium (if chosen).
static func sail_cost(s: Dictionary, to: int) -> int:
	var r := route(s, int(s["at"]), to)
	if r.is_empty():
		return 0
	var c := 0
	if bool(_e(s).get("steam", false)):
		c += int(r.get("fuel", 0))
	if bool(s["escort"]):
		c += int(r.get("escort_fee", 0))
	if bool(s["insured"]):
		c += premium(s)
	return c


# ---- trading -------------------------------------------------------------------------------------

## "" when buying q units is allowed, else: done, q, space, gold, goods.
static func can_buy(s: Dictionary, g: String, q: int) -> String:
	if bool(s["finished"]):
		return "done"
	if q <= 0:
		return "q"
	if not s["cargo"].has(g):
		return "goods"
	if q > free_space(s):
		return "space"
	if price(s, int(s["at"]), g) * q > int(s["gold"]):
		return "gold"
	return ""


static func max_buy(s: Dictionary, g: String) -> int:
	var p := price(s, int(s["at"]), g)
	return maxi(0, mini(free_space(s), int(s["gold"]) / maxi(p, 1)))


static func _bump(s: Dictionary, p: int, g: String, d: int) -> void:
	var k := _k(p, g)
	s["drift"][k] = clampi(int(s["drift"][k]) + d, -500, 600)
	s["seen"][p][g] = price(s, p, g)


static func buy(s: Dictionary, g: String, q: int) -> bool:
	if can_buy(s, g, q) != "":
		return false
	var p := int(s["at"])
	s["gold"] = int(s["gold"]) - price(s, p, g) * q
	s["cargo"][g] = int(s["cargo"][g]) + q
	s["paid"][g] = int(s["paid"][g]) + price(s, p, g) * q
	_bump(s, p, g, q * DEPTH)
	return true


static func can_sell(s: Dictionary, g: String, q: int) -> String:
	if bool(s["finished"]):
		return "done"
	if q <= 0:
		return "q"
	if not s["cargo"].has(g) or int(s["cargo"][g]) < q:
		return "hold"
	return ""


static func sell(s: Dictionary, g: String, q: int) -> bool:
	if can_sell(s, g, q) != "":
		return false
	var p := int(s["at"])
	var held := int(s["cargo"][g])
	var cost_part := int(s["paid"][g]) * q / held
	s["gold"] = int(s["gold"]) + sale_value(s, p, g, q)
	s["cargo"][g] = held - q
	s["paid"][g] = int(s["paid"][g]) - cost_part
	if int(s["cargo"][g]) == 0:
		s["paid"][g] = 0
	_bump(s, p, g, -q * DEPTH)
	return true


static func sell_all(s: Dictionary) -> int:
	var before := int(s["gold"])
	for g in s["cargo"].keys():
		if int(s["cargo"][g]) > 0:
			sell(s, str(g), int(s["cargo"][g]))
	return int(s["gold"]) - before


static func set_insure(s: Dictionary, on: bool) -> void:
	s["insured"] = on


static func set_escort(s: Dictionary, on: bool) -> void:
	s["escort"] = on


# ---- time ----------------------------------------------------------------------------------------

static func _tick(s: Dictionary) -> void:
	var e := _e(s)
	s["turn"] = int(s["turn"]) + 1
	s["month"] = int(s["month"]) % 12 + 1
	s["gold"] = maxi(0, int(s["gold"]) - int(e["upkeep"]))
	for p in (e["ports"] as Array).size():
		for g in goods_ids(e):
			var k := _k(p, g)
			var d := int(s["drift"][k]) * DECAY / 100
			d += rnd(s, 2 * NOISE + 1) - NOISE
			s["drift"][k] = d


## Events that start exactly at the current turn (for the log / UI).
static func events_now(s: Dictionary) -> Array:
	var out: Array = []
	for ev in _e(s).get("events", []):
		if int(ev["turn"]) == int(s["turn"]):
			out.append(ev)
	return out


static func wait_month(s: Dictionary) -> bool:
	if bool(s["finished"]) or int(s["turn"]) >= int(_e(s)["turns"]):
		return false
	_tick(s)
	_refresh_here(s)
	s["last"] = [{"type": "wait"}]
	return true


static func _refresh_here(s: Dictionary) -> void:
	var p := int(s["at"])
	for g in goods_ids(_e(s)):
		s["seen"][p][g] = price(s, p, g)


## Sail to port `to`. Returns {ok, reason, months, events:[...], lost:{good:qty}, refund, cost}.
static func sail(s: Dictionary, to: int) -> Dictionary:
	var why := can_sail(s, to)
	if why != "":
		return {"ok": false, "reason": why}
	var a := int(s["at"])
	var e := _e(s)
	var months := voyage_months(s, a, to)
	var cost := sail_cost(s, to)
	var was_ins := bool(s["insured"])
	var was_esc := bool(s["escort"])
	s["gold"] = int(s["gold"]) - cost
	var storm_p := risk_storm(s, a, to)
	var pirate_p := risk_pirate(s, a, to)
	var r1 := rnd(s, 100)
	var r2 := rnd(s, 100)
	var r3 := rnd(s, 100)
	var r4 := rnd(s, 100)
	var events: Array = []
	var lost := {}
	var lost_paid := 0
	if r1 < storm_p:
		var frac := 20 + r3 * 30 / 100            # 20..49 percent
		events.append({"type": "storm", "pct": frac})
		for g in s["cargo"].keys():
			var q := int(s["cargo"][g]) * frac / 100
			if q > 0:
				lost[g] = int(lost.get(g, 0)) + q
	if r2 < pirate_p and not was_esc:
		var frac2 := 40 + r4 * 30 / 100           # 40..69 percent
		events.append({"type": "pirates", "pct": frac2})
		for g in s["cargo"].keys():
			var q2 := (int(s["cargo"][g]) - int(lost.get(g, 0))) * frac2 / 100
			if q2 > 0:
				lost[g] = int(lost.get(g, 0)) + q2
	elif r2 < pirate_p and was_esc:
		events.append({"type": "escort", "pct": 0})
	for g in lost:
		var held := int(s["cargo"][g])
		var part := int(s["paid"][g]) * int(lost[g]) / maxi(held, 1)
		lost_paid += part
		s["cargo"][g] = held - int(lost[g])
		s["paid"][g] = int(s["paid"][g]) - part
		if int(s["cargo"][g]) == 0:
			s["paid"][g] = 0
	var refund := 0
	if was_ins and lost_paid > 0:
		refund = lost_paid * INSURED_REFUND / 100
		s["gold"] = int(s["gold"]) + refund
	s["lost_total"] = int(s["lost_total"]) + lost_paid
	s["insured"] = false
	s["escort"] = false
	for i in months:
		_tick(s)
	s["at"] = to
	var fee := mini(int(s["gold"]), int((e["ports"] as Array)[to]["fee"]))
	s["gold"] = int(s["gold"]) - fee
	_refresh_here(s)
	s["trips"] = int(s["trips"]) + 1
	var rep := {"ok": true, "reason": "", "months": months, "events": events, "lost": lost, "lost_paid": lost_paid,
		"refund": refund, "cost": cost, "fee": fee, "to": to, "from": a}
	s["last"] = events.duplicate()
	(s["log"] as Array).append(rep)
	return rep


## End the run: unsold cargo is sold here. Returns the profit.
static func finish(s: Dictionary) -> int:
	if not bool(s["finished"]):
		sell_all(s)
		s["finished"] = true
		s["won"] = profit(s) >= int(_e(s)["target"])
	return profit(s)


static func profit(s: Dictionary) -> int:
	return int(s["gold"]) - int(s["start_gold"])


static func target(s: Dictionary) -> int:
	return int(_e(s)["target"])


static func turns_left(s: Dictionary) -> int:
	return int(_e(s)["turns"]) - int(s["turn"])


# ---- advisor / greedy plan -----------------------------------------------------------------------

## Best next trip judged from the prices the player has seen. Returns {to, good, units, est, months}
## or {} when nothing is worth the trip. Assumes the hold is empty (sell first).
static func plan_move(s: Dictionary) -> Dictionary:
	var e := _e(s)
	var here := int(s["at"])
	var best := {}
	var best_rate := 0.0
	var ps: Array = e["ports"]
	for to in ps.size():
		if can_sail(s, to) != "" and can_sail(s, to) != "gold":
			continue
		var m := voyage_months(s, here, to)
		if m == 0:
			continue
		var r := route(s, here, to)
		var fixed := int(ps[to]["fee"]) + int(e["upkeep"]) * m + (int(r.get("fuel", 0)) if bool(e.get("steam", false)) else 0)
		for g in goods_ids(e):
			var pb := price(s, here, g)
			var ps_to := int(s["seen"][to][g])
			var unit := ps_to * (100 - int(ps[to]["tax"])) / 100 - pb
			if unit <= 0:
				continue
			var q := mini(free_space(s), int(s["gold"]) / maxi(pb, 1))
			if q <= 0:
				continue
			# the local price rises while buying: assume half the depth on average
			var est := unit * q - fixed - q * q * pb * DEPTH / 2000
			var rate := float(est) / float(m)
			if est > 0 and rate > best_rate:
				best_rate = rate
				best = {"to": to, "good": g, "units": q, "est": est, "months": m}
	return best


## Whole-turn step of the greedy bot: sell everything, then buy the planned good and sail, else wait.
## Returns "sail", "wait" or "end".
static func greedy_step(s: Dictionary) -> String:
	if bool(s["finished"]):
		return "end"
	sell_all(s)
	var mv := plan_move(s)
	if mv.is_empty():
		if turns_left(s) <= 0:
			return "end"
		wait_month(s)
		return "wait"
	var q := mini(int(mv["units"]), max_buy(s, str(mv["good"])))
	buy(s, str(mv["good"]), q)
	var rep := sail(s, int(mv["to"]))
	if not bool(rep["ok"]):
		sell_all(s)
		wait_month(s)
		return "wait"
	return "sail"


static func run_greedy(ei: int, seed_v: int = -1) -> Dictionary:
	var s := new_game(ei, seed_v)
	var guard := 0
	while turns_left(s) > 0 and guard < 200:
		guard += 1
		greedy_step(s)
	finish(s)
	return s


## Random-walk bot: random legal destination, random goods; fully seeded by its own seed.
static func run_random(ei: int, game_seed: int, bot_seed: int) -> Dictionary:
	var s := new_game(ei, game_seed)
	var b := {"rng": (bot_seed * 31 + 7) & 0x7fffffff}
	var guard := 0
	var ids := goods_ids(_e(s))
	while turns_left(s) > 0 and guard < 200:
		guard += 1
		sell_all(s)
		var opts: Array = []
		for to in (_e(s)["ports"] as Array).size():
			if can_sail(s, to) == "":
				opts.append(to)
		if opts.is_empty() or rnd(b, 5) == 0:
			wait_month(s)
			continue
		var g: String = ids[rnd(b, ids.size())]
		var q := rnd(b, max_buy(s, g) + 1)
		buy(s, g, q)
		sail(s, int(opts[rnd(b, opts.size())]))
	finish(s)
	return s
