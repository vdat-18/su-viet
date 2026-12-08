extends Node2D
## Allied troops ("quân ta") that follow the hero's orders: follow / hold / charge.
## Spearmen (melee front line) and archers (ranged, stay behind). Owned and driven by run.gd:
##   army.setup(run, n) once, army.update(delta) every play frame, army.command("follow"|"hold"|"charge").

const SPEAR := "spear"
const ARCHER := "archer"
const FOLLOW_ENGAGE := 180.0     # follow: fight enemies this close, then go back to the slot
const FOLLOW_LEASH := 340.0      # follow: never fight further than this from the hero
const HOLD_CHASE := 140.0        # hold: never leave the line slot further than this
const CHARGE_ENGAGE := 900.0
const CHARGE_TIME := 3.0
const ARCHER_RANGE := 380.0
const HURT_CD := 0.7
const MAX_REINFORCE := 2

var run                      # the run.gd node; set before setup()
var allies: Array = []       # Ally (Unit) instances, team 0, kind "ally"
var mode := "follow"         # "follow" | "hold" | "charge"

var _start_count := 0
var _banner := Vector2.ZERO
var _has_banner := false
var _hold_dir := Vector2.RIGHT     # the line faces this way
var _hold_t := 0.0
var _form_ang := 0.0               # smoothed hero facing for follow slots
var _charge_t := 0.0
var _snd_cd := 0.0
var _ww := 1280.0
var _wh := 720.0
var _claims: Dictionary = {}       # enemy instance id -> number of allies targeting it
var _dmg_args := 3                 # argument count of run._damage_enemy (3 = supports from_ally)
var _time := 0.0


class Ally extends Unit:
	var role := "spear"
	var tgt = null                 # enemy Unit or null (untyped: it may be freed)
	var atk_cd := 0.0
	var retarget := 0.0
	var swing_t := 0.0
	var swing_dir := Vector2.RIGHT


# ---------------------------------------------------------------- public interface
func setup(run_node, count: int) -> void:
	run = run_node
	_start_count = maxi(0, count)
	_world_size()
	if run.has_method("_damage_enemy") and run.has_method("get_method_argument_count"):
		_dmg_args = int(run.get_method_argument_count("_damage_enemy"))
	var pl: Unit = run.player
	_form_ang = pl.heading if is_instance_valid(pl) else 0.0
	for i in _start_count:
		_spawn_ally(SPEAR if i % 3 != 2 else ARCHER, Vector2.ZERO)
	# put everyone on their follow slot straight away
	_place_on_slots()


func update(delta: float) -> void:
	if run == null:
		return
	_time += delta
	_world_size()
	var pl: Unit = run.player
	if not is_instance_valid(pl):
		return
	_snd_cd = maxf(0.0, _snd_cd - delta)
	_charge_t = maxf(0.0, _charge_t - delta)
	if pl.vel.length() > 40.0:
		_form_ang = lerp_angle(_form_ang, pl.vel.angle(), clampf(delta * 3.0, 0.0, 1.0))
	if mode == "hold":
		_update_hold_dir(delta)
	# who is already targeting whom (spreads targets out)
	_claims.clear()
	for a in allies:
		if _valid_enemy(a.tgt):
			var id: int = a.tgt.get_instance_id()
			_claims[id] = int(_claims.get(id, 0)) + 1
	var slots := _slots()
	var snapshot := allies.duplicate()
	for i in snapshot.size():
		var a: Ally = snapshot[i]
		if not is_instance_valid(a) or a.hp <= 0.0:
			continue
		_update_ally(a, slots.get(a.get_instance_id(), a.position), delta)
	_contacts()
	_separate(pl)
	for a in allies.duplicate():
		if is_instance_valid(a):
			_clamp(a)
	queue_redraw()


