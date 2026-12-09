extends RefCounted
## "Em giống nhân vật lịch sử nào?" (Which historical figure are you like?): pure logic of the fun 8-question
## personality quiz. Every answer adds points to a few traits; the figure whose trait profile is closest
## (cosine similarity, ties go to the earlier figure in the data file) is the result, the next one is "also close".
## Data: src/data/hero_match.json (AI draft, check: true, see the "note" there). Save key: hero_match
## (Dictionary: last = figure id, second = figure id, found = Array of figure ids met so far, plays = int).

const PATH := "res://src/data/hero_match.json"
const KEY := "hero_match"
const EPS := 1e-9


static func load_all() -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if d is Dictionary else {}


static func traits(d: Dictionary) -> Array:
	return d.get("traits", [])


static func trait_ids(d: Dictionary) -> Array:
	return traits(d).map(func(t): return str(t["id"]))


static func questions(d: Dictionary) -> Array:
	return d.get("questions", [])


static func heroes(d: Dictionary) -> Array:
	return d.get("heroes", [])


static func hero(d: Dictionary, id: String) -> Dictionary:
	for h: Dictionary in heroes(d):
		if str(h["id"]) == id:
			return h
	return {}


static func trait_dict(d: Dictionary, id: String) -> Dictionary:
	for t: Dictionary in traits(d):
		if str(t["id"]) == id:
			return t
	return {}


## Trait totals for a list of chosen answer indexes (one per question; extra or invalid ones are ignored).
static func totals(d: Dictionary, answers: Array) -> Dictionary:
	var out := {}
	for id: String in trait_ids(d):
		out[id] = 0
	var qs := questions(d)
	for i in mini(answers.size(), qs.size()):
		var opts: Array = qs[i]["answers"]
		var a := int(answers[i])
		if a < 0 or a >= opts.size():
			continue
		var pts: Dictionary = opts[a]["pts"]
		for t: String in pts:
			out[t] = int(out.get(t, 0)) + int(pts[t])
	return out


static func similarity(d: Dictionary, tot: Dictionary, h: Dictionary) -> float:
	var dot := 0.0
	var na := 0.0
	var nb := 0.0
	var prof: Dictionary = h["w"]
	for id: String in trait_ids(d):
		var a := float(tot.get(id, 0))
		var b := float(prof.get(id, 0))
		dot += a * b
		na += a * a
		nb += b * b
	if na <= 0.0 or nb <= 0.0:
		return 0.0
	return dot / (sqrt(na) * sqrt(nb))


## All figures from the closest to the farthest: [{id, score}]. Stable: equal scores keep the file order.
static func rank(d: Dictionary, answers: Array) -> Array:
	var tot := totals(d, answers)
	var out: Array = []
	for h: Dictionary in heroes(d):
		out.append({"id": str(h["id"]), "score": similarity(d, tot, h)})
	# insertion sort keeps it stable
	for i in range(1, out.size()):
		var x: Dictionary = out[i]
		var j := i - 1
		while j >= 0 and float(out[j]["score"]) < float(x["score"]) - EPS:
			out[j + 1] = out[j]
			j -= 1
		out[j + 1] = x
	return out


## Result: {hero, second, why: [trait ids shared by the user and the figure, best first], totals}
static func result(d: Dictionary, answers: Array) -> Dictionary:
	var r := rank(d, answers)
	var tot := totals(d, answers)
	var h := hero(d, str(r[0]["id"]))
	return {"hero": str(r[0]["id"]), "second": str(r[1]["id"]) if r.size() > 1 else "", "why": why(d, tot, h), "totals": tot}


## Up to 2 traits that this figure is known for (weight >= 2) and the user scored on, strongest first.
static func why(d: Dictionary, tot: Dictionary, h: Dictionary) -> Array:
	var prof: Dictionary = h["w"]
	var cand: Array = []
	var order := 0
	for id: String in trait_ids(d):
		var w := int(prof.get(id, 0))
		if w >= 2 and int(tot.get(id, 0)) > 0:
			cand.append({"id": id, "k": w * int(tot[id]), "o": order})
		order += 1
	cand.sort_custom(func(a, b): return int(a["k"]) > int(b["k"]) or (int(a["k"]) == int(b["k"]) and int(a["o"]) < int(b["o"])))
	var out: Array = []
	for c: Dictionary in cand.slice(0, 2):
		out.append(str(c["id"]))
	return out


static func text(h: Dictionary, field: String, lang: String) -> String:
	return str(h.get(field + "_" + lang, h.get(field + "_vi", "")))




# ---- save (key hero_match) ------------------------------------------------------------------------

static func saved(save: Object) -> Dictionary:
	var v: Variant = save.call("get_v", KEY, {})
	return v if v is Dictionary else {}


static func found(save: Object) -> Array:
	var v: Variant = saved(save).get("found", [])
	return v if v is Array else []


## Remembers a result. Returns true when this figure had not been met before.
static func record(save: Object, hero_id: String, second_id: String) -> bool:
	var s := saved(save).duplicate()
	var f: Array = found(save).duplicate()
	var fresh := not f.has(hero_id)
	if fresh:
		f.append(hero_id)
	s["last"] = hero_id
	s["second"] = second_id
	s["found"] = f
	s["plays"] = int(s.get("plays", 0)) + 1
	save.call("set_v", KEY, s)
	return fresh
