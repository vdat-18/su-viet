extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Allied troops ("quân ta") that follow the hero's orders: follow / hold / charge, plus the
## opening formation picked on the briefing screen (ambush / line / follow).
## Who the allies are depends on the episode (src/data/army_types.json): spearmen and archers by
## default, war elephants only where the research supports it, and simple drawn villagers,
## volunteers or soldiers in the 20th-century episodes. Owned and driven by run.gd:
##   army.setup(run, n) once, army.set_formation(choice) after the briefing,
##   army.update(delta) every play frame, army.command("follow"|"hold"|"charge").
## Debug: pass --formation=ambush|line|follow after "--" to try a formation in bot runs.

const PaletteSet := preload("res://src/core/palette.gd")
const SPEAR := "spear"           # role: melee (also elephants, villagers, soldiers...)
const ARCHER := "archer"         # role: ranged (also lantern bearers, riflemen...)
const TYPES_PATH := "res://src/data/army_types.json"
const STRINGS_PATH := "res://src/data/ui/army.json"
const FOLLOW_ENGAGE := 180.0     # follow: fight enemies this close, then go back to the slot
const FOLLOW_LEASH := 340.0      # follow: never fight further than this from the hero
const HOLD_CHASE := 140.0        # hold: never leave the line slot further than this
const CHARGE_ENGAGE := 900.0
const CHARGE_TIME := 3.0
const ARCHER_RANGE := 380.0
const HURT_CD := 0.7
const MAX_REINFORCE := 2
const AMBUSH_SEARCH := 1600.0    # how far from the hero we look for forest / reeds (the briefing offers the nearest zone, however far)
const AMBUSH_HERO_FIGHT := 480.0 # the hero's attack springs the ambush only if an enemy is this close to the hero
const AMBUSH_TRIGGER := 300.0    # an enemy this close to the hiding place springs the ambush
const AMBUSH_SEEN := 200.0       # enemies notice hidden allies only this close

var run                      # the run.gd node; set before setup()
var allies: Array = []       # Ally (Unit) instances, team 0, kind "ally"
var mode := "follow"         # "follow" | "hold" | "charge" | "ambush"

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
var _dmg_args := 3                 # argument count of run._damage_enemy (3 = supports from_ally, 4 = ambush too)
var _time := 0.0
var _sig := PackedFloat32Array()    # ally x, y, tex_h, radius, fade as last drawn: an idle army is redrawn only for the waving pennants
var _wave_t := 0.0
var _types: Dictionary = {}        # type id -> stats/look (army_types.json)
var _pattern: Array = []           # type ids repeated over the ally slots
var _strings: Dictionary = {}      # own UI strings, used if Loc has not merged src/data/ui/army.json
var _amb_spot := Vector2.ZERO      # centre of the hiding place
var _amb_points: Array = []        # hidden spots around it, one per ally
var _hero_cd := 0.0                # last seen run.atk_cd (it jumps up when the hero attacks)
var _intro_done := false

## Built-in fallback so the game still works if army_types.json is missing or broken.
const FALLBACK := {
	"spear": {"role": "melee", "look": "sprite", "hp": 55, "speed": 205, "radius": 17, "dmg": 7, "knock": 130, "cd": [0.75, 0.95], "tex_h": 58, "tint": "#ebffeb", "water_tint": "#c7ffd1"},
	"archer": {"role": "ranged", "look": "sprite", "mark": "bow", "hp": 40, "speed": 190, "radius": 17, "dmg": 6, "cd": [1.2, 1.45], "shot": "arrow", "tex_h": 54, "tint": "#ebf5ff", "water_tint": "#d1f0ff"},
}