func command(cmd: String) -> void:
	if not (cmd in ["follow", "hold", "charge"]):
		return
	mode = cmd
	var pl: Unit = run.player if run else null
	var at := pl.position if is_instance_valid(pl) else Vector2(_ww * 0.5, _wh * 0.5)
	match cmd:
		"follow":
			_has_banner = false
			_say(at, {"vi": "Theo ta!", "en": "Follow me!"}, Color(0.6, 0.95, 0.55))
			Sfx.play("horn", 0.6, 1.15)
		"hold":
			_banner = Vector2(clampf(at.x, 40.0, _ww - 40.0), clampf(at.y, 60.0, _wh - 30.0))
			_has_banner = true
			var n := _nearest_enemy(_banner, 1e9)
			if n:
				_hold_dir = (n.position - _banner).normalized()
			elif is_instance_valid(pl):
				_hold_dir = Vector2.from_angle(pl.heading)
			_say(at, {"vi": "Giữ vững trận địa!", "en": "Hold the line!"}, Color(1.0, 0.85, 0.3))
			Sfx.play("horn", 0.7, 0.9)
			if run.has_method("_particle"):
				run._particle(_banner, Color(0.9, 0.2, 0.1, 0.9), 8)
		"charge":
			_has_banner = false
			_charge_t = CHARGE_TIME
			for a in allies:
				a.retarget = 0.0
				a.tgt = null
			_say(at, {"vi": "Xung phong!", "en": "Charge!"}, Color(1.0, 0.45, 0.3))
			Sfx.play("horn", 0.8, 1.3)
			Fx.shake(3.0)
	queue_redraw()


## Nearest living ally to p within max_d, or null. Enemies use it to pick targets.
func nearest_ally(p: Vector2, max_d: float):
	var best = null
	var bd := max_d * max_d
	for a in allies:
		if not is_instance_valid(a) or a.hp <= 0.0:
			continue
		var d := p.distance_squared_to(a.position)
		if d < bd:
			bd = d
			best = a
	return best


## An enemy projectile at pos (radius r) - returns true if an ally took the hit.
func hit_by_enemy_shot(pos: Vector2, r: float, dmg: float) -> bool:
	for a in allies:
		if not is_instance_valid(a) or a.hp <= 0.0:
			continue
		if pos.distance_to(a.position) < a.radius + r:
			damage_ally(a, dmg)
			return true
	return false


func alive_count() -> int:
	var n := 0
	for a in allies:
		if is_instance_valid(a) and a.hp > 0.0:
			n += 1
	return n


## Between waves: patch everyone up and send up to two fresh soldiers.
func on_wave_end() -> void:
	_charge_t = 0.0
	for a in allies:
		if is_instance_valid(a):
			a.hp = minf(a.max_hp, a.hp + a.max_hp * 0.4)
			a.tgt = null
	var missing := mini(MAX_REINFORCE, _start_count - alive_count())
	if missing <= 0:
		return
	var pl: Unit = run.player
	var back := -Vector2.from_angle(_form_ang)
	for i in missing:
		var archers := 0
		for a in allies:
			if a.role == ARCHER:
				archers += 1
		var role := ARCHER if archers < int(ceil((allies.size() + 1) / 3.0)) and allies.size() >= 2 else SPEAR
		var at: Vector2 = pl.position + back * 140.0 + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		var a := _spawn_ally(role, at)
		if run.has_method("_particle"):
			run._particle(a.position, Color(0.6, 1.0, 0.6, 0.9), 8)
	_say(pl.position, {"vi": "Tiếp viện +%d" % missing, "en": "Reinforcements +%d" % missing}, Color(0.6, 0.95, 0.55))


## Damage one ally (also usable by run.gd for special attacks).
func damage_ally(a: Unit, dmg: float) -> void:
	if not is_instance_valid(a) or a.hp <= 0.0:
		return
	a.hp -= dmg
	a.flash = 1.0
	if run.has_method("_particle"):
		run._particle(a.position, Color(0.9, 0.25, 0.15, 0.9), 3)
	if a.hp <= 0.0:
		_kill_ally(a)


