extends RefCounted
## "Vi sao... roi sao?" (cause and what came next) core. Pure and deterministic: no nodes, no Save access.
## Each chain has an event in the middle ("pivot"). The pupil picks (1) what came BEFORE and helped lead to it,
## (2) what came AFTER, each among 3 options. Every wrong option carries a one-line "wrong because".
##   const CR := preload("res://src/core/chain_react.gd")
##   CR.chains(), CR.find("trung"), CR.validate(chain) -> Array of error strings
##   CR.make_session(seed, 8) -> [{"id", "before": {"order": [3 refs], "answer": pos}, "after": {...}}]
##   CR.option(chain, "before", ref) -> {vi, en, t, ...}   (ref 0 = the right one, 1 and 2 = wrong ones)
## Data: src/data/chain_react.json (AI draft; sources and confidence in docs/research/chain_react.md).
## Link kinds say how strongly the sources tie two events: dan_toi (led to), gop_phan (helped lead to),
## tiep_theo (the sources only give the order). A wrong option never has an uncertain relation to the
## pivot: wrong "before" options happened later than the pivot, wrong "after" options earlier.

const PATH := "res://src/data/chain_react.json"
const LABELS: Array[String] = ["true", "disputed"]
const LINKS: Array[String] = ["dan_toi", "gop_phan", "tiep_theo"]
const SLOTS: Array[String] = ["before", "after"]
const OPTIONS := 3
const SESSION_LEN := 8
const MIN_SOURCES := 2

static var _cache: Dictionary = {}
static var _index: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
				var arr: Array = p.get("chains", [])
				for i in arr.size():
					_index[str(arr[i]["id"])] = i
	return _cache


static func chains() -> Array:
	return data().get("chains", [])


static func count() -> int:
	return chains().size()


static func find(id: String) -> Dictionary:
	data()
	if _index.has(id):
		return chains()[int(_index[id])]
	return {}


static func ids() -> Array[String]:
	var out: Array[String] = []
	for c in chains():
		out.append(str(c["id"]))
	return out


## The 3 options of a slot, right one first: ref 0 = right, 1 and 2 = wrong.
static func options_of(chain: Dictionary, slot: String) -> Array:
	var s: Dictionary = chain.get(slot, {})
	var out: Array = []
	if s.has("right"):
		out.append(s["right"])
	for w in s.get("wrong", []):
		out.append(w)
	return out


static func option(chain: Dictionary, slot: String, ref: int) -> Dictionary:
	var o := options_of(chain, slot)
	return o[ref] if ref >= 0 and ref < o.size() else {}


static func right(chain: Dictionary, slot: String) -> Dictionary:
	return option(chain, slot, 0)


## "dan_toi" etc. of the right option of a slot.
static func link_of(chain: Dictionary, slot: String) -> String:
	return str(right(chain, slot).get("link", ""))


## ---- validation (used by tests and by anyone editing the data) --------------------------------------

static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and str(d.get("vi", "")).strip_edges() != "" and str(d.get("en", "")).strip_edges() != ""


