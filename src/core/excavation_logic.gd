extends RefCounted
## "Khai quat" (excavation) core: a careful Minesweeper / Battleship puzzle about how archaeologists work.
## Pure and deterministic: no randomness, no nodes, no Save access.
##   const KQ := preload("res://src/core/excavation_logic.gd")
##   var s := KQ.new_game(0)                       # state Dictionary for level 0
##   KQ.do_action(s, "brush", KQ.idx(s, 2, 3))     # see can_do for refusals
##   KQ.score(s), KQ.stars(s), KQ.story(s)
##   KQ.solve(s)                                   # deduction bot: uses only the clues (see solve)
## Data: src/data/excavation.json (8 levels, AI draft; positions and counts are game-only).
##
## Rules (integers):
##  - A site is a grid. A square may hold one find. Finds are never visible until dug.
##  - Digging a square with no find shows a CLUE: how many finds lie in the 8 squares around it, and how many
##    of those are fragile. A clue of 0 clears the neighbours too (free), like Minesweeper.
##  - Tools and time cost: trowel 1 (breaks a fragile find), brush 2 (never breaks), sieve 1 (tells "find" or
##    "no find" for one covered square without digging it; limited uses), mark 0 (a flag, no cost).
##  - A recovered find is written in the notebook. A broken find is lost for ever (its story stays a gap).
##  - Score: 10 per recovered find, minus 5 per broken find (never below 0); if every find was recovered:
##    +10 and +1 per unit of time left. Stars from level "stars" [one, two, three] (absolute scores).
##  - Depth bands ("layers"): layer 1 is the top (youngest), the last layer is the deepest (oldest).
##    A find's "layer" in the data must equal the band of its square (layer_of).

const PATH := "res://src/data/excavation.json"
const COVERED := 0
const OPEN := 1
const FOUND := 2
const BROKEN := 3
const COST := {"trowel": 1, "brush": 2, "sieve": 1, "mark": 0}
const TYPES: Array[String] = ["trowel", "brush", "sieve", "mark"]
const PTS_FIND := 10
const PTS_BROKEN := 5
const PTS_COMPLETE := 10
const LEAF_CAP := 400000
const CUSTOM_BASE := 1000

static var _cache: Dictionary = {}
static var _custom: Array = []


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func levels() -> Array:
	return data().get("levels", [])


static func level_count() -> int:
	return levels().size()


## Register a level built by a test; returns its index (>= CUSTOM_BASE).
static func add_custom(lv: Dictionary) -> int:
	_custom.append(lv)
	return CUSTOM_BASE + _custom.size() - 1


static func level(i: int) -> Dictionary:
	if i >= CUSTOM_BASE:
		return _custom[i - CUSTOM_BASE]
	return levels()[i]


static func idx(s: Dictionary, x: int, y: int) -> int:
	return y * int(s["w"]) + x


static func new_game(i: int, assist: bool = false) -> Dictionary:
	return new_from(level(i), assist)


static func new_from(lv: Dictionary, assist: bool = false) -> Dictionary:
	var rows: Array = lv["rows"]
	var h := rows.size()
	var w := str(rows[0]).length()
	var finds: Array = lv["finds"]
	var find_at := PackedInt32Array()
	find_at.resize(w * h)
	find_at.fill(-1)
	for y in h:
		for x in w:
			var ch := str(rows[y]).substr(x, 1)
			if ch != ".":
				find_at[y * w + x] = ch.unicode_at(0) - 97
	var st := PackedInt32Array()
	st.resize(w * h)
	var zero := PackedInt32Array()
	zero.resize(w * h)
	var s := {
		"lv": lv, "w": w, "h": h, "n": finds.size(), "find_at": find_at, "state": st,
		"mark": zero.duplicate(), "sieve": zero.duplicate(),
		"time": int(lv["time"]), "sieve_left": int(lv.get("sieve", 0)),
		"rec": 0, "broken": 0, "finished": false, "assist": assist, "spent": 0,
	}
	if assist:
		s["time"] = int(s["time"]) * 3 / 2
		s["sieve_left"] = int(s["sieve_left"]) + 1
	for p in lv.get("start", []):
		var c := int(p[1]) * w + int(p[0])
		if find_at[c] < 0:
			_reveal(s, c)
	return s