# ---------------------------------------------------------------- spawning / death
func _spawn_ally(role: String, at: Vector2) -> Ally:
	var a := Ally.new()
	a.role = role
	a.team = 0
	a.kind = "ally"
	a.land = bool(run.land)
	a.max_hp = 55.0 if role == SPEAR else 40.0
	a.hp = a.max_hp
	a.speed = 205.0 if role == SPEAR else 190.0
	a.radius = 17.0
	a.contact_dmg = 0.0
	a.merit = 0
	var tx: Texture2D = null
	if a.land:
		tx = Fx.tex("spr_hero_land")
		a.tex_h = 58.0 if role == SPEAR else 54.0
		a.tint = Color(0.92, 1.0, 0.92) if role == SPEAR else Color(0.92, 0.96, 1.0)
	else:
		tx = Fx.tex("spr_player")
		a.tex_h = 56.0 if role == SPEAR else 52.0
		a.tint = Color(0.78, 1.0, 0.82) if role == SPEAR else Color(0.82, 0.94, 1.0)
	a.tex = tx  # Unit draws a circle when this is null
	if tx == null:
		a.tint = Color(0.35, 0.75, 0.4) if role == SPEAR else Color(0.35, 0.6, 0.85)
	var pl: Unit = run.player
	a.heading = pl.heading if is_instance_valid(pl) else 0.0
	a.position = at if at != Vector2.ZERO else (pl.position if is_instance_valid(pl) else Vector2(300, 360))
	a.atk_cd = randf_range(0.0, 0.6)
	a.retarget = randf_range(0.0, 0.25)
	_clamp(a)
	run.layer_units.add_child(a)
	allies.append(a)
	return a


func _kill_ally(a: Unit) -> void:
	allies.erase(a)
	if run.has_method("_particle"):
		run._particle(a.position, Color(0.45, 0.85, 0.45, 0.9), 10)
		run._particle(a.position, Color(0.85, 0.2, 0.1, 0.9), 6)
	if _snd_cd <= 0.0:
		Sfx.play("splash" if not bool(run.land) else "hurt", 0.4, 1.3)
		_snd_cd = 0.1
	a.queue_free()


func _place_on_slots() -> void:
	var slots := _slots()
	for a in allies:
		var p: Vector2 = slots.get(a.get_instance_id(), a.position)
		a.position = p + Vector2(randf_range(-8, 8), randf_range(-8, 8))
		_clamp(a)


# ---------------------------------------------------------------- formation
## Slot position for every ally (instance id -> world position) for the current order.
func _slots() -> Dictionary:
	var out := {}
	var spears: Array = []
	var archers: Array = []
	for a in allies:
		if not is_instance_valid(a):
			continue
		if a.role == ARCHER:
			archers.append(a)
		else:
			spears.append(a)
	var pl: Unit = run.player
	if mode == "hold" and _has_banner:
		var f := _hold_dir
		var s := f.orthogonal()
		for i in spears.size():
			var row := i / 6
			var in_row := mini(6, spears.size() - row * 6)
			var col := i % 6
			var lat := (col - (in_row - 1) * 0.5) * 58.0
			out[spears[i].get_instance_id()] = _banner + f * (45.0 - row * 55.0) + s * lat
		var back := 55.0 + maxf(0.0, ceil(spears.size() / 6.0) - 1.0) * 55.0
		for i in archers.size():
			var row := i / 5
			var in_row := mini(5, archers.size() - row * 5)
			var col := i % 5
			var lat := (col - (in_row - 1) * 0.5) * 64.0
			out[archers[i].get_instance_id()] = _banner - f * (back + row * 55.0) + s * lat
		return out
	# follow (and charge when there is nobody to charge): spearmen on the wings, archers behind
	var f2 := Vector2.from_angle(_form_ang)
	var s2 := f2.orthogonal()
	var c: Vector2 = pl.position if is_instance_valid(pl) else Vector2(_ww * 0.5, _wh * 0.5)
	for i in spears.size():
		var k := i / 2
		var side := -1.0 if i % 2 == 0 else 1.0
		out[spears[i].get_instance_id()] = c + s2 * side * (78.0 + k * 56.0) - f2 * (10.0 + k * 34.0)
	for i in archers.size():
		var row := i / 4
		var in_row := mini(4, archers.size() - row * 4)
		var col := i % 4
		var lat := (col - (in_row - 1) * 0.5) * 66.0
		out[archers[i].get_instance_id()] = c - f2 * (115.0 + row * 55.0) + s2 * lat
	return out


