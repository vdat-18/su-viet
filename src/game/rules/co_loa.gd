extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Episode rule "co_loa" (ep02, An Duong Vuong and Co Loa Citadel): hold the citadel with crossbows.
##
## What the sources say (docs/research/ep02_aduongvuong.md, episode JSON, glossary):
## - TRUE (archaeology): Co Loa has three earth walls (outer, middle, inner); thousands of
##   three-edged bronze arrowheads (over 10,000 in the Cau Vuc hoard, 1959) and bronze
##   crossbow trigger parts were found there.
## - LEGEND (not evidence): the Golden Turtle, the turtle claw used as a crossbow trigger, Cao Lo
##   making the magic crossbow (No Than / No Lien Chau), the snail-spiral shape.
## In the game: a crossbow emplacement stands in the inner citadel and shoots the nearest enemy
## in range while it has bronze arrowheads. The hero keeps it supplied by standing at the arrow
## store (gold ring). The three ramparts come from the map (src/data/maps.json, ep02).
## GAME DESIGN, NOT HISTORY: range, damage, rate, ammo numbers and the store position.
## The legend line in the toasts is always marked with the word "legend".

const STR_PATH := "res://src/data/ui/rule_co_loa.json"
const TOWER := Vector2(0.5, 0.41)      # fractions of the world
const STORE := Vector2(0.5, 0.6)
const RANGE := 540.0
const FIRE_EVERY := 0.8
const DMG := 17.0
const MAX_AMMO := 16.0
const START_AMMO := 12.0
const STORE_R := 95.0
const REFILL := 5.0                    # arrowheads per second at the store
const WAVE_REFILL := 6.0               # news of fresh supplies when a wave is cleared
const INK := UI.INK
const WOOD := Color("7a4a26")
const BRONZE := Color("b0793a")

var run
var S: Dictionary = {}
var tower := Vector2.ZERO
var store := Vector2.ZERO
var ammo := START_AMMO
var cd := 1.0
var shots := 0
var bolts: Array = []                  # {a, b, age}
var _t := 0.0
var _said := {}
var _low_said := false


func _s(key: String) -> String:
	if S.has(key):
		return Loc.pick(S[key])
	return Loc.t(key)


