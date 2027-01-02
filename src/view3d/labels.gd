extends CanvasLayer
## Everything that is read, not stood on: damage numbers, names, the combo, arrows to what is off the picture.
## Plain 2D over the 3D picture and under the HUD, placed by projection, always the same size.

const Coords := preload("res://src/view3d/coords.gd")
const DrawKit := preload("res://src/game/draw_kit.gd")
const GOLD := Color("ffc93c")
const ALARM := Color("d8331f")
const CROWD := 120.0      # battle pixels round the hero: three others in there and he gets his gold point

var run
var view
var pen: Node2D
var _was := false
var _font: Font
var _mark := 0.0          # 0..1, the gold point over the hero
var _calls := {}          # the words of hit_fx.gd in this picture: battle point -> where it went (asked three times for each)
var _in_wood: Array[Unit] = []  # enemies under the trees, looked up every few frames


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
	if run.hero_ally != null and run.hero_ally.unit != null or run.target != null or view.extras.link != null:
		return true
	if run.terrain != null and is_instance_valid(run.player) and run.terrain.cover(run.player.position) > 0.05:
		return true
	return not run.enemies.is_empty() or (run.events != null and str(run.events.state) == "on")


func _paint() -> void:
	var screen := Rect2(Vector2.ZERO, view.canvas)
	view.extras.said.clear()
	_calls.clear()
	if run.elites != null and is_instance_valid(run.elites.champ) and run.elites._marks.size() > 1 and is_instance_valid(run.elites._marks[1]):
		_at(view.head(run.elites.champ) + Vector2(0, -16), 1.2)
		run.elites._marks[1].paint(pen)
	if run.events != null and str(run.events.state) == "on" and not (str(run.events.plan["id"]) == "flank" and run.events.spawned):
		var p: Vector2 = view.to_screen(run.events.pos, 1.0)
		var px := 27 if run.hud_touchy else 22
		p = Vector2(p.x, clampf(p.y, 190.0, screen.size.y - 90.0)) + Vector2(0, -66)
		p = view.extras.fit(screen, p, maxf(view.extras.wide(run.events._title, px) * 0.5, 62.0), px, 14.0)
		_at(Vector2.ZERO)
		view.extras.text(pen, p, run.events._title, px, UI.GOLD_LIGHT)
		DrawKit.rect(pen, Rect2(p + Vector2(-60, 6), Vector2(120, 7)), UI.INK)
		DrawKit.rect(pen, Rect2(p + Vector2(-59, 7), Vector2(118.0 * clampf(run.events.t / run.events.limit, 0.0, 1.0), 5)), UI.GOLD)
	if run.hero_ally != null and is_instance_valid(run.hero_ally.unit):
		_at(view.head(run.hero_ally.unit) + Vector2(0, -4), 1.4, run.hero_ally.unit.position - Vector2(0, run.hero_ally.unit.tex_h * 0.5))
		run.hero_ally.draw_tag(pen)
	if run.coop != null and is_instance_valid(run.coop.unit):
		_at(view.head(run.coop.unit) + Vector2(0, -4), 1.4, run.coop.unit.position - Vector2(0, run.coop.unit.tex_h * 0.5))
		run.coop.draw_tag(pen)
	_at(Vector2.ZERO)
	view.extras.paint(pen, screen)
	_arrows(screen)
	_mark_wood()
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


## What is drawn at `from` stands at `p`; a phone shows the canvas at half its size, so the small names are `k` times as big there.
func _at(p: Vector2, k := 1.0, from := Vector2.ZERO) -> void:
	if not run.hud_touchy:
		k = 1.0
	pen.draw_set_transform(p - from * k, 0.0, Vector2(k, k))


## Trees hide who stands under them, the flat picture does not: the ring of such an enemy is drawn through, and a point over a commander.
func _mark_wood() -> void:
	if not run.land or run.terrain == null:
		return
	if Engine.get_process_frames() % 8 == 0:
		_in_wood.clear()
		for e: Unit in run.enemies:
			if is_instance_valid(e) and run.terrain.in_zone(e.position, "forest"):
				_in_wood.append(e)
	for e in _in_wood:
		if not is_instance_valid(e) or e.fog_alpha < 0.5:
			continue
		var tone: Color = run.Pal.pick("bad", view.FOE)
		_ring(e, 0.5, tone)
		if e.is_boss:
			var at: Vector2 = view.head(e) + Vector2(0, -8)
			_head(at + Vector2(0, 2), Vector2.DOWN, 24.0, tone)


