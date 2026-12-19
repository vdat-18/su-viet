extends RefCounted
## "Goi banh chung" (wrapping banh chung) core. Pure and deterministic given the seed: no nodes, no Save access.
##   const BC := preload("res://src/core/banh_chung_logic.gd")
##   var s := BC.new_game(0, false, 1234)       # level index, easy, seed
##   BC.pick(s, i) / BC.leaf_tap(s, slot) / BC.fill_choose(s, "nep") / BC.meter_stop(s)
##   BC.wrap_set(s, v) / BC.wrap_tie(s) / BC.add_wood(s) / BC.add_water(s)
##   BC.step(s)                                  # one tick (the screen calls it 10 times a second, only while a meter or the fire runs)
## Data: src/data/banh_chung.json (AI draft, needs a teacher's review). The Lang Lieu story is a LEGEND.
##
## One cake = stages: pick (5 right things from a pile) -> leaf (lay 4 leaves in order) -> fill (5 layers: rice, beans, pork,
## beans, rice; choose the right one, stop the meter in the zone) -> wrap (drag the bar, tie twice) -> fire (keep the fire in the
## band and the pot topped up) -> press (stop the meter). "many" levels: 3 customers, each cake is fill -> wrap(1 tie) -> fire,
## all inside a time limit; the meat layer follows the customer's request.
## Score 0..100 = accuracy of every step; "squareness" = leaf + fill + wrap + press part. Stars: 1 won, 2 >= 70, 3 >= 88.
## Save keys (used by the screen): banhchung_best {"<n|e>_<id>": score}, banhchung_stars {same keys: 0-3}, banhchung_easy (bool).

const PATH := "res://src/data/banh_chung.json"
const M := 20                  ## meter positions 0..M
const LAYERS := ["nep", "dau", "thit", "dau", "nep"]
const NEED := 5
const LEAF_SLOTS := 4
const FIRE_MAX := 1000
const WOOD := 200
const WATER_ADD := 400
const WATER_COOL := 60
const WATER_MAX := 1000
const WATER_MIN := 150
const GUST_LEN := 15
const GUST_EXTRA := 8
const MAX_TICKS := 20000
const FULL_PLAN := ["pick", "leaf", "fill", "wrap", "fire", "press"]
const MANY_PLAN := ["fill", "wrap", "fire"]
const WIN_SCORE := 40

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


static func items() -> Array:
	return data().get("items", [])


static func item_name(id: String) -> Dictionary:
	for it: Dictionary in items():
		if str(it["id"]) == id:
			return it["name"]
	return {"vi": id, "en": id}


static func customers() -> Array:
	return data().get("customers", [])


static func customer(id: String) -> Dictionary:
	for c: Dictionary in customers():
		if str(c["id"]) == id:
			return c
	return {}


static func facts(i: int) -> Array:
	var lv: Array = levels()
	return (lv[i].get("facts", []) if i >= 0 and i < lv.size() else [])


## Tiny deterministic generator kept inside the state (no RandomNumberGenerator needed in the rules).
static func _rnd(s: Dictionary, n: int) -> int:
	s["rs"] = (int(s["rs"]) * 1103515245 + 12345) & 0x7fffffff
	return (int(s["rs"]) >> 8) % maxi(1, n)


# ---- new game -------------------------------------------------------------------------------------

