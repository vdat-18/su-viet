extends RefCounted
## "Xep khoi xay thanh" (block puzzle) core. Pure and deterministic given the seed: no nodes, no Save access.
##   const BL := preload("res://src/core/block_logic.gd")
##   var s := BL.new_game("n", 1234)        # mode "n" normal, "e" easy, "d" daily; seed
##   BL.place(s, slot, row, col)            # slot 0..2 of the hand, (row, col) = top-left of the piece's box
##   BL.undo(s)                             # easy mode only (3 undos)
## Data: src/data/block_build.json (milestones = heritage cards, AI draft; points are game numbers).
##
## Rules (all integers):
##  - 8x8 grid. Each turn the hand holds 3 pieces (1-5 cells). A full row or column is cleared (both at once).
##  - Fair deal: at least one piece of every new hand fits somewhere (easy mode: at least two).
##    If no piece of the pool fits at all, the grid is really full and the game is over.
##  - Score for a move = cells placed + (if n lines cleared) 10*n*n + 5*(combo-1), combo = clearing moves in a row.
##  - The game ends when none of the pieces left in the hand fits.
##  - Milestones (see the json) open heritage cards; stars: score >= milestone 1 / 2 / 3.
## Save keys (used by the screen): bb_best {"n"|"e"|"d": score}, bb_daily {"YYYYMMDD": score}, bb_cards [ids], bb_mode.

const PATH := "res://src/data/block_build.json"
const N := 8
const HAND := 3
const UNDOS_EASY := 3
const MAX_STACK := 6

## Base shapes as [row, col] cells; every distinct rotation / mirror is generated below.
const BASE := {
	"mono": [[0, 0]],
	"domino": [[0, 0], [0, 1]],
	"i3": [[0, 0], [0, 1], [0, 2]],
	"l3": [[0, 0], [1, 0], [1, 1]],
	"o2": [[0, 0], [0, 1], [1, 0], [1, 1]],
	"i4": [[0, 0], [0, 1], [0, 2], [0, 3]],
	"l4": [[0, 0], [1, 0], [2, 0], [2, 1]],
	"j4": [[0, 1], [1, 1], [2, 1], [2, 0]],
	"t4": [[0, 0], [0, 1], [0, 2], [1, 1]],
	"s4": [[0, 1], [0, 2], [1, 0], [1, 1]],
	"z4": [[0, 0], [0, 1], [1, 1], [1, 2]],
	"i5": [[0, 0], [0, 1], [0, 2], [0, 3], [0, 4]],
	"v5": [[0, 0], [1, 0], [2, 0], [2, 1], [2, 2]],
}
## Base shapes that get all four rotations (the others are listed by hand above or rotate only as needed).
const EASY_BASES := ["mono", "domino", "i3", "l3", "o2", "i4"]

static var _cache: Dictionary = {}
static var _shapes: Array = []
static var _pool_n: Array = []
static var _pool_e: Array = []


static func data() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
	return _cache


static func milestones() -> Array:
	return data().get("cards", [])


static func facts(i: int) -> Array:
	var c: Array = milestones()
	return (c[i].get("facts", []) if i >= 0 and i < c.size() else [])


# ---- shapes ---------------------------------------------------------------------------------------

static func _norm(cells: Array) -> Array:
	var mr := 99
	var mc := 99
	for c in cells:
		mr = mini(mr, int(c[0]))
		mc = mini(mc, int(c[1]))
	var out: Array = []
	for c in cells:
		out.append([int(c[0]) - mr, int(c[1]) - mc])
	out.sort()
	return out


static func _rot(cells: Array) -> Array:
	var out: Array = []
	for c in cells:
		out.append([int(c[1]), -int(c[0])])
	return _norm(out)


static func _build() -> void:
	if not _shapes.is_empty():
		return
	var seen := {}
	for base: String in BASE:
		var cur: Array = _norm(BASE[base])
		for k in 4:
			var key := str(cur)
			if not seen.has(key):
				seen[key] = true
				_shapes.append({"cells": cur, "base": base})
			cur = _rot(cur)
	for i in _shapes.size():
		_pool_n.append(i)
		if EASY_BASES.has(str(_shapes[i]["base"])):
			_pool_e.append(i)


