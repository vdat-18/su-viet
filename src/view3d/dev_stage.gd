extends Node
## Dev only (localhost: ?args=...,--stage=NAME): puts a battle at once into a moment worth looking at, in 2D or 3D.
##   crowd:45   that many enemies on the field all the time, high tide, the hero cannot die (frame rate)
##              (crowd:45:pace lets pace.gd ease the picture, which a stage and the bot otherwise do not)
##   ebb        ships over the stakes while the water falls
##   low        low tide, stakes standing, no enemy
##   tide:55    stakes standing, no enemy, the water kept at that height (percent)
##   fall       the same, and the water falls from high to low in twenty seconds
##   land:30    the banks without the HUD, the hero at 30 % of the map under the north bank (land:-30 the south bank)
##   gold:30    the same while the tide falls
##   vista:10   the opening look over the river, held at that percentage of its time
## With ":low" behind it (gold:30:low): lighter effects.
##   marks      every kind of warning at once
##   warp:60    that many seconds of the battle at five times the speed, the hero cannot die; then as usual (with --bot)
##   spot:83:60 the hero held at 83 % of the width and 60 % of the height of the map; the battle goes on
##   pose:42:50 the hero at that spot, seven enemies in a fixed ring round him who stand still: the same picture every time,
##              to compare two looks of the same battle (one draws back to strike, two are wounded)
##   blows:42:50:5      "pose", and after a second a blow, an arrow each way, one fallen and three kinds of warnings; standing still
##              5 frames later (blows:42:50:5:full = the finishing blow all round): the same flash before and after a change
##   hold:20    the battle with the bot from a fixed seed, standing still after that many seconds: the same picture before and
##              after a change of the look (with SHOT3D_STEP=1 before tools/shot3d.sh, which makes every frame equally long)
##   plain      nothing but the battle, and no card about lighter effects over the picture
##   boss:5     the same until five seconds after the commander has come; he cannot be beaten for half a minute
##              (boss:5:83:60 holds the hero at that spot from then on, as "spot" does)

var run
var _what := ""
var _n := 45
var _i := 0
var _begun := false
var _fall := 0.95


func setup(r) -> void:
	run = r
	var s := str(run.args["stage"])
	(Save.d["seen"] as Array).append("fps_hint_seen")   # several hidden Chromes at once are slow: no card over the picture
	if s.begins_with("hold"):
		seed(7)
	if s.ends_with(":low"):
		Save.d["low_fx"] = true
	_what = s.get_slice(":", 0)
	if s.contains(":"):
		_n = int(s.get_slice(":", 1))


func _process(delta: float) -> void:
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
		"warp", "boss":
			var b = run.boss if is_instance_valid(run.boss) else null
			var at := str(run.args["stage"]).split(":")
			if at.size() > 4:   # boss:5:20:60:stay  he waits there from the start (a battle that ends when he gets somewhere)
				run.player.position = Vector2(run.WW * int(at[2]), run.WH * int(at[3])) * 0.01
				if run.target != null and is_instance_valid(run.target):
					run.target.hp = maxf(run.target.hp, run.target.max_hp * 0.5)
			if b != null and _what == "boss":
				_fall += delta
				if at.size() > 3:
					run.player.position = Vector2(run.WW * int(at[2]), run.WH * int(at[3])) * 0.01
				if _fall < 30.0 + _n:
					b.hp = maxf(b.hp, b.max_hp * 0.4)
			Engine.time_scale = 5.0 if (run.time_total < _n if _what == "warp" else _fall < 0.95 + _n) else 1.0
		"low":
			run.phase_t = 0.0
			run.stakes_left = 3   # the flood waits for the last stake
			run.tide = 0.12
		"tide":
			run.view3d.process_priority = 1   # after this: the rules hold the water low now
			run.phase_t = 0.0
			run.stakes_left = 3
			run.tide = _n * 0.01
		"fall":
			run.view3d.process_priority = 1
			run.wave_queue.clear()
			run.phase = "ebb"
			run.phase_t = 0.0
			run.stakes_left = 3
			run.tide = maxf(0.1, _fall)
			_fall -= delta * 0.0425
		"land", "gold":
			run.hud.visible = false
			run.view3d.labels.visible = false
			run.view3d.process_priority = 1
			run.wave_queue.clear()
			run.phase = "prep" if _what == "land" else "ebb"
			run.phase_t = 0.0
			run.stakes_left = 3
			run.tide = 0.75 if _what == "land" else 0.45
			run.player.position = Vector2(absi(_n) * 12.8, 150.0 if _n > 0 else 560.0)
		"pose", "blows":
			run.phase_t = 0.0
			if run.tide_mode:
				run.tide = 0.8
			run.player.position = _here()
			run.player.heading = 0.0
			for k in run.enemies.size():
				var e: Unit = run.enemies[k]
				e.position = _here() + RING[k % RING.size()]
				e.recover_t = 0.0
				e.wind_t = 0.0
				e.shoot_cd = 9.0
				e.slam_cd = 9.0
				e.hurt_cd = 9.0
				e.speed = 0.0
				e.heading = (_here() - e.position).angle()
				e.hp = e.max_hp * (0.55 if k % 3 == 1 else 1.0)
			if _what == "blows":
				_frames += 1
				var wait := int(str(run.args["stage"]).get_slice(":", 3))
				if _frames >= 60:
					_warn()
				if _frames == 60:
					_blow(str(run.args["stage"]).ends_with(":full"))
				elif _frames == 61 + wait:
					run.process_mode = Node.PROCESS_MODE_DISABLED
		"hold":
			if run.time_total >= _n:
				run.process_mode = Node.PROCESS_MODE_DISABLED
		"spot":
			run.player.position = Vector2(run.WW * _n, run.WH * int(str(run.args["stage"]).get_slice(":", 2))) * 0.01
		"vista":
			run.hud.visible = false
			run.view3d.labels.visible = false
			run.view3d.process_priority = 1
			run.wave_queue.clear()
			run.phase_t = 0.0
			run.stakes_left = 3
			run.tide = 0.6
			run.state = "play"
			run.view3d._sweep = run.view3d.SWEEP * _n * 0.01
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


