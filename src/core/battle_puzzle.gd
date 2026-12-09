extends RefCounted
## "Bay binh bo tran": pure logic of the battle-formation puzzles. Static functions, headless-testable:
##   const BP = preload("res://src/core/battle_puzzle.gd")
##   var p: Dictionary = BP.get_puzzle("bd938")
##   var res: Dictionary = BP.resolve(p, {"mid": "stake", ...})
## Data: src/data/battle_puzzles.json (see its "note" for the condition language).
## A plan is Dictionary zone_id -> piece_id. resolve() is deterministic: the same plan always gives the same
## result. Steps run in order; a failed critical step ends the battle (win = false).

const PATH := "res://src/data/battle_puzzles.json"
const SAVE_KEY := "bpz_stars"
const COLS := 4
const ROWS := 3
const KINDS: Array[String] = ["true", "legend", "fiction"]

static var _cache: Dictionary = {}


static func _load() -> Dictionary:
	if _cache.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = parsed if parsed is Dictionary else {"pieces": {}, "puzzles": []}
	return _cache


## All puzzles in file order.
static func puzzles() -> Array:
	return _load().get("puzzles", [])


static func piece_defs() -> Dictionary:
	return _load().get("pieces", {})


static func get_puzzle(id: String) -> Dictionary:
	for p in puzzles():
		if str(p.get("id", "")) == id:
			return p
	return {}


static func zone_of(p: Dictionary, zone_id: String) -> Dictionary:
	for z in p.get("zones", []):
		if str(z["id"]) == zone_id:
			return z
	return {}


## Number of pieces of each type the puzzle gives: piece_id -> count.
static func supply(p: Dictionary) -> Dictionary:
	var out := {}
	var s: Dictionary = p.get("pieces", {})
	for k in s:
		out[str(k)] = int(s[k])
	return out


## Pieces left to place, given a plan: piece_id -> count (never negative).
static func remaining(p: Dictionary, plan: Dictionary) -> Dictionary:
	var out := supply(p)
	for z in plan:
		var t := str(plan[z])
		if out.has(t):
			out[t] = maxi(0, int(out[t]) - 1)
	return out


## Can `piece` go into `zone_id` now? (zone allows it, zone is empty, a piece is left). "" = fine, else a reason key.
static func why_not(p: Dictionary, plan: Dictionary, zone_id: String, piece: String) -> String:
	var z := zone_of(p, zone_id)
	if z.is_empty():
		return "zone"
	if not (z["allow"] as Array).has(piece):
		return "allow"
	if plan.has(zone_id):
		return "full"
	if int(remaining(p, plan).get(piece, 0)) <= 0:
		return "none_left"
	return ""


## Put a piece into a zone. Returns a new plan (the input is not changed) or {"error": reason}.
static func place(p: Dictionary, plan: Dictionary, zone_id: String, piece: String) -> Dictionary:
	var r := why_not(p, plan, zone_id, piece)
	if r != "":
		return {"error": r}
	var out := plan.duplicate()
	out[zone_id] = piece
	return out


## Take a piece back out of a zone.
static func remove(plan: Dictionary, zone_id: String) -> Dictionary:
	var out := plan.duplicate()
	out.erase(zone_id)
	return out


static func _has_piece(plan: Dictionary, zone_id: String, piece: Variant) -> bool:
	if not plan.has(zone_id):
		return false
	var held := str(plan[zone_id])
	if piece is Array:
		return (piece as Array).has(held)
	return held == str(piece)


## Evaluate one condition against a plan (see the data file note).
static func eval_cond(c: Variant, plan: Dictionary) -> bool:
	if not (c is Dictionary):
		return true
	var d: Dictionary = c
	if d.has("all"):
		for s in d["all"]:
			if not eval_cond(s, plan):
				return false
		return true
	if d.has("any"):
		for s in d["any"]:
			if eval_cond(s, plan):
				return true
		return false
	if d.has("not"):
		return not eval_cond(d["not"], plan)
	if d.has("empty"):
		return not plan.has(str(d["empty"]))
	if d.has("zs"):
		for zid in d["zs"]:
			if _has_piece(plan, str(zid), d.get("p", "")):
				return true
		return false
	if d.has("n"):
		var n := 0
		for z in plan:
			if str(plan[z]) == str(d["n"]):
				n += 1
		return n >= int(d.get("min", 1))
	if d.has("z"):
		return _has_piece(plan, str(d["z"]), d.get("p", ""))
	return true


