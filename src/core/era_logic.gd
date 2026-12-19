extends RefCounted
## "Chay qua cac thoi dai" (era runner) core. Pure and deterministic given the seed: no nodes, no Save, no autoloads.
##   const ER := preload("res://src/core/era_logic.gd")
##   var s := ER.new_game(Data.quiz, false, false, 1234)   # quiz bank, easy, short, seed
##   ER.jump(s) / ER.press_down(s) / ER.hold_duck(s)         # input
##   ER.step(s)                                              # one logic tick (the screen calls it 30 times a second)
## Data: src/data/era_runner.json (6 eras, AI draft). The gate questions come from the episode quizzes (read only).
##
## Rules:
##  - The runner moves right by itself (speed = SPEED_BASE + 0.4 * era units per tick; easy x0.8).
##  - RUN phase: jump over low obstacles (height 34), duck under high ones (bottom 48), pick up coins and scrolls.
##    A hit costs 1 heart and gives a short grace time. 0 hearts = the run is over.
##  - APPROACH phase (last APPROACH units before the gate): no obstacles; jump = lane up, down = lane down
##    (3 lanes, middle at the start). At the gate the lane is the answer: right = bonus, wrong = lose 1 heart.
##  - Win = every gate of the chosen eras passed with hearts left. Stars: 3 = all hearts kept, 2 = lost one, 1 = otherwise won.
## Save keys (used by the screen): erun_best {"<n|e>_<f|s>": score}, erun_stars {same keys: 0-3}, erun_easy (bool), erun_short (bool).

const PATH := "res://src/data/era_runner.json"
const HZ := 30
const HEARTS := 3
const SPEED_BASE := 8.0
const SPEED_STEP := 0.4
const EASY_FACTOR := 0.8
const RUN_LEN := 14000.0     ## units of obstacle course per era
const APPROACH := 1600.0     ## units of quiet road before the gate (the gate question is read here)
const VIEW := 900.0          ## how far ahead things are drawn
const GRAV := 1
const JUMP_V := 11
const STAND_H := 60
const DUCK_H := 24
const DUCK_TICKS := 14
const BUFFER := 4
const PW := 10               ## half width of the runner
const LOW_H := 34
const LOW_HW := 20
const HIGH_BOTTOM := 48
const HIGH_TOP := 120
const HIGH_HW := 22
const COIN_R := 12
const GRACE := 45
const GAP_MIN := 340
const GAP_MIN_EASY := 420
const PTS_COIN := 10
const PTS_SCROLL := 50
const PTS_GATE := 300
const PTS_FINISH := 500
const PTS_HEART := 100
const SHORT_ERAS := [0, 2, 5]
## Entry kinds
const K_LOW := 0
const K_HIGH := 1
const K_COIN := 2
const K_SCROLL := 3
const MAX_Q_LEN := 150
const MAX_C_LEN := 44

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cache = d if d is Dictionary else {}
	return _cache


static func eras() -> Array:
	return data().get("eras", [])


static func era_count() -> int:
	return eras().size()


static func facts(era: int) -> Array:
	var l: Array = eras()
	return (l[era].get("facts", []) if era >= 0 and era < l.size() else [])


## Era indices of a run.
static func order(short: bool) -> Array:
	if short:
		return SHORT_ERAS.duplicate()
	var o: Array = []
	for i in era_count():
		o.append(i)
	return o


static func speed_of(era: int, easy: bool) -> float:
	return (SPEED_BASE + SPEED_STEP * era) * (EASY_FACTOR if easy else 1.0)


static func gate_x() -> float:
	return RUN_LEN + APPROACH


# ---- questions --------------------------------------------------------------------------------------

static func _usable(q: Dictionary) -> bool:
	var ch: Variant = q.get("choices", [])
	if not (ch is Array) or (ch as Array).size() < 3:
		return false
	var qd: Variant = q.get("q", {})
	if not (qd is Dictionary):
		return false
	var vi := str((qd as Dictionary).get("vi", ""))
	if vi == "" or vi.length() > MAX_Q_LEN or str((qd as Dictionary).get("en", "")) == "":
		return false
	if vi.contains("tiếng Anh") or vi.contains("tiếng Việt"):
		return false   # vocabulary questions are not history
	var ans := int(q.get("answer", -1))
	if ans < 0 or ans >= (ch as Array).size():
		return false
	for c in ch:
		if not (c is Dictionary) or str(c.get("vi", "")) == "" or str(c.get("en", "")) == "":
			return false
		if str(c.get("vi", "")).length() > MAX_C_LEN or str(c.get("en", "")).length() > MAX_C_LEN:
			return false
	return true