func _update_hold_dir(delta: float) -> void:
	_hold_t -= delta
	if _hold_t > 0.0:
		return
	_hold_t = 0.5
	var n := _nearest_enemy(_banner, 900.0)
	if n:
		var want := (n.position - _banner).normalized()
		_hold_dir = Vector2.from_angle(lerp_angle(_hold_dir.angle(), want.angle(), 0.5))


# ---------------------------------------------------------------- per-ally brain
func _update_ally(a: Ally, slot: Vector2, delta: float) -> void:
	a.atk_cd = maxf(0.0, a.atk_cd - delta)
	a.swing_t = maxf(0.0, a.swing_t - delta)
	a.hurt_cd = maxf(0.0, a.hurt_cd - delta)
	a.knock = a.knock.move_toward(Vector2.ZERO, 900.0 * delta)
	a.retarget -= delta
	if not _valid_enemy(a.tgt) or not _can_engage(a, a.tgt, slot):
		_unclaim(a)
		a.tgt = null
	if a.retarget <= 0.0:
		a.retarget = randf_range(0.25, 0.4)
		var t = _pick_target(a, slot)
		if t != a.tgt:
			_unclaim(a)
			a.tgt = t
			if t:
				var id: int = t.get_instance_id()
				_claims[id] = int(_claims.get(id, 0)) + 1
	var spd := a.speed
	var ter = run.get("terrain")
	if ter != null and ter.has_method("speed_mul"):
		spd *= float(ter.speed_mul(a.position))
	if _charge_t > 0.0 and mode == "charge":
		spd *= 1.6
	var desired := Vector2.ZERO
	var face_to := Vector2.ZERO
	if a.tgt:
		var e: Unit = a.tgt
		var to: Vector2 = e.position - a.position
		var dist := to.length()
		var dir := to / maxf(dist, 0.001)
		face_to = dir
		var goal: Vector2
		if a.role == SPEAR:
			var reach := a.radius + e.radius + 14.0
			goal = e.position - dir * (reach - 6.0)
			if dist < reach + 6.0 and a.atk_cd <= 0.0:
				_spear_hit(a, e, dir)
		else:
			goal = e.position - dir * 240.0
			if dist < 150.0:
				goal = a.position - dir * 80.0  # too close: step back
			if dist < ARCHER_RANGE and a.atk_cd <= 0.0:
				_shoot(a, e)
		match mode:
			"hold":
				goal = slot + (goal - slot).limit_length(HOLD_CHASE if a.role == SPEAR else 50.0)
			"follow":
				goal = slot + (goal - slot).limit_length(FOLLOW_ENGAGE + 60.0)
		desired = _arrive(a.position, goal, spd)
	else:
		var d := a.position.distance_to(slot)
		var catch_up := 1.35 if d > 220.0 else 1.0
		desired = _arrive(a.position, slot, spd * catch_up)
		if mode == "hold" and d < 20.0:
			face_to = _hold_dir
	a.vel = a.vel.move_toward(desired, 1500.0 * delta)
	a.position += (a.vel + a.knock) * delta
	if face_to != Vector2.ZERO:
		a.heading = lerp_angle(a.heading, face_to.angle(), clampf(delta * 10.0, 0.0, 1.0))
	elif a.vel.length() > 20.0:
		a.heading = lerp_angle(a.heading, a.vel.angle(), clampf(delta * 10.0, 0.0, 1.0))


