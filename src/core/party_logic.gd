extends RefCounted
## "Đố vui nhiều người" (party quiz) rules and round building. Pure static functions, testable headless:
##   const PL = preload("res://src/core/party_logic.gd")
##   var st := PL.new_state(["An", "Binh"], 10, "normal")
##   var built := PL.build(ep_ids, st["rounds"] * 2, 7)   # {"qs", "spare", "counts"}
## Question (all kinds share this shape):
##   {"kind": "mc"|"tf"|"fc"|"order", "ep": String, "q": {vi,en}, "choices": [{vi,en}...], "answer": int,
##    "explain": {vi,en} | ""}
## Nothing is invented: mc comes from the episode quiz banks (exam_gen), tf from Chronicle cards (exam_gen),
## fc ("find the wrong statement") from factcheck_gen, order ("which came first") from the episode year fields.
## Never reads or writes the save.

const EG := preload("res://src/core/exam_gen.gd")
const FG := preload("res://src/core/factcheck_gen.gd")
const SRS := preload("res://src/core/srs.gd")

const MIN_PLAYERS := 2
const MAX_PLAYERS := 4
const ROUND_CHOICES: Array[int] = [5, 10, 15]
const DIFFS: Array[String] = ["easy", "normal", "hard"]
const TIMERS := {"easy": 25.0, "normal": 15.0, "hard": 10.0}
const BASE := 100
const SPEED_MAX := 50
const STREAK_STEP := 20
const STREAK_CAP := 4          # streak bonus stops growing at +80
const STEAL_DIV := 2           # a steal pays half
const NO_YEAR := -99999
const ORDER_MIN_GAP := 30      # years between any two events in a "which came first" question
const PATTERN: Array[String] = ["mc", "tf", "mc", "fc", "mc", "order", "tf", "mc"]
const TITLES: Array[String] = ["py_title1", "py_title2", "py_title3", "py_title4"]


# ---------------------------------------------------------------- scoring

static func timer_for(diff: String) -> float:
	return float(TIMERS.get(diff, TIMERS["normal"]))


## 0..SPEED_MAX, linear in the time left when the answer was given.
static func speed_bonus(left: float, total: float) -> int:
	if total <= 0.0:
		return 0
	return roundi(SPEED_MAX * clampf(left / total, 0.0, 1.0))


## Bonus for the Nth right answer in a row (streak counts that answer): none for 1, +20 for 2, ... max +80.
static func streak_bonus(streak: int) -> int:
	return STREAK_STEP * clampi(streak - 1, 0, STREAK_CAP)


## Points for a right answer on the player's own turn.
static func award(left: float, total: float, streak_after: int) -> Dictionary:
	var sp := speed_bonus(left, total)
	var sb := streak_bonus(streak_after)
	return {"base": BASE, "speed": sp, "streak": sb, "total": BASE + sp + sb}


## Points for a right answer on a steal: half of base + speed, no streak bonus.
static func steal_points(left: float, total: float) -> int:
	return (BASE + speed_bonus(left, total)) / STEAL_DIV


# ---------------------------------------------------------------- turns

## Player who owns question number `turn` (0-based). The first player of a round rotates, so everybody
## is first (and gets stolen from) equally often.
static func owner_of(turn: int, n: int) -> int:
	return (turn % n + turn / n) % n


## The next player (who may steal). -1 when there is nobody else.
static func stealer_of(owner: int, n: int) -> int:
	return (owner + 1) % n if n >= 2 else -1


static func total_questions(rounds: int, n: int) -> int:
	return rounds * n


# ---------------------------------------------------------------- state

static func new_player(name: String) -> Dictionary:
	return {"name": name, "score": 0, "right": 0, "asked": 0, "streak": 0, "best_streak": 0,
		"fastest": -1.0, "steals": 0, "half": 1, "skip": 1}


static func clean_names(names: Array, n: int, default_fmt: String) -> Array:
	var out: Array = []
	for i in n:
		var s := str(names[i]).strip_edges() if i < names.size() else ""
		if s == "":
			s = default_fmt % (i + 1)
		var base := s
		var k := 2
		while out.has(s):  # same name twice: make them tell apart
			s = "%s (%d)" % [base, k]
			k += 1
		out.append(s)
	return out