class Ally extends Unit:
	var role := "spear"
	var type_id := "spear"
	var look := "sprite"           # sprite | elephant | horse | person
	var mark := ""                 # "bow": small bow icon over archers
	var hat := ""
	var item := ""
	var shirt := Color("8a6a45")
	var pants := Color("3b3226")
	var shot := "arrow"
	var dmg := 7.0
	var hit_knock := 130.0
	var trample := 0.0             # elephants: also shove enemies this close to the target
	var charge_mul := 1.0          # cavalry: damage multiplier after a run-up
	var run_up := 0.0
	var cd_lo := 0.75
	var cd_hi := 0.95
	var amb_ready := false         # first strike after an ambush counts as an ambush hit
	var tgt = null                 # enemy Unit or null (untyped: it may be freed)
	var atk_cd := 0.0
	var retarget := 0.0
	var swing_t := 0.0
	var swing_dir := Vector2.RIGHT

	func draw_shadow(ci: CanvasItem) -> void:
		if look == "sprite" or not land:
			super(ci)
			return
		_shadow_oval(ci, tex_h * (0.42 if look == "elephant" else 0.3))

	func _draw() -> void:
		# sprite looks (and every boat) use the normal Unit drawing
		if look == "sprite" or not land:
			super()
			return
		var a := fog_alpha
		if absf(cos(heading)) > 0.15:
			face = -1.0 if cos(heading) < 0.0 else 1.0
		var moving := vel.length() > 25.0
		var bob := absf(sin(Time.get_ticks_msec() * 0.014)) * 3.0 if moving else 0.0
		var step := sin(Time.get_ticks_msec() * 0.014) if moving else 0.0
		# shapes are drawn at a base height and scaled to tex_h (so the JSON sets the size)
		var k := tex_h / (96.0 if look == "elephant" else (84.0 if look == "horse" else 56.0))
		draw_set_transform(Vector2(0, -bob), 0.0, Vector2(face * k, k))
		match look:
			"elephant":
				_draw_elephant(a, step)
			"horse":
				_draw_horse(a, step)
			_:
				_draw_person(a, step)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if bars == null and hp < max_hp and a > 0.5:
			_draw_bar()

	func _bar_parts() -> Array:
		if not drawn_look:
			return super()
		var w := maxf(radius * 2.0, 40.0)
		var y := -tex_h * 0.5 - 12.0
		return [[Rect2(-w * 0.5, y, w, 6.0), Color(0, 0, 0, 0.6)],
			[Rect2(-w * 0.5, y, w * clampf(hp / max_hp, 0.0, 1.0), 6.0), PaletteSet.pick("ok", Color(0.3, 0.7, 0.3))]]

	func _c(col: Color, a: float) -> Color:
		var o := col.lerp(Color.WHITE, flash) if flash > 0.0 else col
		o.a = a
		return o


	# Every shape of the drawn looks goes through DrawKit's textured primitives, so a crowd of drawn soldiers is
	# one batched draw instead of ~10 draw calls (rect / polygon / line / disc) per soldier.
	func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
		DrawKit.oval_q(self, c, rx, ry, col)

	func _disc(c: Vector2, r: float, col: Color) -> void:
		DrawKit.oval_q(self, c, r, r, col)

	func _ln(p: Vector2, q: Vector2, col: Color, w: float) -> void:
		DrawKit.line_q(self, p, q, w, col)

	func _rc(r: Rect2, col: Color) -> void:
		DrawKit.rect_q(self, r, col)

	func _box(r: Rect2, col: Color, w: float) -> void:
		var h := w * 0.5
		_ln(r.position + Vector2(-h, 0), r.position + Vector2(r.size.x + h, 0), col, w)
		_ln(r.position + Vector2(-h, r.size.y), r.position + Vector2(r.size.x + h, r.size.y), col, w)
		_ln(r.position + Vector2(0, h), r.position + Vector2(0, r.size.y - h), col, w)
		_ln(r.position + Vector2(r.size.x, h), r.position + Vector2(r.size.x, r.size.y - h), col, w)

	func _poly(pts: PackedVector2Array, col: Color, w: float) -> void:
		for i in range(1, pts.size()):
			_ln(pts[i - 1], pts[i], col, w)
			if i < pts.size() - 1 and w > 3.0:
				_disc(pts[i], w * 0.5, col)

	## A rider on top of an animal: the usual ally sprite, smaller.
	func _draw_rider(at: Vector2, h: float, a: float) -> void:
		if tex == null:
			_disc(at, 9.0, _c(Color("e0b48a"), a))
			return
		var s := h / float(tex.get_height())
		var sz := Vector2(tex.get_width(), tex.get_height()) * s
		draw_texture_rect(tex, Rect2(at - sz * 0.5, sz), false, _c(tint, a))

	func _draw_elephant(a: float, step: float) -> void:
		var hide := Color("8d8a86")
		var dark := Color("6e6b67")
		var ink := Color(0.2, 0.16, 0.12, a)
		# legs (front pair and back pair move in turn)
		for lx in [-24.0, -11.0, 11.0, 24.0]:
			var sw: float = step * 3.0 * (1.0 if int(lx) % 2 == 0 else -1.0)
			_rc(Rect2(lx - 5.0 + sw, 16.0, 10.0, 28.0), _c(dark, a))
		_ellipse(Vector2(0, 8), 36.0, 23.0, _c(hide, a))
		_ln(Vector2(-35, 4), Vector2(-41, 18), _c(dark, a), 3.0)   # tail
		_disc(Vector2(33, -2), 16.0, _c(hide, a))                 # head
		_ellipse(Vector2(25, 0), 10.0, 14.0, _c(dark, a))               # ear
		_poly(PackedVector2Array([Vector2(44, 2), Vector2(49, 18), Vector2(45, 32), Vector2(49, 36)]), _c(hide, a), 7.0)  # trunk
		_ln(Vector2(40, 10), Vector2(52, 14), _c(Color("f3ecd8"), a), 3.0)  # tusk
		_disc(Vector2(37, -7), 2.2, ink)
		# saddle cloth
		_rc(Rect2(-16, -17, 32, 13), _c(Color("b8321f"), a))
		_box(Rect2(-16, -17, 32, 13), Color(1.0, 0.82, 0.3, a), 2.0)
		_draw_rider(Vector2(0, -34), 44.0, a)

	func _draw_horse(a: float, step: float) -> void:
		var coat := Color("7a4a26")
		var dark := Color("4e2f18")
		for lx in [-17.0, -9.0, 10.0, 18.0]:
			var sw: float = step * 5.0 * (1.0 if int(lx) % 2 == 0 else -1.0)
			_ln(Vector2(lx, 12), Vector2(lx + sw, 38), _c(dark, a), 4.0)
		_ellipse(Vector2(0, 6), 26.0, 12.0, _c(coat, a))
		DrawKit.poly_q(self, PackedVector2Array([Vector2(14, 0), Vector2(24, -20), Vector2(32, -16), Vector2(24, 6)]), _c(coat, a))  # neck
		_ellipse(Vector2(34, -16), 10.0, 6.0, _c(coat, a))
		_ln(Vector2(-25, 2), Vector2(-33, 16), _c(dark, a), 4.0)  # tail
		_ln(Vector2(22, -20), Vector2(14, -2), _c(dark, a), 3.0)  # mane
		_draw_rider(Vector2(0, -22), 44.0, a)

	## A simple drawn person (20th-century helpers): legs, shirt, head, hat and one item.
	func _draw_person(a: float, step: float) -> void:
		var skin := Color("e0b48a")
		var ink := Color(0.2, 0.14, 0.08, a)
		var wood := Color("7a4a26")
		# item carried on the back goes behind the body
		if item == "rifle_back":
			_ln(Vector2(-11, -12), Vector2(7, 12), _c(Color("3a2a1c"), a), 3.0)
		if item == "sack":
			_ellipse(Vector2(-7, -10), 10.0, 8.0, _c(Color("b08a55"), a))
			_ln(Vector2(-12, -16), Vector2(-3, -17), _c(Color("6b4a26"), a), 2.0)
		# legs
		_ln(Vector2(-4, 8), Vector2(-5 + step * 4.0, 25), _c(pants, a), 6.0)
		_ln(Vector2(4, 8), Vector2(5 - step * 4.0, 25), _c(pants, a), 6.0)
		# body + arm
		_rc(Rect2(-9, -10, 18, 21), _c(shirt, a))
		_ln(Vector2(2, -6), Vector2(11, 3), _c(shirt.darkened(0.15), a), 5.0)
		# head
		_disc(Vector2(0, -17), 7.5, _c(skin, a))
		_disc(Vector2(3, -18), 1.3, ink)
		match hat:
			"non_la":
				DrawKit.tri_q(self, Vector2(-16, -18), Vector2(16, -18), Vector2(0, -32), _c(Color("e8d9a8"), a))
				_poly(PackedVector2Array([Vector2(-16, -18), Vector2(0, -32), Vector2(16, -18), Vector2(-16, -18)]), _c(Color("a08a55"), a), 1.5)
			"helmet":
				DrawKit.dome_q(self, Vector2(0, -19), 10.5, _c(Color("55663a"), a))
				_ln(Vector2(-13, -19), Vector2(13, -19), _c(Color("3e4a2a"), a), 2.5)
		# item held in front
		match item:
			"screen":
				# bamboo screen held up against the wind
				_rc(Rect2(10, -22, 7, 34), _c(Color("c9a35a"), a))
				for yy in [-16.0, -8.0, 0.0, 8.0]:
					_ln(Vector2(10, yy), Vector2(17, yy), _c(Color("8a6a2a"), a), 1.5)
			"lantern":
				_ln(Vector2(11, 3), Vector2(13, 8), ink, 1.5)
				_disc(Vector2(13, 14), 10.0, Color(1.0, 0.85, 0.35, 0.25 * a))
				_rc(Rect2(9, 8, 8, 10), _c(Color("f2c14e"), a))
				_box(Rect2(9, 8, 8, 10), ink, 1.5)
			"shovel":
				_ln(Vector2(-2, -12), Vector2(15, 16), _c(wood, a), 3.0)
				DrawKit.poly_q(self, PackedVector2Array([Vector2(12, 14), Vector2(20, 13), Vector2(21, 23), Vector2(15, 25)]), _c(Color("9aa0a6"), a))
			"rifle":
				_ln(Vector2(-3, -2), Vector2(24, -8), _c(Color("3a2a1c"), a), 4.0)
				_ln(Vector2(-3, -2), Vector2(4, 1), _c(wood, a), 5.0)


