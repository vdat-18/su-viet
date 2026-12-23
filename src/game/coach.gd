extends Node2D
const DrawKit := preload("res://src/game/draw_kit.gd")
## Coach: short tactical tips for kids during battle (see docs/modules.md).
## Each tip is shown once per save (Save.mark_seen("coach_<id>")), as a toast that never
## pauses play. At most one tip every GAP seconds, never while the controls tutorial runs,
## and only when no other toast is on screen, so it does not drown the history messages.
## Tips are about game mechanics only; they make no historical claim.

const GAP := 8.0          # seconds between two tips
const WARMUP := 4.0       # let the wave banner and first toasts pass
const CHECK := 0.25       # conditions are checked 4 times a second
const STRINGS := "res://src/data/ui/coach.json"
const FOCUS_TIME := 3.5   # seconds a ring points at what the tip talks about

var run
var _strings: Dictionary = {}
var _gap := WARMUP
var _check := 0.0
var _play_t := 0.0
var _focus: Node2D = null
var _focus_t := 0.0
var _off := false


func setup(_run) -> void:
	if FileAccess.file_exists(STRINGS):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STRINGS))
		if parsed is Dictionary:
			_strings = parsed
	# teachers can turn the tutorial off; the coach is part of it
	_off = bool(Save.get_v("tutorial_off", false))


func update(delta: float) -> void:
	if _focus_t > 0.0:
		_focus_t -= delta
		if _focus_t <= 0.0 or not is_instance_valid(_focus):
			_focus = null
			_focus_t = 0.0
	if _off or run == null or str(run.get("state")) != "play" or not is_instance_valid(run.player):
		return
	if int(run.get("tut")) >= 0:
		return  # the controls tutorial is talking
	_play_t += delta
	_gap -= delta
	_check -= delta
	if _gap > 0.0 or _check > 0.0:
		return
	_check = CHECK
	if Fx.main == null or (Fx.main.get("toast_box") != null and (Fx.main.toast_box as Node).get_child_count() > 0):
		return  # another message is showing
	_try_tips()


## In priority order: the first tip whose moment has come and that was never shown.
func _try_tips() -> void:
	var p: Vector2 = run.player.position
	var ter = run.terrain
	var big: bool = run.WW > 1280.0 or run.WH > 720.0
	var allies := _allies()
	# hurt: the most urgent one
	if run.player.hp < run.player.max_hp * 0.35:
		if _show("low_hp_army" if allies > 0 else "low_hp", "low_hp", null):
			return
	# hidden in forest / reeds / tall grass: ambush works only on the big battlefields
	if ter != null and big and ter.is_hidden(p):
		if _show("cover", "cover", null):
			return
	# an enemy officer (with a banner) close enough to see
	var off = _officer_near(p)
	if off != null and _show("officer", "officer", off):
		return
	# troops to command (after a few seconds, so the hero has moved a bit first)
	if allies > 0 and _play_t > 6.0 and _show("allies", "allies", null):
		return
	# a squad is fleeing
	if _any_routing() and _show("rout", "rout", null):
		return
	# archers about, and the hero stands in the open
	if ter != null and _archer_near(p) and ter.cover(p) < 0.05:
		if _show("shelter", "shelter", null):
			return
	# wading through marsh (rivers and spike fields slow too, but the text is about marsh)
	if ter != null and ter.has_method("in_zone") and ter.in_zone(p, "marsh") and run.player.vel.length() > 20.0:
		if _show("marsh", "marsh", null):
			return
	# on a road
	if ter != null and big and ter.speed_mul(p) > 1.1 and _play_t > 20.0:
		_show("road", "road", null)


## Shows the tip once per save. Returns true when it was shown now.
func _show(key: String, seen_id: String, focus) -> bool:
	if Save.d["seen"].has("coach_" + seen_id):
		return false
	Save.mark_seen("coach_" + seen_id)
	Fx.main.toast(_t("coach_prefix") + ": " + _t("coach_" + key), UI.GREEN)
	Sfx.play("upgrade", 0.5)
	_gap = GAP
	if focus != null:
		_focus = focus
		_focus_t = FOCUS_TIME
	return true


## The text from Loc when it has it (ui/*.json merged), else from our own file.
func _t(key: String) -> String:
	var s := Loc.t(key)
	if s != key:
		return s
	return Loc.pick(_strings.get(key, key))


func _allies() -> int:
	var army = run.army
	if army == null:
		return 0
	if army.has_method("alive_count"):
		return int(army.alive_count())
	return (army.allies as Array).size()


func _officer_near(p: Vector2):
	for e in run.enemies:
		if not is_instance_valid(e) or e.hp <= 0.0 or not e.has_meta("officer"):
			continue
		if run.fog and e.fog_alpha < 0.5:
			continue  # hidden in the fog: do not point at it
		if absf(e.position.x - p.x) < 560.0 and absf(e.position.y - p.y) < 320.0:
			return e
	return null


func _archer_near(p: Vector2) -> bool:
	for e in run.enemies:
		if is_instance_valid(e) and e.kind == "archer" and e.hp > 0.0 and e.position.distance_to(p) < 480.0:
			return true
	return false


func _any_routing() -> bool:
	var sq = run.squads
	if sq == null or not sq.has_method("is_routing"):
		return false
	for e in run.enemies:
		if sq.is_routing(e):
			return true
	return false


## run.gd skips the overlay redraw while nothing wants it.
func overlay_active() -> bool:
	return _focus != null and is_instance_valid(_focus)


## a pulsing gold ring around what the tip is about (the officer)
func draw_overlay(o: Node2D) -> void:
	if _focus == null or not is_instance_valid(_focus):
		return
	var k := 0.5 + 0.5 * sin(_focus_t * 9.0)
	var r: float = float(_focus.get("radius")) + 20.0 + k * 6.0
	var c: Vector2 = _focus.position
	DrawKit.circle_line(o, c, r + 3.0, Color(UI.INK, 0.6), 6.0, 40)
	DrawKit.circle_line(o, c, r, Color(UI.GOLD, 0.6 + 0.4 * k), 4.0, 40)
