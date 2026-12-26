extends Node2D
## Defend levels: keeps the thing to be protected visible (run.gd loses the battle when it falls).
## A health bar with a label above the target, a warning on the first hit and at 50% / 25%, and a jade
## arrow at the screen edge while it is being hit out of view. Reads run.target, run.cam and run.state.
## Attached by run.gd only when a defend target exists; redraws only when something it shows changes.

const DrawKit := preload("res://src/game/draw_kit.gd")
const Goals := preload("res://src/core/goals_logic.gd")
const HudSkin := preload("res://src/game/hud_skin.gd")
const Pal := preload("res://src/core/palette.gd")
const ALERT_T := 2.5        # the edge arrow stays this long after the last hit
const MARGIN := 70.0        # arrow distance from the screen edge (clear of the HUD)
const BAR := Vector2(140.0, 14.0)
const RIM := 2.0
const WORDS_T := 10.0       # the words stand over the bar this long; later the bar alone says it
const FONT_PX := 18
const FONT_PX_TOUCH := 23   # a phone shows the canvas at about half size
const VIEW := Vector2(1280.0, 720.0)

var run
var _hp := -1.0
var _told := 0
var _since := 100.0         # seconds since the last warning
var _alert := 0.0
var _arrow := Vector2.INF   # world position of the edge arrow, INF when not shown
var _label := ""
var _words := 0.0           # seconds of play with the words up
var _track: StyleBox
var _fills: Array[StyleBox] = []  # healthy, half, low
var _pal := ""


func setup(run_node) -> void:
	run = run_node
	z_index = 5
	_skin()


## Bar pieces from the HUD atlas, made once (and again if the palette option changes).
func _skin() -> void:
	_pal = Pal.mode()
	var solid := UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia()
	_track = HudSkin.box(Color(UI.HUD_BG, 1.0 if solid else 0.82), UI.INK, 7, int(RIM), 0)
	_fills.clear()
	for c: Color in [Pal.pick("ally", UI.JADE), Pal.pick("warn", UI.GOLD), Pal.pick("bad", UI.RED)]:
		_fills.append(HudSkin.box(c, Color(c, 0.0), 5, 0, 0))
	HudSkin.flush()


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
		arrow = edge_point(run.cam.get_screen_center_position(), t.position, Vector2(maxf(VIEW.x, float(run.get("VW") if run.get("VW") != null else 0.0)), VIEW.y))
	if arrow != _arrow and (arrow == Vector2.INF or _arrow == Vector2.INF or arrow.distance_squared_to(_arrow) > 1.0):
		_arrow = arrow
		changed = true
	if str(run.state) == "play":
		_words = minf(_words + delta, WORDS_T)
	# back again when half is lost: then it is the thing to do
	var label := Loc.t("goal_watch_label") if _words < WORDS_T or hp <= t.max_hp * 0.5 else ""
	if label != _label:
		_label = label
		changed = true
	if changed:
		queue_redraw()


## Where the arrow goes for a target at `at` seen by a camera centred on `centre`; INF while it is on screen.
static func edge_point(centre: Vector2, at: Vector2, view := VIEW) -> Vector2:
	var d := at - centre
	var half := view * 0.5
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
	if _track == null or _pal != Pal.mode():
		_skin()
	draw_style_box(_track, Rect2(top, BAR).grow(RIM))
	# never narrower than its own round ends
	draw_style_box(_fills[0 if frac > 0.5 else (1 if frac > 0.25 else 2)], Rect2(top, Vector2(maxf(BAR.x * frac, 10.0), BAR.y)))
	for k: float in [0.25, 0.5]:  # where the warnings come
		draw_rect(Rect2(top + Vector2(BAR.x * k - 1.0, BAR.y - 5.0), Vector2(2.0, 5.0)), UI.INK)
	if _label != "":
		var at := top + Vector2(-50.0, -7.0)
		var px := FONT_PX_TOUCH if run.get("hud_touchy") == true else FONT_PX
		draw_string_outline(UI.FONT_STRONG, at, _label, HORIZONTAL_ALIGNMENT_CENTER, BAR.x + 100.0, px, 6, UI.INK)
		draw_string(UI.FONT_STRONG, at, _label, HORIZONTAL_ALIGNMENT_CENTER, BAR.x + 100.0, px, UI.PAPER)
	if _arrow != Vector2.INF:
		var dir: Vector2 = (t.position - _arrow).normalized()
		var side := dir.orthogonal()
		var pts := PackedVector2Array([_arrow + dir * 30.0, _arrow - dir * 14.0 + side * 22.0, _arrow - dir * 4.0, _arrow - dir * 14.0 - side * 22.0])
		DrawKit.tri_q(self, pts[0], pts[1], pts[2], UI.JADE_LIGHT)
		DrawKit.tri_q(self, pts[0], pts[2], pts[3], UI.JADE_LIGHT)
		pts.append(pts[0])
		DrawKit.pline(self, pts, UI.INK, 3.0)