func _arrive(from: Vector2, to: Vector2, spd: float) -> Vector2:
	var v := to - from
	var l := v.length()
	if l < 6.0:
		return Vector2.ZERO
	return v / l * spd * clampf(l / 70.0, 0.2, 1.0)


func _can_engage(a: Ally, e: Unit, slot: Vector2) -> bool:
	var pl: Unit = run.player
	match mode:
		"hold":
			var r := (HOLD_CHASE + a.radius + e.radius) if a.role == SPEAR else ARCHER_RANGE
			return e.position.distance_to(slot) < r
		"charge":
			return a.position.distance_to(e.position) < CHARGE_ENGAGE
	# follow
	var leash := FOLLOW_LEASH if a.role == SPEAR else FOLLOW_LEASH + 80.0
	if is_instance_valid(pl) and e.position.distance_to(pl.position) > leash:
		return false
	var eng := (FOLLOW_ENGAGE + e.radius) if a.role == SPEAR else ARCHER_RANGE - 40.0
	return a.position.distance_to(e.position) < eng


func _pick_target(a: Ally, slot: Vector2):
	var best = null
	var bc := 1e18
	var share := 110.0 if a.role == SPEAR else 45.0
	for e in run.enemies:
		if not _valid_enemy(e) or not _in_world(e.position):
			continue
		if not _can_engage(a, e, slot):
			continue
		var claims := int(_claims.get(e.get_instance_id(), 0))
		if e == a.tgt:
			claims -= 1
		var cost := a.position.distance_to(e.position) + share * float(maxi(claims, 0))
		if e.is_boss:
			cost += 60.0  # prefer the boss's escorts a little; the hero handles the boss
		if cost < bc:
			bc = cost
			best = e
	return best


func _unclaim(a: Ally) -> void:
	if a.tgt == null or not is_instance_valid(a.tgt):
		return
	var id: int = a.tgt.get_instance_id()
	if _claims.has(id):
		_claims[id] = maxi(0, int(_claims[id]) - 1)


func _valid_enemy(e) -> bool:
	return e != null and is_instance_valid(e) and not e.is_queued_for_deletion() and e.hp > 0.0 and not bool(e.get_meta("routing", false))


func _in_world(p: Vector2) -> bool:
	return p.x > -10.0 and p.x < _ww + 10.0 and p.y > -10.0 and p.y < _wh + 10.0


func _nearest_enemy(p: Vector2, max_d: float) -> Unit:
	var best: Unit = null
	var bd := max_d * max_d
	for e in run.enemies:
		if not _valid_enemy(e):
			continue
		var d := p.distance_squared_to(e.position)
		if d < bd:
			bd = d
			best = e
	return best


# ---------------------------------------------------------------- attacks
func _spear_hit(a: Ally, e: Unit, dir: Vector2) -> void:
	a.atk_cd = randf_range(0.75, 0.95)
	a.swing_t = 0.16
	a.swing_dir = dir
	if not e.is_boss:
		e.knock += dir * (50.0 if e.kind == "heavy" else 130.0)
	if _snd_cd <= 0.0:
		Sfx.play("swing", 0.3, randf_range(1.1, 1.3))
		_snd_cd = 0.12
	_hit_enemy(e, 7.0)


func _shoot(a: Ally, e: Unit) -> void:
	a.atk_cd = randf_range(1.2, 1.45)
	# lead the target a little
	var t := a.position.distance_to(e.position) / 620.0
	var aim: Vector2 = e.position + e.vel * t * 0.6
	var dir := (aim - a.position).normalized().rotated(randf_range(-0.05, 0.05))
	var p := Proj.new()
	p.team = 0
	p.position = a.position + dir * 18.0
	p.vel = dir * 620.0
	p.dmg = 6.0
	p.life = 0.75
	p.pierce = 0
	p.length = 26.0
	p.radius = 9.0
	p.color = Color("2e4a22")
	p.set_meta("ally", true)  # run.gd may use this to pass from_ally to _damage_enemy
	run.layer_proj.add_child(p)
	run.projs.append(p)
	if _snd_cd <= 0.0:
		Sfx.play("shoot", 0.3, 1.25)
		_snd_cd = 0.12


