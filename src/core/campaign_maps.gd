extends RefCounted
## "Chien dich tren ban do" (campaign maps) logic. Pure static functions, headless-testable:
##   const CM = preload("res://src/core/campaign_maps.gd")
##   var c: Dictionary = CM.get_campaign("bachdang938")
##   var st: Dictionary = CM.states(c, 2)        # unit id -> {pos: Vector2, vis: bool} after step 2
##   var qs: Array = CM.quiz(c, seed)            # 3 questions with shuffled options
## Data: src/data/campaign_maps.json (AI draft, needs teacher review). Canvas is 1000 x 560, north up,
## schematic only. Facts and sources: docs/research/campaign_maps.md.
##
## Campaign: {id, label:"true"|"disputed", title, year, label_note, seas:[polygon], hills:[polygon],
##            rivers:[{pts,name,lx,ly}], borders:[{pts,name,lx,ly}], places:[{x,y,kind,name}],
##            units:[{id, side:"viet"|"foe"|"other", x, y, name}], steps:[Step] (5-9), quiz:[3 questions]}
## Step:     {date, caption, show:[unit id], hide:[unit id], moves:{unit id: [x, y]}, marks:[{x, y, kind:"clash"|"flag"|"stake"}]}
## Question: {q, opts:[{vi,en} x3], ans:int, why}

const PATH := "res://src/data/campaign_maps.json"
const LABELS: Array[String] = ["true", "disputed"]
const SIDES: Array[String] = ["viet", "foe", "other"]
const MARKS: Array[String] = ["clash", "flag", "stake"]
const W := 1000.0
const H := 560.0

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_cache = p
	return _cache


static func campaigns() -> Array:
	return data().get("campaigns", [])


static func get_campaign(id: String) -> Dictionary:
	for c in campaigns():
		if str(c.get("id", "")) == id:
			return c
	return {}


static func _tx(d: Variant, lang: String) -> String:
	if d is Dictionary:
		return str(d.get(lang, ""))
	return ""


static func _bi_ok(d: Variant) -> bool:
	return d is Dictionary and _tx(d, "vi").strip_edges() != "" and _tx(d, "en").strip_edges() != ""


static func _pt_ok(p: Variant) -> bool:
	return p is Array and p.size() == 2 and float(p[0]) >= 0.0 and float(p[0]) <= W and float(p[1]) >= 0.0 and float(p[1]) <= H


## Problems found in a campaign (empty = fine).
static func validate(c: Dictionary) -> Array:
	var errs: Array = []
	var id := str(c.get("id", ""))
	if id == "":
		errs.append("campaign without id")
	if not LABELS.has(str(c.get("label", ""))):
		errs.append("%s: bad label" % id)
	for k in ["title", "year", "label_note"]:
		if not _bi_ok(c.get(k, null)):
			errs.append("%s: %s missing vi/en" % [id, k])
	var unit_ids := {}
	for u in c.get("units", []):
		var uid := str(u.get("id", ""))
		if uid == "" or unit_ids.has(uid):
			errs.append("%s: unit id empty or duplicate (%s)" % [id, uid])
		unit_ids[uid] = true
		if not SIDES.has(str(u.get("side", ""))):
			errs.append("%s: unit %s bad side" % [id, uid])
		if not _pt_ok([u.get("x", -1), u.get("y", -1)]):
			errs.append("%s: unit %s out of canvas" % [id, uid])
		if not _bi_ok(u.get("name", null)):
			errs.append("%s: unit %s name missing vi/en" % [id, uid])
	for p in c.get("places", []):
		if not _pt_ok([p.get("x", -1), p.get("y", -1)]) or not _bi_ok(p.get("name", null)):
			errs.append("%s: bad place" % id)
	for key in ["rivers", "borders"]:
		for r in c.get(key, []):
			if (r.get("pts", []) as Array).size() < 2 or not _bi_ok(r.get("name", null)):
				errs.append("%s: bad %s entry" % [id, key])
			for pt in r.get("pts", []):
				if not _pt_ok(pt):
					errs.append("%s: %s point out of canvas" % [id, key])
	for key in ["seas", "hills"]:
		for poly in c.get(key, []):
			if (poly as Array).size() < 3:
				errs.append("%s: %s polygon needs 3+ points" % [id, key])
			for pt in poly:
				if not _pt_ok(pt):
					errs.append("%s: %s point out of canvas" % [id, key])
	var steps: Array = c.get("steps", [])
	if steps.size() < 5 or steps.size() > 9:
		errs.append("%s: needs 5-9 steps, has %d" % [id, steps.size()])
	var shown := {}
	for i in steps.size():
		var s: Dictionary = steps[i]
		if not _bi_ok(s.get("date", null)):
			errs.append("%s step %d: date missing vi/en" % [id, i])
		if not _bi_ok(s.get("caption", null)):
			errs.append("%s step %d: caption missing vi/en" % [id, i])
		else:
			for lang in ["vi", "en"]:
				if _sentences(_tx(s["caption"], lang)) > 2:
					errs.append("%s step %d: caption (%s) has more than 2 sentences" % [id, i, lang])
		for u in s.get("show", []):
			if not unit_ids.has(str(u)):
				errs.append("%s step %d: shows unknown unit %s" % [id, i, str(u)])
			shown[str(u)] = true
		for u in s.get("hide", []):
			if not shown.has(str(u)):
				errs.append("%s step %d: hides unit %s that is not shown" % [id, i, str(u)])
		var mv: Dictionary = s.get("moves", {})
		for u in mv:
			if not shown.has(str(u)):
				errs.append("%s step %d: moves unit %s before it is shown" % [id, i, str(u)])
			if not _pt_ok(mv[u]):
				errs.append("%s step %d: move target out of canvas" % [id, i])
		for m in s.get("marks", []):
			if not MARKS.has(str(m.get("kind", ""))) or not _pt_ok([m.get("x", -1), m.get("y", -1)]):
				errs.append("%s step %d: bad mark" % [id, i])
	var qs: Array = c.get("quiz", [])
	if qs.size() != 3:
		errs.append("%s: needs exactly 3 quiz questions, has %d" % [id, qs.size()])
	for q in qs:
		if not _bi_ok(q.get("q", null)) or not _bi_ok(q.get("why", null)):
			errs.append("%s: quiz question/why missing vi/en" % id)
		var opts: Array = q.get("opts", [])
		if opts.size() != 3:
			errs.append("%s: quiz needs 3 options" % id)
		var seen := {}
		for o in opts:
			if not _bi_ok(o):
				errs.append("%s: quiz option missing vi/en" % id)
			elif seen.has(_tx(o, "vi")):
				errs.append("%s: duplicate quiz option" % id)
			seen[_tx(o, "vi")] = true
		var a := int(q.get("ans", -1))
		if a < 0 or a >= opts.size():
			errs.append("%s: quiz answer index out of range" % id)
	return errs


