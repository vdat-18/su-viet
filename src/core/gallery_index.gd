extends RefCounted
## Phòng tranh index: every illustration of every episode (card, backdrop, story beats) that exists
## as an art file, with a caption taken from the episode's own text. Nothing here loads a texture.
## Item: {ep, ep_title, art, caption {vi,en}, unlocked, voice (path or "")}.

const ART_DIR := "res://assets/art/"
const VO_DIR := "res://assets/audio/vo/"
const MAX_SENTENCES := 2
const MAX_CHARS := 230

static var _exists: Dictionary = {}
static var _base: Array = []      # the part of every item that never changes: {ep, ep_title, art, caption, vo}
static var _base_eps := -1        # Data.episodes.size() the base was built for
static var _vo_found: Dictionary = {}  # voice paths seen to exist (a mounted voice pack never goes away)


static func has_art(key: String) -> bool:
	if key == "":
		return false
	if not _exists.has(key):
		_exists[key] = ResourceLoader.exists(ART_DIR + key + ".webp") or ResourceLoader.exists(ART_DIR + key + ".png")
	return _exists[key]


## All items in episode order. Per episode: card, backdrop, then the story beats in order. No duplicates.
## The captions (sentence splitting is slow in GDScript) are worked out once; only `unlocked` and `voice`,
## which can change while the game runs, are looked at on every call. Every item is a fresh Dictionary.
static func build() -> Array:
	if _base_eps != Data.episodes.size():
		_base = _build_base()
		_base_eps = Data.episodes.size()
	var out: Array = []
	var done_of: Dictionary = {}
	for b: Dictionary in _base:
		var id: String = b["ep"]
		if not done_of.has(id):
			done_of[id] = Save.episode_done(id)
		out.append({"ep": id, "ep_title": b["ep_title"], "art": b["art"], "caption": b["caption"],
			"unlocked": done_of[id], "voice": _voice(str(b["vo"]))})
	return out


static func _voice(path: String) -> String:
	if path == "":
		return ""
	if _vo_found.has(path):
		return path
	if ResourceLoader.exists(path):
		_vo_found[path] = true
		return path
	return ""


static func _build_base() -> Array:
	var out: Array = []
	for ep in Data.episodes:
		var id := str(ep.get("id", ""))
		var art: Dictionary = ep.get("art", {})
		var blurb: Variant = ep.get("blurb", {})
		var seen: Dictionary = {}
		var add := func(key: String, caption: Dictionary, voice: String) -> void:
			if seen.has(key) or not has_art(key):
				return
			seen[key] = true
			out.append({"ep": id, "ep_title": ep.get("title", ""), "art": key, "caption": caption, "vo": voice})
		for k: String in ["card", "bg"]:
			add.call(str(art.get(k, "")), _shorten_pair(blurb), "")
		for part: String in ["intro", "outro"]:
			var beats: Array = ep.get(part, [])
			for i in beats.size():
				var b: Dictionary = beats[i]
				var vo := "%s%s_%s%d.mp3" % [VO_DIR, id, part, i]
				add.call(str(b.get("art", "")), _shorten_pair(b.get("text", "")), vo)
	return out


## [unlocked, total].
static func counts() -> Array:
	var have := 0
	var items := build()
	for it in items:
		if it["unlocked"]:
			have += 1
	return [have, items.size()]


static func _shorten_pair(d: Variant) -> Dictionary:
	if d is Dictionary:
		return {"vi": _shorten(str(d.get("vi", ""))), "en": _shorten(str(d.get("en", "")))}
	var s := _shorten(str(d))
	return {"vi": s, "en": s}


## First one or two whole sentences, kept under MAX_CHARS (a single long sentence is kept whole).
static func _shorten(s: String) -> String:
	s = s.strip_edges().replace("\n", " ")
	var out := ""
	var n := 0
	var start := 0
	var len := s.length()
	for i in len:
		var ch := s.unicode_at(i)
		var end := (ch == 46 or ch == 33 or ch == 63 or ch == 0x2026) and (i + 1 >= len or s.unicode_at(i + 1) == 32)  # . ! ? …
		if end:
			var cur := s.substr(start, i - start + 1)
			if out != "" and out.length() + cur.length() + 1 > MAX_CHARS:
				break
			out = (out + " " + cur.strip_edges()).strip_edges()
			start = i + 1
			n += 1
			if n >= MAX_SENTENCES:
				break
	if out == "":
		out = s if s.length() <= MAX_CHARS else s.substr(0, MAX_CHARS).strip_edges() + "…"
	return out
