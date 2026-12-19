extends RefCounted
## "Dao Hoang thanh" (Citadel walk) core. Pure functions on a state Dictionary: no nodes, no Save access.
##   const CW := preload("res://src/core/citadel_logic.gd")
##   var s := CW.new_state()
##   var plan := CW.plan_tap(s, Vector2i(3, 5))   # {"ok", "path": [cells], "talk": npc id or ""}
##   CW.step_to(s, cell)                          # one step along the path (picks up items)
##   CW.talk(s, "guard")                          # {"kind": offer|need|deliver|quiz|done, ...}
##   CW.answer(s, "guard", choice, quiz)          # quiz answer, true when right
## Data: src/data/citadel_walk.json (AI draft, needs a teacher's review; the map is an approximate illustration).
## State: {x, y, q: {npc: 0 new | 1 active | 2 done}, have: [item ids], steps, wrong, hints}
## Save keys (used by the screen): cwk_state (state), cwk_stars {"n": 0-3, "e": 0-3}, cwk_best {"n": steps, "e": steps}, cwk_easy (bool).

const PATH := "res://src/data/citadel_walk.json"
const W := 14
const H := 9
const WALK := ".gmG"
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
	return _cache


static func npcs() -> Array:
	return data().get("npcs", [])


static func items() -> Array:
	return data().get("items", [])


static func npc(id: String) -> Dictionary:
	for n: Dictionary in npcs():
		if str(n["id"]) == id:
			return n
	return {}


static func item(id: String) -> Dictionary:
	for it: Dictionary in items():
		if str(it["id"]) == id:
			return it
	return {}


static func par() -> int:
	return int(data().get("par", 130))


static func terrain(x: int, y: int) -> String:
	var rows: Array = data().get("map", [])
	if y < 0 or y >= rows.size() or x < 0 or x >= str(rows[y]).length():
		return "#"
	return str(rows[y])[x]