static func new_game(li: int, easy: bool = false, seed_value: int = 1) -> Dictionary:
	var lv: Dictionary = levels()[clampi(li, 0, level_count() - 1)]
	var many := str(lv.get("mode", "single")) == "many"
	var d_ticks := int(lv["D"])
	var decay := int(lv["decay"])
	var lo := int(lv["lo"])
	var hi := int(lv["hi"])
	if easy:
		d_ticks = d_ticks * 3 / 4
		decay = maxi(2, decay - 1)
		lo -= 50
		hi += 50
	var s := {
		"li": li, "id": str(lv["id"]), "easy": easy, "many": many, "t": 0,
		"rs": (seed_value * 7919 + 13) & 0x7fffffff,
		"finished": false, "won": false, "why": "", "score": 0, "sq": 0, "stars": 0,
		"mhw": int(lv["mhw"]) + (1 if easy else 0), "mspeed": 1 if easy else int(lv["mspeed"]),
		"whw": int(lv["whw"]) + (4 if easy else 0), "D": d_ticks, "decay": decay, "lo": lo, "hi": hi,
		"gust_n": 0 if easy else int(lv["gusts"]), "wrong": maxi(2, int(lv["wrong"]) - (2 if easy else 0)),
		"limit": int(lv.get("limit", 0)) * (3 if easy else 2) / 2 if many else 0,
		"cakes_total": 3 if many else 1, "cake": 0, "cake_scores": [], "cake_sq": [], "cake_ok": [],
		"orders": lv.get("orders", []),
	}
	_begin_cake(s)
	return s


static func _begin_cake(s: Dictionary) -> void:
	s["plan"] = (MANY_PLAN if bool(s["many"]) else FULL_PLAN).duplicate()
	s["pi"] = 0
	s["pick_mist"] = 0
	s["leaf_mist"] = 0
	s["fill_mist"] = 0
	s["wrap_retry"] = 0
	s["fill_q"] = []
	s["wq"] = []
	s["press_q"] = 0
	s["good"] = 0
	s["mon"] = false
	s["ask"] = ""
	if bool(s["many"]):
		var cid := str((s["orders"] as Array)[int(s["cake"])])
		s["ask"] = str(customer(cid).get("ask", "mid"))
	_enter(s)


static func stage(s: Dictionary) -> String:
	return str(s["stage"])


static func _enter(s: Dictionary) -> void:
	var st := str((s["plan"] as Array)[int(s["pi"])])
	s["stage"] = st
	s["mon"] = false
	match st:
		"pick":
			_init_pick(s)
		"leaf":
			var nums := [1, 2, 3, 4]
			for i in range(3, 0, -1):
				var j := _rnd(s, i + 1)
				var tmp: int = nums[i]
				nums[i] = nums[j]
				nums[j] = tmp
			s["leaf_nums"] = nums
			s["leaf_done"] = [false, false, false, false]
			s["leaf_next"] = 1
		"fill":
			s["layer"] = 0
			s["fphase"] = "choose"
			s["mc"] = 10
			s["mpos"] = 0
			s["mdir"] = 1
		"wrap":
			s["ties_total"] = 1 if bool(s["many"]) else 2
			s["wval"] = 50
			s["wc"] = 30 + _rnd(s, 41)
		"fire":
			s["fire"] = 0
			s["water"] = WATER_MAX
			s["ft"] = 0
			s["lit"] = false
			s["good"] = 0
			s["cold"] = 0
			s["hot"] = 0
			s["dry"] = 0
			s["fstate"] = "unlit"
			var g: Array = []
			var dd := int(s["D"])
			for k in int(s["gust_n"]):
				g.append(dd * (k + 1) / (int(s["gust_n"]) + 1) - 20 + _rnd(s, 20))
			s["gusts"] = g
		"press":
			_meter_init(s, -1)


static func _init_pick(s: Dictionary) -> void:
	var good: Array = []
	var bad: Array = []
	for i in items().size():
		if bool((items()[i] as Dictionary)["ok"]):
			good.append(i)
		else:
			bad.append(i)
	# shuffle the wrong ones, keep some
	for i in range(bad.size() - 1, 0, -1):
		var j := _rnd(s, i + 1)
		var tmp: int = bad[i]
		bad[i] = bad[j]
		bad[j] = tmp
	var pile: Array = good.duplicate()
	for k in mini(int(s["wrong"]), bad.size()):
		pile.append(bad[k])
	for i in range(pile.size() - 1, 0, -1):
		var j2 := _rnd(s, i + 1)
		var tmp2: int = pile[i]
		pile[i] = pile[j2]
		pile[j2] = tmp2
	s["pile"] = pile
	var flags: Array = []
	flags.resize(pile.size())
	flags.fill(false)
	s["picked"] = flags
	s["got"] = 0
	s["bad_tap"] = -1


