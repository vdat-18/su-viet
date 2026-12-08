extends RefCounted
## Phòng tranh index: every illustration of every episode (card, backdrop, story beats) that exists
## as an art file, with a caption taken from the episode's own text. Nothing here loads a texture.
## Item: {ep, ep_title, art, caption {vi,en}, unlocked, voice (path or "")}.

const ART_DIR := "res://assets/art/"
const VO_DIR := "res://assets/audio/vo/"
const MAX_SENTENCES := 2
const MAX_CHARS := 230

static var _exists: Dictionary = {}


static func has_art(key: String) -> bool:
	if key == "":
		return false
	if not _exists.has(key):
		_exists[key] = ResourceLoader.exists(ART_DIR + key + ".webp") or ResourceLoader.exists(ART_DIR + key + ".png")
	return _exists[key]


## All items in episode order. Per episode: card, backdrop, then the story beats in order. No duplicates.
static func build() -> Array:
	var out: Array = []
	for ep in Data.episodes:
		var id := str(ep.get("id", ""))
		var done := Save.episode_done(id)
		var art: Dictionary = ep.get("art", {})
		var blurb: Variant = ep.get("blurb", {})
		var seen: Dictionary = {}
		var add := func(key: String, caption: Dictionary, voice: String) -> void:
			if seen.has(key) or not has_art(key):
				return
			seen[key] = true
			out.append({"ep": id, "ep_title": ep.get("title", ""), "art": key, "caption": caption,
				"unlocked": done, "voice": voice})
		for k: String in ["card", "bg"]:
			add.call(str(art.get(k, "")), _shorten_pair(blurb), "")
		for part: String in ["intro", "outro"]:
			var beats: Array = ep.get(part, [])
			for i in beats.size():
				var b: Dictionary = beats[i]
				var vo := "%s%s_%s%d.mp3" % [VO_DIR, id, part, i]
				add.call(str(b.get("art", "")), _shorten_pair(b.get("text", "")), vo if ResourceLoader.exists(vo) else "")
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
	var cur := ""
	for i in s.length():
		cur += s[i]
		var end := s[i] in ".!?…" and (i + 1 >= s.length() or s[i + 1] == " ")
		if end:
			if out != "" and out.length() + cur.length() + 1 > MAX_CHARS:
				break
			out = (out + " " + cur.strip_edges()).strip_edges()
			cur = ""
			n += 1
			if n >= MAX_SENTENCES:
				break
	if out == "":
		out = s if s.length() <= MAX_CHARS else s.substr(0, MAX_CHARS).strip_edges() + "…"
	return out
