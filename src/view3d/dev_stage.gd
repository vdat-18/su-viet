extends Node
## Dev only (localhost: ?args=...,--stage=NAME): puts a battle at once into a moment worth looking at, in 2D or 3D.
##   crowd:45   that many enemies on the field all the time, high tide, the hero cannot die (frame rate)
##   ebb        ships over the stakes while the water falls
##   low        low tide, stakes standing, no enemy
##   marks      every kind of warning at once

var run
var _what := ""
var _n := 45
var _i := 0
var _begun := false


func setup(r) -> void:
	run = r
	var s := str(run.args["stage"])
	_what = s.get_slice(":", 0)
	if s.contains(":"):
		_n = int(s.get_slice(":", 1))


func _process(_delta: float) -> void:
	if run.state != "play" or run.modal != null:
		return
	run.tut = -1
	if not _begun:
		_begun = true
		_begin()
	run.player.hp = run.player.max_hp
	match _what:
		"crowd":
			run.phase_t = 0.0
			run.tide = 0.9
			while run.enemies.size() < _n:
				_put(["light", "light", "archer", "light", "heavy"][_i % 5])
		"low":
			run.phase_t = 0.0
			run.stakes_left = 3   # the flood waits for the last stake
			run.tide = 0.12
		"marks":
			run.phase_t = 0.0
			run.stakes_left = 3
			run.tide = 0.3
			for k in run.enemies.size():
				var e: Unit = run.enemies[k]
				e.recover_t = 1.0   # stands still
				e.hp = e.max_hp * 0.6
				e.wind_max = 1.0
				e.wind_t = 0.15 if k % 2 == 0 else 0.6
				e.wind_kind = ["archer", "charge", "heavy"][k % 3]
				e.aim_at = run.player.position
				e.lunge_len = 220.0


func _begin() -> void:
	run.wave_queue.clear()
	if _what in ["ebb", "low", "marks"]:
		var was: Vector2 = run.player.position
		var phase_was: String = run.phase
		run.phase = "prep"
		run.tide = 0.1
		for k in 8:
			run.stake_cd = 0.0
			run.stakes_left = 9
			run.player.position = Vector2(560 + 70 * (k % 2) + 20 * (k / 2), 190 + 48 * k)
			run._place_stake()
		run.player.position = was
		run.phase = phase_was
		if _what != "ebb" and phase_was != "prep":
			run._set_phase("prep")
	if _what == "crowd":
		run._set_phase("high")
	elif _what == "ebb":
		for k in 5:
			var e := _put("heavy" if k % 2 == 0 else "archer")
			e.position = Vector2(640 + 30 * (k % 2), 190 + 85 * k)
		run._set_phase("ebb")
	elif _what == "marks":
		for k in 6:
			_put(["archer", "light", "heavy"][k % 3]).position = Vector2(760 + 90 * (k % 3), 210 + 75 * k)
		run.player.position = Vector2(480, 380)


func _put(kind: String) -> Unit:
	_i += 1
	var at := Vector2(560 + fposmod(_i * 173.0, 680.0), 170 + fposmod(_i * 97.0, 390.0))
	run._spawn(kind, at)
	var e: Unit = run.enemies.back()
	e.position = at
	e.spawn_t = 0.0
	return e
