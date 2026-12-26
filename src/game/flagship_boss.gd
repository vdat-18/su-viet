extends Node2D
## Flagship fights (src/data/bosses.json): three phases and readable moves. At Bach Dang 938 / 1288 the ram can be
## baited into the stakes; the land commanders ("land": true) charge and sweep instead, with no tide or stakes. A smaller
## land fight lists its own "moves" and "voice" (general / beast strings) and ends "defeated": no fate is claimed. Implements the boss hooks of run.gd (docs/modules.md). Rules: src/core/boss_moves.gd.
## The moves are game design, not history. Outcomes follow the chronicles: Liu Hongcao, Sogetu and Liu Sheng die,
## Omar is taken alive, Sun Shiyi flees. ep07 has no profile: its rule wounds the governor before the fight (it would
## skip a phase), and the sources say he fell ill and died during the siege.

const Moves := preload("res://src/core/boss_moves.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const CombatLogic := preload("res://src/core/combat_logic.gd")

const DATA_PATH := "res://src/data/bosses.json"
const HELPER_DMG := 0.8          # same as run.gd: "Ông Sử's help" softens enemy damage
const RAM_SPEED := 540.0
const RAM_DMG := 20.0
const BOLT_DMG := 9.0
const RAIN_DMG := 14.0
const RAIN_R := 85.0
const SHOVE_R := 240.0
const RAM_STAKE_TIDE := 0.85
const INVULN := 1.5
const CAPTURE_SHOW := 4.0
const LAND_RAM_SPEED := 500.0
const LAND_RAM_DMG := 18.0
const SWEEP_DMG := 16.0
const OPENING_MIN := 0.8         # a rest at least this long is shown as an opening to strike
const FLEE_SPEED := 190.0
const HOLD_TIME := 3.5           # the flagship's fall is held this long (real seconds) before the outro
const HOLD_SKIP := 1.0           # a tap or a key skips it after this
const HOLD_SEAL := 0.35          # the "won" seal lands on the fate card
const SEAL_SIZE := 112
const HOLD_SLOW := 1.0           # slow motion only at the start
const HOLD_SLOW_SCALE := 0.35

var run = null
var rng := RandomNumberGenerator.new()
var cfg: Dictionary = {}

var phase := 1
var state := "idle"              # idle | warn | act | recover | pause | stagger
var move := ""
var last_move := ""
var t := 1.5                     # time left in the current state
var t_full := 1.0
var aim := Vector2.LEFT
var gap_center := 0.0
var rain := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var ram_n := 0
var shots_done := 0
var drum_taken := 0.0
var invuln_t := 0.0
var gate_pending := false
var snag_t := 0.0                # time to the next burst while snagged
var snag_warn := 0.0
var windows := 0                 # stake windows seen
var escort_cd := 0.0
var drum_cd := 0.0
var boost_t := 0.0
var _boosted: Array = []         # [unit, speed before the drum]
var _shove_t := 0.0
var _shove_v := Vector2.ZERO
var _ship: Unit = null
var _was_stuck := false
var _prev_pos := Vector2.ZERO
var _prev_phase_name := ""
var _base_contact := 22.0
var _age := 0.0
var _tipped := false
var _label: Label = null
var _ticks: Array[ColorRect] = []  # phase thresholds on the boss health bar
var _cap_t := 0.0                # captured ship shown after the fight
var _cap_pos := Vector2.ZERO
var _cap_rot := 0.0
var _cap_tex: Texture2D = null
var _cap_h := 240.0
var land := false
var _fled := false
var _down := false               # an owned boss has fallen
var _hold := -1.0                # seconds into the end hold; -1 = not holding
var _go := Callable()
var _card: VBoxContainer = null  # banner above the capture, with the skip hint
var _hint: Label = null
var _seal: Control = null        # stamped beside the fate during the hold
var _seal_x := 0.0


func setup(r) -> void:
	run = r
	rng.randomize()
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if all is Dictionary:
		cfg = (all as Dictionary).get(str(run.ep.get("id", "")), {})
	land = bool(cfg.get("land", false))
	_clear_ticks()
	set_process(false)  # only the end hold needs it
	set_process_input(false)


func active() -> bool:
	return not cfg.is_empty() and bool(run.tide_mode) != land


func owns(e) -> bool:
	return active() and e != null and e.is_boss


# ---------------------------------------------------------------- hooks
func on_spawn(u) -> void:
	if u.is_boss:
		_clear_ticks()
	if not owns(u):
		return
	var base := float(run.mode.get("boss", {}).get("hp", 0.0))
	if base > 0.0:  # a ratio, so difficulty, heat and help multipliers still apply
		var k := float(cfg["hp"]) * Moves.hp_mul(cfg, str(run.get("weapon")), run.diff == "easy") / base
		u.max_hp *= k
		u.hp *= k
		if u.has_meta("chl_hp"):  # Chi Lang rule noted the health before this: not a hit on the column
			u.set_meta("chl_hp", u.hp)
	_ship = u
	_base_contact = u.contact_dmg
	_prev_pos = u.position
	phase = 1
	state = "idle"
	t = 1.5
	_age = 0.0


func clamp_damage(e, d: float) -> float:
	if not owns(e):
		return d
	if invuln_t > 0.0:
		return 0.0
	var g := Moves.gate(e.hp, e.max_hp, phase, d)
	var out: float = g["dmg"]
	if state == "warn" and move == "drum":  # armour would make the interrupt impossible: count the blow before it
		drum_taken += out if e.is_stuck() else out / maxf(0.05, 1.0 - e.armor)
	if g["reached"]:
		phase += 1
		invuln_t = INVULN
		gate_pending = true   # applied next frame: _impale may still be writing the ship's state
	return out


func stuck_time(e, base: float) -> float:
	return Moves.stuck_seconds(phase) if owns(e) else base


func phase_seconds(phase_name: String, base: float) -> float:
	if not active() or land or run.boss == null or not is_instance_valid(run.boss):
		return base
	return Moves.cycle_seconds(phase_name, base)


func allow_retreat(e) -> bool:
	return not owns(e)


func update(delta: float) -> void:
	if not active():
		return
	var pname := str(run.phase)
	if not land and run.boss_cycle and pname == "prep" and _prev_phase_name != "prep":
		run.stakes_left = maxi(run.stakes_left, mini(6, run._stake_cap()))  # never a fight without stakes
	_prev_phase_name = pname
	if _cap_t > 0.0:
		_cap_t -= delta
	if boost_t > 0.0:
		boost_t -= delta
		if boost_t <= 0.0:
			_end_boost()
	if _shove_t > 0.0:
		_shove_t -= delta
		run.player.position += _shove_v * delta
		run._clamp_to_water(run.player)
	var e: Unit = run.boss if run.boss != null and is_instance_valid(run.boss) else null
	if _label != null:
		_label.visible = e != null
	if e == null:
		return
	_ship = e
	_ensure_label()
	_ensure_ticks()
	_age += delta
	invuln_t = maxf(0.0, invuln_t - delta)
	var fx := _hudfx()
	if fx != null:
		fx.boss_guard(invuln_t > 0.0)
	escort_cd = maxf(0.0, escort_cd - delta)
	drum_cd = maxf(0.0, drum_cd - delta)
	if gate_pending:
		_break_free(e)
	elif e.hp <= Moves.floor_for(phase, e.max_hp) - 0.5:  # damage that did not pass through the gate
		phase += 1
		invuln_t = INVULN
		_break_free(e)
	if not land and state == "act" and move == "ram" and not e.is_stuck():
		_ram_stakes(e)
	_prev_pos = e.position
	if e.is_stuck():
		if not _was_stuck:
			windows += 1
			_cancel(e)
			snag_t = 1.1
			snag_warn = 0.0
			if windows == 1:
				_line("snag")
			if run.bot:
				print("BOT boss window %d phase=%d hp=%d alive=%.0f" % [windows, phase, int(e.hp), _age])
		if not land:  # on land only the hero's friend can stun him: that must stay a free opening
			_snag_burst(e, delta)
	elif _was_stuck:
		snag_warn = 0.0
		state = "idle"
		t = Moves.gap(phase)
	_was_stuck = e.is_stuck()


## A smaller fight is a duel: with a place to defend, its commander goes for the hero and does not batter the place too
## (the longer fight would otherwise lose ep02's citadel). His soldiers still attack it.
func spares_target() -> bool:
	return cfg.has("moves")


## Movement and attacks while the ship is free; returns its velocity.
func think(e, delta: float, goal: Node2D) -> Vector2:
	if spares_target() and run.get("target") != null and goal == run.get("target"):
		var co: Variant = run.get("coop")
		goal = co.pick_goal(e) if co != null else run.player  # never a downed hero while the other stands
	if e.is_stuck():
		return Vector2.ZERO
	var to: Vector2 = goal.position - e.position
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	var sail: float = e.speed * float(run.dm.get("speed", 1.0))
	if land and (state == "idle"):
		var r: Variant = run.get("rule")
		if r != null and str(r.get("state")) == "march" and r.has_method("_alerted") and not r._alerted(e):
			return r.enemy_desired(e, Vector2.ZERO, delta)  # Chi Lang: he marches into the ambush with his column
		if e.has_meta("tt_leg") and e.hp >= e.max_hp and dist > 420.0:
			return Vector2.ZERO  # Ngoc Hoi: he waits inside the fort
		var walk := dir
		var terrain: Variant = run.get("terrain")
		if terrain != null and dist > 90.0:
			walk = terrain.path_dir(e.position, goal.position)
		# an ally or the second hero is fought like the hero; only the defended place is marched on
		var on_place: bool = goal == run.get("target") and run.get("target") != null
		if dist > 560.0 or on_place and dist > e.radius + 20.0:
			return walk * sail  # still on the way, or marching on the defended place
		t -= delta
		if t <= 0.0:
			_start_move(e, goal, dist)
			return Vector2.ZERO
		if dist > 260.0:
			return walk * sail
		return dir.orthogonal() * sail * 0.35  # stands his ground: melee weapons can reach him
	match state:
		"idle":
			if e.position.x > run.WW - 70.0:  # still entering the river
				return Vector2(-sail * 1.6, 0.0)
			t -= delta
			if t <= 0.0:
				_start_move(e, goal, dist)
				return Vector2.ZERO
			if dist > 430.0:
				return dir * sail
			if dist < 260.0:
				return -dir * sail * 0.7
			return dir.orthogonal() * sail * 0.6
		"warn":
			t -= delta
			if move == "drum" and drum_taken >= Moves.DRUM_INTERRUPT:
				state = "stagger"
				t = Moves.DRUM_STAGGER
				run._float_text(e.position + Vector2(-60, -e.radius - 20), Loc.t("bm_interrupt"), UI.GREEN)
				_show_opening(e)
				Sfx.play("crack")
			elif t <= 0.0:
				_start_act(e)
			return Vector2.ZERO
		"act":
			t -= delta
			if move == "volley":
				_volley_shots(e)
			var v := aim * _ram_speed() if move == "ram" else Vector2.ZERO
			if t <= 0.0:
				_end_act(e)
			return v
		"pause":
			t -= delta
			if t <= 0.0:
				_lock_aim(e, goal)
				_warn(maxf(Moves.MIN_WARN, 0.7) * (Moves.EASY_WARN if run.diff == "easy" else 1.0))
			return Vector2.ZERO
		_:  # recover, stagger
			t -= delta
			if t <= 0.0:
				state = "idle"
				t = Moves.gap(phase)
	return Vector2.ZERO


func on_kill(e, _from_ally: bool) -> void:
	if not owns(e):
		return
	_end_boost()
	_clear_ticks()
	state = "idle"
	move = ""
	snag_warn = 0.0
	_ship = null
	_down = true
	_cap_pos = e.position
	if _label != null:
		_label.visible = false
	var fate := str(cfg.get("fate", ""))
	_fled = fate == "fled"
	if fate == "captured" or _fled:  # taken alive: the ship stays upright with a rope round it; fled: he runs off
		_cap_t = CAPTURE_SHOW
		_cap_rot = 0.0 if land else e.heading + PI * 0.5
		_cap_tex = e.tex
		_cap_h = e.tex_h
	run._show_banner(Loc.t("bm_" + fate), Loc.t(str(cfg.get("sub", ""))))
	if run.bot:
		print("BOT boss down fate=%s alive=%.0f windows=%d t=%.0f" % [cfg.get("fate", ""), _age, windows, run.time_total])


## Campaign win: stay on the fallen flagship for a moment, then call go() once. Not for bots.
func hold_end(go: Callable) -> bool:
	if not _down or run.bot or _hold >= 0.0 or not is_inside_tree():
		return false
	_go = go
	_hold = 0.0
	var calm := bool(Save.get_v("low_fx", false))
	run.projs_clear()
	Fx.shake_amount = 0.0  # the killing blow's shake would last far longer in slow motion
	if not calm:
		Engine.time_scale = Fx.base_ts * HOLD_SLOW_SCALE
	if run.cam != null:
		run.cam.position = _cap_pos
		if calm or not bool(Save.get_v("shake", true)):
			run.cam.reset_smoothing()  # reduced motion: cut, no glide
	if _cap_tex != null:  # the fight may have gone on (escorts, a quiz) since he fell
		_cap_t = CAPTURE_SHOW
	if run.bark_panel != null and run.bark_panel.visible:
		run.bark_t = maxf(run.bark_t, HOLD_TIME + 1.0)  # the win line stays readable
	_build_card()
	_clear_stage()
	set_process(true)
	set_process_input(true)
	return true


func _process(delta: float) -> void:
	if _hold < 0.0 or not _go.is_valid():
		return
	var real := minf(delta / maxf(Engine.time_scale, 0.01), 0.1)
	_hold += real
	# set every frame: a hit-stop still pending from the last blow would otherwise end the slow motion early
	var slow := _hold < HOLD_SLOW and not bool(Save.get_v("low_fx", false))
	Engine.time_scale = Fx.base_ts * (HOLD_SLOW_SCALE if slow else 1.0)
	_cap_t = maxf(0.0, _cap_t - real)
	if _hint != null:
		_hint.modulate.a = 1.0 if _hold >= HOLD_SKIP else 0.0
	if _hold >= HOLD_SEAL and _seal == null and _card != null:
		_stamp_seal()
	if _hold >= HOLD_TIME:
		_finish_hold()


## During the hold every press is swallowed (no pause button under the card); after HOLD_SKIP one of them skips.
func _input(event: InputEvent) -> void:
	if _hold < 0.0 or not _go.is_valid():
		return
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or _hold < HOLD_SKIP:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index > MOUSE_BUTTON_MIDDLE:
		return  # the wheel is not a tap
	_finish_hold()


func _finish_hold() -> void:
	var go := _go
	_go = Callable()  # exactly once
	Engine.time_scale = Fx.base_ts
	set_process(false)
	set_process_input(false)
	go.call()


func _exit_tree() -> void:
	if _go.is_valid():  # left mid-hold
		_go = Callable()
		Engine.time_scale = Fx.base_ts


## The HUD leaves the picture (the outro follows, nothing is restored) and toasts move right, off the banner.
func _clear_stage() -> void:
	if run.ui == null:
		return
	for c in run.ui.get_children():
		if c != _card and c != run.bark_panel and c is CanvasItem:
			(c as CanvasItem).visible = false
	var box: Variant = Fx.main.get("toast_box") if Fx.main != null else null
	if box is Control:  # main._swap puts it back
		(box as Control).offset_left = 130.0
		(box as Control).offset_right = 630.0
		(box as Control).offset_top = 190.0


## The fate banner, moved above the capture and kept until the outro.
func _build_card() -> void:
	if run.ui == null:
		return
	if run.banner != null:
		run.banner.visible = false
	var fate := str(cfg.get("fate", ""))
	_card = VBoxContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.position = Vector2(run.VW * 0.5 - 500.0, 24.0)
	_card.custom_minimum_size = Vector2(1000, 0)
	for row: Array in [[Loc.t("bm_" + fate), 44, UI.GOLD], [Loc.t(str(cfg.get("sub", ""))), 30, UI.PAPER], [Loc.t("bm_skip"), UI.fs(22), UI.PAPER]]:
		var l := UI.label(row[0], row[1], row[2], HORIZONTAL_ALIGNMENT_CENTER)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_outline_color", UI.INK)
		l.add_theme_constant_override("outline_size", 10)
		_card.add_child(l)
		_hint = l
	_hint.modulate.a = 0.0
	run.ui.add_child(_card)
	var title_w := UI.title_font().get_string_size(Loc.t("bm_" + fate), HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
	var sub_w := UI.title_font().get_string_size(Loc.t(str(cfg.get("sub", ""))), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_seal_x = minf(run.VW * 0.5 + minf(maxf(title_w, sub_w), 1000.0) * 0.5 + 24.0, run.VW - SEAL_SIZE - 16.0)


## The same stamp that closes a wave, right of the fate.
func _stamp_seal() -> void:
	_seal = UI.seal(Loc.t("fx_seal_win"), SEAL_SIZE)
	_seal.position = Vector2(_seal_x, 28.0)
	run.ui.add_child(_seal)
	UI.stamp(_seal)
	if _seal.has_meta("fx_tw"):  # real time, also inside the slow motion
		(_seal.get_meta("fx_tw") as Tween).set_speed_scale(1.0 / maxf(Engine.time_scale, 0.01))


## Test bot: get out of warned shapes, otherwise stand so that a stake lies between the ship and the hero.
func bot_goal() -> Vector2:
	if not active() or run.boss == null or not is_instance_valid(run.boss):
		return Vector2.INF
	var e: Unit = run.boss
	var p: Vector2 = run.player.position
	var y_lo: float = _y_lo() + 30.0
	var y_hi: float = _y_hi() - 30.0
	if state == "warn" and move == "sweep" and p.distance_to(e.position) < Moves.SWEEP_R + 40.0:
		var off_c: Vector2 = (p - e.position).normalized() if p.distance_to(e.position) > 1.0 else Vector2.LEFT
		return e.position + off_c * (Moves.SWEEP_R + 90.0)
	if (state == "warn" or state == "act") and move == "ram" or state == "warn" and move == "volley":
		var rel: Vector2 = p - e.position
		var side := aim.orthogonal()
		var reach: float = e.radius + run.player.radius + 20.0 if move == "ram" else 90.0 + rel.dot(aim) * 0.3
		var off := rel.dot(side)
		if rel.dot(aim) > -40.0 and absf(off) < reach:
			var s := 1.0 if off >= 0.0 else -1.0
			var out: Vector2 = p + side * s * (reach - absf(off) + 40.0)
			if out.y < y_lo or out.y > y_hi:
				out = p - side * s * (reach + absf(off) + 40.0)
			return out
	if state == "warn" and move == "rain":
		for c in rain:
			if p.distance_to(c) < RAIN_R + 30.0:
				var away: Vector2 = (p - c).normalized() if p.distance_to(c) > 1.0 else Vector2.LEFT
				return c + away * (RAIN_R + 70.0)
	if land and str(run.get("weapon")) == "cheo":  # the oar has to get close
		var near: Vector2 = e.position + (p - e.position).normalized() * (e.radius + 45.0)
		return near
	if land or e.is_stuck() or e.immune_t > 1.5 or run.tide >= RAM_STAKE_TIDE:
		return Vector2.INF
	var best := Vector2.INF
	var best_d := INF
	for s in run.stakes:
		var line: Vector2 = s.position - e.position
		var len_b := line.length()
		if len_b < 90.0 or len_b > 480.0:
			continue
		var g: Vector2 = s.position + line / len_b * 130.0
		if g.x < 50.0 or g.x > run.WW - 50.0 or g.y < run._bank_top() + 25.0 or g.y > run._bank_bot() - 25.0:
			continue
		var d := p.distance_to(g)
		if d < best_d:
			best_d = d
			best = g
	return best


# ---------------------------------------------------------------- moves
func _start_move(e: Unit, goal: Node2D, dist: float) -> void:
	var escorts := 0
	for o in run.enemies:
		if not o.is_boss:
			escorts += 1
	move = Moves.pick(rng, phase, dist, last_move, int(cfg.get("rain_from", 2)),
			escort_cd <= 0.0 and run.enemies.size() < 8, drum_cd <= 0.0 and escorts > 0, land, cfg.get("moves", []))
	last_move = move
	ram_n = 0
	drum_taken = 0.0
	_lock_aim(e, goal)
	match move:
		"rain":
			var at: Vector2 = _hero().position
			rain[0] = at
			for i in range(1, rain.size()):
				var q: Vector2 = at + Vector2.from_angle(TAU * i / 3.0 + rng.randf() * 1.5) * rng.randf_range(150.0, 260.0)
				rain[i] = Vector2(clampf(q.x, 60.0, run.WW - 60.0), clampf(q.y, _y_lo() + 30.0, _y_hi() - 30.0))
		"burst":
			gap_center = rng.randf() * TAU
		"escort":
			escort_cd = Moves.ESCORT_COOLDOWN
		"drum":
			drum_cd = Moves.DRUM_COOLDOWN
			run._float_text(e.position + Vector2(-110, -e.radius - 20), Loc.t("bm_drum"), UI.GOLD)
			Sfx.play("horn", 0.8, 0.6)
		"ram":
			if not _tipped:
				_tipped = true
				if is_instance_valid(Fx.main):
					Fx.main.toast(Loc.t("bm_" + _voice() + "tip"), UI.GREEN)
			Sfx.play("horn", 0.6, 1.1)
	_warn(Moves.warn_time(move, run.diff == "easy"))


func _lock_aim(e: Unit, goal: Node2D) -> void:
	var to: Vector2 = goal.position - e.position
	aim = to.normalized() if to.length() > 1.0 else Vector2.LEFT


func _warn(seconds: float) -> void:
	state = "warn"
	t = seconds
	t_full = seconds


func _start_act(e: Unit) -> void:
	state = "act"
	t = Moves.act_time(move)
	t_full = t
	shots_done = 0
	match move:
		"ram":
			e.contact_dmg = LAND_RAM_DMG if land else RAM_DMG
			_prev_pos = e.position
		"rain":
			for c in rain:
				run._particle(c, Color(0.85, 0.9, 1.0, 0.9), 8)
				_hurt_in(c, RAIN_R, RAIN_DMG)
			Sfx.play("shoot" if land else "splash")
		"sweep":
			run._particle(e.position, Color(0.7, 0.55, 0.35, 0.95), 14)
			_hurt_in(e.position, Moves.SWEEP_R, SWEEP_DMG)
			Fx.shake(5.0)
			Sfx.play("boom", 0.6, 0.8)
		"burst":
			_fire_burst(e)
		"escort":
			for i in 2:
				run._spawn("light", e.position + Vector2(-30.0, -110.0 + 220.0 * i))
		"drum":
			_end_boost()
			for o in run.enemies:
				if not o.is_boss:
					_boosted.append([o, o.speed])
					o.speed *= Moves.DRUM_BOOST
			boost_t = Moves.DRUM_BOOST_TIME


func _end_act(e: Unit) -> void:
	if move == "ram":
		e.contact_dmg = _base_contact
		ram_n += 1
		if ram_n < 2 and phase >= 3 and bool(cfg.get("double_ram", false)):
			state = "pause"
			t = Moves.DOUBLE_RAM_PAUSE
			return
	state = "recover"
	t = Moves.LAND_CHARGE_REST if land and move == "ram" else Moves.recover_time(move)
	if t >= OPENING_MIN - 0.001:
		_show_opening(e)
	else:
		t_full = 0.0


## The boss is resting: announce it; the ring and the bar (draw_overlay) last as long as the rest.
func _show_opening(e: Unit) -> void:
	t_full = t
	run._float_text(e.position + Vector2(-40, -e.radius - 48), Loc.t("bm_opening"), UI.GOLD)


func opening() -> bool:
	return (state == "recover" or state == "stagger") and t_full >= OPENING_MIN - 0.001 and t > 0.0


## The hero that moves are aimed around: player 1, or player 2 while player 1 is down.
func _hero() -> Node2D:
	var co: Variant = run.get("coop")
	if co != null and co.unit != null and run.player.hp <= 0.0 and co.unit.hp > 0.0:
		return co.unit
	return run.player


## Both heroes standing in a warned circle are hit.
func _hurt_in(at: Vector2, r: float, dmg: float) -> void:
	var d := dmg * float(run.dm.get("damage", 1.0)) * (HELPER_DMG if run.helper else 1.0)
	if run.player.position.distance_to(at) < r + run.player.radius * 0.5:
		run._hurt_player(d)
	var coop: Variant = run.get("coop")
	if coop != null and coop.unit != null and coop.unit.position.distance_to(at) < r + coop.unit.radius * 0.5:
		coop.hurt(d)


func _ram_speed() -> float:
	return LAND_RAM_SPEED if land else RAM_SPEED


func _y_lo() -> float:
	return 40.0 if land else run._bank_top()


func _y_hi() -> float:
	return run.WH - 40.0 if land else run._bank_bot()


## Three lanes, four bolts each, spread over the act time.
func _volley_shots(e: Unit) -> void:
	var due := mini(4, int((Moves.act_time("volley") - t) / Moves.act_time("volley") * 3.0) + 1)
	while shots_done < due:
		shots_done += 1
		for i in 3:
			run._enemy_shot(e, e.position + aim * 100.0, 1, deg_to_rad(14.0 * (i - 1)), BOLT_DMG, 300.0)
		Sfx.play("shoot", 0.5, 0.7)


func _fire_burst(e: Unit) -> void:
	for i in Moves.BURST_BOLTS:
		run._enemy_shot(e, e.position + Vector2(100.0, 0.0), 1, Moves.burst_angle(gap_center, i), BOLT_DMG, 260.0)
	Sfx.play("shoot", 0.7, 0.6)


## A snagged ship still fights: a warned ring of bolts every 2.5 s.
func _snag_burst(e: Unit, delta: float) -> void:
	if snag_warn > 0.0:
		snag_warn -= delta
		if snag_warn <= 0.0:
			_fire_burst(e)
		return
	snag_t -= delta
	if snag_t <= 0.0:
		snag_warn = Moves.warn_time("burst", run.diff == "easy")
		snag_t = Moves.SNAG_BURST_EVERY - snag_warn
		gap_center = (_hero().position - e.position).angle() + rng.randf_range(-1.4, 1.4)


func _ram_stakes(e: Unit) -> void:
	if run.tide >= RAM_STAKE_TIDE or e.immune_t > 0.0:
		return
	var reach := e.radius * 0.75 + 16.0
	for s in run.stakes:
		if Geometry2D.get_closest_point_to_segment(s.position, _prev_pos, e.position).distance_to(s.position) < reach:
			run._impale(e, s)
			return


## Drop whatever the ship was doing.
func _cancel(e: Unit) -> void:
	if state == "act" and move == "ram":
		e.contact_dmg = _base_contact
	state = "idle"
	move = ""
	t = Moves.gap(phase)


func _break_free(e: Unit) -> void:
	gate_pending = false
	_cancel(e)
	e.stuck_t = 0.0
	e.immune_t = 3.0
	_was_stuck = false
	snag_warn = 0.0
	t = INVULN
	var away: Vector2 = run.player.position - e.position
	if away.length() < SHOVE_R:  # a harmless push, spread over a quarter second
		var dir := away.normalized() if away.length() > 1.0 else Vector2.LEFT
		_shove_t = 0.25
		_shove_v = dir * (SHOVE_R - away.length()) / _shove_t
	var k := "bm_%sphase%d" % [_voice(), mini(phase, 3)]
	run._show_banner(Loc.t(k), Loc.t(k + "_sub"))
	_say()
	Sfx.play("boss_phase")
	var fx := _hudfx()
	if fx != null:
		fx.boss_phase(phase)
	Fx.shake(8.0)
	if run.bot:
		print("BOT boss phase=%d alive=%.0f" % [phase, _age])


func _end_boost() -> void:
	boost_t = 0.0
	for pair in _boosted:
		if is_instance_valid(pair[0]):
			pair[0].speed = pair[1]
	_boosted.clear()


## Which strings the fight uses: "" on water, else "land_", "general_" or "beast_".
func _voice() -> String:
	return str(cfg.get("voice", "land")) + "_" if land else ""


## The episode's own line (barks.<key>, with its speaker); false when it has none.
func _line(key: String) -> bool:
	if run.bark_panel == null or (run.ep.get("barks", {}) as Dictionary).get(key, []).is_empty():
		return false
	run._bark(key)
	return true


## A phase line: barks.boss2 / boss3, else Ông Sử's general advice.
func _say() -> void:
	if run.bark_panel == null or _line("boss%d" % mini(phase, 3)):
		return
	run.bark_pic.texture = Fx.tex("p_ong_su")
	var said := "bm_" + _voice() + "bark" if land else "bm_bark_phase"
	run.bark_text.text = "[b]" + Loc.t("bm_bark_who") + "[/b]\n" + Loc.both({"vi": _both(said, "vi"), "en": _both(said, "en")})
	run.bark_panel.visible = true
	run.bark_t = 5.5


func _both(key: String, lang: String) -> String:
	var keep: String = Loc.lang
	Loc.lang = lang
	var s: String = Loc.t(key)
	Loc.lang = keep
	return s


## "Moves are game design", under the boss health bar.
func _ensure_label() -> void:
	if _label != null or run.ui == null:
		return
	var text := Loc.t("bm_design")
	var touch: bool = run.get("touch") != null
	if Loc.bilingual and not touch:  # a thumb-wide bar has room for one language
		text += "  •  " + _both("bm_design", Loc.other())
	_label = UI.label(text, mini(UI.fs(18), 22) if touch else 16, UI.PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_label.position = Vector2(run.hud_boss.position.x, run.H - 38.0)  # as wide as the bar (narrower on touch)
	_label.custom_minimum_size = Vector2(run.hud_boss.custom_minimum_size.x, 0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_color_override("font_outline_color", UI.INK)
	_label.add_theme_constant_override("outline_size", 5)
	run.ui.add_child(_label)
	_label.position.y = minf(run.H - 38.0, run.H - 15.0 - _label.get_combined_minimum_size().y)  # above the rim of the plate


## battle_hud_fx.gd (the boss plate) once run.gd has it; null before that and in the tests' small run.
func _hudfx() -> Node:
	return run.get("hudfx") as Node


## Two marks on the health bar where the next phases begin.
func _ensure_ticks() -> void:
	var bar := run.get("hud_boss") as ProgressBar
	if bar == null:
		return
	if _ticks.is_empty():
		for i in Moves.THRESHOLDS.size():
			var mark := ColorRect.new()
			mark.color = UI.GOLD_LIGHT
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.add_child(mark)
			_ticks.append(mark)
		var fx := _hudfx()
		if fx != null:
			fx.boss_ticks(PackedFloat32Array(Moves.THRESHOLDS))
	for i in _ticks.size():  # the bar is narrower on touch screens
		_ticks[i].position = Vector2(Moves.floor_for(i + 1, bar.custom_minimum_size.x) - 1.5, -3.0)
		_ticks[i].size = Vector2(3.0, bar.custom_minimum_size.y + 6.0)


func _clear_ticks() -> void:
	for mark in _ticks:
		if is_instance_valid(mark):
			mark.get_parent().remove_child(mark)
			mark.queue_free()
	_ticks.clear()


# ---------------------------------------------------------------- drawing (world coordinates, on top of units)
func overlay_active() -> bool:
	return _cap_t > 0.0 or _hold >= 0.0 or (_ship != null and is_instance_valid(_ship) and (state == "warn" or state == "act" or snag_warn > 0.0 or invuln_t > 0.0 or opening()))


func draw_overlay(o: Node2D) -> void:
	if _cap_t > 0.0:
		_draw_capture(o)
	elif _hold >= 0.0:  # where he fell
		DrawKit.inked_ring(o, _cap_pos, 84.0, UI.GOLD)
	if _ship == null or not is_instance_valid(_ship):
		return
	var p := _ship.position
	var red: Color = Pal.pick("bad", Color(0.85, 0.15, 0.1))
	if invuln_t > 0.0:
		DrawKit.inked_ring(o, p, _ship.radius + 20.0, UI.PAPER_LIGHT)
	if snag_warn > 0.0:
		var full := Moves.warn_time("burst", run.diff == "easy")
		_draw_burst(o, p, 1.0 - clampf(snag_warn / full, 0.0, 1.0), red, snag_warn <= CombatLogic.AIM_LOCK)
	if opening():
		DrawKit.good_ring(o, p, _ship.radius + 14.0, UI.GOLD)
		_draw_meter(o, p + Vector2(-60.0, -_ship.radius - 34.0), 120.0, t / t_full, UI.GOLD)
	var k := 1.0 - clampf(t / maxf(t_full, 0.01), 0.0, 1.0)  # how full the warning is
	var locked := t <= CombatLogic.AIM_LOCK
	if state == "warn":
		match move:
			"volley":
				for i in 3:
					DrawKit.warn_lane(o, p, aim.rotated(deg_to_rad(14.0 * (i - 1))), 520.0, 22.0, k, red, locked)
			"ram":
				DrawKit.warn_lane(o, p, aim, _ram_speed() * Moves.act_time("ram"), _ship.radius * 2.0, k, red, locked)
			"rain":
				for c in rain:
					DrawKit.warn_ring(o, c, RAIN_R, k, red, locked)
			"sweep":
				DrawKit.warn_ring(o, p, Moves.SWEEP_R, k, red, locked)
			"burst":
				_draw_burst(o, p, k, red, locked)
			"escort":
				for i in 2:
					DrawKit.warn_ring(o, p + Vector2(-30.0, -110.0 + 220.0 * i), 30.0, k, red, locked)
			"drum":  # hit him now to break the drum call
				DrawKit.good_ring(o, p, _ship.radius + 30.0, UI.GOLD)
				_draw_meter(o, p + Vector2(-50, -92), 100.0, k, UI.GOLD)
				_draw_meter(o, p + Vector2(-50, -76), 100.0, drum_taken / Moves.DRUM_INTERRUPT, red)
	elif state == "act" and move == "ram":
		DrawKit.warn_lane(o, p, aim, _ram_speed() * maxf(t, 0.0), _ship.radius * 2.0, 0.0, red, true)


## The ring of bolts to come: an arc everywhere except the safe gap, whose two sides are drawn outwards.
func _draw_burst(o: Node2D, p: Vector2, k: float, red: Color, locked: bool) -> void:
	var a := gap_center + Moves.BURST_SAFE * 0.5
	var b := gap_center + TAU - Moves.BURST_SAFE * 0.5
	DrawKit.warn_arc(o, p, 132.0, a, b, k, red, locked)
	for side: float in [a, b]:
		var d := Vector2.from_angle(side)
		DrawKit.inked_line(o, p + d * 80.0, p + d * 230.0, 4.0, red)


## A bar over the boss: dark track, then the filled part.
func _draw_meter(o: Node2D, left: Vector2, width: float, share: float, tone: Color) -> void:
	DrawKit.line_q(o, left - Vector2(2, 0), left + Vector2(width + 2.0, 0.0), 12.0, Color(UI.INK, 0.8))
	DrawKit.line_q(o, left, left + Vector2(width * clampf(share, 0.0, 1.0), 0.0), 8.0, tone)


func _draw_capture(o: Node2D) -> void:
	if _fled:  # runs off the field, fading
		var at_f := _cap_pos + Vector2(0.0, -FLEE_SPEED * (CAPTURE_SHOW - _cap_t))
		var alpha := clampf(_cap_t / CAPTURE_SHOW, 0.0, 1.0)
		var art: Variant = run.get("boss_art")
		if art != null and art.draw_still(o, at_f, _cap_h, alpha):
			return
		if _cap_tex != null:
			var fs := Vector2(_cap_tex.get_width(), _cap_tex.get_height()) * (_cap_h / float(_cap_tex.get_height()))
			o.draw_texture_rect(_cap_tex, Rect2(at_f - fs * 0.5, fs), false, Color(1, 1, 1, alpha))
		return
	if _cap_tex != null:
		var sz := Vector2(_cap_tex.get_width(), _cap_tex.get_height()) * (_cap_h / float(_cap_tex.get_height()))
		o.draw_set_transform(_cap_pos, _cap_rot, Vector2.ONE)
		o.draw_texture_rect(_cap_tex, Rect2(-sz * 0.5, sz), false)
		o.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	DrawKit.inked_ring(o, _cap_pos, 84.0, UI.GOLD)
	DrawKit.inked_ring(o, _cap_pos, 70.0, Color(0.6, 0.42, 0.2))
	var font: Font = UI.title_font()
	var text := Loc.t("bm_captured")
	var at := _cap_pos + Vector2(-120.0, -100.0)
	o.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 34, 10, UI.INK)
	o.draw_string(font, at + Vector2(2, 3), text, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 34, UI.RED)
	o.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 34, UI.GOLD)
