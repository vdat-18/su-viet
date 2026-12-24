extends RefCounted
## Weapon mastery (save key "mastery": {weapon: {wins, combo, dodges}}) and the commanders collection.
## Pure: no save access; results.gd and ui/mastery.gd pass values in and store what comes back.
## Commander fates live in src/data/commanders.json: {episode: {card, vi, en}}, sentences copied word for word
## from that episode's codex card, so the card's own "true"/"legend" label applies. No entry = no fate shown.

const WEAPONS := ["cung", "giao", "cheo"]
## bosses marked "true" in episode data that are places, not commanders
const NOT_PEOPLE := ["ep24b_khangchien1946", "ep25_dienbienphu1954"]
const FACTS := "res://src/data/commanders.json"
## id -> [record field, needed]
const MARKS := {"first_win": ["wins", 1], "win5": ["wins", 5], "combo20": ["combo", 20], "dodge10": ["dodges", 10]}


static func record_of(data: Variant, weapon: String) -> Dictionary:
	var e: Variant = data.get(weapon) if data is Dictionary else null
	var out := {"wins": 0, "combo": 0, "dodges": 0}
	if e is Dictionary:
		for k: String in out:
			var v: Variant = e.get(k)
			if v is int or v is float:
				out[k] = maxi(0, int(v))
	return out


static func marks(rec: Dictionary) -> Array:
	return MARKS.keys().filter(func(id): return int(rec.get(MARKS[id][0], 0)) >= int(MARKS[id][1]))


## One battle result -> {"data": new mastery dictionary, "new": mark ids earned by this battle}.
static func apply(data: Variant, weapon: String, res: Dictionary) -> Dictionary:
	var out: Dictionary = (data as Dictionary).duplicate(true) if data is Dictionary else {}
	if not WEAPONS.has(weapon):
		return {"data": out, "new": []}
	var rec := record_of(out, weapon)
	var had := marks(rec)
	rec["wins"] += 1 if bool(res.get("win", false)) else 0
	rec["combo"] = maxi(rec["combo"], 0 if res.get("coop", false) else int(res.get("best_combo", 0)))  # two heroes share one combo
	rec["dodges"] += maxi(0, int(res.get("perfect_dodges", 0)))
	out[weapon] = rec
	return {"data": out, "new": marks(rec).filter(func(id): return not had.has(id))}


static func facts() -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FACTS))
	return v if v is Dictionary else {}


## The episode's boss as a collectable commander, or {} when it is not a historical or legendary figure
## (invented opponents, storms and strongpoints are left out). fate_kind/fate are "" / {} when unknown.
static func commander(ep: Dictionary, all_facts: Dictionary) -> Dictionary:
	var kind: String = load("res://src/game/run.gd").boss_kind(ep)
	var id := str(ep.get("id", ""))
	if not (kind == "true" or kind == "legend") or NOT_PEOPLE.has(id):
		return {}
	var out := {"episode": id, "name": ep["mode"]["boss"]["name"], "kind": kind, "fate": {}, "fate_kind": ""}
	var f: Variant = all_facts.get(id)
	if f is Dictionary:
		for c: Dictionary in ep.get("codex", []):
			if c.get("id") == f.get("card") and str(c.get("kind", "")) in ["true", "legend"]:
				out["fate"] = {"vi": str(f.get("vi", "")), "en": str(f.get("en", ""))}
				out["fate_kind"] = str(c["kind"])
	return out


## Every collectable commander in episode order.
static func commanders(episodes: Array) -> Array:
	var all_facts := facts()
	var out: Array = []
	for ep: Dictionary in episodes:
		var c := commander(ep, all_facts)
		if not c.is_empty():
			out.append(c)
	return out
