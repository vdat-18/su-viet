extends RefCounted
## "Tho van xua" logic (src/data/poems.json): loading, fill-in-the-blank questions, line shuffling, checks.
## Static helper, no class_name:   const Poems = preload("res://src/core/poems.gd")
## Save keys (all through the Save autoload): pm_read (ids read), pm_fill (id -> best correct count),
## pm_order (ids whose lines were put in order).

const PATH := "res://src/data/poems.json"
const BLANK := "____"
const KINDS: Array[String] = ["true", "legend", "fiction"]

static var _loaded := false
static var _texts: Array = []
static var _by_id: Dictionary = {}


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (parsed is Dictionary):
		push_warning("poems: cannot read " + PATH)
		return
	for e in parsed.get("texts", []):
		_texts.append(e)
		_by_id[str(e["id"])] = e


static func all() -> Array:
	_load()
	return _texts


static func get_text(id: String) -> Dictionary:
	_load()
	return _by_id.get(id, {})


## Ordering game is only offered for 4-line texts.
static func can_order(id: String) -> bool:
	return get_text(id).get("lines", []).size() == 4


## One fill-in question for blank number `n` of text `id`, or {} when out of range.
## Returns {id, line, word, lines (all lines, the blanked one has BLANK), choices (3), answer (index)}.
static func question(id: String, n: int, seed_value: int) -> Dictionary:
	var e := get_text(id)
	var blanks: Array = e.get("blanks", [])
	if n < 0 or n >= blanks.size():
		return {}
	var b: Dictionary = blanks[n]
	var lines: Array = (e["lines"] as Array).duplicate()
	var li := int(b["line"])
	var word := str(b["word"])
	var at := str(lines[li]).find(word)
	if at < 0:
		return {}
	lines[li] = str(lines[li]).substr(0, at) + BLANK + str(lines[li]).substr(at + word.length())
	var choices: Array = [word]
	choices.append_array(b.get("wrong", []))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + n * 7919
	for i in range(choices.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = choices[i]
		choices[i] = choices[j]
		choices[j] = tmp
	return {"id": id, "line": li, "word": word, "lines": lines, "choices": choices, "answer": choices.find(word)}


static func question_count(id: String) -> int:
	return get_text(id).get("blanks", []).size()


## Permutation of 0..n-1 that is never the identity (n >= 2). perm[i] = index of the line shown in slot i.
static func shuffled(n: int, seed_value: int) -> Array:
	var p: Array = []
	for i in n:
		p.append(i)
	if n < 2:
		return p
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for _try in 20:
		for i in range(n - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp: Variant = p[i]
			p[i] = p[j]
			p[j] = tmp
		if not is_ordered(p):
			return p
	# vanishingly unlikely: rotate by one
	p.push_back(p.pop_front())
	return p


static func is_ordered(perm: Array) -> bool:
	for i in perm.size():
		if int(perm[i]) != i:
			return false
	return true


## Checks the data; returns a list of problems (empty when fine).
static func validate() -> Array[String]:
	_load()
	var errs: Array[String] = []
	if _texts.is_empty():
		errs.append("no texts")
	var seen := {}
	for e in _texts:
		var id := str(e.get("id", ""))
		if id == "" or seen.has(id):
			errs.append("bad or duplicate id '%s'" % id)
		seen[id] = true
		if not KINDS.has(str(e.get("kind", ""))):
			errs.append("%s: bad kind" % id)
		if not str(e.get("source", "")).begins_with("https://"):
			errs.append("%s: no source url" % id)
		for k in ["title", "author", "year", "form", "about"]:
			var d: Variant = e.get(k)
			if not (d is Dictionary) or str(d.get("vi", "")) == "" or str(d.get("en", "")) == "":
				errs.append("%s: %s needs vi and en" % [id, k])
		if str(e.get("modern", {}).get("vi", "")) == "" or str(e.get("translation", {}).get("en", "")) == "":
			errs.append("%s: needs modern.vi and translation.en" % id)
		var lines: Array = e.get("lines", [])
		if lines.size() < 2:
			errs.append("%s: needs 2+ lines" % id)
		var terms: Array = e.get("terms", [])
		if terms.size() < 3 or terms.size() > 6:
			errs.append("%s: needs 3-6 terms" % id)
		var joined := "\n".join(PackedStringArray(lines))
		for t in terms:
			if not joined.contains(str(t.get("w", "?"))):
				errs.append("%s: term '%s' not in the text" % [id, t.get("w", "")])
			if str(t.get("vi", "")) == "" or str(t.get("en", "")) == "":
				errs.append("%s: term '%s' needs vi and en" % [id, t.get("w", "")])
		if e.get("blanks", []).size() < 2:
			errs.append("%s: needs 2+ blanks" % id)
		for i in e.get("blanks", []).size():
			var q := question(id, i, 1)
			if q.is_empty():
				errs.append("%s: blank %d: word not in its line" % [id, i])
			elif (q["choices"] as Array).size() != 3 or (q["choices"] as Array).has(null) or _dups(q["choices"]):
				errs.append("%s: blank %d: needs 3 different choices" % [id, i])
	return errs


static func _dups(a: Array) -> bool:
	var s := {}
	for x in a:
		if s.has(x):
			return true
		s[x] = true
	return false
