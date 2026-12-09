extends RefCounted
## "Tên đường quê em" (street names): look up who or what a street is named after, plus the 5-question
## "Who is this street named for?" quiz. Pure helpers, searched in memory (about 80 short entries).
## Data: src/data/street_names.json (AI draft, check: true, see docs/research/street_names.md).
## Save keys: sn_seen (Array of ids opened), sn_best (best quiz score, 0-5).

const PATH := "res://src/data/street_names.json"
const QUIZ_LEN := 5
const CHOICES := 4
const MAX_RESULTS := 12
const KINDS: Array[String] = ["person", "event", "place", "legend"]
## Words people put in front of a name ("đường Lê Lợi"); ignored when searching.
const PREFIXES: Array[String] = ["duong", "pho", "street", "road", "st", "ngo", "ngach"]
## Tap-to-open grid: well-known streets (ids in the data file).
const SUGGEST: Array[String] = [
	"tran_hung_dao", "le_loi", "hai_ba_trung", "quang_trung", "ly_thuong_kiet", "dien_bien_phu",
	"nguyen_trai", "ho_chi_minh", "ly_thai_to", "ngo_quyen", "cach_mang_thang_tam", "ba_muoi_thang_tu",
	"hai_thang_chin", "nguyen_du", "phan_boi_chau", "le_thanh_tong",
]

static var _cache: Dictionary = {}
static var _folded: Dictionary = {}   # id -> {"n": [folded names], "a": [folded aliases]}


static func load_all() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
		_folded = {}
	return _cache


static func items(d: Dictionary) -> Array:
	return d.get("items", [])


static func item(d: Dictionary, id: String) -> Dictionary:
	for it: Dictionary in items(d):
		if str(it["id"]) == id:
			return it
	return {}


## Lowercase, no diacritics (đ = d), anything that is not a letter or digit becomes one space.
static func fold(s: String) -> String:
	var f := Loc.fold(s)
	var out := ""
	for ch in f:
		var c := ch.unicode_at(0)
		if c >= 0x300 and c <= 0x36F:
			continue
		if (c >= 48 and c <= 57) or (c >= 97 and c <= 122) or c > 127:
			out += ch
		else:
			out += " "
	return " ".join(out.split(" ", false))


## The query without a leading "đường / phố / street".
static func clean_query(q: String) -> String:
	var f := fold(q)
	var words: Array = Array(f.split(" ", false))
	while words.size() > 1 and PREFIXES.has(words[0]):
		words.remove_at(0)
	return " ".join(words)


static func _keys(it: Dictionary) -> Dictionary:
	var id := str(it["id"])
	if not _folded.has(id):
		var names: Array = [fold(str(it["vi"])), fold(str(it["en"]))]
		var al: Array = []
		for a in it.get("alias", []):
			al.append(fold(str(a)))
		_folded[id] = {"n": names, "a": al}
	return _folded[id]


## Lower is better; -1 = no match.
static func _score(it: Dictionary, q: String) -> int:
	var k := _keys(it)
	var best := -1
	for n: String in k["n"]:
		var s := _score_one(n, q, 0)
		if s >= 0 and (best < 0 or s < best):
			best = s
	for a: String in k["a"]:
		var s := _score_one(a, q, 4)
		if s >= 0 and (best < 0 or s < best):
			best = s
	return best


static func _score_one(text: String, q: String, base: int) -> int:
	if text == q:
		return base
	if text.begins_with(q):
		return base + 1
	if (" " + text).contains(" " + q):
		return base + 2
	if text.contains(q):
		return base + 3
	return -1


## Items matching the typed text, best first (name, then alias; whole word before part of a word).
static func search(d: Dictionary, query: String, limit: int = MAX_RESULTS) -> Array:
	var q := clean_query(query)
	if q.length() < 2 and not q.is_valid_int():
		return []
	var hits: Array = []
	var all := items(d)
	for i in all.size():
		var s := _score(all[i], q)
		if s >= 0:
			hits.append([s, i])
	hits.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = []
	for h in hits:
		out.append(all[h[1]])
		if out.size() >= limit:
			break
	return out


static func suggestions(d: Dictionary) -> Array:
	var out: Array = []
	for id in SUGGEST:
		var it := item(d, id)
		if not it.is_empty():
			out.append(it)
	return out


static func name_of(it: Dictionary, lang: String) -> String:
	return str(it.get(lang, it.get("vi", "")))


static func years_of(it: Dictionary, lang: String) -> String:
	return str(it.get("y" + lang[0], it.get("yv", "")))


static func tag_of(it: Dictionary, lang: String) -> String:
	return str(it.get("t" + lang[0], it.get("tv", "")))


static func desc_of(it: Dictionary, lang: String) -> String:
	return str(it.get("d" + lang[0], it.get("dv", "")))


## 5 questions: [{id, options: [item ids, 4], answer: index}]. The street is the question, the options are
## one-line descriptions (tags). Wrong options come from the same kind first. Same seed gives the same quiz.
static func quiz(d: Dictionary, rng: RandomNumberGenerator, count: int = QUIZ_LEN) -> Array:
	var all: Array = items(d).duplicate()
	shuffle(all, rng)
	var out: Array = []
	for it: Dictionary in all:
		if out.size() >= count:
			break
		var same: Array = all.filter(func(o): return o["id"] != it["id"] and o["k"] == it["k"])
		var rest: Array = all.filter(func(o): return o["id"] != it["id"] and o["k"] != it["k"])
		shuffle(same, rng)
		shuffle(rest, rng)
		var opts: Array = [str(it["id"])]
		for o: Dictionary in same + rest:
			if opts.size() >= CHOICES:
				break
			opts.append(str(o["id"]))
		shuffle(opts, rng)
		out.append({"id": str(it["id"]), "options": opts, "answer": opts.find(str(it["id"]))})
	return out


static func shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


# ---- save (namespace sn_) -----------------------------------------------------------------------

static func seen(save: Object) -> Array:
	var v: Variant = save.call("get_v", "sn_seen", [])
	return v if v is Array else []


static func mark_seen(save: Object, id: String) -> bool:
	var s := seen(save)
	if s.has(id):
		return false
	s.append(id)
	save.call("set_v", "sn_seen", s)
	return true


static func best(save: Object) -> int:
	return int(save.call("get_v", "sn_best", 0))


## Stores the score when it beats the best one. Returns true on a new best.
static func record_score(save: Object, score: int) -> bool:
	if score > best(save):
		save.call("set_v", "sn_best", score)
		return true
	return false
