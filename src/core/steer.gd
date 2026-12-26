extends RefCounted
## How the hero answers the controls: which way the keys point, how fast the speed follows, how corners are rounded.
## One object per player (it remembers which of two opposite keys came last). Used by run.gd, coop.gd and first_tide.gd.

const FULL := 0.055        # seconds from standing to full speed on foot
const FULL_BOAT := 0.065   # a boat has a hint of weight
const STOP := 0.05
const STOP_BOAT := 0.09
const SPILL := 2600.0      # speed above the walking pace (after a dash) runs out this fast
const SLIP_ANGLE := deg_to_rad(85.0)
const SLIP_LOOK := 30.0
const SLIP_PACE := 0.8

var _names: Array[StringName] = []   # left, right, up, down
var _was := [false, false, false, false]
var _late := [0, 2]                  # per axis: the direction pressed last
var _side := 1.0                     # the way round an obstacle taken last


func _init(left: StringName = &"move_left", right: StringName = &"move_right", up: StringName = &"move_up", down: StringName = &"move_down") -> void:
	_names = [left, right, up, down]


## Direction of the keys or the stick, at most 1 long. Of two opposite keys the one pressed last wins.
func read() -> Vector2:
	var s := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		s[i] = Input.get_action_strength(_names[i])
		var on: bool = s[i] > 0.0
		if on and not _was[i]:
			_late[i >> 1] = i
		_was[i] = on
	var clash := false
	for a in 2:
		if s[a * 2] > 0.0 and s[a * 2 + 1] > 0.0:
			clash = true
			s[a * 2 + 1 if _late[a] == a * 2 else a * 2] = 0.0
	if not clash:
		return Input.get_vector(_names[0], _names[1], _names[2], _names[3])   # round dead zone for a stick
	return Vector2(s[1] - s[0], s[3] - s[2]).limit_length(1.0)


## The speed after one step. `want` = direction (0-1 long) times the pace here, `pace` = full walking speed.
static func velocity(vel: Vector2, want: Vector2, pace: float, boat: bool, delta: float) -> Vector2:
	if want == Vector2.ZERO:
		var fast := vel.length() > pace + 1.0   # out of a dash: glide out of it, then stop
		return vel.move_toward(want, (SPILL * 1.3 if fast else pace / (STOP_BOAT if boat else STOP)) * delta)
	var full := FULL_BOAT if boat else FULL
	var along := vel.dot(want.normalized())
	if along < 0.0:   # turning back: what still runs the other way is dropped (a boat keeps some of it)
		vel -= want.normalized() * along * (0.7 if boat else 1.0)
	elif along > want.length() + 1.0:   # out of a dash: bleed the extra speed, but turn at once
		var on := want.normalized()
		return on * maxf(want.length(), along - SPILL * delta) + (vel - on * along).move_toward(Vector2.ZERO, pace / full * delta)
	return vel.move_toward(want, pace / full * delta)


## A step that ended against an obstacle: when `want` runs nearly straight into it and the way round is close, slip
## round it instead of standing there. Returns the new position. `at` = where the step left the hero.
func slip(terrain: Object, from: Vector2, at: Vector2, want: Vector2, r: float, delta: float) -> Vector2:
	var pace := want.length()
	if pace < 1.0:
		return at
	var dir := want / pace
	var went := at - from
	if went.dot(dir) > pace * delta * 0.5:
		return at
	var across := went.dot(dir.orthogonal())
	if absf(across) > pace * delta * 0.05:
		_side = signf(across)
	for s: float in [_side, -_side]:
		# orthogonal() turns the other way than a positive angle does
		var way := dir.rotated(-SLIP_ANGLE * s)
		var probe := from + way * SLIP_LOOK
		if (terrain.push_out(probe, r) as Vector2).distance_squared_to(probe) < 0.01:
			_side = s
			return terrain.push_out(from + way * pace * SLIP_PACE * delta, r)
	return at
