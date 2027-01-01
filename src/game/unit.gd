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
var idle_t := 0.0              # walking but getting nowhere, for this long
var nudge_t := 0.0            # sidestepping an obstacle for this long ...
var nudge_s := -1.0           # ... to this side (turned over before each sidestep)
var wade_t := 0.0             # pinned too long: straight through for this long
var slam_cd := 0.0
var foe := ""                  # "shield" / "charger" (combat_logic): a special soldier; "" = none
var guard_t := 0.0             # shield bearer: guard broken for this long
var lunge_t := 0.0             # charger, light soldier: time left of the lunge / the pounce ...
var lunge_v := CombatLogic.CHARGE_SPEED   # ... how fast it goes ...
var lunge_len := CombatLogic.CHARGE_SPEED * CombatLogic.CHARGE_TIME   # ... and how far: the warned lane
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
var _d_marks := false
var _d_stuck := false

# A figure that is one sprite lives in its own canvas item under this node: walking, turning, a hit flash and the fog
# only move or tint that item, so the sprite is sent to the renderer once. The health bar is an item of the layer above
# all units (`bars`, set by run.gd), moved with the unit and rebuilt only when it changes.
const TURN := 0.05             # radians a shield or a self-drawn boat may turn before its marks are drawn again
var drawn_look := false        # draws its own body in _draw() (army.gd people and animals)
var in_3d := false             # the 3D view (src/view3d) shows this unit: nothing is drawn here
var bars: Node2D = null        # null: the bar is part of _draw()
var _body := RID()
var _body_on := false
var _b_tex: Texture2D = null
var _b_tex_h := -1.0
var _b_xf := Transform2D()
var _b_col := Color(-1, -1, -1, -1)
var _bar := RID()
var _bar_on := false
var _bar_sig := Vector4(-1, -1, -1, -1)
var _bar_at := Vector2.INF
var _bar_a := 1.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _body.is_valid():
			RenderingServer.free_rid(_body)
		if _bar.is_valid():
			RenderingServer.free_rid(_bar)


func _process(delta: float) -> void:
	if flash <= 0.0 or bar_from < 0.0:
		bar_from = _d_hp if flash > 0.0 and _d_hp > hp else hp
	elif _d_hp > bar_from:
		bar_from = _d_hp
	var animating := stuck_t > 0.0 or wind_t > 0.0 or ((flash > 0.0 or squash_t > 0.0) and not _body_on)   # these change every frame
	squash_t = maxf(0.0, squash_t - delta)
	flash = maxf(0.0, flash - delta * 4.0)
	if in_3d:
		_d_hp = hp
		return
	if bars != null and (_bar_on or hp < max_hp):
		_sync_bar()
	var own := tex != null and art == null and kind != "player" and not drawn_look
	if own != _body_on:
		_body_on = own
		_d_head = 1e9   # draw once more, with or without the body
		if not own and _body.is_valid():
			RenderingServer.canvas_item_set_visible(_body, false)
	if own:
		_sync_body()
		var marks := stuck_t > 0.0 or wind_t > 0.0 or foe != "" or is_open()
		if not marks and not _d_marks and (bars != null or (hp >= max_hp and _d_hp >= _d_max_hp)) and _d_head < 1e8:
			_d_hp = hp
			_d_max_hp = max_hp
			return   # nothing but the sprite
		_d_marks = marks
	var beat := 3 if DrawKit.low else 1
	var tick := ((Engine.get_process_frames() + get_index()) & beat) == 0
	var moving := land and not own and vel.length_squared() > 625.0   # walking bob / step is Time-based: 30 Hz is plenty
	var open := int(guard_t > 0.0) + 2 * int(is_open())
	var turned := absf(heading - _d_head) > TURN
	if land and tex != null and foe != "shield" and art == null and _d_head < 1e8:   # upright art only looks left or right
		turned = absf(cos(heading)) > 0.15 and (cos(heading) < 0.0) != (face < 0.0)
	var dirty := animating or (stuck_t > 0.0) != _d_stuck or open != _d_open or moving != _d_moving or (moving and tick) \
			or hp != _d_hp or max_hp != _d_max_hp or absf(fog_alpha - _d_fog) > 0.02 or turned \
			or tex != _d_tex or tex_h != _d_tex_h or radius != _d_radius or tint != _d_tint or wind_t != _d_wind
	if not dirty and tick:   # settle the small steps skipped above
		dirty = fog_alpha != _d_fog or (heading != _d_head and not (land and tex != null and foe != "shield" and art == null))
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
	_d_stuck = stuck_t > 0.0
	queue_redraw()


