extends Control
## Light weather drawn over the painting (under the text box). l leaves, m mist, e embers, r rain, d dust.
## Rects only: draw_circle and draw_colored_polygon make new GL buffers on every redraw and break batching.

const COUNT := {"l": 22, "m": 9, "e": 46, "r": 90, "d": 28}
const UNIT := Rect2(0, 0, 1, 1)
var _puff: GradientTexture2D  # soft glow: mist, ember halo
var _dot: GradientTexture2D  # small disc: ember core, dust
var _mood := ""
var _p: Array = []
var _time := 0.0


func _init() -> void:
	_puff = _radial(64, 0.0)
	_dot = _radial(16, 0.8)


## White disc, solid up to `solid` of its radius, then fading out to the edge.
static func _radial(px: int, solid: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.set_offset(0, solid)
	var t := GradientTexture2D.new()
	t.width = px
	t.height = px
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func set_mood(m: String) -> void:
	if m == _mood:
		return
	_mood = m
	_p.clear()
	for i in int(COUNT.get(m, 0)):
		# x, y are screen fractions; s size/speed factor; a phase
		_p.append({"x": randf(), "y": randf(), "s": randf_range(0.5, 1.3), "a": randf() * TAU})
	queue_redraw()  # a mood without particles must also clear the old ones
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.2)


func _process(delta: float) -> void:
	if _p.is_empty():
		return
	_time += delta
	var v := Vector2.ZERO  # screen fractions per second
	match _mood:
		"l": v = Vector2(0.035, 0.07)
		"m": v = Vector2(0.018, 0.0)
		"e": v = Vector2(0.012, -0.09)
		"r": v = Vector2(-0.12, 1.1)
		"d": v = Vector2(0.006, -0.012)
	for q: Dictionary in _p:
		q["x"] = wrapf(q["x"] + v.x * q["s"] * delta, -0.25, 1.25)
		q["y"] = wrapf(q["y"] + v.y * q["s"] * delta, -0.1, 1.1)
	queue_redraw()


func _disc(at: Vector2, r: float, col: Color) -> void:
	r *= 1.1  # the disc fades from 0.8 of the texture: the half-way edge sits at r
	draw_texture_rect(_dot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, col)


func _draw() -> void:
	if _mood == "e":  # all halos first, then all cores: one batch each
		for q: Dictionary in _p:
			var h: float = 8.0 * q["s"]
			draw_texture_rect(_puff, Rect2(_ember_at(q) - Vector2(h, h), Vector2(h, h) * 2.0), false, Color(1.0, 0.45, 0.1, 0.5 * _glow(q)))
		for q: Dictionary in _p:
			_disc(_ember_at(q), 1.8 * q["s"], Color(1.0, 0.82, 0.4, 0.5 + 0.5 * _glow(q)))
		return
	for q: Dictionary in _p:
		var s: float = q["s"]
		var a: float = q["a"]
		var wob := sin(_time * 1.4 + a)
		var at := Vector2(q["x"], q["y"]) * size
		match _mood:
			"l":
				at.x += wob * 18.0
				var dir := Vector2.from_angle(a + _time * s + wob * 0.5) * 12.0 * s
				var side := dir.orthogonal() * 0.45 * (0.35 + absf(sin(_time * 2.0 + a)))
				var col := Color(0.45, 0.58, 0.2).lerp(Color(0.85, 0.55, 0.15), absf(sin(a)))
				# a skewed unit rect is exactly the diamond -dir, side, dir, -side
				draw_set_transform_matrix(Transform2D(dir + side, dir - side, at - dir))
				draw_rect(UNIT, Color(col, 0.85))
			"m":
				# keep the banks of mist in the lower half so faces stay clear
				at.y = size.y * (0.38 + 0.3 * float(q["y"])) + wob * 6.0
				var box := Vector2(760, 120) * s
				draw_texture_rect(_puff, Rect2(at - box * 0.5, box), false, Color(0.93, 0.95, 0.96, 0.24))
			"r":
				var fall := Vector2(-3, 26) * s
				var wide := fall.orthogonal().normalized() * 1.2
				draw_set_transform_matrix(Transform2D(wide, fall, at - wide * 0.5))
				draw_rect(UNIT, Color(0.82, 0.87, 0.95, 0.35))
			"d":
				at += Vector2(wob, cos(_time * 0.9 + a)) * 10.0
				_disc(at, 1.7 * s, Color(1.0, 0.9, 0.6, 0.25 + 0.3 * absf(wob)))


func _ember_at(q: Dictionary) -> Vector2:
	return Vector2(q["x"], q["y"]) * size + Vector2(sin(_time * 1.4 + float(q["a"])) * 14.0, 0.0)


func _glow(q: Dictionary) -> float:
	return 0.55 + 0.45 * sin(_time * 5.0 + float(q["a"]) * 3.0)
