extends RefCounted
## "Ghep ba Su Viet" (match-three) core. Pure and deterministic given the seed: no nodes, no Save access.
##   const MT := preload("res://src/core/match_logic.gd")
##   var s := MT.new_game(0, false, 1234)        # level index, easy mode, seed
##   var r := MT.swap(s, a, b)                    # a, b = neighbouring cell indexes (index = y * w + x)
##   r = {ok, reason, phases}; each phase = one clear step the screen can animate (see _resolve).
## Data: src/data/match_three.json (12 levels + "Em vua hoc" facts, AI draft, needs a teacher's review).
##
## Rules (all integers):
##  - 7 x 7 board, 6 kinds of tile (0 drum, 1 boat, 2 crossbow, 3 elephant, 4 stake, 5 scroll). t = -1 means empty.
##  - A swap of two neighbours is legal only if it makes a line of 3+ equal tiles (or involves a rainbow tile).
##  - Cleared tiles drop, new ones fall in from the top, chains clear again (score x chain number).
##  - 4 in a row: a line tile (clears its row if made horizontally, its column if vertically); 5+: a rainbow tile
##    (swap it with any tile and every tile of that kind goes; two rainbows clear the whole board).
##  - Every `card_every` moves a history card opens (a short true/false question): right = +2 moves.
##    When the moves run out one rescue card is offered. Win = every goal met. Stars from the moves left.
## Save keys (used by the screen): m3_best {"<n|e>_<level id>": score}, m3_stars {same keys: 0-3}, m3_easy (bool).

const PATH := "res://src/data/match_three.json"
const W := 7
const H := 7
const TYPES := 6
const JOKER := 6
const LINE_H := 1
const LINE_V := 2
const RAINBOW := 3
const PTS_CELL := 10
const PTS_SPECIAL := 20
const BONUS_MOVES := 2
const EASY_MOVES := 1.3
const EASY_GOAL := 0.8
const STAR2 := 20    ## % of the moves left for 2 stars
const STAR3 := 40    ## % of the moves left for 3 stars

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


static func facts(i: int) -> Array:
	var lv: Array = levels()
	return (lv[i].get("facts", []) if i >= 0 and i < lv.size() else [])


static func key(s: Dictionary) -> String:
	return ("e_" if bool(s["easy"]) else "n_") + str(s["id"])


# ---- random ---------------------------------------------------------------------------------------

static func _rnd(s: Dictionary, n: int) -> int:
	var st: int = int(s["rng"]) * 6364136223846793005 + 1442695040888963407
	s["rng"] = st
	return int((st >> 33) & 0x7fffffff) % n


# ---- new game -------------------------------------------------------------------------------------

static func new_game(i: int, easy: bool, seed_v: int) -> Dictionary:
	var lv: Dictionary = levels()[i]
	var mv := int(lv["moves"])
	if easy:
		mv = int(ceil(mv * EASY_MOVES))
	var goals: Array = []
	for g: Dictionary in lv["goals"]:
		var n := int(g["n"])
		if easy:
			n = maxi(1, int(ceil(n * EASY_GOAL)))
		goals.append({"kind": str(g["kind"]), "t": int(g.get("t", 0)), "n": n})
	var s := {
		"level": i, "id": str(lv["id"]), "easy": easy, "w": W, "h": H, "ntypes": int(lv["types"]),
		"rng": seed_v * 2654435761 + 40503, "t": [], "sp": [], "got": [0, 0, 0, 0, 0, 0],
		"goals": goals, "moves_total": mv, "moves_left": mv, "moves_used": 0, "score": 0, "bonus": 0,
		"card_every": int(lv.get("card_every", 5)), "card_due": false, "rescue": false, "rescue_used": false,
		"finished": false, "won": false, "why": "", "shuffles": 0, "best_chain": 0, "norec": false,
	}
	_fill(s)
	_make_playable(s)
	return s


static func _fill(s: Dictionary) -> void:
	var t: Array = []
	t.resize(W * H)
	t.fill(-1)
	var nt := int(s["ntypes"])
	for i in W * H:
		var x := i % W
		var y := i / W
		var ty := 0
		for tries in 30:
			ty = _rnd(s, nt)
			if x >= 2 and t[i - 1] == ty and t[i - 2] == ty:
				continue
			if y >= 2 and t[i - W] == ty and t[i - 2 * W] == ty:
				continue
			break
		t[i] = ty
	s["t"] = t
	var sp: Array = []
	sp.resize(W * H)
	sp.fill(0)
	s["sp"] = sp


