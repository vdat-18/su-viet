extends RefCounted
## Which upgrade cards fit which battle (src/data/upgrades.json) and the dynasty list for endless mode.
## A card may carry "eras": [group, ...] (see "era_groups") and "need": [condition, ...]
## (stakes, water, land, ranged, melee). A card with neither fits every battle.


## Loc only reads ui.json, so merge our own strings file (call before using its keys).
static func load_strings() -> void:
	var f := FileAccess.open("res://src/data/ui/battle_extra.json", FileAccess.READ)
	if f == null:
		return
	var p: Variant = JSON.parse_string(f.get_as_text())
	if p is Dictionary:
		for k in p:
			if not Loc._ui.has(k):
				Loc._ui[k] = p[k]


static func group_of(ep_id: String) -> String:
	var f := FileAccess.open("res://src/data/upgrades.json", FileAccess.READ)
	if f == null:
		return ""
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		var groups: Dictionary = d.get("era_groups", {})
		for g in groups:
			if (groups[g] as Array).has(ep_id):
				return str(g)
	return ""


static func card_fits(u: Dictionary, group: String, tide_mode: bool, land: bool, melee: bool) -> bool:
	if u.has("eras") and not (u["eras"] as Array).has(group):
		return false
	var have := {"stakes": tide_mode, "water": not land, "land": land, "ranged": not melee, "melee": melee}
	for n in u.get("need", []):
		if not bool(have.get(str(n), false)):
			return false
	return true


## [{key, name: {vi, en}, episodes: [episode dict, ...]}] in timeline order.
static func dynasties(episodes: Array) -> Array:
	var out: Array = []
	var by_key := {}
	for e in episodes:
		var key := dynasty_key(e)
		if not by_key.has(key):
			by_key[key] = {"key": key, "name": e.get("era", {}), "episodes": []}
			out.append(by_key[key])
		by_key[key]["episodes"].append(e)
	return out


static func dynasty_key(ep: Dictionary) -> String:
	return str((ep.get("era", {}) as Dictionary).get("vi", ""))


static func best_wave(key: String) -> int:
	return int((Save.get_v("endless_best", {}) as Dictionary).get(key, 0))


## Store the record; true when it was beaten.
static func record_wave(key: String, waves: int) -> bool:
	if waves <= best_wave(key):
		return false
	var d: Dictionary = (Save.get_v("endless_best", {}) as Dictionary).duplicate()
	d[key] = waves
	Save.set_v("endless_best", d)
	return true
