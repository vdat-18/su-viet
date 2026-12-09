extends RefCounted
## "Đổi năm Can Chi": pure helpers. Years are solar years from 1 CE (BCE is not supported).
## Cycle: 1 CE is Tân Dậu; (year - 4) mod 10 = Can (0 = Giáp), (year - 4) mod 12 = Chi (0 = Tý).
## Data: src/data/can_chi.json (AI draft, check: true).

const PATH := "res://src/data/can_chi.json"
const YEARLINE := "res://src/data/ui/yearline.json"
const QUIZ_LEN := 5
const CHOICES := 4


static func load_all() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if d is Dictionary else {}


static func max_year(d: Dictionary) -> int:
	return int(d.get("max_year", 2100))


static func supported(d: Dictionary, y: int) -> bool:
	return y >= 1 and y <= max_year(d)


static func clamp_year(d: Dictionary, y: int) -> int:
	return clampi(y, 1, max_year(d))


## Position in the 60-year cycle: 0 = Giáp Tý.
static func cycle(y: int) -> int:
	return posmod(y - 4, 60)


static func can_idx(y: int) -> int:
	return posmod(y - 4, 10)


static func chi_idx(y: int) -> int:
	return posmod(y - 4, 12)


## "Canh Thìn" (vi) / "Canh Thin" (en).
static func name_of(d: Dictionary, y: int, lang: String = "vi") -> String:
	return "%s %s" % [_pick(d["can"][can_idx(y)], lang), _pick(d["chi"][chi_idx(y)]["name"], lang)]


static func animal(d: Dictionary, y: int, lang: String = "vi") -> String:
	return _pick(d["chi"][chi_idx(y)]["animal"], lang)


static func animal_of_chi(d: Dictionary, chi: int, lang: String = "vi") -> String:
	return _pick(d["chi"][chi]["animal"], lang)


## Element of the year's Can (Giáp/Ất Mộc, Bính/Đinh Hỏa, Mậu/Kỷ Thổ, Canh/Tân Kim, Nhâm/Quý Thủy).
static func element(d: Dictionary, y: int, lang: String = "vi") -> String:
	return _pick(d["elements"][can_idx(y) / 2], lang)


static func _pick(v: Variant, lang: String) -> String:
	if v is Dictionary:
		return str(v.get(lang, v.get("vi", "")))
	return str(v)


## The reign (table entry) that contains the year, with "n" = the regnal year number; {} when none.
static func reign(d: Dictionary, y: int) -> Dictionary:
	for r: Dictionary in d.get("reigns", []):
		if y >= int(r["from"]) and y <= int(r["to"]):
			var out: Dictionary = r.duplicate()
			out["n"] = y - int(r["from"]) + 1
			return out
	return {}


## Episode year ranges (from the yearline table) joined with the episode titles.
## episodes: Data.episodes; yl: the "yl_data" dictionary of src/data/ui/yearline.json.
## Returns [{id, a, b, approx, title}] for episodes that have a year (legend episodes are left out).
static func build_events(episodes: Array, yl: Dictionary) -> Array:
	var tbl: Dictionary = yl.get("eps", {})
	var out: Array = []
	for ep: Dictionary in episodes:
		var r: Variant = tbl.get(ep.get("id", ""))
		if not r is Dictionary or bool(r.get("legend", false)) or not r.has("a"):
			continue
		out.append({"id": ep["id"], "a": int(r["a"]), "b": int(r["b"]), "approx": bool(r.get("approx", false)), "title": ep.get("title", "")})
	return out


static func load_yearline() -> Dictionary:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(YEARLINE))
	return (raw as Dictionary).get("yl_data", {}) if raw is Dictionary else {}


## Up to 3 events: those that contain the year (narrowest first); when none does, the 2 nearest.
## Each result: {ev, gap} where gap is 0 when the year lies inside the event's range.
static func near_events(events: Array, y: int) -> Array:
	var inside: Array = []
	var others: Array = []
	for ev: Dictionary in events:
		var gap := 0
		if y < int(ev["a"]):
			gap = int(ev["a"]) - y
		elif y > int(ev["b"]):
			gap = y - int(ev["b"])
		var item := {"ev": ev, "gap": gap}
		if gap == 0:
			inside.append(item)
		else:
			others.append(item)
	inside.sort_custom(_span_less)
	if not inside.is_empty():
		return inside.slice(0, 3)
	others.sort_custom(func(p, q): return int(p["gap"]) < int(q["gap"]) or (int(p["gap"]) == int(q["gap"]) and str(p["ev"]["id"]) < str(q["ev"]["id"])))
	return others.slice(0, 2)


static func _span_less(p: Dictionary, q: Dictionary) -> bool:
	var sp := int(p["ev"]["b"]) - int(p["ev"]["a"])
	var sq := int(q["ev"]["b"]) - int(q["ev"]["a"])
	if sp != sq:
		return sp < sq
	return str(p["ev"]["id"]) < str(q["ev"]["id"])


## Birth years offered to children: ages 6 to 14 for the current year, newest first.
static func birth_hints(this_year: int) -> Array:
	var out: Array = []
	for age in range(6, 15):
		out.append(this_year - age)
	return out


## 5 questions from a seed (same seed, same quiz). Events with one exact year are used.
## Question: {kind: "canchi" | "animal", year, id (episode id), title, choices: Array[int], answer: index}
## choices are cycle positions (0-59, see cycle()) for "canchi" and Chi numbers (0-11) for "animal".
static func make_quiz(d: Dictionary, events: Array, seed_value: int, n: int = QUIZ_LEN) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array = []
	for ev: Dictionary in events:
		if int(ev["a"]) == int(ev["b"]) and not bool(ev["approx"]) and supported(d, int(ev["a"])):
			pool.append(ev)
	pool.sort_custom(func(p, q): return str(p["id"]) < str(q["id"]))
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	var out: Array = []
	for i in mini(n, pool.size()):
		var ev: Dictionary = pool[i]
		var y := int(ev["a"])
		var kind := "canchi" if i % 2 == 0 else "animal"
		var right := cycle(y) if kind == "canchi" else chi_idx(y)
		var size := 60 if kind == "canchi" else 12
		var opts: Array = [right]
		if kind == "canchi":
			# near misses first (neighbouring years), then random ones
			for off: int in [1, -1, 2, -2, 10, 12]:
				var c := posmod(right + off, 60)
				if opts.size() < CHOICES and not opts.has(c):
					opts.append(c)
		while opts.size() < CHOICES:
			var c2 := rng.randi_range(0, size - 1)
			if not opts.has(c2):
				opts.append(c2)
		for k in range(opts.size() - 1, 0, -1):
			var m := rng.randi_range(0, k)
			var tmp: Variant = opts[k]
			opts[k] = opts[m]
			opts[m] = tmp
		out.append({"kind": kind, "year": y, "id": ev["id"], "title": ev["title"], "choices": opts, "answer": opts.find(right)})
	return out
