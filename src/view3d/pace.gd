extends RefCounted
## Keeps a slow machine at a steady frame rate before anybody is asked about light mode. view3d.gd feeds it the length of
## every frame of the fight. Over windows of two seconds it goes down one step at a time: fewer 3D pixels, then no edge
## smoothing too, then fewer still. The HUD, the words and the warnings keep their sharpness, and no prop disappears.
## A step that brings nothing is taken back: then the drawing is not what takes the time, and drops and rain get fewer instead.
## It never goes up again inside a battle (no flicker between two looks); the next one begins one step better.

const SCALE: Array[float] = [1.0, 0.85, 0.72, 0.6]   # of the resolution, each way
const WINDOW := 2.0          # seconds
const SETTLE := 1.0          # after the start and after a step: the browser makes new buffers
const SLOW := 1.0 / 50.0     # a mean frame longer than this asks for a step
const GAIN := 0.93           # a step must bring the mean frame below this part of what it was
const ODD := 1.0             # a longer frame is a tab that was away, not a slow machine

static var _last := 0        # the step the last battle ended with (this session only)
static var _last_lean := false

var step := 0
var lean := false            # half the drops, a third of the rain
var done := false            # nothing left to try: now the card about light mode may come
var _before := 0.0           # the mean frame before the last step; 0 = none on trial
var _sum := 0.0
var _n := 0
var _long := 0               # frames longer than SLOW: one hitch in a fast second is no reason
var _rest := SETTLE


func begin() -> void:
	step = maxi(0, _last - 1)
	lean = _last_lean and _last > 0


## One frame of the fight, in seconds. True when something changed and view3d must look again.
func feed(dt: float) -> bool:
	if dt > ODD or dt <= 0.0:
		return false
	if _rest > 0.0:
		_rest -= dt
		return false
	_sum += dt
	_n += 1
	_long += int(dt > SLOW)
	if _sum < WINDOW:
		return false
	var mean := _sum / _n if _long * 2 > _n else 0.001
	_sum = 0.0
	_n = 0
	_long = 0
	return _judge(mean)


func _judge(mean: float) -> bool:
	var tried := _before > 0.0
	var was := _before
	_before = 0.0
	if tried and mean > was * GAIN:   # fewer pixels did not help
		step -= 1
		lean = true
		done = true
		return _changed()
	if mean <= SLOW or done:
		return false
	if step == SCALE.size() - 1:
		done = true
		if lean:
			return false
		lean = true
		return _changed()
	step += 1
	_before = mean
	return _changed()


func _changed() -> bool:
	_rest = SETTLE
	_last = step
	_last_lean = lean
	return true
