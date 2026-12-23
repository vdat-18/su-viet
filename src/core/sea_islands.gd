extends RefCounted
## "Bien dao Viet Nam" (seas and islands) core. Pure: no nodes, no Save access, deterministic for a seed.
##   const SEA := preload("res://src/core/sea_islands.gd")
##   SEA.statements_of("law")          # the sourced points of a topic
##   var round := SEA.make_round(10, 7) # quiz round: Array of {"q": quiz index, "order": option order}
##   SEA.validate()                    # Array of problems (empty = data is consistent)
## Data: src/data/sea_islands.json. AI DRAFT: needs review by a law-of-the-sea and history expert and a teacher.
## Rules of the data (checked by validate and by tests/sea_islands_tests.gd):
##  - every statement has a topic, a label and at least two distinct, defined sources;
##  - a statement with a year (year != 0) names that year in both languages;
##  - labels: fact (documented), legal (rule or decision), position (one party's view), disputed (several views);
##  - every quiz question has four distinct options, one correct, and points to the statement that backs it;
##  - no hostile words; other states' views are present.
## Sources are listed in the data by id (title and url); the screen shows titles only.

const PATH := "res://src/data/sea_islands.json"
const TOPICS: Array[String] = ["geo", "law", "doc", "modern", "heritage"]
const LABELS: Array[String] = ["fact", "legal", "position", "disputed"]
const MIN_SOURCES := 2
const QUIZ_LEN := 10
## Words that must never appear in the content (hostile or inflammatory language).
const BANNED: Array[String] = ["xâm lược", "kẻ thù", "bành trướng", "cướp", "hung hăng", "giặc", "quân thù", "invader", "enemy", "aggress", "thieves", "stole"]

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func statements() -> Array:
	return data().get("statements", [])


static func docs() -> Array:
	return data().get("docs", [])


static func terms() -> Array:
	return data().get("terms", [])


static func quiz() -> Array:
	return data().get("quiz", [])


static func places() -> Array:
	return (data().get("schematic", {}) as Dictionary).get("places", [])


static func statement(id: String) -> Dictionary:
	for s in statements():
		if str(s["id"]) == id:
			return s
	return {}


static func statements_of(topic: String) -> Array:
	var out: Array = []
	for s in statements():
		if str(s["topic"]) == topic:
			out.append(s)
	return out


## Display titles of a statement's sources (the screen never shows raw urls).
static func source_titles(src_ids: Array) -> Array:
	var tbl: Dictionary = data().get("sources", {})
	var out: Array = []
	for id in src_ids:
		out.append(str((tbl.get(str(id), {}) as Dictionary).get("title", str(id))))
	return out


static func label_ok(l: String) -> bool:
	return LABELS.has(l)


## Does the text (either language) mention a banned word?
static func hostile(text: String) -> bool:
	var low := text.to_lower()
	for w in BANNED:
		if low.contains(w):
			return true
	return false


# ---- quiz ----------------------------------------------------------------------------------------