func _ring(u: Unit, more: float, tone: Color) -> void:
	var r: float = Coords.pixels_per_metre(view.eye, view.canvas, Coords.to3(u.position, view.level)) * (u.radius * Coords.M + more)
	pen.draw_set_transform(view.to_screen(u.position), 0.0, Vector2(r, r * sin(Coords.TILT)))
	pen.draw_arc(Vector2.ZERO, 1.0, 0.0, TAU, 40, Color(UI.INK, 0.6), 5.5 / r)
	pen.draw_arc(Vector2.ZERO, 1.0, 0.0, TAU, 40, tone, 3.0 / r)
	pen.draw_set_transform(Vector2.ZERO)


## The head of an arrow whose point is at `tip`, `long` canvas pixels, ground to an edge: one half in the light, one in the
## shade, ink round it. Every pointer of the 3D view is this one: gold = the hero or a commander, red = an enemy.
func _head(tip: Vector2, way: Vector2, long: float, tone: Color) -> void:
	var side := way.orthogonal() * long * 0.56
	var back := tip - way * long
	var notch := tip - way * long * 0.70
	var e := 3.2 if long > 20.0 else 2.6
	var out := way * e * 2.0
	var wide := (side.normalized() * 1.25 - way * 0.8) * e
	var wide_ := (-side.normalized() * 1.25 - way * 0.8) * e
	DrawKit.tri_q(pen, tip + out, back + side + wide, notch - way * e, UI.INK)
	DrawKit.tri_q(pen, tip + out, back - side + wide_, notch - way * e, UI.INK)
	var lit := side if side.x < 0.0 or (side.x == 0.0 and side.y < 0.0) else -side   # the sun stands in the west
	DrawKit.tri_q(pen, tip, back + lit, notch, tone.lerp(Color("fff6d8"), 0.38))
	DrawKit.tri_q(pen, tip, back - lit, notch, tone.darkened(0.12))


## A gold point over the hero whenever it is crowded round him, and his ring drawn through whoever stands in front of him.
func _mark_hero() -> void:
	var p: Unit = run.player
	if not is_instance_valid(p):
		return
	var near := 0
	var hidden := false
	for side: Array in [run.enemies, run.army.allies if run.army != null else []]:
		for u: Unit in side:
			if not is_instance_valid(u) or u == p:
				continue
			var d := u.position - p.position
			if absf(d.x) < CROWD and absf(d.y) < CROWD:
				near += 1
			if d.y > -20.0 and d.y < 60.0 + u.radius * 2.2 and absf(d.x) < p.radius + u.radius * 1.8:
				hidden = true
	_mark = move_toward(_mark, 1.0 if hidden or near >= 3 else 0.0, get_process_delta_time() * 4.0)
	if hidden:
		_ring(p, 0.85 if run.land else 1.05, view.HIS)
	if _mark <= 0.0:
		return
	var at: Vector2 = view.head(p) + Vector2(0, -12)
	var k := _mark
	_head(at + Vector2(0, 2) * k, Vector2.DOWN, 25.0 * k, GOLD)


## An arrow at the rim for every enemy you cannot see.
func _arrows(screen: Rect2) -> void:
	var inner := screen.grow(-34.0)
	var c := inner.get_center()
	var wide := screen.grow(20.0)
	var fog: bool = run.fog
	for e: Unit in run.enemies:
		if not is_instance_valid(e) or (fog and e.fog_alpha < 0.5):
			continue
		var p: Vector2 = view.to_screen(e.position, 1.0)
		if wide.has_point(p):
			continue
		var d := p - c
		var k := minf(absf(inner.size.x * 0.5 / maxf(absf(d.x), 0.01)), absf(inner.size.y * 0.5 / maxf(absf(d.y), 0.01)))
		var way := d.normalized()
		var at: Vector2 = run._clear_of_hud(c + d * k, way)
		_head(at + way * 12.0, way, 36.0 if e.is_boss else 25.0, GOLD if e.is_boss else run.Pal.pick("bad", ALARM))


## hit_fx.gd: where a number (wide = 0) or a word of this width goes.
func place(at: Vector2, wide: float) -> Vector2:
	var p: Vector2 = view.to_screen(at, 1.5)
	if wide <= 0.0:
		return p
	if _calls.has(at):
		return _calls[at]
	var side := 200.0 if not run.hud_cmd.is_empty() else 0.0
	p = Vector2(clampf(p.x, wide * 0.5 + 8.0, view.canvas.x - side - wide * 0.5 - 8.0), clampf(p.y, 176.0, view.canvas.y - 60.0))
	p = view.extras.fit(Rect2(Vector2.ZERO, view.canvas), p, wide * 0.5, 24.0, 12.0)   # not under the thumb buttons, not on each other
	_calls[at] = p
	return p
