extends RefCounted
## "Binh thu bai" (card battler) core. Pure and deterministic: no nodes, no Save access, own seeded RNG.
##   const CB := preload("res://src/core/card_battle_logic.gd")
##   var s := CB.new_battle(0, CB.starter_deck(), 1)       # battle 0 with a deck and a seed
##   CB.play(s, hand_index, lane)                          # {"ok": bool, "why": code}
##   CB.end_turn(s)                                        # your attacks, the enemy turn, next draw
##   CB.suggest(s)                                         # the bot / hint: {"hi", "lane"} or {} = end turn
## Data: src/data/card_battle.json (AI draft). All numbers are GAME numbers, not history.
##
## Rules (all integers):
##  - 3 lanes. In each lane one of your units faces one enemy unit. Each side has a base with health.
##  - Your turn: you get Luong (energy) = 3, +1 after every 3 turns (max 5). You draw 5 cards (the old hand is
##    discarded). Each card costs Luong.
##  - Quan / Tuong (units) go into an EMPTY lane of yours. A new unit cannot attack the turn it arrives, unless it
##    has Xung (charge). A Tuong (general) also does a Call effect when it arrives. Xa (ranged) = takes no counter-hit.
##  - Ke (stratagems) and Dia the (terrain) are played on a lane (some need your unit or an enemy unit there).
##    Terrain stays for the rest of the battle (one per lane per side).
##  - End of your turn: each of your units that can attack hits the enemy unit in its lane (both deal damage at the
##    same time, except Xa), or the enemy base if the lane is empty. Then the enemy plays and attacks the same way.
##  - Win: enemy base at 0. Lose: your base at 0, or the turn limit passes.
## Foe AI: a fixed card queue and fixed priority rules (rush / block / fill), no randomness at all.

const PATH := "res://src/data/card_battle.json"
const LANES := 3
const HAND := 5
const MY := 0
const FOE := 1
const DECK_MIN := 12
const DECK_MAX := 20
const MAX_COPIES := 2
const HEAVY := ["ky", "voi"]
const TERRAINS := ["tide", "marsh", "line", "hill", "pass", "forest", "wall"]

static var _cache: Dictionary = {}
static var _by_id: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
				for c in (_cache.get("cards", []) as Array):
					_by_id[str(c["id"])] = c
	return _cache


static func cards() -> Array:
	return data().get("cards", [])


static func card(id: String) -> Dictionary:
	data()
	var c: Variant = _by_id.get(id, {})
	return c if c is Dictionary else {}


static func battles() -> Array:
	return data().get("battles", [])


static func battle_count() -> int:
	return battles().size()


## Ids of the cards a player can own (everything except enemy-only cards), in file order.
static func collectible() -> Array:
	var out: Array = []
	for c in cards():
		if not bool(c.get("foe", false)):
			out.append(str(c["id"]))
	return out


static func start_owned() -> Dictionary:
	return (data().get("start_owned", {}) as Dictionary).duplicate()


static func starter_deck() -> Array:
	return (data().get("starter_deck", []) as Array).duplicate()


static func max_copies(id: String) -> int:
	return 1 if str(card(id).get("type", "")) == "tuong" else MAX_COPIES


static func is_unit(c: Dictionary) -> bool:
	var t := str(c.get("type", ""))
	return t == "quan" or t == "tuong"


static func has_tr(c: Dictionary, tr: String) -> bool:
	return (c.get("tr", []) as Array).has(tr)


# ---- deck and collection ------------------------------------------------------------------------

## Empty array when the deck is legal. Codes: unknown, size_low, size_high, copies, owned.
static func deck_errors(deck: Array, owned: Dictionary) -> Array:
	var e: Array = []
	var cnt: Dictionary = {}
	for id in deck:
		var sid := str(id)
		if card(sid).is_empty() or bool(card(sid).get("foe", false)):
			if not e.has("unknown"):
				e.append("unknown")
			continue
		cnt[sid] = int(cnt.get(sid, 0)) + 1
	if deck.size() < DECK_MIN:
		e.append("size_low")
	if deck.size() > DECK_MAX:
		e.append("size_high")
	for id in cnt:
		if int(cnt[id]) > max_copies(id) and not e.has("copies"):
			e.append("copies")
		if int(cnt[id]) > int(owned.get(id, 0)) and not e.has("owned"):
			e.append("owned")
	return e


