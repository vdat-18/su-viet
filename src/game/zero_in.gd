extends Node2D
## Who stands in one place gets stones thrown at that place: a red circle on the ground, three stones in the air, and the
## moment they land everything of the hero's inside the circle is hit. Two steps aside, or a dash, and they hit nothing.
## Each throw at the same place is a little harder than the last; leaving it starts the count over. Attached by run.gd
## (`run.zero_in`), one-hero battles only: never on easy, in a boss duel, or in the first wave of the game.
## Nobody throws who has not noticed the hero (rule.unaware). A hazard boss (tiger, storm, flood) has no stones: circle only.
## Rules and numbers: src/core/combat_logic.gd ("zero in"). A game mechanic, not history.
##   zero_in.update(delta)  every battle step;  clear()  the wave is over
## For the test bot: way_out() is the way off the marked place (ZERO = nothing coming).

const CL := preload("res://src/core/combat_logic.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const STONES: Array[Vector2] = [Vector2(-20, 8), Vector2(16, 16), Vector2(4, -18)]   # where the three land

var run = null
var at := Vector2.ZERO      # the marked place ...
var wind_t := 0.0           # ... and the time until the stones land; 0 = none in the air
var wind_max := 1.0
var throws := 0             # already thrown at this place
var _spot := Vector2.INF    # where the hero has been standing ...
var _still_t := 0.0         # ... and for how long
var _from := Vector2.ZERO
var _aimed := Vector2.INF   # _spot when the throw began: another one by the time it lands = he has left the place
var _stones := true         # false: a hazard boss, nothing in the air
var _shown := false
var _air: Node2D            # the stones: above the fighters


func setup(r) -> void:
	run = r
	_air = Node2D.new()
	_air.z_index = 4
	_air.draw.connect(_draw_stones)
	add_child(_air)


func clear() -> void:
	wind_t = 0.0
	throws = 0
	_still_t = 0.0
	_show()


func update(delta: float) -> void:
	if run.coop != null:   # two players: one may have to stand by the other
		return
	var here: Vector2 = run.player.position
	if here.distance_squared_to(_spot) > CL.ZERO_STAY * CL.ZERO_STAY:
		_spot = here
		_still_t = 0.0
		throws = 0
	if wind_t > 0.0:
		wind_t -= delta
		if wind_t <= 0.0:
			wind_t = 0.0
			_land()
		_show()
		return
	if run.enemies.is_empty() or run.tut >= 0 or not CL.zeroes_in(run.diff, run.cycle == 0 and run._first_battle()):
		_still_t = 0.0
		return
	_still_t += delta
	if _still_t < CL.ZERO_AFTER:
		return
	var by := _thrower(here, CL.HIDDEN_SEE if _hidden(here) else CL.ZERO_FAR)
	if by == null:
		_still_t = CL.ZERO_AFTER - 0.5   # nobody near: look again in half a second, not every frame
		return
	at = here
	_from = by.position
	_aimed = _spot
	_stones = not by.has_meta("hazard")
	wind_max = CL.zero_wind(run.helper or run.auto_attack)
	wind_t = wind_max
	_still_t = CL.ZERO_AFTER - CL.ZERO_GAP
	Sfx.play("windup")
	_show()


## Reeds and forest on a big field hide him from those far off, until he strikes from there: then everybody knows.
func _hidden(here: Vector2) -> bool:
	return run.combo_t <= 0.0 and run.terrain != null and (run.WW > run.W or run.WH > run.H) and run.terrain.is_hidden(here)


## The nearest enemy who could throw. Asked once a throw.
func _thrower(here: Vector2, far: float) -> Unit:
	var best: Unit = null
	var near := far * far
	var asks: bool = run.rule != null and run.rule.has_method("unaware")
	for e: Unit in run.enemies:
		var d := e.position.distance_squared_to(here)
		if d < near and e.spawn_t <= 0.0 and not e.retreating and not e.is_stuck() and not (run.squads != null and run.squads.is_routing(e)) \
				and not (asks and run.rule.unaware(e)):
			near = d
			best = e
	return best


func _land() -> void:
	throws += 1
	run._particle(at, Color(0.7, 0.55, 0.35, 0.95), 10)
	Sfx.play("boom", 0.4, 1.3)
	if run.player.position.distance_to(at) <= CL.ZERO_R + run.player.radius * 0.5:
		run._hurt_player(CL.zero_damage(throws) * float(run.dm["damage"]) * (run.HELPER_DMG if run.helper else 1.0))
	if _spot != _aimed:
		throws = 0   # it was thrown at the place he left: the new one starts from nothing


func way_out() -> Vector2:
	if wind_t <= 0.0:
		return Vector2.ZERO
	var off: Vector2 = run.player.position - at
	if off.length() > CL.ZERO_R + run.player.radius + 8.0:
		return Vector2.ZERO
	return off.normalized() if off.length() > 6.0 else (at - _from).normalized().orthogonal()


func _show() -> void:
	if wind_t > 0.0 or _shown:
		_shown = wind_t > 0.0
		queue_redraw()
		_air.queue_redraw()


func _draw() -> void:
	draw_ground(self)


func draw_ground(o: CanvasItem) -> void:
	if wind_t > 0.0:
		DrawKit.warn_ring(o, at, CL.ZERO_R, 1.0 - wind_t / wind_max, Pal.pick("bad", Color(0.85, 0.15, 0.1)), wind_t <= CL.AIM_LOCK)


## Three stones in an arc from the thrower to the circle.
func _draw_stones() -> void:
	if wind_t <= 0.0 or not _stones:
		return
	var k := 1.0 - wind_t / wind_max
	for s in STONES:
		var p := _from.lerp(at + s, k) - Vector2(0.0, 4.0 * k * (1.0 - k) * CL.ZERO_ARC)
		DrawKit.disc(_air, p, 9.0, UI.INK)
		DrawKit.disc(_air, p, 6.5, Color("a08a6a"))