## Small round shots for the non-bow allies: bullets, lantern light, sandbags.
class Shot extends Proj:
	var style := "arrow"

	func _draw() -> void:
		match style:
			"bullet":
				DrawKit.line(self, Vector2(-12, 0), Vector2(3, 0), Color(1.0, 0.9, 0.55, 0.45), 3.0)
				DrawKit.disc(self, Vector2(4, 0), 3.0, Color(1.0, 0.95, 0.7))
			"light":
				DrawKit.disc(self, Vector2.ZERO, 11.0, Color(1.0, 0.88, 0.4, 0.3))
				DrawKit.disc(self, Vector2.ZERO, 5.5, Color(1.0, 0.97, 0.75))
			"sack":
				DrawKit.disc(self, Vector2.ZERO, 8.0, Color("b08a55"))
				DrawKit.line(self, Vector2(-4, -7), Vector2(4, -7), Color("6b4a26"), 3.0)
			_:
				super()


# ---------------------------------------------------------------- public interface
func setup(run_node, count: int) -> void:
	run = run_node
	_start_count = maxi(0, count)
	_world_size()
	_load_data()
	if run.has_method("_damage_enemy") and run.has_method("get_method_argument_count"):
		_dmg_args = int(run.get_method_argument_count("_damage_enemy"))
	var pl: Unit = run.player
	_form_ang = pl.heading if is_instance_valid(pl) else 0.0
	_hero_cd = float(run.get("atk_cd")) if run.get("atk_cd") != null else 0.0
	for i in _start_count:
		_spawn_ally(_type_at(i), Vector2.ZERO)
	# put everyone on their follow slot straight away
	_place_on_slots()
	if bool(run.get("bot")):
		print("BOT army roster=", roster())
	for arg in OS.get_cmdline_user_args():
		if str(arg).begins_with("--formation="):
			set_formation.call_deferred(str(arg).get_slice("=", 1))


## Opening formation from the briefing screen: "ambush", "line" or "follow".
## Afterwards the 1/2/3 orders work as usual (command() just replaces the mode).
func set_formation(choice: String) -> void:
	if run == null:
		return
	match choice:
		"ambush":
			_start_ambush()
		"line":
			_start_line(_t("army_line_set"))
		_:
			mode = "follow"
			_has_banner = false
			var pl: Unit = run.player
			if is_instance_valid(pl):
				_say(pl.position, _t("army_follow_set"), Color(0.6, 0.95, 0.55))
	if bool(run.get("bot")):
		print("BOT army formation=%s mode=%s spot=%s banner=%s" % [choice, mode, _amb_spot, _banner])
	queue_redraw()


