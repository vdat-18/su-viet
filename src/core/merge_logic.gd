extends RefCounted
## "Gop qua thoi ky" (merge through the eras) core: a 4x4 merge game (2048 rules). Pure and deterministic given the seed.
##   const MG := preload("res://src/core/merge_logic.gd")
##   var s := MG.new_game(0, false, 1234)   # chain index, easy mode, seed
##   var r := MG.play(s, MG.LEFT)           # slide + spawn; r = {moved, anim, merged, spawn, new_level, rescued, over}
## Two tiles of the same level merge into the next level (value 2^level). A tile never merges twice in one move, and the
## top level does not merge (reaching it ends the game).
## Modes: normal = the game ends when no move is left. Easy ("thu thai") = no game over: when stuck, the smallest tiles are
## swept away; plus 3 undos. Both modes end at the top level or after MAX_MOVES moves, or when the player ends the game.
## Data: src/data/merge_eras.json (chains of historical objects, AI draft, needs a teacher's review).
## Save keys (used by the screen): mge_unlocked {chain id: bit mask of reached levels}, mge_stars {"n_c1"/"e_c1": 0-3},
## mge_best {same keys: score}, mge_easy (bool).

const PATH := "res://src/data/merge_eras.json"
const N := 4
const CELLS := 16
const UP := 0
const RIGHT := 1
const DOWN := 2
const LEFT := 3
const MAX_MOVES := 1500
const UNDO_MAX := 3
const P_LEVEL2 := 10     ## percent chance that a new tile is level 2 instead of level 1

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
	return _cache


static func chains() -> Array:
	return data().get("chains", [])


static func chain_count() -> int:
	return chains().size()


static func chain(ci: int) -> Dictionary:
	var c: Array = chains()
	return c[clampi(ci, 0, c.size() - 1)] if not c.is_empty() else {}


static func level_count(ci: int) -> int:
	return (chain(ci).get("levels", []) as Array).size()


static func level_info(ci: int, lv: int) -> Dictionary:
	var l: Array = chain(ci).get("levels", [])
	return l[lv - 1] if lv >= 1 and lv <= l.size() else {}


## Value of a tile (2^level): the merge invariant counts these.
static func value(lv: int) -> int:
	return 0 if lv <= 0 else (1 << lv)


## Level the player must reach: top - 2 in normal mode, top - 3 in easy mode. One star for it, one more per extra level.
static func target_for(top: int, easy: bool) -> int:
	return maxi(3, top - (3 if easy else 2))


# ---- new game ------------------------------------------------------------------------------------

static func new_game(ci: int, easy: bool = false, seed_value: int = 1) -> Dictionary:
	var top := level_count(ci)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var s := {
		"ci": ci, "id": str(chain(ci).get("id", "c")), "easy": easy, "top": top, "target": target_for(top, easy),
		"board": [], "rng": rng, "score": 0, "moves": 0, "best": 1, "undo_left": UNDO_MAX if easy else 0,
		"snaps": [], "rescues": 0, "finished": false, "won": false, "why": "", "spawn": -1,
	}
	(s["board"] as Array).resize(CELLS)
	(s["board"] as Array).fill(0)
	_spawn(s)
	_spawn(s)
	s["spawn"] = -1
	s["best"] = max_level(s["board"])
	return s


static func max_level(b: Array) -> int:
	var m := 0
	for v in b:
		m = maxi(m, int(v))
	return m


static func total_value(b: Array) -> int:
	var t := 0
	for v in b:
		t += value(int(v))
	return t


static func empties(b: Array) -> int:
	var n := 0
	for v in b:
		if int(v) == 0:
			n += 1
	return n


## Put a new tile (90% level 1, else level 2) in a random empty cell. Returns its cell or -1 if the board is full.
static func _spawn(s: Dictionary) -> int:
	var b: Array = s["board"]
	var free: Array = []
	for i in CELLS:
		if int(b[i]) == 0:
			free.append(i)
	if free.is_empty():
		return -1
	var rng: RandomNumberGenerator = s["rng"]
	var cell: int = free[rng.randi_range(0, free.size() - 1)]
	b[cell] = 2 if rng.randi_range(0, 99) < P_LEVEL2 else 1
	s["spawn"] = cell
	return cell


# ---- sliding -------------------------------------------------------------------------------------

## Cell indices of line `k` listed from the edge the tiles move toward.
static func line_cells(dir: int, k: int) -> Array:
	match dir:
		UP:
			return [k, k + 4, k + 8, k + 12]
		RIGHT:
			return [k * 4 + 3, k * 4 + 2, k * 4 + 1, k * 4]
		DOWN:
			return [k + 12, k + 8, k + 4, k]
	return [k * 4, k * 4 + 1, k * 4 + 2, k * 4 + 3]


