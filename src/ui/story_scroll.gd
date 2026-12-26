extends PanelContainer
## Handscroll sheet of the story screen: a paper strip between two lacquer rollers (docs/ui/06-truyen.md, T1).
## Use: preload, new(), place it like any PanelContainer, add one content child, then unroll(UI.T_SLOW).
## The rollers stand OVER units above and below the control's own rect, so keep that much room free around it.
## Redraws only on resize and while unrolling; one tween at most, gone when it ends.

const ZONE := 24.0  # strip at each end that belongs to a roller
const PAD_X := 38.0  # ZONE + 14
const PAD_Y := 14.0
const ROD_W := 20.0
const ROD_OUT := 10.0  # rod beyond the paper, top and bottom
const CAP := Vector2(24, 8)
const OVER := 14.0
const RULE_IN := 12.0  # keyline 4 + 8 of paper
const RULE_X := 30.0
const PLATE_OFF := Vector2(4, 4)
const RING_IN := 12.0  # first gold ring on a rod, from the edge of the paper
const CURL_W := 7.0  # shaded paper where it turns onto the rod

static var _boxes: Dictionary = {}

## 0 = rolled up in the middle, 1 = open. The content shows over the last part of the way.
var open := 1.0: set = _set_open
## Misprint plate, inner rules and curled paper ends; off in high-contrast and easy-read modes.
var plate := true
var _tw: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS  # a tap on the sheet goes on to the page
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = PAD_X
	pad.content_margin_right = PAD_X
	pad.content_margin_top = PAD_Y
	pad.content_margin_bottom = PAD_Y
	add_theme_stylebox_override("panel", pad)
	resized.connect(queue_redraw)


func _ready() -> void:
	plate = not (UI.ACCESS.high_contrast() or UI.ACCESS.dyslexia())
	_show_content()


func _exit_tree() -> void:
	snap()


## Opens from the middle in `seconds`. Reduced motion, low effects or no tree yet: open at once.
func unroll(seconds: float) -> void:
	snap()
	if seconds <= 0.0 or not is_inside_tree() or UI.ACCESS.reduce_motion():
		return
	open = 0.0
	_tw = create_tween()
	_tw.tween_property(self, "open", 1.0, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func() -> void: _tw = null)


## Stops the unrolling and shows the open sheet.
func snap() -> void:
	if _tw != null:
		_tw.kill()
		_tw = null
	open = 1.0


func _set_open(v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if v == open:
		return
	open = v
	_show_content()
	queue_redraw()


func _show_content() -> void:
	for i in get_child_count():
		var c := get_child(i) as Control
		if c != null:
			c.modulate.a = smoothstep(0.6, 1.0, open)


## Paper in local units. Its ends are the centres of the two rods, which touch when rolled up.
func paper_rect() -> Rect2:
	var half := maxf((size.x - ZONE) / 2.0 * open, ZONE / 2.0)
	return Rect2(size.x / 2.0 - half, 0, half * 2.0, size.y)


func _draw() -> void:
	var p := paper_rect()
	if plate:
		draw_rect(Rect2(p.position + PLATE_OFF, p.size), Color(UI.RED, 0.22))
	draw_style_box(_box("paper"), p)
	var inset := RULE_X - ZONE / 2.0
	if plate and p.size.x > inset * 2.0:
		var rule := Color(UI.RED, 0.55)
		draw_rect(Rect2(p.position.x + inset, RULE_IN, p.size.x - inset * 2.0, 2), rule)
		draw_rect(Rect2(p.position.x + inset, size.y - RULE_IN - 2.0, p.size.x - inset * 2.0, 2), rule)
	_roller(p.position.x, 1.0)
	_roller(p.end.x, -1.0)


## `inward`: 1 when the paper lies to the right of this rod, -1 when to the left.
func _roller(x: float, inward: float) -> void:
	if plate and open > 0.1:
		var edge := x + inward * ROD_W / 2.0
		draw_rect(Rect2(minf(edge, edge + inward * CURL_W), 4, CURL_W, size.y - 8.0), Color(UI.PAPER_SHADE, 0.6))
	draw_style_box(_box("rod"), Rect2(x - ROD_W / 2.0, -ROD_OUT, ROD_W, size.y + ROD_OUT * 2.0))
	draw_rect(Rect2(x - 4.0, -2, 2, size.y + 4.0), Color(UI.PAPER_LIGHT, 0.28))  # lacquer shine
	for y: float in [RING_IN, RING_IN + 7.0, size.y - RING_IN - 10.0, size.y - RING_IN - 3.0]:  # turned gold rings
		draw_rect(Rect2(x - ROD_W / 2.0, y, ROD_W, 3), UI.GOLD)
	draw_style_box(_box("cap"), Rect2(Vector2(x - CAP.x / 2.0, -OVER), CAP))
	draw_style_box(_box("cap"), Rect2(Vector2(x - CAP.x / 2.0, size.y + OVER - CAP.y), CAP))


static func _box(kind: String) -> StyleBoxFlat:
	if _boxes.has(kind):
		return _boxes[kind]
	var s := StyleBoxFlat.new()
	match kind:
		"rod":
			s.bg_color = UI.HUD_BG
			s.border_color = Color(UI.GOLD, 0.85)
			s.set_border_width_all(2)
			s.set_corner_radius_all(3)
		"cap":
			s.bg_color = UI.GOLD
			s.border_color = UI.INK
			s.set_border_width_all(2)
			s.set_corner_radius_all(3)
		_:  # both keylines are the box's own border
			s.bg_color = UI.PAPER_LIGHT  # opaque: a painting showing through looks like stains behind the words
			s.border_color = UI.INK
			s.border_width_top = 4
			s.border_width_bottom = 4
	_boxes[kind] = s
	return s
