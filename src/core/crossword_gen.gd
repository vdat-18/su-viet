extends RefCounted
## Crossword generator for src/ui/crossword.gd. Pure static functions, deterministic for (era, seed).
## Words come only from people.json, places.json and glossary.json; clues are their existing texts.

const ERAS: Array[String] = ["e1", "e2", "e3", "e4", "terms"]
const MIN_LEN := 3
const MAX_LEN := 13
const MAX_WORDS := 12


static func _read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


## "An Dương Vương (Thục Phán)" -> "ANDUONGVUONG"
static func norm(s: String) -> String:
	var p := s.find("(")
	return flat(s.substr(0, p) if p > 0 else s)


## Diacritics folded, letters only, upper case.
static func flat(s: String) -> String:
	var t := Loc.fold(s)
	var out := ""
	for ch in t:
		if ch >= "a" and ch <= "z":
			out += ch
	return out.to_upper()


## Display name without the bracketed part.
static func shown(s: String) -> String:
	var p := s.find("(")
	return s.substr(0, p).strip_edges() if p > 0 else s


static func _ep_num(ep: String) -> int:
	if ep.length() < 4:
		return 0
	return int(ep.substr(2, 2))


static func _in_era(ep: String, era: String) -> bool:
	var n := _ep_num(ep)
	match era:
		"e1": return n >= 1 and n <= 7
		"e2": return n >= 8 and n <= 17
		"e3": return n >= 18 and n <= 21
		"e4": return n >= 22
	return false


static var _kinds: Dictionary = {}

## Kind ("true", "legend", "fiction", ...) of a Su Ky card, read from its episode file.
static func card_kind(ep: String, card: String) -> String:
	var key := ep + "/" + card
	if _kinds.has(key):
		return str(_kinds[key])
	var k := ""
	var d: Variant = _read("res://src/data/episodes/%s.json" % ep)
	if d is Dictionary:
		for c in (d as Dictionary).get("codex", []):
			if c is Dictionary and str(c.get("id", "")) == card:
				k = str(c.get("kind", ""))
	_kinds[key] = k
	return k


static func _ok_clue(ans: String, clue: Dictionary) -> bool:
	for l in ["vi", "en"]:
		var c := flat(str(clue.get(l, "")))
		if c == "" or c.contains(ans):
			return false
	return true


## Candidate entries: {answer, name {vi,en}, clue {vi,en}, kind, src}
static func pool(era: String) -> Array:
	var out: Array = []
	var seen := {}
	if era == "terms":
		var g: Variant = _read("res://src/data/glossary.json")
		if g is Dictionary:
			for t in (g as Dictionary).get("terms", []):
				var ans := norm(str(t.get("vi", "")))
				var def: Dictionary = t.get("def", {})
				if ans.length() < MIN_LEN or ans.length() > MAX_LEN or seen.has(ans) or not _ok_clue(ans, def):
					continue
				seen[ans] = true
				out.append({"answer": ans, "name": {"vi": str(t["vi"]), "en": str(t.get("en", ""))},
					"clue": def, "kind": "term", "src": "glossary"})
		return out
	var p: Variant = _read("res://src/data/people.json")
	if p is Dictionary:
		for e in (p as Dictionary).get("people", []):
			var ep := str(e.get("episode", ""))
			if not _in_era(ep, era) or not (e.get("event") is Dictionary):
				continue
			var nm: Dictionary = e.get("name", {})
			var ans := norm(str(nm.get("vi", "")))
			if ans.length() < MIN_LEN or ans.length() > MAX_LEN or seen.has(ans) or not _ok_clue(ans, e["event"]):
				continue
			seen[ans] = true
			var cards: Array = e.get("cards", [])
			var kind := card_kind(ep, str(cards[0])) if not cards.is_empty() else ""
			out.append({"answer": ans, "name": {"vi": shown(str(nm.get("vi", ""))), "en": shown(str(nm.get("en", "")))},
				"clue": e["event"], "kind": kind, "uncertain": bool(e.get("uncertain", false)), "src": "people"})
	var pl: Variant = _read("res://src/data/places.json")
	if pl is Dictionary:
		for e in (pl as Dictionary).get("places", []):
			var eps: Array = e.get("episodes", [])
			var ep := ""
			for x in eps:
				if _in_era(str(x), era):
					ep = str(x)
					break
			if ep == "" or not (e.get("clue") is Dictionary):
				continue
			var nm: Dictionary = e.get("name", {})
			var ans := norm(str(nm.get("vi", "")))
			if ans.length() < MIN_LEN or ans.length() > MAX_LEN or seen.has(ans) or not _ok_clue(ans, e["clue"]):
				continue
			seen[ans] = true
			var cards: Array = e.get("cards", [])
			var kind := ""
			for c in cards:
				kind = card_kind(ep, str(c))
				if kind != "":
					break
			out.append({"answer": ans, "name": {"vi": shown(str(nm.get("vi", ""))), "en": shown(str(nm.get("en", "")))},
				"clue": e["clue"], "kind": kind, "uncertain": bool(e.get("uncertain", false)), "src": "places"})
	return out