## Slide `b` one move. Returns {board (new), gain (score), moved, anim ([from, to, level] per tile), merged (cells)}.
## `rec` false skips the animation data (bots).
static func slide(b: Array, dir: int, top: int, rec: bool = true) -> Dictionary:
	var out: Array = b.duplicate()
	var gain := 0
	var anim: Array = []
	var merged: Array = []
	for k in N:
		var cells := line_cells(dir, k)
		var slot := 0
		var last_lv := 0       # level of the tile waiting in the last slot, 0 if it already merged
		var last_cell := -1    # destination cell of that slot
		var placed: Array = [0, 0, 0, 0]
		for j in N:
			var from: int = cells[j]
			var lv := int(b[from])
			if lv == 0:
				continue
			if last_lv == lv and lv < top:
				var dest: int = last_cell
				placed[slot - 1] = lv + 1
				gain += value(lv + 1)
				last_lv = 0
				if rec:
					anim.append([from, dest, lv])
					merged.append(dest)
			else:
				var dest2: int = cells[slot]
				placed[slot] = lv
				last_lv = lv
				last_cell = dest2
				slot += 1
				if rec:
					anim.append([from, dest2, lv])
		for j in N:
			out[cells[j]] = placed[j]
	return {"board": out, "gain": gain, "moved": out != b, "anim": anim, "merged": merged}


static func can_move(b: Array, top: int) -> bool:
	for i in CELLS:
		var lv := int(b[i])
		if lv == 0:
			return true
		if lv >= top:
			continue
		if i % N < N - 1 and int(b[i + 1]) == lv:
			return true
		if i < CELLS - N and int(b[i + N]) == lv:
			return true
	return false


## One player move: slide, then a new tile. Does nothing (moved = false) when the slide changes nothing.
static func play(s: Dictionary, dir: int) -> Dictionary:
	var res := {"moved": false, "anim": [], "merged": [], "spawn": -1, "new_level": 0, "rescued": false, "over": false}
	if bool(s["finished"]):
		res["over"] = true
		return res
	var top := int(s["top"])
	var r := slide(s["board"], dir, top, true)
	if not bool(r["moved"]):
		return res
	if bool(s["easy"]):
		_push_snap(s)
	var prev_best := int(s["best"])
	s["board"] = r["board"]
	s["score"] = int(s["score"]) + int(r["gain"])
	s["moves"] = int(s["moves"]) + 1
	s["spawn"] = -1
	_spawn(s)
	res["moved"] = true
	res["anim"] = r["anim"]
	res["merged"] = r["merged"]
	res["spawn"] = int(s["spawn"])
	var mx := max_level(s["board"])
	if mx > prev_best:
		s["best"] = mx
		res["new_level"] = mx
	if int(s["best"]) >= top:
		_finish(s, "top")
	elif int(s["moves"]) >= MAX_MOVES:
		_finish(s, "cap")
	elif not can_move(s["board"], top):
		if bool(s["easy"]):
			_rescue(s)
			res["rescued"] = true
		else:
			_finish(s, "stuck")
	res["over"] = bool(s["finished"])
	return res


## Easy mode, no move left: sweep away every tile of the smallest level on the board (never the top tile).
static func _rescue(s: Dictionary) -> void:
	var b: Array = s["board"]
	var lo := 99
	for v in b:
		if int(v) > 0:
			lo = mini(lo, int(v))
	for i in CELLS:
		if int(b[i]) == lo:
			b[i] = 0
	s["rescues"] = int(s["rescues"]) + 1
	if not can_move(b, int(s["top"])):   # cannot happen (a swept cell is empty) but never leave a dead board
		_finish(s, "stuck")


## End the game now ("quit": the player pressed Done). Safe to call twice.
static func finish(s: Dictionary, why: String = "quit") -> void:
	if not bool(s["finished"]):
		_finish(s, why)


static func _finish(s: Dictionary, why: String) -> void:
	s["finished"] = true
	s["why"] = why
	s["won"] = int(s["best"]) >= int(s["target"])


# ---- undo (easy mode) ----------------------------------------------------------------------------

static func _push_snap(s: Dictionary) -> void:
	var snaps: Array = s["snaps"]
	snaps.append({"board": (s["board"] as Array).duplicate(), "score": s["score"], "moves": s["moves"], "rng": (s["rng"] as RandomNumberGenerator).state})
	while snaps.size() > UNDO_MAX:
		snaps.pop_front()


