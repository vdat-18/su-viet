extends RefCounted
## "Mang luoi nhan vat" (web of historical figures): pure, headless-testable logic.
##   const RL = preload("res://src/core/relations.gd")
##   var pos: Dictionary = RL.layout(ids, edges)             # {person id: Vector2 in 0..1}, deterministic
##   var path: Array = RL.shortest_path("ngo_quyen", "le_hoan")   # person ids, [] when not connected
##   var qs: Array = RL.rel_session(seed, 6, done)           # "what relation?" questions
##   var ps: Array = RL.path_session(seed, 6, done)          # "who links A and B?" questions
## Data: src/data/relations.json (AI draft, needs teacher review; sources in docs/research/relations.md).
## Person: {id, era, name:{vi,en}, role:{vi,en}, pid?}   pid = id in src/data/people.json when it exists.
## Link:   {a, b, type, label:"true"|"disputed", text:{vi,en}, quiz:bool}. One link per pair of people.
##         parent: a is a parent of b;  succession: b followed a;  other: related but not one of the kinds.

const PATH := "res://src/data/relations.json"
const TYPES: Array[String] = ["parent", "spouse", "sibling", "kin", "mentor", "ally", "rival", "succession", "other"]
const QUIZ_TYPES: Array[String] = ["parent", "spouse", "sibling", "kin", "mentor", "ally", "rival", "succession"]
const LABELS: Array[String] = ["true", "disputed"]

static var _cache: Dictionary = {}
static var _adj: Dictionary = {}
static var _by_id: Dictionary = {}
static var _layouts: Dictionary = {}  # layout() results by input, so reopening the screen costs nothing


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func people() -> Array:
	return data().get("people", [])


static func links() -> Array:
	return data().get("links", [])


static func eras() -> Array:
	return data().get("eras", [])


static func person(id: String) -> Dictionary:
	var ps: Array = people()
	if _by_id.size() != ps.size():  # built once (and rebuilt if the data was reloaded)
		_by_id.clear()
		for p in ps:
			_by_id[str(p["id"])] = p
	return _by_id.get(id, {})


static func ids_of_era(era: String) -> Array:
	var out: Array = []
	for p in people():
		if era == "" or str(p["era"]) == era:
			out.append(str(p["id"]))
	return out


static func _tx(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, ""))
	return ""


static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and _tx(d, "vi").strip_edges() != "" and _tx(d, "en").strip_edges() != ""


## {person id: [{"other": id, "link": link dict}]}
static func adjacency() -> Dictionary:
	if _adj.is_empty():
		for p in people():
			_adj[str(p["id"])] = []
		for l in links():
			var a := str(l["a"])
			var b := str(l["b"])
			if _adj.has(a) and _adj.has(b):
				(_adj[a] as Array).append({"other": b, "link": l})
				(_adj[b] as Array).append({"other": a, "link": l})
	return _adj


static func links_of(id: String) -> Array:
	return adjacency().get(id, [])


static func link_between(a: String, b: String) -> Dictionary:
	for e in links_of(a):
		if str(e["other"]) == b:
			return e["link"]
	return {}


static func degree(id: String) -> int:
	return links_of(id).size()


## Problems in the data (empty = fine).
static func validate() -> Array:
	var errs: Array = []
	var ids := {}
	var eras_ok := {}
	for e in eras():
		eras_ok[str(e.get("id", ""))] = true
		if not _bi_ok(e):
			errs.append("era %s missing vi/en" % e.get("id", "?"))
	for p in people():
		var id := str(p.get("id", ""))
		if id == "" or ids.has(id):
			errs.append("bad or duplicate person id '%s'" % id)
		ids[id] = true
		if not eras_ok.has(str(p.get("era", ""))):
			errs.append("%s: unknown era" % id)
		if not _bi_ok(p.get("name", null)):
			errs.append("%s: name missing vi/en" % id)
		if not _bi_ok(p.get("role", null)):
			errs.append("%s: role missing vi/en" % id)
	var pairs := {}
	for l in links():
		var a := str(l.get("a", ""))
		var b := str(l.get("b", ""))
		var tag := "%s-%s" % [a, b]
		if not ids.has(a) or not ids.has(b):
			errs.append("%s: unknown person" % tag)
		if a == b:
			errs.append("%s: self link" % tag)
		var key := a + "|" + b if a < b else b + "|" + a
		if pairs.has(key):
			errs.append("%s: duplicate pair" % tag)
		pairs[key] = true
		if not TYPES.has(str(l.get("type", ""))):
			errs.append("%s: bad type" % tag)
		if not LABELS.has(str(l.get("label", ""))):
			errs.append("%s: bad label" % tag)
		if not _bi_ok(l.get("text", null)):
			errs.append("%s: text missing vi/en" % tag)
	return errs