# ---- matching -------------------------------------------------------------------------------------

## True when the tile at i is part of a line of 3+ equal tiles.
static func has_match_at(t: Array, i: int) -> bool:
	var ty: int = t[i]
	if ty < 0 or ty >= TYPES:
		return false
	var x := i % W
	var y := i / W
	var c := 1
	var j := x - 1
	while j >= 0 and t[y * W + j] == ty:
		c += 1
		j -= 1
	j = x + 1
	while j < W and t[y * W + j] == ty:
		c += 1
		j += 1
	if c >= 3:
		return true
	c = 1
	j = y - 1
	while j >= 0 and t[j * W + x] == ty:
		c += 1
		j -= 1
	j = y + 1
	while j < H and t[j * W + x] == ty:
		c += 1
		j += 1
	return c >= 3


## All runs of 3+: {"cells": {idx: true}, "runs": [{"cells": [idx], "horiz": bool}]}.
static func find_matches(t: Array) -> Dictionary:
	var cells := {}
	var runs: Array = []
	for y in H:
		var x := 0
		while x < W:
			var ty: int = t[y * W + x]
			var e := x + 1
			while e < W and t[y * W + e] == ty:
				e += 1
			if ty >= 0 and ty < TYPES and e - x >= 3:
				var rc: Array = []
				for k in range(x, e):
					rc.append(y * W + k)
					cells[y * W + k] = true
				runs.append({"cells": rc, "horiz": true})
			x = e
	for x in W:
		var y := 0
		while y < H:
			var ty: int = t[y * W + x]
			var e := y + 1
			while e < H and t[e * W + x] == ty:
				e += 1
			if ty >= 0 and ty < TYPES and e - y >= 3:
				var rc2: Array = []
				for k in range(y, e):
					rc2.append(k * W + x)
					cells[k * W + x] = true
				runs.append({"cells": rc2, "horiz": false})
			y = e
	return {"cells": cells, "runs": runs}