static func new_state(names: Array, rounds: int, diff: String) -> Dictionary:
	var ps: Array = []
	for nm in names:
		ps.append(new_player(str(nm)))
	var d: String = diff if DIFFS.has(diff) else "normal"
	return {"players": ps, "rounds": rounds, "diff": d, "timer": timer_for(d), "turn": 0}


## Right or wrong answer by the owner of the question. choice -1 = time ran out.
## Returns {"ok", "timeout", "pts", "base", "speed", "streak", "elapsed"} and updates the player.
static func answer_owner(st: Dictionary, p: int, q: Dictionary, choice: int, left: float) -> Dictionary:
	var pl: Dictionary = st["players"][p]
	var total: float = st["timer"]
	var ok := choice == int(q["answer"])
	pl["asked"] += 1
	var res := {"ok": ok, "timeout": choice < 0, "pts": 0, "base": 0, "speed": 0, "streak": 0, "elapsed": total - left}
	if ok:
		pl["streak"] += 1
		pl["best_streak"] = maxi(int(pl["best_streak"]), int(pl["streak"]))
		pl["right"] += 1
		var a := award(left, total, int(pl["streak"]))
		pl["score"] += int(a["total"])
		res["pts"] = a["total"]
		res["base"] = a["base"]
		res["speed"] = a["speed"]
		res["streak"] = a["streak"]
		_fast(pl, total - left)
	else:
		pl["streak"] = 0
	return res


## The next player's steal attempt: right = half points, wrong or late = nothing (no penalty).
static func answer_steal(st: Dictionary, p: int, q: Dictionary, choice: int, left: float) -> Dictionary:
	var pl: Dictionary = st["players"][p]
	var total: float = st["timer"]
	var ok := choice == int(q["answer"])
	pl["asked"] += 1
	var res := {"ok": ok, "timeout": choice < 0, "pts": 0, "elapsed": total - left}
	if ok:
		var pts := steal_points(left, total)
		pl["score"] += pts
		pl["right"] += 1
		pl["steals"] += 1
		res["pts"] = pts
		_fast(pl, total - left)
	return res


static func _fast(pl: Dictionary, secs: float) -> void:
	secs = maxf(secs, 0.0)
	if float(pl["fastest"]) < 0.0 or secs < float(pl["fastest"]):
		pl["fastest"] = secs


## Spending a power-up. kind "half" (50/50) or "skip". False when none left.
static func use_power(st: Dictionary, p: int, kind: String) -> bool:
	var pl: Dictionary = st["players"][p]
	if not pl.has(kind) or int(pl[kind]) < 1:
		return false
	pl[kind] -= 1
	return true


static func powers_left(st: Dictionary, p: int) -> int:
	return int(st["players"][p]["half"]) + int(st["players"][p]["skip"])


## Choice indices to hide for 50/50: leaves the answer and one wrong choice (needs 3+ choices).
static func fifty_hidden(q: Dictionary, rng: RandomNumberGenerator) -> Array:
	var n := (q["choices"] as Array).size()
	var ans := int(q["answer"])
	var wrong: Array = []
	for i in n:
		if i != ans:
			wrong.append(i)
	if n < 3:
		return []
	var keep: int = wrong[rng.randi_range(0, wrong.size() - 1)]
	return wrong.filter(func(i): return i != keep)


## A skipped question: the player gets the next spare one, or nothing when none is left (null).
static func take_spare(spare: Array) -> Variant:
	if spare.is_empty():
		return null
	return spare.pop_front()


## 1-based competition rank per player index (ties share a rank: 1,1,3).
static func ranks(players: Array) -> Array:
	var out: Array = []
	for i in players.size():
		var r := 1
		for j in players.size():
			if int(players[j]["score"]) > int(players[i]["score"]):
				r += 1
		out.append(r)
	return out


## Player indices from first to last place (ties keep seating order).
static func standings(players: Array) -> Array:
	var idx: Array = range(players.size())
	idx.sort_custom(func(a, b):
		var sa := int(players[a]["score"])
		var sb := int(players[b]["score"])
		return sa > sb if sa != sb else a < b)
	return idx


