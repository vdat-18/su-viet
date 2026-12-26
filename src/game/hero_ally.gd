extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## One historical ally who walks beside the hero and uses one skill on a cooldown.
## Data: "heroes" in src/data/army_types.json. A hero only joins in their own episode(s), after
## one of them has been completed (or with "unlock all"). Enemies do not target them.
## Debug: --hero after "--" brings the hero along even if still locked.

var run
var data: Dictionary = {}
var unit: Unit = null
var _cd := 5.0
var _fx_t := 0.0
var _fx_at := Vector2.ZERO


static func all() -> Array:
	var f := FileAccess.open("res://src/data/army_types.json", FileAccess.READ)
	if f == null:
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d.get("heroes", []) if d is Dictionary else []


static func unlocked(h: Dictionary) -> bool:
	if Save.get_v("unlock_all", false):
		return true
	for id in h.get("episodes", []):
		if Save.episode_done(str(id)):
			return true
	return false


func setup(run_node) -> void:
	run = run_node
	var ep_id := str(run.ep.get("id", ""))
	for h in all():
		if (h.get("episodes", []) as Array).has(ep_id) and (unlocked(h) or OS.get_cmdline_user_args().has("--hero")):
			data = h
			break
	if data.is_empty():
		return
	unit = Unit.new()
	unit.team = 0
	unit.kind = "hero_ally"
	unit.land = run.land
	unit.radius = 20.0
	unit.tex_h = 80.0 if run.land else 70.0
	unit.tex = Fx.tex("spr_hero_land") if run.land and Fx.tex("spr_hero_land") else Fx.tex("spr_player")
	unit.tint = Color(1.0, 0.86, 0.45)
	unit.position = run.player.position + Vector2(-70, 50)
	run.layer_units.add_child(unit)
	Fx.main.toast(Loc.t("ally_joins") % Loc.pick(data["name"]), UI.GREEN)
	if run.has_method("keep_fact"):
		run.keep_fact(Loc.t("ally_joins_note") % [Loc.pick(data["name"]), Loc.pick(data["skill_name"])])
	if run.bot:
		print("BOT hero=", data["id"])


func update(delta: float) -> void:
	if unit == null:
		return
	var slot: Vector2 = run.player.position + Vector2(-70, 50)
	var to: Vector2 = slot - unit.position
	unit.vel = to.normalized() * minf(to.length() * 3.0, 330.0)
	unit.position += unit.vel * delta
	if run.terrain:
		unit.position = run.terrain.push_out(unit.position, unit.radius * 0.8)
	run._clamp_to_water(unit)
	if unit.vel.length() > 20.0:
		unit.heading = unit.vel.angle()
	_fx_t = maxf(0.0, _fx_t - delta)
	_cd -= delta
	if _cd <= 0.0 and _use(str(data["skill"])):
		_cd = float(data.get("cd", 12.0))
		_fx_t = 0.5
		_fx_at = unit.position
		run._float_text(unit.position + Vector2(-50, -50), Loc.pick(data["skill_name"]), UI.GOLD)
		Sfx.play("horn", 0.5, 1.4)
		if run.bot:
			print("BOT hero_skill ", data["skill"])


## Enemies on the field within r of p, nearest first.
func _near(p: Vector2, r: float) -> Array:
	var out: Array = run.enemies.filter(func(e): return is_instance_valid(e) and e.spawn_t <= 0.0 and e.position.distance_to(p) < r)
	out.sort_custom(func(a, b): return a.position.distance_squared_to(p) < b.position.distance_squared_to(p))
	return out


func _shot(dir: Vector2, dmg: float, pierce: int, length: float) -> void:
	var p := Proj.new()
	p.team = 0
	p.position = unit.position + dir * 24.0
	p.vel = dir * 720.0
	p.dmg = dmg
	p.life = 1.0
	p.pierce = pierce
	p.length = length
	p.radius = 12.0
	p.set_meta("ally", true)
	run.layer_proj.add_child(p)
	run.projs.append(p)


