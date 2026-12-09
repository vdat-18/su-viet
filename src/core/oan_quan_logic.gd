extends RefCounted
## "O an quan" core (traditional Vietnamese board game, 2 players). Pure and deterministic: no nodes, no Save.
##   const OQ := preload("res://src/core/oan_quan_logic.gd")
##   var s := OQ.new_game()
##   for m in OQ.legal_moves(s): ...                  # m = Vector2i(cell, dir), dir is +1 or -1
##   var ev := OQ.apply_move(s, cell, dir)            # events for the sowing animation
##   var m := OQ.ai_move(s, OQ.HARD, rng)             # AI choice
##
## Board: ring of 12 cells. 0 = big (quan) square, 1..5 = player 0 small squares, 6 = big square,
## 7..11 = player 1 small squares. Neighbours wrap (11 is next to 0, 5 is next to 6).
## Rules implemented (common version, see docs/research/folk_games.md):
##  - Start: 5 dan (small stones) in each small square, 1 quan (big stone) in each big square. A quan is worth 10 dan.
##  - A move: take ALL stones of one of your own small squares, choose a direction, sow one per square.
##  - After the last stone: if the next square is a filled small square, pick it up and keep sowing.
##    If the next square is a filled big square, the turn ends (a big square is never picked up).
##    If the next square is empty and the one after it is filled, capture that whole square (dan and quan);
##    then, if again an empty square is followed by a filled one, capture that too. Two empties in a row, or an
##    empty square followed by nothing, end the turn ("mat luot").
##  - If all 5 of your squares are empty at the start of your turn, you put 1 dan in each, paying 5 dan from your
##    captures; if you have fewer, the rest is borrowed from the opponent's captures and is paid back at scoring.
##    If even borrowing is impossible, the game ends.
##  - The game ends when both quan are captured; dan still on the board go to the owner of that side (dan in a big
##    square go to the player who ended the game). Higher score (dan + 10 per quan, minus debt) wins.
##  - Game-only safety cap: after MAX_PLIES moves the game is scored as it stands (stones on a side go to its owner).
## State: {c: cells dan, q: cells quan, pts: dan captured per player, qs: quan captured per player,
##         debt: borrowed per player, turn, finished, plies, winner (-1 draw/none), end_reason}

const EASY := 0
const MEDIUM := 1
const HARD := 2
const QUAN_VALUE := 10
const MAX_PLIES := 300
const MAX_ROUNDS := 200      # safety cap on picks in one move
const HARD_NODES := 1000     # node budget of the hard AI (deterministic)
const WIN := 100000


static func new_game() -> Dictionary:
	var c := PackedInt32Array([0, 5, 5, 5, 5, 5, 0, 5, 5, 5, 5, 5])
	var q := PackedInt32Array([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0])
	return {"c": c, "q": q, "pts": PackedInt32Array([0, 0]), "qs": PackedInt32Array([0, 0]),
		"debt": PackedInt32Array([0, 0]), "turn": 0, "finished": false, "plies": 0, "winner": -1, "end_reason": ""}


## Custom position for lessons and tests. cells = 12 dan counts, quans = 12 quan counts (0/1).
static func custom(cells: Array, quans: Array, turn: int = 0, pts: Array = [0, 0], qs: Array = [0, 0]) -> Dictionary:
	var s := new_game()
	s["c"] = PackedInt32Array(cells)
	s["q"] = PackedInt32Array(quans)
	s["turn"] = turn
	s["pts"] = PackedInt32Array(pts)
	s["qs"] = PackedInt32Array(qs)
	return s


static func clone(s: Dictionary) -> Dictionary:
	return {"c": (s["c"] as PackedInt32Array).duplicate(), "q": (s["q"] as PackedInt32Array).duplicate(),
		"pts": (s["pts"] as PackedInt32Array).duplicate(), "qs": (s["qs"] as PackedInt32Array).duplicate(),
		"debt": (s["debt"] as PackedInt32Array).duplicate(), "turn": s["turn"], "finished": s["finished"],
		"plies": s["plies"], "winner": s["winner"], "end_reason": s["end_reason"]}


static func is_big(i: int) -> bool:
	return i == 0 or i == 6


## Owner of a small square (0 or 1); -1 for big squares.
static func owner_of(i: int) -> int:
	if i >= 1 and i <= 5:
		return 0
	if i >= 7 and i <= 11:
		return 1
	return -1


static func _filled(c: PackedInt32Array, q: PackedInt32Array, i: int) -> bool:
	return c[i] > 0 or q[i] > 0


static func side_stones(s: Dictionary, p: int) -> int:
	var t := 0
	var base := 1 if p == 0 else 7
	for i in 5:
		t += int(s["c"][base + i])
	return t