static func neighbours(s: Dictionary, i: int) -> PackedInt32Array:
	var w := int(s["w"])
	var h := int(s["h"])
	var x := i % w
	var y := i / w
	var out := PackedInt32Array()
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var nx := x + dx
			var ny := y + dy
			if nx >= 0 and ny >= 0 and nx < w and ny < h:
				out.append(ny * w + nx)
	return out


static func find_def(s: Dictionary, i: int) -> Dictionary:
	var f: int = (s["find_at"] as PackedInt32Array)[i]
	if f < 0:
		return {}
	return (s["lv"]["finds"] as Array)[f]


static func is_fragile(s: Dictionary, i: int) -> bool:
	var d := find_def(s, i)
	return not d.is_empty() and bool(d.get("fragile", false))


static func clue(s: Dictionary, i: int) -> int:
	var n := 0
	for c in neighbours(s, i):
		if (s["find_at"] as PackedInt32Array)[c] >= 0:
			n += 1
	return n


static func fclue(s: Dictionary, i: int) -> int:
	var n := 0
	for c in neighbours(s, i):
		if is_fragile(s, c):
			n += 1
	return n


static func layer_of(s: Dictionary, i: int) -> int:
	var n := int(s["lv"].get("layers", 1))
	return 1 + (i / int(s["w"])) * n / int(s["h"])


## Open square i (it holds no find); a clue of 0 opens the neighbours too. Returns how many squares opened.
static func _reveal(s: Dictionary, i: int) -> int:
	var st: PackedInt32Array = s["state"]
	var stack: Array = [i]
	var opened := 0
	while not stack.is_empty():
		var c: int = stack.pop_back()
		if st[c] != COVERED or (s["find_at"] as PackedInt32Array)[c] >= 0:
			continue
		st[c] = OPEN
		(s["mark"] as PackedInt32Array)[c] = 0
		opened += 1
		if clue(s, c) == 0:
			for nb in neighbours(s, c):
				if st[nb] == COVERED:
					stack.append(nb)
	return opened


## "" if the action is allowed, else a refusal code: done, cell, type, opened, marked, time, nosieve, sieved.
static func can_do(s: Dictionary, tool: String, i: int) -> String:
	if bool(s["finished"]):
		return "done"
	if i < 0 or i >= (s["state"] as PackedInt32Array).size():
		return "cell"
	if not COST.has(tool):
		return "type"
	if (s["state"] as PackedInt32Array)[i] != COVERED:
		return "opened"
	match tool:
		"mark":
			return ""
		"sieve":
			if int(s["sieve_left"]) <= 0:
				return "nosieve"
			if (s["sieve"] as PackedInt32Array)[i] != 0:
				return "sieved"
		_:
			if (s["mark"] as PackedInt32Array)[i] == 1:
				return "marked"
	if int(s["time"]) < int(COST[tool]):
		return "time"
	return ""


## Do the action (call can_do first). Returns {"res": empty|found|broken|sieve_find|sieve_clear|marked|unmarked,
## "opened": n}.
static func do_action(s: Dictionary, tool: String, i: int) -> Dictionary:
	var why := can_do(s, tool, i)
	if why != "":
		return {"res": "refused", "why": why, "opened": 0}
	var st: PackedInt32Array = s["state"]
	var out := {"res": "", "opened": 0}
	if tool == "mark":
		var m: PackedInt32Array = s["mark"]
		m[i] = 1 - m[i]
		out["res"] = "marked" if m[i] == 1 else "unmarked"
		return out
	s["time"] = int(s["time"]) - int(COST[tool])
	s["spent"] = int(s["spent"]) + int(COST[tool])
	if tool == "sieve":
		s["sieve_left"] = int(s["sieve_left"]) - 1
		var has: bool = (s["find_at"] as PackedInt32Array)[i] >= 0
		(s["sieve"] as PackedInt32Array)[i] = 2 if has else 1
		out["res"] = "sieve_find" if has else "sieve_clear"
	elif (s["find_at"] as PackedInt32Array)[i] >= 0:
		(s["mark"] as PackedInt32Array)[i] = 0
		if tool == "trowel" and is_fragile(s, i):
			st[i] = BROKEN
			s["broken"] = int(s["broken"]) + 1
			out["res"] = "broken"
		else:
			st[i] = FOUND
			s["rec"] = int(s["rec"]) + 1
			out["res"] = "found"
	else:
		out["opened"] = _reveal(s, i)
		out["res"] = "empty"
	if int(s["rec"]) + int(s["broken"]) >= int(s["n"]) or int(s["time"]) < 1:
		s["finished"] = true
	return out


