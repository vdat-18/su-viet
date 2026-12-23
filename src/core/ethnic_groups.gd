extends RefCounted
## "Cac dan toc Viet Nam" (ethnic communities) core. Pure and deterministic: no randomness, no nodes, no Save access.
##   const EG := preload("res://src/core/ethnic_groups.gd")
##   EG.groups()                      # the 54 communities, census order (descending 2019 population)
##   EG.profile("cham")               # deeper profile or {} (15 of them)
##   EG.new_quiz("who", round, 8)     # Array of {prompt, options: [{gid, text}], answer (index)}
## Data: src/data/ethnic_groups.json (AI draft, sources in docs/research/ethnic_groups.md).
## Census figures: General Statistics Office, 2019 Population and Housing Census.
## Quiz: "who" = clue -> which community; "fest" = which festival belongs to this community. For round r and
## question i the answer sits at slot (i + r) % 4, distractors walk the candidate list from a fixed offset.

const PATH := "res://src/data/ethnic_groups.json"
const MODES := ["who", "fest"]
const QUIZ_LEN := 8

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_cache = parsed
		if _cache.is_empty():
			_cache = {"groups": [], "profiles": [], "regions": [], "families": []}
	return _cache


static func groups() -> Array:
	return data()["groups"]


static func regions() -> Array:
	return data()["regions"]


static func families() -> Array:
	return data()["families"]


static func profiles() -> Array:
	return data()["profiles"]


static func group(id: String) -> Dictionary:
	for g in groups():
		if g["id"] == id:
			return g
	return {}


static func profile(id: String) -> Dictionary:
	for p in profiles():
		if p["id"] == id:
			return p
	return {}


static func region(id: String) -> Dictionary:
	for r in regions():
		if r["id"] == id:
			return r
	return {}


static func family(id: String) -> Dictionary:
	for f in families():
		if f["id"] == id:
			return f
	return {}


static func census_total() -> int:
	return int(data().get("census_total", 0))


## Communities living in region rid (Kinh is in every region), keeping census order.
static func groups_in_region(rid: String) -> Array:
	return groups().filter(func(g): return (g["reg"] as Array).has(rid))


static func profile_ids() -> Array:
	return profiles().map(func(p): return p["id"])


## 1234567 -> "1.234.567" (vi) or "1,234,567" (en).
static func fmt_int(n: int, lang: String = "vi") -> String:
	var s := str(absi(n))
	var out := ""
	var sep := "." if lang == "vi" else ","
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = sep + out
	return ("-" if n < 0 else "") + out


## Rounded reading of a population: {"unit": "million"|"thousand"|"", "v": String}. Millions to one
## decimal, thousands to the nearest thousand (>= 10 000), smaller numbers are exact (unit "").
static func approx(n: int, lang: String = "vi") -> Dictionary:
	if n >= 1000000:
		var m := roundf(n / 100000.0) / 10.0
		var t := "%.1f" % m
		if lang == "vi":
			t = t.replace(".", ",")
		return {"unit": "million", "v": t}
	if n >= 10000:
		return {"unit": "thousand", "v": fmt_int(int(roundf(n / 1000.0)), lang)}
	return {"unit": "", "v": fmt_int(n, lang)}


## Share of the 2019 population in percent, one decimal (e.g. Kinh 85.3).
static func share(n: int) -> float:
	var tot := census_total()
	return roundf(n * 1000.0 / tot) / 10.0 if tot > 0 else 0.0


# ---- quiz ----------------------------------------------------------------------------------------------------

## Seeds for a mode: for "who" one per clue, for "fest" one per community with a quiz-flagged festival.
static func quiz_seeds(mode: String) -> Array:
	var out: Array = []
	for p in profiles():
		if mode == "who":
			for c in p["clues"]:
				out.append({"gid": p["id"], "clue": c})
		elif mode == "fest":
			for f in p["festivals"]:
				if bool(f.get("quiz", false)):
					out.append({"gid": p["id"], "fest": f})
					break
	return out


## Number of different questions available in a mode.
static func quiz_pool(mode: String) -> int:
	return quiz_seeds(mode).size()


## The whole round: n questions (capped by the pool) starting at (round * n) in the pool, wrapping around.
## Every question has exactly 4 distinct options; "answer" is the index of the right one.
static func new_quiz(mode: String, rnd: int, n: int = QUIZ_LEN) -> Array:
	var seeds := quiz_seeds(mode)
	var out: Array = []
	if seeds.is_empty():
		return out
	n = mini(n, seeds.size())
	var start := (maxi(rnd, 0) * n) % seeds.size()
	for k in n:
		var sd: Dictionary = seeds[(start + k) % seeds.size()]
		var q := _build(mode, sd, k, rnd)
		if not q.is_empty():
			out.append(q)
	return out


static func _build(mode: String, sd: Dictionary, k: int, rnd: int) -> Dictionary:
	var gid: String = sd["gid"]
	var ans_opt: Dictionary
	var cands: Array = []
	var prompt: Dictionary
	if mode == "who":
		var banned: Array = (sd["clue"].get("not", []) as Array).duplicate()
		banned.append(gid)
		for p in profiles():
			if not banned.has(p["id"]):
				cands.append({"gid": p["id"], "text": {"vi": group(p["id"])["name"], "en": group(p["id"])["name"]}})
		ans_opt = {"gid": gid, "text": {"vi": group(gid)["name"], "en": group(gid)["name"]}}
		prompt = {"vi": sd["clue"]["vi"], "en": sd["clue"]["en"]}
	else:
		var own: Array = []
		var own_p := profile(gid)
		for f in own_p["festivals"]:
			own.append(f["name"]["vi"])
		var seen: Array = []
		for p in profiles():
			if p["id"] == gid:
				continue
			for f in p["festivals"]:
				if not bool(f.get("quiz", false)):
					continue
				var nm: String = f["name"]["vi"]
				if own.has(nm) or seen.has(nm):
					continue
				seen.append(nm)
				cands.append({"gid": p["id"], "text": f["name"]})
		ans_opt = {"gid": gid, "text": sd["fest"]["name"]}
		prompt = {"gname": group(gid)["name"]}
	if cands.size() < 3:
		return {}
	var off := (k * 3 + rnd * 7) % cands.size()
	var picked: Array = []
	for j in 3:
		picked.append(cands[(off + j * 2) % cands.size()])
	# step 2 can collide when the list is short and even: fall back to consecutive entries
	var ids := {}
	for o in picked:
		ids[o["gid"]] = true
	if ids.size() < 3:
		picked = [cands[off % cands.size()], cands[(off + 1) % cands.size()], cands[(off + 2) % cands.size()]]
	var slot := (k + rnd) % 4
	var opts: Array = []
	var pi := 0
	for i in 4:
		if i == slot:
			opts.append(ans_opt)
		else:
			opts.append(picked[pi])
			pi += 1
	return {"mode": mode, "gid": gid, "prompt": prompt, "options": opts, "answer": slot}


# ---- progress ------------------------------------------------------------------------------------------------

## Badge level 0..3 from how many communities / profiles were opened and the best quiz scores (out of QUIZ_LEN).
##  1: 10 communities seen; 2: 27 seen and 8 profiles; 3: all 54 seen, all profiles and 6+ in both quizzes.
static func badge_level(seen: int, profiles_seen: int, best_who: int, best_fest: int) -> int:
	var total := groups().size()
	var np := profiles().size()
	if seen >= total and profiles_seen >= np and best_who >= 6 and best_fest >= 6:
		return 3
	if seen >= total / 2 and profiles_seen >= 8:
		return 2
	if seen >= 10:
		return 1
	return 0
