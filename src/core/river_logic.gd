extends RefCounted
## Rules of "Chèo thuyền qua dòng sử" (river.gd). No nodes, no autoloads, no allocation in step().
## Distances: u = 0 is the boat, u = 1 is the right end of the river. Phases alternate:
## ROCKS (rows of rocks), CLEAR (let them pass), GATE (one question), AFTER (read the answer).

const LANES := 3
const RUN_TIME := 72.0        # no new gate after this; a run ends within MAX_TIME
const MAX_TIME := 90.0
const FIRST_ROCKS := 5.0
const ROCKS_TIME := 6.5
const AFTER_TIME := 3.2
const ROW_GAP := 1.15         # seconds between rows: always time to change two lanes
const ROCK_SPEED := 0.40      # u per second
const SPAWN_U := 1.08
const HIT_U := 0.06
const POOL := 10
const SAFE_TIME := 1.2        # after a bump nothing else can bump
const GATE_MIN := 8.0         # seconds a gate takes to arrive (reading time)
const GATE_MAX := 12.0
const GATE_POINTS := 10
const ROCK_POINTS := 1
const MAX_Q := 95             # characters; longer questions are too slow to read on the water
const MAX_CHOICE := 40

enum Phase { ROCKS, CLEAR, GATE, AFTER, DONE }
## Bit flags returned by step().
const EV_HIT := 1
const EV_DODGE := 2
const EV_GATE := 4            # a gate appeared: call open_gate()
const EV_RIGHT := 8
const EV_WRONG := 16
const EV_ROCKS := 32          # the answer card can go away
const EV_END := 64

var rng := RandomNumberGenerator.new()
var phase := Phase.ROCKS
var time := 0.0
var lane := 1
var score := 0
var right := 0
var gates := 0
var bumps := 0
var safe := 0.0
var rock_u := PackedFloat32Array()
var rock_lane := PackedInt32Array()   # -1 = free slot
var gate_u := 1.0
var gate_answer := 0                  # lane of the right answer
var _gate_time := GATE_MIN
var _left := FIRST_ROCKS
var _row := 0.0
var _open := 1


func _init(seed_v: int = -1) -> void:
	if seed_v >= 0:
		rng.seed = seed_v
	else:
		rng.randomize()
	rock_u.resize(POOL)
	rock_lane.resize(POOL)
	rock_lane.fill(-1)


func move(dir: int) -> void:
	set_lane(lane + dir)


func set_lane(l: int) -> void:
	if phase != Phase.DONE:
		lane = clampi(l, 0, LANES - 1)


func rocks_left() -> int:
	return POOL - rock_lane.count(-1)


## Called after EV_GATE with the lane that holds the right answer and the length of the text to read.
func open_gate(answer_lane: int, chars: int) -> void:
	gate_answer = answer_lane
	_gate_time = clampf(6.0 + chars / 30.0, GATE_MIN, GATE_MAX)


func step(dt: float) -> int:
	if phase == Phase.DONE:
		return 0
	var ev := 0
	time += dt
	safe = maxf(0.0, safe - dt)
	for i in POOL:
		var l := rock_lane[i]
		if l < 0:
			continue
		var u := rock_u[i] - ROCK_SPEED * dt
		rock_u[i] = u
		if l == lane and absf(u) <= HIT_U and safe <= 0.0:
			rock_lane[i] = -1
			bumps += 1
			safe = SAFE_TIME
			ev |= EV_HIT
		elif u < -0.25:
			rock_lane[i] = -1
			score += ROCK_POINTS
			ev |= EV_DODGE
	match phase:
		Phase.ROCKS:
			_left -= dt
			_row -= dt
			if _left <= 0.0 or time >= RUN_TIME:
				phase = Phase.CLEAR
			elif _row <= 0.0:
				_row = ROW_GAP
				_spawn_row()
		Phase.CLEAR:
			if rocks_left() == 0:
				if time >= RUN_TIME:
					phase = Phase.DONE
					ev |= EV_END
				else:
					phase = Phase.GATE
					gate_u = 1.0
					_gate_time = GATE_MIN
					ev |= EV_GATE
		Phase.GATE:
			gate_u -= dt / _gate_time
			if gate_u <= 0.0:
				gate_u = 0.0
				gates += 1
				if lane == gate_answer:
					right += 1
					score += GATE_POINTS
					ev |= EV_RIGHT
				else:
					ev |= EV_WRONG
				phase = Phase.AFTER
				_left = AFTER_TIME
		Phase.AFTER:
			_left -= dt
			if _left <= 0.0:
				if time >= RUN_TIME:
					phase = Phase.DONE
					ev |= EV_END
				else:
					phase = Phase.ROCKS
					_left = ROCKS_TIME
					_row = 0.0
					ev |= EV_ROCKS
	return ev


## One or (later) two rocks; the open lane moves at most one step from the previous row.
func _spawn_row() -> void:
	_open = clampi(_open + rng.randi_range(-1, 1), 0, LANES - 1)
	var first := (_open + 1 + rng.randi_range(0, 1)) % LANES
	_spawn(first)
	if time > 25.0 and rng.randf() < 0.4:
		_spawn(LANES - _open - first)  # the third lane


func _spawn(l: int) -> void:
	var i := rock_lane.find(-1)
	if i >= 0:
		rock_lane[i] = l
		rock_u[i] = SPAWN_U


# ---------------------------------------------------------------- questions

## Short enough to read, and no "all of the above" answers (only three of the four are shown).
static func usable(q: Dictionary) -> bool:
	var choices: Array = q.get("choices", [])
	var a := int(q.get("answer", -1))
	if choices.size() < LANES or a < 0 or a >= choices.size():
		return false
	for lang: String in ["vi", "en"]:
		if str(q["q"].get(lang, "")).length() > MAX_Q:
			return false
		for c: Dictionary in choices:
			var s := str(c.get(lang, ""))
			if s.length() > MAX_CHOICE or s.begins_with("Cả ") or s.begins_with("Tất cả") \
					or s.begins_with("All ") or s.begins_with("Both "):
				return false
	return true


## Usable questions in asking order: shuffled ones from reached lessons first, then the other lessons
## from the earliest on. `reached` is {episode id: true}.
static func question_order(quiz: Array, reached: Dictionary, r: RandomNumberGenerator) -> Array:
	var mine: Array = []
	var rest: Array = []
	var by_ep := {}
	for q: Dictionary in quiz:
		if not usable(q):
			continue
		var ep := str(q.get("episode", ""))
		if reached.has(ep):
			mine.append(q)
		else:
			if not by_ep.has(ep):
				by_ep[ep] = []
			by_ep[ep].append(q)
	_shuffle(mine, r)
	for ep: String in by_ep:
		_shuffle(by_ep[ep], r)
		rest.append_array(by_ep[ep])
	return mine + rest


## Three answers for the three lanes: {"choices": [{vi,en} x3], "answer": lane}.
static func gate_choices(q: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var choices: Array = q["choices"]
	var correct: Variant = choices[int(q["answer"])]
	var wrong := choices.duplicate()
	wrong.remove_at(int(q["answer"]))
	_shuffle(wrong, r)
	var out := wrong.slice(0, LANES - 1)
	var at := r.randi_range(0, LANES - 1)
	out.insert(at, correct)
	return {"choices": out, "answer": at}


static func _shuffle(a: Array, r: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t
