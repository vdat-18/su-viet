extends RefCounted
## Wait for a state instead of sleeping a fixed time: polls once a frame until `cond` is true.
## The limit is wall-clock time, so a loaded machine only makes a test slower, not wrong.
## Returns false on timeout (the assertion that follows then reports what is missing).


static func until(tree: SceneTree, cond: Callable, limit_sec := 20.0) -> bool:
	var end := Time.get_ticks_msec() + int(limit_sec * 1000.0)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await tree.process_frame
	return true
