extends RefCounted
## Pure rules of the "Trống đồng" call-and-response game. Preload this file; it has no class_name.
## A pattern is an Array of pad indexes 0..PADS-1.

const PADS := 4
const START_LEN := 2
const MAX_LEN := 10   # longer than this stops being fun for young players
const MAX_RUN := 2    # never the same pad more than twice in a row

const MORE := "more"    # correct so far, keep going
const DONE := "done"    # whole pattern repeated
const WRONG := "wrong"


static func length_for(level: int) -> int:
	return clampi(START_LEN + level - 1, START_LEN, MAX_LEN)


## Pattern for a level. Simon-like: `prev` is kept as the start and new beats are added at the end.
## Once the length cap is reached a fresh pattern is made, so later levels still change.
static func make_pattern(level: int, rng: RandomNumberGenerator, prev: Array = []) -> Array:
	var n := length_for(level)
	var out: Array = prev.duplicate() if prev.size() < n else []
	while out.size() < n:
		var p := rng.randi_range(0, PADS - 1)
		var s := out.size()
		if s >= MAX_RUN and out[s - 1] == p and out[s - 2] == p:
			p = (p + 1 + rng.randi_range(0, PADS - 2)) % PADS
		out.append(p)
	return out


## Judge everything the player has tapped so far.
static func judge(pattern: Array, input: Array) -> String:
	if input.size() > pattern.size():
		return WRONG
	for i in input.size():
		if int(input[i]) != int(pattern[i]):
			return WRONG
	return DONE if input.size() == pattern.size() and not pattern.is_empty() else MORE