## Starts a meter with a random target. layer_ask: for the meat layer of a "many" cake (-1 = none).
static func _meter_init(s: Dictionary, meat_target: int) -> void:
	s["mc"] = meat_target if meat_target >= 0 else 4 + _rnd(s, 13)
	s["mpos"] = _rnd(s, M + 1)
	s["mdir"] = 1
	s["mon"] = true


# ---- picking ---------------------------------------------------------------------------------------

static func pile_item(s: Dictionary, idx: int) -> Dictionary:
	return items()[int((s["pile"] as Array)[idx])]


## "" ok, "wrong" (not part of the cake), "dup" (already taken), "stage".
static func pick(s: Dictionary, idx: int) -> String:
	if bool(s["finished"]) or stage(s) != "pick":
		return "stage"
	var pile: Array = s["pile"]
	if idx < 0 or idx >= pile.size():
		return "stage"
	if bool((s["picked"] as Array)[idx]):
		return "dup"
	if not bool(pile_item(s, idx)["ok"]):
		s["pick_mist"] = int(s["pick_mist"]) + 1
		s["bad_tap"] = idx
		return "wrong"
	(s["picked"] as Array)[idx] = true
	s["got"] = int(s["got"]) + 1
	s["bad_tap"] = -1
	if int(s["got"]) >= NEED:
		_next_stage(s)
	return ""


# ---- laying leaves ---------------------------------------------------------------------------------

## "" ok, "order" (not the next number), "stage".
static func leaf_tap(s: Dictionary, slot: int) -> String:
	if bool(s["finished"]) or stage(s) != "leaf" or slot < 0 or slot >= LEAF_SLOTS:
		return "stage"
	if bool((s["leaf_done"] as Array)[slot]):
		return "dup"
	if int((s["leaf_nums"] as Array)[slot]) != int(s["leaf_next"]):
		s["leaf_mist"] = int(s["leaf_mist"]) + 1
		return "order"
	(s["leaf_done"] as Array)[slot] = true
	s["leaf_next"] = int(s["leaf_next"]) + 1
	if int(s["leaf_next"]) > LEAF_SLOTS:
		_next_stage(s)
	return ""


# ---- filling ---------------------------------------------------------------------------------------

## The ingredient the current layer needs.
static func layer_need(s: Dictionary) -> String:
	return str(LAYERS[int(s["layer"])])


## "" ok (the meter starts), "order" (wrong ingredient for this layer), "busy" (meter already running), "stage".
static func fill_choose(s: Dictionary, ing: String) -> String:
	if bool(s["finished"]) or stage(s) != "fill":
		return "stage"
	if str(s["fphase"]) == "meter":
		return "busy"
	if ing != layer_need(s):
		s["fill_mist"] = int(s["fill_mist"]) + 1
		return "order"
	s["fphase"] = "meter"
	var meat := -1
	if bool(s["many"]) and ing == "thit":
		meat = {"more": 16, "less": 4}.get(str(s["ask"]), 10)
	_meter_init(s, meat)
	return ""


## Quality of a stop at the current meter position: 2 in the zone, 1 close, 0 far.
static func meter_quality(s: Dictionary) -> int:
	var err := absi(int(s["mpos"]) - int(s["mc"]))
	if err <= int(s["mhw"]):
		return 2
	return 1 if err <= int(s["mhw"]) + 2 else 0


## Stops the meter (fill layer or press). Returns the quality 0..2, or -1 when no meter runs.
static func meter_stop(s: Dictionary) -> int:
	if bool(s["finished"]) or not bool(s["mon"]):
		return -1
	var q := meter_quality(s)
	s["mon"] = false
	if stage(s) == "fill":
		(s["fill_q"] as Array).append(q)
		s["layer"] = int(s["layer"]) + 1
		if int(s["layer"]) >= LAYERS.size():
			_next_stage(s)
		else:
			s["fphase"] = "choose"
	elif stage(s) == "press":
		s["press_q"] = q
		_end_cake(s)
	return q