## UI key of the history title for a rank (1..4).
static func title_key(rank: int) -> String:
	return TITLES[clampi(rank, 1, TITLES.size()) - 1]


static func accuracy(pl: Dictionary) -> int:
	var a := int(pl["asked"])
	return 0 if a == 0 else roundi(100.0 * int(pl["right"]) / a)


# ---------------------------------------------------------------- building rounds

static func _tr(key: String) -> Dictionary:
	var e: Variant = Loc._ui.get(key)
	if e is Dictionary:
		return {"vi": str(e.get("vi", key)), "en": str(e.get("en", e.get("vi", key)))}
	return {"vi": key, "en": key}


static func _title(ep: Dictionary) -> Dictionary:
	return {"vi": Loc.pick(ep.get("title", ""), "vi"), "en": Loc.pick(ep.get("title", ""), "en")}


## Start year of an episode (negative = BCE) from its English year field, or NO_YEAR when the field is a
## vague range ("from ... to", centuries, legend) and so cannot order events safely.
static func year_of(ep: Dictionary) -> int:
	var t: String = Loc.pick(ep.get("year", {}), "en")
	var low := t.to_lower()
	for bad in ["century", "centuries", "from ", "hundreds", "legend"]:
		if low.contains(bad):
			return NO_YEAR
	var run := ""
	var val := NO_YEAR
	for ch in t + " ":
		if ch >= "0" and ch <= "9":
			run += ch
		else:
			if run.length() >= 3 and val == NO_YEAR:
				val = int(run)
			run = ""
	if val == NO_YEAR and (low.contains(" ce") or low.contains("bce")):
		for part in t.split(" "):  # "40-43 CE": two-digit years are fine when the era is written out
			var digits := ""
			for ch in part:
				if ch >= "0" and ch <= "9":
					digits += ch
				elif digits != "":
					break
			if digits != "":
				val = int(digits)
				break
	if val == NO_YEAR:
		return NO_YEAR
	return -val if low.contains("bce") else val


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> Array:
	return EG._shuffle(a, rng)


