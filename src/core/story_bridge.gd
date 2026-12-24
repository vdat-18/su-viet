extends RefCounted
## "Previously / next time" lines that tie the episodes into one story (src/data/story_bridges.json).
## Both calls return text in the current language, or "" for an unknown episode.

const PATH := "res://src/data/story_bridges.json"
const OPENERS: Array[String] = ["ep00_tiensu_dongson", "ep01_hongbang"]

static var _data: Dictionary = {}


static func previous(ep_id: String) -> String:
	return _line(ep_id, "prev")


## The "Previously..." ribbon of the story screen. The first two episodes have nothing to recap
## (their "prev" line opens the book), so they get none.
static func ribbon(ep_id: String) -> String:
	return "" if ep_id in OPENERS else previous(ep_id)


static func next(ep_id: String) -> String:
	return _line(ep_id, "next")


static func _line(ep_id: String, key: String) -> String:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	var e: Variant = _data.get(ep_id)
	return Loc.pick(e.get(key, "")) if e is Dictionary else ""