# ---- wrapping --------------------------------------------------------------------------------------

static func wrap_set(s: Dictionary, v: int) -> void:
	if stage(s) == "wrap":
		s["wval"] = clampi(v, 0, 100)


## Ties at the current bar value. "" ok (quality in s["wq"]), "loose" (too little), "tight" (too much), "stage".
static func wrap_tie(s: Dictionary) -> String:
	if bool(s["finished"]) or stage(s) != "wrap":
		return "stage"
	var err := int(s["wval"]) - int(s["wc"])
	var a := absi(err)
	var hw := int(s["whw"])
	if a > hw * 2:
		s["wrap_retry"] = int(s["wrap_retry"]) + 1
		return "loose" if err < 0 else "tight"
	(s["wq"] as Array).append(2 if a <= hw else 1)
	if (s["wq"] as Array).size() >= int(s["ties_total"]):
		_next_stage(s)
	else:
		s["wval"] = 50
		s["wc"] = 30 + _rnd(s, 41)
	return ""


# ---- fire ------------------------------------------------------------------------------------------

static func add_wood(s: Dictionary) -> String:
	if bool(s["finished"]) or stage(s) != "fire":
		return "stage"
	s["fire"] = mini(FIRE_MAX, int(s["fire"]) + WOOD)
	return ""


static func add_water(s: Dictionary) -> String:
	if bool(s["finished"]) or stage(s) != "fire":
		return "stage"
	s["water"] = mini(WATER_MAX, int(s["water"]) + WATER_ADD)
	s["fire"] = maxi(0, int(s["fire"]) - WATER_COOL)
	return ""


static func in_gust(s: Dictionary) -> bool:
	for g: int in s.get("gusts", []):
		if int(s["ft"]) >= g and int(s["ft"]) < g + GUST_LEN:
			return true
	return false


## "unlit", "low", "ok", "high" or "dry" (the fire / pot state shown on the screen).
static func fire_state(s: Dictionary) -> String:
	if not bool(s["lit"]) and int(s["fire"]) < int(s["lo"]):
		return "unlit"
	if int(s["water"]) < WATER_MIN:
		return "dry"
	if int(s["fire"]) < int(s["lo"]):
		return "low"
	return "high" if int(s["fire"]) > int(s["hi"]) else "ok"


# ---- one tick --------------------------------------------------------------------------------------

## Events: "lit", "gust", "state:<fire state>" when it changes, "stage", "cake", "done", "time_up".
static func step(s: Dictionary) -> Array:
	var ev: Array = []
	if bool(s["finished"]):
		return ev
	s["t"] = int(s["t"]) + 1
	var st := stage(s)
	if bool(s["mon"]) and (st == "fill" or st == "press"):
		var p := int(s["mpos"]) + int(s["mdir"]) * int(s["mspeed"])
		if p > M:
			p = 2 * M - p
			s["mdir"] = -1
		elif p < 0:
			p = -p
			s["mdir"] = 1
		s["mpos"] = p
	elif st == "fire":
		_fire_tick(s, ev)
	if not bool(s["finished"]) and bool(s["many"]) and int(s["t"]) >= int(s["limit"]):
		_finish(s, "time")
		ev.append("time_up")
	if bool(s["finished"]):
		ev.append("done")
	return ev