## Run the plan. Result:
##   "steps": [{"id","ok","critical","at","text":{vi,en},"prog":float,"tide":float or -1}]
##   "win": every critical step ok;  "bonus_ok": every non-critical step ok;
##   "failed": id of the critical step that ended the battle ("" on a win);  "placed": pieces placed.
static func resolve(p: Dictionary, plan: Dictionary) -> Dictionary:
	var steps: Array = []
	var win := true
	var bonus_ok := true
	var failed := ""
	var tide_now := 0.5
	for s in p.get("steps", []):
		var ok := eval_cond(s.get("if", null), plan)
		var crit: bool = bool(s.get("critical", true))
		var pr: Array = s.get("prog", [1.0, 0.0])
		var td: Array = s.get("tide", [])
		var tide := -1.0
		if td.size() == 2:
			tide = float(td[0] if ok else td[1])
			tide_now = tide
		steps.append({
			"id": str(s["id"]), "ok": ok, "critical": crit, "at": str(s.get("at", "")),
			"text": (s["ok"] if ok else s["bad"]),
			"prog": float(pr[0] if ok else pr[1]), "tide": tide,
		})
		if not ok:
			if crit:
				win = false
				failed = str(s["id"])
				break
			bonus_ok = false
	return {"steps": steps, "win": win, "bonus_ok": bonus_ok if win else false, "failed": failed, "placed": plan.size()}


## Stars: 0 when lost; 1 for a win; 2 when the bonus detail is right too; 3 when also no hint was used and
## no earlier attempt was lost.
static func stars_for(res: Dictionary, hints_used: int, lost_before: int) -> int:
	if not bool(res.get("win", false)):
		return 0
	var s := 1
	if bool(res.get("bonus_ok", false)):
		s = 2
		if hints_used == 0 and lost_before == 0:
			s = 3
	return s


## Stars saved per puzzle: {id: 0..3}.
static func saved_stars() -> Dictionary:
	var v: Variant = Save.get_v(SAVE_KEY, {})
	return v if v is Dictionary else {}


static func stars_of(id: String) -> int:
	return int(saved_stars().get(id, 0))


## Remember a result; only ever raises the best. Returns the best now stored.
static func record(id: String, stars: int) -> int:
	var all := saved_stars().duplicate()
	var best := maxi(int(all.get(id, 0)), clampi(stars, 0, 3))
	all[id] = best
	Save.set_v(SAVE_KEY, all)
	Save.save()
	return best


static func total_stars() -> int:
	var n := 0
	for v in saved_stars().values():
		n += int(v)
	return n


## The next puzzle id after `id` (wraps to the first); "" when there are none.
static func next_id(id: String) -> String:
	var ps := puzzles()
	for i in ps.size():
		if str(ps[i]["id"]) == id:
			return str(ps[(i + 1) % ps.size()]["id"])
	return str(ps[0]["id"]) if not ps.is_empty() else ""


static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")) != "" and str(d.get("en", "")) != ""


static func _cond_refs(c: Variant, out: Array) -> void:
	if not (c is Dictionary):
		return
	for k in ["all", "any"]:
		if c.has(k):
			for s in c[k]:
				_cond_refs(s, out)
	if c.has("not"):
		_cond_refs(c["not"], out)
	if c.has("empty"):
		out.append(["z", str(c["empty"])])
	if c.has("zs"):
		for z in c["zs"]:
			out.append(["z", str(z)])
	if c.has("z"):
		out.append(["z", str(c["z"])])
	if c.has("n"):
		out.append(["p", str(c["n"])])
	if c.has("p"):
		var p: Variant = c["p"]
		for t in (p if p is Array else [p]):
			out.append(["p", str(t)])


