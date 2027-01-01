extends CanvasLayer
## Everything that is read, not stood on: health bars, damage numbers, names, the combo, arrows to what is off the picture.
## Plain 2D over the 3D picture and under the HUD, placed by projection, always the same size.

const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")

var run
var view
var pen: Node2D
var _was := false
var _font: Font


func setup(r, v) -> void:
	run = r
	view = v
	layer = -1   # toasts are on 0, the HUD on 5
	pen = Node2D.new()
	pen.draw.connect(_paint)
	add_child(pen)
	_font = UI.title_font()


func step() -> void:
	var now := _wanted()
	if now or _was:
		pen.queue_redraw()
	_was = now


func _wanted() -> bool:
	if run.hitfx.active() or run.combo >= 3 or run._paper_f > 0 or run.entry_mark_t > 0.0 or not run.scrolls.is_empty() or run.coop != null:
		return true
	if run.hero_ally != null and run.hero_ally.unit != null:
		return true
	return not run.enemies.is_empty() or run.player.hp < run.player.max_hp or (run.events != null and str(run.events.state) == "on")


func _paint() -> void:
	var screen := Rect2(Vector2.ZERO, view.canvas)
	for u: Node in run.layer_units.get_children():
		if u is Unit and (u as Unit).hp < (u as Unit).max_hp and (u as Unit).fog_alpha > 0.5:
			_bar(u)
	if run.elites != null and is_instance_valid(run.elites.champ) and run.elites._marks.size() > 1 and is_instance_valid(run.elites._marks[1]):
		_at(view.head(run.elites.champ) + Vector2(0, -16))
		run.elites._marks[1].paint(pen)
	if run.events != null and str(run.events.state) == "on" and not (str(run.events.plan["id"]) == "flank" and run.events.spawned):
		var p: Vector2 = view.to_screen(run.events.pos, 1.0)
		_at(Vector2(clampf(p.x, 170.0, screen.size.x - 170.0), clampf(p.y, 190.0, screen.size.y - 90.0)))
		run.events._draw_label(pen, Vector2.ZERO)
	if run.hero_ally != null and is_instance_valid(run.hero_ally.unit):
		_at(view.to_screen(run.hero_ally.unit.position, 3.0) - run.hero_ally.unit.position)
		run.hero_ally.draw_tag(pen)
	if run.coop != null and is_instance_valid(run.coop.unit):
		_at(view.to_screen(run.coop.unit.position, 3.0) - run.coop.unit.position)
		run.coop.draw_tag(pen)
	_at(Vector2.ZERO)
	_arrows(screen)
	_mark_hero()
	if run.entry_mark_t > 0.0:
		for at: Vector2 in run.entry_marks:
			run._draw_entry_mark(pen, screen, view.to_screen(at, 1.0))
	if run.combo >= 3 and is_instance_valid(run.player):
		_at(view.to_screen(run.player.position, 0.0) - run.player.position)
		run._draw_combo(pen)
		_at(Vector2.ZERO)
	if not run.scrolls.is_empty() and not Save.d["seen"].has("scroll_picked"):
		for sc in run.scrolls:
			var lp: Vector2 = view.to_screen(sc["p"], 3.0) + Vector2(-80, -8)
			pen.draw_string_outline(UI.FONT_STRONG, lp, Loc.t("scroll_found"), HORIZONTAL_ALIGNMENT_CENTER, 160, 22, 6, UI.INK)
			pen.draw_string(UI.FONT_STRONG, lp, Loc.t("scroll_found"), HORIZONTAL_ALIGNMENT_CENTER, 160, 22, UI.GOLD_LIGHT)
	run.hitfx.draw(pen)
	if run._paper_f > 0:
		DrawKit.rect(pen, screen, Color(UI.PAPER_LIGHT, 0.5))


func _at(p: Vector2) -> void:
	pen.draw_set_transform(p)


func _bar(u: Unit) -> void:
	var top: Vector2 = view.head(u)
	if top == Vector2.INF:
		return
	_at(top + Vector2(0.0, u.tex_h * 0.5))   # the unit draws it over a picture tex_h high
	for q: Array in u._bar_parts():
		DrawKit.rect_q(pen, q[0], q[1])
	_at(Vector2.ZERO)


## A gold point over the hero while a hull in front of him may hide him.
func _mark_hero() -> void:
	var p: Unit = run.player
	if not is_instance_valid(p):
		return
	for e: Unit in run.enemies:
		if not is_instance_valid(e):
			continue
		var d := e.position - p.position
		if d.y > -20.0 and d.y < 60.0 + e.radius * 2.2 and absf(d.x) < p.radius + e.radius * 1.8:
			var at: Vector2 = view.head(p) + Vector2(0, -12)
			DrawKit.tri_q(pen, at + Vector2(-18, -22), at + Vector2(18, -22), at + Vector2(0, 8), UI.INK)
			DrawKit.tri_q(pen, at + Vector2(-12, -18), at + Vector2(12, -18), at + Vector2(0, 2), UI.GOLD)
			return


## An arrow at the rim for every enemy you cannot see.
func _arrows(screen: Rect2) -> void:
	var inner := screen.grow(-34.0)
	var c := inner.get_center()
	for e: Unit in run.enemies:
		if not is_instance_valid(e) or (run.fog and e.fog_alpha < 0.5):
			continue
		var p: Vector2 = view.to_screen(e.position, 1.0)
		if screen.grow(20.0).has_point(p):
			continue
		var d := p - c
		var k := minf(absf(inner.size.x * 0.5 / maxf(absf(d.x), 0.01)), absf(inner.size.y * 0.5 / maxf(absf(d.y), 0.01)))
		var way := d.normalized()
		var at: Vector2 = run._clear_of_hud(c + d * k, way)
		var sz := 24.0 if e.is_boss else 16.0
		var wing := way.orthogonal() * sz * 0.7
		DrawKit.tri_q(pen, at + way * (sz + 7.0), at - way * (sz * 0.6 + 4.0) + wing * 1.45, at - way * (sz * 0.6 + 4.0) - wing * 1.45, UI.INK)
		DrawKit.tri_q(pen, at + way * sz, at - way * sz * 0.6 + wing, at - way * sz * 0.6 - wing, UI.GOLD if e.is_boss else run.Pal.pick("bad", UI.RED))


## hit_fx.gd: where a number (wide = 0) or a word of this width goes.
func place(at: Vector2, wide: float) -> Vector2:
	var p: Vector2 = view.to_screen(at, 1.5)
	if wide <= 0.0:
		return p
	var side := 200.0 if not run.hud_cmd.is_empty() else 0.0
	return Vector2(clampf(p.x, wide * 0.5 + 8.0, view.canvas.x - side - wide * 0.5 - 8.0), clampf(p.y, 176.0, view.canvas.y - 60.0))
