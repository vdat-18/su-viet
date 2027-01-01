extends Node2D
## Champion enemies (a game mechanic, not history): from wave 2, one enemy per wave gets ~2.5x health and one affix.
## Drummer (quickens enemies nearby), Guarded (takes less damage unless snagged), Firebrand (warned fire circle),
## Swift (moves faster). Its kill gives a heal or a card reroll. None on Easy wave 2, in a boss duel or a boss battle.
## Hooks used (docs/modules.md): setup, on_wave_start, on_spawn, on_kill, update. It draws by itself (the ring and
## label are children of the champion, the fire circle is this node), so no draw hooks. Strings: ui/elites.json.

const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const CombatLogic := preload("res://src/core/combat_logic.gd")

const AFFIXES: Array[String] = ["drummer", "guarded", "firebrand", "swift"]
const COLORS := {"drummer": Color(1.0, 0.8, 0.2), "guarded": Color(0.45, 0.65, 0.95),
	"firebrand": Color(1.0, 0.42, 0.12), "swift": Color(0.25, 0.9, 0.75)}
const HP_MUL := 2.5
const DRUM_R := 240.0
const DRUM_SPEED := 1.25
const GUARD_ARMOR := 0.5
const SWIFT_SPEED := 1.45
const FIRE_R := 90.0
const FIRE_WARN := 1.3
const FIRE_EVERY := 5.0
const FIRE_RANGE := 460.0
const FIRE_DMG := 12.0
const HEAL := 25.0


## The ring (behind the champion) and the label (above it). Redrawn only when created: they follow the parent.
class Mark extends Node2D:
	var text := ""          # empty = this is the ring
	var color := Color.WHITE
	var r := 30.0
	var range_r := 0.0      # drummer: how far the drum reaches

	func _draw() -> void:
		paint(self)

	## The ring (text "") or the name, its origin at the unit's anchor; the 3D view paints it on its own canvas.
	func paint(o: CanvasItem) -> void:
		if text == "":
			DrawKit.ring(o, Vector2.ZERO, r + 18.5, (r + 18.5) * 0.55, 0.7, Color(UI.INK, 0.8))
			DrawKit.ring(o, Vector2.ZERO, r + 16.0, (r + 16.0) * 0.55, 0.78, color)
			if range_r > 0.0:
				var c := Vector2(0, -position.y)
				DrawKit.circle_line(o, c, range_r, Color(UI.INK, 0.25), 7.0, 64)
				DrawKit.circle_line(o, c, range_r, Color(color, 0.5), 4.0, 64)
			return
		var f: Font = UI.FONT_STRONG
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		var at := Vector2(-w * 0.5 + 11.0, 0.0)
		o.draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 7, UI.INK)
		o.draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UI.GOLD_LIGHT)
		# a drawn lozenge (no font of ours is sure to have the sign) in the affix colour, like the ring
		DrawKit.lozenge_q(o, at + Vector2(-14.0, -8.0), 10.0, UI.INK)
		DrawKit.lozenge_q(o, at + Vector2(-14.0, -8.0), 7.0, color)


var run = null
var champ: Unit = null
var _marks: Array[Mark] = []   # the champion's ring and label
var affix := ""
var pending := false        # this wave still owes a champion
var fire_t := 0.0           # warning time left; 0 = no circle
var fire_cd := 2.0
var fire_at := Vector2.ZERO
var _last := ""


func setup(r) -> void:
	run = r


## Is wave index `cycle` (0 = first wave) one that gets a champion?
func eligible(cycle: int) -> bool:
	if run.boss_only or run.boss_cycle or cycle < 1:
		return false
	return not (cycle == 1 and str(run.diff) == "easy")


func on_wave_start(cycle: int) -> void:
	_clear()
	pending = eligible(cycle)


func on_spawn(u: Unit) -> void:
	if not pending or u.is_boss:
		return
	pending = false
	var pool := AFFIXES.duplicate()
	pool.erase(_last)  # never the same twice in a row
	if u.armor >= GUARD_ARMOR:  # ships on the water are already armoured: "Guarded" would add nothing
		pool.erase("guarded")
	promote(u, pool[randi() % pool.size()])


func promote(u: Unit, id: String) -> void:
	champ = u
	affix = id
	_last = id
	fire_t = 0.0
	fire_cd = 2.0
	u.max_hp *= HP_MUL
	u.hp = u.max_hp
	if u.has_meta("chl_hp"):  # chi_lang counts a first hit below this: the extra health must count too
		u.set_meta("chl_hp", u.hp)
	u.set_meta("champion", id)
	if id == "guarded":
		u.armor = maxf(u.armor, GUARD_ARMOR)
	elif id == "swift":
		u.speed *= SWIFT_SPEED
	var ring := Mark.new()
	ring.color = COLORS[id]
	ring.r = u.radius
	ring.position = Vector2(0, u.tex_h * 0.42 if u.land else 0.0)
	ring.range_r = DRUM_R if id == "drummer" else 0.0
	ring.show_behind_parent = true
	u.add_child(ring)
	var label := Mark.new()
	label.text = Loc.t("el_" + id)
	label.color = COLORS[id]
	label.position = Vector2(0, -u.tex_h * 0.5 - 25.0)
	label.z_index = 2   # other soldiers must not cover the name
	u.add_child(label)
	_marks = [ring, label]


