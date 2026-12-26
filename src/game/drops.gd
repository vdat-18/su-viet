extends Node2D
## What the hero's kills leave on the ground: a reason to walk into the space just won. Attached by run.gd (`run.drops`)
## under the units. No words and no luck: every third light soldier or archer leaves a drum (a little special meter),
## every heavy and every champion a rice bundle (a little health, or meter at full health). Any of them also mends the
## place he defends a little. Merit is paid at the kill, so nothing earned is ever lost with a token.
## Rules and numbers: src/core/combat_logic.gd ("drops").
##   drops.on_kill(unit)   run._kill, for the hero's own kills;  drops.update(delta)  every battle step
## For the test bot: goal() is the nearest token worth walking to (INF = none); stats() counts them.

const CL := preload("res://src/core/combat_logic.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const Access := preload("res://src/core/access.gd")

const DRUM := "drum"
const RICE := "rice"
const LEAF := Color("5f8f3e")
const LEAF_DARK := Color("3c6428")
const FLY_FROM := 420.0
const FLY_UP := 1500.0          # it gathers speed on the way to the hero

var run = null
var items: Array[Dictionary] = []   # {p, kind, t (age), v (flying speed, 0 = lying there)}
var _count := 0                     # light soldiers and archers beaten since the battle began
var _wait := 0.0
var _dropped := 0
var _taken := 0
var _auto := 0


func setup(r) -> void:
	run = r


func on_kill(e: Unit) -> void:
	var kind := RICE if e.kind == "heavy" or e.has_meta("champion") else ""
	if e.is_boss:
		return
	if kind == "":
		_count += 1
		if not CL.drops_now(_count):
			return
		kind = DRUM
	while items.size() >= CL.DROP_CAP:
		_auto += 1
		_give(items.pop_front())   # the oldest comes by itself
	items.append({"p": _place(e.position), "kind": kind, "t": 0.0, "v": 0.0})
	_dropped += 1
	_wait = 0.0


## Where a hero can stand: inside the map (or between the banks), out of rocks and walls.
func _place(at: Vector2) -> Vector2:
	var top: float = 70.0 if run.land else run._bank_top() + 50.0
	var low: float = run.WH - 70.0 if run.land else run._bank_bot() - 50.0
	var p := Vector2(clampf(at.x, 60.0, run.WW - 60.0), clampf(at.y + (14.0 if run.land else 0.0), top, low))
	return run.terrain.push_out(p, 34.0) if run.terrain != null else p


func update(delta: float) -> void:
	if items.is_empty():
		if _wait >= 0.0:
			_wait = -1.0
			queue_redraw()   # clear the last one
		return
	var flying := false
	for i in range(items.size() - 1, -1, -1):
		var it := items[i]
		it["t"] = float(it["t"]) + delta
		var at: Vector2 = it["p"]
		var to: Vector2 = run.coop.picker_pos(at) if run.coop else run.player.position
		if it["v"] <= 0.0 and at.distance_squared_to(to) < CL.DROP_PULL * CL.DROP_PULL and (run.player.hp > 0.0 or run.coop):   # two players: picker_pos is a standing one
			it["v"] = FLY_FROM
		if it["v"] > 0.0:
			flying = true
			it["v"] = float(it["v"]) + FLY_UP * delta
			at = at.move_toward(to, float(it["v"]) * delta)
			it["p"] = at
			if at.distance_squared_to(to) < 24.0 * 24.0:
				items.remove_at(i)
				_taken += 1
				_give(it)
		elif it["t"] >= CL.DROP_LIFE:
			items.remove_at(i)
	_wait -= delta
	if flying or _wait <= 0.0:
		_wait = 0.1 if DrawKit.low else 0.05
		queue_redraw()


func _give(it: Dictionary) -> void:
	var who: Unit = run.player
	if run.coop and run.coop.unit != null and run.coop.picker_pos(it["p"]) != run.player.position:
		who = run.coop.unit
	var tone := UI.GOLD
	if it["kind"] == RICE and who.hp > 0.0 and who.hp < who.max_hp:
		who.hp = minf(who.max_hp, who.hp + CL.DROP_HEAL)
		tone = UI.JADE
	else:
		run._gain_meter(CL.DROP_METER_RICE if it["kind"] == RICE else CL.DROP_METER)
	run.hitfx.ring(who.position, 26.0, 52.0, tone)
	var place: Unit = run.target
	if place != null and place.hp > 0.0 and place.hp < place.max_hp:   # fetching it must not cost the place he defends
		place.hp = minf(place.max_hp, place.hp + CL.DROP_PLACE)
		run.hitfx.ring(place.position, 50.0, 78.0, UI.JADE)
	Sfx.play("upgrade", 0.4, 1.4)


## The nearest token the bot can still reach, with no enemy standing on it.
func goal() -> Vector2:
	var me: Vector2 = run.player.position
	var best := Vector2.INF
	var near := 1e9
	for it in items:
		var p: Vector2 = it["p"]
		var d := p.distance_to(me)
		if d >= near or d > (CL.DROP_LIFE - float(it["t"])) * run.player.speed + CL.DROP_PULL:
			continue
		var clear := true
		for e: Unit in run.enemies:
			if e.position.distance_squared_to(p) < 130.0 * 130.0 and not e.is_stuck():
				clear = false
				break
		if clear:
			best = p
			near = d
	return best


func stats() -> Dictionary:
	return {"dropped": _dropped, "taken": _taken, "auto": _auto}


func _draw() -> void:
	var calm := Access.reduce_motion()
	for it in items:
		var t := float(it["t"])
		var a := 1.0
		var left := CL.DROP_LIFE - t
		if left < CL.DROP_BLINK and it["v"] <= 0.0:   # a soft pulse (2 a second), only a fade with reduced motion
			a = 0.35 + 0.65 * left / CL.DROP_BLINK if calm else 0.65 + 0.35 * cos(left * TAU * 2.0)
		var pop := 1.0 if calm else minf(1.0, 0.5 + t * 3.0)
		var at: Vector2 = it["p"] + Vector2(0.0, 0.0 if calm else sin(t * 4.0) * 3.0)
		DrawKit.oval_q(self, (it["p"] as Vector2) + Vector2(0, 17), 15.0, 5.0, Color(0.1, 0.06, 0.02, 0.28 * a))
		if it["kind"] == RICE:
			_rice(at, pop, a)
		else:
			_drum(at, pop, a)


## A little drum seen from above: red rim, pale skin, gold sun.
func _drum(p: Vector2, k: float, a: float) -> void:
	DrawKit.disc(self, p, 16.0 * k, Color(UI.INK, a))
	DrawKit.disc(self, p, 13.5 * k, Color(UI.RED, a))
	DrawKit.disc(self, p, 9.5 * k, Color(UI.PAPER_LIGHT, a))
	DrawKit.lozenge_q(self, p, 6.0 * k, Color(UI.GOLD, a))


## Rice wrapped in a leaf: a green square on its corner, tied with string.
func _rice(p: Vector2, k: float, a: float) -> void:
	DrawKit.lozenge_q(self, p, 21.0 * k, Color(UI.INK, a))
	DrawKit.lozenge_q(self, p, 17.5 * k, Color(LEAF, a))
	DrawKit.lozenge_q(self, p, 8.0 * k, Color(UI.PAPER_LIGHT, a))
	for d: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
		DrawKit.line_q(self, p - d * 8.5 * k, p + d * 8.5 * k, 2.5 * k, Color(LEAF_DARK, a))