func setup(r) -> void:
	run = r
	if FileAccess.file_exists(STR_PATH):
		var f := FileAccess.open(STR_PATH, FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				S = parsed
	var ws := Vector2(run.WW, run.WH)
	tower = TOWER * ws
	store = STORE * ws


func _say(id: String, key: String, col: Color) -> void:
	if _said.has(id) or run.bot or not Fx.main:
		return
	_said[id] = true
	Fx.main.toast(_s(key), col)


func on_wave_start(cycle: int) -> void:
	if cycle == 0:
		_say("intro", "cl_rule_intro", UI.GREEN)
	elif cycle == 1:
		_say("fact", "cl_rule_fact", UI.GOLD)
	elif run.boss_cycle:
		_say("legend", "cl_rule_legend", UI.GOLD)


func on_cycle_done(_cycle: int) -> void:
	ammo = minf(MAX_AMMO, ammo + WAVE_REFILL)
	if run.bot:
		print("BOT co_loa ammo=%.1f shots=%d t=%.1f" % [ammo, shots, run.time_total])


func update(delta: float) -> void:
	_t += delta
	for b in bolts:
		b["age"] = float(b["age"]) + delta
	bolts = bolts.filter(func(b): return float(b["age"]) < 0.18)
	if is_instance_valid(run.player) and run.player.position.distance_to(store) < STORE_R:
		if ammo < MAX_AMMO:
			ammo = minf(MAX_AMMO, ammo + REFILL * delta)
			_say("store", "cl_rule_store", UI.GREEN)
			if ammo >= 3.0:
				_low_said = false
	cd -= delta
	if cd > 0.0:
		return
	var best = null
	var bd := RANGE
	for e in run.enemies:
		if not is_instance_valid(e) or e.hp <= 0.0 or e.spawn_t > 0.0:
			continue
		var d: float = e.position.distance_to(tower)
		if d < bd:
			bd = d
			best = e
	if best == null:
		return
	if ammo < 1.0:
		if not _low_said:
			_low_said = true
			_say("empty", "cl_rule_empty", UI.RED)
			run._float_text(tower + Vector2(0, -90), _s("cl_rule_empty_short"), UI.RED)
		return
	ammo -= 1.0
	shots += 1
	cd = FIRE_EVERY
	bolts.append({"a": tower, "b": best.position, "age": 0.0})
	Sfx.play("shoot", 0.9, 1.1)
	run._damage_enemy(best, DMG, true)


func bot_goal() -> Vector2:
	if ammo < 4.0:
		return store
	return Vector2.INF


func hud_text() -> String:
	var line := _s("cl_rule_hud") % [int(ceil(ammo)), int(MAX_AMMO)]
	if ammo < 1.0:
		line += "\n" + _s("cl_rule_hud_empty")
	return line


# ---------------------------------------------------------------- drawing
func draw_world(c: Node2D) -> void:
	# arrow store: a gold ring, with bronze arrowhead heaps
	var full := ammo >= MAX_AMMO
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	DrawKit.disc(c, store, STORE_R, Color(UI.GOLD, 0.07 if full else 0.12))
	DrawKit.circle_line(c, store, STORE_R, Color(UI.GOLD, 0.3 if full else 0.35 + 0.3 * pulse), 4.0, 40)
	for i in 5:
		var o := Vector2(-34 + i * 17, 6 - (i % 2) * 14)
		_arrowhead(c, store + o, 1.0)
	DrawKit.rect(c, Rect2(store + Vector2(-46, 18), Vector2(92, 12)), INK)
	DrawKit.rect(c, Rect2(store + Vector2(-43, 20), Vector2(86, 8)), WOOD)
	# crossbow emplacement: a wooden platform and a big bow
	DrawKit.disc(c, tower, 54.0, INK)
	DrawKit.disc(c, tower, 50.0, Color(WOOD, 0.95))
	DrawKit.circle_line(c, tower, RANGE, Color(UI.GOLD, 0.12), 3.0, 72)
	var aim := Vector2.UP
	var near = _nearest_for_aim()
	if near != null:
		aim = (near.position - tower).normalized()
	var side := aim.orthogonal()
	var bow := PackedVector2Array()
	for k in 9:
		var u := float(k) / 8.0 * 2.0 - 1.0
		bow.append(tower + aim * (26.0 - 20.0 * u * u) + side * (44.0 * u))
	DrawKit.pline(c, bow, INK, 9.0)
	DrawKit.pline(c, bow, BRONZE, 5.0)
	DrawKit.line(c, bow[0], bow[8], INK, 3.0)
	DrawKit.line(c, tower - aim * 12.0, tower + aim * 40.0, INK, 7.0)
	DrawKit.line(c, tower - aim * 12.0, tower + aim * 40.0, WOOD.lightened(0.2), 4.0)


func _nearest_for_aim():
	var best = null
	var bd := RANGE
	for e in run.enemies:
		if is_instance_valid(e) and e.hp > 0.0:
			var d: float = e.position.distance_to(tower)
			if d < bd:
				bd = d
				best = e
	return best


func _arrowhead(c: Node2D, p: Vector2, k: float) -> void:
	# a three-edged bronze arrowhead (the real find), drawn as a small triangle
	var pts := PackedVector2Array([p + Vector2(0, -12) * k, p + Vector2(7, 6) * k, p + Vector2(-7, 6) * k])
	DrawKit.poly(c, pts, BRONZE)
	var edge := pts.duplicate()
	edge.append(edge[0])
	DrawKit.pline(c, edge, INK, 2.0)


func overlay_active() -> bool:
	return not bolts.is_empty()


func draw_overlay(o: Node2D) -> void:
	for b in bolts:
		var k := 1.0 - float(b["age"]) / 0.18
		DrawKit.line(o, b["a"], b["b"], Color(BRONZE.lightened(0.3), k), 3.0)


## Ammo bar above the tower.
func draw_spot(o: Node2D) -> void:
	var w := 90.0
	var r := clampf(ammo / MAX_AMMO, 0.0, 1.0)
	var at := tower + Vector2(-w * 0.5, -72.0)
	DrawKit.rect(o, Rect2(at - Vector2(2, 2), Vector2(w + 4, 14)), INK)
	DrawKit.rect(o, Rect2(at, Vector2(w * r, 10)), UI.GOLD if ammo >= 4.0 else UI.RED)