# ---- layout --------------------------------------------------------------------------------------

## Deterministic force layout (Fruchterman-Reingold) of `ids` joined by `edges` ([[a, b], ...], edges that
## leave `ids` are ignored). Start: a circle in the order given, so the same input gives the same output.
## Result: {id: Vector2} with every coordinate in 0.04..0.96.
static func layout(ids: Array, edges: Array, iterations: int = 150) -> Dictionary:
	var key := "%d|%d|%d" % [ids.hash(), edges.hash(), iterations]  # the layout is a pure function of these
	if _layouts.has(key):
		return (_layouts[key] as Dictionary).duplicate()
	var res := _layout(ids, edges, iterations)
	if _layouts.size() >= 24:
		_layouts.clear()  # a handful of era filters in practice; never grows without limit
	_layouts[key] = res.duplicate()
	return res


static func _layout(ids: Array, edges: Array, iterations: int) -> Dictionary:
	var n := ids.size()
	var out: Dictionary = {}
	if n == 0:
		return out
	if n == 1:
		out[ids[0]] = Vector2(0.5, 0.5)
		return out
	var index := {}
	var pos := PackedVector2Array()  # packed + typed locals: same arithmetic as before, about 2x faster
	for i in n:
		index[ids[i]] = i
		var ang := TAU * float(i) / float(n)
		pos.append(Vector2(0.5, 0.5) + Vector2(cos(ang), sin(ang)) * 0.35)
	var es_a := PackedInt32Array()
	var es_b := PackedInt32Array()
	for e in edges:
		if index.has(e[0]) and index.has(e[1]):
			es_a.append(int(index[e[0]]))
			es_b.append(int(index[e[1]]))
	var k := 0.8 / sqrt(float(n))
	var kk := k * k
	var temp := 0.12
	var disp := PackedVector2Array()
	disp.resize(n)
	for it in iterations:
		disp.fill(Vector2.ZERO)
		for i in n:
			var pi: Vector2 = pos[i]
			var acc := disp[i]
			for j in range(i + 1, n):
				var d: Vector2 = pi - pos[j]
				var dist := maxf(d.length(), 0.001)
				var f := kk / dist
				var v := d / dist * f
				acc += v
				disp[j] -= v
			disp[i] = acc
		for m in es_a.size():
			var ea := es_a[m]
			var eb := es_b[m]
			var d2: Vector2 = pos[ea] - pos[eb]
			var dist2 := maxf(d2.length(), 0.001)
			var f2 := dist2 * dist2 / k
			var v2 := d2 / dist2 * f2
			disp[ea] -= v2
			disp[eb] -= v2 * -1.0
		for i in n:
			var c: Vector2 = Vector2(0.5, 0.5) - pos[i]
			disp[i] += c * 0.15  # gentle pull to the middle keeps lone nodes on screen
			var dv: Vector2 = disp[i]
			var dl: float = dv.length()
			if dl > 0.0:
				pos[i] += dv / dl * minf(dl, temp)
		temp = maxf(0.002, temp * 0.96)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pos:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var span := Vector2(maxf(hi.x - lo.x, 0.0001), maxf(hi.y - lo.y, 0.0001))
	for i in n:
		var q: Vector2 = pos[i]
		out[ids[i]] = Vector2(0.04 + 0.92 * (q.x - lo.x) / span.x, 0.04 + 0.92 * (q.y - lo.y) / span.y)
	return out


## Edge list [[a, b], ...] of the links whose two people are both in `ids`.
static func edges_within(ids: Array) -> Array:
	var set := {}
	for i in ids:
		set[i] = true
	var out: Array = []
	for l in links():
		if set.has(str(l["a"])) and set.has(str(l["b"])):
			out.append([str(l["a"]), str(l["b"])])
	return out


# ---- paths ---------------------------------------------------------------------------------------

