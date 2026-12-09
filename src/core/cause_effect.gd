extends RefCounted
## "Nhan - Qua" (cause and effect) logic. Pure static functions, headless-testable:
##   const CE = preload("res://src/core/cause_effect.gd")
##   var rounds: Array = CE.session(seed, 6, done)        # chain rounds: "link" and "missing"
##   var qs: Array = CE.why_session(seed, 6, done_why)    # "why did it fail / succeed" questions
## Data: src/data/cause_effect.json (AI draft, needs teacher review). Each chain is 4-5 events in true
## order and cites episode ids in `sources`; nothing is invented outside the episode files / docs/research.
##
## Chain:  {id, sources:[ep id], label:"true"|"disputed", events:[{vi,en}], why:{vi,en}}
## Reason: {id, sources, label, outcome:"success"|"fail", event:{vi,en}, right:{vi,en}, wrong:[{vi,en} x2], why:{vi,en}}
## Link round:    {type:"link", chain, causes:[event idx, shuffled], effects:[event idx, shuffled]}
##                the player pairs cause idx i with effect idx i+1 (is_pair)
## Missing round: {type:"missing", chain, hole:int, options:[{text:{vi,en}, ok:bool}] x3}
## Why question:  {type:"why", reason, options:[{text:{vi,en}, ok:bool}] x3}

const PATH := "res://src/data/cause_effect.json"
const LABELS: Array[String] = ["true", "disputed"]

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func chains() -> Array:
	return data().get("chains", [])


static func reasons() -> Array:
	return data().get("reasons", [])


static func _tx(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, ""))
	return ""


static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and _tx(d, "vi").strip_edges() != "" and _tx(d, "en").strip_edges() != ""


## Problems found in a chain (empty = fine). ep_ids: every known episode id.
static func validate_chain(c: Dictionary, ep_ids: Array) -> Array:
	var errs: Array = []
	var id := str(c.get("id", ""))
	if id == "":
		errs.append("chain without id")
	if not LABELS.has(str(c.get("label", ""))):
		errs.append("%s: bad label" % id)
	var ev: Array = c.get("events", [])
	if ev.size() < 4 or ev.size() > 5:
		errs.append("%s: needs 4-5 events, has %d" % [id, ev.size()])
	var seen := {}
	for e in ev:
		if not _bi_ok(e):
			errs.append("%s: event missing vi/en" % id)
		elif seen.has(_tx(e, "vi")):
			errs.append("%s: duplicate event text" % id)
		seen[_tx(e, "vi")] = true
	if not _bi_ok(c.get("why", null)):
		errs.append("%s: why card missing vi/en" % id)
	var src: Array = c.get("sources", [])
	if src.is_empty():
		errs.append("%s: no sources" % id)
	for s in src:
		if not ep_ids.has(str(s)):
			errs.append("%s: unknown source %s" % [id, str(s)])
	return errs


static func validate_reason(r: Dictionary, ep_ids: Array) -> Array:
	var errs: Array = []
	var id := str(r.get("id", ""))
	if id == "":
		errs.append("reason without id")
	if not LABELS.has(str(r.get("label", ""))):
		errs.append("%s: bad label" % id)
	if not ["success", "fail"].has(str(r.get("outcome", ""))):
		errs.append("%s: bad outcome" % id)
	for k in ["event", "right", "why"]:
		if not _bi_ok(r.get(k, null)):
			errs.append("%s: %s missing vi/en" % [id, k])
	var wr: Array = r.get("wrong", [])
	if wr.size() != 2:
		errs.append("%s: needs exactly 2 wrong answers" % id)
	for w in wr:
		if not _bi_ok(w):
			errs.append("%s: wrong answer missing vi/en" % id)
		elif _tx(w, "vi") == _tx(r.get("right", {}), "vi"):
			errs.append("%s: wrong equals right" % id)
	var src: Array = r.get("sources", [])
	if src.is_empty():
		errs.append("%s: no sources" % id)
	for s in src:
		if not ep_ids.has(str(s)):
			errs.append("%s: unknown source %s" % [id, str(s)])
	return errs


static func shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


## Items the player has not mastered come first (shuffled), then the rest (shuffled).
static func _order(items: Array, done: Dictionary, rng: RandomNumberGenerator) -> Array:
	var fresh: Array = []
	var known: Array = []
	for it in items:
		if done.get(str(it["id"]), false):
			known.append(it)
		else:
			fresh.append(it)
	return shuffled(fresh, rng) + shuffled(known, rng)


## Rounds for a chain session: n chains, alternating "link" and "missing". done: {chain id: true}.
static func session(seed_value: int, n: int = 6, done: Dictionary = {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var all := chains()
	var picked := _order(all, done, rng).slice(0, mini(n, all.size()))
	var out: Array = []
	for i in picked.size():
		if i % 2 == 0:
			out.append(link_round(picked[i], rng))
		else:
			out.append(missing_round(picked[i], all, rng))
	return out


## Up to 3 consecutive pairs (cause i -> effect i+1) of a chain, both columns shuffled.
static func link_round(chain: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var n: int = chain["events"].size()
	var starts: Array = []
	for i in n - 1:
		starts.append(i)
	starts = shuffled(starts, rng).slice(0, mini(3, n - 1))
	starts.sort()
	var causes: Array = []
	var effects: Array = []
	for s in starts:
		causes.append(s)
		effects.append(s + 1)
	return {"type": "link", "chain": chain, "causes": shuffled(causes, rng), "effects": shuffled(effects, rng)}


static func is_pair(cause_idx: int, effect_idx: int) -> bool:
	return effect_idx == cause_idx + 1


## One missing event in the middle of a chain; 2 distractors come from other chains (nearby ones first).
static func missing_round(chain: Dictionary, all: Array, rng: RandomNumberGenerator) -> Dictionary:
	var n: int = chain["events"].size()
	var hole := rng.randi_range(1, n - 2)
	var here := -1
	for i in all.size():
		if str(all[i]["id"]) == str(chain["id"]):
			here = i
	var near: Array = []
	for i in all.size():
		if i != here and absi(i - here) <= 6:
			near.append(all[i])
	if near.size() < 2:
		for i in all.size():
			if i != here and not near.has(all[i]):
				near.append(all[i])
	var own := {}
	for e in chain["events"]:
		own[_tx(e, "vi")] = true
	var pool: Array = []
	for c in near:
		for e in c["events"]:
			if not own.has(_tx(e, "vi")):
				pool.append(e)
	pool = shuffled(pool, rng)
	var opts: Array = [{"text": chain["events"][hole], "ok": true}]
	var used := {_tx(chain["events"][hole], "vi"): true}
	for e in pool:
		if opts.size() >= 3:
			break
		if not used.has(_tx(e, "vi")):
			used[_tx(e, "vi")] = true
			opts.append({"text": e, "ok": false})
	return {"type": "missing", "chain": chain, "hole": hole, "options": shuffled(opts, rng)}


static func why_session(seed_value: int, n: int = 6, done: Dictionary = {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var all := reasons()
	var picked := _order(all, done, rng).slice(0, mini(n, all.size()))
	var out: Array = []
	for r in picked:
		var opts: Array = [{"text": r["right"], "ok": true}]
		for w in r["wrong"]:
			opts.append({"text": w, "ok": false})
		out.append({"type": "why", "reason": r, "options": shuffled(opts, rng)})
	return out