func update(delta: float) -> void:
	if run == null:
		return
	_time += delta
	_world_size()
	var pl: Unit = run.player
	if not is_instance_valid(pl):
		return
	if not _intro_done:
		_intro_done = true
		_name_special_units()
	_snd_cd = maxf(0.0, _snd_cd - delta)
	_charge_t = maxf(0.0, _charge_t - delta)
	if pl.vel.length() > 40.0:
		_form_ang = lerp_angle(_form_ang, pl.vel.angle(), clampf(delta * 3.0, 0.0, 1.0))
	if mode == "hold":
		_update_hold_dir(delta)
	if mode == "ambush":
		_update_ambush()
	var hcd = run.get("atk_cd")
	_hero_cd = float(hcd) if hcd != null else 0.0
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
			# hidden ambushers look faded so the player can see they are in cover
			a.modulate.a = 0.55 if mode == "ambush" and _hidden(a.position) else 1.0
	_request_redraw(delta)


## The ring / pennant layer only needs a new frame when something it shows moved. In follow mode with a
## standing army the pennants still wave, but 20 Hz is plenty for a 2.5 px sway.
func _request_redraw(delta: float) -> void:
	var changed := mode != "follow"
	var n := allies.size()
	if _sig.size() != n * 5:
		_sig.resize(n * 5)
		changed = true
	var i := 0
	for a in allies:
		if is_instance_valid(a):
			var p: Vector2 = a.position
			if _sig[i] != p.x or _sig[i + 1] != p.y or _sig[i + 2] != a.tex_h or _sig[i + 3] != a.radius or _sig[i + 4] != a.swing_t:
				changed = true
				_sig[i] = p.x
				_sig[i + 1] = p.y
				_sig[i + 2] = a.tex_h
				_sig[i + 3] = a.radius
				_sig[i + 4] = a.swing_t
		i += 5
	_wave_t += delta
	if changed or _wave_t >= 0.05:
		_wave_t = 0.0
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
			_say(at, _t("army_follow"), Color(0.6, 0.95, 0.55))
			Sfx.play("horn", 0.6, 1.15)
		"hold":
			_banner = Vector2(clampf(at.x, 40.0, _ww - 40.0), clampf(at.y, 60.0, _wh - 30.0))
			_has_banner = true
			var n := _nearest_enemy(_banner, 1e9)
			if n:
				_hold_dir = (n.position - _banner).normalized()
			elif is_instance_valid(pl):
				_hold_dir = Vector2.from_angle(pl.heading)
			_say(at, _t("army_hold"), Color(1.0, 0.85, 0.3))
			Sfx.play("horn", 0.7, 0.9)
			if run.has_method("_particle"):
				run._particle(_banner, Color(0.9, 0.2, 0.1, 0.9), 8)
		"charge":
			_begin_charge()
			_say(at, _t("army_charge"), Color(1.0, 0.45, 0.3))
	queue_redraw()


## Nearest living ally to p within max_d, or null. Enemies use it to pick targets.
## Allies hiding in an ambush are only noticed from close by.
func nearest_ally(p: Vector2, max_d: float):
	var best = null
	var bd := max_d * max_d
	for a in allies:
		if not is_instance_valid(a) or a.hp <= 0.0:
			continue
		var d := p.distance_squared_to(a.position)
		if mode == "ambush" and d > AMBUSH_SEEN * AMBUSH_SEEN and _hidden(a.position):
			continue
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


## Type ids of this episode's allies, in slot order (for other screens, e.g. a briefing).
func roster() -> Array:
	var out: Array = []
	for i in _start_count:
		out.append(_type_at(i))
	return out


## Short name of a type ({vi, en}); shown only in small floating text.
func type_name(type_id: String) -> Dictionary:
	var t: Dictionary = _types.get(type_id, {})
	var n: Variant = t.get("name", {})
	return n if n is Dictionary else {}


## Between waves: patch everyone up and send up to two fresh soldiers of the missing types.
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
		var at: Vector2 = pl.position + back * 140.0 + Vector2(randf_range(-60, 60), randf_range(-60, 60))
		var a := _spawn_ally(_most_missing_type(), at)
		if run.has_method("_particle"):
			run._particle(a.position, Color(0.6, 1.0, 0.6, 0.9), 8)
	_say(pl.position, _t("army_reinforce") % missing, Color(0.6, 0.95, 0.55))


## Bring up to n fresh soldiers (never more than two above the starting roster). Returns how many came.
func reinforce(n: int) -> int:
	var count := maxi(0, mini(n, _start_count + 2 - alive_count()))
	var pl: Unit = run.player
	for i in count:
		var a := _spawn_ally(_most_missing_type(), pl.position + Vector2(randf_range(-90, 90), randf_range(-90, 90)))
		run._particle(a.position, Color(0.6, 1.0, 0.6, 0.9), 8)
	return count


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


