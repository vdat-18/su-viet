extends RefCounted
## Classroom playtest data: how many tries, wins, losses and seconds per episode, plus the pupil's last
## difficulty vote and fun vote. Anonymous (no names). Kept in its own file, NOT in the save, so resetting
## progress does not erase what a teacher has collected. One file per profile slot, named like the save:
## slot 1 = user://playtest.json, slot n = user://playtest_<n>.json. Preload this file; no class_name.
## File format: {"eps": {episode_id: {attempts, wins, losses, seconds, diff, fun}}}
##   diff = "" | "easy" | "ok" | "hard"      fun = "" | "boring" | "good"
## Known gap: a battle the pupil abandons (quits mid-run) never reaches results, so it is not counted.

const DIFFS: Array[String] = ["easy", "ok", "hard"]
const FUNS: Array[String] = ["boring", "good"]

## Tests only: when not empty, this path is used instead of the per-slot file.
static var override_path := ""


static func path_of(slot: int) -> String:
	return "user://playtest.json" if slot == 1 else "user://playtest_%d.json" % slot


static func path() -> String:
	if override_path != "":
		return override_path
	return path_of(preload("res://src/core/profiles.gd").active_slot())


static func _blank() -> Dictionary:
	return {"attempts": 0, "wins": 0, "losses": 0, "seconds": 0, "diff": "", "fun": ""}


## All stored data: episode id -> record (every field present and sane).
static func load_all() -> Dictionary:
	var out := {}
	var at := path()   # asks the profiles file every time
	if not FileAccess.file_exists(at):
		return out
	var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(at))
	if not (p is Dictionary and p.get("eps") is Dictionary):
		return out
	for id in (p["eps"] as Dictionary):
		var r: Variant = (p["eps"] as Dictionary)[id]
		if not (r is Dictionary):
			continue
		var d := _blank()
		for k in ["attempts", "wins", "losses", "seconds"]:
			d[k] = maxi(0, int(r.get(k, 0)))
		d["diff"] = str(r.get("diff", "")) if DIFFS.has(str(r.get("diff", ""))) else ""
		d["fun"] = str(r.get("fun", "")) if FUNS.has(str(r.get("fun", ""))) else ""
		out[str(id)] = d
	return out


static func _store(eps: Dictionary) -> void:
	var f := FileAccess.open(path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"eps": eps}, "\t"))


## Count one finished battle (called by the results screen). Returns false when the run is not countable.
static func record_run(episode_id: String, win: bool, seconds: int) -> bool:
	if episode_id == "":
		return false
	var eps := load_all()
	var d: Dictionary = eps.get(episode_id, _blank())
	d["attempts"] = int(d["attempts"]) + 1
	var k := "wins" if win else "losses"
	d[k] = int(d[k]) + 1
	d["seconds"] = int(d["seconds"]) + clampi(seconds, 0, 36000)
	eps[episode_id] = d
	_store(eps)
	return true


## Set the last vote. kind = "diff" (easy / ok / hard) or "fun" (boring / good).
static func vote(episode_id: String, kind: String, value: String) -> bool:
	if episode_id == "" or not ((kind == "diff" and DIFFS.has(value)) or (kind == "fun" and FUNS.has(value))):
		return false
	var eps := load_all()
	var d: Dictionary = eps.get(episode_id, _blank())
	d[kind] = value
	eps[episode_id] = d
	_store(eps)
	return true


static func clear() -> void:
	if FileAccess.file_exists(path()):
		DirAccess.remove_absolute(path())