## Number of distinct shapes; shape(i) = array of [row, col].
static func shape_count() -> int:
	_build()
	return _shapes.size()


static func shape(i: int) -> Array:
	_build()
	return _shapes[i]["cells"]


static func shape_base(i: int) -> String:
	_build()
	return str(_shapes[i]["base"])


static func pool(mode: String) -> Array:
	_build()
	return _pool_e if mode == "e" else _pool_n


static func dims(i: int) -> Vector2i:
	var h := 0
	var w := 0
	for c in shape(i):
		h = maxi(h, int(c[0]) + 1)
		w = maxi(w, int(c[1]) + 1)
	return Vector2i(w, h)


## Tile pattern (1..3) used when drawing a shape: not only a colour, so it also reads in grey.
static func tile_of(i: int) -> int:
	var n := shape(i).size()
	return 1 if n <= 2 else (2 if n <= 4 else 3)


# ---- grid -----------------------------------------------------------------------------------------

static func can_place(grid: Array, i: int, r: int, c: int) -> bool:
	for cell in shape(i):
		var rr := r + int(cell[0])
		var cc := c + int(cell[1])
		if rr < 0 or rr >= N or cc < 0 or cc >= N or int(grid[rr * N + cc]) != 0:
			return false
	return true


static func fits_anywhere(grid: Array, i: int) -> bool:
	var d := dims(i)
	for r in range(0, N - d.y + 1):
		for c in range(0, N - d.x + 1):
			if can_place(grid, i, r, c):
				return true
	return false


static func filled(grid: Array) -> int:
	var n := 0
	for v in grid:
		if int(v) != 0:
			n += 1
	return n


## Rows and columns that are full right now.
static func full_lines(grid: Array) -> Dictionary:
	var rows: Array = []
	var cols: Array = []
	for r in N:
		var ok := true
		for c in N:
			if int(grid[r * N + c]) == 0:
				ok = false
				break
		if ok:
			rows.append(r)
	for c in N:
		var ok2 := true
		for r in N:
			if int(grid[r * N + c]) == 0:
				ok2 = false
				break
		if ok2:
			cols.append(c)
	return {"rows": rows, "cols": cols}


# ---- rng (integers only, so every platform agrees) ------------------------------------------------

static func _next(s: Dictionary, n: int) -> int:
	s["r"] = int(s["r"]) * 6364136223846793005 + 1442695040888963407
	return int((int(s["r"]) >> 33) & 0x7fffffff) % n


# ---- game -----------------------------------------------------------------------------------------

static func new_game(mode: String, seed_value: int) -> Dictionary:
	_build()
	var grid: Array = []
	grid.resize(N * N)
	grid.fill(0)
	var s := {
		"mode": mode, "seed": seed_value, "r": seed_value * 2654435761 + 97,
		"grid": grid, "hand": [-1, -1, -1], "score": 0, "combo": 0, "lines": 0, "moves": 0, "best_clear": 0,
		"undos": UNDOS_EASY if mode == "e" else 0, "stack": [], "over": false, "last": {},
	}
	for k in 3:
		_next(s, 7)
	deal(s)
	return s


## Fills the hand with 3 pieces; guarantees fairness (see the header).
static func deal(s: Dictionary) -> void:
	var mode := str(s["mode"])
	var pl: Array = pool(mode)
	var need := 2 if mode == "e" else 1
	var grid: Array = s["grid"]
	var hand: Array = [-1, -1, -1]
	# first try hard to give three placeable pieces, then two, then the guaranteed minimum
	for want in [3, 3, 2, need]:
		for attempt in 12:
			for k in 3:
				hand[k] = _pick(s, pl)
			var fit := 0
			for k in 3:
				if fits_anywhere(grid, int(hand[k])):
					fit += 1
			if fit >= maxi(want, need):
				s["hand"] = hand
				return
	# fall back: force the missing number of fitting pieces, scanning the pool from a random start
	var fit2 := 0
	for k in 3:
		if fits_anywhere(grid, int(hand[k])):
			fit2 += 1
	var start := _next(s, pl.size())
	var k2 := 0
	while fit2 < need and k2 < 3:
		for j in pl.size():
			var cand: int = int(pl[(start + j) % pl.size()])
			if fits_anywhere(grid, cand):
				if not fits_anywhere(grid, int(hand[k2])):
					fit2 += 1
				hand[k2] = cand
				break
		k2 += 1
	s["hand"] = hand
	if not _any_fits(s):
		s["over"] = true