# ---------------------------------------------------------------- data
func _load_data() -> void:
	_types = FALLBACK.duplicate(true)
	var data: Variant = _read_json(TYPES_PATH)
	var ep_id := ""
	var ep_v: Variant = run.get("ep")
	if ep_v is Dictionary:
		ep_id = str((ep_v as Dictionary).get("id", ""))
	var is_land := bool(run.land)
	var pat: Array = []
	if data is Dictionary:
		var types_v: Variant = (data as Dictionary).get("types", {})
		if types_v is Dictionary:
			for k in types_v:
				if types_v[k] is Dictionary:
					_types[str(k)] = types_v[k]
		var eps_v: Variant = (data as Dictionary).get("episodes", {})
		if eps_v is Dictionary and (eps_v as Dictionary).get(ep_id) is Dictionary:
			var p: Variant = eps_v[ep_id].get("pattern", [])
			if p is Array:
				pat = p
		if pat.is_empty():
			var dp: Variant = (data as Dictionary).get("default_land" if is_land else "default_water", [])
			if dp is Array:
				pat = dp
	_pattern.clear()
	for id in pat:
		var tid := str(id)
		if not _types.has(tid):
			tid = SPEAR
		# animals and drawn people only exist on land; on water everyone is a boat
		var look := str(_types[tid].get("look", "sprite"))
		if not is_land and look != "sprite":
			tid = ARCHER if str(_types[tid].get("role", "melee")) == "ranged" else SPEAR
		_pattern.append(tid)
	if _pattern.is_empty():
		_pattern = [SPEAR, SPEAR, ARCHER]
	var s: Variant = _read_json(STRINGS_PATH)
	if s is Dictionary:
		_strings = s


func _read_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


func _type_at(i: int) -> String:
	return str(_pattern[i % _pattern.size()])


## The type furthest below its share of the starting roster (used for reinforcements).
func _most_missing_type() -> String:
	var want := {}
	for i in _start_count:
		var t := _type_at(i)
		want[t] = int(want.get(t, 0)) + 1
	for a in allies:
		if is_instance_valid(a) and a.hp > 0.0:
			want[a.type_id] = int(want.get(a.type_id, 0)) - 1
	var best := _type_at(0)
	var bn := 0
	for t in want:
		if int(want[t]) > bn:
			bn = int(want[t])
			best = str(t)
	return best


## UI string: Loc first (once it merges src/data/ui/*.json), else our own file.
func _t(key: String) -> String:
	var s := Loc.t(key)
	if s == key and _strings.has(key):
		return Loc.pick(_strings[key])
	return s


# ---------------------------------------------------------------- spawning / death
func _spawn_ally(type_id: String, at: Vector2) -> Ally:
	var t: Dictionary = _types.get(type_id, FALLBACK[SPEAR])
	var a := Ally.new()
	a.type_id = type_id
	a.role = ARCHER if str(t.get("role", "melee")) == "ranged" else SPEAR
	a.team = 0
	a.kind = "ally"
	a.land = bool(run.land)
	a.look = str(t.get("look", "sprite")) if a.land else "sprite"
	a.drawn_look = a.land and a.look != "sprite"
	a.mark = str(t.get("mark", ""))
	a.hat = str(t.get("hat", ""))
	a.item = str(t.get("item", ""))
	a.shirt = Color(str(t.get("shirt", "#8a6a45")))
	a.pants = Color(str(t.get("pants", "#3b3226")))
	a.shot = str(t.get("shot", "arrow"))
	a.max_hp = float(t.get("hp", 55.0 if a.role == SPEAR else 40.0))
	a.hp = a.max_hp
	a.speed = float(t.get("speed", 205.0))
	a.radius = float(t.get("radius", 17.0))
	a.dmg = float(t.get("dmg", 7.0))
	a.hit_knock = float(t.get("knock", 130.0))
	a.trample = float(t.get("trample", 0.0))
	a.charge_mul = float(t.get("charge", 1.0))
	var cd: Variant = t.get("cd", [0.75, 0.95])
	if cd is Array and (cd as Array).size() >= 2:
		a.cd_lo = float(cd[0])
		a.cd_hi = float(cd[1])
	a.contact_dmg = 0.0
	a.merit = 0
	var tx: Texture2D = null
	if a.land:
		tx = Fx.tex("spr_hero_land")
		a.tex_h = float(t.get("tex_h", 58.0))
		a.tint = Color(str(t.get("tint", "#ebffeb")))
	else:
		tx = Fx.tex("spr_player")
		a.tex_h = minf(float(t.get("tex_h", 56.0)), 56.0)
		a.tint = Color(str(t.get("water_tint", t.get("tint", "#c7ffd1"))))
	a.tex = tx  # Unit draws a circle when this is null; animals use it for the rider
	if tx == null and a.look == "sprite":
		a.tint = Color(0.35, 0.75, 0.4) if a.role == SPEAR else Color(0.35, 0.6, 0.85)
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


## Float the names of the special units (elephants, horses) once at the start.
func _name_special_units() -> void:
	for a in allies:
		if is_instance_valid(a) and (a.look == "elephant" or a.look == "horse"):
			_say(a.position + Vector2(0, -a.tex_h * 0.4), Loc.pick(type_name(a.type_id)), Color(1.0, 0.9, 0.55))


# ---------------------------------------------------------------- opening formations
## "line": hold a line between the hero and the main enemy entry.
func _start_line(msg: String) -> void:
	var pl: Unit = run.player
	if not is_instance_valid(pl):
		return
	var entry := _main_entry()
	var to := entry - pl.position
	var dir := to.normalized() if to.length() > 1.0 else Vector2.from_angle(pl.heading)
	var dist := clampf(to.length() * 0.3, 130.0, 260.0)
	var p := pl.position + dir * dist
	var ter = run.get("terrain")
	if ter != null and ter.has_method("push_out"):
		p = ter.push_out(p, 40.0)
	_banner = Vector2(clampf(p.x, 60.0, _ww - 60.0), clampf(p.y, 80.0, _wh - 60.0))
	_hold_dir = dir
	_hold_t = 1.5  # keep facing the entry for a moment before turning toward enemies
	_has_banner = true
	mode = "hold"
	_say(pl.position, msg, Color(1.0, 0.85, 0.3))
	Sfx.play("horn", 0.7, 0.9)


