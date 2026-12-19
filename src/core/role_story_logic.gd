extends RefCounted
## "Nhap vai: mot ngay xua" (role story) core. Pure and deterministic: no nodes, no Save access.
##   const RS := preload("res://src/core/role_story_logic.gd")
##   var run := RS.new_run(0)            # story index
##   RS.choose(run, 1)                   # take choice 1 of the current passage (effects applied, route nodes skipped)
##   RS.back(run)                        # undo ONE step (only one snapshot is kept)
## Data: src/data/role_story.json = {stats, stories:[{id, name, who, start, nodes:{id: passage}}]}.
##  passage = {text{vi,en}, choices:[{text, next, effects?{stat:delta}, req?{stat:min}}]}   a normal passage
##          | {route:[{if?{stat:min}, next}]}                                              a hidden gate, resolved at once by the stats
##          | {text, end:{id, title, fact}}                                                an ending (fact = "Su that lich su", AI draft)
## Stats (food, know, friend, brave) are clamped 0..STAT_MAX. The graph must be acyclic (no endless loop).
## Save keys (used by the screen): rs_endings {story_id: [end ids]}, rs_run {story, node, stats, prev}.

const PATH := "res://src/data/role_story.json"
const STAT_MAX := 5
const STAT_START := 2
const STATS := ["food", "know", "friend", "brave"]

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
	return _cache


static func stories() -> Array:
	return data().get("stories", [])


static func count() -> int:
	return stories().size()


static func story(i: int) -> Dictionary:
	var a: Array = stories()
	return a[i] if i >= 0 and i < a.size() else {}


static func index_of(story_id: String) -> int:
	var a: Array = stories()
	for i in a.size():
		if str(a[i].get("id", "")) == story_id:
			return i
	return -1


static func node(i: int, id: String) -> Dictionary:
	var n: Variant = story(i).get("nodes", {}).get(id, {})
	return n if n is Dictionary else {}


static func is_end(n: Dictionary) -> bool:
	return n.has("end")


static func is_route(n: Dictionary) -> bool:
	return n.has("route")


## Every ending id of story i, in the order of the nodes.
static func end_ids(i: int) -> Array:
	var out: Array = []
	var nodes: Dictionary = story(i).get("nodes", {})
	for k in nodes:
		var n: Dictionary = nodes[k]
		if n.has("end"):
			out.append(str(n["end"]["id"]))
	return out


static func end_node(i: int, end_id: String) -> Dictionary:
	var nodes: Dictionary = story(i).get("nodes", {})
	for k in nodes:
		var n: Dictionary = nodes[k]
		if n.has("end") and str(n["end"]["id"]) == end_id:
			return n
	return {}


static func total_ends() -> int:
	var t := 0
	for i in count():
		t += end_ids(i).size()
	return t


# ---- stats ----------------------------------------------------------------------------------------

static func start_stats() -> Dictionary:
	var d := {}
	for k in STATS:
		d[k] = STAT_START
	return d


static func meets(stats: Dictionary, req: Dictionary) -> bool:
	for k in req:
		if int(stats.get(k, 0)) < int(req[k]):
			return false
	return true


static func apply_effects(stats: Dictionary, fx: Dictionary) -> void:
	for k in fx:
		stats[k] = clampi(int(stats.get(k, 0)) + int(fx[k]), 0, STAT_MAX)


# ---- a run ----------------------------------------------------------------------------------------

## A fresh run of story i. Fields: story (index), node (id), stats, prev ({node, stats} or empty), end (id or ""), steps.
static func new_run(i: int) -> Dictionary:
	var run := {"story": i, "node": str(story(i).get("start", "")), "stats": start_stats(), "prev": {}, "end": "", "steps": 0}
	_settle(run)
	return run


## Follow route nodes until a real passage; mark the ending when reached.
static func _settle(run: Dictionary) -> void:
	var guard := 0
	while guard < 64:
		guard += 1
		var n := node(int(run["story"]), str(run["node"]))
		if n.has("route"):
			var nxt := ""
			for r: Dictionary in n["route"]:
				if not r.has("if") or meets(run["stats"], r["if"]):
					nxt = str(r["next"])
					break
			if nxt == "":
				return
			run["node"] = nxt
			continue
		if n.has("end"):
			run["end"] = str(n["end"]["id"])
		return


static func current(run: Dictionary) -> Dictionary:
	return node(int(run["story"]), str(run["node"]))


static func finished(run: Dictionary) -> bool:
	return str(run.get("end", "")) != ""


static func choices(run: Dictionary) -> Array:
	return current(run).get("choices", [])


## Is choice ci of the current passage open (its requirement met)?
static func available(run: Dictionary, ci: int) -> bool:
	var cs := choices(run)
	if ci < 0 or ci >= cs.size():
		return false
	var c: Dictionary = cs[ci]
	return not c.has("req") or meets(run["stats"], c["req"])