## Problems with one puzzle (empty = fine).
static func validate(p: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	var id := str(p.get("id", "?"))
	for k in ["title", "place", "goal", "hint", "history", "disputed"]:
		if not _bi_ok(p.get(k, null)):
			errs.append("%s: %s needs vi and en" % [id, k])
	for k in ["source", "year", "ep"]:
		if str(p.get(k, "")) == "":
			errs.append("%s: %s missing" % [id, k])
	if not KINDS.has(str(p.get("label", ""))):
		errs.append("%s: bad label" % id)
	if not bool(p.get("draft", false)):
		errs.append("%s: AI-drafted puzzles must carry draft true" % id)
	if not [1, 2, 3].has(int(p.get("diff", 0))):
		errs.append("%s: diff must be 1-3" % id)
	var defs := piece_defs()
	var zids: Array = []
	var cells: Array = []
	for z in p.get("zones", []):
		var zid := str(z.get("id", ""))
		zids.append(zid)
		var cell := Vector2i(int(z.get("c", -1)), int(z.get("r", -1)))
		if cell.x < 0 or cell.x >= COLS or cell.y < 0 or cell.y >= ROWS:
			errs.append("%s: zone %s off the lattice" % [id, zid])
		if cells.has(cell):
			errs.append("%s: zone %s shares a cell" % [id, zid])
		cells.append(cell)
		if not _bi_ok(z.get("name", null)):
			errs.append("%s: zone %s name" % [id, zid])
		if (z.get("allow", []) as Array).is_empty():
			errs.append("%s: zone %s allows nothing" % [id, zid])
		for t in z.get("allow", []):
			if not defs.has(str(t)):
				errs.append("%s: zone %s unknown piece %s" % [id, zid, str(t)])
	if zids.size() < 4 or zids.size() > 8:
		errs.append("%s: needs 4-8 zones" % id)
	for t in p.get("pieces", {}):
		if not defs.has(str(t)):
			errs.append("%s: unknown piece %s" % [id, str(t)])
	var crit := 0
	var bonus := 0
	for s in p.get("steps", []):
		if bool(s.get("critical", true)):
			crit += 1
		else:
			bonus += 1
		if not _bi_ok(s.get("ok", null)) or not _bi_ok(s.get("bad", null)):
			errs.append("%s: step %s needs ok and bad text" % [id, str(s.get("id", "?"))])
		var refs: Array = []
		_cond_refs(s.get("if", null), refs)
		for r in refs:
			if r[0] == "z" and not zids.has(r[1]):
				errs.append("%s: step %s unknown zone %s" % [id, str(s.get("id", "?")), r[1]])
			if r[0] == "p" and not defs.has(r[1]):
				errs.append("%s: step %s unknown piece %s" % [id, str(s.get("id", "?")), r[1]])
		if str(s.get("at", "")) != "" and not zids.has(str(s["at"])):
			errs.append("%s: step %s 'at' unknown zone" % [id, str(s.get("id", "?"))])
	if crit < 3:
		errs.append("%s: needs at least 3 critical steps" % id)
	if bonus < 1:
		errs.append("%s: needs a bonus step (second star)" % id)
	for name in ["rects", "labels", "path"]:
		if not (p.get("map", {}) as Dictionary).has(name):
			errs.append("%s: map.%s missing" % [id, name])
	# the stored best plan must be legal and win with the bonus
	var plan: Dictionary = {}
	var legal := true
	for zid in p.get("best", {}):
		var np := place(p, plan, str(zid), str(p["best"][zid]))
		if np.has("error"):
			legal = false
			errs.append("%s: best plan illegal at %s (%s)" % [id, zid, str(np["error"])])
		else:
			plan = np
	if legal:
		var res := resolve(p, plan)
		if not bool(res["win"]) or not bool(res["bonus_ok"]):
			errs.append("%s: best plan does not win with the bonus" % id)
	return errs


## Every legal plan of a puzzle (each zone empty or holding an allowed piece, within the piece counts).
## Used by tests to prove a puzzle is neither unwinnable nor trivial.
static func all_plans(p: Dictionary) -> Array:
	var zones: Array = p.get("zones", [])
	var out: Array = []
	_walk(p, zones, 0, {}, out)
	return out


static func _walk(p: Dictionary, zones: Array, i: int, plan: Dictionary, out: Array) -> void:
	if i >= zones.size():
		out.append(plan.duplicate())
		return
	var z: Dictionary = zones[i]
	_walk(p, zones, i + 1, plan, out)
	for t in z["allow"]:
		if int(remaining(p, plan).get(str(t), 0)) > 0:
			plan[str(z["id"])] = str(t)
			_walk(p, zones, i + 1, plan, out)
			plan.erase(str(z["id"]))