## Where the enemy will mostly come from: the nearest entry point that is not right next to us.
func _main_entry() -> Vector2:
	var pl: Unit = run.player
	var ter = run.get("terrain")
	if ter != null and ter.has_method("entry_points"):
		var pts: Array = ter.entry_points()
		var best := Vector2.INF
		var bd := 1e18
		for q in pts:
			var d := (q as Vector2).distance_to(pl.position)
			var cost := d if d > 650.0 else d + 5000.0  # matches run.gd: entries far from the hero are preferred
			if cost < bd:
				bd = cost
				best = q
		if best != Vector2.INF:
			return best
	return Vector2(_ww + 40.0, pl.position.y)


## "ambush": hide in the nearest forest / reeds near the hero and wait.
func _start_ambush() -> void:
	var pl: Unit = run.player
	var ter = run.get("terrain")
	if not is_instance_valid(pl) or ter == null or not ter.has_method("is_hidden"):
		_start_line(_t("army_ambush_none"))
		return
	# nearest hidden spot, searched in rings around the hero
	var spot := Vector2.INF
	var r := 80.0
	while r <= AMBUSH_SEARCH and spot == Vector2.INF:
		# about one sample every 40 px along the ring, so thin reed strips far away are not missed
		var nk := maxi(24, int(TAU * r / 40.0))
		for k in nk:
			var q: Vector2 = pl.position + Vector2.from_angle(TAU * k / float(nk)) * r
			if _in_world(q) and _free_hidden(q):
				spot = q
				break
		r += 40.0
	if spot == Vector2.INF:
		_start_line(_t("army_ambush_none"))
		return
	# hiding places for everyone around that spot, nearest first
	var pts: Array = []
	for gx in range(-5, 6):
		for gy in range(-5, 6):
			var q := spot + Vector2(gx, gy) * 38.0
			if q.distance_to(spot) <= 200.0 and _in_world(q) and _free_hidden(q):
				pts.append(q)
	pts.sort_custom(func(u, v): return (u as Vector2).distance_squared_to(spot) < (v as Vector2).distance_squared_to(spot))
	_amb_spot = spot
	_amb_points = pts if not pts.is_empty() else [spot]
	_has_banner = false
	mode = "ambush"
	for a in allies:
		a.tgt = null
	_say(pl.position, _t("army_ambush_set"), Color(0.7, 1.0, 0.6))
	Sfx.play("horn", 0.4, 0.8)


func _free_hidden(q: Vector2) -> bool:
	var ter = run.get("terrain")
	if not ter.is_hidden(q):
		return false
	if ter.has_method("blocks") and ter.blocks(q):
		return false
	return true


func _hidden(p: Vector2) -> bool:
	var ter = run.get("terrain")
	return ter != null and ter.has_method("is_hidden") and ter.is_hidden(p)


## Spring the ambush when an enemy comes close to the hiding place (or has spotted one of
## the hidden allies), or when the hero attacks an enemy that is near. Swinging at empty air
## (children often click or tap early) does not give the hiding place away.
func _update_ambush() -> void:
	var pl: Unit = run.player
	var hcd = run.get("atk_cd")
	var hero_attacked: bool = hcd != null and float(hcd) > _hero_cd + 0.01 			and is_instance_valid(pl) and _nearest_enemy(pl.position, AMBUSH_HERO_FIGHT) != null
	var close := _nearest_enemy(_amb_spot, AMBUSH_TRIGGER) != null
	if not close:
		# an enemy that walked up to a hidden ally has seen it: strike now instead of waiting
		for a in allies:
			if is_instance_valid(a) and a.hp > 0.0 and _nearest_enemy(a.position, AMBUSH_SEEN) != null:
				close = true
				break
	if not (hero_attacked or close):
		return
	for a in allies:
		if is_instance_valid(a):
			a.amb_ready = true
	mode = "charge"
	_begin_charge()
	if bool(run.get("bot")):
		print("BOT army ambush sprung hero=%s t=%.1f" % [hero_attacked, _time])
	_say(pl.position if is_instance_valid(pl) else _amb_spot, _t("army_ambush_go"), UI.GOLD)


func _begin_charge() -> void:
	_has_banner = false
	_charge_t = CHARGE_TIME
	for a in allies:
		a.retarget = 0.0
		a.tgt = null
	Sfx.play("horn", 0.8, 1.3)
	Fx.shake(3.0)


# ---------------------------------------------------------------- formation slots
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
	if mode == "ambush" and not _amb_points.is_empty():
		var n := _amb_points.size()
		var i := 0
		for a in spears + archers:
			var p: Vector2 = _amb_points[i % n]
			if i >= n:
				p += Vector2.from_angle(i * 2.4) * 24.0  # more allies than spots: squeeze in
			out[a.get_instance_id()] = p
			i += 1
		return out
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
	# follow (and charge when there is nobody to charge): melee on the wings, ranged behind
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
			# cavalry builds up a charge while galloping at the target
			if dist > reach + 40.0:
				a.run_up += a.vel.length() * delta
			if dist < reach + 6.0 and a.atk_cd <= 0.0:
				_melee_hit(a, e, dir)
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
		a.run_up = 0.0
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
		"ambush":
			return false  # stay hidden; _update_ambush springs the trap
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
		# cheap pure geometry first, the meta/validity checks only for candidates that pass
		if e == null or not is_instance_valid(e) or not _in_world(e.position) or not _can_engage(a, e, slot) or not _valid_enemy(e):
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
func _melee_hit(a: Ally, e: Unit, dir: Vector2) -> void:
	a.atk_cd = randf_range(a.cd_lo, a.cd_hi)
	a.swing_t = 0.16
	a.swing_dir = dir
	var dmg := a.dmg
	var kb := a.hit_knock
	if a.charge_mul > 1.0 and a.run_up > 160.0:
		# cavalry: a hit at the end of a gallop lands harder
		dmg *= a.charge_mul
		kb *= 1.3
		if run.has_method("_particle"):
			run._particle(e.position, Color(0.85, 0.75, 0.55, 0.9), 6)
	a.run_up = 0.0
	if not e.is_boss:
		e.knock += dir * (kb * 0.4 if e.kind == "heavy" else kb)
	if a.trample > 0.0:
		# elephants shove the enemies standing around the one they hit
		for o in run.enemies:
			if o == e or not _valid_enemy(o) or o.is_boss:
				continue
			var rel: Vector2 = o.position - e.position
			if rel.length() < a.trample + o.radius:
				var push := (rel.normalized() if rel.length() > 1.0 else dir) * kb * 0.6
				o.knock += push * (0.4 if o.kind == "heavy" else 1.0)
				_hit_enemy(o, dmg * 0.4, false)
		Fx.shake(1.5)
	if _snd_cd <= 0.0:
		Sfx.play("swing", 0.3, randf_range(0.8, 0.9) if a.look == "elephant" else randf_range(1.1, 1.3))
		_snd_cd = 0.12
	_hit_enemy(e, dmg, a.amb_ready)
	a.amb_ready = false


