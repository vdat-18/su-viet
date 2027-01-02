extends RefCounted
## What each battle looks like in 3D: reads src/data/view3d/<episode>.json. One file a battle, so that six people can work
## side by side. Every key is optional; the format and a worked example: docs/ui/18-ban-3d.md, "Viết một cảnh".
##   of(id)                 the whole file ({} keys filled in), remembered
##   ready(id)              is its 3D button shown? ("button": true)
##   spec(scene, kind)      who plays `kind`: {m, v, boat, ride, size, tint, as, turn}
##   cast_keys(scene, run)  every "model/variant" this battle can show, so that none is built in mid-fight

const DIR := "res://src/data/view3d/"
const WEAPONS := ["cung", "giao", "cheo"]   # the variants of a hero
const TALL := {"light": 5.5, "archer": 5.5, "heavy": 8.0, "boss": 10.5, "player": 6.2, "player2": 6.2}   # metres, people on land
const OURS := "#e87a5e"   # the cloth of our camp flag: white would read as giving up; no redder, its wooden foot is tinted too
const ENDS := ["yield", "flee", "caught", "wreck", "calm", "silent"]
const AS := ["person", "boat", "beast", "cloud", "fort", "group"]   # group: several people in one model, metres of the scene
const KEYS := ["note", "button", "cast", "as", "end", "ground", "light", "water", "features", "props", "border", "mounds", "paint", "clear", "patches", "fx", "view", "fog", "shot", "fall", "rule"]

static var _read := {}


static func path(id: String) -> String:
	return DIR + id + ".json"


static func of(id: String) -> Dictionary:
	if not _read.has(id):
		var d := {}
		if FileAccess.file_exists(path(id)):
			var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(id)))
			if v is Dictionary:
				d = v
			else:
				push_error("view3d scene %s is not a dictionary" % id)
		for k: String in ["cast", "as", "ground", "water", "features", "fx", "shot"]:
			if not d.has(k):
				d[k] = {}
		if not d.has("props"):
			d["props"] = []
		_read[id] = d
	return _read[id]


## Shown on its card only when somebody has looked at it and said so.
static func ready(id: String) -> bool:
	return bool(of(id).get("button", false))


static func forget() -> void:
	_read.clear()


## `kind`: hero, light, archer, heavy, shield, charger, boss, hero_ally, target, ally:<type id>. Nobody named -> m = "".
static func spec(scene: Dictionary, kind: String, land: bool) -> Dictionary:
	var cast: Dictionary = scene.get("cast", {})
	var it: Variant = cast.get(kind)
	if it == null and kind in ["shield", "charger"]:   # a light soldier with another habit
		return spec(scene, "light", land)
	if it == null and kind == "target":
		it = "flag/4" if land else "drum_flag/2"
	if it == null and kind == "hero_ally":             # the plan: a soldier of his day, a little larger, until he has a model
		var c := spec(scene, "ally:spear", land)
		c["size"] = float(c["size"]) * 1.15
		return c
	var d: Dictionary = it if it is Dictionary else {"m": str(it) if it != null else ""}
	var m := str(d.get("m", ""))
	var as_ := str(d.get("as", (scene.get("as", {}) as Dictionary).get(kind, "person" if land or d.has("boat") else "boat")))
	if kind == "target" and not d.has("as"):
		as_ = "fort"
	return {"m": m.get_slice("/", 0), "v": int(m.get_slice("/", 1)) if m.contains("/") else -1, "boat": str(d.get("boat", "")), "ride": str(d.get("ride", "")),
		"size": float(d.get("size", 1.0)), "tint": Color(str(d.get("tint", OURS if kind == "target" and m.begins_with("flag/") else "#ffffff"))), "as": as_,
		"turn": float(d.get("turn", 0.0 if m.begins_with("drum_flag") else 180.0)), "worn": d.get("worn", [])}


## "model/variant" of a spec; a hero without a variant shows the weapon in his hand.
static func key(s: Dictionary, weapon := "cung") -> String:
	return "%s/%d" % [s["m"], int(s["v"]) if int(s["v"]) >= 0 else maxi(0, WEAPONS.find(weapon))]


## Which entry of `cast` a unit of the battle is.
static func kind_of(u: Unit, run) -> String:
	if u.kind in ["player", "player2"]:
		return "hero"
	if u == run.target:
		return "target"
	if u.is_boss:
		return "boss"
	if u.team == 0:
		if run.hero_ally != null and u == run.hero_ally.unit:
			return "hero_ally"
		return "ally:" + str(u.get("type_id")) if "type_id" in u else "ally:spear"
	return u.foe if u.foe in ["shield", "charger"] else u.kind


## Metres from the feet to the top of the head of a person on land. Everybody is much larger than life, or nobody would be
## seen; the ring at the feet stays the circle of the rules.
static func tall(u: Unit) -> float:
	var t: float = TALL.get(u.kind, 5.2)   # 5.2: our soldiers
	return t * (1.12 if u.has_meta("officer") or u.has_meta("champion") else 1.0)


static func cast_keys(scene: Dictionary, run) -> Array[String]:
	var out: Array[String] = []
	var kinds: Array[String] = ["hero"]
	for w: Variant in (run.mode.get("waves", []) as Array):
		for k: String in (w as Dictionary):
			if k in ["light", "archer", "heavy"] and int(w[k]) > 0:
				kinds.append(k)
	for k: String in ((run.mode.get("boss", {}) as Dictionary).get("escort", {}) as Dictionary):
		kinds.append(k)
	kinds.append("light")
	if run.mode.has("boss"):
		kinds.append("boss")
	if run.target != null:
		kinds.append("target")
	if run.army != null:
		for t: Variant in run.army._pattern:
			kinds.append("ally:" + str(t))
		kinds.append_array(["ally:spear", "ally:archer"] if (scene["cast"] as Dictionary).has("ally:spear") else [])
	if run.hero_ally != null and run.hero_ally.unit != null:
		kinds.append("hero_ally")
	for k in kinds:
		var s := spec(scene, k, run.land)
		for m: String in [key(s, run.weapon), s["boat"], s["ride"]] + (s["worn"] as Array):
			if m != "" and not out.has(m):
				out.append(m)
	return out