func _hit_enemy(e: Unit, dmg: float) -> void:
	if _dmg_args >= 3:
		run._damage_enemy(e, dmg, true)
	else:
		run._damage_enemy(e, dmg)


# ---------------------------------------------------------------- physics
## Contact damage from enemies, and allies body-block enemies (a spear wall holds a road).
func _contacts() -> void:
	for a in allies.duplicate():
		if not is_instance_valid(a) or a.hp <= 0.0:
			continue
		for e in run.enemies:
			if not is_instance_valid(e) or e.hp <= 0.0 or bool(e.get_meta("routing", false)):
				continue
			var dv: Vector2 = a.position - e.position
			var m: float = a.radius + e.radius * 0.8
			var d2 := dv.length_squared()
			if d2 >= m * m:
				continue
			var d := sqrt(d2)
			if e.spawn_t <= 0.0 and a.hurt_cd <= 0.0:
				a.hurt_cd = HURT_CD
				damage_ally(a, e.contact_dmg * (0.6 if bool(run.get("assist")) else 1.0))
				if a.hp <= 0.0:
					break
			if d < 0.01:
				dv = Vector2.RIGHT.rotated(randf() * TAU)
				d = 1.0
			var push: Vector2 = dv / d * (m - d)
			var ew := 0.4
			if e.is_boss or e.is_stuck():
				ew = 0.0
			elif e.kind == "heavy":
				ew = 0.15
			a.position += push * (1.0 - ew)
			e.position -= push * ew


func _separate(pl: Unit) -> void:
	var n := allies.size()
	for i in n:
		var a: Unit = allies[i]
		for j in range(i + 1, n):
			var b: Unit = allies[j]
			var dv := a.position - b.position
			var m := (a.radius + b.radius) * 1.15
			var d2 := dv.length_squared()
			if d2 < m * m:
				var d := sqrt(d2)
				if d < 0.01:
					dv = Vector2.RIGHT.rotated(randf() * TAU)
					d = 1.0
				var push := dv / d * (m - d) * 0.5
				a.position += push
				b.position -= push
		# never stand on the hero
		if is_instance_valid(pl):
			var dp := a.position - pl.position
			var mp := a.radius + pl.radius + 6.0
			if dp.length_squared() < mp * mp:
				var dd := maxf(dp.length(), 0.01)
				a.position += dp / dd * (mp - dd) if dd > 0.01 else Vector2(0, mp)


func _clamp(a: Unit) -> void:
	var ter = run.get("terrain")
	if ter != null and ter.has_method("push_out"):
		a.position = ter.push_out(a.position, a.radius)
	if not bool(run.land) and run.has_method("_clamp_to_water"):
		run._clamp_to_water(a)  # river banks
	a.position.x = clampf(a.position.x, 30.0, _ww - 30.0)
	a.position.y = clampf(a.position.y, 30.0, _wh - 30.0)


func _world_size() -> void:
	var w = run.get("WW")
	var h = run.get("WH")
	_ww = float(w) if w != null else 1280.0
	_wh = float(h) if h != null else 720.0


func _say(at: Vector2, d: Dictionary, col: Color) -> void:
	if run and run.has_method("_float_text"):
		run._float_text(at + Vector2(-40, -70), Loc.pick(d), col)