static func _fire_tick(s: Dictionary, ev: Array) -> void:
	var was := str(s["fstate"])
	if not bool(s["lit"]) and int(s["fire"]) >= int(s["lo"]):
		s["lit"] = true
		ev.append("lit")
	var d := int(s["decay"])
	if bool(s["lit"]) and in_gust(s):
		d += GUST_EXTRA
		if (s["gusts"] as Array).has(int(s["ft"])):
			ev.append("gust")
	s["fire"] = maxi(0, int(s["fire"]) - d)
	s["water"] = maxi(0, int(s["water"]) - (1 + int(s["fire"]) / 250))
	if bool(s["lit"]):
		s["ft"] = int(s["ft"]) + 1
		if int(s["water"]) < WATER_MIN:
			s["dry"] = int(s["dry"]) + 1
		elif int(s["fire"]) < int(s["lo"]):
			s["cold"] = int(s["cold"]) + 1
		elif int(s["fire"]) > int(s["hi"]):
			s["hot"] = int(s["hot"]) + 1
		else:
			s["good"] = int(s["good"]) + 1
	var now := fire_state(s)
	s["fstate"] = now
	if now != was:
		ev.append("state:" + now)
	if bool(s["lit"]) and int(s["ft"]) >= int(s["D"]):
		_next_stage(s)
		ev.append("stage")


# ---- stage flow and scoring ---------------------------------------------------------------------------

static func _next_stage(s: Dictionary) -> void:
	s["pi"] = int(s["pi"]) + 1
	if int(s["pi"]) >= (s["plan"] as Array).size():
		_end_cake(s)
	else:
		_enter(s)


static func _sum(a: Array) -> int:
	var n := 0
	for x in a:
		n += int(x)
	return n


## Score parts of the current cake: {"ingr","leaf","fill","wrap","fire","press"} and their maxima in "max".
static func parts(s: Dictionary) -> Dictionary:
	var many := bool(s["many"])
	var p := {
		"ingr": 0 if many else maxi(0, 15 - 3 * int(s["pick_mist"])),
		"leaf": 0 if many else maxi(0, 10 - 3 * int(s["leaf_mist"])),
		"fill": maxi(0, _sum(s["fill_q"]) * 5 / 2 - 2 * int(s["fill_mist"])),
		"wrap": maxi(0, _sum(s["wq"]) * 5 - 2 * int(s["wrap_retry"])),
		"fire": int(s["good"]) * 20 / maxi(1, int(s["D"])),
		"press": 0 if many else int(s["press_q"]) * 5,
	}
	var mx := {"ingr": 0 if many else 15, "leaf": 0 if many else 10, "fill": 25, "wrap": 10 if many else 20, "fire": 20, "press": 0 if many else 10}
	p["max"] = mx
	return p


static func _end_cake(s: Dictionary) -> void:
	var p := parts(s)
	var mx: Dictionary = p["max"]
	var tot := 0
	var tmax := 0
	for k in ["ingr", "leaf", "fill", "wrap", "fire", "press"]:
		tot += int(p[k])
		tmax += int(mx[k])
	var sq_max := int(mx["leaf"]) + int(mx["fill"]) + int(mx["wrap"]) + int(mx["press"])
	var sq := int(p["leaf"]) + int(p["fill"]) + int(p["wrap"]) + int(p["press"])
	var sc := tot * 100 / maxi(1, tmax)
	(s["cake_scores"] as Array).append(sc)
	(s["cake_sq"] as Array).append(sq * 100 / maxi(1, sq_max))
	var cooked := int(s["good"]) * 100 >= int(s["D"]) * 40
	(s["cake_ok"] as Array).append(sc >= WIN_SCORE and cooked)
	s["cake"] = int(s["cake"]) + 1
	if int(s["cake"]) >= int(s["cakes_total"]):
		_finish(s, "")
	else:
		_begin_cake(s)


static func _finish(s: Dictionary, why: String) -> void:
	s["finished"] = true
	s["mon"] = false
	var scores: Array = s["cake_scores"]
	var n := int(s["cakes_total"])
	# cakes not served count as 0
	s["score"] = _sum(scores) / n
	var sqs: Array = s["cake_sq"]
	s["sq"] = (_sum(sqs) / sqs.size()) if sqs.size() > 0 else 0
	var served := scores.size()
	var all_ok := served >= n
	for ok in s["cake_ok"]:
		all_ok = all_ok and bool(ok)
	s["won"] = all_ok and why == ""
	s["why"] = why if why != "" else ("" if all_ok else "poor")
	s["stars"] = 0
	if bool(s["won"]):
		s["stars"] = 3 if int(s["score"]) >= 88 else (2 if int(s["score"]) >= 70 else 1)