static func can_undo(s: Dictionary) -> bool:
	return bool(s["easy"]) and not bool(s["finished"]) and int(s["undo_left"]) > 0 and not (s["snaps"] as Array).is_empty()


static func undo(s: Dictionary) -> bool:
	if not can_undo(s):
		return false
	var snap: Dictionary = (s["snaps"] as Array).pop_back()
	s["board"] = snap["board"]
	s["score"] = snap["score"]
	s["moves"] = snap["moves"]
	(s["rng"] as RandomNumberGenerator).state = int(snap["rng"])
	s["undo_left"] = int(s["undo_left"]) - 1
	s["spawn"] = -1
	return true


# ---- score, stars --------------------------------------------------------------------------------

static func stars(s: Dictionary) -> int:
	var d := int(s["best"]) - int(s["target"])
	return 0 if d < 0 else mini(3, 1 + d)


static func key(s: Dictionary) -> String:
	return ("e_" if bool(s["easy"]) else "n_") + str(s["id"])


# ---- bots (tests use these) ----------------------------------------------------------------------

## Heuristic for a board: empty cells, merge chances, big tiles kept in a corner row (snake order).
static func evaluate(b: Array, top: int) -> float:
	var sc := 0.0
	var empty := 0
	for i in CELLS:
		var lv := int(b[i])
		if lv == 0:
			empty += 1
			continue
		var weight := 1.0
		var r := i / N
		var c := i % N
		# a snake: the corner (row 0, col 0) is the heaviest; the next cells follow it
		var pos := r * N + (c if r % 2 == 0 else N - 1 - c)
		weight = pow(2.0, float(CELLS - 1 - pos) * 0.5)
		sc += weight * float(1 << lv) * 0.02
		if c < N - 1:
			var d := absi(lv - int(b[i + 1]))
			sc -= float(d) * 0.4 * (1.0 + lv * 0.1)
		if r < N - 1:
			var d2 := absi(lv - int(b[i + N]))
			sc -= float(d2) * 0.4 * (1.0 + lv * 0.1)
	return sc + float(empty) * 6.0


## Best direction for a greedy 1-ply bot with a small look at the next move. `skill` 1.0 = full heuristic, lower = noisier.
static func bot_dir(s: Dictionary, rng: RandomNumberGenerator, skill: float = 1.0) -> int:
	var top := int(s["top"])
	var b: Array = s["board"]
	var best_dir := -1
	var best_v := -1e30
	for d in 4:
		var r := slide(b, d, top, false)
		if not bool(r["moved"]):
			continue
		var v := float(r["gain"]) * 0.5 + evaluate(r["board"], top)
		# a second ply (best reply for a new level-1 tile in the worst spot is too slow; use the best slide only)
		var nb: Array = r["board"]
		var best2 := -1e30
		for d2 in 4:
			var r2 := slide(nb, d2, top, false)
			if bool(r2["moved"]):
				best2 = maxf(best2, float(r2["gain"]) * 0.5 + evaluate(r2["board"], top))
		v += 0.6 * (best2 if best2 > -1e29 else -50.0)
		if skill < 1.0:
			v += rng.randf_range(-1.0, 1.0) * (1.0 - skill) * 80.0
		if v > best_v:
			best_v = v
			best_dir = d
	return best_dir


## A bot that presses random arrows (a child pressing everywhere).
static func bot_random(s: Dictionary, rng: RandomNumberGenerator) -> int:
	for k in 8:
		var d := rng.randi_range(0, 3)
		if bool(slide(s["board"], d, int(s["top"]), false)["moved"]):
			return d
	return -1


## Play a whole game with a bot. kind: "smart", "random", "idle" (idle presses one arrow). Returns the final state.
static func play_bot(ci: int, easy: bool, seed_value: int, kind: String, skill: float = 1.0, max_moves: int = MAX_MOVES) -> Dictionary:
	var s := new_game(ci, easy, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7 + 3
	var guard := 0
	while not bool(s["finished"]) and guard < MAX_MOVES * 3 and int(s["moves"]) < max_moves:
		var d := -1
		match kind:
			"smart":
				d = bot_dir(s, rng, skill)
			"random":
				d = bot_random(s, rng)
			"idle":
				d = LEFT
		if d < 0:
			finish(s, "stuck")   # a bot with no legal arrow (an idle bot pressing a blocked side)
			break
		var r := play(s, d)
		if not bool(r["moved"]) and kind == "idle":
			finish(s, "quit")
			break
		guard += 1
	if not bool(s["finished"]):
		finish(s, "quit")
	s["guard"] = guard
	return s