## Shortest chain of people from a to b (both included); [] when they are not connected.
static func shortest_path(a: String, b: String) -> Array:
	var adj := adjacency()
	if not adj.has(a) or not adj.has(b):
		return []
	if a == b:
		return [a]
	var prev := {a: ""}
	var queue: Array = [a]
	var qi := 0
	while qi < queue.size():
		var cur: String = queue[qi]
		qi += 1
		for e in adj[cur]:
			var o := str(e["other"])
			if prev.has(o):
				continue
			prev[o] = cur
			if o == b:
				var path: Array = [b]
				var at := b
				while at != a:
					at = str(prev[at])
					path.push_front(at)
				return path
			queue.append(o)
	return []


## People that are linked to both a and b.
static func common_neighbours(a: String, b: String) -> Array:
	var out: Array = []
	for e in links_of(a):
		var o := str(e["other"])
		if o != b and not link_between(o, b).is_empty():
			out.append(o)
	return out


# ---- quizzes -------------------------------------------------------------------------------------

static func shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


static func pair_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func _order(items: Array, done: Dictionary, rng: RandomNumberGenerator) -> Array:
	var fresh: Array = []
	var known: Array = []
	for it in items:
		if done.get(str(it["key"]), false):
			known.append(it)
		else:
			fresh.append(it)
	return shuffled(fresh, rng) + shuffled(known, rng)


## Types that could also fit the right answer and so must not be offered as a wrong one.
static func _confusable(t: String) -> Array:
	match t:
		"ally": return ["mentor"]
		"mentor": return ["ally"]
	return []


## "What relation?" questions: {type:"rel", key, link, options:[{type, ok}] x4}. Only links with
## quiz:true and label "true". done: {key: true}; keys not yet answered right come first.
static func rel_session(seed_value: int, n: int = 6, done: Dictionary = {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array = []
	for l in links():
		if bool(l.get("quiz", false)) and str(l["label"]) == "true" and QUIZ_TYPES.has(str(l["type"])):
			pool.append({"key": "rel:" + pair_key(str(l["a"]), str(l["b"])), "link": l})
	var picked := _order(pool, done, rng).slice(0, mini(n, pool.size()))
	var out: Array = []
	for it in picked:
		var right := str(it["link"]["type"])
		var bad := _confusable(right)
		var wrong: Array = []
		for t in QUIZ_TYPES:
			if t != right and not bad.has(t):
				wrong.append(t)
		wrong = shuffled(wrong, rng).slice(0, 3)
		var opts: Array = [{"type": right, "ok": true}]
		for t in wrong:
			opts.append({"type": t, "ok": false})
		out.append({"type": "rel", "key": it["key"], "link": it["link"], "options": shuffled(opts, rng)})
	return out


## All pairs of people who are not linked but have exactly one person in common: the answer is unique.
static func bridge_pairs() -> Array:
	var out: Array = []
	var ids: Array = []
	for p in people():
		ids.append(str(p["id"]))
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: String = ids[i]
			var b: String = ids[j]
			if not link_between(a, b).is_empty():
				continue
			var c := common_neighbours(a, b)
			if c.size() == 1:
				out.append({"a": a, "b": b, "mid": c[0]})
	return out


## "Who links A and B?" questions: {type:"path", key, a, b, mid, options:[ids] x4}.
## The 3 wrong people are linked to neither A nor B.
static func path_session(seed_value: int, n: int = 6, done: Dictionary = {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array = []
	for bp in bridge_pairs():
		var it: Dictionary = bp.duplicate()
		it["key"] = "path:" + pair_key(str(bp["a"]), str(bp["b"]))
		pool.append(it)
	var picked := _order(pool, done, rng).slice(0, mini(n, pool.size()))
	var everyone: Array = []
	for p in people():
		everyone.append(str(p["id"]))
	var out: Array = []
	var used_mid := {}
	for it in picked:
		var a := str(it["a"])
		var b := str(it["b"])
		var cands: Array = []
		for o in everyone:
			if o != a and o != b and o != it["mid"] and link_between(o, a).is_empty() and link_between(o, b).is_empty():
				cands.append(o)
		var opts: Array = [str(it["mid"])]
		for o in shuffled(cands, rng).slice(0, 3):
			opts.append(o)
		used_mid[it["mid"]] = true
		out.append({"type": "path", "key": it["key"], "a": a, "b": b, "mid": it["mid"], "options": shuffled(opts, rng)})
	return out