static func _can_place(grid: Dictionary, w: String, x: int, y: int, dx: int, dy: int) -> int:
	# Returns number of crossings, or -1 if illegal.
	if grid.has(Vector2i(x - dx, y - dy)) or grid.has(Vector2i(x + dx * w.length(), y + dy * w.length())):
		return -1
	var cross := 0
	for i in w.length():
		var c := Vector2i(x + dx * i, y + dy * i)
		if grid.has(c):
			if str(grid[c]) != w[i]:
				return -1
			cross += 1
		else:
			# no side neighbours for a fresh cell
			if grid.has(c + Vector2i(dy, dx)) or grid.has(c - Vector2i(dy, dx)):
				return -1
	return cross if cross < w.length() else -1


## Build a puzzle. Returns {words: [{answer,name,clue,kind,x,y,dir("a"/"d"),num}], w, h} with x,y from 0.
static func build(era: String, seed: int) -> Dictionary:
	var cands := pool(era)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(era) + seed * 7919
	for i in range(cands.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = cands[i]
		cands[i] = cands[j]
		cands[j] = t
	var grid := {}
	var placed: Array = []
	var pending: Array = cands.duplicate()
	var progress := true
	while progress and placed.size() < MAX_WORDS and not pending.is_empty():
		progress = false
		for k in pending.size():
			var e: Dictionary = pending[k]
			var w := str(e["answer"])
			var best: Array = []
			if placed.is_empty():
				best = [0, 0, 1, 0]
			else:
				for pw in placed:
					var a := str(pw["answer"])
					var pdx: int = 1 if pw["dir"] == "a" else 0
					var pdy: int = 1 - pdx
					for i in a.length():
						for j in w.length():
							if a[i] != w[j]:
								continue
							var cx: int = int(pw["x"]) + pdx * i
							var cy: int = int(pw["y"]) + pdy * i
							var dx := pdy
							var dy := pdx
							var sx := cx - dx * j
							var sy := cy - dy * j
							if _can_place(grid, w, sx, sy, dx, dy) > 0:
								best = [sx, sy, dx, dy]
								break
						if not best.is_empty():
							break
					if not best.is_empty():
						break
			if best.is_empty():
				continue
			var ne := e.duplicate()
			ne["x"] = best[0]
			ne["y"] = best[1]
			ne["dir"] = "a" if best[2] == 1 else "d"
			for i in w.length():
				grid[Vector2i(int(best[0]) + int(best[2]) * i, int(best[1]) + int(best[3]) * i)] = w[i]
			placed.append(ne)
			pending.remove_at(k)
			progress = true
			break
	if placed.is_empty():
		return {"words": [], "w": 0, "h": 0}
	var mn := Vector2i(1 << 20, 1 << 20)
	var mx := Vector2i(-(1 << 20), -(1 << 20))
	for c in grid.keys():
		mn = Vector2i(mini(mn.x, c.x), mini(mn.y, c.y))
		mx = Vector2i(maxi(mx.x, c.x), maxi(mx.y, c.y))
	for e in placed:
		e["x"] = int(e["x"]) - mn.x
		e["y"] = int(e["y"]) - mn.y
	# numbering in reading order
	var starts := {}
	for e in placed:
		starts[Vector2i(int(e["x"]), int(e["y"]))] = true
	var keys: Array = starts.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for e in placed:
		e["num"] = keys.find(Vector2i(int(e["x"]), int(e["y"]))) + 1
	placed.sort_custom(func(a, b): return int(a["num"]) < int(b["num"]) or (int(a["num"]) == int(b["num"]) and str(a["dir"]) < str(b["dir"])))
	return {"words": placed, "w": mx.x - mn.x + 1, "h": mx.y - mn.y + 1}


## Cells of a placed word.
static func cells(e: Dictionary) -> Array:
	var out: Array = []
	var dx := 1 if e["dir"] == "a" else 0
	for i in str(e["answer"]).length():
		out.append(Vector2i(int(e["x"]) + dx * i, int(e["y"]) + (1 - dx) * i))
	return out
