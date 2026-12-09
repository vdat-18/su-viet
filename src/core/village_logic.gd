extends RefCounted
## "Build your village" rules. Pure functions only (no autoloads): preload or load this file.
## Rice is never stored as a balance: balance = earned(save) - price of what stands in the village,
## so taking a thing away gives all its rice back and nothing can be lost.
## Save keys: "village" (strings "<id>@<cell>") and "village_merit_peak" (most merit ever seen here;
## merit is spent in the shop, the peak keeps the rice it already gave).

const KEY := "village"
const PEAK_KEY := "village_merit_peak"
const COLS := 6
const ROWS := 4
const GIFT := 30  # enough to start building on the first visit

## [id, price]. Names are "vl_n_<id>", facts "vl_f_<id>" in src/data/ui/village.json.
const ITEMS: Array = [
	["ruong", 10], ["tre", 10], ["cau", 15], ["ao", 15], ["cauxk", 15],
	["nha", 20], ["gieng", 20], ["trau", 20], ["thuyen", 20], ["da", 25],
	["cong", 30], ["cho", 30], ["chua", 45], ["dinh", 60],
]


static func price(id: String) -> int:
	for it: Array in ITEMS:
		if it[0] == id:
			return it[1]
	return -1


static func _num(v: Variant) -> int:
	return maxi(0, int(v)) if v is int or v is float else 0


static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


## All the rice this progress has ever earned.
static func earned(save: Dictionary) -> int:
	var n := GIFT
	n += _dict(save.get("done")).size() * 20  # finished chapters
	for s in _dict(save.get("stars")).values():
		n += _num(s) * 5
	var right := 0
	for q in _dict(save.get("quiz")).values():
		right += _num(_dict(q).get("right"))
	n += mini(right, 300)  # right answers in lessons and quizzes
	n += _num(save.get("daily_total")) * 5
	n += _dict(save.get("jigsaw_best")).size() * 8
	n += mini(_num(save.get("drum_best")), 20) * 4
	n += mini(_num(save.get("wins")), 50) * 3
	n += peak(save) * 2  # mini games pay in merit
	return n


static func peak(save: Dictionary) -> int:
	return mini(maxi(_num(save.get(PEAK_KEY)), _num(save.get("merit"))), 100000)


## Saved strings -> {cell: id}. Junk, unknown things and doubled cells are dropped.
static func parse(v: Variant) -> Dictionary:
	var out := {}
	if not v is Array:
		return out
	for e in v:
		if not e is String:
			continue
		var p: PackedStringArray = (e as String).split("@")
		if p.size() != 2 or price(p[0]) < 0 or not p[1].is_valid_int():
			continue
		var c := int(p[1])
		if c >= 0 and c < COLS * ROWS and not out.has(c):
			out[c] = p[0]
	return out


static func serialize(village: Dictionary) -> Array:
	var cells := village.keys()
	cells.sort()
	return cells.map(func(c): return "%s@%d" % [village[c], c])


static func spent(village: Dictionary) -> int:
	var n := 0
	for id: String in village.values():
		n += price(id)
	return n


## Rice left to spend (never below zero, e.g. after importing less progress).
static func balance(save: Dictionary, village: Dictionary) -> int:
	return maxi(0, earned(save) - spent(village))


## "" when placed (the village is changed), else "cell", "item", "taken" or "rice".
static func place(village: Dictionary, cell: int, id: String, rice: int) -> String:
	if cell < 0 or cell >= COLS * ROWS:
		return "cell"
	if price(id) < 0:
		return "item"
	if village.has(cell):
		return "taken"
	if rice < price(id):
		return "rice"
	village[cell] = id
	return ""


static func remove(village: Dictionary, cell: int) -> bool:
	return village.erase(cell)


## Cell one step from `cell`, or -1 when that leaves the grid.
static func step(cell: int, dir: Vector2i) -> int:
	var p := Vector2i(cell % COLS, floori(cell / float(COLS))) + dir
	if p.x < 0 or p.y < 0 or p.x >= COLS or p.y >= ROWS:
		return -1
	return p.y * COLS + p.x
