extends MultiMeshInstance3D
## The 2D marks that belong on the ground (circles and lanes of the rules and the commanders, guards, event goals), drawn by
## the very same painters as the 2D battle into a transparent viewport and laid flat on the water. One battle pixel is
## one pixel of it, so a circle covers exactly what the rules hit. It renders only while there is something to show.
## The sheet is a batch of one, so that it needs no program of its own (flat.gdshader, shape 4).

const Coords := preload("res://src/view3d/coords.gd")
const FLAT := preload("res://src/view3d/shaders/flat.gdshader")
const DrawKit := preload("res://src/game/draw_kit.gd")
const AREA := Vector2(1440, 960)   # battle pixels covered ...
const NORTH := 130.0               # ... round a point so far up from the middle of the picture: one sees farther there

var run
var port: SubViewport
var pen: Node2D
var busy := false
var renders := 0                   # how often it was painted (tests, tuning)
var _corner := Vector2.ZERO
var _scale := 1.0
var _turn := false


func setup(r) -> void:
	run = r
	port = SubViewport.new()
	port.transparent_bg = true
	port.disable_3d = true
	port.gui_disable_input = true
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	port.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(port)
	pen = Node2D.new()
	pen.draw.connect(_paint)
	port.add_child(pen)
	var q := PlaneMesh.new()
	q.size = AREA * Coords.M
	var m := ShaderMaterial.new()
	m.shader = FLAT
	m.render_priority = 3
	m.set_shader_parameter("canvas", port.get_texture())
	q.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = q
	multimesh.instance_count = 1
	multimesh.set_instance_transform(0, Transform3D())
	multimesh.set_instance_color(0, Color.WHITE)
	multimesh.set_instance_custom_data(0, Color(4, 0, 0, 0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_low(false)


## Half the resolution under low effects.
func set_low(low: bool) -> void:
	_scale = 0.5 if low else 1.0
	port.size = Vector2i(AREA * _scale)
	pen.scale = Vector2.ONE * _scale


## After the camera: `middle` = what it looks at (battle pixels), `y` = the height of the water or the ground.
func step(middle: Vector2, y: float) -> void:
	_turn = not _turn
	if _turn and busy and run.enemies.size() > 20:   # a crowd: every other frame; the sheet stays where it was painted
		return
	var extras = get_parent().extras
	var own: bool = extras.wants_marks()
	var now := _wanted()
	if own and not now:   # marks of a rule connector alone: they stay as painted until it says they changed or we moved on
		var at := (middle - AREA * 0.5 - Vector2(0.0, NORTH)).round()
		if visible and not extras.changed() and at.distance_to(_corner) < 48.0:
			return
		now = true
	if now or busy:   # once more after the last mark, to leave it empty
		_corner = (middle - AREA * 0.5 - Vector2(0.0, NORTH)).round()
		pen.position = -_corner * _scale
		pen.queue_redraw()
		port.render_target_update_mode = SubViewport.UPDATE_ONCE
		position = Coords.to3(_corner + AREA * 0.5, y)
		renders += 1
	busy = now
	visible = now


func _wanted() -> bool:
	var painted: bool = get_parent().extras.rule_painted()
	if (run.line_rule and not painted) or run._mark_midstream() or run.tut >= 0:
		return true
	if (run.zero_in != null and run.zero_in.wind_t > 0.0) or (run.coach != null and run.coach.overlay_active()):
		return true
	if run.elites != null and (run.elites.fire_t > 0.0 or is_instance_valid(run.elites.champ)):
		return true
	if run.events != null and (str(run.events.state) == "on" or run.events._tick_t > 0.0):
		return true
	if run.boons != null and not (run.boons.burns.is_empty() and run.boons.rings.is_empty() and run.boons.darts.is_empty()):
		return true
	var hills: bool = not get_parent()._even
	for e: Unit in run.enemies:   # as _marked(), written out: a crowd is asked in every frame
		if is_instance_valid(e) and (e.stuck_t > 0.0 or (e.recover_t > 0.0 and e.kind == "light") or e.foe == "shield" or (hills and (e.wind_t > 0.0 or e.charge_t > 0.7))):
			return true
	for m in run._modules():
		if m == null or m == run.coach or m == run.boons or (painted and m == run.rule):
			continue
		if m.has_method("draw_spot") and (not "folk" in m or not m.folk.is_empty()):
			return true
		if m.has_method("draw_world") or (m.has_method("draw_overlay") and (not m.has_method("overlay_active") or m.overlay_active())):
			return true
	return false


## Its wind-up is a quad of fx3d.gd where the ground is even, so a fight seldom needs the sheet at all.
func _marked(e: Unit) -> bool:
	return e.stuck_t > 0.0 or e.foe == "shield" or e.is_open() or ((e.wind_t > 0.0 or e.charge_t > 0.7) and not get_parent()._even)


func _paint() -> void:
	var extras = get_parent().extras
	var painted: bool = extras.rule_painted()   # its connector draws the rule: none of the 2D pictures of it
	_all("draw_world", painted)
	extras.marks(pen)
	if run.line_rule and not painted:
		pen.draw_line(Vector2(-240, run.LINE_Y), Vector2(run.WW + 240.0, run.LINE_Y), Color(1, 1, 1, 0.4) if run.line_hp > 3 else Color(0.85, 0.15, 0.1, 0.8), 4.0)
	if run._mark_midstream():
		run._draw_midstream(pen)
	_all("draw_spot", painted)
	if run.zero_in != null:
		run.zero_in.draw_ground(pen)
	if run.elites != null:
		run.elites.draw_ground(pen)
		if is_instance_valid(run.elites.champ) and not run.elites._marks.is_empty() and is_instance_valid(run.elites._marks[0]):
			pen.draw_set_transform(run.elites.champ.position)
			run.elites._marks[0].paint(pen)
			pen.draw_set_transform(Vector2.ZERO)
	if run.events != null:
		run.events.draw_ground(pen)
	for e: Unit in run.enemies:
		if not is_instance_valid(e):
			continue
		if e.charge_t > 0.7 and not get_parent()._even:
			DrawKit.warn_lane(pen, e.position, e.charge_dir, 392.0 + e.radius, e.radius * 1.6, 1.0 - (e.charge_t - 0.7) / 0.8,
				run.Pal.pick("bad", UI.RED), e.charge_t <= 0.7 + run.CL.AIM_LOCK)
		if _marked(e):
			var wind := e.wind_t
			if get_parent()._even:
				e.wind_t = 0.0   # drawn by fx3d.gd
			pen.draw_set_transform(e.position)
			e._draw_marks(e.fog_alpha, pen)
			e.wind_t = wind
			pen.draw_set_transform(Vector2.ZERO)
	if is_instance_valid(run.player):
		if run.tut >= 0 and not run.hud_touchy:
			run._draw_practice(pen)
		_all("draw_near", painted)
	for m in run._modules():
		if m == run.bossctl and m != null and m._cap_t > 0.0:   # the word stands upright (extras.gd)
			DrawKit.inked_ring(pen, m._cap_pos, 84.0, UI.GOLD)
			continue
		if painted and m == run.rule:
			continue
		if m != null and m.has_method("draw_overlay") and (not m.has_method("overlay_active") or m.overlay_active()):
			m.draw_overlay(pen)


func _all(hook: String, without_rule: bool) -> void:
	for m in run._modules():
		if m == null or not m.has_method(hook) or without_rule and m == run.rule:
			continue
		if m == run.side and str(m.kind) == "rescue":   # the people stand there themselves (extras.gd): only their ring
			if hook == "draw_spot":
				for f: Dictionary in m.folk:
					if not f["saved"]:
						DrawKit.circle_line(pen, f["p"], 36.0, Color("ffd24d", 0.95), 3.5, 32)
			continue
		if m == run.boons:   # its fires burn upright (extras.gd); rings and darts lie here
			var fires: Array = m.patches
			m.patches = []
			m.call(hook, pen)
			m.patches = fires
			continue
		m.call(hook, pen)