## Score of player p = dan + 10 per quan, minus debt, plus what the other player owes back.
static func total(s: Dictionary, p: int) -> int:
	var o := 1 - p
	return int(s["pts"][p]) + QUAN_VALUE * int(s["qs"][p]) - int(s["debt"][p]) + int(s["debt"][o])


static func legal_moves(s: Dictionary) -> Array:
	var out: Array = []
	if bool(s["finished"]):
		return out
	var p: int = s["turn"]
	var base := 1 if p == 0 else 7
	for i in 5:
		if int(s["c"][base + i]) > 0:
			out.append(Vector2i(base + i, 1))
			out.append(Vector2i(base + i, -1))
	return out


## Cells a player may pick up now.
static func movable_cells(s: Dictionary) -> Array:
	var out: Array = []
	for m in legal_moves(s):
		if not out.has((m as Vector2i).x):
			out.append((m as Vector2i).x)
	return out


# ---- the move -------------------------------------------------------------------------------------

## Play (cell, dir) for the player to move. Returns events (Array of Dictionary) or [] if the move is illegal.
## Event kinds: pick{i,n}  drop{i}  cap{i,dan,quan,p}  refill{p,own,borrow}  sweep{}  end{reason}
static func apply_move(s: Dictionary, cell: int, dir: int) -> Array:
	var ev: Array = []
	if not _do_move(s, cell, dir, ev):
		return []
	return ev


static func _do_move(s: Dictionary, cell: int, dir: int, ev: Variant) -> bool:
	if bool(s["finished"]) or (dir != 1 and dir != -1) or cell < 0 or cell > 11:
		return false
	var p: int = s["turn"]
	if owner_of(cell) != p or int(s["c"][cell]) <= 0:
		return false
	var c: PackedInt32Array = s["c"]
	var q: PackedInt32Array = s["q"]
	var pos := cell
	var n := c[pos]
	c[pos] = 0
	if ev != null:
		(ev as Array).append({"k": "pick", "i": pos, "n": n})
	var rounds := 0
	var running := true
	while running:
		while n > 0:
			pos = (pos + dir + 12) % 12
			c[pos] += 1
			n -= 1
			if ev != null:
				(ev as Array).append({"k": "drop", "i": pos})
		var nxt := (pos + dir + 12) % 12
		if _filled(c, q, nxt):
			rounds += 1
			if is_big(nxt) or rounds > MAX_ROUNDS:
				break
			n = c[nxt]
			c[nxt] = 0
			pos = nxt
			if ev != null:
				(ev as Array).append({"k": "pick", "i": pos, "n": n})
			continue
		# next square is empty: capture the filled one behind it, then chain
		var guard := 0
		while guard < 12:
			guard += 1
			var tgt := (nxt + dir + 12) % 12
			if not _filled(c, q, nxt) and _filled(c, q, tgt):
				var d: int = c[tgt]
				var qq: int = q[tgt]
				c[tgt] = 0
				q[tgt] = 0
				s["pts"][p] += d
				s["qs"][p] += qq
				if ev != null:
					(ev as Array).append({"k": "cap", "i": tgt, "dan": d, "quan": qq, "p": p})
				pos = tgt
				nxt = (pos + dir + 12) % 12
			else:
				break
		running = false
	s["plies"] += 1
	_after_move(s, p, ev)
	return true


static func _after_move(s: Dictionary, p: int, ev: Variant) -> void:
	var q: PackedInt32Array = s["q"]
	if q[0] == 0 and q[6] == 0:
		_finish(s, p, "quan", ev)
		return
	if int(s["plies"]) >= MAX_PLIES:
		_finish(s, -1, "cap", ev)
		return
	s["turn"] = 1 - p
	var np: int = s["turn"]
	if side_stones(s, np) == 0:
		var own := mini(int(s["pts"][np]), 5)
		var borrow := 5 - own
		if int(s["pts"][1 - np]) < borrow:
			_finish(s, p, "stuck", ev)
			return
		s["pts"][np] -= own
		if borrow > 0:
			s["pts"][1 - np] -= borrow
			s["debt"][np] += borrow
		var base := 1 if np == 0 else 7
		for i in 5:
			s["c"][base + i] = 1
		if ev != null:
			(ev as Array).append({"k": "refill", "p": np, "own": own, "borrow": borrow})


## Ends the game. big_owner gets dan left in big squares (and quan left there); -1 = discarded.
static func _finish(s: Dictionary, big_owner: int, reason: String, ev: Variant) -> void:
	var c: PackedInt32Array = s["c"]
	for i in 12:
		var o := owner_of(i)
		if o >= 0:
			s["pts"][o] += c[i]
		elif big_owner >= 0:
			s["pts"][big_owner] += c[i]
			s["qs"][big_owner] += int(s["q"][i])
		c[i] = 0
		if o < 0:
			s["q"][i] = 0
	s["finished"] = true
	s["end_reason"] = reason
	var a := total(s, 0)
	var b := total(s, 1)
	s["winner"] = 0 if a > b else (1 if b > a else -1)
	if ev != null:
		(ev as Array).append({"k": "sweep"})
		(ev as Array).append({"k": "end", "reason": reason})


