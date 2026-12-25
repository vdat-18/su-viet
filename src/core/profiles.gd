extends RefCounted
## Local pupil profiles for a shared school PC. Preload this file; it has no class_name.
## profiles.json (next to the saves) = {"active": slot, "list": [{"slot": n, "name": "..."}]}.
## Slot 1 keeps the original user://save.json, so an existing save needs no migration.
## Other slots use user://save_<slot>.json. Names stay on this device only (never exported).

const Keymap := preload("res://src/core/keymap.gd")
const Access := preload("res://src/core/access.gd")
## Folder of the saves and the index. Only tests change it (to a scratch folder).
static var dir := "user://"
const MAX := 8
const NAME_MAX := 16


## Save file of a slot. Slot 1 is the original save.
static func path_of(slot: int) -> String:
	return dir + ("save.json" if slot == 1 else "save_%d.json" % slot)


static func index_file() -> String:
	return dir + "profiles.json"


static func _read() -> Dictionary:
	var out := {"active": 1, "list": [{"slot": 1, "name": ""}]}
	if not FileAccess.file_exists(index_file()):
		return _rebuild(out, false)
	var parser := JSON.new()  # no console error for a damaged index
	var p: Variant = parser.data if parser.parse(FileAccess.get_file_as_string(index_file())) == OK else null
	if p is Dictionary and p.get("list") is Array:
		var list: Array = []
		var seen := {}
		for e in (p["list"] as Array):
			if e is Dictionary:
				var s := _int(e.get("slot"))
				if s >= 1 and s <= MAX and not seen.has(s):
					seen[s] = true
					list.append({"slot": s, "name": clean_name(e["name"] if e.get("name") is String else "")})
		if not list.is_empty():
			out["list"] = list
			var a := _int(p.get("active"))
			out["active"] = a if seen.has(a) else int((list[0] as Dictionary)["slot"])
			return out
	return _rebuild(out, true)  # unreadable index: never guess "one pupil", look at the save files that exist


## A number from the index file; 0 for anything else.
static func _int(v: Variant) -> int:
	return int(v) if (v is int or v is float) else 0


## The index is lost or damaged: rebuild it from the save files on disk so no pupil's slot looks free.
static func _rebuild(fallback: Dictionary, corrupt: bool) -> Dictionary:
	if corrupt and not FileAccess.file_exists(index_file() + ".bad"):
		DirAccess.copy_absolute(index_file(), index_file() + ".bad")  # keep the damaged index for rescue
	var list: Array = []
	for s in range(1, MAX + 1):
		var sp := path_of(s)
		if FileAccess.file_exists(sp) or FileAccess.file_exists(sp + ".bak"):
			var nick := ""
			var v: Variant = Save._read_dict(sp)
			if v is Dictionary and (v as Dictionary).get("nickname") is String:
				nick = clean_name(v["nickname"])
			list.append({"slot": s, "name": nick})
	if list.is_empty():
		return fallback
	var a := int((list[0] as Dictionary)["slot"])  # slot 1 when it exists (the list is in slot order)
	return {"active": a, "list": list}


## Write the index through a temp file so a crash cannot leave half of it. False when it failed.
static func _write(idx: Dictionary) -> bool:
	var f := FileAccess.open(index_file() + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(idx, "\t"))
	var ok := f.get_error() == OK
	f.close()
	if ok:
		ok = DirAccess.rename_absolute(index_file() + ".tmp", index_file()) == OK
	return ok


## Remove everything a slot owns: its save, backups, bad copies and the teacher playtest data.
static func wipe_slot_files(slot: int) -> void:
	var sp := path_of(slot)
	for suffix in ["", ".bak", ".tmp", ".bad", ".bad2", ".bad3"]:
		if FileAccess.file_exists(sp + suffix):
			DirAccess.remove_absolute(sp + suffix)
	var pt := dir + ("playtest.json" if slot == 1 else "playtest_%d.json" % slot)
	if FileAccess.file_exists(pt):
		DirAccess.remove_absolute(pt)


## The parent's "delete everything": every pupil, the index, all saves. Save is left on a valid new slot-1 file.
static func delete_everything() -> void:
	_drop_playtime()
	var da := DirAccess.open(dir)
	if da:
		for f in da.get_files():
			if f.get_extension() in ["json", "csv", "bak", "tmp", "bad", "bad2", "bad3", "orphan"] or f.contains(".json."):
				da.remove(f)
	Save.load_profile(path_of(1))
	Save.reset_all()


## Delete only the pupil playing now: their save, backups and playtest file. The profile slot stays,
## empty, and Save points at it. Other pupils are untouched.
static func delete_active_data() -> void:
	var slot := active_slot()
	wipe_slot_files(slot)  # shared exports (*.csv) are not this pupil's: only delete_everything removes them
	_drop_playtime()
	Save.load_profile(path_of(slot))
	Save.reset_all()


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
	# a leftover file from an earlier deleted profile must not leak into the new one; it is set aside, not deleted
	var sp := path_of(slot)
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(sp + suffix):
			DirAccess.rename_absolute(sp + suffix, sp + ".orphan" + suffix)
	for suffix in [".tmp", ".bad", ".bad2", ".bad3"]:
		if FileAccess.file_exists(sp + suffix):
			DirAccess.remove_absolute(sp + suffix)
	var pt := dir + "playtest_%d.json" % slot
	if FileAccess.file_exists(pt):
		DirAccess.remove_absolute(pt)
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
	Save.flush()  # also hands the pending screen-time seconds to the pupil who played them
	idx["active"] = slot
	_write(idx)
	var old_lang := Loc.lang
	Save.load_profile(path_of(slot))
	_sync_nick(slot)
	_apply_settings(old_lang)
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
		_drop_playtime()  # the removed pupil's pending seconds must not land on the next pupil
		idx["active"] = int((keep[0] as Dictionary)["slot"])
		idx["list"] = keep
		_write(idx)
		var old_lang := Loc.lang
		Save.load_profile(path_of(int(idx["active"])))
		_sync_nick(int(idx["active"]))
		_apply_settings(old_lang)
	else:
		idx["list"] = keep
		_write(idx)
	wipe_slot_files(slot)
	return true


## The other pupil's volume, language, accessibility and key layout take effect at once.
static func _apply_settings(old_lang: String) -> void:
	Loc.bilingual = bool(Save.get_v("bilingual", true))
	if Loc.lang != old_lang:
		Loc.set_language(Loc.lang)  # tells open screens (the signal only)
	Sfx.refresh_volume()
	Keymap.apply_saved()
	Access.apply(false)
	PlatformSetup.apply()  # a new pupil on a phone gets touch / low_fx defaults (never overrides a saved choice)


## Throw away the screen-time seconds counted but not yet handed to Save (the pupil's data is being deleted).
static func _drop_playtime() -> void:
	(load("res://src/core/playtime.gd") as GDScript).call("reset_pending")


## A pupil's typed name also fills the save's nickname when that is still empty (certificate etc.).
static func _sync_nick(slot: int) -> void:
	for e in (_read()["list"] as Array):
		if int(e["slot"]) == slot and str(e["name"]) != "" and str(Save.get_v("nickname", "")) == "":
			Save.set_v("nickname", str(e["name"]))
			Save.save()
