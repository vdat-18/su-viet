extends RefCounted
## "Chu cua nguoi Viet" (script story) core. Pure and deterministic: no nodes, no Save access.
## A tap-through museum of four rooms (Han, Nom, quoc ngu, then-and-now) and a closing sorter.
## Data: src/data/script_story.json. AI draft, needs a teacher's review: docs/research/script_story.md.
##   const SS := preload("res://src/core/script_story.gd")
##   SS.pages("nom", seed)            -> Array of page dicts: {"kind": "fact"|"nom"|"order"|"sorter", "id": ...}
##   SS.check_nom(id, sound_i, meaning_i, seed)  -> {"sound_ok", "meaning_ok", "point"}  (indexes into SS.nom_tiles)
##   SS.check_sorter(id, pick)        -> {"ok", "point", "why", "wrong"}
##   SS.order_ok(step, taken, pick)   -> true when `pick` is the next tile of the step
## Scoring: a Nom puzzle is 1 point when BOTH the sound part and the meaning part are right; each sorter item 1 point;
## a stamp for every room that is finished; the then-and-now room has no points. No timer, no penalty.
## Labels: "true", "disputed", "legend" (legend-disputed), "reconstruction" (made for this game, not a real text),
## "unverified" (the drafter could not check the cited source; a teacher must).

