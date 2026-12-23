extends RefCounted
## "Leo bac nam thang" (Year Ladder) core. Pure and deterministic: no nodes, no Save access, no autoload.
## Two events are shown, the pupil says which happened first. 12 rungs; the gap between the two years shrinks
## as the pupil climbs (rung 1: centuries apart, rung 12: a few years). A right answer climbs one rung, a wrong
## one drops back one rung (never below 1, never game over). Rung 13 = the summit.
##   const YL := preload("res://src/core/year_ladder.gd")
##   YL.events()                                  -> [{id, key, y}] (years read from the source files)
##   YL.range_of(rung)                            -> [min_gap, max_gap]
##   YL.next_pair(seed, n, rung, used, avoid)     -> {a, b, first ("a"|"b"), gap, key} ({} when nothing is left)
##   YL.after(rung, ok)                           -> the new rung
## Years are never typed here: each id points at an entry of src/data/guess_year.json (label "true", exact year,
## no year_to) or src/data/today.json (kind "true"); the year is read from there. Only the short event names live
## in src/data/ui/year_ladder.json (keys yld_e_<key>). Sources and checks: docs/research/year_ladder.md.

const GY_PATH := "res://src/data/guess_year.json"
const TODAY_PATH := "res://src/data/today.json"
const RUNGS := 12
const SUMMIT := RUNGS + 1
## Allowed gap in years per rung (index rung - 1): far apart first, close last.
const GAPS: Array = [
	[600, 99999], [400, 600], [300, 400], [200, 300], [150, 200], [100, 150],
	[70, 100], [45, 70], [25, 45], [12, 25], [5, 12], [1, 5],
]
## "g:" = src/data/guess_year.json id, "t:" = src/data/today.json id.
const IDS: Array[String] = [
	"g:lugia_envoy", "g:han_destroys", "g:hat_mon", "g:khulien", "g:bachieu248", "g:vanxuan", "g:anam_dohophu",
	"g:khuc_start", "g:bachdang938", "g:ngo_king", "g:dinh968", "g:lehoan_throne", "g:song_withdraw",
	"g:dodo1010", "g:quoctugiam", "g:nhunguyet", "g:chuongduong", "g:bachdang1288", "g:banknote1396",
	"g:ho_throne", "g:da_bang", "g:lamson1418", "g:chilang", "g:lele", "g:toanthu", "g:mac1527",
	"g:nguyenhoang", "g:giadinh1698", "g:taysonrise", "g:quangtrung_throne", "g:ngochoi1789", "g:gialong",
	"g:vietnam1804", "g:luat1815", "g:dainam1838", "g:danang1858", "g:nham_tuat", "g:harmand", "g:canvuong",
	"g:dkns1907", "g:nhalong1911", "g:vnqdd", "g:dang1930", "g:declaration", "g:sobo", "g:vietbac1947",
	"g:dbp", "g:doan559", "g:b52_1972", "g:paris1973", "g:apr30", "g:reunify", "g:dh6", "g:embargo94",
	"g:asean95", "g:wto2007", "g:myson_unesco", "g:dongson_found", "g:vijaya", "g:huyentran", "g:chemo_1069",
	"g:ly_end", "g:thanhtong", "g:dongbodau", "t:hocitadel_2011", "g:fdi1987", "g:election46",
]

static var _cache: Array = []