static func finish(s: Dictionary) -> void:
	s["finished"] = true


static func remaining_finds(s: Dictionary) -> int:
	return int(s["n"]) - int(s["rec"]) - int(s["broken"])


static func score(s: Dictionary) -> int:
	var sc := maxi(0, int(s["rec"]) * PTS_FIND - int(s["broken"]) * PTS_BROKEN)
	if int(s["n"]) > 0 and int(s["rec"]) == int(s["n"]):
		sc += PTS_COMPLETE + maxi(0, int(s["time"]))
	return sc


## Loose upper bound (all recovered, nothing spent).
static func max_score(s: Dictionary) -> int:
	return int(s["n"]) * PTS_FIND + PTS_COMPLETE + int(s["time"]) + int(s["spent"])


static func star_list(s: Dictionary) -> Array:
	return s["lv"]["stars"]


static func stars(s: Dictionary) -> int:
	var sc := score(s)
	var n := 0
	for t in star_list(s):
		if sc >= int(t):
			n += 1
	return n


## The story card: one entry per find, deepest (oldest) layer first. status: found | broken | missing.
static func story(s: Dictionary) -> Array:
	var out: Array = []
	var fa: PackedInt32Array = s["find_at"]
	var st: PackedInt32Array = s["state"]
	for c in fa.size():
		if fa[c] < 0:
			continue
		var status := "missing"
		if st[c] == FOUND:
			status = "found"
		elif st[c] == BROKEN:
			status = "broken"
		out.append({"cell": c, "fi": fa[c], "def": (s["lv"]["finds"] as Array)[fa[c]], "layer": layer_of(s, c), "status": status})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["layer"] != b["layer"]:
			return a["layer"] > b["layer"]
		return a["fi"] < b["fi"])
	return out


## Data check for one level. Returns a list of problems (empty = fine).
static func validate(lv: Dictionary) -> Array:
	var e: Array = []
	var rows: Array = lv.get("rows", [])
	if rows.is_empty():
		return ["no rows"]
	var h := rows.size()
	var w := str(rows[0]).length()
	var finds: Array = lv.get("finds", [])
	var seen := {}
	for y in h:
		if str(rows[y]).length() != w:
			e.append("row %d has a different width" % y)
			return e
		for x in w:
			var ch := str(rows[y]).substr(x, 1)
			if ch == ".":
				continue
			var k := ch.unicode_at(0) - 97
			if k < 0 or k >= finds.size():
				e.append("letter %s has no find" % ch)
			elif seen.has(k):
				e.append("letter %s used twice" % ch)
			else:
				seen[k] = true
				var layer := 1 + y * int(lv.get("layers", 1)) / h
				if int((finds[k] as Dictionary).get("layer", 0)) != layer:
					e.append("find %s is declared layer %s but sits in layer %d" % [ch, str((finds[k] as Dictionary).get("layer")), layer])
	if seen.size() != finds.size():
		e.append("%d finds listed, %d placed" % [finds.size(), seen.size()])
	for p in lv.get("start", []):
		if int(p[0]) < 0 or int(p[0]) >= w or int(p[1]) < 0 or int(p[1]) >= h:
			e.append("start outside the grid")
		elif str(rows[int(p[1])]).substr(int(p[0]), 1) != ".":
			e.append("start on a find")
	var sl: Array = lv.get("stars", [])
	if sl.size() != 3 or not (int(sl[0]) < int(sl[1]) and int(sl[1]) < int(sl[2])):
		e.append("stars must be 3 rising numbers")
	if int(lv.get("time", 0)) < 1:
		e.append("no time")
	return e