func _shoot(a: Ally, e: Unit) -> void:
	a.atk_cd = randf_range(a.cd_lo, a.cd_hi)
	var spd := 620.0
	var life := 0.75
	match a.shot:
		"bullet":
			spd = 900.0
			life = 0.5
		"light":
			spd = 520.0
			life = 0.85
		"sack":
			spd = 480.0
			life = 0.9
	# lead the target a little
	var t := a.position.distance_to(e.position) / spd
	var aim: Vector2 = e.position + e.vel * t * 0.6
	var dir := (aim - a.position).normalized().rotated(randf_range(-0.05, 0.05))
	var p := Shot.new()
	p.style = a.shot
	p.team = 0
	p.position = a.position + dir * 18.0
	p.vel = dir * spd
	p.dmg = a.dmg
	p.life = life
	p.pierce = 0
	p.length = 26.0
	p.radius = 9.0
	p.color = Color("2e4a22")
	p.set_meta("ally", true)  # run.gd passes from_ally to _damage_enemy
	if a.amb_ready:
		p.set_meta("amb", true)  # first shot out of an ambush
		a.amb_ready = false
	run.layer_proj.add_child(p)
	run.projs.append(p)
	if _snd_cd <= 0.0:
		Sfx.play("shoot", 0.3, 1.25 if a.shot != "bullet" else 1.6)
		_snd_cd = 0.12


func _hit_enemy(e: Unit, dmg: float, amb: bool) -> void:
	if amb and _dmg_args >= 4:
		run._damage_enemy(e, dmg, true, true)
	elif _dmg_args >= 3:
		run._damage_enemy(e, dmg, true)
	else:
		run._damage_enemy(e, dmg)


# ---------------------------------------------------------------- physics
## Contact damage from enemies, and allies body-block enemies (a spear wall holds a road).
func _contacts() -> void:
	var foes: Array = run.enemies
	var n := foes.size()
	_foe_p.resize(n)
	_foe_r.resize(n)
	for i in n:   # places and reach first: asking every enemy for every ally was most of the cost
		_foe_p[i] = Vector2.INF
		if is_instance_valid(foes[i]):
			var u: Unit = foes[i]
			_foe_p[i] = u.position
			_foe_r[i] = u.radius * 0.8
	for a in allies.duplicate():
		if not is_instance_valid(a) or a.hp <= 0.0:
			continue
		var ap: Vector2 = a.position
		var ar: float = a.radius
		for i in n:
			var dv := ap - _foe_p[i]
			var m := ar + _foe_r[i]
			var d2 := dv.length_squared()
			if d2 >= m * m:
				continue
			var e: Unit = foes[i]
			if e.hp <= 0.0 or bool(e.get_meta("routing", false)):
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
			elif a.look == "elephant":
				ew = 0.4 if e.kind == "heavy" else 0.8  # an elephant pushes soldiers aside
			elif e.kind == "heavy":
				ew = 0.15
			ap += push * (1.0 - ew)
			a.position = ap
			_foe_p[i] -= push * ew
			e.position = _foe_p[i]


var _foe_p := PackedVector2Array()
var _foe_r := PackedFloat64Array()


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
	var p := Vector2(clampf(a.position.x, 30.0, _ww - 30.0), clampf(a.position.y, 30.0, _wh - 30.0))
	if p != a.position:
		a.position = p


func _world_size() -> void:
	var w = run.get("WW")
	var h = run.get("WH")
	_ww = float(w) if w != null else 1280.0
	_wh = float(h) if h != null else 720.0


func _say(at: Vector2, text: String, col: Color) -> void:
	if run and run.has_method("_float_text"):
		run._float_text(at + Vector2(-40, -70), text, col)