## Take choice ci. Returns false when it does not exist, is gated or the story is over.
static func choose(run: Dictionary, ci: int) -> bool:
	if finished(run) or not available(run, ci):
		return false
	var c: Dictionary = choices(run)[ci]
	run["prev"] = {"node": str(run["node"]), "stats": (run["stats"] as Dictionary).duplicate()}
	apply_effects(run["stats"], c.get("effects", {}))
	run["node"] = str(c["next"])
	run["steps"] = int(run["steps"]) + 1
	_settle(run)
	return true


static func can_back(run: Dictionary) -> bool:
	return not (run.get("prev", {}) as Dictionary).is_empty()


## One step back only (the snapshot is used up).
static func back(run: Dictionary) -> bool:
	if not can_back(run):
		return false
	var p: Dictionary = run["prev"]
	run["node"] = str(p["node"])
	run["stats"] = (p["stats"] as Dictionary).duplicate()
	run["prev"] = {}
	run["end"] = ""
	run["steps"] = maxi(0, int(run["steps"]) - 1)
	return true


## Plain data for Save (JSON friendly) and back. Returns {} for a run that cannot be restored.
static func pack(run: Dictionary) -> Dictionary:
	var st: Dictionary = story(int(run["story"]))
	return {"story": str(st.get("id", "")), "node": str(run["node"]), "stats": (run["stats"] as Dictionary).duplicate(), "prev": (run.get("prev", {}) as Dictionary).duplicate(true), "steps": int(run.get("steps", 0))}


