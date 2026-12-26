extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## "Chiến đấu hai người": the second hero, driven by a second keyboard cluster or gamepad device 1 (or by a small
## scripted AI when run.bot is on). Attached by src/game/run.gd only when co-op is on (Save "coop", args.coop or --coop)
## and the battle is an ordinary campaign battle. Pure rules live in src/core/coop_logic.gd; strings in src/data/ui/coop.json.
## Hooks called from run.gd: update(delta), camera(delta), pick_goal(e), contact(e), hit_by_shot(p), picker_pos(p),
## p1_down(), both_down(), draw_tag(o). Everything is skipped when `run.coop` is null (single player is unchanged).

const Logic := preload("res://src/core/coop_logic.gd")
const Pal := preload("res://src/core/palette.gd")
const Keymap := preload("res://src/core/keymap.gd")
const Steer := preload("res://src/core/steer.gd")
const CL := preload("res://src/core/combat_logic.gd")
const TINT := Color(0.55, 0.8, 1.0)
const RING := Color(0.35, 0.7, 1.0)

var run
var unit: Unit = null
var hp_label: Label = null
var steer := Steer.new(&"p2_left", &"p2_right", &"p2_up", &"p2_down")
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.ZERO
var dodged := false     # perfect dodge already rewarded during this dash
var atk_cd := 0.0
var swing_t := 0.0
var swing_dir := Vector2.RIGHT
var rev1 := 0.0        # revive progress of player 1 (helped by player 2)
var rev2 := 0.0        # revive progress of player 2 (helped by player 1)
var _prev_pad_dash := false
var _p1_was_down := false
var _p2_was_down := false
var sp_t := 0.0        # spear charge (special) time left
var sp_dir := Vector2.ZERO
var sp_from := Vector2.ZERO
var sp_hit: Array[int] = []
var _prev_pad_special := false
var _sp_info := {"src": "special", "finisher": false, "dash_strike": false}  # no "meter": specials do not refill themselves


func setup(run_node) -> void:
	run = run_node
	Keymap.apply_coop()
	unit = Unit.new()
	unit.team = 0
	unit.kind = "player2"
	unit.max_hp = run.player.max_hp
	unit.hp = unit.max_hp
	unit.radius = 22.0
	unit.speed = 255.0
	unit.tex_h = run.player.tex_h
	unit.land = run.land
	unit.tex = run.player.tex
	unit.tint = TINT
	unit.position = run.player.position + Vector2(0, 80)
	if run.terrain:
		unit.position = run.terrain.push_out(unit.position, unit.radius * 0.8)
	run.layer_units.add_child(unit)
	_build_hud()
	if run.bot:
		print("BOT coop on")


## Leave two-player mode before the battle has started (briefing chip off).
func remove() -> void:
	if unit != null:
		unit.queue_free()
	if hp_label != null:
		hp_label.queue_free()
	run.player.modulate.a = 1.0
	if run.cam:
		run.cam.zoom = Vector2.ONE
	queue_free()


func _exit_tree() -> void:
	Keymap.apply_saved()  # back to the one-player layout (P1 gets the arrow keys / right Shift again)


func _build_hud() -> void:
	if run.ui == null:
		return
	hp_label = UI.label("", 22, Color(0.75, 0.9, 1.0), HORIZONTAL_ALIGNMENT_CENTER, false)
	hp_label.add_theme_font_override("font", UI.FONT_STRONG)
	hp_label.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02))
	hp_label.add_theme_constant_override("outline_size", 6)
	hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hp_label.offset_top = 6.0
	hp_label.offset_left = -200.0
	hp_label.offset_right = 200.0
	run.ui.add_child(hp_label)


# ---------------------------------------------------------------- state queries (used by run.gd)
func p1_down() -> bool:
	return Logic.is_down(run.player.hp)


func p2_down() -> bool:
	return unit != null and Logic.is_down(unit.hp)


func both_down() -> bool:
	return Logic.team_lost(run.player.hp, unit.hp if unit else 0.0)


