extends RefCounted
## "Thu tu qua khu" (Letters from the Past) logic. Pure static functions, headless-testable:
##   const LT := preload("res://src/core/letters.gd")
##   var all: Array = LT.letters()
##   LT.is_unlocked(letter, Save.d["done"], Save.get_v("ltr_all", false))
## Data: src/data/letters.json (AI draft, needs teacher review). Every letter is FICTION; its `facts`
## (2-3 items, label "true" | "disputed", with source names) are the only history in it.
##
## Letter: {id, ep (episode id), writer:{vi,en}, to:{vi,en}, when:{vi,en}, body:{vi,en} (60-110 words),
##          facts:[{label, vi, en, src}] x2-3, q:{vi,en}, a:{vi,en}}

const PATH := "res://src/data/letters.json"
const LABELS: Array[String] = ["true", "disputed"]
const MIN_WORDS := 60
const MAX_WORDS := 110

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func letters() -> Array:
	return data().get("letters", [])


static func _tx(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, ""))
	return ""


static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and _tx(d, "vi").strip_edges() != "" and _tx(d, "en").strip_edges() != ""


static func word_count(s: String) -> int:
	var n := 0
	for w in s.split(" ", false):
		if w.strip_edges() != "":
			n += 1
	return n


## Problems found in a letter (empty = fine). ep_ids: every known episode id.
static func validate(l: Dictionary, ep_ids: Array) -> Array:
	var errs: Array = []
	var id := str(l.get("id", ""))
	if id == "":
		errs.append("letter without id")
	if not ep_ids.has(str(l.get("ep", ""))):
		errs.append("%s: unknown episode %s" % [id, str(l.get("ep", ""))])
	for k in ["writer", "to", "when", "body", "q", "a"]:
		if not _bi_ok(l.get(k, null)):
			errs.append("%s: %s missing vi/en" % [id, k])
	for lang in ["vi", "en"]:
		var n := word_count(_tx(l.get("body", null), lang))
		if n < MIN_WORDS or n > MAX_WORDS:
			errs.append("%s: %s body has %d words (need %d-%d)" % [id, lang, n, MIN_WORDS, MAX_WORDS])
	var facts: Array = l.get("facts", [])
	if facts.size() < 2 or facts.size() > 3:
		errs.append("%s: needs 2-3 facts, has %d" % [id, facts.size()])
	for f in facts:
		if not (f is Dictionary):
			errs.append("%s: bad fact" % id)
			continue
		if not LABELS.has(str(f.get("label", ""))):
			errs.append("%s: fact with bad label" % id)
		if str(f.get("vi", "")).strip_edges() == "" or str(f.get("en", "")).strip_edges() == "":
			errs.append("%s: fact missing vi/en" % id)
		if str(f.get("src", "")).strip_edges() == "":
			errs.append("%s: fact without source" % id)
	return errs


## True when the player may open the letter: its episode is cleared, or "Mo het" was pressed.
## done: {episode id: true} (Save.d["done"]).
static func is_unlocked(l: Dictionary, done: Dictionary, open_all: bool) -> bool:
	return open_all or done.has(str(l.get("ep", "")))


static func unlocked_count(done: Dictionary, open_all: bool) -> int:
	var n := 0
	for l in letters():
		if is_unlocked(l, done, open_all):
			n += 1
	return n


## Marks a letter read in a {letter id: true} map; returns the new map.
static func mark_read(read: Dictionary, id: String) -> Dictionary:
	var out: Dictionary = read.duplicate()
	out[id] = true
	return out


static func read_count(read: Dictionary) -> int:
	var n := 0
	for l in letters():
		if read.has(str(l["id"])):
			n += 1
	return n


## Index of the next letter in direction dir (+1 / -1), skipping nothing; -1 when there is none.
static func step(idx: int, dir: int) -> int:
	var j := idx + dir
	if j < 0 or j >= letters().size():
		return -1
	return j