static func unpack(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {}
	var i := index_of(str(d.get("story", "")))
	if i < 0:
		return {}
	var nid := str(d.get("node", ""))
	var n := node(i, nid)
	if n.is_empty() or n.has("route"):
		return {}
	var stats := start_stats()
	var raw: Variant = d.get("stats", {})
	if raw is Dictionary:
		for k in STATS:
			stats[k] = clampi(int((raw as Dictionary).get(k, STAT_START)), 0, STAT_MAX)
	var prev := {}
	var pv: Variant = d.get("prev", {})
	if pv is Dictionary and not (pv as Dictionary).is_empty() and not node(i, str((pv as Dictionary).get("node", ""))).is_empty():
		var ps := start_stats()
		var praw: Variant = (pv as Dictionary).get("stats", {})
		if praw is Dictionary:
			for k in STATS:
				ps[k] = clampi(int((praw as Dictionary).get(k, STAT_START)), 0, STAT_MAX)
		prev = {"node": str((pv as Dictionary)["node"]), "stats": ps}
	var run := {"story": i, "node": nid, "stats": stats, "prev": prev, "end": "", "steps": int(d.get("steps", 0))}
	if n.has("end"):
		run["end"] = str(n["end"]["id"])
	return run


# ---- the diary (endings found) --------------------------------------------------------------------

## endings = Save "rs_endings": {story_id: [end ids]}. Returns how many endings of story i were found.
static func found_in(endings: Variant, i: int) -> int:
	if not (endings is Dictionary):
		return 0
	var arr: Variant = (endings as Dictionary).get(str(story(i).get("id", "")), [])
	if not (arr is Array):
		return 0
	var n := 0
	for e in end_ids(i):
		if (arr as Array).has(e):
			n += 1
	return n


static func found_total(endings: Variant) -> int:
	var t := 0
	for i in count():
		t += found_in(endings, i)
	return t


## Returns a NEW endings dictionary with end_id of story i added (idempotent).
static func with_found(endings: Variant, i: int, end_id: String) -> Dictionary:
	var d: Dictionary = (endings as Dictionary).duplicate(true) if endings is Dictionary else {}
	var key := str(story(i).get("id", ""))
	var arr: Array = (d.get(key, []) as Array).duplicate() if d.get(key, []) is Array else []
	if not arr.has(end_id):
		arr.append(end_id)
	d[key] = arr
	return d


# ---- integrity of the graph -----------------------------------------------------------------------

static func _key(node_id: String, stats: Dictionary) -> String:
	var s := node_id
	for k in STATS:
		s += "|%d" % int(stats.get(k, 0))
	return s


## Targets a passage points to (choices and routes).
static func nexts(n: Dictionary) -> Array:
	var out: Array = []
	for c: Dictionary in n.get("choices", []):
		out.append(str(c.get("next", "")))
	for r: Dictionary in n.get("route", []):
		out.append(str(r.get("next", "")))
	return out


## Check story i. Returns a list of problems ([] = sound):
##  missing targets, orphans, no way out, loops, ending ids duplicated/unreachable, passages never shown, texts lacking vi/en.
static func validate(i: int) -> Array:
	var errs: Array = []
	var st := story(i)
	if st.is_empty():
		return ["no story %d" % i]
	var nodes: Dictionary = st.get("nodes", {})
	var start := str(st.get("start", ""))
	if not nodes.has(start):
		return ["start node %s missing" % start]
	# shape of every passage
	var end_seen: Dictionary = {}
	for id in nodes:
		var n: Dictionary = nodes[id]
		var kinds := int(n.has("choices")) + int(n.has("route")) + int(n.has("end"))
		if kinds != 1:
			errs.append("%s: needs exactly one of choices / route / end" % id)
			continue
		if not n.has("route"):
			errs.append_array(_text_errs(id, n.get("text", {})))
		if n.has("choices"):
			var cs: Array = n["choices"]
			if cs.size() < 1 or cs.size() > 3:
				errs.append("%s: %d choices (need 1-3)" % [id, cs.size()])
			var open := 0
			for c: Dictionary in cs:
				errs.append_array(_text_errs(id + " choice", c.get("text", {})))
				if not c.has("req"):
					open += 1
			if open == 0:
				errs.append("%s: every choice is gated" % id)
		if n.has("route"):
			var rs: Array = n["route"]
			if rs.is_empty() or (rs[rs.size() - 1] as Dictionary).has("if"):
				errs.append("%s: route needs a last fallback with no 'if'" % id)
		if n.has("end"):
			var e: Dictionary = n["end"]
			var eid := str(e.get("id", ""))
			if eid == "" or end_seen.has(eid):
				errs.append("%s: ending id empty or duplicated (%s)" % [id, eid])
			end_seen[eid] = true
			errs.append_array(_text_errs(id + " title", e.get("title", {})))
			errs.append_array(_text_errs(id + " fact", e.get("fact", {})))
		for nx in nexts(n):
			if not nodes.has(nx):
				errs.append("%s -> %s: no such passage" % [id, nx])
	if not errs.is_empty():
		return errs
	# orphans (passages nobody points to), by plain graph walk
	var seen := {start: true}
	var stack: Array = [start]
	while not stack.is_empty():
		var cur: String = stack.pop_back()
		for nx in nexts(nodes[cur]):
			if not seen.has(nx):
				seen[nx] = true
				stack.append(nx)
	for id in nodes:
		if not seen.has(id):
			errs.append("%s: orphan (unreachable from the start)" % id)
	# loops: depth-first colouring
	var colour: Dictionary = {}
	var cyc := _has_cycle(nodes, start, colour)
	if cyc != "":
		errs.append("loop through %s" % cyc)
	if not errs.is_empty():
		return errs
	# play out every (passage, stats) state: nothing may be stuck, every passage and ending must be shown by some path
	var rep := explore(i)
	for id in nodes:
		var n2: Dictionary = nodes[id]
		if not rep["nodes"].has(id) and not n2.has("route"):
			errs.append("%s: never shown by any stats path" % id)
	for e in end_ids(i):
		if not rep["ends"].has(e):
			errs.append("ending %s cannot be reached" % e)
	for d: String in rep["stuck"]:
		errs.append("stuck (no open choice): %s" % d)
	return errs


static func _text_errs(where: String, t: Variant) -> Array:
	var out: Array = []
	if not (t is Dictionary) or str((t as Dictionary).get("vi", "")).strip_edges() == "" or str((t as Dictionary).get("en", "")).strip_edges() == "":
		out.append("%s: needs both vi and en text" % where)
	return out


static func _has_cycle(nodes: Dictionary, id: String, colour: Dictionary) -> String:
	colour[id] = 1
	for nx in nexts(nodes[id]):
		var c := int(colour.get(nx, 0))
		if c == 1:
			return nx
		if c == 0:
			var r := _has_cycle(nodes, nx, colour)
			if r != "":
				return r
	colour[id] = 2
	return ""


## Breadth-first over every (passage, stats) state, taking every open choice.
## Returns {nodes: {id: true} shown, ends: {end id: true} reached, stuck: [descriptions], states: count}.
static func explore(i: int) -> Dictionary:
	var shown: Dictionary = {}
	var ends: Dictionary = {}
	var stuck: Array = []
	var seen: Dictionary = {}
	var queue: Array = [new_run(i)]
	seen[_key(str(queue[0]["node"]), queue[0]["stats"])] = true
	var head := 0
	while head < queue.size():
		var run: Dictionary = queue[head]
		head += 1
		var nid := str(run["node"])
		shown[nid] = true
		if finished(run):
			ends[str(run["end"])] = true
			continue
		var cs := choices(run)
		var any := false
		for ci in cs.size():
			if not available(run, ci):
				continue
			any = true
			var nr: Dictionary = run.duplicate(true)
			nr["prev"] = {}
			choose(nr, ci)
			var k := _key(str(nr["node"]), nr["stats"])
			if not seen.has(k):
				seen[k] = true
				queue.append(nr)
		if not any:
			stuck.append(nid)
	return {"nodes": shown, "ends": ends, "stuck": stuck, "states": seen.size()}


## A random walk to an ending (a "reader bot"). Returns the finished run; steps are capped so it always stops.
static func play_bot(i: int, rng: RandomNumberGenerator, back_odds: float = 0.0) -> Dictionary:
	var run := new_run(i)
	var guard := 0
	while not finished(run) and guard < 200:
		guard += 1
		if back_odds > 0.0 and can_back(run) and rng.randf() < back_odds:
			back(run)
			continue
		var open: Array = []
		var cs := choices(run)
		for ci in cs.size():
			if available(run, ci):
				open.append(ci)
		if open.is_empty():
			break
		choose(run, open[rng.randi() % open.size()])
	return run
