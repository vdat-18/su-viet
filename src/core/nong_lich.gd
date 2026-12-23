extends RefCounted
## "Nong lich" (a lunar year on the farm) core. Pure and deterministic: no nodes, no Save access, no autoload.
## Seasonal planning sim for the NORTHERN RED RIVER DELTA only: 24 half-month turns named by the 24 tiet khi
## (Lap xuan, about 4 Feb, to Dai han, about 20 Jan). One action per turn: sow, transplant, weed, dike, harvest, celebrate, rest.
## Resources (rice, labour, morale, dike) are ABSTRACT levels 0..2 (low, medium, high). There are no yield, price, tax or
## corvee figures; the crop calendar and the hazard rules are the GAME'S simplified model, not historical data.
## Data: src/data/nong_lich.json (VI+EN, labels, sources). AI draft, needs a teacher's review: docs/research/nong_lich.md.
##   const NL := preload("res://src/core/nong_lich.gd")
##   var s := NL.new_game(seed, fast)          ## fast = class mode: 12 turns, each picks one action and then the next half-month passes by itself
##   var steps := NL.play(s, "sow")            ## Array of step results (1 normal, 2 fast); each {turn, action, effect, event, event_effect, ...}
##   NL.is_done(s), NL.report(s), NL.score(s)
## Crop stages: 0 empty, 1 seedbed, 2 growing, 3 ripe, 4 harvested, 5 lost (the "fate" says why).
## Events and hints are rolled once from the seed in new_game, so the same seed is always the same year.

const PATH := "res://src/data/nong_lich.json"
const TURNS := 24
const MAXL := 2                   ## top level of every resource: 0 low, 1 medium, 2 high
const ACTIONS: Array[String] = ["sow", "transplant", "weed", "dike", "harvest", "celebrate", "rest"]
const PASS := "pass"              ## internal: the second half-month of a fast turn (never offered to the player)
const CROPS: Array[String] = ["chiem", "mua"]
const WORK: Array[String] = ["sow", "transplant", "weed", "dike", "harvest", "celebrate"]
const LABELS: Array[String] = ["true", "traditional_account", "folk_saying", "simplification", "unverified"]
const COUNT_SCORE := 20          ## a year counts for stamps and cards only with a harvest or this score (24 rests do not)
## Every effect key an action can end in, and every event effect key (the screen has a text for each, nlc_fx_*).
const EFFECTS: Array[String] = ["sow_ok", "sow_off_season", "sow_exists", "transplant_ok", "transplant_none", "weed_ok",
	"weed_none", "dike_ok", "dike_max", "harvest_ok", "harvest_none", "celebrate_ok", "celebrate_empty", "rest_ok", "tired", "pass"]