const RING := [Vector2(150, -60), Vector2(190, 50), Vector2(260, -130), Vector2(300, -10), Vector2(250, 120), Vector2(-60, -170), Vector2(400, -90)]


var _frames := 0


## What hits look like, through the same calls as in a fight (run._player_attack, _mark_hit, _kill).
func _blow(full: bool) -> void:
	run.swing_t = 0.18
	run.swing_dir = Vector2.RIGHT
	run.swing_full = full
	run.swing_r = 105.0 * (1.35 if full else 1.0)
	run.dash_cd_t = 0.5
	run.player.heading = 0.0
	var hit: Array = run.enemies.slice(0, 2)
	for e: Unit in hit:
		e.flash = 1.0
		run._mark_hit(e, 64.0 if full else 18.0, {"src": "melee", "finisher": full}, run.player.position - e.position, false)
	run.hitfx.star(run.enemies[2].position)
	run.hitfx.ring(run.player.position, 40.0, 78.0)
	var p = run._hero_proj(Vector2(0.9, -0.45).normalized(), 620.0, 0.0, {})
	p.position += p.vel * 0.15
	for k: int in [1, 5]:
		run._enemy_shot(run.enemies[k], run.player.position, 1, 0.0, 0.0)
	run._kill(run.enemies[6])
	run.view3d.fx._trace_from = run.player.position + Vector2(-170, 30)
	run.view3d.fx._trace_to = run.player.position
	run.view3d.fx._trace_t = 0.0


func _warn() -> void:
	for k in mini(run.enemies.size(), 6):
		var e: Unit = run.enemies[k]
		if k < 3:
			continue
		e.wind_max = 1.0
		e.wind_t = 0.5 if k != 4 else 0.1
		e.wind_kind = ["heavy", "charge", "archer"][k - 3]
		e.aim_at = run.player.position
		e.lunge_len = 220.0


func _here() -> Vector2:
	return Vector2(run.WW * _n, run.WH * int(str(run.args["stage"]).get_slice(":", 2))) * 0.01


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _begin() -> void:
	if _what == "hold":
		seed(7)
	if _what in ["warp", "boss", "plain", "spot", "hold"]:
		return
	run.wave_queue.clear()
	if _what in ["ebb", "low", "marks", "tide", "fall"]:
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
	if _what in ["pose", "blows"]:
		run.player.position = _here()
		for u: Unit in run.army.allies if run.army != null else []:
			u.position = _here() + (u.position - run.player.position).limit_length(90.0)
		for k in RING.size():
			_put(["light", "archer", "light", "heavy", "light", "archer", "light"][k])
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
