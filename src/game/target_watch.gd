extends Node2D
## Defend levels: keeps the thing to be protected visible (run.gd loses the battle when it falls).
## A health bar with a label above the target, a warning on the first hit and at 50% / 25%, and a blue
## arrow at the screen edge while it is being hit out of view. Reads run.target, run.cam and run.state.
## Attached by run.gd only when a defend target exists; redraws only when something it shows changes.

const Goals := preload("res://src/core/goals_logic.gd")
const BLUE := Color(0.2, 0.45, 0.95)
const ALERT_T := 2.5        # the edge arrow stays this long after the last hit
const MARGIN := 70.0        # arrow distance from the screen edge (clear of the HUD)
const BAR := Vector2(140.0, 12.0)
const FONT_PX := 18
const VIEW := Vector2(1280.0, 720.0)

var run
var _hp := -1.0
var _told := 0
var _since := 100.0         # seconds since the last warning
var _alert := 0.0
var _arrow := Vector2.INF   # world position of the edge arrow, INF when not shown
var _label := ""


func setup(run_node) -> void:
	run = run_node
	z_index = 5


func _process(delta: float) -> void:
	var t = run.target if run != null else null
	if t == null or not is_instance_valid(t):
		visible = false
		return
	_since += delta
	_alert = maxf(0.0, _alert - delta)
	var changed := false
	var hp: float = t.hp
	if hp != _hp:
		if _hp >= 0.0 and hp < _hp:
			_alert = ALERT_T
		_hp = hp
		changed = true
	if str(run.state) != "end":
		var lv := Goals.watch_toast(hp / maxf(t.max_hp, 1.0), _told, _since)
		if lv > 0:
			_told = lv
			_since = 0.0
			if Fx.main != null:
				Fx.main.toast(Loc.t(["goal_watch_hit", "goal_watch_half", "goal_watch_low"][lv - 1]), UI.RED)
	var arrow := Vector2.INF
	if _alert > 0.0 and run.cam != null:
		arrow = edge_point(run.cam.get_screen_center_position(), t.position)
	if arrow != _arrow and (arrow == Vector2.INF or _arrow == Vector2.INF or arrow.distance_squared_to(_arrow) > 1.0):
		_arrow = arrow
		changed = true
	var label := Loc.t("goal_watch_label")
	if label != _label:
		_label = label
		changed = true
	if changed:
		queue_redraw()


## Where the arrow goes for a target at `at` seen by a camera centred on `centre`; INF while it is on screen.
static func edge_point(centre: Vector2, at: Vector2) -> Vector2:
	var d := at - centre
	var half := VIEW * 0.5
	if absf(d.x) <= half.x and absf(d.y) <= half.y:
		return Vector2.INF
	var inner := half - Vector2(MARGIN, MARGIN)
	var k := minf(inner.x / maxf(absf(d.x), 0.001), inner.y / maxf(absf(d.y), 0.001))
	return centre + d * k


func _draw() -> void:
	var t = run.target
	if t == null or not is_instance_valid(t) or _hp <= 0.0:
		return
	var frac := clampf(_hp / maxf(t.max_hp, 1.0), 0.0, 1.0)
	var top: Vector2 = t.position + Vector2(-BAR.x * 0.5, -t.tex_h * 0.5 - 18.0)
	draw_rect(Rect2(top - Vector2(2, 2), BAR + Vector2(4, 4)), Color(0, 0, 0, 0.75))
	var col := BLUE if frac > 0.5 else (UI.GOLD if frac > 0.25 else UI.RED)
	draw_rect(Rect2(top, Vector2(BAR.x * frac, BAR.y)), col)
	var text := "%s %d%%" % [_label, ceili(frac * 100.0)]
	var at := top + Vector2(-50.0, -7.0)
	draw_string_outline(UI.FONT_STRONG, at, text, HORIZONTAL_ALIGNMENT_CENTER, BAR.x + 100.0, FONT_PX, 6, Color(0, 0, 0, 0.85))
	draw_string(UI.FONT_STRONG, at, text, HORIZONTAL_ALIGNMENT_CENTER, BAR.x + 100.0, FONT_PX, Color.WHITE)
	if _arrow != Vector2.INF:
		var dir: Vector2 = (t.position - _arrow).normalized()
		var side := dir.orthogonal()
		var pts := PackedVector2Array([_arrow + dir * 30.0, _arrow - dir * 14.0 + side * 22.0, _arrow - dir * 4.0, _arrow - dir * 14.0 - side * 22.0])
		draw_colored_polygon(pts, BLUE)
		pts.append(pts[0])
		draw_polyline(pts, Color.WHITE, 3.0)
