extends SceneTree
## Frame-time budget: times enemy update, army update and HUD for a fixed-seed crowd (60 enemies, 12 allies)
## and for a quarter of it. Prints the milliseconds as a baseline (BUDGET lines) but asserts only the scaling
## ratio, which does not depend on how fast the machine is: 4x the crowd must not cost more than MAX_RATIO x.
## Run:  bash tools/godot.sh --headless --path . -s res://tests/battle_budget_tests.gd --quit-after 3000
## The real save is never touched (a scratch save path is used).

const EPISODE := "ep25_dienbienphu1954"
const FRAMES := 90
const MAX_RATIO := 14.0   # linear work is about 4x, all-pairs work about 16x
const FLOOR_US := 100.0   # a tiny small-crowd time must not inflate the ratio

var _fail := 0


func _initialize() -> void:
	await process_frame
	var save: Node = root.get_node("Save")
	var saved: Dictionary = (save.d as Dictionary).duplicate(true)
	var saved_path: String = str(save.path)
	save.path = "user://_battle_budget_tests_save.json"
	save.d = save._defaults()
	var small: Dictionary = await _measure(15, 3)
	var big: Dictionary = await _measure(60, 12)
	save.d = saved
	save.path = saved_path
	if not small.is_empty() and not big.is_empty():
		var sum_small := 0.0
		var sum_big := 0.0
		for k in ["enemies", "army", "hud"]:
			sum_small += float(small[k])
			sum_big += float(big[k])
			print("BUDGET %-7s 15+3: %.3f ms   60+12: %.3f ms" % [k, small[k] / 1000.0, big[k] / 1000.0])
		var ratio := sum_big / maxf(sum_small, FLOOR_US)
		print("BUDGET total   15+3: %.3f ms   60+12: %.3f ms   ratio %.1f (limit %.0f)" % [sum_small / 1000.0, sum_big / 1000.0, ratio, MAX_RATIO])
		_check(ratio <= MAX_RATIO, "4x the crowd costs %.1fx" % ratio)
	print("---- battle budget: %d failed" % _fail)
	quit(0 if _fail == 0 else 1)


## Median microseconds per call over FRAMES frames; empty when the battle could not be set up.
func _measure(n_enemies: int, n_allies: int) -> Dictionary:
	seed(938)
	var r: Node = load("res://src/game/run.gd").new()
	r.set("args", {"episode": EPISODE})
	root.add_child(r)
	await process_frame
	await process_frame
	r.state = "intro"   # the scene's own loop stays idle; the updates are called (and timed) here
	if r.army == null:
		_check(false, "no army in " + EPISODE)
		r.queue_free()
		return {}
	for e in r.enemies.duplicate():
		r._remove_enemy(e, false)
	while r.army.allies.size() > n_allies:
		var extra = r.army.allies.pop_back()
		extra.queue_free()
	while r.army.allies.size() < n_allies:
		r.army._spawn_ally(r.army._type_at(r.army.allies.size()), r.player.position)
	r.army._place_on_slots()
	for i in n_enemies:
		var at: Vector2 = r.player.position + Vector2.from_angle(randf() * TAU) * randf_range(80.0, 420.0)
		r._spawn("light", at)
	_check(r.enemies.size() == n_enemies and r.army.allies.size() == n_allies,
		"crowd is %d enemies, %d allies" % [r.enemies.size(), r.army.allies.size()])
	# nobody may die, or the crowd shrinks while it is being timed
	for u in [r.player] + r.enemies + r.army.allies:
		u.max_hp = 1.0e9
		u.hp = 1.0e9
	var times := {"enemies": [], "army": [], "hud": []}
	for i in FRAMES:
		await process_frame
		var t0 := Time.get_ticks_usec()
		r._update_enemies(1.0 / 60.0)
		var t1 := Time.get_ticks_usec()
		r.army.update(1.0 / 60.0)
		var t2 := Time.get_ticks_usec()
		r._hud_text_ms = -1000   # the worst HUD frame: the strings are rebuilt
		r._update_hud()
		var t3 := Time.get_ticks_usec()
		times["enemies"].append(t1 - t0)
		times["army"].append(t2 - t1)
		times["hud"].append(t3 - t2)
	_check(r.enemies.size() == n_enemies and r.army.allies.size() == n_allies, "the crowd changed while timed")
	var out := {}
	for k in times:
		var a: Array = times[k]
		a.sort()
		out[k] = float(a[a.size() / 2])
	r.queue_free()
	await process_frame
	await process_frame
	return out


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_fail += 1
		print("FAIL  " + msg)
