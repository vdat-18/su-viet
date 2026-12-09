extends RefCounted
## "Tên nước và kinh đô qua các thời" (national names and capitals through the ages): logic behind the
## timeline cards and the 5-question quick quiz. Pure static functions, headless-testable.
## Data: src/data/names_capitals.json (AI draft, check: true, needs a historian's review).
## Not the same as src/core/old_names.gd (present-day place names): this one covers country names and capitals.
## Item: {id, tab:"name"|"capital", label:"true"|"disputed"|"legend", year:{vi,en}, title, who, what, meaning?, note?,
##        eps:[episode ids], gloss?, q_year?, q_who?}   (gloss / q_year / q_who are short answers used by the quiz)
## Quiz question: {item, kind:"meaning"|"who"|"year", options:[{vi,en}] x4, answer:int}
## Save keys: nc_seen (Array of item ids opened), nc_best (best quiz score, 0-5).

const PATH := "res://src/data/names_capitals.json"
const TABS: Array[String] = ["name", "capital"]
const LABELS: Array[String] = ["true", "disputed", "legend"]
const QUIZ_LEN := 5
const CHOICES := 4
const KIND_FIELD := {"meaning": "gloss", "who": "q_who", "year": "q_year"}

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if p is Dictionary:
			_cache = p
	return _cache


static func items() -> Array:
	return data().get("items", [])


static func of_tab(tab: String) -> Array:
	return items().filter(func(i): return str(i["tab"]) == tab)


static func item(id: String) -> Dictionary:
	for i: Dictionary in items():
		if str(i["id"]) == id:
			return i
	return {}


static func txt(v: Variant, lang: String) -> String:
	if v is Dictionary:
		return str((v as Dictionary).get(lang, (v as Dictionary).get("vi", "")))
	return str(v)


# ---- quiz -----------------------------------------------------------------------------------------

## Quiz kinds an item can be asked in (it needs the matching short-answer field).
static func kinds_of(it: Dictionary) -> Array:
	var out: Array = []
	for k: String in KIND_FIELD:
		if it.has(KIND_FIELD[k]):
			out.append(k)
	return out


static func _answers(kind: String, tab_only: String, exclude_id: String) -> Array:
	var out: Array = []
	var seen := {}
	for it: Dictionary in items():
		if str(it["id"]) == exclude_id or not it.has(KIND_FIELD[kind]):
			continue
		if tab_only != "" and str(it["tab"]) != tab_only:
			continue
		var a: Dictionary = it[KIND_FIELD[kind]]
		if not seen.has(str(a["vi"])):
			seen[str(a["vi"])] = true
			out.append(a)
	return out


## 5 questions about 5 different items; deterministic for a given seed. 4 distinct answers each.
static func quiz(seed_value: int, n: int = QUIZ_LEN) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array = items().filter(func(i): return not kinds_of(i).is_empty())
	shuffle(pool, rng)
	var out: Array = []
	for it: Dictionary in pool:
		if out.size() >= n:
			break
		var kinds := kinds_of(it)
		shuffle(kinds, rng)
		for kind: String in kinds:
			var right: Dictionary = it[KIND_FIELD[kind]]
			# prefer wrong answers from the same tab, then from everywhere
			var wrong: Array = _answers(kind, str(it["tab"]), str(it["id"])).filter(func(a): return str(a["vi"]) != str(right["vi"]))
			if wrong.size() < CHOICES - 1:
				wrong = _answers(kind, "", str(it["id"])).filter(func(a): return str(a["vi"]) != str(right["vi"]))
			if wrong.size() < CHOICES - 1:
				continue
			shuffle(wrong, rng)
			var opts: Array = [right] + wrong.slice(0, CHOICES - 1)
			shuffle(opts, rng)
			var at := -1
			for i in opts.size():
				if str(opts[i]["vi"]) == str(right["vi"]):
					at = i
			out.append({"item": str(it["id"]), "kind": kind, "options": opts, "answer": at})
			break
	return out


static func shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


# ---- save (namespace nc_) -------------------------------------------------------------------------

static func seen(save: Object) -> Array:
	var v: Variant = save.call("get_v", "nc_seen", [])
	return v if v is Array else []


static func mark_seen(save: Object, id: String) -> bool:
	var s := seen(save)
	if s.has(id):
		return false
	s.append(id)
	save.call("set_v", "nc_seen", s)
	return true


static func best(save: Object) -> int:
	return int(save.call("get_v", "nc_best", 0))


static func record_score(save: Object, score: int) -> bool:
	if score > best(save):
		save.call("set_v", "nc_best", score)
		return true
	return false
