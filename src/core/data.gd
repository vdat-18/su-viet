extends Node
## Loads episode, codex, quiz and gameplay data from JSON. All content is data, not code.

var episodes: Array = []        # ordered list of episode dictionaries
var episode_by_id: Dictionary = {}
var codex: Dictionary = {}      # id -> card (with "episode" added)
var quiz: Array = []            # all questions
var upgrades: Array = []
var perms: Array = []
var npcs: Dictionary = {}
var guide: Dictionary = {}      # Ông Sử connective story


func _ready() -> void:
	var idx: Variant = _read("res://src/data/episodes/index.json")
	if idx is Array:
		for id in idx:
			var e: Variant = _read("res://src/data/episodes/%s.json" % id)
			if e is Dictionary:
				_register(e)
	var u: Variant = _read("res://src/data/upgrades.json")
	if u is Dictionary:
		upgrades = u.get("upgrades", [])
		perms = u.get("perms", [])
	var n: Variant = _read("res://src/data/npcs.json")
	if n is Dictionary:
		npcs = n
	var g: Variant = _read("res://src/data/guide.json")
	if g is Dictionary:
		guide = g


func _register(e: Dictionary) -> void:
	episodes.append(e)
	episode_by_id[e["id"]] = e
	for c in e.get("codex", []):
		c["episode"] = e["id"]
		codex[c["id"]] = c
	for q in e.get("quiz", []):
		q["episode"] = e["id"]
		quiz.append(q)


func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_warning("missing data file: " + path)
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed == null:
		push_error("bad JSON: " + path)
	return parsed


func episode(id: String) -> Dictionary:
	return episode_by_id.get(id, {})


func questions_for(ep_id: String) -> Array:
	return quiz.filter(func(q): return q["episode"] == ep_id)


func upgrade(id: String) -> Dictionary:
	for u in upgrades:
		if u["id"] == id:
			return u
	return {}


func is_unlocked(ep: Dictionary) -> bool:
	if Save.get_v("unlock_all", false):
		return true
	var i := episodes.find(ep)
	if i <= 0:
		return true
	return Save.episode_done(episodes[i - 1]["id"])


## The episode a player should do next: first one not finished yet (the last one when all are done).
## `after` (an episode id) asks for the one following it instead.
func next_episode(after: String = "") -> Dictionary:
	var start := 0
	if after != "":
		for i in episodes.size():
			if episodes[i]["id"] == after:
				start = i + 1
				break
	for i in range(start, episodes.size()):
		if not Save.episode_done(str(episodes[i]["id"])):
			return episodes[i]
	return episodes[episodes.size() - 1] if after == "" else {}
