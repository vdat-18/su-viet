extends RefCounted
## Truth badge: a filled pill saying whether a scene is record, legend or fiction (docs/ui/06-truyen.md 2a).
## Word + shape + colour, so colour never stands alone. Use by preload; make() returns a plain Label.

const GLYPH := 20.0  # the glyph is drawn in a 20 x 20 box
const GLYPH_X := 10.0
const STROKE := 2.0
const FILL := {"true": UI.GREEN, "legend": UI.GOLD, "fiction": UI.INDIGO}
const TEXT := {"true": UI.PAPER_LIGHT, "legend": UI.INK, "fiction": UI.PAPER_LIGHT}

const TICK: PackedVector2Array = [Vector2(6, 10), Vector2(9, 13), Vector2(14, 6)]
const SQUARE: PackedVector2Array = [Vector2(2, 2), Vector2(18, 2), Vector2(18, 18), Vector2(2, 18), Vector2(2, 2)]
const GROUND: PackedVector2Array = [Vector2(4.5, 16), Vector2(15.5, 16)]
const HANDLE: PackedVector2Array = [Vector2(15, 3), Vector2(9, 9)]
const TIP: PackedVector2Array = [Vector2(7, 9), Vector2(11, 13), Vector2(3, 17)]

static var _boxes := {}  # kind -> StyleBoxFlat


## kind: "true", "legend" or "fiction". Any other kind gives a neutral pill with no glyph, never a truth claim.
static func make(kind: String, text: String) -> Label:
	var l := UI.label(text, UI.T_CAPTION, TEXT.get(kind, UI.INK), HORIZONTAL_ALIGNMENT_LEFT, false)
	l.add_theme_stylebox_override("normal", _box(kind))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	if FILL.has(kind):
		l.draw.connect(_paint.bind(l, kind))
	return l


static func _box(kind: String) -> StyleBoxFlat:
	var key := kind if FILL.has(kind) else ""
	if not _boxes.has(key):
		var b := StyleBoxFlat.new()
		b.bg_color = FILL.get(key, UI.PAPER_DARK)
		b.border_color = UI.INK
		b.set_border_width_all(2)
		b.set_corner_radius_all(16)
		b.content_margin_left = 36 if key != "" else 12
		b.content_margin_right = 12
		b.content_margin_top = 3
		b.content_margin_bottom = 3
		_boxes[key] = b
	return _boxes[key]


static func _paint(l: Label, kind: String) -> void:
	var c: Color = TEXT[kind]
	l.draw_set_transform(Vector2(GLYPH_X, roundf((l.size.y - GLYPH) * 0.5)))
	match kind:
		"true":
			_stroke(l, SQUARE, c, STROKE)
			_stroke(l, TICK, c, STROKE)
		"legend":  # a drifting cloud: three puffs on a flat base
			_stroke(l, GROUND, c, STROKE)
			l.draw_arc(Vector2(4.5, 12.5), 3.5, PI * 0.5, PI * 1.55, 12, c, STROKE, true)
			l.draw_arc(Vector2(9.5, 8.5), 5.0, PI * 1.0, PI * 1.93, 16, c, STROKE, true)
			l.draw_arc(Vector2(15.5, 12), 4.0, -PI * 0.65, PI * 0.5, 14, c, STROKE, true)
		"fiction":
			_stroke(l, HANDLE, c, 3.0)
			l.draw_colored_polygon(TIP, c)
	l.draw_set_transform(Vector2.ZERO)


## Polyline with round joins and ends.
static func _stroke(l: Label, pts: PackedVector2Array, c: Color, w: float) -> void:
	l.draw_polyline(pts, c, w, true)
	for p in pts:
		l.draw_circle(p, w * 0.5, c)