static func stars(s: Dictionary) -> int:
	return int(s["stars"])


static func score(s: Dictionary) -> int:
	return int(s["score"])


static func key(s: Dictionary) -> String:
	return ("e_" if bool(s["easy"]) else "n_") + str(s["id"])


## Seconds left in a "many" level (0 for the others).
static func seconds_left(s: Dictionary) -> int:
	if not bool(s["many"]):
		return 0
	return maxi(0, (int(s["limit"]) - int(s["t"]) + 9) / 10)


## Boiling clock for the screen: hours of the 10-hour boil (the game shortens it).
static func boil_hours(s: Dictionary) -> int:
	return int(s["ft"]) * 10 / maxi(1, int(s["D"]))


# ---- bots (used by the tests) --------------------------------------------------------------------------

## kind: "perfect" (always right), "sloppy" (mistakes, still wins easy), "random" (random taps), "idle" (does nothing).
static func bot_act(s: Dictionary, rng: RandomNumberGenerator, kind: String) -> void:
	if bool(s["finished"]) or kind == "idle":
		return
	var st := stage(s)
	var rnd := kind == "random"
	var sloppy := kind == "sloppy"
	match st:
		"pick":
			var pile: Array = s["pile"]
			if rnd:
				pick(s, rng.randi() % pile.size())
				return
			for i in pile.size():
				if sloppy and rng.randf() < 0.25:
					pick(s, rng.randi() % pile.size())
				if not bool((s["picked"] as Array)[i]) and bool(pile_item(s, i)["ok"]):
					pick(s, i)
					if stage(s) != "pick":
						return
		"leaf":
			if rnd:
				leaf_tap(s, rng.randi() % LEAF_SLOTS)
				return
			while stage(s) == "leaf":
				var nums: Array = s["leaf_nums"]
				if sloppy and rng.randf() < 0.2:
					leaf_tap(s, rng.randi() % LEAF_SLOTS)
				leaf_tap(s, nums.find(int(s["leaf_next"])))
		"fill":
			if str(s["fphase"]) == "choose":
				if rnd:
					fill_choose(s, ["nep", "dau", "thit"][rng.randi() % 3])
				else:
					if sloppy and rng.randf() < 0.2:
						fill_choose(s, ["nep", "dau", "thit"][rng.randi() % 3])
					fill_choose(s, layer_need(s))
			elif rnd:
				if rng.randf() < 0.15:
					meter_stop(s)
			else:
				var err := absi(int(s["mpos"]) - int(s["mc"]))
				if err <= int(s["mhw"]) + (1 if sloppy else 0):
					meter_stop(s)
		"wrap":
			if rnd:
				wrap_set(s, rng.randi() % 101)
				wrap_tie(s)
			else:
				wrap_set(s, int(s["wc"]) + (rng.randi_range(-12, 12) if sloppy else 0))
				wrap_tie(s)
		"fire":
			if rnd:
				if rng.randf() < 0.1:
					add_wood(s)
				if rng.randf() < 0.05:
					add_water(s)
				return
			var lo := int(s["lo"])
			if int(s["fire"]) < lo + (80 if not sloppy else 10):
				add_wood(s)
			if int(s["water"]) < WATER_MIN + 150 and int(s["fire"]) >= lo + 80:
				add_water(s)
		"press":
			if rnd:
				if rng.randf() < 0.15:
					meter_stop(s)
			elif absi(int(s["mpos"]) - int(s["mc"])) <= int(s["mhw"]) + (1 if sloppy else 0):
				meter_stop(s)


static func play_bot(li: int, easy: bool, seed_value: int, kind: String) -> Dictionary:
	var s := new_game(li, easy, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 99
	var guard := 0
	while not bool(s["finished"]) and guard < MAX_TICKS:
		bot_act(s, rng, kind)
		step(s)
		guard += 1
	s["guard"] = guard
	return s