## A quiz round of n questions (at most all of them): shuffled question order and option order, from `seed`.
## Each entry: {"q": index into quiz(), "order": [option indexes as shown]}.
static func make_round(n: int, rng_seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var idx: Array = range(quiz().size())
	_shuffle(idx, rng)
	var out: Array = []
	for i in mini(n, idx.size()):
		var order: Array = [0, 1, 2, 3]
		_shuffle(order, rng)
		out.append({"q": int(idx[i]), "order": order})
	return out


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


## Is the option shown at position `pos` the right one for entry `e` of a round?
static func is_right(e: Dictionary, pos: int) -> bool:
	var order: Array = e["order"]
	if pos < 0 or pos >= order.size():
		return false
	return int(order[pos]) == int((quiz()[int(e["q"])] as Dictionary)["ans"])


## Position (in the shown order) of the right option.
static func right_pos(e: Dictionary) -> int:
	var ans := int((quiz()[int(e["q"])] as Dictionary)["ans"])
	return (e["order"] as Array).find(ans)


## 0..3 stars from the share of right answers (1 star from 50%, 2 from 75%, 3 only for all right).
static func stars(right: int, total: int) -> int:
	if total <= 0:
		return 0
	if right >= total:
		return 3
	if right * 4 >= total * 3:
		return 2
	if right * 2 >= total:
		return 1
	return 0


# ---- validation ----------------------------------------------------------------------------------

## Problems found in the data (empty array = consistent).
static func validate() -> Array:
	var e: Array = []
	var d := data()
	if d.is_empty():
		return ["data file missing or not a Dictionary"]
	var src: Dictionary = d.get("sources", {})
	for k in src:
		var s: Dictionary = src[k]
		if str(s.get("title", "")) == "" or not str(s.get("url", "")).begins_with("http"):
			e.append("source %s needs a title and an http url" % k)
	var ids := {}
	for s in statements():
		var id := str(s.get("id", ""))
		if id == "" or ids.has(id):
			e.append("statement id empty or duplicated: %s" % id)
		ids[id] = true
		if not TOPICS.has(str(s.get("topic", ""))):
			e.append("%s: bad topic" % id)
		if not label_ok(str(s.get("label", ""))):
			e.append("%s: bad label" % id)
		var sl: Array = s.get("src", [])
		var uniq := {}
		for x in sl:
			uniq[str(x)] = true
			if not src.has(str(x)):
				e.append("%s: unknown source %s" % [id, x])
		if uniq.size() < MIN_SOURCES:
			e.append("%s: needs at least %d distinct sources" % [id, MIN_SOURCES])
		for l in ["vi", "en"]:
			var t := str((s.get("text", {}) as Dictionary).get(l, ""))
			if t == "":
				e.append("%s: empty %s text" % [id, l])
			var y := int(s.get("year", 0))
			if y != 0 and not t.contains(str(y)):
				e.append("%s: %s text does not name year %d" % [id, l, y])
			if hostile(t) or hostile(str((s.get("note", {}) as Dictionary).get(l, ""))):
				e.append("%s: hostile wording in %s" % [id, l])
	for t in terms():
		if (t.get("src", []) as Array).size() < MIN_SOURCES:
			e.append("term %s: needs two sources" % t.get("id", "?"))
		for x in t.get("src", []):
			if not src.has(str(x)):
				e.append("term %s: unknown source %s" % [t.get("id", "?"), x])
		for l in ["vi", "en"]:
			if str((t["term"] as Dictionary).get(l, "")) == "" or str((t["def"] as Dictionary).get(l, "")) == "":
				e.append("term %s: empty %s text" % [t.get("id", "?"), l])
			if hostile(str((t["def"] as Dictionary).get(l, ""))):
				e.append("term %s: hostile wording" % t.get("id", "?"))
	for dc in docs():
		if not ids.has(str(dc.get("stmt", ""))):
			e.append("doc %s points to a missing statement" % dc.get("id", "?"))
	for q in quiz():
		var qid := str(q.get("id", "?"))
		var st := statement(str(q.get("stmt", "")))
		if st.is_empty():
			e.append("quiz %s: missing statement" % qid)
		var opts: Array = q.get("opts", [])
		if opts.size() != 4:
			e.append("quiz %s: needs 4 options" % qid)
			continue
		for l in ["vi", "en"]:
			var seen := {}
			for o in opts:
				var tx := str((o as Dictionary).get(l, ""))
				if tx == "" or seen.has(tx):
					e.append("quiz %s: empty or duplicate %s option" % [qid, l])
				seen[tx] = true
		var ans := int(q.get("ans", -1))
		if ans < 0 or ans > 3:
			e.append("quiz %s: bad answer index" % qid)
			continue
		# a year answer must be backed by the statement text
		var ok_t := str((opts[ans] as Dictionary).get("vi", ""))
		if ok_t.is_valid_int() and ok_t.length() == 4 and not st.is_empty():
			if not str((st["text"] as Dictionary)["vi"]).contains(ok_t):
				e.append("quiz %s: answer %s is not in statement %s" % [qid, ok_t, st["id"]])
	return e