# ---------------------------------------------------------------- drawing (above the battlefield)
func _draw() -> void:
	if run == null:
		return
	var pl: Unit = run.player
	var is_land := bool(run.land)
	if mode == "hold" and _has_banner:
		if is_instance_valid(pl):
			DrawKit.dashed(self, pl.position, _banner, Color(1.0, 0.85, 0.3, 0.35), 3.0, 14.0)
		DrawKit.circle_line(self, _banner, HOLD_CHASE + 40.0, Color(0.95, 0.25, 0.15, 0.18), 4.0, 48)
		_draw_banner(_banner)
	if mode == "ambush":
		# the hiding place and how close the enemy may come before we strike
		var pulse := 0.12 + 0.06 * sin(_time * 3.0)
		DrawKit.circle_line(self, _amb_spot, AMBUSH_TRIGGER, Color(1.0, 0.85, 0.3, pulse), 3.0, 64)
		if is_instance_valid(pl):
			DrawKit.dashed(self, pl.position, _amb_spot, Color(0.7, 1.0, 0.6, 0.3), 3.0, 14.0)
	var ring := Color(PaletteSet.color("ally"), 0.8)  # default = the old green; colour-blind modes change it
	var fade := 0.55 if mode == "ambush" else 1.0
	# rings first, then the pennants: alternating textured quads and lines would end the batch for every ally
	for a in allies:
		if not is_instance_valid(a):
			continue
		var ar: float = a.radius / 17.0  # bigger rings under elephants and horses
		if is_land:
			var rr := 24.0 * ar   # centre line of the ring; 6 px wide, squashed to 0.38 high
			DrawKit.ring(self, a.position + Vector2(0, a.tex_h * 0.44), rr + 3.0, (rr + 3.0) * 0.38, (rr - 3.0) / (rr + 3.0), Color(ring, ring.a * fade))
		else:
			var rw: float = a.radius + 12.0
			DrawKit.ring(self, a.position, rw + 1.5, rw + 1.5, (rw - 1.5) / (rw + 1.5), Color(ring, 0.6 * fade))
	for a in allies:
		if not is_instance_valid(a):
			continue
		var ar: float = a.radius / 17.0
		# small red pennant above the head: "one of ours"
		var hp_top: Vector2 = a.position + Vector2(26.0 * ar, -a.tex_h * 0.5 + 2.0)
		draw_line(hp_top, hp_top + Vector2(0, -22), Color(0.3, 0.18, 0.08, fade), 3.0)
		var wv := sin(_time * 7.0 + a.position.x * 0.05) * 2.5
		DrawKit.tri(self, hp_top + Vector2(0, -22), hp_top + Vector2(16, -17 + wv), hp_top + Vector2(0, -12), Color(0.88, 0.12, 0.1, fade))
		if a.mark == "bow":
			# small bow mark so children can tell archers from spearmen
			var bp: Vector2 = a.position + Vector2(-a.tex_h * 0.38, -a.tex_h * 0.38)
			DrawKit.arc(self, bp, 9.0, -PI * 0.5 - 1.0, -PI * 0.5 + 1.0, 10, Color(0.35, 0.22, 0.1), 3.0)
			DrawKit.line(self, bp + Vector2.from_angle(-PI * 0.5 - 1.0) * 9.0, bp + Vector2.from_angle(-PI * 0.5 + 1.0) * 9.0, Color(0.95, 0.95, 0.9), 1.5)
		if a.swing_t > 0.0:
			_draw_swing(a)
		if mode == "charge" and _charge_t > 0.0 and int(_time * 8.0) % 2 == 0:
			DrawKit.circle_line(self, a.position, a.radius + 18.0, Color(PaletteSet.pick("enemy", Color(1.0, 0.4, 0.2)), 0.5), 3.0, 20)


## Attack flash: a spear thrust for spearmen, a dust burst for animals, a short push for people.
func _draw_swing(a: Ally) -> void:
	var k: float = 1.0 - a.swing_t / 0.16
	var d := a.swing_dir
	if a.look == "sprite":
		var tip: Vector2 = a.position + d * (20.0 + 30.0 * sin(k * PI))
		DrawKit.line(self, a.position + d * 6.0, tip, Color(0.45, 0.28, 0.12), 4.0)
		DrawKit.poly(self, PackedVector2Array([tip + d * 10.0, tip + d.orthogonal() * 5.0, tip - d.orthogonal() * 5.0]), Color(0.85, 0.85, 0.8))
	elif a.look == "elephant" or a.look == "horse":
		var c: Vector2 = a.position + d * (a.radius + 10.0) + Vector2(0, a.tex_h * 0.3)
		DrawKit.arc(self, c, 14.0 + 26.0 * k, d.angle() - 1.2, d.angle() + 1.2, 14, Color(0.85, 0.75, 0.55, 0.8 * (1.0 - k)), 5.0)
	else:
		var c2: Vector2 = a.position + d * (24.0 + 10.0 * k)
		DrawKit.arc(self, c2, 12.0, d.angle() - 0.9, d.angle() + 0.9, 10, Color(1.0, 1.0, 0.95, 0.8 * (1.0 - k)), 4.0)


func _draw_banner(p: Vector2) -> void:
	var top := p + Vector2(0, -96)
	# base + shadow
	draw_set_transform(p, 0.0, Vector2(1.0, 0.35))
	DrawKit.disc(self, Vector2.ZERO, 20.0, Color(0.1, 0.06, 0.02, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	DrawKit.line(self, p, top + Vector2(0, -6), Color(0.15, 0.08, 0.03), 9.0)
	DrawKit.line(self, p, top + Vector2(0, -6), Color(0.5, 0.32, 0.14), 5.0)
	DrawKit.disc(self, top + Vector2(0, -8), 6.0, Color(1.0, 0.82, 0.3))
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
	DrawKit.strip(self, pts, Color(0.86, 0.12, 0.1))
	var outline := pts.duplicate()
	outline.append(pts[0])
	DrawKit.pline(self, outline, Color(1.0, 0.82, 0.3), 3.0)
	# a gold disc in the middle of the flag
	var mid := top + Vector2(w * 0.5, h * 0.5 + sin(_time * 6.0 - w * 0.045) * 2.5)
	DrawKit.disc(self, mid, 9.0, Color(1.0, 0.82, 0.3))