## Two draws, keep the smaller piece: big pieces stay possible but are rarer (kinder to young players).
static func _pick(s: Dictionary, pl: Array) -> int:
	var a: int = int(pl[_next(s, pl.size())])
	var b: int = int(pl[_next(s, pl.size())])
	return a if shape(a).size() <= shape(b).size() else b


static func _any_fits(s: Dictionary) -> bool:
	for k in 3:
		var p: int = int((s["hand"] as Array)[k])
		if p >= 0 and fits_anywhere(s["grid"], p):
			return true
	return false


## Piece slots that can still be placed somewhere.
static func playable(s: Dictionary) -> Array:
	var out: Array = []
	for k in 3:
		var p: int = int((s["hand"] as Array)[k])
		if p >= 0 and fits_anywhere(s["grid"], p):
			out.append(k)
	return out


## Places the piece of hand slot `slot` with its box's top-left at (r, c). Returns "" or a refusal code.
static func place(s: Dictionary, slot: int, r: int, c: int) -> String:
	if bool(s["over"]):
		return "over"
	if slot < 0 or slot > 2:
		return "slot"
	var hand: Array = s["hand"]
	var p: int = int(hand[slot])
	if p < 0:
		return "used"
	var grid: Array = s["grid"]
	if not can_place(grid, p, r, c):
		return "blocked"
	_push_undo(s)
	var v := tile_of(p)
	for cell in shape(p):
		grid[(r + int(cell[0])) * N + c + int(cell[1])] = v
	hand[slot] = -1
	var fl := full_lines(grid)
	var rows: Array = fl["rows"]
	var cols: Array = fl["cols"]
	var n := rows.size() + cols.size()
	var cleared: Array = []
	for rr in rows:
		for cc in N:
			cleared.append(int(rr) * N + cc)
	for cc2 in cols:
		for rr2 in N:
			var idx: int = rr2 * N + int(cc2)
			if not cleared.has(idx):
				cleared.append(idx)
	for idx2 in cleared:
		grid[int(idx2)] = 0
	var gain := shape(p).size()
	if n > 0:
		s["combo"] = int(s["combo"]) + 1
		gain += 10 * n * n + 5 * (int(s["combo"]) - 1)
		s["lines"] = int(s["lines"]) + n
		s["best_clear"] = maxi(int(s["best_clear"]), n)
	else:
		s["combo"] = 0
	s["score"] = int(s["score"]) + gain
	s["moves"] = int(s["moves"]) + 1
	s["last"] = {"rows": rows, "cols": cols, "cleared": cleared, "gain": gain, "n": n, "combo": int(s["combo"])}
	if hand[0] < 0 and hand[1] < 0 and hand[2] < 0:
		deal(s)
	elif not _any_fits(s):
		s["over"] = true
	return ""


static func _push_undo(s: Dictionary) -> void:
	if int(s["undos"]) <= 0 and str(s["mode"]) != "e":
		return
	var st: Array = s["stack"]
	st.append({
		"grid": (s["grid"] as Array).duplicate(), "hand": (s["hand"] as Array).duplicate(), "score": s["score"],
		"combo": s["combo"], "lines": s["lines"], "moves": s["moves"], "best_clear": s["best_clear"], "r": s["r"],
	})
	while st.size() > MAX_STACK:
		st.pop_front()


static func can_undo(s: Dictionary) -> bool:
	return int(s["undos"]) > 0 and not (s["stack"] as Array).is_empty()