## Try the skill; false when there is nothing to use it on (it stays ready).
func _use(skill: String) -> bool:
	var pl: Unit = run.player
	var close := _near(unit.position, 420.0)
	match skill:
		"rally":
			var hurt: bool = pl.hp < pl.max_hp
			if run.army:
				for a in run.army.allies:
					if is_instance_valid(a) and a.hp < a.max_hp:
						a.hp = minf(a.max_hp, a.hp + 20.0)
						hurt = true
			pl.hp = minf(pl.max_hp, pl.hp + 18.0)
			return hurt
		"shockwave":
			var hit := _near(unit.position, 200.0)
			for e in hit:
				if not e.is_boss:
					e.knock += (e.position - unit.position).normalized() * 520.0
				run._damage_enemy(e, 18.0, true)
			return not hit.is_empty()
		"snare":
			var held := _near(unit.position, 280.0).filter(func(e): return not e.is_boss)
			for e in held:
				e.stuck_t = 2.5
			return not held.is_empty()
		"mighty":
			if close.is_empty():
				return false
			var big: Unit = close[0]
			for e in close:
				if e.hp > big.hp:
					big = e
			run._particle(big.position, Color(1.0, 0.8, 0.2), 16)
			run._damage_enemy(big, 70.0, true)
			return true
		"slow":
			if run.enemies.is_empty():
				return false
			run.slow_t = 5.0
			return true
		"reinforce":
			return run.army != null and run.army.reinforce(2) > 0
		"volley", "lance":
			if close.is_empty():
				return false
			var dir: Vector2 = (close[0].position - unit.position).normalized()
			if skill == "lance":
				_shot(dir, 45.0, 6, 64.0)
			else:
				for i in 7:
					_shot(dir.rotated((i - 3) * deg_to_rad(10.0)), 14.0, 0, 34.0)
			return true
		"rampart":
			var pushed := _near(pl.position, 600.0)
			if pushed.is_empty():
				return false
			for e in pushed:
				if not e.is_boss:
					e.knock += (Vector2.UP if run.line_rule else (e.position - pl.position).normalized()) * 430.0
			if run.line_rule and run.line_hp < 10:
				run.line_hp += 1
				run._update_cycle_label()
			return true
		"inspire":
			if close.is_empty():
				return false
			run.buff_t = 6.0
			return true
		"shield":
			if close.is_empty():
				return false
			pl.immune_t = 3.0
			return true
		"haste":
			if close.is_empty():
				return false
			run.haste_t = 6.0
			run.dash_cd_t = 0.0
			return true
		"assault":
			if close.is_empty():
				return false
			var from := unit.position
			var to: Vector2 = from + (close[0].position - from).limit_length(300.0) * 1.25
			for e in run.enemies.duplicate():
				if is_instance_valid(e) and Geometry2D.get_closest_point_to_segment(e.position, from, to).distance_to(e.position) < e.radius + 40.0:
					run._damage_enemy(e, 30.0, true)
			for i in 6:
				run._particle(from.lerp(to, i / 5.0), Color(1.0, 0.85, 0.3), 4)
			unit.position = to
			return true
		"block":
			var shots: Array = run.projs.filter(func(p): return is_instance_valid(p) and p.team == 1)
			if shots.size() < 3:
				return false
			for p in shots:
				run._particle(p.position, Color(0.8, 0.9, 1.0), 3)
				p.life = 0.0
			return true
	return false


var _tag_at := Vector2(INF, INF)   # where the tag was last drawn
var _tag_h := -1.0


## true while the tag has to be redrawn: the hero moved, or the skill ring is showing.
func tag_dirty() -> bool:
	return unit != null and (_fx_t > 0.0 or unit.position != _tag_at or unit.tex_h != _tag_h)


## Name tag and skill ring (drawn above the units, called from run.draw_overlay).
func draw_tag(o: Node2D) -> void:
	if unit == null:
		return
	_tag_at = unit.position
	_tag_h = unit.tex_h
	var f: Font = ThemeDB.fallback_font
	var s := Loc.pick(data["name"])
	var at := unit.position + Vector2(-f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x * 0.5, -unit.tex_h * 0.5 - 8.0)
	o.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.1, 0.05, 0.02))
	o.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.GOLD)
	if _fx_t > 0.0:
		DrawKit.circle_line(o, _fx_at, 40.0 + (0.5 - _fx_t) * 300.0, Color(1.0, 0.82, 0.3, _fx_t * 1.6), 5.0, 40)
