extends RefCounted
## The three pieces nearly every rule of a battle draws (docs/ui/18-ban-3d.md, "Viết một cảnh"): a ring on the ground with
## the progress round it, a flag that changes hands, and words over a spot. For src/view3d/rules/*.gd.

const DrawKit := preload("res://src/game/draw_kit.gd")
const Pal := preload("res://src/core/palette.gd")
const Access := preload("res://src/core/access.gd")
const BRIGHT := Color("ffd24d")   # UI.GOLD beside the ink stroke, on grass or water, reads as brown
const WON := Color("5fcf9a")      # the same for UI.JADE: how far it has got


## For marks(): a soft ring of `r` battle pixels; `frac` 0..1 fills the arc round it (< 0 = none); `beat` = asks to be entered.
static func ring(c: CanvasItem, p: Vector2, r: float, frac := -1.0, col := UI.GOLD, beat := true) -> void:
	var t := 0.5 if Access.reduce_motion() or not beat else 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	if Color(col, 1.0) == UI.GOLD:
		col = Color(BRIGHT, col.a)
	elif Color(col, 1.0) == UI.JADE:
		col = Color(WON, col.a)
	DrawKit.disc(c, p, r, Color(col, 0.07 * col.a))
	DrawKit.circle_line(c, p, r, Color(UI.INK, 0.42 * col.a), 7.0, 40)
	DrawKit.circle_line(c, p, r, Color(col.lerp(Color("fff3cf"), 0.45), (0.80 + 0.20 * t) * col.a), 4.0, 40)
	for i in 24:   # the rays of the bronze drum, cut small along the inside: a place to go to, not an alarm
		var way := Vector2.from_angle(TAU * i / 24.0)
		c.draw_line(p + way * (r - 5.0), p + way * (r - (15.0 if i % 2 == 0 else 10.0)), Color(col.lerp(Color("fff3cf"), 0.45), 0.70 * col.a), 2.6)
	if frac > 0.0:
		DrawKit.arc(c, p, r - 9.0, -PI * 0.5, -PI * 0.5 + TAU, 40, Color(UI.INK, 0.28), 8.0)
		DrawKit.arc(c, p, r - 9.0, -PI * 0.5, -PI * 0.5 + TAU * minf(frac, 1.0), 40, WON, 6.0)


## For step(): `mine` 0 = theirs .. 1 = ours: brown, gold while it is being won, then our red. Not by colour alone: add a
## word() with "✓" when it is ours, and it grows a little.
static func flag(v, p: Vector2, mine: float, size := 1.0, model := "flag/0") -> void:
	var tone := Color("b9a987")      # plain cloth: nobody's yet (dark brown read as a black flag)
	if mine >= 1.0:
		tone = Pal.pick("ally", UI.RED)
	elif mine > 0.0:
		tone = UI.GOLD
	v.put(model, p, 0.0, size * (0.85 + 0.15 * clampf(mine, 0.0, 1.0)), tone)


## For words(): one line over `p`, a smaller one under it, and a bar if `bar` is 0..1. `up` = metres above the ground.
static func word(p: Vector2, text: String, sub := "", bar := -1.0, up := 6.0, col := UI.GOLD_LIGHT) -> Dictionary:
	return {"p": p, "up": up, "text": text, "sub": sub, "col": col, "bar": bar}


## For key(): the sheet of the marks is painted again only when this number changes. Use it while a ring beats.
static func beat(times_a_second := 15) -> int:
	return 0 if Access.reduce_motion() else Time.get_ticks_msec() * times_a_second / 1000


## For marks() of a battle on wide water: a shoal seen through it, paler (or a bed of weed, darker) in two steps. Nothing
## but a colour: it has no edge one could take for land. `seed` bends its outline.
static func shoal(c: CanvasItem, p: Vector2, rx: float, ry: float, tone: Color, seed := 0.0) -> void:
	for k in 2:
		var pts := PackedVector2Array()
		var s := 1.0 - 0.38 * k
		for i in 26:       # from the left over the top to the right, and back below
			var a := PI + PI * i / 12.0 if i < 13 else PI * (i - 13) / 12.0
			var w := s * (1.0 + 0.13 * sin(a * 3.0 + seed) + 0.08 * sin(a * 5.0 - seed * 1.7))
			pts.append(p + Vector2(cos(a) * rx * w + 0.05 * rx * k, sin(a) * ry * w))
		DrawKit.strip(c, pts, tone)