## The hero an enemy chases. Enemies choose the nearer standing hero and keep it unless the other is clearly closer.
func pick_goal(e: Unit) -> Node2D:
	if unit == null:
		return run.player
	var cur := int(e.get_meta("cp_t", -1))
	var t := Logic.pick_target(e.position, run.player.position, p1_down(), unit.position, p2_down(), cur)
	e.set_meta("cp_t", t)
	return unit if t == 1 else run.player


## Where a pickup is collected from: the standing hero nearer to it.
func picker_pos(at: Vector2) -> Vector2:
	var n := Logic.nearer(at, run.player.position, p1_down(), unit.position, p2_down())
	return unit.position if n == 1 else run.player.position


## Enemy body touches player 2. Called by run._update_enemies for every enemy.
func contact(e: Unit) -> void:
	if unit == null or p2_down() or e.spawn_t > 0.0:
		return
	if unit.position.distance_to(e.position) < unit.radius + e.radius * 0.8:
		hurt(e.contact_dmg * run._lunge_hit(e) * float(run.dm["damage"]) * (run.HELPER_DMG if run.helper else 1.0))
		if e.charge_t > 0.0:
			e.charge_t = 0.0


## An enemy shot reaching player 2: true when it was used up.
func hit_by_shot(p) -> bool:
	if unit == null or p2_down():
		return false
	var from: Vector2 = p.position if p.prev == Vector2.INF else p.prev  # the whole step, as for player 1
	if Geometry2D.get_closest_point_to_segment(unit.position, from, p.position).distance_to(unit.position) < unit.radius + p.radius:
		var cv: float = run.terrain.cover(unit.position) if run.terrain else 0.0
		hurt(p.dmg * (1.0 - cv))
		return true
	return false


func hurt(dmg: float) -> void:
	if p2_down():
		return
	if dash_t > 0.0:  # as for player 1: a dash blocks, and early in it that is a perfect dodge
		if CL.is_perfect(dash_t) and not dodged:
			_perfect_dodge()
		return
	if unit.hurt_cd > 0.0 or unit.immune_t > 0.0:
		return
	unit.hp -= dmg
	unit.hurt_cd = 0.7
	unit.flash = 1.0
	Fx.shake(4.0)
	Sfx.play("hurt")
	run._float_text(unit.position, "-%d" % int(dmg), Pal.pick("bad", UI.RED))
	run._particle(unit.position, Color(Pal.pick("bad", Color(0.9, 0.2, 0.1)), 0.9), 6)
	if unit.hp <= 0.0:
		unit.hp = 0.0
		unit.vel = Vector2.ZERO


## Counts for the "dodge" skill goal, merit, the results screen and the shared meter. Boons and the counter strike
## stay player 1's: they act on his own position and weapon.
func _perfect_dodge() -> void:
	dodged = true
	if run.bot:
		print("BOT coop perfect_dodge")
	run.run_merit += 1
	run.perfect_dodges += 1
	run._gain_meter(float(CL.GAIN["dodge"]))
	if run.side != null:
		run.side.on_perfect_dodge()
	run._float_text(unit.position + Vector2(-30, -40), Loc.t("perfect_dodge"), UI.GOLD)
	run._particle(unit.position, Color(1.0, 0.9, 0.4, 1.0), 10)
	Sfx.play("perfect_dodge")