## Usable gate questions of one era (history questions with >= 3 short choices, from that era's episodes).
static func pool(quiz: Array, era: int) -> Array:
	var eps: Array = eras()[era].get("eps", [])
	var out: Array = []
	for q: Dictionary in quiz:
		if eps.has(str(q.get("episode", q.get("topic", "")))) and _usable(q):
			out.append(q)
	return out


## One gate: the question and 3 choice indices (the right one + 2 wrong), shuffled. `lane` = the right lane.
static func make_gate(q: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var n := (q["choices"] as Array).size()
	var ans := int(q["answer"])
	var wrong: Array = []
	for i in n:
		if i != ans:
			wrong.append(i)
	for i in range(wrong.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = wrong[i]
		wrong[i] = wrong[j]
		wrong[j] = t
	var opts: Array = [ans, wrong[0], wrong[1]]
	for i in range(2, 0, -1):
		var j := rng.randi_range(0, i)
		var t2: Variant = opts[i]
		opts[i] = opts[j]
		opts[j] = t2
	return {"q": q, "opts": opts, "lane": opts.find(ans)}


# ---- course generation ---------------------------------------------------------------------------------

## Fills s["ex"], s["et"], s["ey"] (sorted by x) for the current era.
static func _gen(s: Dictionary) -> void:
	var rng: RandomNumberGenerator = s["rng"]
	var era := int(s["era"])
	var easy := bool(s["easy"])
	var items: Array = []   # [x, kind, y]
	var cur := 900.0
	var gap_min := GAP_MIN_EASY if easy else GAP_MIN
	var extra := maxi(120, 360 - 40 * era)
	var scrolls_left := 4
	while cur < RUN_LEN - 200.0:
		cur += gap_min + rng.randi_range(0, extra)
		var r := rng.randi_range(0, 99)
		var cx := int(cur)
		if r < 34:
			items.append([cx, K_LOW, 0])
			items.append([cx - 44, K_COIN, 60])
			items.append([cx, K_COIN, 78])
			items.append([cx + 44, K_COIN, 60])
		elif r < 62:
			items.append([cx, K_HIGH, 0])
			items.append([cx - 44, K_COIN, 0])
			items.append([cx, K_COIN, 0])
			items.append([cx + 44, K_COIN, 0])
		elif r < 82:
			var n := 4 if easy else 3
			for k in n:
				items.append([cx + (k - n / 2) * 48, K_COIN, 0])
		else:
			if scrolls_left > 0 and rng.randi_range(0, 1) == 0:
				items.append([cx, K_SCROLL, 90])
				scrolls_left -= 1
			else:
				items.append([cx, K_COIN, 78])
				items.append([cx + 48, K_COIN, 78])
		cur += 60.0
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var ex := PackedInt32Array()
	var et := PackedInt32Array()
	var ey := PackedInt32Array()
	for it: Array in items:
		ex.append(int(it[0]))
		et.append(int(it[1]))
		ey.append(int(it[2]))
	s["ex"] = ex
	s["et"] = et
	s["ey"] = ey
	var taken: Array = []
	taken.resize(ex.size())
	taken.fill(0)
	s["taken"] = taken
	s["ptr"] = 0


static func new_game(quiz: Array, easy: bool = false, short: bool = false, seed_value: int = 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ord := order(short)
	var s := {
		"easy": easy, "short": short, "order": ord, "pos": 0, "era": int(ord[0]), "seed": seed_value, "rng": rng,
		"x": 0.0, "y": 0, "vy": 0, "duck": 0, "jbuf": 0, "lane": 1, "phase": "run", "inv": 0,
		"hearts": HEARTS, "hearts_lost": 0, "coins": 0, "scrolls": 0, "gates_ok": 0, "gates_total": ord.size(), "gates_done": 0,
		"dist": 0.0, "bonus": 0, "t": 0, "hits": 0, "events": [], "finished": false, "won": false, "why": "",
		"quiz": quiz, "gate": {}, "wrong": [], "last_ok": true, "banner_t": 0,
	}
	_start_era(s)
	return s


static func _start_era(s: Dictionary) -> void:
	s["x"] = 0.0
	s["phase"] = "run"
	s["lane"] = 1
	s["y"] = 0
	s["vy"] = 0
	s["duck"] = 0
	s["spd"] = speed_of(int(s["era"]), bool(s["easy"]))
	var p := pool(s["quiz"], int(s["era"]))
	if p.is_empty():
		s["gate"] = {}
	else:
		s["gate"] = make_gate(p[(s["rng"] as RandomNumberGenerator).randi_range(0, p.size() - 1)], s["rng"])
	_gen(s)
	s["banner_t"] = 90


# ---- input -----------------------------------------------------------------------------------------

static func jump(s: Dictionary) -> void:
	if bool(s["finished"]):
		return
	if s["phase"] == "approach":
		s["lane"] = maxi(0, int(s["lane"]) - 1)
		return
	if int(s["y"]) == 0:
		s["duck"] = 0
		s["vy"] = JUMP_V
		s["y"] = 0
	else:
		s["jbuf"] = BUFFER


static func press_down(s: Dictionary) -> void:
	if bool(s["finished"]):
		return
	if s["phase"] == "approach":
		s["lane"] = mini(2, int(s["lane"]) + 1)
		return
	if int(s["y"]) == 0:
		s["duck"] = DUCK_TICKS


## Held duck key (run phase only; the lane does not move while held).
static func hold_duck(s: Dictionary) -> void:
	if s["phase"] == "run" and int(s["y"]) == 0 and not bool(s["finished"]):
		s["duck"] = maxi(int(s["duck"]), 2)


static func lane_to(s: Dictionary, lane: int) -> void:
	if s["phase"] == "approach":
		s["lane"] = clampi(lane, 0, 2)


static func height(s: Dictionary) -> int:
	return DUCK_H if (int(s["duck"]) > 0 and int(s["y"]) == 0) else STAND_H


# ---- step ------------------------------------------------------------------------------------------

static func _hit_box(kind: int, easy: bool) -> Array:
	## [half width incl. runner, bottom, top]; easy shrinks the boxes a little.
	var sh := 4 if easy else 0
	if kind == K_LOW:
		return [LOW_HW + PW - sh, 0, LOW_H - (4 if easy else 0)]
	if kind == K_HIGH:
		return [HIGH_HW + PW - sh, HIGH_BOTTOM + (4 if easy else 0), HIGH_TOP]
	return [COIN_R + PW, 0, 0]


## One tick. Returns the events: "hit", "coin", "scroll", "gate_ok", "gate_bad", "era", "approach", "win", "lose".
static func step(s: Dictionary) -> Array:
	var ev: Array = []
	s["events"] = ev
	if bool(s["finished"]):
		return ev
	s["t"] = int(s["t"]) + 1
	if int(s["banner_t"]) > 0:
		s["banner_t"] = int(s["banner_t"]) - 1
	if int(s["inv"]) > 0:
		s["inv"] = int(s["inv"]) - 1
	# vertical motion
	if int(s["y"]) > 0 or int(s["vy"]) > 0:
		s["y"] = int(s["y"]) + int(s["vy"])
		s["vy"] = int(s["vy"]) - GRAV
		if int(s["y"]) <= 0:
			s["y"] = 0
			s["vy"] = 0
			if int(s["jbuf"]) > 0:
				s["jbuf"] = 0
				jump(s)
	if int(s["jbuf"]) > 0:
		s["jbuf"] = int(s["jbuf"]) - 1
	if int(s["duck"]) > 0:
		s["duck"] = int(s["duck"]) - 1
	var spd: float = s["spd"]
	s["x"] = float(s["x"]) + spd
	s["dist"] = float(s["dist"]) + spd
	var x: float = s["x"]
	if s["phase"] == "run":
		if x >= RUN_LEN:
			s["phase"] = "approach"
			s["lane"] = 1
			s["y"] = 0
			s["vy"] = 0
			s["duck"] = 0
			s["jbuf"] = 0
			ev.append("approach")
		else:
			_collide(s, ev)
	if s["phase"] == "approach" and x >= gate_x():
		_gate(s, ev)
	return ev


static func _collide(s: Dictionary, ev: Array) -> void:
	var ex: PackedInt32Array = s["ex"]
	var et: PackedInt32Array = s["et"]
	var ey: PackedInt32Array = s["ey"]
	var taken: Array = s["taken"]
	var x: float = s["x"]
	var ptr := int(s["ptr"])
	while ptr < ex.size() and float(ex[ptr]) < x - 90.0:
		ptr += 1
	s["ptr"] = ptr
	var y := int(s["y"])
	var ph := height(s)
	var easy := bool(s["easy"])
	var i := ptr
	while i < ex.size() and float(ex[i]) - x < 90.0:
		if taken[i] == 0:
			var k := et[i]
			var dx := absf(float(ex[i]) - x)
			var bx: Array = _hit_box(k, easy)
			if dx < float(bx[0]):
				if k == K_COIN or k == K_SCROLL:
					var cy := int(ey[i])
					if y + ph >= cy - COIN_R and y <= cy + COIN_R:
						taken[i] = 1
						if k == K_COIN:
							s["coins"] = int(s["coins"]) + 1
							ev.append("coin")
						else:
							s["scrolls"] = int(s["scrolls"]) + 1
							ev.append("scroll")
				elif y + ph > int(bx[1]) and y < int(bx[2]):
					taken[i] = 1
					if int(s["inv"]) == 0:
						_lose_heart(s, ev, "hit")
		i += 1


static func _lose_heart(s: Dictionary, ev: Array, what: String) -> void:
	s["hearts"] = int(s["hearts"]) - 1
	s["hearts_lost"] = int(s["hearts_lost"]) + 1
	s["inv"] = GRACE
	ev.append(what)
	if int(s["hearts"]) <= 0:
		s["finished"] = true
		s["won"] = false
		s["why"] = "hearts"
		ev.append("lose")


static func _gate(s: Dictionary, ev: Array) -> void:
	var g: Dictionary = s["gate"]
	s["gates_done"] = int(s["gates_done"]) + 1
	var ok := true
	if not g.is_empty():
		ok = int(s["lane"]) == int(g["lane"])
	s["last_ok"] = ok
	if ok:
		s["gates_ok"] = int(s["gates_ok"]) + 1
		s["bonus"] = int(s["bonus"]) + PTS_GATE
		ev.append("gate_ok")
	else:
		(s["wrong"] as Array).append(g["q"])
		ev.append("gate_bad")
		_lose_heart(s, ev, "hit_gate")
		if bool(s["finished"]):
			return
	s["pos"] = int(s["pos"]) + 1
	var ord: Array = s["order"]
	if int(s["pos"]) >= ord.size():
		s["finished"] = true
		s["won"] = true
		s["bonus"] = int(s["bonus"]) + PTS_FINISH + int(s["hearts"]) * PTS_HEART
		ev.append("win")
		return
	s["era"] = int(ord[int(s["pos"])])
	_start_era(s)
	ev.append("era")


# ---- score, stars --------------------------------------------------------------------------------------

static func score(s: Dictionary) -> int:
	return int(float(s["dist"]) / 10.0) + int(s["coins"]) * PTS_COIN + int(s["scrolls"]) * PTS_SCROLL + int(s["bonus"])


static func stars(s: Dictionary) -> int:
	if not bool(s["won"]):
		return 0
	var lost := int(s["hearts_lost"])
	return 3 if lost == 0 else (2 if lost == 1 else 1)


## Save key part: "n_f" (normal, full), "e_s" (easy, short) ...
static func key(s: Dictionary) -> String:
	return ("e_" if bool(s["easy"]) else "n_") + ("s" if bool(s["short"]) else "f")


## Rough length of a whole run in seconds (for the home screen).
static func seconds(short: bool, easy: bool) -> int:
	var t := 0.0
	for e in order(short):
		t += gate_x() / speed_of(int(e), easy) / HZ
	return int(round(t))


# ---- bots (tests use these) ----------------------------------------------------------------------------

## `skill` 0..1: chance per decision of acting right (1 = perfect). `answer`: chance of picking the right lane.
static func bot_act(s: Dictionary, rng: RandomNumberGenerator, kind: String, skill: float = 1.0, answer: float = 1.0) -> void:
	if s["phase"] == "approach":
		var g: Dictionary = s["gate"]
		if not s.has("bot_for") or int(s["bot_for"]) != int(s["pos"]):
			s["bot_for"] = int(s["pos"])
			var right := int(g["lane"]) if not g.is_empty() else 1
			s["bot_target"] = right if rng.randf() < answer else rng.randi_range(0, 2)
		if int(s["lane"]) > int(s["bot_target"]):
			jump(s)
		elif int(s["lane"]) < int(s["bot_target"]):
			press_down(s)
		return
	if kind == "random":
		var r := rng.randi_range(0, 29)
		if r == 0:
			jump(s)
		elif r == 1:
			press_down(s)
		return
	# perfect-ish: look at the next obstacle
	var ex: PackedInt32Array = s["ex"]
	var et: PackedInt32Array = s["et"]
	var x: float = s["x"]
	var spd: float = s["spd"]
	for i in range(int(s["ptr"]), ex.size()):
		var dx := float(ex[i]) - x
		if dx > 14.0 * spd:
			break
		if dx < -44.0 or int(s["taken"][i]) != 0 or int(et[i]) > K_HIGH:
			continue
		if dx < -20.0 and int(et[i]) == K_LOW:
			continue
		if rng.randf() > skill and kind == "sloppy":
			return
		if int(et[i]) == K_LOW and dx <= 11.0 * spd and int(s["y"]) == 0 and int(s["vy"]) == 0:
			jump(s)
		elif int(et[i]) == K_HIGH and dx <= 6.0 * spd + 40.0:
			hold_duck(s)
		return


static func play_bot(quiz: Array, easy: bool, short: bool, seed_value: int, kind: String, skill: float = 1.0, answer: float = 1.0) -> Dictionary:
	var s := new_game(quiz, easy, short, seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7 + 3
	var guard := 0
	while not bool(s["finished"]) and guard < 40000:
		bot_act(s, rng, kind, skill, answer)
		step(s)
		guard += 1
	s["ticks_played"] = guard
	return s