# ---- deduction bot -------------------------------------------------------------------------------------

## What the clues alone prove. Returns {"find": [cells], "safe": [cells], "guess": cell, "gp": probability,
## "aborted": bool}. Uses every clue of every opened square, sieve results and the total count of finds left.
static func deduce(s: Dictionary) -> Dictionary:
	var st: PackedInt32Array = s["state"]
	var sv: PackedInt32Array = s["sieve"]
	var n := st.size()
	var res := {"find": [], "safe": [], "guess": -1, "gp": 1.0, "aborted": false}
	var rem := remaining_finds(s)
	var cov := 0
	for c in n:
		if st[c] == COVERED:
			if sv[c] == 2:
				res["find"].append(c)
				rem -= 1
			elif sv[c] == 1:
				res["safe"].append(c)
			else:
				cov += 1
	# constraints over unknown covered squares
	var fvars: Array = []
	var fidx := {}
	var cons_vars: Array = []
	var cons_need: Array = []
	for c in n:
		if st[c] != OPEN:
			continue
		var need := clue(s, c)
		var vars := PackedInt32Array()
		for nb in neighbours(s, c):
			if st[nb] == FOUND or st[nb] == BROKEN or (st[nb] == COVERED and sv[nb] == 2):
				need -= 1
			elif st[nb] == COVERED and sv[nb] == 0:
				if not fidx.has(nb):
					fidx[nb] = fvars.size()
					fvars.append(nb)
				vars.append(fidx[nb])
		if not vars.is_empty():
			cons_vars.append(vars)
			cons_need.append(need)
	var nf := cov - fvars.size()   # covered, unknown, not on the frontier
	var fnum := fvars.size()
	var cell_cons: Array = []
	for v in fnum:
		cell_cons.append([])
	for ci in cons_vars.size():
		for v in cons_vars[ci]:
			(cell_cons[v] as Array).append(ci)
	var ctx := {
		"need": cons_need.duplicate(), "free": [], "assign": [],
		"cnt": [], "total": 0, "leaves": 0, "abort": false, "rem": rem, "nf": nf,
		"minm": 1 << 30, "maxm": -1, "summ": 0, "cell_cons": cell_cons, "fnum": fnum,
	}
	var fr: Array = []
	for ci in cons_vars.size():
		fr.append((cons_vars[ci] as PackedInt32Array).size())
	ctx["free"] = fr
	var asg: Array = []
	asg.resize(fnum)
	asg.fill(0)
	ctx["assign"] = asg
	var cnt: Array = []
	cnt.resize(fnum)
	cnt.fill(0)
	ctx["cnt"] = cnt
	# quick infeasibility check before the search
	for ci in cons_vars.size():
		if int((ctx["need"] as Array)[ci]) < 0 or int((ctx["need"] as Array)[ci]) > int(fr[ci]):
			return res
	_bt(ctx, 0, 0)
	if bool(ctx["abort"]):
		res["aborted"] = true
		for c in n:
			if st[c] == COVERED and sv[c] == 0:
				res["guess"] = c
				break
		return res
	var total: int = ctx["total"]
	if total == 0:
		return res
	var best_p := 2.0
	var best_c := -1
	for v in fnum:
		var k: int = (ctx["cnt"] as Array)[v]
		if k == total:
			res["find"].append(fvars[v])
		elif k == 0:
			res["safe"].append(fvars[v])
		var p := float(k) / float(total)
		if p < best_p or (p == best_p and best_c >= 0 and int(fvars[v]) < best_c):
			best_p = p
			best_c = fvars[v]
	if nf > 0:
		var nfc: Array = []
		for c in n:
			if st[c] == COVERED and sv[c] == 0 and not fidx.has(c):
				nfc.append(c)
		if int(ctx["minm"]) == int(ctx["maxm"]) and int(ctx["maxm"]) == 0:
			res["safe"].append_array(nfc)
		elif int(ctx["minm"]) == int(ctx["maxm"]) and int(ctx["maxm"]) == nf:
			res["find"].append_array(nfc)
		var pn := float(ctx["summ"]) / (float(total) * float(nf))
		if pn < best_p:
			best_p = pn
			best_c = nfc[0]
	res["guess"] = best_c
	res["gp"] = best_p
	return res