static func _read(path: String, key: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var p: Variant = JSON.parse_string(f.get_as_text())
	if p is Dictionary and (p as Dictionary).get(key) is Array:
		return (p as Dictionary)[key]
	return []


## The usable events in IDS order. An id whose source entry is missing, not "true" or not an exact year is skipped
## (tests fail on that, so the list and the sources cannot drift apart unnoticed).
static func events() -> Array:
	if not _cache.is_empty():
		return _cache
	var gy := {}
	for e in _read(GY_PATH, "events"):
		gy[str(e.get("id", ""))] = e
	var td := {}
	for e in _read(TODAY_PATH, "events"):
		td[str(e.get("id", ""))] = e
	for full in IDS:
		var y: int = year_of(full, gy, td)
		if y == NO_YEAR:
			continue
		_cache.append({"id": full, "key": full.substr(2), "y": y})
	return _cache


const NO_YEAR := -999999


## The exact year of one source entry, or NO_YEAR when it is not an exact, true entry.
static func year_of(full: String, gy: Dictionary, td: Dictionary) -> int:
	var id := full.substr(2)
	if full.begins_with("g:") and gy.has(id):
		var e: Dictionary = gy[id]
		if str(e.get("label", "")) == "true" and not e.has("year_to") and e.get("year") is float:
			return int(e["year"])
	elif full.begins_with("t:") and td.has(id):
		var e: Dictionary = td[id]
		if str(e.get("kind", "")) == "true" and e.get("y") is float:
			return int(e["y"])
	return NO_YEAR


static func count() -> int:
	return events().size()


static func clean_rung(r: int) -> int:
	return clampi(r, 1, RUNGS)


static func range_of(rung: int) -> Array:
	return GAPS[clean_rung(rung) - 1]


## 0 (far) .. 3 (very close): which group of three rungs.
static func tier_of(rung: int) -> int:
	return (clean_rung(rung) - 1) / 3


## The new rung after an answer: up one when right (SUMMIT after rung 12), down one when wrong (floor 1).
static func after(rung: int, ok: bool) -> int:
	var r := clean_rung(rung)
	if ok:
		return r + 1
	return maxi(1, r - 1)


## Years between two years. There is no year 0, so a pair straddling BCE / CE loses one year (-111 vs 40 = 150).
static func gap_of(y1: int, y2: int) -> int:
	var g := absi(y1 - y2)
	if mini(y1, y2) < 0 and maxi(y1, y2) > 0:
		g -= 1
	return g


static func pair_key(a: Dictionary, b: Dictionary) -> String:
	var x := str(a["id"])
	var y := str(b["id"])
	return (x + "|" + y) if x < y else (y + "|" + x)


## How far a gap is from a rung's allowed range (0 = inside it).
static func miss(rung: int, gap: int) -> int:
	var r := range_of(rung)
	if gap < int(r[0]):
		return int(r[0]) - gap
	if gap > int(r[1]):
		return gap - int(r[1])
	return 0


## Question number n (0-based) for a seed. `used` = {pair_key: true} of pairs already shown (the caller adds the
## new key); `avoid` = event ids of the previous question (not repeated while another choice exists).
## Candidates = unused pairs with the smallest distance from the rung's gap range, so a tier never runs dry.
static func next_pair(seed: int, n: int, rung: int, used: Dictionary, avoid: Array = []) -> Dictionary:
	var ev := events()
	var best := 1 << 30
	var pool: Array = []
	var pool_fresh: Array = []
	for i in ev.size():
		for j in range(i + 1, ev.size()):
			var gap: int = gap_of(int(ev[i]["y"]), int(ev[j]["y"]))
			if gap == 0 or used.has(pair_key(ev[i], ev[j])):
				continue
			var m := miss(rung, gap)
			if m > best:
				continue
			if m < best:
				best = m
				pool = []
				pool_fresh = []
			pool.append([i, j])
			if not avoid.has(ev[i]["id"]) and not avoid.has(ev[j]["id"]):
				pool_fresh.append([i, j])
	var from: Array = pool_fresh if not pool_fresh.is_empty() else pool
	if from.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, n, rung])
	var pick: Array = from[rng.randi_range(0, from.size() - 1)]
	var a: Dictionary = ev[pick[0]]
	var b: Dictionary = ev[pick[1]]
	if rng.randi() % 2 == 1:
		var t := a
		a = b
		b = t
	return {
		"a": a, "b": b,
		"first": "a" if int(a["y"]) < int(b["y"]) else "b",
		"gap": gap_of(int(a["y"]), int(b["y"])),
		"key": pair_key(a, b),
	}


static func is_right(pair: Dictionary, choice: String) -> bool:
	return choice == str(pair.get("first", ""))


## Plays a whole session from a script of answers (true = pick the right one) and returns the rung after each
## question; used by tests and to check the ladder rules without a screen.
static func run_script(seed: int, answers: Array) -> Array:
	var rung := 1
	var used := {}
	var avoid: Array = []
	var out: Array = []
	for n in answers.size():
		var p := next_pair(seed, n, rung, used, avoid)
		if p.is_empty():
			break
		used[p["key"]] = true
		avoid = [p["a"]["id"], p["b"]["id"]]
		rung = after(rung, bool(answers[n]))
		out.append(rung)
		if rung >= SUMMIT:
			break
	return out
