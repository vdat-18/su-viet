extends RefCounted
## Keeps a slow machine at a steady frame rate before anybody is asked about light mode. view3d.gd feeds it the length of
## every frame of the fight and how much of it the scripts took. Every two seconds it may go down one step: no edge
## smoothing, then fewer 3D pixels, then fewer still. The HUD, the words and the warnings keep their sharpness, and no
## prop disappears. Where the scripts take the time, pixels are left alone and only drops and rain get fewer.
## A scaled picture needs other shader programs, and making them holds the game for seconds: so a fight that began at full
## resolution keeps it, and the next one begins scaled, behind its cover. A step is never taken back (no flicker).

const SCALE: Array[float] = [1.0, 1.0, 0.85, 0.72, 0.6]   # of the resolution, each way; from step 1 on without smoothing
const WINDOW := 2.0          # seconds
const SETTLE := 1.0          # after the start and after a step
const SLOW := 1.0 / 50.0     # a mean frame longer than this asks for a step
const RULES := 0.6           # the scripts take more than this part of the frame: fewer pixels would not help
const ODD := 1.0             # a longer frame is a tab that was away, not a slow machine

static var _next := 0        # the step the next battle begins with (this session only)
static var _next_lean := false

var step := 0
var lean := false            # half the drops, a third of the rain
var done := false            # nothing left to try: now the card about light mode may come
var scaled := false          # the picture was scaled from the start: any resolution is ready
var _sum := 0.0
var _busy := 0.0
var _n := 0
var _long := 0               # frames longer than SLOW: one hitch in a fast second is no reason
var _rest := SETTLE


func begin() -> void:
	step = _next
	lean = _next_lean


## One frame of the fight, in seconds. True when something changed and view3d must look again.
func feed(dt: float, busy: float) -> bool:
	if dt > ODD or dt <= 0.0:
		return false
	if _rest > 0.0:
		_rest -= dt
		return false
	_sum += dt
	_busy += busy
	_n += 1
	_long += int(dt > SLOW)
	if _sum < WINDOW:
		return false
	var slow := _sum / _n > SLOW and _long * 2 > _n
	var rules := _busy > _sum * RULES
	_sum = 0.0
	_busy = 0.0
	_n = 0
	_long = 0
	return slow and not done and _ease(rules)


func _ease(rules: bool) -> bool:
	_rest = SETTLE
	var last := step == SCALE.size() - 1
	if rules or last or (SCALE[step + 1] < 1.0 and not scaled):
		done = true
		_next = step if rules or last else step + 1
		_next_lean = true
		if lean:
			return false
		lean = true
		return true
	step += 1
	_next = step
	return true