static func _bt(ctx: Dictionary, pos: int, k: int) -> void:
	if bool(ctx["abort"]):
		return
	var fnum: int = ctx["fnum"]
	if pos == fnum:
		var m: int = int(ctx["rem"]) - k
		if m < 0 or m > int(ctx["nf"]):
			return
		ctx["leaves"] = int(ctx["leaves"]) + 1
		if int(ctx["leaves"]) > LEAF_CAP:
			ctx["abort"] = true
			return
		ctx["total"] = int(ctx["total"]) + 1
		ctx["minm"] = mini(int(ctx["minm"]), m)
		ctx["maxm"] = maxi(int(ctx["maxm"]), m)
		ctx["summ"] = int(ctx["summ"]) + m
		var asg: Array = ctx["assign"]
		var cnt: Array = ctx["cnt"]
		for v in fnum:
			cnt[v] += asg[v]
		return
	var need: Array = ctx["need"]
	var free: Array = ctx["free"]
	var cc: Array = (ctx["cell_cons"] as Array)[pos]
	for x in 2:
		if k + x > int(ctx["rem"]):
			continue
		var ok := true
		for ci in cc:
			need[ci] -= x
			free[ci] -= 1
		for ci in cc:
			if need[ci] < 0 or need[ci] > free[ci]:
				ok = false
				break
		if ok:
			(ctx["assign"] as Array)[pos] = x
			_bt(ctx, pos + 1, k + x)
		for ci in cc:
			need[ci] += x
			free[ci] += 1


## Play the level with the deduction bot. Brush on every find unless a neighbouring clue proves it sturdy;
## trowel on proven-safe squares. When nothing is provable: with use_sieve it sieves the likeliest-safe square
## (not a guess), otherwise it counts a guess and brushes that square. Returns the result numbers.
static func solve(s0: Dictionary, use_sieve: bool = false) -> Dictionary:
	var s := s0.duplicate(true)
	var guesses := 0
	var sieves := 0
	var steps := 0
	while not bool(s["finished"]) and steps < 2000:
		steps += 1
		var d := deduce(s)
		var finds: Array = d["find"]
		var safe: Array = d["safe"]
		var st: PackedInt32Array = s["state"]
		if not finds.is_empty():
			var c: int = finds[0]
			var tool := "brush"
			if _proven_sturdy(s, c):
				tool = "trowel"
			if can_do(s, tool, c) != "":
				tool = "trowel" if int(s["time"]) >= 1 and tool == "brush" else tool
			if can_do(s, tool, c) != "":
				break
			do_action(s, tool, c)
			continue
		if not safe.is_empty():
			var bc: int = -1
			var bscore := -1
			for c in safe:
				var cv := 0
				for nb in neighbours(s, c):
					if st[nb] == COVERED:
						cv += 1
				if cv > bscore:
					bscore = cv
					bc = c
			if can_do(s, "trowel", bc) != "":
				break
			do_action(s, "trowel", bc)
			continue
		var g: int = d["guess"]
		if g < 0:
			break
		if use_sieve and int(s["sieve_left"]) > 0 and can_do(s, "sieve", g) == "":
			sieves += 1
			do_action(s, "sieve", g)
			continue
		guesses += 1
		if can_do(s, "brush", g) != "":
			break
		do_action(s, "brush", g)
	return {"ok": int(s["rec"]) == int(s["n"]), "rec": s["rec"], "broken": s["broken"], "guesses": guesses,
		"sieves": sieves, "steps": steps, "score": score(s), "stars": stars(s), "time_left": s["time"],
		"spent": s["spent"]}


static func _proven_sturdy(s: Dictionary, c: int) -> bool:
	var st: PackedInt32Array = s["state"]
	for nb in neighbours(s, c):
		if st[nb] == OPEN and fclue(s, nb) == 0:
			return true
	return false