func on_kill(e: Unit, _from_ally := false) -> void:
	if champ == null or not is_instance_valid(champ) or e != champ:
		return
	_clear()
	_reward(e.position)


## A reroll when every standing hero is healthy and boon cards are on; otherwise a heal for each standing hero.
func _reward(at: Vector2) -> void:
	var p: Unit = run.player
	var p2: Unit = run.coop.unit if run.coop != null else null
	if run.boons != null and (p.hp > 0.0 or p2 != null) and not _needs_heal(p) and not _needs_heal(p2):
		run.boons.rerolls_left += 1
		run._float_text(at + Vector2(0, -40), Loc.t("el_reroll"), UI.GOLD)
		return
	_heal(p)
	_heal(p2)


func _needs_heal(u: Unit) -> bool:
	return u != null and u.hp > 0.0 and u.hp <= u.max_hp * 0.7


func _heal(u: Unit) -> void:
	if u == null or u.hp <= 0.0:  # a downed hero (two players) is not revived by it
		return
	u.hp = minf(u.max_hp, u.hp + HEAL)
	run._float_text(u.position + Vector2(0, -30), Loc.t("el_heal") % int(HEAL), UI.GREEN)


## Where the fire circle is aimed: player 1, or with two players the standing hero nearer to the champion.
func _aim_at() -> Vector2:
	var p: Unit = run.player
	var co = run.coop
	if co == null or co.unit == null or co.unit.hp <= 0.0:
		return p.position
	if p.hp <= 0.0 or champ.position.distance_squared_to(co.unit.position) < champ.position.distance_squared_to(p.position):
		return co.unit.position
	return p.position


func update(delta: float) -> void:
	if champ == null:
		return
	if not is_instance_valid(champ) or champ.hp <= 0.0 or not run.enemies.has(champ):  # left the field: no reward
		_clear()
		return
	for m in _marks:
		m.modulate.a = champ.fog_alpha  # hidden by fog like the champion itself
	if affix == "drummer":
		_drum()
	elif affix == "firebrand":
		_fire(delta)


func _drum() -> void:
	for e: Unit in run.enemies:
		if e == champ or e.is_boss:
			continue
		var near := e.position.distance_squared_to(champ.position) <= DRUM_R * DRUM_R
		if near and not e.has_meta("drum_base"):
			e.set_meta("drum_base", e.speed)
			e.speed *= DRUM_SPEED
		elif not near and e.has_meta("drum_base"):
			_undrum(e)


func _undrum(e: Unit) -> void:
	e.speed = float(e.get_meta("drum_base"))
	e.remove_meta("drum_base")


func _fire(delta: float) -> void:
	if fire_t > 0.0:
		fire_t -= delta
		if fire_t <= 0.0:
			fire_t = 0.0
			_burst()
		queue_redraw()
		return
	fire_cd -= delta
	if fire_cd <= 0.0 and champ.spawn_t <= 0.0 and not champ.is_stuck() and not champ.retreating \
			and champ.position.distance_to(_aim_at()) < FIRE_RANGE and _may_fire():
		fire_cd = FIRE_EVERY
		fire_t = FIRE_WARN
		fire_at = _aim_at()  # fixed once shown: walk or dash out of it
		Sfx.play("windup")
		queue_redraw()


## The same gates as archers (run.gd): no shot at an unseen hero, nor while a marching column is not yet alerted.
func _may_fire() -> bool:
	var rule = run.get("rule")
	if rule != null and rule.has_method("_alerted") and rule.state == "march" and not rule._alerted(champ):
		return false
	var terrain = run.get("terrain")
	if terrain == null or not (run.WW > run.W or run.WH > run.H) or _aim_at() != run.player.position:
		return true
	return not terrain.is_hidden(run.player.position) or champ.position.distance_to(run.player.position) <= 240.0


func _burst() -> void:
	var dmg: float = FIRE_DMG * float(run.dm["damage"]) * (run.HELPER_DMG if run.helper else 1.0)
	run._particle(fire_at, COLORS["firebrand"], 16)
	Sfx.play("boom", 0.6, 1.1)
	if run.player.position.distance_to(fire_at) <= FIRE_R + run.player.radius * 0.5:
		run._hurt_player(dmg, champ)
	var co = run.coop
	if co != null and co.unit != null and co.unit.position.distance_to(fire_at) <= FIRE_R + co.unit.radius * 0.5:
		co.hurt(dmg)


func _clear() -> void:
	champ = null
	affix = ""
	_marks = []
	pending = false
	if fire_t > 0.0:
		fire_t = 0.0
		queue_redraw()
	for e: Unit in run.enemies:
		if e.has_meta("drum_base"):
			_undrum(e)


func _draw() -> void:
	draw_ground(self)


func draw_ground(o: CanvasItem) -> void:
	if fire_t <= 0.0:
		return
	DrawKit.warn_ring(o, fire_at, FIRE_R, 1.0 - fire_t / FIRE_WARN, Pal.pick("bad", Color(0.85, 0.15, 0.1)), fire_t <= CombatLogic.AIM_LOCK)