## Applies one animation event to a copy of the state before the move (display only). The hand is s["hand"].
static func apply_event(s: Dictionary, e: Dictionary) -> void:
	match str(e["k"]):
		"pick":
			s["c"][int(e["i"])] = 0
			s["hand"] = int(e["n"])
		"drop":
			s["c"][int(e["i"])] += 1
			s["hand"] = maxi(0, int(s.get("hand", 0)) - 1)
		"cap":
			var i := int(e["i"])
			s["c"][i] = 0
			s["q"][i] = 0
			s["pts"][int(e["p"])] += int(e["dan"])
			s["qs"][int(e["p"])] += int(e["quan"])
		"refill":
			var np := int(e["p"])
			s["pts"][np] -= int(e["own"])
			if int(e["borrow"]) > 0:
				s["pts"][1 - np] -= int(e["borrow"])
				s["debt"][np] += int(e["borrow"])
			var base := 1 if np == 0 else 7
			for k in 5:
				s["c"][base + k] = 1


# ---- AI -------------------------------------------------------------------------------------------

## Returns Vector2i(cell, dir) or Vector2i(-1, 0) when there is no move.
static func ai_move(s: Dictionary, level: int, rng: RandomNumberGenerator) -> Vector2i:
	var moves := legal_moves(s)
	if moves.is_empty():
		return Vector2i(-1, 0)
	if level <= EASY:
		return moves[rng.randi() % moves.size()]
	var me: int = s["turn"]
	if level == MEDIUM:
		var best := -WIN * 10
		var pick: Array = []
		for m in moves:
			var t := clone(s)
			_do_move(t, (m as Vector2i).x, (m as Vector2i).y, null)
			var v := _eval(t, me)
			if v > best:
				best = v
				pick = [m]
			elif v == best:
				pick.append(m)
		return pick[rng.randi() % pick.size()]
	# hard: alpha-beta with a node budget (iterative deepening)
	var chosen: Vector2i = moves[0]
	var ctx := {"nodes": 0}
	for depth in range(2, 9):
		ctx["nodes"] = 0
		ctx["out"] = false
		var best_m: Vector2i = chosen
		var best_v := -WIN * 10
		var alpha := -WIN * 10
		for m in _ordered(s, moves):
			var t := clone(s)
			_do_move(t, (m as Vector2i).x, (m as Vector2i).y, null)
			var v := _search(t, depth - 1, alpha, WIN * 10, me, ctx)
			if bool(ctx["out"]):
				break
			if v > best_v:
				best_v = v
				best_m = m
			alpha = maxi(alpha, best_v)
		if bool(ctx["out"]):
			break
		chosen = best_m
		if absi(best_v) >= WIN - 100:
			break
	return chosen


static func _ordered(s: Dictionary, moves: Array) -> Array:
	var scored: Array = []
	for m in moves:
		var t := clone(s)
		_do_move(t, (m as Vector2i).x, (m as Vector2i).y, null)
		scored.append([_eval(t, int(s["turn"])), m])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	var out: Array = []
	for e in scored:
		out.append(e[1])
	return out


## Evaluation from the view of player me: score difference plus a small weight on stones still on my side.
static func _eval(s: Dictionary, me: int) -> int:
	var o := 1 - me
	if bool(s["finished"]):
		var d := total(s, me) - total(s, o)
		return WIN + d if d > 0 else (-WIN + d if d < 0 else 0)
	return (total(s, me) - total(s, o)) * 4 + side_stones(s, me) - side_stones(s, o) \
		+ QUAN_VALUE * 2 * (int(s["qs"][me]) - int(s["qs"][o]))


static func _search(s: Dictionary, depth: int, alpha: int, beta: int, me: int, ctx: Dictionary) -> int:
	ctx["nodes"] += 1
	if int(ctx["nodes"]) > HARD_NODES:
		ctx["out"] = true
		return 0
	if depth <= 0 or bool(s["finished"]):
		return _eval(s, me)
	var moves := legal_moves(s)
	if moves.is_empty():
		return _eval(s, me)
	var maxing: bool = int(s["turn"]) == me
	var best := -WIN * 10 if maxing else WIN * 10
	for m in moves:
		var t := clone(s)
		_do_move(t, (m as Vector2i).x, (m as Vector2i).y, null)
		var v := _search(t, depth - 1, alpha, beta, me, ctx)
		if bool(ctx["out"]):
			return 0
		if maxing:
			best = maxi(best, v)
			alpha = maxi(alpha, best)
		else:
			best = mini(best, v)
			beta = mini(beta, best)
		if alpha >= beta:
			break
	return best
