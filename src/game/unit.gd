class_name Unit
extends Node2D
## A boat or soldier. Drawn from a sprite (top-down, pointing up) or a procedural fallback.

const Cosmetic := preload("res://src/game/cosmetic.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const Access := preload("res://src/core/access.gd")
const CombatLogic := preload("res://src/core/combat_logic.gd")

var kind := "light"
var team := 1                  # 0 = player side, 1 = enemy
var hp := 30.0
var max_hp := 30.0
var radius := 24.0
var speed := 120.0
var vel := Vector2.ZERO
var heading := 0.0             # radians, 0 = pointing right
var tex: Texture2D = null
var tex_h := 90.0              # drawn height in pixels
var tint := Color.WHITE
var draft := 0.0               # stuck on a stake when tide < draft and overlapping
var contact_dmg := 8.0
var shoot_cd := 0.0
var shoot_rate := 0.0
var ai_t := 0.0
var flash := 0.0
var stuck_t := 0.0
var immune_t := 0.0
var hurt_cd := 0.0
var knock := Vector2.ZERO
var merit := 1
var land := false
var is_boss := false
const HAZARD_R := 170.0        # radius of a hazard boss's area attack
var art = null                 # boss_art.gd: draws this boss itself (draw_boss returns true)
var art_drawn := false
var phase := 0
var charge_t := 0.0
var charge_dir := Vector2.ZERO
var spawn_t := 0.0
var fog_alpha := 1.0
var retreating := false
var face := 1.0                # land sprites: 1 = facing right, -1 = facing left
var armor := 0.0               # damage reduction while NOT stuck on a stake
# attack telegraphs and hit weight (src/core/combat_logic.gd); run.gd sets and counts them, this node only draws them
var wind_t := 0.0              # wind-up time left; 0 = not winding up
var wind_max := 0.0
var wind_kind := ""            # "archer" (aim line) or "heavy" (slam circle)
var aim_at := Vector2.ZERO     # world point an archer aims at
var stagger_t := 0.0           # no moving, no attacking
var recover_t := 0.0           # heavy: standing still after a slam
var pin_at := Vector2.ZERO    # run._wade: where it last made headway ...
var pin_t := 0.0              # ... how long it has walked without any since
var wade_t := 0.0             # pinned too long: straight through for this long
var slam_cd := 0.0
var foe := ""                  # "shield" / "charger" (combat_logic): a special soldier; "" = none
var guard_t := 0.0             # shield bearer: guard broken for this long
var lunge_t := 0.0             # charger: time left of the lunge
var squash_t := 0.0            # short squash after a hit
var bar_from := -1.0           # health before the current run of hits: the lost chunk on the bar while `flash` runs


# What _draw() depends on, as last drawn. A unit that stands still with nothing changing is not redrawn.
var _d_hp := -1.0
var _d_max_hp := -1.0
var _d_fog := -1.0
var _d_head := 1e9
var _d_tint := Color(-1, -1, -1, -1)
var _d_tex: Texture2D = null
var _d_tex_h := -1.0
var _d_radius := -1.0
var _d_moving := false
var _d_wind := 0.0
var _d_open := 0               # guard broken / charger open, as last drawn


func _process(delta: float) -> void:
	if flash <= 0.0 or bar_from < 0.0:
		bar_from = _d_hp if flash > 0.0 and _d_hp > hp else hp
	elif _d_hp > bar_from:
		bar_from = _d_hp
	var animating := flash > 0.0 or stuck_t > 0.0 or wind_t > 0.0 or squash_t > 0.0   # these change every frame
	squash_t = maxf(0.0, squash_t - delta)
	flash = maxf(0.0, flash - delta * 4.0)
	var moving := land and vel.length_squared() > 625.0   # walking bob / step is Time-based: 30 Hz is plenty
	var open := int(guard_t > 0.0) + 2 * int(foe == "charger" and recover_t > 0.0)
	var dirty := animating or open != _d_open or moving != _d_moving or (moving and (Engine.get_process_frames() & 1) == 0) \
			or hp != _d_hp or max_hp != _d_max_hp or fog_alpha != _d_fog or heading != _d_head \
			or tex != _d_tex or tex_h != _d_tex_h or radius != _d_radius or tint != _d_tint or wind_t != _d_wind
	if not dirty:
		return
	_d_hp = hp
	_d_max_hp = max_hp
	_d_fog = fog_alpha
	_d_head = heading
	_d_tint = tint
	_d_tex = tex
	_d_tex_h = tex_h
	_d_radius = radius
	_d_moving = moving
	_d_wind = wind_t
	_d_open = open
	queue_redraw()


func is_stuck() -> bool:
	return stuck_t > 0.0


## Soft ground shadow so a standing character does not float. Drawn by DrawKit.Shadows.
func draw_shadow(ci: CanvasItem) -> void:
	if land and tex and not art_drawn:
		_shadow_oval(ci, tex_h * 0.3)


func _shadow_oval(ci: CanvasItem, r: float) -> void:
	DrawKit.oval(ci, position + Vector2(0, tex_h * 0.46), r, r * 0.32, Color(0.1, 0.06, 0.02, 0.28 * fog_alpha * modulate.a))


func _draw() -> void:
	var a := fog_alpha
	var rot := heading + PI * 0.5
	var col := tint
	col.a = a
	var calm := (flash > 0.0 or squash_t > 0.0) and Access.reduce_motion()
	var light := DrawKit.flash_light(flash, calm)   # over-bright: a lerp to white did nothing on an untinted sprite
	if light > 1.0:
		col = Color(col.r * light, col.g * light, col.b * light, a)
	var tilt := 0.0
	if is_stuck():
		tilt = sin(Time.get_ticks_msec() * 0.03) * 0.06
	var sq := Vector2(1.18, 0.85) if squash_t > 0.0 and not calm else Vector2.ONE
	art_drawn = art != null and art.has_method("draw_boss") and bool(art.draw_boss(self, self))
	if art_drawn:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif land and tex:
		# standing character art: keep it upright, face left/right, and bob while walking
		if absf(cos(heading)) > 0.15:
			face = -1.0 if cos(heading) < 0.0 else 1.0
		var bob := absf(sin(Time.get_ticks_msec() * 0.014)) * 4.0 if vel.length() > 25.0 else 0.0
		draw_set_transform(Vector2(0, -bob), tilt, Vector2(face, 1.0) * sq)
	else:
		draw_set_transform(Vector2.ZERO, rot + tilt, sq)
	if art_drawn:
		pass
	elif tex:
		var s := tex_h / float(tex.get_height())
		var sz := Vector2(tex.get_width(), tex.get_height()) * s
		draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, col)
		if team == 0 and kind == "player":
			Cosmetic.draw_on(self, tex, tex_h, land, a)  # cosmetic hero options (decoration only)
	else:
		DrawKit.disc(self, Vector2.ZERO, radius, Color(tint, a))
		draw_line(Vector2.ZERO, Vector2(0, -radius * 1.4), Color(0, 0, 0, a), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if foe == "shield":
		_draw_guard(a)
	elif foe == "charger" and recover_t > 0.0:  # open: takes more damage
		DrawKit.good_ring(self, Vector2.ZERO, radius + 9.0, Color(UI.GOLD, a))
	if wind_t > 0.0:
		_draw_telegraph(a)
	if is_stuck():
		DrawKit.inked_ring(self, Vector2.ZERO, radius + 6.0, Color(Pal.pick("bad", Color(0.85, 0.15, 0.1)), a))
		for i in 3:
			var ph := Time.get_ticks_msec() * 0.004 + i * 2.0
			DrawKit.disc(self, Vector2(sin(ph) * 14.0, -radius - 8.0 - fmod(ph * 6.0, 18.0)), 4.0, Color(1, 1, 1, 0.5 * a))
	if hp < max_hp and a > 0.5:
		_draw_bar()


## Health bar: keyline (gold on a champion), dark track, the chunk just lost, what is left.
func _draw_bar() -> void:
	var w := maxf(radius * 2.0, 44.0)
	var at := Vector2(-w * 0.5, -tex_h * 0.5 - 14.0)
	var left := clampf(hp / max_hp, 0.0, 1.0)
	DrawKit.rect_q(self, Rect2(at - Vector2(2, 2), Vector2(w + 4.0, 12.0)), UI.GOLD if has_meta("champion") else UI.INK)
	DrawKit.rect_q(self, Rect2(at, Vector2(w, 8.0)), Color("2a1f1a"))   # opaque: the keyline is a filled plate below it
	if flash > 0.0 and bar_from > hp:
		DrawKit.rect_q(self, Rect2(at + Vector2(w * left, 0), Vector2(w * (clampf(bar_from / max_hp, 0.0, 1.0) - left), 8.0)), UI.PAPER_LIGHT)
	DrawKit.rect_q(self, Rect2(at, Vector2(w * left, 8.0)), Pal.pick("bad", Color(0.85, 0.2, 0.15)) if team == 1 else Pal.pick("ok", UI.JADE))


## The guarded arc in front of a shield bearer: thick while up, two thin stubs while broken.
func _draw_guard(a: float) -> void:
	var up := guard_t <= 0.0
	var half := deg_to_rad(CombatLogic.SHIELD_ARC_DEG)
	var r := radius + 14.0
	for i in 6:
		if not up and i > 0 and i < 5:
			continue
		var p := Vector2.from_angle(heading - half + half * i / 3.0) * r
		var q := Vector2.from_angle(heading - half + half * (i + 1) / 3.0) * r
		DrawKit.line_q(self, p, q, 11.0 if up else 6.0, Color(0.1, 0.05, 0.02, (0.85 if up else 0.4) * a))
		DrawKit.line_q(self, p, q, 6.0 if up else 3.0, Color(0.86, 0.9, 0.95, (1.0 if up else 0.5) * a))


## Flat shapes only (DrawKit marks): an archer's aim line, a charger's lunge lane, or the circle a heavy is about to slam.
func _draw_telegraph(a: float) -> void:
	var red := Color(Pal.pick("bad", Color(0.85, 0.15, 0.1)), a)
	var k := 1.0 - clampf(wind_t / maxf(wind_max, 0.01), 0.0, 1.0)
	var locked := wind_t <= CombatLogic.AIM_LOCK
	if wind_kind == "heavy" or wind_kind == "hazard":
		DrawKit.warn_ring(self, Vector2.ZERO, HAZARD_R if wind_kind == "hazard" else CombatLogic.SLAM_R, k, red, locked)
	elif wind_kind == "charge":
		var dir := (aim_at - position).normalized()
		DrawKit.warn_lane(self, dir * radius, dir, CombatLogic.CHARGE_SPEED * CombatLogic.CHARGE_TIME - radius, radius * 1.5, k, red, locked)
	else:
		var to := aim_at - position
		DrawKit.aim_line(self, to.limit_length(radius), to, red, locked)