static func validate(c: Dictionary) -> Array:
	var e: Array = []
	var id := str(c.get("id", "?"))
	if str(c.get("id", "")) == "":
		e.append("chain without id")
	if not LABELS.has(str(c.get("label", ""))):
		e.append("%s: bad label" % id)
	var srcs: Array = c.get("sources", [])
	if srcs.size() < MIN_SOURCES:
		e.append("%s: needs %d sources" % [id, MIN_SOURCES])
	for s in srcs:
		if not (s is Dictionary) or str(s.get("doc", "")) == "" or str(s.get("ref", "")) == "":
			e.append("%s: source needs doc and ref" % id)
	if not (c.get("pivot") is Dictionary) or not _bi_ok(c["pivot"]) or not c["pivot"].has("t"):
		e.append("%s: pivot needs vi, en and t" % id)
		return e
	if not _bi_ok(c.get("explain", null)):
		e.append("%s: explain needs vi and en" % id)
	var pt := float(c["pivot"]["t"])
	var seen_text: Dictionary = {}
	for slot in SLOTS:
		var opts := options_of(c, slot)
		if opts.size() != OPTIONS:
			e.append("%s.%s: needs %d options (1 right, 2 wrong)" % [id, slot, OPTIONS])
			continue
		for i in opts.size():
			var o: Dictionary = opts[i]
			var where := "%s.%s[%d]" % [id, slot, i]
			if not _bi_ok(o) or not o.has("t"):
				e.append("%s: needs vi, en, t" % where)
				continue
			var ot := float(o["t"])
			var key := str(o["vi"])
			if seen_text.has(slot + key):
				e.append("%s: duplicate option text" % where)
			seen_text[slot + key] = true
			if i == 0:
				if not LINKS.has(str(o.get("link", ""))):
					e.append("%s: right option needs a link kind" % where)
				if o.has("why"):
					e.append("%s: right option must not carry a why" % where)
				if slot == "before" and not ot < pt:
					e.append("%s: the cause must be earlier than the pivot" % where)
				if slot == "after" and not ot > pt:
					e.append("%s: the result must be later than the pivot" % where)
			else:
				if not _bi_ok(o.get("why", null)):
					e.append("%s: wrong option needs a bilingual why" % where)
				elif str(o["why"]["vi"]).contains("\n") or str(o["why"]["en"]).contains("\n"):
					e.append("%s: why must be one line" % where)
				# A wrong 'before' must come later than the pivot, a wrong 'after' earlier: only then can it never be right.
				if slot == "before" and not ot > pt:
					e.append("%s: a wrong 'before' option must be later than the pivot (could be a cause otherwise)" % where)
				if slot == "after" and not ot < pt:
					e.append("%s: a wrong 'after' option must be earlier than the pivot (could be a result otherwise)" % where)
				if o.has("link"):
					e.append("%s: wrong option must not have a link kind" % where)
	return e


static func validate_all() -> Array:
	var e: Array = []
	var seen: Dictionary = {}
	for c in chains():
		if seen.has(str(c.get("id", ""))):
			e.append("duplicate id " + str(c.get("id", "")))
		seen[str(c.get("id", ""))] = true
		e.append_array(validate(c))
	return e


## ---- seeded helpers ---------------------------------------------------------------------------

static func _next(state: int) -> int:
	return (state * 1103515245 + 12345) & 0x7fffffff


static func shuffled(arr: Array, seed: int) -> Array:
	var a: Array = arr.duplicate()
	var s := (absi(seed) * 2654435761 + 977) & 0x7fffffff
	for i in range(a.size() - 1, 0, -1):
		s = _next(s)
		var j := (s >> 8) % (i + 1)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
	return a


## One slot's presentation: the order the 3 options are shown in and where the right one ended up.
static func make_slot(seed: int) -> Dictionary:
	var order := shuffled([0, 1, 2], seed)
	return {"order": order, "answer": order.find(0)}


## n different chains in a seeded order, each with a shuffled "before" and "after" slot.
static func make_session(seed: int, n: int = SESSION_LEN) -> Array:
	var order := shuffled(ids(), seed)
	var out: Array = []
	for i in mini(n, order.size()):
		out.append({
			"id": order[i],
			"before": make_slot(seed * 31 + i * 7 + 1),
			"after": make_slot(seed * 17 + i * 11 + 3),
		})
	return out


## A single chain (practice one chain, or tests).
static func make_single(id: String, seed: int) -> Array:
	if find(id).is_empty():
		return []
	return [{"id": id, "before": make_slot(seed * 31 + 1), "after": make_slot(seed * 17 + 3)}]


## 1 point per correct slot, so 2 per chain.
static func round_points(before_ok: bool, after_ok: bool) -> int:
	return (1 if before_ok else 0) + (1 if after_ok else 0)


static func session_max(n: int) -> int:
	return n * SLOTS.size()