## Make a deck legal: drop unknown / extra copies / cards not owned, cap the size, top up from the collection.
static func fix_deck(deck: Array, owned: Dictionary) -> Array:
	var out: Array = []
	var cnt: Dictionary = {}
	for id in deck:
		var sid := str(id)
		var c := card(sid)
		if c.is_empty() or bool(c.get("foe", false)):
			continue
		if int(cnt.get(sid, 0)) >= mini(max_copies(sid), int(owned.get(sid, 0))):
			continue
		if out.size() >= DECK_MAX:
			break
		cnt[sid] = int(cnt.get(sid, 0)) + 1
		out.append(sid)
	if out.size() < DECK_MIN:
		for sid in collectible():
			while out.size() < DECK_MIN and int(cnt.get(sid, 0)) < mini(max_copies(sid), int(owned.get(sid, 0))):
				cnt[sid] = int(cnt.get(sid, 0)) + 1
				out.append(sid)
	return out


## The 3 cards offered after winning battle bi. `wins` = victories there before this one. Alternates between the
## battle's two triples; skips cards that are already at their copy limit; [] when everything is owned.
static func offers_for(bi: int, wins: int, owned: Dictionary) -> Array:
	var pool: Array = battles()[bi]["pool"]
	for k in 2:
		var t := (wins + k) % 2
		var out: Array = []
		for j in 3:
			var id := str(pool[t * 3 + j])
			if int(owned.get(id, 0)) < max_copies(id):
				out.append(id)
		if not out.is_empty():
			return out
	return []


# ---- state ----------------------------------------------------------------------------------------

static func _rand(s: Dictionary, n: int) -> int:
	s["rs"] = (int(s["rs"]) * 1103515245 + 12345) & 0x7fffffff
	return (int(s["rs"]) >> 8) % maxi(n, 1)


