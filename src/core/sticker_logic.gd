extends RefCounted
## Sticker book rules. Pure functions; only catalog() looks at the play mode (learn.gd). Preload or load this file.
## A sticker: {id, need, n, art, shape}. `art` is a file in assets/art; "" means `shape` is drawn by code.
## Episode stickers are {id: "ep_<episode id>", need: "ep", ep: <episode id>, art: card art}.
## Save keys: "stickers_got" (ids already earned; they stay, even if a streak later breaks) and
## "stickers_placed" (strings "<id>@<x>@<y>", x / y = 0..1000 on the picture; later = on top).

const Learn := preload("res://src/core/learn.gd")
const GOT_KEY := "stickers_got"
const PLACED_KEY := "stickers_placed"
const MAX_PLACED := 60
const UNITS := 1000.0

## [id, need, n, art, shape]. Names are "sk_n_<id>", how to earn is "sk_how_<need>" in stickers.json.
const DEFS: Array = [
	["lotus", "free", 0, "", "lotus"], ["cloud", "free", 0, "", "cloud"], ["fish", "free", 0, "", "fish"],
	["flag", "done", 1, "", "flag"], ["boat", "done", 3, "spr_player", ""], ["hero", "done", 5, "spr_hero_land", ""],
	["star", "stars", 1, "", "star"], ["medal", "three", 1, "", "medal"],
	["drum", "drum", 1, "", "drum"], ["kite", "drum", 5, "", "kite"],
	["puzzle", "jigsaw", 1, "", "puzzle"],
	["sun", "daily", 1, "", "sun"], ["bamboo", "streak", 3, "", "bamboo"],
	["lantern", "season", 1, "", "lantern"], ["blossom", "season", 3, "", "blossom"],
]

## "Chơi thôi": days with a battle that earn the stickers which otherwise need the daily or holiday questions.
const PLAY_DAYS := {"sun": 1, "bamboo": 3, "lantern": 5, "blossom": 7}


## Every sticker in book order. `episodes`: [{id, art: {card}}] as in Data.episodes.
static func catalog(episodes: Array = []) -> Array:
	var out: Array = []
	var play := not Learn.on()
	for d: Array in DEFS:
		var s := {"id": d[0], "need": d[1], "n": d[2], "art": d[3], "shape": d[4]}
		if play and PLAY_DAYS.has(d[0]):
			s.merge({"need": "days", "n": PLAY_DAYS[d[0]], "or": s.duplicate()}, true)  # the first way still counts
		out.append(s)
	for ep: Dictionary in episodes:
		var card := str((ep.get("art", {}) as Dictionary).get("card", ""))
		var id := str(ep.get("id", ""))
		if card != "" and id != "":
			out.append({"id": "ep_" + id, "need": "ep", "n": 1, "art": card, "shape": "", "ep": id})
	return out


static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


static func _num(v: Variant) -> int:
	return int(v) if v is int or v is float else 0


static func meets(s: Dictionary, save: Dictionary) -> bool:
	var n := int(s["n"])
	match str(s["need"]):
		"free":
			return true
		"ep":
			return _dict(save.get("done")).has(s["ep"])
		"done":
			return _dict(save.get("done")).size() >= n
		"stars", "three":
			var floor_v := 3 if s["need"] == "three" else 1
			return _dict(save.get("stars")).values().any(func(v): return _num(v) >= floor_v)
		"drum":
			return _num(save.get("drum_best")) >= n
		"jigsaw":
			return _dict(save.get("jigsaw_best")).size() >= n
		"daily":
			return maxi(_num(save.get("daily_total")), _num(save.get("daily_streak"))) >= n
		"streak":
			return _num(save.get("daily_streak")) >= n
		"days":
			var days := _dict(_dict(save.get("journal")).get("days")).values()
			return meets(s["or"], save) or days.filter(func(e): return _dict(e).has("battle")).size() >= n
		"season":
			var a: Variant = save.get("seasons_done")
			return a is Array and (a as Array).size() >= n
	return false


## {got: every earned id (stored ones first), fresh: the ones not stored yet}.
static func earned(save: Dictionary, cat: Array) -> Dictionary:
	var stored: Variant = save.get(GOT_KEY)
	var got: Array = (stored as Array).duplicate() if stored is Array else []
	var fresh: Array = []
	for s: Dictionary in cat:
		if not got.has(s["id"]) and meets(s, save):
			got.append(s["id"])
			fresh.append(s["id"])
	return {"got": got, "fresh": fresh}


static func item(id: String, pos: Vector2) -> Dictionary:
	return {"id": id, "pos": pos.clamp(Vector2.ZERO, Vector2.ONE)}


## Saved strings -> [{id, pos 0..1}]. Junk and stickers not in the catalog are dropped.
static func parse(v: Variant, cat: Array) -> Array:
	var out: Array = []
	if not v is Array:
		return out
	var known := {}
	for s: Dictionary in cat:
		known[s["id"]] = true
	for e in v:
		if not e is String:
			continue
		var p: PackedStringArray = (e as String).split("@")
		if p.size() == 3 and known.has(p[0]) and p[1].is_valid_int() and p[2].is_valid_int():
			out.append(item(p[0], Vector2(int(p[1]), int(p[2])) / UNITS))
		if out.size() >= MAX_PLACED:
			break
	return out


static func serialize(items: Array) -> Array:
	var out: Array = []
	for it: Dictionary in items:
		var p: Vector2 = it["pos"]
		out.append("%s@%d@%d" % [it["id"], roundi(p.x * UNITS), roundi(p.y * UNITS)])
	return out


## Add on top; false when the picture is full.
static func place(items: Array, id: String, pos: Vector2) -> bool:
	if items.size() >= MAX_PLACED:
		return false
	items.append(item(id, pos))
	return true


## Move item `i` and bring it to the top. Returns its new index, or -1.
static func move(items: Array, i: int, pos: Vector2) -> int:
	if i < 0 or i >= items.size():
		return -1
	var id: String = items[i]["id"]
	items.remove_at(i)
	items.append(item(id, pos))
	return items.size() - 1


## Topmost item under `at` (pixels) on a picture of `size`, stickers of radius `r`. -1 if none.
static func hit(items: Array, at: Vector2, size: Vector2, r: float) -> int:
	for i in range(items.size() - 1, -1, -1):
		if at.distance_to((items[i]["pos"] as Vector2) * size) <= r:
			return i
	return -1