static func in_map(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H


static func walkable_terrain(x: int, y: int) -> bool:
	return in_map(x, y) and WALK.contains(terrain(x, y))


static func npc_at(x: int, y: int) -> String:
	for n: Dictionary in npcs():
		if int(n["x"]) == x and int(n["y"]) == y:
			return str(n["id"])
	return ""


static func free_cell(x: int, y: int) -> bool:
	return walkable_terrain(x, y) and npc_at(x, y) == ""


static func new_state() -> Dictionary:
	var st: Array = data().get("start", [6, 7])
	var q := {}
	for n: Dictionary in npcs():
		q[str(n["id"])] = 0
	return {"x": int(st[0]), "y": int(st[1]), "q": q, "have": [], "steps": 0, "wrong": 0, "hints": 0}


static func pos(s: Dictionary) -> Vector2i:
	return Vector2i(int(s["x"]), int(s["y"]))


## Copy a (possibly JSON-loaded) state into clean ints; falls back to a new state when it does not fit.
static func sanitize(raw: Variant) -> Dictionary:
	var s := new_state()
	if not (raw is Dictionary):
		return s
	var r: Dictionary = raw
	var x := int(r.get("x", s["x"]))
	var y := int(r.get("y", s["y"]))
	if free_cell(x, y):
		s["x"] = x
		s["y"] = y
	var rq: Variant = r.get("q", {})
	if rq is Dictionary:
		for id: String in s["q"]:
			s["q"][id] = clampi(int((rq as Dictionary).get(id, 0)), 0, 2)
	var rh: Variant = r.get("have", [])
	if rh is Array:
		for h in rh:
			if not item(str(h)).is_empty() and not (s["have"] as Array).has(str(h)):
				(s["have"] as Array).append(str(h))
	s["steps"] = maxi(0, int(r.get("steps", 0)))
	s["wrong"] = maxi(0, int(r.get("wrong", 0)))
	s["hints"] = maxi(0, int(r.get("hints", 0)))
	return s


# ---- path finding -----------------------------------------------------------------------------------

## BFS distances (-1 = unreachable) from `from` over free cells (walkable terrain without a villager).
static func dist_map(from: Vector2i) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(W * H)
	d.fill(-1)
	if not free_cell(from.x, from.y):
		return d
	d[from.y * W + from.x] = 0
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for dir in DIRS:
			var n := c + dir
			if free_cell(n.x, n.y) and d[n.y * W + n.x] < 0:
				d[n.y * W + n.x] = d[c.y * W + c.x] + 1
				queue.append(n)
	return d


## Shortest path from `from` to `to` (a free cell), start excluded. [] when same cell or unreachable.
static func path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if from == to or not free_cell(to.x, to.y) or not free_cell(from.x, from.y):
		return out
	var prev := {}
	prev[from] = from
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size() and not prev.has(to):
		var c: Vector2i = queue[head]
		head += 1
		for dir in DIRS:
			var n := c + dir
			if free_cell(n.x, n.y) and not prev.has(n):
				prev[n] = c
				queue.append(n)
	if not prev.has(to):
		return out
	var cur := to
	while cur != from:
		out.append(cur)
		cur = prev[cur]
	out.reverse()
	return out


static func reachable(from: Vector2i, to: Vector2i) -> bool:
	return from == to or not path(from, to).is_empty()


## Path to a cell next to the villager (blocked cells cannot be entered). {"ok", "path", "talk"}.
static func path_to_npc(from: Vector2i, id: String) -> Dictionary:
	var n := npc(id)
	if n.is_empty():
		return {"ok": false, "path": [] as Array[Vector2i], "talk": ""}
	var t := Vector2i(int(n["x"]), int(n["y"]))
	if absi(from.x - t.x) + absi(from.y - t.y) == 1:
		return {"ok": true, "path": [] as Array[Vector2i], "talk": id}
	var d := dist_map(from)
	var best := Vector2i(-1, -1)
	var best_d := 1 << 20
	for dir in DIRS:
		var c := t + dir
		if in_map(c.x, c.y) and d[c.y * W + c.x] >= 0 and d[c.y * W + c.x] < best_d:
			best_d = d[c.y * W + c.x]
			best = c
	if best.x < 0:
		return {"ok": false, "path": [] as Array[Vector2i], "talk": ""}
	return {"ok": true, "path": path(from, best), "talk": id}


## What a tap on `cell` should do.
static func plan_tap(s: Dictionary, cell: Vector2i) -> Dictionary:
	var from := pos(s)
	var id := npc_at(cell.x, cell.y)
	if id != "":
		return path_to_npc(from, id)
	if not free_cell(cell.x, cell.y):
		return {"ok": false, "path": [] as Array[Vector2i], "talk": ""}
	if cell == from:
		return {"ok": true, "path": [] as Array[Vector2i], "talk": ""}
	var p := path(from, cell)
	return {"ok": not p.is_empty(), "path": p, "talk": ""}


# ---- moving and items -------------------------------------------------------------------------------

## True when the item is lying on the map now (its villager asked for it, and it was not picked up).
static func item_visible(s: Dictionary, id: String) -> bool:
	var it := item(id)
	if it.is_empty() or (s["have"] as Array).has(id):
		return false
	return int(s["q"].get(str(it["for"]), 0)) == 1


static func item_at(s: Dictionary, x: int, y: int) -> String:
	for it: Dictionary in items():
		if int(it["x"]) == x and int(it["y"]) == y and item_visible(s, str(it["id"])):
			return str(it["id"])
	return ""


## One step to an adjacent free cell. Returns ["pick:<item>"] events, or ["bad"] when the move is not allowed.
static func step_to(s: Dictionary, cell: Vector2i) -> Array:
	var from := pos(s)
	if absi(from.x - cell.x) + absi(from.y - cell.y) != 1 or not free_cell(cell.x, cell.y):
		return ["bad"]
	s["x"] = cell.x
	s["y"] = cell.y
	s["steps"] = int(s["steps"]) + 1
	var ev: Array = []
	var it := item_at(s, cell.x, cell.y)
	if it != "":
		(s["have"] as Array).append(it)
		ev.append("pick:" + it)
	return ev


## Keyboard / swipe move by (dx, dy). Returns {"ev": [...], "talk": npc id or "", "moved": bool}.
static func try_move(s: Dictionary, dx: int, dy: int) -> Dictionary:
	var t := pos(s) + Vector2i(dx, dy)
	var id := npc_at(t.x, t.y)
	if id != "":
		return {"ev": [], "talk": id, "moved": false}
	var ev := step_to(s, t)
	if ev.has("bad"):
		return {"ev": [], "talk": "", "moved": false}
	return {"ev": ev, "talk": "", "moved": true}


# ---- villagers and quests ---------------------------------------------------------------------------

static func needs_items(id: String) -> Array:
	var n := npc(id)
	return n.get("items", []) if not n.is_empty() else []


static func missing(s: Dictionary, id: String) -> Array:
	var out: Array = []
	for it in needs_items(id):
		if not (s["have"] as Array).has(str(it)):
			out.append(str(it))
	return out


static func quiz_of(id: String, quizzes: Array) -> Dictionary:
	var qid := str(npc(id).get("quiz", ""))
	for q: Dictionary in quizzes:
		if str(q.get("id", "")) == qid:
			return q
	return {}


## Talk to a villager. kind: offer (quest given), need (still looking), deliver (quest done), quiz (question), done.
static func talk(s: Dictionary, id: String) -> Dictionary:
	var n := npc(id)
	if n.is_empty():
		return {"kind": "none"}
	var st := int(s["q"][id])
	if st == 2:
		return {"kind": "done"}
	if str(n["type"]) == "quiz":
		s["q"][id] = 1
		return {"kind": "quiz"}
	if st == 0:
		s["q"][id] = 1
		return {"kind": "offer"}
	var miss := missing(s, id)
	if not miss.is_empty():
		return {"kind": "need", "missing": miss}
	for it in needs_items(id):
		(s["have"] as Array).erase(str(it))
	s["q"][id] = 2
	return {"kind": "deliver"}


## Quiz answer: true (and the piece is earned) when `choice` is the right one.
static func answer(s: Dictionary, id: String, choice: int, quiz: Dictionary) -> bool:
	if quiz.is_empty() or int(s["q"].get(id, 0)) == 2:
		return false
	if choice == int(quiz["answer"]):
		s["q"][id] = 2
		return true
	s["wrong"] = int(s["wrong"]) + 1
	return false


static func pieces(s: Dictionary) -> int:
	var c := 0
	for id: String in s["q"]:
		if int(s["q"][id]) == 2:
			c += 1
	return c


static func finished(s: Dictionary) -> bool:
	return pieces(s) >= npcs().size()


static func stars(s: Dictionary) -> int:
	if not finished(s):
		return 0
	var w := int(s["wrong"])
	if w <= 1 and int(s["steps"]) <= par():
		return 3
	if w <= 3:
		return 2
	return 1


## "!" marker: the villager has something to say now (new quest, quiz, or the items are in hand).
static func has_mark(s: Dictionary, id: String) -> bool:
	var st := int(s["q"][id])
	if st == 2:
		return false
	if st == 0 or str(npc(id)["type"]) == "quiz":
		return true
	return missing(s, id).is_empty()


## The next thing to do: {"kind": "npc"|"item"|"", "id", "cell": Vector2i, "dist"}. Used by the easy hint and the bot.
static func next_goal(s: Dictionary) -> Dictionary:
	var d := dist_map(pos(s))
	var best := {"kind": "", "id": "", "cell": Vector2i(-1, -1), "dist": 1 << 20}
	for n: Dictionary in npcs():
		var id := str(n["id"])
		if not has_mark(s, id):
			continue
		var t := Vector2i(int(n["x"]), int(n["y"]))
		var dd := 1 << 20
		if absi(pos(s).x - t.x) + absi(pos(s).y - t.y) == 1:
			dd = 0
		else:
			for dir in DIRS:
				var c := t + dir
				if in_map(c.x, c.y) and d[c.y * W + c.x] >= 0:
					dd = mini(dd, d[c.y * W + c.x])
		if dd < int(best["dist"]):
			best = {"kind": "npc", "id": id, "cell": t, "dist": dd}
	for it: Dictionary in items():
		var iid := str(it["id"])
		if not item_visible(s, iid):
			continue
		var c2 := Vector2i(int(it["x"]), int(it["y"]))
		var dd2: int = d[c2.y * W + c2.x]
		if dd2 >= 0 and dd2 < int(best["dist"]):
			best = {"kind": "item", "id": iid, "cell": c2, "dist": dd2}
	return best


## Where to walk to for a goal (the cell itself for items, a free neighbour for villagers).
static func goal_path(s: Dictionary, goal: Dictionary) -> Array[Vector2i]:
	if str(goal.get("kind", "")) == "item":
		return path(pos(s), goal["cell"])
	if str(goal.get("kind", "")) == "npc":
		return path_to_npc(pos(s), str(goal["id"]))["path"]
	var none: Array[Vector2i] = []
	return none


## Bot: walks to the nearest goal and handles it. `wrong_first` answers the first quiz wrongly once.
## Returns false when nothing is left to do or it is stuck.
static func bot_step(s: Dictionary, quizzes: Array, rng: RandomNumberGenerator, p_wrong: float = 0.0) -> bool:
	if finished(s):
		return false
	var g := next_goal(s)
	if str(g["kind"]) == "":
		return false
	if str(g["kind"]) == "npc":
		var pl := path_to_npc(pos(s), str(g["id"]))
		if not bool(pl["ok"]):
			return false
		for c: Vector2i in pl["path"]:
			step_to(s, c)
		var res := talk(s, str(g["id"]))
		if str(res["kind"]) == "quiz":
			var q := quiz_of(str(g["id"]), quizzes)
			if q.is_empty():
				return false
			while true:
				var ch := int(q["answer"])
				if rng.randf() < p_wrong:
					ch = (int(q["answer"]) + 1 + rng.randi() % 3) % (q["choices"] as Array).size()
				if answer(s, str(g["id"]), ch, q):
					break
		return true
	var p := path(pos(s), g["cell"])
	if p.is_empty() and pos(s) != g["cell"]:
		return false
	for c: Vector2i in p:
		step_to(s, c)
	return true