## Rough sentence count: ". " / "? " / "! " inside the text, plus the last one.
static func _sentences(t: String) -> int:
	var n := 0
	var s := t.strip_edges()
	if s == "":
		return 0
	for i in s.length() - 1:
		var ch := s[i]
		if (ch == "." or ch == "?" or ch == "!") and s[i + 1] == " ":
			# "1 March" style dates ("1." never occurs) and numbers like 9 April have no dot; count as a break
			n += 1
	return n + 1


## State of every unit after step `step` (-1 = before the first step). Units that were never shown keep
## their start position and vis=false.
static func states(c: Dictionary, step: int) -> Dictionary:
	var st := {}
	for u in c.get("units", []):
		st[str(u["id"])] = {"pos": Vector2(float(u["x"]), float(u["y"])), "vis": false}
	var steps: Array = c.get("steps", [])
	for i in mini(step, steps.size() - 1) + 1:
		var s: Dictionary = steps[i]
		for u in s.get("show", []):
			st[str(u)]["vis"] = true
		for u in s.get("hide", []):
			st[str(u)]["vis"] = false
		var mv: Dictionary = s.get("moves", {})
		for u in mv:
			st[str(u)]["pos"] = Vector2(float(mv[u][0]), float(mv[u][1]))
	return st


## Animation frame for step `step` at progress t (0..1): unit id -> {pos, from, to, vis, alpha}.
## A unit shown by this step fades in; a unit hidden by it fades out.
static func frame(c: Dictionary, step: int, t: float) -> Dictionary:
	t = clampf(t, 0.0, 1.0)
	var before := states(c, step - 1)
	var after := states(c, step)
	var e := t * t * (3.0 - 2.0 * t)  # smoothstep
	var out := {}
	for id in after:
		var b: Dictionary = before[id]
		var a: Dictionary = after[id]
		var alpha := 0.0
		if b["vis"] and a["vis"]:
			alpha = 1.0
		elif a["vis"]:
			alpha = e
		elif b["vis"]:
			alpha = 1.0 - e
		out[id] = {"pos": (b["pos"] as Vector2).lerp(a["pos"], e), "from": b["pos"], "to": a["pos"], "vis": alpha > 0.0, "alpha": alpha}
	return out


static func marks_at(c: Dictionary, step: int) -> Array:
	var steps: Array = c.get("steps", [])
	if step < 0 or step >= steps.size():
		return []
	return steps[step].get("marks", [])


static func shuffled(a: Array, rng: RandomNumberGenerator) -> Array:
	var out: Array = a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = out[i]
		out[i] = out[j]
		out[j] = t
	return out


## The 3 quiz questions with options shuffled: [{q, why, options:[{text:{vi,en}, ok:bool}] x3}].
static func quiz(c: Dictionary, seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array = []
	for q in c.get("quiz", []):
		var opts: Array = []
		for i in (q["opts"] as Array).size():
			opts.append({"text": q["opts"][i], "ok": i == int(q["ans"])})
		out.append({"q": q["q"], "why": q["why"], "options": shuffled(opts, rng)})
	return out


## Index (0-based) of the next campaign not yet finished with a perfect quiz; -1 when all are done.
static func next_todo(done: Dictionary) -> int:
	var cs := campaigns()
	for i in cs.size():
		if not done.get(str(cs[i]["id"]), false):
			return i
	return -1
