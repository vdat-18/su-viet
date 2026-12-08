extends RefCounted
## Local pupil profiles for a shared school PC. Preload this file; it has no class_name.
## profiles.json (next to the saves) = {"active": slot, "list": [{"slot": n, "name": "..."}]}.
## Slot 1 keeps the original user://save.json, so an existing save needs no migration.
## Other slots use user://save_<slot>.json. Names stay on this device only (never exported).

const INDEX := "user://profiles.json"
const MAX := 8
const NAME_MAX := 16


## Save file of a slot. Slot 1 is the original save.
static func path_of(slot: int) -> String:
	return "user://save.json" if slot == 1 else "user://save_%d.json" % slot


static func _read() -> Dictionary:
	var out := {"active": 1, "list": [{"slot": 1, "name": ""}]}
	if FileAccess.file_exists(INDEX):
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if p is Dictionary and p.get("list") is Array:
			var list: Array = []
			var seen := {}
			for e in (p["list"] as Array):
				if e is Dictionary:
					var s := int(e.get("slot", 0))
					if s >= 1 and s <= MAX and not seen.has(s):
						seen[s] = true
						list.append({"slot": s, "name": clean_name(e["name"] if e.get("name") is String else "")})
			if not list.is_empty():
				out["list"] = list
				var a := int(p.get("active", 1))
				out["active"] = a if seen.has(a) else int((list[0] as Dictionary)["slot"])
	return out


static func _write(idx: Dictionary) -> void:
	var f := FileAccess.open(INDEX, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(idx, "\t"))


## Trim, strip control characters and square brackets (BBCode), cap at NAME_MAX.
static func clean_name(s: String) -> String:
	var o := ""
	for i in s.length():
		var c := s.substr(i, 1)
		if c.unicode_at(0) < 32 or c == "[" or c == "]":
			continue
		o += c
	return o.strip_edges().substr(0, NAME_MAX).strip_edges()


static func active_slot() -> int:
	return int(_read()["active"])


static func active_path() -> String:
	return path_of(active_slot())


## Display name of a slot; empty stored name shows "Học sinh N" / "Pupil N".
static func display_name(slot: int) -> String:
	for e in (_read()["list"] as Array):
		if int(e["slot"]) == slot:
			var n := str(e["name"])
			return n if n != "" else Loc.t("pf_default") % slot
	return ""


## The name of the pupil playing now (for the lead to show in settings / menu).
static func active_name() -> String:
	return display_name(active_slot())


## [{slot, name (display), raw (stored), active}] sorted by slot.
static func list() -> Array:
	var idx := _read()
	var out: Array = []
	for e in (idx["list"] as Array):
		var s := int(e["slot"])
		out.append({"slot": s, "name": display_name(s), "raw": str(e["name"]), "active": s == int(idx["active"])})
	out.sort_custom(func(a, b): return int(a["slot"]) < int(b["slot"]))
	return out


static func count() -> int:
	return (_read()["list"] as Array).size()


static func can_add() -> bool:
	return count() < MAX


## Create a profile in the lowest free slot. Returns its slot, or 0 when full.
static func add(nick: String) -> int:
	var idx := _read()
	var list: Array = idx["list"]
	if list.size() >= MAX:
		return 0
	var used := {}
	for e in list:
		used[int(e["slot"])] = true
	var slot := 1
	while used.has(slot):
		slot += 1
	# a leftover file from an earlier deleted profile must not leak into the new one
	if FileAccess.file_exists(path_of(slot)):
		DirAccess.remove_absolute(path_of(slot))
	list.append({"slot": slot, "name": clean_name(nick)})
	_write(idx)
	return slot


static func rename(slot: int, nick: String) -> void:
	var idx := _read()
	for e in (idx["list"] as Array):
		if int(e["slot"]) == slot:
			e["name"] = clean_name(nick)
	_write(idx)
	if slot == active_slot():
		Save.set_v("nickname", clean_name(nick))


## Make a profile the active one and load its save (the current one is written first).
static func switch_to(slot: int) -> bool:
	var idx := _read()
	var ok := false
	for e in (idx["list"] as Array):
		if int(e["slot"]) == slot:
			ok = true
	if not ok:
		return false
	if slot == int(idx["active"]) and Save.path == path_of(slot):
		return true
	Save.save()
	idx["active"] = slot
	_write(idx)
	Save.load_profile(path_of(slot))
	_sync_nick(slot)
	return true


## Delete a profile and its save. The last profile cannot be deleted. Returns false if refused.
static func remove(slot: int) -> bool:
	var idx := _read()
	var list: Array = idx["list"]
	if list.size() <= 1:
		return false
	var keep: Array = []
	for e in list:
		if int(e["slot"]) != slot:
			keep.append(e)
	if keep.size() == list.size():
		return false
	if slot == int(idx["active"]):
		Save.save()
		idx["active"] = int((keep[0] as Dictionary)["slot"])
		idx["list"] = keep
		_write(idx)
		Save.load_profile(path_of(int(idx["active"])))
		_sync_nick(int(idx["active"]))
	else:
		idx["list"] = keep
		_write(idx)
	if FileAccess.file_exists(path_of(slot)):
		DirAccess.remove_absolute(path_of(slot))
	return true


## A pupil's typed name also fills the save's nickname when that is still empty (certificate etc.).
static func _sync_nick(slot: int) -> void:
	for e in (_read()["list"] as Array):
		if int(e["slot"]) == slot and str(e["name"]) != "" and str(Save.get_v("nickname", "")) == "":
			Save.set_v("nickname", str(e["name"]))
			Save.save()