## Takes back the last move (also after a game over). Returns false when none is left.
static func undo(s: Dictionary) -> bool:
	if not can_undo(s):
		return false
	var st: Array = s["stack"]
	var snap: Dictionary = st.pop_back()
	for k: String in ["grid", "hand"]:
		s[k] = (snap[k] as Array).duplicate()
	for k2: String in ["score", "combo", "lines", "moves", "best_clear", "r"]:
		s[k2] = snap[k2]
	s["undos"] = int(s["undos"]) - 1
	s["over"] = false
	s["last"] = {}
	return true


# ---- milestones / stars ---------------------------------------------------------------------------

## How many heritage cards the score has opened (0..4).
static func cards_open(score: int) -> int:
	var n := 0
	for c: Dictionary in milestones():
		if score >= int(c["score"]):
			n += 1
	return n


static func stars(score: int) -> int:
	return mini(3, cards_open(score))


static func next_goal(score: int) -> int:
	for c: Dictionary in milestones():
		if score < int(c["score"]):
			return int(c["score"])
	return 0


static func daily_seed(y: int, m: int, d: int) -> int:
	return y * 10000 + m * 100 + d


# ---- bots (tests) ---------------------------------------------------------------------------------

## Every legal move as [slot, r, c].
static func moves(s: Dictionary) -> Array:
	var out: Array = []
	if bool(s["over"]):
		return out
	for k in 3:
		var p: int = int((s["hand"] as Array)[k])
		if p < 0:
			continue
		var d := dims(p)
		for r in range(0, N - d.y + 1):
			for c in range(0, N - d.x + 1):
				if can_place(s["grid"], p, r, c):
					out.append([k, r, c])
	return out


## One bot move. skill 0 = random legal move; skill 1 = greedy (most lines, fewest holes, fewest filled cells).
## Returns false when the game is over.
static func bot_move(s: Dictionary, rng: RandomNumberGenerator, skill: float) -> bool:
	var mv := moves(s)
	if mv.is_empty():
		return false
	var pick: Array = mv[rng.randi() % mv.size()]
	if skill > 0.0 and rng.randf() < skill:
		var best := -1.0e9
		for m: Array in mv:
			var v := _eval(s, m)
			if v > best:
				best = v
				pick = m
	return place(s, int(pick[0]), int(pick[1]), int(pick[2])) == ""


static func _eval(s: Dictionary, m: Array) -> float:
	var g: Array = (s["grid"] as Array).duplicate()
	var p: int = int((s["hand"] as Array)[int(m[0])])
	for cell in shape(p):
		g[(int(m[1]) + int(cell[0])) * N + int(m[2]) + int(cell[1])] = 1
	var fl := full_lines(g)
	var n: int = (fl["rows"] as Array).size() + (fl["cols"] as Array).size()
	for r in fl["rows"]:
		for c in N:
			g[int(r) * N + c] = 0
	for c2 in fl["cols"]:
		for r2 in N:
			g[r2 * N + int(c2)] = 0
	var holes := 0
	for r3 in N:
		for c3 in N:
			if int(g[r3 * N + c3]) != 0:
				continue
			var closed := 0
			var cl := [false, false, false, false]
			var di := 0
			for dd in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var rr: int = r3 + int(dd[0])
				var cc: int = c3 + int(dd[1])
				if rr < 0 or rr >= N or cc < 0 or cc >= N or int(g[rr * N + cc]) != 0:
					closed += 1
					cl[di] = true
				di += 1
			if closed >= 4:
				holes += 4
			elif closed == 3:
				holes += 2
			elif closed == 2 and ((cl[0] and cl[1]) or (cl[2] and cl[3])):
				holes += 1
	var lines := 0
	for a in N:
		var rc := 0
		var cc2 := 0
		for b in N:
			rc += 1 if int(g[a * N + b]) != 0 else 0
			cc2 += 1 if int(g[b * N + a]) != 0 else 0
		lines += rc * rc + cc2 * cc2
	return 30.0 * n - 3.0 * holes - 0.5 * filled(g) + 0.35 * lines