# ---------------------------------------------------------------- per frame
func update(delta: float) -> void:
	if unit == null:
		return
	unit.hurt_cd = maxf(0.0, unit.hurt_cd - delta)
	unit.immune_t = maxf(0.0, unit.immune_t - delta)
	atk_cd = maxf(0.0, atk_cd - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	swing_t = maxf(0.0, swing_t - delta)
	_revive(delta)
	if p2_down():
		unit.vel = Vector2.ZERO
		unit.modulate.a = 0.45
		sp_t = 0.0
	else:
		unit.modulate.a = 1.0
		_drive(delta)
	run.player.modulate.a = 0.45 if p1_down() else 1.0
	unit.position = Logic.tether(run.player.position, unit.position)
	_update_hud()


func _revive(delta: float) -> void:
	var near := Logic.near_enough(run.player.position, unit.position)
	var d1 := p1_down()
	var d2 := p2_down()
	rev1 = Logic.revive_step(rev1, d1 and not d2 and near, delta) if d1 else 0.0
	rev2 = Logic.revive_step(rev2, d2 and not d1 and near, delta) if d2 else 0.0
	if d1 and Logic.revived(rev1):
		run.player.hp = run.player.max_hp * Logic.REVIVE_HP
		run.player.immune_t = Logic.REVIVE_IMMUNE
		run.player.hurt_cd = 0.7
		rev1 = 0.0
		_revived_fx(run.player.position)
	if d2 and Logic.revived(rev2):
		unit.hp = unit.max_hp * Logic.REVIVE_HP
		unit.immune_t = Logic.REVIVE_IMMUNE
		unit.hurt_cd = 0.7
		rev2 = 0.0
		_revived_fx(unit.position)
	if run.bot and ((d1 and not _p1_was_down) or (d2 and not _p2_was_down)):
		print("BOT coop down p1=%s p2=%s t=%.0f" % [d1, d2, run.time_total])
	if d1 and not _p1_was_down:
		run._float_text(run.player.position, Loc.t("cp_p1") + " " + Loc.t("cp_down"), UI.RED)
	if d2 and not _p2_was_down:
		run._float_text(unit.position, Loc.t("cp_p2") + " " + Loc.t("cp_down"), UI.RED)
	_p1_was_down = d1
	_p2_was_down = d2


func _revived_fx(at: Vector2) -> void:
	if run.bot:
		print("BOT coop revive t=%.0f" % run.time_total)
	run._float_text(at, Loc.t("cp_revived"), Pal.pick("ok", UI.GREEN))
	run._particle(at, Color(Pal.pick("ok", Color(0.6, 1.0, 0.7)), 0.9), 12)
	Sfx.play("upgrade", 0.7, 1.2)


## Player 2's input this frame: {"move", "attack", "dash"}.
func _read() -> Dictionary:
	if run.bot:
		var pts: Array = []
		for e in run.enemies:
			if is_instance_valid(e) and e.spawn_t <= 0.0:
				pts.append(e.position)
		return Logic.bot_plan(unit.position, run.player.position, p1_down(), pts)
	var mv := steer.read()
	var atk := Input.is_action_pressed("p2_attack")
	var dsh := Input.is_action_just_pressed("p2_dash")
	var spc := Input.is_action_just_pressed("p2_special")
	if 1 in Input.get_connected_joypads():  # gamepad device 1 is player 2 (device 0 stays with player 1)
		var st := Logic.stick_vector(Input.get_joy_axis(1, JOY_AXIS_LEFT_X), Input.get_joy_axis(1, JOY_AXIS_LEFT_Y))
		if st.length() > mv.length():
			mv = st
		atk = atk or Input.is_joy_button_pressed(1, JOY_BUTTON_X)
		var pd := Input.is_joy_button_pressed(1, JOY_BUTTON_A)
		dsh = dsh or (pd and not _prev_pad_dash)
		_prev_pad_dash = pd
		var ps := Input.get_joy_axis(1, JOY_AXIS_TRIGGER_RIGHT) > 0.5
		spc = spc or (ps and not _prev_pad_special)
		_prev_pad_special = ps
	return {"move": mv, "attack": atk, "dash": dsh, "special": spc}


func _drive(delta: float) -> void:
	var inp := _read()
	var mv: Vector2 = inp["move"]
	var spd: float = unit.speed * float(run.mods["speed"]) * (1.25 if run.haste_t > 0.0 else 1.0)
	if sp_t > 0.0:
		_lunge(delta)
		return
	if run.terrain and dash_t <= 0.0:
		spd *= run.terrain.speed_mul(unit.position)
	if dash_t > 0.0:
		dash_t -= delta
		unit.vel = dash_dir * 720.0
		unit.immune_t = maxf(unit.immune_t, 0.2)
	else:
		unit.vel = Steer.velocity(unit.vel, mv * spd if mv.length() > 0.05 else Vector2.ZERO, spd, not unit.land, delta)
		if bool(inp["dash"]) and dash_cd <= 0.0:
			dash_dir = (mv if mv.length() > 0.2 else Vector2.RIGHT.rotated(unit.heading)).normalized()
			dash_t = 0.2
			dodged = false
			dash_cd = 1.1 * float(run.mods["dash_cd"])
			Sfx.play("dash")
	var from := unit.position
	var at := from + unit.vel * delta
	if run.terrain:
		var free := at
		at = run.terrain.push_out(at, unit.radius * 0.8)
		if at != free and dash_t <= 0.0:
			at = steer.slip(run.terrain, from, at, mv * spd, unit.radius * 0.8, delta)
	unit.position = at
	run._clamp_to_water(unit)
	if unit.vel.length() > 20.0:
		unit.heading = lerp_angle(unit.heading, unit.vel.angle(), 1.0 - exp(-20.0 * delta))
	if bool(inp.get("special", run.bot and bool(inp["attack"]))) and CL.meter_full(run.meter) and dash_t <= 0.0 \
			and run._seal_t <= 0.0:  # as for player 1: not wasted on an empty field
		use_special()
		return
	if (bool(inp["attack"]) or run.auto_attack) and atk_cd <= 0.0 and dash_t <= 0.0:
		_attack(bool(inp["attack"]))


func _nearest(p: Vector2) -> Unit:
	var best: Unit = null
	var bd := 1e18
	for e in run.enemies:
		if not is_instance_valid(e) or e.spawn_t > 0.0:
			continue
		var d := p.distance_squared_to(e.position)
		if d < bd:
			bd = d
			best = e
	return best


## Swing / shoot at the nearest enemy (player 2 has no mouse; a gamepad right stick can aim). Same weapon and upgrades as player 1.
func _attack(pressed: bool) -> void:
	var w: Dictionary = run.WEAPONS[run.weapon]
	var n := _nearest(unit.position)
	var dir := Vector2.RIGHT.rotated(unit.heading)
	if n != null:
		dir = (n.position - unit.position).normalized()
	elif not pressed:
		return  # auto-attack with nothing to hit
	if not run.bot and 1 in Input.get_connected_joypads():
		var aim := Vector2(Input.get_joy_axis(1, JOY_AXIS_RIGHT_X), Input.get_joy_axis(1, JOY_AXIS_RIGHT_Y))
		if aim.length() > 0.4:
			dir = aim.normalized()
	unit.heading = lerp_angle(unit.heading, dir.angle(), 0.5)
	atk_cd = float(w["rate"])
	# normal hits charge the shared special meter, like player 1's
	var info := {"src": "melee" if w["melee"] else "arrow", "finisher": false, "dash_strike": false, "meter": true}
	if w["melee"]:
		swing_t = 0.18
		swing_dir = dir
		Sfx.play("swing")
		var r := 105.0 * float(run.mods["melee_r"])
		var hit_any := false
		for e in run.enemies.duplicate():
			if not is_instance_valid(e):
				continue
			var rel: Vector2 = e.position - unit.position
			if rel.length() < r + e.radius and absf(angle_difference(dir.angle(), rel.angle())) < deg_to_rad(80.0):
				var resist := 0.35 if e.kind == "heavy" or e.is_boss else 1.0
				e.knock = rel.normalized() * 380.0 * resist
				run._damage_enemy(e, float(w["dmg"]) * float(run.mods["dmg"]), false, false, info, unit.position - e.position)  # P2's side, for the shield guard
				hit_any = true
		if hit_any:
			Fx.hitstop(0.035)
	else:
		Sfx.play("shoot", 0.7, 1.0 if run.weapon == "cung" else 0.8)
		var shots := 1 + int(run.mods["multishot"])
		for i in shots:
			var off := (i - (shots - 1) * 0.5) * deg_to_rad(9.0)
			var p := Proj.new()
			p.team = 0
			p.position = unit.position + dir * 26.0
			p.vel = dir.rotated(off) * float(w["speed"])
			p.dmg = float(w["dmg"]) * float(run.mods["dmg"])
			p.life = float(w["life"])
			p.pierce = int(w["pierce"]) + int(run.mods["pierce"])
			p.length = 34.0 if run.weapon == "cung" else 52.0
			p.radius = 10.0 if run.weapon == "cung" else 14.0
			p.set_meta("info", info)
			run.layer_proj.add_child(p)
			run.projs.append(p)


## Player 2's special: the same move as player 1's (by weapon), paid from the team's shared meter (run.meter).
func use_special() -> void:
	run.meter = 0.0
	run.specials += 1
	run._hook("on_special", [run.weapon])
	if run.bot:
		print("BOT coop special w=%s t=%.0f" % [run.weapon, run.time_total])
	var n := _nearest(unit.position)
	var dir := (n.position - unit.position).normalized() if n != null else Vector2.RIGHT.rotated(unit.heading)
	unit.heading = dir.angle()
	run._float_text(unit.position + Vector2(-40, -70), Loc.t("cmb_sp_" + run.weapon), UI.GOLD)
	Sfx.play("upgrade", 0.8, 0.7)
	match run.weapon:
		"cung":
			var arc := deg_to_rad(CL.ARROW_ARC_DEG)
			for i in CL.ARROWS:
				var p := Proj.new()
				p.team = 0
				p.position = unit.position + dir * 26.0
				p.vel = dir.rotated(-arc * 0.5 + arc * i / float(CL.ARROWS - 1)) * float(run.WEAPONS["cung"]["speed"])
				p.dmg = CL.ARROW_DMG * float(run.mods["dmg"])
				p.life = maxf(float(run.WEAPONS["cung"]["life"]), 0.6)
				p.radius = 10.0
				p.pierce = 1
				p.color = Color(0.95, 0.68, 0.1)
				p.set_meta("info", _sp_info)
				run.layer_proj.add_child(p)
				run.projs.append(p)
			Sfx.play("shoot", 1.0, 0.6)
		"giao":
			sp_t = CL.LUNGE_TIME
			sp_dir = dir
			sp_from = unit.position
			sp_hit.clear()
			unit.immune_t = maxf(unit.immune_t, CL.LUNGE_TIME + 0.05)
			Sfx.play("dash", 1.0, 0.7)
		"cheo":
			swing_t = 0.18
			swing_dir = dir
			Sfx.play("swing", 1.0, 0.6)
			Fx.shake(8.0)
			for pr in run.projs:  # the sweep knocks enemy bolts out of the air
				if pr.team != 0 and pr.position.distance_to(unit.position) < CL.SWEEP_ERASE_R:
					pr.life = 0.0
			var kb := CL.SWEEP_KNOCK * float(run._boon("knock_mul", 1.0))
			for e in run.enemies.duplicate():
				var rel: Vector2 = e.position - unit.position
				if rel.length() < CL.SWEEP_R + e.radius:
					e.knock = rel.normalized() * kb * (CL.BOSS_KNOCK if e.is_boss else 1.0)
					run._damage_enemy(e, CL.SWEEP_DMG * float(run.mods["dmg"]), false, false, _sp_info)


func _lunge(delta: float) -> void:
	var step := minf(delta, sp_t)
	sp_t -= delta
	unit.vel = sp_dir * (CL.LUNGE_DIST / CL.LUNGE_TIME)
	unit.position += unit.vel * step
	if run.terrain:
		unit.position = run.terrain.push_out(unit.position, unit.radius * 0.8)
	run._clamp_to_water(unit)
	var kb := CL.LUNGE_KNOCK * float(run._boon("knock_mul", 1.0))
	var i: int = run.enemies.size() - 1
	while i >= 0:  # backwards: a kill removes the enemy from the list
		if i < run.enemies.size():
			var e: Unit = run.enemies[i]
			if is_instance_valid(e) and not sp_hit.has(e.get_instance_id()):
				var near := Geometry2D.get_closest_point_to_segment(e.position, sp_from, unit.position)
				if near.distance_to(e.position) <= e.radius + CL.LUNGE_REACH:
					sp_hit.append(e.get_instance_id())
					var side := 1.0 if (e.position - near).dot(sp_dir.orthogonal()) >= 0.0 else -1.0
					e.knock = sp_dir.orthogonal() * side * kb * (CL.BOSS_KNOCK if e.is_boss else 1.0)
					run._damage_enemy(e, CL.LUNGE_DMG * float(run.mods["dmg"]), false, false, _sp_info)
		i -= 1
	if sp_t <= 0.0:
		unit.vel = sp_dir * unit.speed * 0.5


## Camera follows the middle of the two heroes and zooms out (down to 0.6) when they are apart. Only on big battlefields:
## on a one-screen field the camera is fixed anyway.
func camera(delta: float) -> void:
	var f: Dictionary
	if p1_down() and not p2_down():
		f = Logic.frame_one(unit.position)
	elif p2_down() and not p1_down():
		f = Logic.frame_one(run.player.position)
	else:
		f = Logic.frame(run.player.position, unit.position, Vector2(run.W, run.H))
	run.cam.position = f["center"]
	if run.WW > run.W or run.WH > run.H:
		var z := lerpf(run.cam.zoom.x, float(f["zoom"]), clampf(delta * 3.0, 0.0, 1.0))
		run.cam.zoom = Vector2(z, z)


func _update_hud() -> void:
	if hp_label == null:
		return
	var s := Loc.t("cp_hud") % [int(unit.hp), int(unit.max_hp)]
	if p2_down():
		s += "  " + Loc.t("cp_down")
	if rev1 > 0.0:
		s += "  " + Loc.t("cp_p1") + " " + Loc.t("cp_reviving") % (Logic.REVIVE_TIME - rev1)
	elif rev2 > 0.0:
		s += "  " + Loc.t("cp_p2") + " " + Loc.t("cp_reviving") % (Logic.REVIVE_TIME - rev2)
	hp_label.text = s


## Name tags, a coloured ring under each hero, the revive progress and player 2's swing (drawn by run.draw_overlay).
func draw_tag(o: Node2D) -> void:
	if unit == null:
		return
	var f: Font = ThemeDB.fallback_font
	_tag(o, f, run.player, Loc.t("cp_p1"), UI.GOLD, p1_down(), rev1)
	_tag(o, f, unit, Loc.t("cp_p2"), RING, p2_down(), rev2)
	if swing_t > 0.0:
		var a := swing_dir.angle()
		DrawKit.arc(o, unit.position, 70.0, a - deg_to_rad(70.0), a + deg_to_rad(70.0), 16, Color(0.7, 0.9, 1.0, swing_t * 4.0), 8.0)


func _tag(o: Node2D, f: Font, u: Unit, name: String, col: Color, down: bool, rev: float) -> void:
	var at := u.position + Vector2(-f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x * 0.5, -u.tex_h * 0.5 - 20.0)
	DrawKit.circle_line(o, u.position + Vector2(0, u.tex_h * 0.3), u.radius + 8.0, Color(col, 0.9), 4.0, 28)
	o.draw_string_outline(f, at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0.1, 0.05, 0.02))
	o.draw_string(f, at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col)
	if down:
		DrawKit.circle_line(o, u.position, Logic.REVIVE_RANGE, Color(Pal.pick("ok", Color(0.5, 1.0, 0.6)), 0.5), 3.0, 40)
		if rev > 0.0:
			DrawKit.arc(o, u.position, u.radius + 18.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(rev / Logic.REVIVE_TIME, 0.0, 1.0), 32, Pal.pick("ok", Color(0.5, 1.0, 0.6)), 7.0)