const EVENT_EFFECTS: Array[String] = ["none", "flood_safe", "flood_hurt", "flood_lost", "drought_safe", "drought_hurt", "drought_none",
	"pest_safe", "pest_hurt", "pest_none", "flood_none", "festival_joined", "festival_missed"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if d is Dictionary else {}
	return _data


## ---- content ----------------------------------------------------------------------------------------

static func terms() -> Array:
	return data().get("terms", [])


## The tiet khi of turn i (0 = Lap xuan).
static func term(i: int) -> Dictionary:
	var t := terms()
	return t[clampi(i, 0, t.size() - 1)] if not t.is_empty() else {}


static func events() -> Array:
	return data().get("events", [])


static func event_def(id: String) -> Dictionary:
	for e in events():
		if str(e["id"]) == id:
			return e
	return {}


static func proverbs() -> Array:
	return data().get("proverbs", [])


static func proverb(id: String) -> Dictionary:
	for p in proverbs():
		if str(p["id"]) == id:
			return p
	return {}


static func codex() -> Array:
	return data().get("codex", [])


static func crop_def(id: String) -> Dictionary:
	return (data().get("crops", {}) as Dictionary).get(id, {})


static func tuning() -> Dictionary:
	return data().get("tuning", {})


## ---- new game -----------------------------------------------------------------------------------------

static func _new_crop() -> Dictionary:
	return {"stage": 0, "age": 0, "weeded": 0, "dmg": 0, "causes": [], "fate": "", "yield": 0}


static func new_game(seed: int, fast: bool = false) -> Dictionary:
	var st: Dictionary = tuning()["start"]
	var s := {
		"seed": seed, "fast": fast, "turn": 0, "done": false,
		"rice": int(st["rice"]), "labour": int(st["labour"]), "morale": int(st["morale"]), "dike": int(st["dike"]),
		"crops": {}, "events": [], "hints": [], "hungry": 0, "joined": 0, "missed_fest": 0, "log": [],
	}
	for c in CROPS:
		s["crops"][c] = _new_crop()
	_roll_year(s)
	return s


## JSON numbers load as floats: compare as ints.
static func _has_turn(a: Array, t: int) -> bool:
	for x in a:
		if int(x) == t:
			return true
	return false


static func _in(w: Array, t: int) -> bool:
	return t >= int(w[0]) and t <= int(w[1])


static func _roll_year(s: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s["seed"])
	var evs: Array = []
	var hints: Array = []
	var count := {}
	for t in TURNS:
		var id := ""
		for e in events():
			if str(e["kind"]) == "festival" and _has_turn(e["turns"], t):
				id = str(e["id"])
				break
		if id == "":
			for e in events():
				if str(e["kind"]) != "hazard" or not _in(e["window"], t):
					continue
				if int(count.get(e["id"], 0)) >= int(e["max"]):
					continue
				if rng.randi_range(0, 99) < int(e["chance"]):
					id = str(e["id"])
					count[id] = int(count.get(id, 0)) + 1
					break
		evs.append(id)
	var hc := int(data().get("hint_chance", 66))
	var fc := int(data().get("false_alarm_chance", 15))
	for t in TURNS:
		var h := ""
		var e := event_def(str(evs[t]))
		if not e.is_empty() and str(e["kind"]) == "hazard":
			if str(e.get("hint", "")) != "" and rng.randi_range(0, 99) < hc:
				h = _pick_proverb(str(e["hint"]), rng)
		elif e.is_empty():
			var cands: Array = []
			for x in events():
				if str(x["kind"]) == "hazard" and str(x.get("hint", "")) != "" and _in(x["window"], t):
					cands.append(str(x["hint"]))
			if not cands.is_empty() and rng.randi_range(0, 99) < fc:
				h = _pick_proverb(str(cands[rng.randi_range(0, cands.size() - 1)]), rng)
		hints.append(h)
	s["events"] = evs
	s["hints"] = hints


static func _pick_proverb(sign: String, rng: RandomNumberGenerator) -> String:
	var ids: Array = []
	for p in proverbs():
		if str(p["sign"]) == sign:
			ids.append(str(p["id"]))
	return str(ids[rng.randi_range(0, ids.size() - 1)]) if not ids.is_empty() else ""


## ---- queries --------------------------------------------------------------------------------------------

static func is_done(s: Dictionary) -> bool:
	return bool(s["done"])


static func turns_left(s: Dictionary) -> int:
	return TURNS - int(s["turn"])


## Proverb id shown on `turn` ("" = the sky says nothing). A hint is a folk sign, not a forecast: it can be a false alarm.
static func hint_at(s: Dictionary, turn: int) -> String:
	return str(s["hints"][clampi(turn, 0, TURNS - 1)])


## True when the hint of `turn` matches the hazard that really came.
static func hint_was_true(s: Dictionary, turn: int) -> bool:
	var h := hint_at(s, turn)
	if h == "":
		return false
	var e := event_def(str(s["events"][turn]))
	return not e.is_empty() and str(e.get("hint", "")) == str(proverb(h).get("sign", "?"))


static func event_at(s: Dictionary, turn: int) -> String:
	return str(s["events"][clampi(turn, 0, TURNS - 1)])


## Level word key suffix: 0 low, 1 medium, 2 high.
static func level_name(v: int) -> String:
	return ["low", "medium", "high"][clampi(v, 0, MAXL)]


static func crop(s: Dictionary, id: String) -> Dictionary:
	return s["crops"][id]


## The crop whose sowing window contains `turn` ("" = none).
static func sow_crop_at(turn: int) -> String:
	for c in CROPS:
		if _in(crop_def(c)["sow"], turn):
			return c
	return ""


static func _first_stage(s: Dictionary, stage: int, need_unweeded: bool = false) -> String:
	for c in CROPS:
		var cr: Dictionary = s["crops"][c]
		if int(cr["stage"]) == stage and (not need_unweeded or int(cr["weeded"]) == 0):
			return c
	return ""


static func _yield_of(cr: Dictionary) -> int:
	return clampi(1 + int(cr["weeded"]) - int(cr["dmg"]), 0, MAXL)


## ---- turn resolution ------------------------------------------------------------------------------------

## Plays the turn the player chose; fast mode also lets the next half-month pass. Returns the step results.
static func play(s: Dictionary, action: String) -> Array:
	var out: Array = []
	if is_done(s):
		return out
	out.append(advance(s, action))
	if bool(s["fast"]) and not is_done(s):
		out.append(advance(s, PASS))
	return out


## One half-month. Any action is allowed at any time; one that cannot do anything has a "none" kind effect and costs nothing.
static func advance(s: Dictionary, action: String) -> Dictionary:
	if is_done(s):
		return {"turn": int(s["turn"]), "action": action, "effect": "pass", "event": "", "event_effect": "none", "done": true}
	var t := int(s["turn"])
	var act := action if (ACTIONS.has(action) or action == PASS) else "rest"
	var ev := str(s["events"][t])
	var res := {"turn": t, "action": act, "effect": "", "crop": "", "event": ev, "event_effect": "none",
		"hint": hint_at(s, t), "yield": 0, "done": false}
	res["effect"] = _do_action(s, act, ev, res)
	res["event_effect"] = _do_event(s, ev, act, res, t)
	_end_turn(s, t)
	s["log"].append({"turn": t, "action": act, "effect": res["effect"], "event": ev, "event_effect": res["event_effect"]})
	res["done"] = is_done(s)
	return res


static func _spend(s: Dictionary) -> void:
	s["labour"] = maxi(0, int(s["labour"]) - 1)


static func _do_action(s: Dictionary, act: String, ev: String, res: Dictionary) -> String:
	var t := int(s["turn"])
	if act == PASS:
		return "pass"
	if act == "rest":
		s["labour"] = mini(MAXL, int(s["labour"]) + 1)
		return "rest_ok"
	if WORK.has(act) and int(s["labour"]) < 1:
		return "tired"
	match act:
		"sow":
			var c := sow_crop_at(t)
			if c == "":
				_spend(s)
				return "sow_off_season"
			var cr: Dictionary = s["crops"][c]
			if int(cr["stage"]) != 0:
				return "sow_exists"
			cr["stage"] = 1
			cr["age"] = 0
			res["crop"] = c
			_spend(s)
			return "sow_ok"
		"transplant":
			var c := _first_stage(s, 1)
			if c == "":
				return "transplant_none"
			var cr: Dictionary = s["crops"][c]
			cr["stage"] = 2
			cr["age"] = 0
			res["crop"] = c
			_spend(s)
			return "transplant_ok"
		"weed":
			var c := _first_stage(s, 2, true)
			if c == "":
				return "weed_none"
			s["crops"][c]["weeded"] = 1
			res["crop"] = c
			_spend(s)
			return "weed_ok"
		"dike":
			if int(s["dike"]) >= MAXL:
				return "dike_max"
			s["dike"] = int(s["dike"]) + 1
			_spend(s)
			return "dike_ok"
		"harvest":
			var c := _first_stage(s, 3)
			if c == "":
				return "harvest_none"
			var cr: Dictionary = s["crops"][c]
			var y := _yield_of(cr)
			cr["stage"] = 4
			cr["yield"] = y
			cr["fate"] = "harvested"
			s["rice"] = mini(MAXL, int(s["rice"]) + y)
			s["morale"] = mini(MAXL, int(s["morale"]) + 1)
			res["crop"] = c
			res["yield"] = y
			_spend(s)
			return "harvest_ok"
		"celebrate":
			if int(s["rice"]) < 1:
				return "celebrate_empty"
			s["morale"] = mini(MAXL, int(s["morale"]) + 1)
			_spend(s)
			return "celebrate_ok"
	return "rest_ok"


static func _hurt(cr: Dictionary, id: String, t: int, s: Dictionary) -> void:
	cr["dmg"] = mini(MAXL, int(cr["dmg"]) + 1)
	(cr["causes"] as Array).append({"id": id, "turn": t, "dike": int(s["dike"]), "weeded": int(cr["weeded"])})


static func _growing(s: Dictionary) -> Array:
	var out: Array = []
	for c in CROPS:
		if int(s["crops"][c]["stage"]) == 2:
			out.append(c)
	return out


static func _lose(s: Dictionary, c: String, fate: String, t: int) -> void:
	var cr: Dictionary = s["crops"][c]
	cr["stage"] = 5
	cr["fate"] = fate
	(cr["causes"] as Array).append({"id": fate, "turn": t, "dike": int(s["dike"]), "weeded": int(cr["weeded"])})


static func _do_event(s: Dictionary, ev: String, act: String, res: Dictionary, t: int) -> String:
	match ev:
		"flood":
			var grow := _growing(s)
			var beds: Array = []
			for c in CROPS:
				if int(s["crops"][c]["stage"]) == 1:
					beds.append(c)
			var dike := int(s["dike"])
			var eff := "flood_none"
			if dike >= MAXL:
				eff = "flood_safe" if (not grow.is_empty() or not beds.is_empty()) else "flood_none"
			elif dike == 1:
				for c in grow:
					_hurt(s["crops"][c], "flood", t, s)
				eff = "flood_hurt" if not grow.is_empty() else "flood_none"
			else:
				for c in grow + beds:
					_lose(s, c, "flood_lost", t)
				if not (grow + beds).is_empty():
					eff = "flood_lost"
					s["morale"] = maxi(0, int(s["morale"]) - 1)
			s["dike"] = maxi(0, dike - 1)
			return eff
		"drought":
			var grow := _growing(s)
			if grow.is_empty():
				return "drought_none"
			if int(s["dike"]) >= MAXL:
				return "drought_safe"
			for c in grow:
				_hurt(s["crops"][c], "drought", t, s)
			return "drought_hurt"
		"pest":
			var grow := _growing(s)
			if grow.is_empty():
				return "pest_none"
			var hit := false
			for c in grow:
				if int(s["crops"][c]["weeded"]) == 0:
					_hurt(s["crops"][c], "pest", t, s)
					hit = true
			return "pest_hurt" if hit else "pest_safe"
		"tet", "trung_thu":
			if act == "celebrate" and str(res["effect"]) == "celebrate_ok":
				s["morale"] = mini(MAXL, int(s["morale"]) + 1)
				s["joined"] = int(s["joined"]) + 1
				return "festival_joined"
			s["missed_fest"] = int(s["missed_fest"]) + 1
			return "festival_missed"
	return "none"


static func _end_turn(s: Dictionary, t: int) -> void:
	var tun := tuning()
	for c in CROPS:
		var cr: Dictionary = s["crops"][c]
		var d := crop_def(c)
		match int(cr["stage"]):
			1:
				cr["age"] = int(cr["age"]) + 1
				if int(cr["age"]) > int(d["seedbed_max"]):
					_lose(s, c, "seedbed_spoiled", t)
			2:
				if t >= int(tun["cold_from"]):
					_lose(s, c, "cold", t)
				else:
					cr["age"] = int(cr["age"]) + 1
					if int(cr["age"]) >= int(d["grow"]):
						if _yield_of(cr) <= 0:
							_lose(s, c, "damaged", t)
						else:
							cr["stage"] = 3
							cr["age"] = 0
			3:
				cr["age"] = int(cr["age"]) + 1
				if int(cr["age"]) > int(tun["ripe_wait"]):
					_lose(s, c, "shattered", t)
	if _has_turn(tun["eat_turns"], t):
		if int(s["rice"]) >= 1:
			s["rice"] = int(s["rice"]) - 1
		else:
			s["hungry"] = int(s["hungry"]) + 1
			s["morale"] = maxi(0, int(s["morale"]) - 1)
	if int(s["morale"]) >= 1:
		s["labour"] = mini(MAXL, int(s["labour"]) + 1)
	s["turn"] = t + 1
	if int(s["turn"]) >= TURNS:
		s["done"] = true
		_finalize(s)


static func _finalize(s: Dictionary) -> void:
	for c in CROPS:
		var cr: Dictionary = s["crops"][c]
		match int(cr["stage"]):
			0:
				cr["stage"] = 5
				cr["fate"] = "never_sown"
			1, 2:
				cr["stage"] = 5
				cr["fate"] = "unfinished"
			3:
				cr["stage"] = 5
				cr["fate"] = "unharvested"


## ---- score and report ------------------------------------------------------------------------------------

const SCORE_MAX := 85


## 0..SCORE_MAX. Each harvest 20 + 10 per yield level, plus rice 5/level, morale 5/level, a high dike 5, minus 10 per hungry turn.
static func score(s: Dictionary) -> int:
	var v := 0
	for c in CROPS:
		var cr: Dictionary = s["crops"][c]
		if str(cr["fate"]) == "harvested":
			v += 20 + 10 * int(cr["yield"])
	v += 5 * int(s["rice"]) + 5 * int(s["morale"])
	if int(s["dike"]) >= MAXL:
		v += 5
	v -= 10 * int(s["hungry"])
	return clampi(v, 0, SCORE_MAX)


static func stars(sc: int) -> int:
	if sc >= 70:
		return 3
	if sc >= 45:
		return 2
	return 1 if sc >= 20 else 0


static func harvests(s: Dictionary) -> int:
	var n := 0
	for c in CROPS:
		if str(s["crops"][c]["fate"]) == "harvested":
			n += 1
	return n


## A finished year that was really played: at least one harvest or a score of COUNT_SCORE.
static func counts(s: Dictionary) -> bool:
	return is_done(s) and (harvests(s) >= 1 or score(s) >= COUNT_SCORE)


## Stamps earned by this finished year (ids from the data file).
static func stamps(s: Dictionary) -> Array:
	var out: Array = []
	if not counts(s):
		return out
	out.append("first_year")
	if harvests(s) == 2:
		out.append("two_harvests")
	if int(s["hungry"]) == 0:
		out.append("no_hunger")
	return out


## Codex entry ids this finished year unlocks.
static func codex_unlocks(s: Dictionary) -> Array:
	var out: Array = []
	if not counts(s):
		return out
	for e in codex():
		var u := str(e["unlock"])
		if u == "year":
			out.append(str(e["id"]))
	return out


## Cause-and-effect lines for the year-end report: Array of {key, crop, turn}. Keys are nlc_rep_* in src/data/ui/nong_lich.json;
## a line's text takes the crop name first (when crop != ""), then the tiet khi name (when turn >= 0).
static func report(s: Dictionary) -> Array:
	var lines: Array = []
	for c in CROPS:
		var cr: Dictionary = s["crops"][c]
		var fate := str(cr["fate"])
		if fate == "harvested":
			lines.append({"key": "nlc_rep_harvest_" + level_name(int(cr["yield"])), "crop": c, "turn": -1})
		else:
			lines.append({"key": "nlc_rep_fate_" + fate, "crop": c, "turn": -1})
		for ca in cr["causes"]:
			var id := str(ca["id"])
			var tt := int(ca["turn"])
			match id:
				"pest":
					lines.append({"key": "nlc_rep_pest", "crop": c, "turn": tt})
					if int(ca["weeded"]) == 0:
						lines.append({"key": "nlc_rep_pest_why", "crop": "", "turn": -1})
				"flood":
					lines.append({"key": "nlc_rep_flood", "crop": c, "turn": tt})
					lines.append({"key": "nlc_rep_flood_why", "crop": "", "turn": -1})
				"drought":
					lines.append({"key": "nlc_rep_drought", "crop": c, "turn": tt})
					lines.append({"key": "nlc_rep_drought_why", "crop": "", "turn": -1})
				"flood_lost":
					lines.append({"key": "nlc_rep_flood", "crop": c, "turn": tt})
					lines.append({"key": "nlc_rep_flood_why", "crop": "", "turn": -1})
				"cold":
					lines.append({"key": "nlc_rep_why_cold", "crop": "", "turn": -1})
				"shattered":
					lines.append({"key": "nlc_rep_why_shattered", "crop": "", "turn": -1})
				"seedbed_spoiled":
					lines.append({"key": "nlc_rep_why_seedbed", "crop": "", "turn": -1})
	if int(s["hungry"]) > 0:
		lines.append({"key": "nlc_rep_hungry", "crop": "", "turn": -1})
	if int(s["joined"]) > 0:
		lines.append({"key": "nlc_rep_joined", "crop": "", "turn": -1})
	elif int(s["missed_fest"]) > 0:
		lines.append({"key": "nlc_rep_missed", "crop": "", "turn": -1})
	lines.append({"key": "nlc_rep_water", "crop": "", "turn": -1})
	return lines