## The sprite of a plain figure: built once per picture, afterwards only its transform and colour are written.
func _sync_body() -> void:
	if not _body.is_valid():
		_body = RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_parent(_body, get_canvas_item())
		RenderingServer.canvas_item_set_draw_behind_parent(_body, true)   # under this node's own marks
	elif _d_head > 1e8:
		RenderingServer.canvas_item_set_visible(_body, true)
	if tex != _b_tex or tex_h != _b_tex_h:
		_b_tex = tex
		_b_tex_h = tex_h
		RenderingServer.canvas_item_clear(_body)
		var sz := tex.get_size() * (tex_h / float(tex.get_height()))
		tex.draw_rect(_body, Rect2(-sz * 0.5, sz), false)
	var col := Color(tint, fog_alpha)
	var sq := Vector2.ONE
	if flash > 0.0 or squash_t > 0.0:
		var calm := Access.reduce_motion()
		var light := DrawKit.flash_light(flash, calm)
		if light > 1.0:
			col = Color(col.r * light, col.g * light, col.b * light, fog_alpha)
		if squash_t > 0.0 and not calm:
			sq = Vector2(1.18, 0.85)
	if col != _b_col:
		_b_col = col
		RenderingServer.canvas_item_set_self_modulate(_body, col)
	var tilt := sin(Time.get_ticks_msec() * 0.03) * 0.06 if stuck_t > 0.0 else 0.0
	var xf: Transform2D
	if land:
		var c := cos(heading)
		if absf(c) > 0.15:
			face = -1.0 if c < 0.0 else 1.0
		var bob := absf(sin(Time.get_ticks_msec() * 0.014)) * 4.0 if vel.length_squared() > 625.0 else 0.0
		xf = Transform2D(tilt, Vector2(face * sq.x, sq.y), 0.0, Vector2(0, -bob))
	else:
		xf = Transform2D(heading + PI * 0.5 + tilt, sq, 0.0, Vector2.ZERO)
	if xf != _b_xf:
		_b_xf = xf
		RenderingServer.canvas_item_set_transform(_body, xf)


func _sync_bar() -> void:
	var on := hp < max_hp and fog_alpha > 0.5 and is_visible_in_tree()
	if on != _bar_on:
		_bar_on = on
		if on and not _bar.is_valid():
			_bar = RenderingServer.canvas_item_create()
			RenderingServer.canvas_item_set_parent(_bar, bars.get_canvas_item())
		RenderingServer.canvas_item_set_visible(_bar, on)
	if not on:
		return
	if modulate.a != _bar_a:
		_bar_a = modulate.a
		RenderingServer.canvas_item_set_modulate(_bar, Color(1, 1, 1, _bar_a))
	if position != _bar_at:
		_bar_at = position
		RenderingServer.canvas_item_set_transform(_bar, Transform2D(0.0, position))
	var sig := Vector4(hp / max_hp, bar_from / max_hp if flash > 0.0 and bar_from > hp else 0.0, tex_h, radius + (1000.0 if has_meta("champion") else 0.0))
	if sig != _bar_sig:
		_bar_sig = sig
		RenderingServer.canvas_item_clear(_bar)
		for q: Array in _bar_parts():
			RenderingServer.canvas_item_add_rect(_bar, q[0], q[1])


func is_stuck() -> bool:
	return stuck_t > 0.0


## Standing open after a lunge or a pounce: takes more damage (a heavy's rest after a slam is not that).
func is_open() -> bool:
	return recover_t > 0.0 and kind == "light"


## Soft ground shadow so a standing character does not float. Drawn by DrawKit.Shadows.
func draw_shadow(ci: CanvasItem) -> void:
	if land and tex and not art_drawn:
		_shadow_oval(ci, tex_h * 0.3)


func _shadow_oval(ci: CanvasItem, r: float) -> void:
	var h := Vector2(r, r * 0.32) * 1.067   # the dot has a clear margin (DrawKit.oval)
	ci.draw_texture_rect(DrawKit.dot(), Rect2(position + Vector2(0, tex_h * 0.46) - h, h * 2.0), false, Color(0.1, 0.06, 0.02, 0.28 * fog_alpha * modulate.a))