static func _mc_question(item: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var b := EG._build_mc(item, rng)
	return {"kind": "mc", "ep": b["ep"], "q": b["q"], "choices": b["choices"], "answer": int(b["answer_idx"]),
		"explain": b["explain"]}


static func _tf_question(card: Dictionary, make_true: bool, rng: RandomNumberGenerator) -> Dictionary:
	var b := EG._build_tf(card, make_true, rng)
	var truth: bool = b["truth"]
	return {"kind": "tf", "ep": b["ep"], "q": b["q"], "choices": [_tr("py_true"), _tr("py_false")],
		"answer": 0 if truth else 1, "explain": b["explain"]}


static func _fc_question(r: Dictionary) -> Dictionary:
	var items: Array = r["items"]
	var ch: Array = []
	for it in items:
		ch.append({"vi": str(it["vi"]), "en": str(it["en"])})
	var f: Dictionary = r["fact"]
	var why: Variant = r.get("why", "")
	var lead := _tr("py_fc_fact")
	var ex := {}
	for l in ["vi", "en"]:
		var s: String = str(lead[l]) + " " + str(f.get(l, ""))
		if why is Dictionary and str(why.get(l, "")) != "":
			s += " " + str(why[l])
		ex[l] = s
	return {"kind": "fc", "ep": str(r.get("ep", "")), "q": _tr("py_fc_q"), "choices": ch, "answer": int(r["wrong"]), "explain": ex}


## "Which happened first?" questions: up to `count`, each with 2-4 events at least ORDER_MIN_GAP years apart.
static func order_questions(eps: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var ok: Array = []
	for ep in eps:
		if year_of(ep) != NO_YEAR:
			ok.append(ep)
	var out: Array = []
	if ok.size() < 2:
		return out
	var seen := {}
	for attempt in count * 6:
		if out.size() >= count:
			break
		var pick: Array = []
		for ep in _shuffle(ok, rng):
			var gap_ok := true
			for o in pick:
				if absi(year_of(o) - year_of(ep)) < ORDER_MIN_GAP:
					gap_ok = false
			if gap_ok:
				pick.append(ep)
			if pick.size() == 4:
				break
		if pick.size() < 2:
			continue
		pick.sort_custom(func(a, b): return year_of(a) < year_of(b))
		var key := ""
		for ep in pick:
			key += str(ep["id"]) + "|"
		if seen.has(key):
			continue
		seen[key] = true
		var lines := {"vi": [], "en": []}
		for ep in pick:
			for l in ["vi", "en"]:
				lines[l].append("%s (%s)" % [_title(ep)[l], Loc.pick(ep.get("year", {}), l)])
		var ex := {"vi": _tr("py_order_ex")["vi"] + " " + "; ".join(lines["vi"]), "en": _tr("py_order_ex")["en"] + " " + "; ".join(lines["en"])}
		var shuffled := _shuffle(pick, rng)
		var ch: Array = []
		var ans := 0
		for i in shuffled.size():
			ch.append(_title(shuffled[i]))
			if shuffled[i] == pick[0]:
				ans = i
		out.append({"kind": "order", "ep": str(pick[0]["id"]), "q": _tr("py_order_q"), "choices": ch, "answer": ans, "explain": ex})
	return out


## How many mc + tf questions these episodes can supply (for the setup screen).
static func capacity(ids: Array) -> int:
	var eps := EG._selected(ids)
	var r := RandomNumberGenerator.new()
	var mc := EG._pool_mc(eps, r).filter(func(it): return not SRS.is_vocab(it["q"]))
	return mc.size() + EG._pool_tf(eps, r).size()


## Most rounds (each player answers once per round) the material of `ids` can fill, keeping a few spares.
static func max_rounds(ids: Array, players: int) -> int:
	return maxi(0, (capacity(ids) - 3) / maxi(players, 1))


## `count` questions plus `spare` replacements (for the skip power-up), deterministic for the seed.
## Kinds follow PATTERN; a kind that runs out is replaced by mc, then by anything left.
## Returns {"qs": Array, "spare": Array, "counts": {kind: n}}.
static func build(ids: Array, count: int, spare: int, seed_v: int) -> Dictionary:
	var eps := EG._selected(ids)
	var need := count + spare
	var pools := {}
	pools["mc"] = EG._pool_mc(eps, EG._rng(seed_v, 1)).filter(func(it): return not SRS.is_vocab(it["q"]))
	pools["tf"] = EG._pool_tf(eps, EG._rng(seed_v, 2))
	pools["fc"] = FG.session(seed_v, ids, maxi(1, need / 4 + 1))
	var rb := EG._rng(seed_v, 3)
	pools["order"] = order_questions(eps, maxi(1, need / 6 + 1), EG._rng(seed_v, 4))
	var used := {"mc": 0, "tf": 0, "fc": 0, "order": 0}
	var out: Array = []
	var counts := {}
	var k := 0
	while out.size() < need:
		var kind: String = PATTERN[k % PATTERN.size()]
		k += 1
		if used[kind] >= (pools[kind] as Array).size():
			kind = "mc"
		if used[kind] >= (pools[kind] as Array).size():
			var other := ""
			for kk in ["tf", "fc", "order"]:
				if used[kk] < (pools[kk] as Array).size():
					other = kk
					break
			if other == "":
				break
			kind = other
		var item: Variant = pools[kind][used[kind]]
		used[kind] += 1
		var q: Dictionary
		match kind:
			"mc": q = _mc_question(item, rb)
			"tf": q = _tf_question(item, used["tf"] % 2 == 1, rb)
			"fc": q = _fc_question(item)
			_: q = item
		out.append(q)
		counts[kind] = int(counts.get(kind, 0)) + 1
	var qs: Array = out.slice(0, count)
	var sp: Array = out.slice(count)
	return {"qs": qs, "spare": sp, "counts": counts}


## Episode ids of era positions from..to (inclusive, indexes into FG.eras()). Empty / reversed range = all.
static func ids_for_eras(from_i: int, to_i: int) -> Array:
	var eras: Array = FG.eras()
	var lo := clampi(mini(from_i, to_i), 0, maxi(eras.size() - 1, 0))
	var hi := clampi(maxi(from_i, to_i), 0, maxi(eras.size() - 1, 0))
	var out: Array = []
	for i in range(lo, hi + 1):
		out.append_array(eras[i]["eps"])
	return out