static func _shuffle(s: Dictionary, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := _rand(s, i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


static func make_unit(id: String) -> Dictionary:
	var c := card(id)
	return {"id": id, "atk": int(c.get("atk", 0)), "hp": int(c.get("hp", 1)), "max": int(c.get("hp", 1)),
		"new": not has_tr(c, "xung"), "imm": false, "wk": 0, "kind": str(c.get("kind", ""))}


## opts: assist (bool: more forgiving), foe_hp (int override, tests).
static func new_battle(bi: int, deck: Array, seed: int = 1, opts: Dictionary = {}) -> Dictionary:
	var b: Dictionary = battles()[bi]
	var assist := bool(opts.get("assist", false))
	var s: Dictionary = {
		"bi": bi, "turn": 1, "over": false, "won": false, "why": "", "rs": seed * 7919 + 13,
		"limit": int(b["limit"]) + (3 if assist else 0), "assist": assist,
		"u": [[null, null, null], [null, null, null]],
		"terr": [["", "", ""], ["", "", ""]], "trap": [[0, 0, 0], [0, 0, 0]],
		"hp": [int(b["me_hp"]) + (8 if assist else 0), int(opts.get("foe_hp", b["foe"]["hp"]))],
		"lu": [0, 0], "deck": [deck.duplicate(), (b["foe"]["queue"] as Array).duplicate()],
		"hand": [[], []], "disc": [[], []], "starve": [[], []], "truce": [false, false],
		"ev": [], "played": 0,
	}
	s["max"] = [s["hp"][0], s["hp"][1]]
	_shuffle(s, s["deck"][MY])
	for pr in b.get("start_foe", []):
		s["u"][FOE][int(pr[0])] = make_unit(str(pr[1]))
		(s["u"][FOE][int(pr[0])] as Dictionary)["new"] = false
	for pr in b.get("terr_me", []):
		s["terr"][MY][int(pr[0])] = str(pr[1])
	for pr in b.get("terr_foe", []):
		s["terr"][FOE][int(pr[0])] = str(pr[1])
	_start_turn(s, MY)
	return s


static func lu_for_turn(s: Dictionary, turn: int) -> int:
	return 3 + mini(2, (turn - 1) / 3) + (1 if bool(s["assist"]) else 0)


static func _ev(s: Dictionary, e: Dictionary) -> void:
	var l: Array = s["ev"]
	l.append(e)
	if l.size() > 60:
		l.pop_front()


static func _draw(s: Dictionary, side: int, n: int) -> void:
	var hand: Array = s["hand"][side]
	for i in n:
		if hand.size() >= 8:
			return
		var dk: Array = s["deck"][side]
		if dk.is_empty():
			if side == FOE:
				dk.append_array(battles()[int(s["bi"])]["foe"]["queue"])
			else:
				var ds: Array = s["disc"][MY]
				if ds.is_empty():
					return
				dk.append_array(ds)
				ds.clear()
				_shuffle(s, dk)
		hand.append(dk.pop_front())


static func _start_turn(s: Dictionary, side: int) -> void:
	var lu := lu_for_turn(s, int(s["turn"])) if side == MY else int(battles()[int(s["bi"])]["foe"]["lu"])
	var st: Array = s["starve"][side]
	if not st.is_empty():
		lu = maxi(1, lu - int(st.pop_front()))
	s["lu"][side] = lu
	if side == MY:
		for u in s["u"][MY]:
			if u != null:
				u["imm"] = false
		for l in LANES:
			var u: Variant = s["u"][MY][l]
			if u != null and s["terr"][MY][l] == "forest":
				u["hp"] = mini(int(u["max"]), int(u["hp"]) + 1)
		(s["disc"][MY] as Array).append_array(s["hand"][MY])
		(s["hand"][MY] as Array).clear()
		_draw(s, MY, HAND)
	else:
		if (s["hand"][FOE] as Array).size() < 4:
			_draw(s, FOE, int(battles()[int(s["bi"])]["foe"]["draw"]))


# ---- queries ----------------------------------------------------------------------------------------

static func eff_atk(s: Dictionary, side: int, lane: int) -> int:
	var u: Variant = s["u"][side][lane]
	if u == null:
		return 0
	var other := 1 - side
	var a := int(u["atk"]) - int(u["wk"])
	var c := card(str(u["id"]))
	if s["terr"][side][lane] == "hill":
		a += 2 if has_tr(c, "xa") else 1
	var ot: String = s["terr"][other][lane]
	if ot == "marsh":
		a -= 3 if HEAVY.has(str(u["kind"])) else 1
	elif ot == "pass":
		a -= 1
	return maxi(0, a)


static func unit_count(s: Dictionary, side: int) -> int:
	var n := 0
	for u in s["u"][side]:
		if u != null:
			n += 1
	return n


## "" when playable, else a refusal code: over, turn, hand, lu, taken, same, lane, no_mine, no_foe.
static func can_play(s: Dictionary, side: int, hi: int, lane: int) -> String:
	if bool(s["over"]):
		return "over"
	var hand: Array = s["hand"][side]
	if hi < 0 or hi >= hand.size():
		return "hand"
	var c := card(str(hand[hi]))
	if int(c["cost"]) > int(s["lu"][side]):
		return "lu"
	var t := str(c["type"])
	var tg := str(c.get("tg", ""))
	if is_unit(c):
		if lane < 0 or lane >= LANES:
			return "lane"
		if s["u"][side][lane] != null:
			return "taken"
		return ""
	if t == "dia":
		if lane < 0 or lane >= LANES:
			return "lane"
		if s["terr"][side][lane] == str(c["terr"]):
			return "same"
		return ""
	if tg == "none":
		return ""
	if lane < 0 or lane >= LANES:
		return "lane"
	if tg == "mine" and s["u"][side][lane] == null:
		return "no_mine"
	if tg == "foe" and s["u"][1 - side][lane] == null:
		return "no_foe"
	return ""


static func needs_lane(c: Dictionary) -> bool:
	if is_unit(c) or str(c["type"]) == "dia":
		return true
	return str(c.get("tg", "none")) != "none"


## Play a hand card. Returns {"ok": bool, "why": code}.
static func play(s: Dictionary, hi: int, lane: int) -> Dictionary:
	if str(s.get("phase", "player")) != "player":
		return {"ok": false, "why": "turn"}
	var why := can_play(s, MY, hi, lane)
	if why != "":
		return {"ok": false, "why": why}
	_play(s, MY, hi, lane)
	return {"ok": true, "why": ""}


static func _play(s: Dictionary, side: int, hi: int, lane: int) -> void:
	var hand: Array = s["hand"][side]
	var id := str(hand[hi])
	hand.remove_at(hi)
	var c := card(id)
	s["lu"][side] = int(s["lu"][side]) - int(c["cost"])
	if side == MY:
		(s["disc"][MY] as Array).append(id)
		s["played"] = int(s["played"]) + 1
	else:
		(s["deck"][FOE] as Array).append(id)
	_ev(s, {"k": "play", "side": side, "id": id, "lane": lane})
	var t := str(c["type"])
	if is_unit(c):
		var u := make_unit(id)
		if has_tr(c, "xung") and s["terr"][1 - side][lane] == "pass":
			u["new"] = true
		s["u"][side][lane] = u
	elif t == "dia":
		s["terr"][side][lane] = str(c["terr"])
	for fx in c.get("fx", []):
		_fx(s, side, fx, lane)
	_reap(s)
	_check(s)


static func _fx(s: Dictionary, side: int, fx: Array, lane: int) -> void:
	var other := 1 - side
	var op := str(fx[0])
	var n: int = int(fx[1]) if not (fx[1] is String) else 0
	match op:
		"dmg_unit":
			var v: Variant = s["u"][other][lane] if lane >= 0 else null
			if v != null:
				v["hp"] = int(v["hp"]) - n
				_ev(s, {"k": "hit", "side": other, "lane": lane, "n": n})
		"dmg_base":
			s["hp"][other] = int(s["hp"][other]) - n
			_ev(s, {"k": "base", "side": other, "n": n})
		"heal_base":
			s["hp"][side] = mini(int(s["max"][side]), int(s["hp"][side]) + n)
		"atk_all":
			for u in s["u"][side]:
				if u != null:
					u["atk"] = int(u["atk"]) + n
		"hp_all":
			for u in s["u"][side]:
				if u != null:
					u["hp"] = int(u["hp"]) + n
					u["max"] = int(u["max"]) + n
		"draw":
			_draw(s, side, n)
		"lu":
			s["lu"][side] = int(s["lu"][side]) + n
		"starve":
			var turns := int(fx[2]) if fx.size() > 2 else 1
			var arr: Array = s["starve"][other]
			for i in turns:
				if i < arr.size():
					arr[i] = int(arr[i]) + n
				else:
					arr.append(n)
		"weak_all":
			for u in s["u"][other]:
				if u != null:
					u["wk"] = int(u["wk"]) + n
		"stake":
			if lane >= 0:
				s["trap"][side][lane] = int(s["trap"][side][lane]) + n
		"haste":
			for u in s["u"][side]:
				if u != null:
					u["new"] = false
		"ambush":
			_attack(s, side, lane, 2, false)
		"strike":
			_attack(s, side, lane, 1, true)
		"feint":
			var mine: Variant = s["u"][side][lane]
			if mine != null:
				mine["imm"] = true
			var v2: Variant = s["u"][other][lane]
			if v2 != null:
				var d := n
				var tp := int(s["trap"][side][lane])
				if tp > 0:
					d += tp
					s["trap"][side][lane] = 0
				v2["hp"] = int(v2["hp"]) - d
				_ev(s, {"k": "hit", "side": other, "lane": lane, "n": d})
		"persuade":
			var v3: Variant = s["u"][other][lane]
			if v3 != null and int(v3["hp"]) <= n:
				_ev(s, {"k": "yield", "side": other, "lane": lane, "id": v3["id"]})
				s["u"][other][lane] = null
		"truce":
			s["truce"][other] = true
		"terrain":
			s["terr"][side][lane] = str(fx[1])


## One unit attacks along its lane. mult doubles damage (ambush); counter=false means no hit back.
static func _attack(s: Dictionary, side: int, lane: int, mult: int, counter: bool) -> void:
	var u: Variant = s["u"][side][lane]
	if u == null:
		return
	var other := 1 - side
	var tp := int(s["trap"][other][lane])
	if tp > 0:
		s["trap"][other][lane] = 0
		u["hp"] = int(u["hp"]) - tp
		_ev(s, {"k": "trap", "side": side, "lane": lane, "n": tp})
		if int(u["hp"]) <= 0:
			_reap(s)
			return
	var atk := eff_atk(s, side, lane) * mult
	var v: Variant = s["u"][other][lane]
	if v == null:
		if s["terr"][other][lane] == "wall":
			atk = 0
		s["hp"][other] = int(s["hp"][other]) - atk
		_ev(s, {"k": "base", "side": other, "n": atk, "lane": lane})
	else:
		if bool(v["imm"]):
			_ev(s, {"k": "dodge", "side": other, "lane": lane})
			return
		var d := maxi(0, atk - (1 if s["terr"][other][lane] == "line" else 0))
		v["hp"] = int(v["hp"]) - d
		_ev(s, {"k": "hit", "side": other, "lane": lane, "n": d})
		if counter and not has_tr(card(str(u["id"])), "xa"):
			var cd := maxi(0, eff_atk(s, other, lane) - (1 if s["terr"][side][lane] == "line" else 0))
			u["hp"] = int(u["hp"]) - cd
			_ev(s, {"k": "hit", "side": side, "lane": lane, "n": cd})
	_reap(s)
	_check(s)


static func _reap(s: Dictionary) -> void:
	for side in 2:
		for l in LANES:
			var u: Variant = s["u"][side][l]
			if u != null and int(u["hp"]) <= 0:
				_ev(s, {"k": "die", "side": side, "lane": l, "id": u["id"]})
				s["u"][side][l] = null


static func _check(s: Dictionary) -> void:
	if bool(s["over"]):
		return
	if int(s["hp"][MY]) <= 0:
		s["over"] = true
		s["won"] = false
		s["why"] = "base"
	elif int(s["hp"][FOE]) <= 0:
		s["over"] = true
		s["won"] = true
		s["why"] = "win"


static func _attack_phase(s: Dictionary, side: int) -> void:
	if bool(s["truce"][side]):
		s["truce"][side] = false
		_ev(s, {"k": "truce", "side": side})
	else:
		for l in LANES:
			if bool(s["over"]):
				return
			var u: Variant = s["u"][side][l]
			if u != null and not bool(u["new"]):
				_attack(s, side, l, 1, true)
	for u in s["u"][side]:
		if u != null:
			u["new"] = false
			u["wk"] = 0
	var other := 1 - side
	for l in LANES:
		var v: Variant = s["u"][other][l]
		if v != null and s["terr"][side][l] == "tide":
			var d := 3 if str(v["kind"]) == "thuyen" else 1
			v["hp"] = int(v["hp"]) - d
			_ev(s, {"k": "hit", "side": other, "lane": l, "n": d})
	_reap(s)
	_check(s)


## End your turn: your attacks, then the whole enemy turn, then (if still going) your next draw.
static func end_turn(s: Dictionary) -> void:
	if bool(s["over"]):
		return
	s["ev"] = []
	s["phase"] = "foe"
	_attack_phase(s, MY)
	if not bool(s["over"]):
		_foe_turn(s)
	s["phase"] = "player"
	if bool(s["over"]):
		return
	s["turn"] = int(s["turn"]) + 1
	if int(s["turn"]) > int(s["limit"]):
		s["over"] = true
		s["won"] = false
		s["why"] = "time"
		return
	_start_turn(s, MY)


# ---- the enemy ---------------------------------------------------------------------------------------

static func _foe_turn(s: Dictionary) -> void:
	_start_turn(s, FOE)
	var ai: Array = battles()[int(s["bi"])]["foe"]["ai"]
	for g in 12:
		var act := _ai_pick(s, ai)
		if act.is_empty():
			break
		_play(s, FOE, int(act["hi"]), int(act["lane"]))
		if bool(s["over"]):
			return
	_attack_phase(s, FOE)


static func _free_foe_lanes(s: Dictionary) -> Array:
	var out: Array = []
	for l in LANES:
		if s["u"][FOE][l] == null:
			out.append(l)
	return out


## Deterministic priority rules. First rule that has a legal action wins. Ties: earlier hand card, lower lane.
static func _ai_pick(s: Dictionary, ai: Array) -> Dictionary:
	var hand: Array = s["hand"][FOE]
	var free := _free_foe_lanes(s)
	if free.is_empty():
		return {}
	for rule in ai:
		var best := -1
		var best_lane := -1
		var best_score := -1
		for hi in hand.size():
			var c := card(str(hand[hi]))
			if not is_unit(c) or int(c["cost"]) > int(s["lu"][FOE]):
				continue
			var sc := int(c["atk"]) * 2 + int(c["hp"])
			var lane := -1
			match str(rule):
				"rush":
					if not has_tr(c, "xung"):
						continue
					for l in free:
						if s["u"][MY][l] == null:
							lane = l
							break
				"block":
					var top := -1
					for l in free:
						var mu: Variant = s["u"][MY][l]
						if mu != null and int(mu["atk"]) > top:
							top = int(mu["atk"])
							lane = l
				"fill":
					lane = int(free[0])
			if lane >= 0 and sc > best_score:
				best_score = sc
				best = hi
				best_lane = lane
		if best >= 0:
			return {"hi": best, "lane": best_lane}
	return {}


# ---- bot / hint -----------------------------------------------------------------------------------------

static func _fx_value(s: Dictionary, c: Dictionary, lane: int) -> float:
	var mu: Variant = s["u"][MY][lane] if lane >= 0 else null
	var fu: Variant = s["u"][FOE][lane] if lane >= 0 else null
	var v := 0.0
	var mine := unit_count(s, MY)
	var foes := unit_count(s, FOE)
	for fx in c.get("fx", []):
		var op := str(fx[0])
		var n: int = int(fx[1]) if not (fx[1] is String) else 0
		match op:
			"dmg_unit":
				if fu != null:
					v += (9.0 + int(fu["atk"])) if n >= int(fu["hp"]) else 2.0 + n
			"dmg_base":
				v += n * 1.5 + (20.0 if n >= int(s["hp"][FOE]) else 0.0)
			"heal_base":
				v += minf(n, int(s["max"][MY]) - int(s["hp"][MY])) * 1.2
			"atk_all":
				v += n * 2.0 * mine
			"hp_all":
				v += n * 1.0 * mine
			"draw":
				v += 2.0 * n
			"lu":
				v += 2.0 * n
			"starve":
				v += n * (int(fx[2]) if fx.size() > 2 else 1) * 2.0
			"weak_all":
				v += foes * n * 1.5
			"stake":
				v += minf(n, 4.0) * 1.3 if (fu != null or foes < 3) else 1.0
			"haste":
				for u in s["u"][MY]:
					if u != null and bool(u["new"]):
						v += int(u["atk"]) * 1.6
			"ambush":
				if mu != null:
					v += 2.0 * eff_atk(s, MY, lane) + (3.0 if fu == null else 0.0)
			"strike":
				if mu != null and bool(mu["new"]):
					v += eff_atk(s, MY, lane) * 1.6
			"feint":
				if mu != null and fu != null:
					v += 3.0 + (5.0 if int(fu["atk"]) >= int(mu["hp"]) else 0.0)
			"persuade":
				if fu != null and int(fu["hp"]) <= n:
					v += 6.0 + int(fu["atk"]) + int(fu["hp"])
			"truce":
				for u in s["u"][FOE]:
					if u != null:
						v += int(u["atk"]) * 1.4
			"terrain":
				v += 3.0
	return v


static func _score(s: Dictionary, c: Dictionary, lane: int) -> float:
	var mu: Variant = s["u"][MY][lane]
	var fu: Variant = s["u"][FOE][lane]
	var t := str(c["type"])
	if is_unit(c):
		var sc := 8.0 + int(c["atk"]) * 1.5 + int(c["hp"]) - int(c["cost"]) * 0.5
		var xa := has_tr(c, "xa")
		var xung := has_tr(c, "xung")
		if fu == null:
			sc += 3.0 + (int(c["atk"]) + 2.0 if xung else 0.0)
			if s["terr"][FOE][lane] == "wall":
				sc -= 4.0
		else:
			if int(c["atk"]) >= int(fu["hp"]):
				sc += 4.0
			if int(fu["atk"]) >= int(c["hp"]) and not xa:
				sc -= 3.0
			sc += int(fu["atk"]) * 0.8
			if xa:
				sc += 2.0
		sc += _fx_value(s, c, lane)
		return sc
	if t == "dia":
		var v := 0.0
		match str(c["terr"]):
			"marsh":
				if fu != null:
					v = 6.0 if HEAVY.has(str(fu["kind"])) else 3.0
			"tide":
				if fu != null:
					v = 6.0 if str(fu["kind"]) == "thuyen" else 3.0
			"line":
				if fu != null and mu != null:
					v = 5.0
				elif mu != null or fu != null:
					v = 2.0
			"hill":
				if mu != null:
					v = 4.0
			"pass":
				if fu != null:
					v = 3.0
			"forest":
				if mu != null:
					v = 3.0
			"wall":
				if mu == null and fu != null:
					v = 6.0
				elif fu != null:
					v = 2.0
		if v > 0.0 and s["terr"][MY][lane] != "":
			v -= 1.0
		return (v - int(c["cost"]) * 0.3) if v > 0.0 else -50.0
	return _fx_value(s, c, lane) - int(c["cost"]) * 0.6


## Best action for the player right now, or {} (end the turn). Used as the hint and by the test bots.
static func suggest(s: Dictionary) -> Dictionary:
	if bool(s["over"]):
		return {}
	var best: Dictionary = {}
	var best_sc := 3.5
	var hand: Array = s["hand"][MY]
	for hi in hand.size():
		var c := card(str(hand[hi]))
		var lanes: Array = [0, 1, 2] if needs_lane(c) else [-1]
		for l in lanes:
			if can_play(s, MY, hi, l) != "":
				continue
			var sc := _score(s, c, maxi(l, 0)) if l >= 0 else _fx_value(s, c, -1) - int(c["cost"]) * 0.6
			if sc > best_sc:
				best_sc = sc
				best = {"hi": hi, "lane": l}
	return best


static func legal_actions(s: Dictionary) -> Array:
	var out: Array = []
	if bool(s["over"]):
		return out
	var hand: Array = s["hand"][MY]
	for hi in hand.size():
		var c := card(str(hand[hi]))
		var lanes: Array = [0, 1, 2] if needs_lane(c) else [-1]
		for l in lanes:
			if can_play(s, MY, hi, l) == "":
				out.append({"hi": hi, "lane": l})
	return out


## Play one whole turn with the hint bot, then end the turn.
static func bot_turn(s: Dictionary) -> void:
	for g in 20:
		var a := suggest(s)
		if a.is_empty():
			break
		play(s, int(a["hi"]), int(a["lane"]))
		if bool(s["over"]):
			return
	end_turn(s)


## Play a whole battle. policy: "smart" (hint bot), "idle" (end turn at once), "random".
## Returns {"won", "turns", "hp" (your base at the end), "why"}.
static func run(bi: int, deck: Array, seed: int, policy: String, opts: Dictionary = {}) -> Dictionary:
	var s := new_battle(bi, deck, seed, opts)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 31 + 7
	var guard := 0
	while not bool(s["over"]) and guard < 400:
		guard += 1
		if policy == "smart":
			bot_turn(s)
		elif policy == "idle":
			end_turn(s)
		else:
			var acts := legal_actions(s)
			if acts.is_empty() or rng.randi_range(0, acts.size()) == acts.size():
				end_turn(s)
			else:
				var a: Dictionary = acts[rng.randi_range(0, acts.size() - 1)]
				play(s, int(a["hi"]), int(a["lane"]))
	return {"won": bool(s["won"]), "turns": int(s["turn"]), "hp": int(s["hp"][MY]), "why": str(s["why"]), "over": bool(s["over"]), "state": s}