static func adjacent(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a >= W * H or b >= W * H:
		return false
	var ax := a % W
	var ay := a / W
	var bx := b % W
	var by := b / W
	return absi(ax - bx) + absi(ay - by) == 1


## Every legal swap as [a, b] (a < b), in reading order.
static func valid_moves(s: Dictionary) -> Array:
	var t: Array = s["t"]
	var sp: Array = s["sp"]
	var out: Array = []
	for a in W * H:
		var x := a % W
		var y := a / W
		var nbs: Array = []
		if x < W - 1:
			nbs.append(a + 1)
		if y < H - 1:
			nbs.append(a + W)
		for b: int in nbs:
			if t[a] < 0 or t[b] < 0:
				continue
			if sp[a] == RAINBOW or sp[b] == RAINBOW:
				out.append([a, b])
				continue
			var tmp: int = t[a]
			t[a] = t[b]
			t[b] = tmp
			var ok := has_match_at(t, a) or has_match_at(t, b)
			tmp = t[a]
			t[a] = t[b]
			t[b] = tmp
			if ok:
				out.append([a, b])
	return out


# ---- playing --------------------------------------------------------------------------------------

static func _swap_cells(s: Dictionary, a: int, b: int) -> void:
	var t: Array = s["t"]
	var sp: Array = s["sp"]
	var x: int = t[a]
	t[a] = t[b]
	t[b] = x
	x = sp[a]
	sp[a] = sp[b]
	sp[b] = x


## Try to swap neighbours a and b. {ok, reason ("busy", "adjacent", "nomatch"), phases}.
static func swap(s: Dictionary, a: int, b: int) -> Dictionary:
	if bool(s["finished"]) or bool(s["card_due"]):
		return {"ok": false, "reason": "busy", "phases": []}
	if not adjacent(a, b):
		return {"ok": false, "reason": "adjacent", "phases": []}
	var t: Array = s["t"]
	var sp: Array = s["sp"]
	if t[a] < 0 or t[b] < 0:
		return {"ok": false, "reason": "adjacent", "phases": []}
	_swap_cells(s, a, b)
	var forced := {}
	if sp[a] == RAINBOW or sp[b] == RAINBOW:
		forced = _rainbow_cells(s, a, b)
	elif not (has_match_at(t, a) or has_match_at(t, b)):
		_swap_cells(s, a, b)
		return {"ok": false, "reason": "nomatch", "phases": []}
	s["moves_left"] = int(s["moves_left"]) - 1
	s["moves_used"] = int(s["moves_used"]) + 1
	var phases := _resolve(s, [a, b], forced)
	_after_move(s, phases)
	return {"ok": true, "reason": "", "phases": phases, "a": a, "b": b}


static func _rainbow_cells(s: Dictionary, a: int, b: int) -> Dictionary:
	var sp: Array = s["sp"]
	var t: Array = s["t"]
	var out := {}
	if sp[a] == RAINBOW and sp[b] == RAINBOW:
		for i in W * H:
			out[i] = true
		return out
	var r := a if sp[a] == RAINBOW else b
	var o := b if r == a else a
	out[r] = true
	for i in W * H:
		if t[i] == t[o]:
			out[i] = true
	return out


static func _dominant(t: Array) -> int:
	var cnt := [0, 0, 0, 0, 0, 0]
	for v: int in t:
		if v >= 0 and v < TYPES:
			cnt[v] += 1
	var best := 0
	for k in TYPES:
		if cnt[k] > cnt[best]:
			best = k
	return best


## Clear / drop / refill until nothing matches. Returns the phases:
##  {"clear": [idx], "pre_t", "pre_sp" (board before the clear), "t", "sp" (board after the drop),
##   "from": [float rows each cell fell from], "spawn": [idx of new special tiles], "chain", "gain"}.
static func _resolve(s: Dictionary, swapped: Array, forced: Dictionary) -> Array:
	var phases: Array = []
	var rec := not bool(s["norec"])
	var chain := 0
	var guard := 0
	while guard < 60:
		guard += 1
		var t: Array = s["t"]
		var sp: Array = s["sp"]
		var m := find_matches(t)
		var clear: Dictionary = (m["cells"] as Dictionary).duplicate()
		if chain == 0:
			for k in forced:
				clear[k] = true
		if clear.is_empty():
			break
		chain += 1
		# new special tiles from runs of 4+
		var spawns := {}
		for run: Dictionary in m["runs"]:
			var rc: Array = run["cells"]
			if rc.size() < 4:
				continue
			var pick := -1
			if chain == 1:
				for sw: int in swapped:
					if rc.has(sw) and sp[sw] == 0 and not spawns.has(sw):
						pick = sw
						break
			if pick < 0:
				var mid: int = rc.size() / 2
				for off in rc.size():
					var c: int = rc[(mid + off) % rc.size()]
					if sp[c] == 0 and not spawns.has(c):
						pick = c
						break
			if pick >= 0:
				var kind := RAINBOW if rc.size() >= 5 else (LINE_H if bool(run["horiz"]) else LINE_V)
				spawns[pick] = {"t": t[pick], "sp": kind}
				clear.erase(pick)
		# chain reaction of special tiles
		var queue: Array = clear.keys()
		var done := {}
		if chain == 1:
			for k in forced:
				if sp[k] == RAINBOW:
					done[k] = true    # its effect (the forced clear) is already counted
		var trig := 0
		while not queue.is_empty():
			var i: int = queue.pop_back()
			if done.has(i):
				continue
			done[i] = true
			var kd: int = sp[i]
			if kd == 0:
				continue
			trig += 1
			var add: Array = []
			if kd == LINE_H:
				for x in W:
					add.append((i / W) * W + x)
			elif kd == LINE_V:
				for y in H:
					add.append(y * W + (i % W))
			else:
				var dom := _dominant(t)
				for j in W * H:
					if t[j] == dom:
						add.append(j)
			for j: int in add:
				if t[j] >= 0 and not clear.has(j):
					clear[j] = true
					queue.append(j)
		for k in spawns.keys():
			if clear.has(k):
				spawns.erase(k)
		var cleared: Array = clear.keys()
		cleared.sort()
		var gain := (cleared.size() * PTS_CELL + trig * PTS_SPECIAL) * chain
		s["score"] = int(s["score"]) + gain
		s["best_chain"] = maxi(int(s["best_chain"]), chain)
		var got: Array = s["got"]
		for j: int in cleared:
			if t[j] >= 0 and t[j] < TYPES:
				got[t[j]] += 1
		var ph := {"clear": cleared, "chain": chain, "gain": gain, "spawn": spawns.keys()}
		if rec:
			ph["pre_t"] = t.duplicate()
			ph["pre_sp"] = sp.duplicate()
		for j: int in cleared:
			t[j] = -1
			sp[j] = 0
		for k: int in spawns:
			t[k] = int(spawns[k]["t"])
			sp[k] = int(spawns[k]["sp"])
			if sp[k] == RAINBOW:
				t[k] = JOKER
		var from := _gravity(s)
		if rec:
			ph["t"] = (s["t"] as Array).duplicate()
			ph["sp"] = (s["sp"] as Array).duplicate()
			ph["from"] = from
			phases.append(ph)
	return phases


## Drop the tiles, fill the top with new ones. Returns the row each cell came from (float, negative = from above).
static func _gravity(s: Dictionary) -> Array:
	var t: Array = s["t"]
	var sp: Array = s["sp"]
	var nt := int(s["ntypes"])
	var nt_arr: Array = []
	nt_arr.resize(W * H)
	var ns_arr: Array = []
	ns_arr.resize(W * H)
	var from: Array = []
	from.resize(W * H)
	for x in W:
		var pos := H - 1
		for y in range(H - 1, -1, -1):
			var v: int = t[y * W + x]
			if v != -1:
				nt_arr[pos * W + x] = v
				ns_arr[pos * W + x] = sp[y * W + x]
				from[pos * W + x] = float(y)
				pos -= 1
		var n_new := pos + 1
		for y in n_new:
			nt_arr[y * W + x] = _rnd(s, nt)
			ns_arr[y * W + x] = 0
			from[y * W + x] = float(y - n_new)
	s["t"] = nt_arr
	s["sp"] = ns_arr
	return from


static func goals_met(s: Dictionary) -> bool:
	for g: Dictionary in s["goals"]:
		if progress(s, g) < int(g["n"]):
			return false
	return true


static func progress(s: Dictionary, g: Dictionary) -> int:
	if str(g["kind"]) == "score":
		return int(s["score"])
	return int((s["got"] as Array)[int(g["t"])])


static func _after_move(s: Dictionary, phases: Array) -> void:
	if goals_met(s):
		s["finished"] = true
		s["won"] = true
		return
	_make_playable(s, phases)
	if int(s["moves_left"]) <= 0:
		if bool(s["rescue_used"]):
			s["finished"] = true
			s["why"] = "moves"
		else:
			s["card_due"] = true
			s["rescue"] = true
	elif int(s["card_every"]) > 0 and int(s["moves_used"]) % int(s["card_every"]) == 0:
		s["card_due"] = true
		s["rescue"] = false


## The history card was answered (correct = true gives +2 moves).
static func card_done(s: Dictionary, correct: bool) -> void:
	if not bool(s["card_due"]):
		return
	if correct:
		s["moves_left"] = int(s["moves_left"]) + BONUS_MOVES
		s["bonus"] = int(s["bonus"]) + BONUS_MOVES
		s["moves_total"] = int(s["moves_total"]) + BONUS_MOVES
	if bool(s["rescue"]):
		s["rescue_used"] = true
	s["card_due"] = false
	s["rescue"] = false
	if int(s["moves_left"]) <= 0 and not bool(s["won"]):
		s["finished"] = true
		s["why"] = "moves"


## Reshuffle when there is no legal move (or a match is already standing). Appends a "shuffle" phase.
static func _make_playable(s: Dictionary, phases: Array = []) -> void:
	var guard := 0
	while guard < 300:
		var ok := (find_matches(s["t"])["cells"] as Dictionary).is_empty() and not valid_moves(s).is_empty()
		if ok:
			return
		guard += 1
		if guard > 150:
			_fill(s)    # extremely unlikely: a brand new board
		else:
			var t: Array = s["t"]
			var sp: Array = s["sp"]
			for i in range(W * H - 1, 0, -1):
				var j := _rnd(s, i + 1)
				var x: int = t[i]
				t[i] = t[j]
				t[j] = x
				x = sp[i]
				sp[i] = sp[j]
				sp[j] = x
		if guard == 1:
			s["shuffles"] = int(s["shuffles"]) + 1
			if not bool(s["norec"]):
				phases.append({"shuffle": true, "clear": [], "chain": 0, "gain": 0, "spawn": []})
	if guard > 0 and not phases.is_empty() and phases.back().has("shuffle"):
		phases.back()["t"] = (s["t"] as Array).duplicate()
		phases.back()["sp"] = (s["sp"] as Array).duplicate()


# ---- result ---------------------------------------------------------------------------------------

static func stars(s: Dictionary) -> int:
	if not bool(s["won"]):
		return 0
	var pct := int(s["moves_left"]) * 100 / maxi(1, int(s["moves_total"]))
	if pct >= STAR3:
		return 3
	if pct >= STAR2:
		return 2
	return 1


static func final_score(s: Dictionary) -> int:
	return int(s["score"]) + (int(s["moves_left"]) * 30 if bool(s["won"]) else 0)


# ---- history cards --------------------------------------------------------------------------------

static func _bad_words(text: String) -> bool:
	var l := text.to_lower()
	for w in ["không phải", "ngoại trừ", "sai?", "tiếng anh", "tiếng việt", "tất cả", "cả hai", "các ý", "ý nào"]:
		if l.contains(w):
			return true
	return false


## Quiz questions that read well as "this claim: true or false?" (4 choices, short, with an explanation).
static func card_pool(quiz: Array) -> Array:
	var out: Array = []
	for q: Dictionary in quiz:
		var qq: Variant = q.get("q", null)
		var chs: Variant = q.get("choices", null)
		if not (qq is Dictionary) or not (chs is Array) or (chs as Array).size() < 2:
			continue
		if not q.has("explain") or not (q["explain"] is Dictionary):
			continue
		var vi := str((qq as Dictionary).get("vi", ""))
		var en := str((qq as Dictionary).get("en", ""))
		if vi == "" or en == "" or vi.length() > 120 or _bad_words(vi):
			continue
		if en.to_lower().contains(" not ") or en.to_lower().contains("except") or en.to_lower().contains("all of"):
			continue
		var good := true
		for c: Variant in chs:
			if not (c is Dictionary) or str(c.get("vi", "")) == "" or str(c.get("en", "")) == "" or str(c["vi"]).length() > 70 or _bad_words(str(c["vi"])):
				good = false
				break
		if good and int(q.get("answer", -1)) >= 0 and int(q["answer"]) < (chs as Array).size():
			out.append(q)
	return out


## One true/false card from a quiz question: shows the question and ONE choice (the right one if truth).
static func make_card(q: Dictionary, truth: bool, pick: int) -> Dictionary:
	var chs: Array = q["choices"]
	var ans := int(q["answer"])
	var ci := ans
	if not truth:
		var wrong: Array = []
		for i in chs.size():
			if i != ans:
				wrong.append(i)
		ci = wrong[absi(pick) % wrong.size()]
	return {"id": str(q.get("id", "")), "q": q["q"], "claim": chs[ci], "truth": truth, "right": chs[ans], "explain": q["explain"]}


# ---- bots (tests) ---------------------------------------------------------------------------------

static func _sim(s: Dictionary) -> Dictionary:
	var c := s.duplicate()
	c["t"] = (s["t"] as Array).duplicate()
	c["sp"] = (s["sp"] as Array).duplicate()
	c["got"] = (s["got"] as Array).duplicate()
	c["norec"] = true
	c["rng"] = int(s["rng"]) * 31 + 7    # a different refill: the bot must not see the future
	return c


static func _value(s: Dictionary, before: Dictionary) -> float:
	var v := 0.0
	for g: Dictionary in s["goals"]:
		var n := float(int(g["n"]))
		var gain := minf(float(progress(s, g)), n) - minf(float(progress(before, g)), n)
		v += 100.0 * gain / n
	v += 0.01 * (int(s["score"]) - int(before["score"]))
	if bool(s["won"]):
		v += 1000.0
	return v


## The move with the best immediate goal progress (the screen's hint uses it too).
static func best_move(s: Dictionary) -> Array:
	var best: Array = []
	var bv := -1.0
	for mv: Array in valid_moves(s):
		var c := _sim(s)
		var r := swap(c, mv[0], mv[1])
		if not bool(r["ok"]):
			continue
		var v := _value(c, s)
		if v > bv:
			bv = v
			best = mv
	return best


## Play a whole game. kind: "first" (first legal move), "smart" (best_move), "random". acc = chance a card is answered right.
static func play_bot(i: int, easy: bool, seed_v: int, kind: String, acc: float = 1.0) -> Dictionary:
	var s := new_game(i, easy, seed_v)
	s["norec"] = true
	var guard := 0
	while not bool(s["finished"]) and guard < 400:
		guard += 1
		if bool(s["card_due"]):
			card_done(s, _rnd(s, 100) < int(acc * 100.0))
			continue
		var mvs: Array = valid_moves(s)
		if mvs.is_empty():
			break
		var mv: Array
		if kind == "smart":
			mv = best_move(s)
			if mv.is_empty():
				mv = mvs[0]
		elif kind == "random":
			mv = mvs[_rnd(s, mvs.size())]
		else:
			mv = mvs[0]
		swap(s, mv[0], mv[1])
	s["guard"] = guard
	return s