const PATH := "res://src/data/script_story.json"
const ROOMS: Array[String] = ["han", "nom", "quocngu", "thennow", "sorter"]
const SCRIPTS: Array[String] = ["han", "nom", "qn"]
const STEPS: Array[String] = ["han", "nom", "qn"]
const LABELS: Array[String] = ["true", "disputed", "legend", "reconstruction", "unverified"]
const UNCERTAIN: Array[String] = ["disputed", "legend", "reconstruction", "unverified"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if d is Dictionary else {}
	return _data


## ---- content ----------------------------------------------------------------------------------------

static func facts(room: String = "") -> Array:
	var out: Array = []
	for f in data().get("facts", []):
		if room == "" or str(f.get("room", "")) == room:
			out.append(f)
	return out


static func fact(id: String) -> Dictionary:
	for f in facts():
		if str(f["id"]) == id:
			return f
	return {}


static func nom_entries() -> Array:
	return data().get("nom", [])


static func nom_entry(id: String) -> Dictionary:
	for e in nom_entries():
		if str(e["id"]) == id:
			return e
	return {}


static func sorter_items() -> Array:
	return data().get("sorter", [])


static func sorter_item(id: String) -> Dictionary:
	for e in sorter_items():
		if str(e["id"]) == id:
			return e
	return {}


static func proverb() -> Dictionary:
	return data().get("proverb", {})


## True for a label that must be shown with a warning (disputed, legend, reconstruction).
static func is_uncertain(label: String) -> bool:
	return UNCERTAIN.has(label)


## ---- seeded helpers ---------------------------------------------------------------------------------

static func _next(state: int) -> int:
	return (state * 1103515245 + 12345) & 0x7fffffff


static func shuffled(arr: Array, seed: int) -> Array:
	var a: Array = arr.duplicate()
	var s := (absi(seed) * 2654435761 + 977) & 0x7fffffff
	for i in range(a.size() - 1, 0, -1):
		s = _next(s)
		var j := (s >> 8) % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
	return a


## ---- Nom decode puzzle -------------------------------------------------------------------------------

## The four tiles of one Nom puzzle in a seeded order: the two parts and the two decoys.
## Each tile: {"glyph", "reading", "gloss", "role": "sound" | "meaning" | "decoy"}.
static func nom_tiles(id: String, seed: int) -> Array:
	var e := nom_entry(id)
	if e.is_empty():
		return []
	var tiles: Array = []
	for p in e["parts"]:
		tiles.append({"glyph": p["glyph"], "reading": p["reading"], "mean": p["mean"], "gloss": p["gloss"], "role": p["role"]})
	for d in e["decoys"]:
		tiles.append({"glyph": d["glyph"], "reading": d["reading"], "mean": d["gloss"], "gloss": d["gloss"], "role": "decoy"})
	return shuffled(tiles, seed * 7 + id.hash() % 1000)


## sound_i / meaning_i index the tiles of nom_tiles(id, seed). One point only when both are right.
static func check_nom(id: String, sound_i: int, meaning_i: int, seed: int) -> Dictionary:
	var tiles := nom_tiles(id, seed)
	if sound_i < 0 or meaning_i < 0 or sound_i >= tiles.size() or meaning_i >= tiles.size():
		return {"sound_ok": false, "meaning_ok": false, "point": 0}
	var s_ok: bool = str(tiles[sound_i]["role"]) == "sound"
	var m_ok: bool = str(tiles[meaning_i]["role"]) == "meaning"
	return {"sound_ok": s_ok, "meaning_ok": m_ok, "point": 1 if (s_ok and m_ok) else 0}


## ---- sorter -------------------------------------------------------------------------------------------

## Sorter items in a seeded order (all of them; the answers are spread over the three scripts by the data).
static func sorter_order(seed: int) -> Array:
	var ids: Array = []
	for e in sorter_items():
		ids.append(str(e["id"]))
	return shuffled(ids, seed * 5 + 3)


## pick is "han" | "nom" | "qn". A wrong answer returns the explanation for that script.
static func check_sorter(id: String, pick: String) -> Dictionary:
	var e := sorter_item(id)
	if e.is_empty() or not SCRIPTS.has(pick):
		return {"ok": false, "point": 0, "why": {}, "wrong": {}}
	var ok := pick == str(e["answer"])
	return {"ok": ok, "point": 1 if ok else 0, "why": e["why"], "wrong": {} if ok else e["wrong"].get(pick, {})}


## ---- then-and-now (ordering tiles) --------------------------------------------------------------------

## Tiles of a step in the right order. Each: {"label": text for the tile, "glyph", "gloss"}.
static func order_tiles(step: String) -> Array:
	var p := proverb()
	var out: Array = []
	if p.is_empty():
		return out
	match step:
		"han":
			for t in p["han"]:
				out.append({"label": str(t["reading"]), "glyph": str(t["glyph"]), "gloss": t["gloss"]})
		"nom":
			for t in p["nom"]:
				out.append({"label": str(t["reading"]), "glyph": str(t["glyph"]), "gloss": t["gloss"]})
		_:
			for w in p["words"]:
				out.append({"label": str(w), "glyph": "", "gloss": {}})
	return out


## Display order of the tile indexes of a step (a permutation that is never already sorted).
static func order_shuffle(step: String, seed: int) -> Array:
	var n := order_tiles(step).size()
	var idx: Array = range(n)
	if n < 2:
		return idx
	var r := shuffled(idx, seed * 3 + STEPS.find(step) + 1)
	var tries := 0
	while r == idx and tries < 8:
		tries += 1
		r = shuffled(idx, seed * 3 + STEPS.find(step) + 1 + tries * 101)
	if r == idx:
		r = idx.duplicate()
		r.reverse()
	return r


## `taken` are the tile indexes already tapped in order; `pick` is the next tap.
static func order_ok(step: String, taken: Array, pick: int) -> bool:
	return pick == taken.size() and pick < order_tiles(step).size()


static func order_done(step: String, taken: Array) -> bool:
	return taken.size() >= order_tiles(step).size()


## ---- flow ---------------------------------------------------------------------------------------------

## Pages of a room, in order. Fact pages first; in the Nom room the puzzles follow the first two facts
## and the remaining facts (origin, legend, literature) come last; sorter room = every sorter item.
static func pages(room: String, seed: int = 0) -> Array:
	var out: Array = []
	var fl := facts(room)
	match room:
		"nom":
			for i in fl.size():
				if i == 2:
					for e in nom_entries():
						out.append({"kind": "nom", "id": str(e["id"])})
				out.append({"kind": "fact", "id": str(fl[i]["id"])})
			if fl.size() <= 2:
				for e in nom_entries():
					out.append({"kind": "nom", "id": str(e["id"])})
		"thennow":
			for f in fl:
				out.append({"kind": "fact", "id": str(f["id"])})
			for s in STEPS:
				out.append({"kind": "order", "id": s})
		"sorter":
			for id in sorter_order(seed):
				out.append({"kind": "sorter", "id": str(id)})
		_:
			for f in fl:
				out.append({"kind": "fact", "id": str(f["id"])})
	return out


static func new_state() -> Dictionary:
	return {"room": 0, "score": 0, "stamps": [], "scored": []}


## Adds the point of a page; negative or absurd values are ignored. With a page `key` ("nom:nom_ba") each page counts once,
## however often the room is replayed, and the score never exceeds max_score(). Returns true when a point was added.
static func award(state: Dictionary, pts: int, key: String = "") -> bool:
	if pts <= 0:
		return false
	if key != "":
		var sc: Array = state["scored"]
		if sc.has(key):
			return false
		sc.append(key)
		state["score"] = sc.size()
		return true
	state["score"] = int(state["score"]) + 1
	return true


static func stamp(state: Dictionary, room: String) -> void:
	if ROOMS.has(room) and not (state["stamps"] as Array).has(room):
		(state["stamps"] as Array).append(room)


static func has_stamp(state: Dictionary, room: String) -> bool:
	return (state["stamps"] as Array).has(room)


static func finished(state: Dictionary) -> bool:
	return (state["stamps"] as Array).size() >= ROOMS.size()


## Highest possible score: one point per Nom puzzle and per sorter item.
static func max_score() -> int:
	return nom_entries().size() + sorter_items().size()


## The Nom puzzles and sorter answers are all answerable: every Nom entry has one sound part, one meaning part, two decoys.
static func playable() -> bool:
	if nom_entries().size() < 6 or sorter_items().size() < 4 or proverb().is_empty():
		return false
	for e in nom_entries():
		var roles := {}
		for p in e["parts"]:
			roles[str(p["role"])] = true
		if not (roles.has("sound") and roles.has("meaning")) or (e["decoys"] as Array).size() < 2:
			return false
	return true