func _draw() -> void:
	var a := fog_alpha
	if _body_on:   # the sprite is its own canvas item (_sync_body)
		_draw_marks(a)
		return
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
		DrawKit.line(self, Vector2.ZERO, Vector2(0, -radius * 1.4), Color(0, 0, 0, a), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_marks(a)


## Anything for _draw_marks() to show?
func has_marks() -> bool:
	return stuck_t > 0.0 or wind_t > 0.0 or foe == "shield" or is_open()


## Everything over the figure: guard, openings, telegraphs, the stuck ring and (without a bar layer) the health bar.
## `on`: where to draw instead of on this node, its origin at the unit (the ground canvas of the 3D view).
func _draw_marks(a: float, on: CanvasItem = null) -> void:
	var ci: CanvasItem = self if on == null else on
	if foe == "shield":
		_draw_guard(ci, a)
	elif is_open():  # takes more damage
		DrawKit.good_ring(ci, Vector2.ZERO, radius + 9.0, Color(UI.GOLD, a))
	if wind_t > 0.0:
		_draw_telegraph(ci, a)
	if is_stuck():
		DrawKit.inked_ring(ci, Vector2.ZERO, radius + 6.0, Color(Pal.pick("bad", Color(0.85, 0.15, 0.1)), a))
		for i in 3:
			var ph := Time.get_ticks_msec() * 0.004 + i * 2.0
			DrawKit.disc(ci, Vector2(sin(ph) * 14.0, -radius - 8.0 - fmod(ph * 6.0, 18.0)), 4.0, Color(1, 1, 1, 0.5 * a))
	if on == null and bars == null and hp < max_hp and a > 0.5:
		_draw_bar()


func _draw_bar() -> void:
	for q: Array in _bar_parts():
		DrawKit.rect_q(self, q[0], q[1])


## Health bar as [rect, colour]: keyline (gold on a champion), dark track, the chunk just lost, what is left.
func _bar_parts() -> Array:
	var w := maxf(radius * 2.0, 44.0)
	var at := Vector2(-w * 0.5, -tex_h * 0.5 - 14.0)
	var left := clampf(hp / max_hp, 0.0, 1.0)
	var out := [[Rect2(at - Vector2(2, 2), Vector2(w + 4.0, 12.0)), UI.GOLD if has_meta("champion") else UI.INK],
		[Rect2(at, Vector2(w, 8.0)), Color("2a1f1a")]]   # opaque: the keyline is a filled plate below it
	if flash > 0.0 and bar_from > hp:
		out.append([Rect2(at + Vector2(w * left, 0), Vector2(w * (clampf(bar_from / max_hp, 0.0, 1.0) - left), 8.0)), UI.PAPER_LIGHT])
	out.append([Rect2(at, Vector2(w * left, 8.0)), Pal.pick("bad", Color(0.85, 0.2, 0.15)) if team == 1 else Pal.pick("ok", UI.JADE)])
	return out


## The guarded arc in front of a shield bearer: thick while up, two thin stubs while broken.
func _draw_guard(ci: CanvasItem, a: float) -> void:
	var up := guard_t <= 0.0
	var half := deg_to_rad(CombatLogic.SHIELD_ARC_DEG)
	var r := radius + 14.0
	for i in 6:
		if not up and i > 0 and i < 5:
			continue
		var p := Vector2.from_angle(heading - half + half * i / 3.0) * r
		var q := Vector2.from_angle(heading - half + half * (i + 1) / 3.0) * r
		DrawKit.line_q(ci, p, q, 11.0 if up else 6.0, Color(0.1, 0.05, 0.02, (0.85 if up else 0.4) * a))
		DrawKit.line_q(ci, p, q, 6.0 if up else 3.0, Color(0.86, 0.9, 0.95, (1.0 if up else 0.5) * a))


## Flat shapes only (DrawKit marks): an archer's aim line, a charger's lunge lane, or the circle a heavy is about to slam.
func _draw_telegraph(ci: CanvasItem, a: float) -> void:
	var red := Color(Pal.pick("bad", Color(0.85, 0.15, 0.1)), a)
	var k := 1.0 - clampf(wind_t / maxf(wind_max, 0.01), 0.0, 1.0)
	var locked := wind_t <= CombatLogic.AIM_LOCK
	if wind_kind == "heavy" or wind_kind == "hazard":
		DrawKit.warn_ring(ci, Vector2.ZERO, HAZARD_R if wind_kind == "hazard" else CombatLogic.SLAM_R, k, red, locked)
	elif wind_kind == "charge":
		var dir := (aim_at - position).normalized()
		DrawKit.warn_lane(ci, dir * radius, dir, lunge_len - radius, radius * 1.5, k, red, locked)
	else:
		var to := aim_at - position
		DrawKit.aim_line(ci, to.limit_length(radius), to, red, locked)