# ---------------------------------------------------------------- drawing (above the battlefield)
func _draw() -> void:
	if run == null:
		return
	var pl: Unit = run.player
	var is_land := bool(run.land)
	if mode == "hold" and _has_banner:
		if is_instance_valid(pl):
			draw_dashed_line(pl.position, _banner, Color(1.0, 0.85, 0.3, 0.35), 3.0, 14.0)
		draw_arc(_banner, HOLD_CHASE + 40.0, 0.0, TAU, 48, Color(0.95, 0.25, 0.15, 0.18), 4.0)
		_draw_banner(_banner)
	var ring := Color(0.3, 0.95, 0.35, 0.8)
	for a in allies:
		if not is_instance_valid(a):
			continue
		if is_land:
			draw_set_transform(a.position + Vector2(0, a.tex_h * 0.44), 0.0, Vector2(1.0, 0.38))
			draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 28, ring, 6.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_arc(a.position, a.radius + 12.0, 0.0, TAU, 28, Color(ring, 0.6), 3.0)
		# small red pennant above the head: "one of ours"
		var hp_top: Vector2 = a.position + Vector2(26.0, -a.tex_h * 0.5 + 2.0)
		draw_line(hp_top, hp_top + Vector2(0, -22), Color(0.3, 0.18, 0.08), 3.0)
		var wv := sin(_time * 7.0 + a.position.x * 0.05) * 2.5
		draw_colored_polygon(PackedVector2Array([hp_top + Vector2(0, -22), hp_top + Vector2(16, -17 + wv), hp_top + Vector2(0, -12)]), Color(0.88, 0.12, 0.1))
		if a.role == ARCHER:
			# small bow mark so children can tell archers from spearmen
			var bp: Vector2 = a.position + Vector2(-a.tex_h * 0.38, -a.tex_h * 0.38)
			draw_arc(bp, 9.0, -PI * 0.5 - 1.0, -PI * 0.5 + 1.0, 10, Color(0.35, 0.22, 0.1), 3.0)
			draw_line(bp + Vector2.from_angle(-PI * 0.5 - 1.0) * 9.0, bp + Vector2.from_angle(-PI * 0.5 + 1.0) * 9.0, Color(0.95, 0.95, 0.9), 1.5)
		if a.swing_t > 0.0:
			# spear thrust
			var k: float = 1.0 - a.swing_t / 0.16
			var tip: Vector2 = a.position + a.swing_dir * (20.0 + 30.0 * sin(k * PI))
			draw_line(a.position + a.swing_dir * 6.0, tip, Color(0.45, 0.28, 0.12), 4.0)
			draw_colored_polygon(PackedVector2Array([tip + a.swing_dir * 10.0, tip + a.swing_dir.orthogonal() * 5.0, tip - a.swing_dir.orthogonal() * 5.0]), Color(0.85, 0.85, 0.8))
		if mode == "charge" and _charge_t > 0.0 and int(_time * 8.0) % 2 == 0:
			draw_arc(a.position, a.radius + 18.0, 0.0, TAU, 20, Color(1.0, 0.4, 0.2, 0.5), 3.0)


func _draw_banner(p: Vector2) -> void:
	var top := p + Vector2(0, -96)
	# base + shadow
	draw_set_transform(p, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 20.0, Color(0.1, 0.06, 0.02, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_line(p, top + Vector2(0, -6), Color(0.15, 0.08, 0.03), 9.0)
	draw_line(p, top + Vector2(0, -6), Color(0.5, 0.32, 0.14), 5.0)
	draw_circle(top + Vector2(0, -8), 6.0, Color(1.0, 0.82, 0.3))
	# waving red flag
	var w := 66.0
	var h := 44.0
	var pts := PackedVector2Array()
	var n := 8
	for i in n + 1:
		var x := w * i / float(n)
		pts.append(top + Vector2(x, sin(_time * 6.0 - x * 0.09) * 5.0 * (x / w)))
	for i in range(n, -1, -1):
		var x := w * i / float(n)
		pts.append(top + Vector2(x, h + sin(_time * 6.0 - x * 0.09) * 5.0 * (x / w)))
	draw_colored_polygon(pts, Color(0.86, 0.12, 0.1))
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(1.0, 0.82, 0.3), 3.0)
	# a gold disc in the middle of the flag
	var mid := top + Vector2(w * 0.5, h * 0.5 + sin(_time * 6.0 - w * 0.045) * 2.5)
	draw_circle(mid, 9.0, Color(1.0, 0.82, 0.3))
