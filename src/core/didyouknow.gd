extends RefCounted
## "Ban co biet?" tips. Pure static helper, no class_name:
##   const DYK := preload("res://src/core/didyouknow.gd")
##   var tip: Dictionary = DYK.random_tip()
## Nothing is invented: a tip is one verbatim sentence of an existing codex card (Data.codex), with the
## card's own trust label ("true" / "legend" / "fiction") and source. Cards the pupil has unlocked are
## preferred; the last 10 tips are not repeated (state lives only in memory, nothing is saved).
##
## Tip: {"text":{vi,en}, "source":String, "episode":String (episode id), "kind":String, "card":String}
## Returns {} when the data holds no usable card.

const HISTORY := 10
const MIN_LEN := 30

static var _recent: Array = []


static func _d(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, d.get("vi", "")))
	return str(d)


## Split a text into sentences. A sentence ends at ". " / "? " / "! " when an upper-case letter follows,
## so "258 TCN, ..." and "15th century)." style text stay whole. Text is kept verbatim.
static func sentences(s: String) -> Array:
	var out: Array = []
	s = s.strip_edges()
	var start := 0
	var i := 0
	while i < s.length() - 2:
		var c := s[i]
		if (c == "." or c == "?" or c == "!") and s[i + 1] == " ":
			var nx := s[i + 2]
			if nx != nx.to_lower():
				out.append(s.substr(start, i + 1 - start).strip_edges())
				start = i + 2
		i += 1
	var tail := s.substr(start).strip_edges()
	if tail != "":
		out.append(tail)
	return out


## One tip, or {} if there is nothing to show.
static func random_tip(rng: RandomNumberGenerator = null) -> Dictionary:
	var all: Array = []
	var seen: Array = []
	for id in Data.codex:
		var card: Dictionary = Data.codex[id]
		var vi := sentences(_d(card.get("body", ""), "vi"))
		var en := sentences(_d(card.get("body", ""), "en"))
		if vi.is_empty() or str(card.get("source", "")) == "":
			continue
		# pair vi/en by index only when both languages split the same way, else the first sentence only
		var n: int = vi.size() if vi.size() == en.size() else 1
		for k in n:
			var v: String = vi[k]
			var e: String = en[k] if k < en.size() else ""
			if v.length() < MIN_LEN or e == "":
				continue
			var t := {"text": {"vi": v, "en": e}, "source": str(card["source"]), "episode": str(card.get("episode", "")),
					"kind": str(card.get("kind", "true")), "card": str(id), "key": "%s#%d" % [id, k]}
			all.append(t)
			if Save.has_codex(str(id)):
				seen.append(t)
	var pools: Array = [seen, all]
	for pool in pools:
		var fresh: Array = pool.filter(func(t): return not _recent.has(t["key"]))
		if fresh.is_empty():
			continue
		var pick: Dictionary = fresh[rng.randi() % fresh.size() if rng else randi() % fresh.size()]
		_recent.append(pick["key"])
		while _recent.size() > HISTORY:
			_recent.pop_front()
		var res := pick.duplicate()
		res.erase("key")
		return res
	# every candidate was shown in the last 10: drop the history and try once more
	if not _recent.is_empty() and not all.is_empty():
		_recent.clear()
		return random_tip(rng)
	return {}


static func reset_history() -> void:
	_recent.clear()
